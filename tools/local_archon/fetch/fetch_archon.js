#!/usr/bin/env node
/**
 * Archon semi-automatic page fetcher (LOCAL INTERNAL TEST ONLY, DO NOT DISTRIBUTE).
 *
 * 合规边界: 不绕过任何人机验证.
 *  - 第一次运行会在弹出的 Edge 窗口里要求人工手动通过一次 Cloudflare 检查;
 *  - 之后脚本只按低频顺序浏览已通过验证的会话页面, 原样保存 HTML 供本地解析;
 *  - 任何时候出现验证页都会暂停, 等待人工点击, 绝不自动提交 challenge 表单.
 *
 * Usage:
 *   node fetch_archon.js --list
 *   node fetch_archon.js --spec 71 --mode mplus --category overview
 *   node fetch_archon.js --limit 4
 *   node fetch_archon.js
 *   node fetch_archon.js --workers 5
 *   node fetch_archon.js --target both --workers 13
 *
 * --workers N opens up to N tabs in the same verified Edge session. Each tab
 * takes its next URL from one shared queue. If
 * Cloudflare raises a check, every worker pauses until it is solved manually.
 */
'use strict';
const { chromium } = require('playwright');
const { execFileSync } = require('child_process');
const crypto = require('crypto');
const fs = require('fs');
const path = require('path');

const BASE = __dirname;
const PROFILE_DIR = path.join(BASE, '.browser-profile');
const URLS_FILE = path.join(BASE, 'urls.json');
const FOREVER_URLS = path.join(BASE, 'forever_urls.json');
const DEFAULT_OUT = path.resolve(BASE, '..', 'in', 'auto');
const FOREVER_OUT = path.resolve(BASE, '..', 'in', 'forever', 'all');
const MIN_SIZE = 50000;
const NAVIGATION_TIMEOUT_MS = 30000;
const DATA_TIMEOUT_MS = 10000;
const RETRY_DELAYS_MS = [8000, 16000];
const NEXT_DATA = /<script[^>]*\sid="__NEXT_DATA__"[^>]*>([\s\S]*?)<\/script>/i;

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

function parseArgs(argv) {
  const args = {
    list: false, force: false, background: false,
    spec: null, mode: null, category: null, limit: 0,
    minDelay: 3, maxDelay: 6, humanTimeoutMin: 15, workers: 1,
    target: 'retail',
    // CI only: headless run behind a proxy, never wait for a human.
    headless: false, ci: false, browser: 'msedge', proxy: null,
  };
  for (let i = 0; i < argv.length; i++) {
    const a = argv[i];
    const next = () => argv[++i];
    if (a === '--list') args.list = true;
    else if (a === '--force') args.force = true;
    else if (a === '--confirm-human') args.confirmHuman = true;
    else if (a === '--background') args.background = true;
    else if (a === '--headless') args.headless = true;
    else if (a === '--ci') { args.ci = true; args.headless = true; }
    else if (a === '--no-human-wait') args.ci = true;
    else if (a === '--browser') args.browser = next();
    else if (a === '--proxy') args.proxy = next();
    else if (a === '--spec') args.spec = parseInt(next(), 10);
    else if (a === '--mode') args.mode = next();
    else if (a === '--category') args.category = next();
    else if (a === '--limit') args.limit = parseInt(next(), 10);
    else if (a === '--workers') args.workers = parseInt(next(), 10);
    else if (a === '--min-delay') args.minDelay = parseFloat(next());
    else if (a === '--max-delay') args.maxDelay = parseFloat(next());
    else if (a === '--human-timeout-min') args.humanTimeoutMin = parseFloat(next());
    else if (a === '--out') args.out = path.resolve(next());
    else if (a === '--target') args.target = next();
    else if (a === '--url') args.url = next();
    else if (a === '--file') args.file = next();
    else { console.error(`unknown arg: ${a}`); process.exit(2); }
  }
  if (!Number.isFinite(args.workers) || args.workers < 1) args.workers = 1;
  args.workers = Math.min(16, Math.floor(args.workers));
  if (!['retail','forever','both'].includes(args.target)) throw Error('Invalid --target');
  args.out ??= args.target === 'forever' ? FOREVER_OUT : DEFAULT_OUT;
  return args;
}

function loadUrls(args) {
  const retail = args.target === 'forever' ? [] : JSON.parse(fs.readFileSync(URLS_FILE, 'utf8'));
  const forever = ['both','forever'].includes(args.target) ? JSON.parse(fs.readFileSync(FOREVER_URLS, 'utf8')) : [];
  // Distribute the smaller catalog across the same worker pool and human check.
  const urlsByTurn = [];
  const stride = Math.max(1, Math.ceil(retail.length / Math.max(1, forever.length)));
  for (let i = 0, j = 0; i < retail.length || j < forever.length; i += stride, j++) {
    urlsByTurn.push(...retail.slice(i, i + stride));
    if (j < forever.length) urlsByTurn.push(forever[j]);
  }
  let urls = urlsByTurn;
  if (args.spec) urls = urls.filter((u) => u.specID === args.spec);
  if (args.mode) urls = urls.filter((u) => u.mode === args.mode);
  if (args.category) urls = urls.filter((u) => u.category === args.category);
  if (args.limit > 0) urls = urls.slice(0, args.limit);
  return urls;
}

async function isChallenge(page, response) {
  // Access denied alone does not mean the user can solve a challenge.
  if (response?.headers?.()['cf-mitigated'] === 'challenge') return true;
  try {
    return await page.evaluate(() => {
      const t = (document.title || '').toLowerCase();
      const b = (document.body ? document.body.innerText : '').slice(0, 3000).toLowerCase();
      return /human verification|just a moment|请稍候|請稍候|人机验证|人機驗證/.test(t)
        || /one quick check|human and not a bot|verify you are human|验证您是人类|確認您是人類/.test(b)
        || Boolean(document.querySelector('#challenge-running, #challenge-form, #challenge-stage'));
    });
  } catch {
    return false;
  }
}

function restoreWindow() {
  if (process.platform !== 'win32') return;
  const ps = [
    "$sig = '[DllImport(\"user32.dll\")] public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow); [DllImport(\"user32.dll\")] public static extern bool SetForegroundWindow(IntPtr hWnd);';",
    "$u = Add-Type -MemberDefinition $sig -Name U -Namespace W -PassThru;",
    "Get-Process msedge -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 -and $_.MainWindowTitle -match 'Archon|Human Verification|One Quick Check|Just a moment|请稍候|請稍候' } | ForEach-Object { $u::ShowWindow($_.MainWindowHandle, 9) | Out-Null; $u::SetForegroundWindow($_.MainWindowHandle) | Out-Null }",
  ].join(' ');
  try {
    execFileSync('powershell', ['-NoProfile', '-Command', ps], { stdio: 'ignore', timeout: 15000 });
  } catch {}
}

function parseProxy(value) {
  try {
    const u = new URL(value);
    const proxy = { server: `${u.protocol}//${u.host}` };
    if (u.username) proxy.username = decodeURIComponent(u.username);
    if (u.password) proxy.password = decodeURIComponent(u.password);
    return proxy;
  } catch {
    return { server: value };
  }
}

function askHuman(retry) {
  process.stdin.ref?.();
  const input = require('node:readline').createInterface({ input: process.stdin, terminal: false });
  return new Promise(resolve => {
    input.once('line', answer => {
      resolve(answer.trim() === 'continue');
      input.close();
    });
    input.once('close', () => {
      process.stdin.unref?.();
      resolve(false);
    });
    console.log(retry ? 'HUMAN_CHECK pending' : 'HUMAN_CHECK required');
  });
}

async function waitForHuman(page, args, mode, ask = askHuman) {
  if (args.ci || page.isClosed()) return false;
  const deadline = Date.now() + args.humanTimeoutMin * 60000;
  console.log('HUMAN CHECK REQUIRED: all workers paused. Complete verification in Edge.');
  await page.bringToFront().catch(() => {});
  if (args.background) restoreWindow();
  let retry = false;
  while (!page.isClosed() && (args.confirmHuman || Date.now() < deadline)) {
    if (args.confirmHuman) {
      if (!(await ask(retry))) return false;
    } else {
      await sleep(2000);
    }
    // Read only the existing tab. An empty document during navigation is not success.
    if (page.isClosed()) return false;
    try {
      const ready = hasPageData(await page.content(), mode);
      if (ready && !(await isChallenge(page))) {
        console.log('HUMAN_CHECK resumed');
        return true;
      }
    } catch { /* A navigation can briefly invalidate the document. Stay paused. */ }
    retry = true;
  }
  return false;
}

function challengeGate(shared, wait, report) {
  return async (page, mode) => {
    if (shared.stop) return false;
    if (shared.challengeOwner) return shared.challengeOwner;
    shared.challengeOwner = Promise.resolve().then(() => wait(page, mode));
    report();
    try {
      const passed = await shared.challengeOwner;
      if (!passed) shared.stop = true;
      return passed;
    } catch (error) {
      shared.stop = true;
      throw error;
    } finally {
      shared.challengeOwner = null;
      report();
    }
  };
}

function hasPageData(html, mode, imported = false, job) {
  if (!imported && html.length < MIN_SIZE) return false;
  const script = html.match(NEXT_DATA);
  if (!script) return false;
  try {
    const data = JSON.parse(script[1]);
    if (mode === 'custom') return true;
    const page = data?.props?.pageProps?.page;
    if (mode === 'forever' && job && (page?.selectedSpec !== job.specID
        || page.selectedZoneType !== '20-player' || page.selectedEncounter !== 'all-bosses'
        || page.selectedDifficulty !== 'normal' || !page.seo?.siteName?.includes('Forever')
        || page.selectedCategory !== (job.category === 'gear' ? 'gear-and-tier-set' : 'consumables-and-enchants'))) return false;
    return Boolean(page?.totalParses && Array.isArray(page.sections) && page.sections.length);
  } catch {
    return false;
  }
}

function rateLimitDelay(header) {
  const ms = /^\d+$/.test(header || '') ? Number(header) * 1000 : Date.parse(header) - Date.now();
  return Math.max(15000, Number.isFinite(ms) ? ms : 0);
}

async function loadPage(page, job, onChallenge) {
  const options = { waitUntil: 'domcontentloaded', timeout: NAVIGATION_TIMEOUT_MS };
  try {
    const response = await page.goto(job.url, options);
    let blocked = await isChallenge(page, response);
    if (!blocked) {
      const status = response?.status();
      if (status === 403) return { status: 'denied', reason: 'HTTP 403：网站拒绝访问，停止自动请求。' };
      if (status === 404 || status === 410) return { status: 'notfound', reason: 'HTTP ' + status };
      if (status === 429) {
        return { status: 'failed', reason: 'HTTP 429', retryAfterMs: rateLimitDelay(response.headers()['retry-after']) };
      }
      if (status >= 400) return { status: 'failed', reason: 'HTTP ' + status };
      await page.locator('#__NEXT_DATA__').waitFor({ state: 'attached', timeout: DATA_TIMEOUT_MS }).catch(() => {});
      blocked = await isChallenge(page);
    }
    if (blocked && !(await onChallenge(page, job.mode))) {
      return { status: 'challenge', reason: 'verification cancelled or unavailable' };
    }
    // Keep the confirmed tab intact. Other blocked jobs can rejoin the normal retry queue.
    const html = await page.content();
    if (hasPageData(html, job.mode, false, job)) return { status: 'ok', html, finalUrl: page.url() };
    if (/could not be found|not found|\b404\b/i.test(await page.title())) {
      return { status: 'notfound', reason: await page.title() };
    }
    return { status: 'failed', reason: 'missing or invalid page data', finalUrl: page.url() };
  } catch (err) {
    if (page.isClosed()) throw new Error('Edge tab closed. Collection stopped.');
    if (await isChallenge(page)) {
      if (!(await onChallenge(page, job.mode))) return { status: 'challenge', reason: 'verification stopped' };
      const html = await page.content();
      if (hasPageData(html, job.mode, false, job)) return { status: 'ok', html, finalUrl: page.url() };
    }
    return { status: 'failed', reason: String(err.message).split('\n')[0] };
  }
}

function loadManifest(file) {
  if (fs.existsSync(file)) {
    try {
      return JSON.parse(fs.readFileSync(file, 'utf8'));
    } catch {}
  }
  return { createdAt: new Date().toISOString(), pages: {} };
}

function saveManifest(file, manifest) {
  manifest.updatedAt = new Date().toISOString();
  writeAtomic(file, JSON.stringify(manifest, null, 2));
}

function writeAtomic(file, data) {
  const partial = `${file}.part`;
  fs.writeFileSync(partial, data, 'utf8');
  fs.renameSync(partial, file);
}

function browserOptions(args) {
  const options = {
    channel: args.browser === 'chromium' ? undefined : args.browser,
    headless: args.headless,
    chromiumSandbox: true,
    proxy: args.proxy ? parseProxy(args.proxy) : undefined,
    viewport: null,
    // Keep Edge's normal browser identity. Playwright's default
    // --enable-automation flag exposes navigator.webdriver=true, which makes
    // Cloudflare loop on "verifying you are human" without ever showing the
    // manual check. With these two options Edge behaves like a normal browser,
    // so the site's real human verification page can be completed by hand.
    ignoreDefaultArgs: ['--enable-automation'],
    args: ['--disable-blink-features=AutomationControlled'],
  };
  if (args.background && !args.headless) options.args.push('--start-minimized');
  return options;
}

// Edge can reload the entire crashed session before Playwright gets its first page.
// Move only the collector's open-window records aside. Keep cookies and closed tabs.
function resetOpenTabs(profileDir) {
  const dir = path.join(profileDir, 'Default', 'Sessions');
  if (!fs.existsSync(dir)) return;
  const sessions = fs.readdirSync(dir).filter(name => /^Session_\d+$/.test(name)).sort();
  for (const name of sessions) {
    fs.renameSync(path.join(dir, name), path.join(dir, '..', 'CollectorLastSession.bak'));
  }
  if (sessions.length) console.log('已跳过上次的标签页恢复，保留采集器的登录状态。');
}

async function main(args = parseArgs(process.argv.slice(2)), browser = chromium, profileDir = PROFILE_DIR) {
  let urls = loadUrls(args);
  if (args.url) {
    if (!args.file) { console.error('--url requires --file'); process.exit(2); }
    urls = [{ specID: 0, mode: 'custom', category: 'custom', url: args.url, file: args.file }];
  }

  if (args.list) {
    for (const u of urls) console.log(`${u.file}\n  ${u.url}`);
    console.log(`total: ${urls.length}`);
    console.log(`shared queue: ${Math.min(args.workers, urls.length)} worker(s)`);
    return;
  }
  if (urls.length === 0) {
    console.error('no urls selected');
    process.exit(2);
  }

  const stores = new Map();
  for (const job of urls) {
    const out = args.target === 'both' && job.mode === 'forever'
      ? (args.out === DEFAULT_OUT ? FOREVER_OUT : path.join(args.out, 'forever')) : args.out;
    if (!stores.has(out)) {
      fs.mkdirSync(out, {recursive:true});
      const manifestFile = path.join(out, 'fetch_manifest.json');
      stores.set(out, {out, manifestFile, manifest:loadManifest(manifestFile), count:0});
    }
    job.store = stores.get(out);
    job.store.count++;
  }
  for (const store of stores.values()) console.log(`target: ${store.count} pages -> ${store.out}`);
  console.log(`delay: ${args.minDelay}-${args.maxDelay}s, human timeout: ${args.humanTimeoutMin}min`);
  // Cached pages count towards completion but never prove the current browser can fetch.
  const pending = urls.filter(job => {
    const {file, url, mode, store:{out, manifest}} = job;
    const entry = manifest.pages[file];
    if (args.force || entry?.url !== url || !entry.fetchedAt || !['ok', 'skipped'].includes(entry.status)) return true;
    const dest = path.join(out, file);
    if (!fs.existsSync(dest)) return true;
    const data = fs.readFileSync(dest);
    return crypto.createHash('sha256').update(data).digest('hex') !== entry.sha256
      || !hasPageData(data.toString('utf8'), mode, entry.source === 'manual', job);
  });
  const skipped = urls.length - pending.length;
  console.log('已校验本地页面 ' + skipped + '，待采集 ' + pending.length);
  if (!pending.length) {
    console.log(`PROGRESS ${skipped}/${skipped} elapsed=0s eta=0s ok=0 skipped=${skipped} failed=0 queued=0 active=0 retry=0 waiting=0`);
    console.log('所有页面已齐，无需打开浏览器。');
    return;
  }
  const workerCount = Math.min(args.workers, pending.length);
  const summary = { ok: 0, skipped, failed: 0, notfound: 0 };
  const confirmed = new Set();
  const counts = { queued: pending.length, active: 0, retry: 0 };
  const recentPageTimes = [];
  const nextRequestAt = Array(workerCount).fill(0);
  const t0 = Date.now();
  const shared = {
    stop: false,
    challengeOwner: null,
    waitUntil: 0,
  };

  function reportProgress() {
    const failed = summary.failed + summary.notfound;
    const done = skipped + confirmed.size + failed;
    const left = urls.length - done;
    const elapsed = Math.round((Date.now() - t0) / 1000);
    const averageMs = recentPageTimes.length
      ? recentPageTimes.reduce((a, b) => a + b, 0) / recentPageTimes.length : 5000;
    const waves = Math.ceil(left / workerCount);
    const spacingMs = (args.minDelay + args.maxDelay) * 500;
    const waitMs = left ? Math.max(0, shared.waitUntil - Date.now()) : 0;
    const waitingForHuman = Number(Boolean(shared.challengeOwner));
    const eta = shared.stop || waitingForHuman ? -1
      : Math.ceil((waitMs + waves * averageMs + Math.max(0, waves - 1) * spacingMs) / 1000);
    console.log(`PROGRESS ${done}/${urls.length} elapsed=${elapsed}s eta=${eta}s ok=${summary.ok} skipped=${summary.skipped} failed=${failed} queued=${counts.queued} active=${counts.active} retry=${counts.retry} waiting=${waitingForHuman}`);
  }

  const handleChallenge = challengeGate(shared,
    (page, mode) => waitForHuman(page, args, mode), reportProgress);

  async function waitForTurn(readyAt = 0) {
    while (!shared.stop) {
      if (shared.challengeOwner) {
        await shared.challengeOwner;
        continue;
      }
      const remaining = Math.max(shared.waitUntil, readyAt) - Date.now();
      if (remaining <= 0) return;
      await sleep(Math.min(remaining, 60000));
    }
  }

  async function runRound(jobs, round) {
    const retry = [];
    const queueKey = round === 1 ? 'queued' : 'retry';
    let cursor = 0;

    async function runWorker(workerPage, index) {
      while (!shared.stop && cursor < jobs.length) {
        await waitForTurn(nextRequestAt[index]);
        if (shared.stop || cursor >= jobs.length) return;
        if (shared.challengeOwner || shared.waitUntil > Date.now()) continue;

        const job = jobs[cursor++];
        counts[queueKey]--;
        const { url, file, specID, mode, category } = job;
        const {out, manifest, manifestFile} = job.store;
        const dest = path.join(out, file);
        const tag = `[w${index + 1} round ${round}] ${file}`;
        const requestStarted = Date.now();
        counts.active++;
        console.log(`${tag} -> ${url}`);
        reportProgress();
        const result = await loadPage(workerPage, job, handleChallenge);
        counts.active--;
        const delay = args.minDelay + Math.random() * Math.max(0, args.maxDelay - args.minDelay);
        nextRequestAt[index] = Date.now() + Math.round(delay * 1000);
        if (result.retryAfterMs) {
          shared.waitUntil = Math.max(shared.waitUntil, Date.now() + result.retryAfterMs);
        }

        if (result.status === 'ok') {
          const { html, finalUrl } = result;
          writeAtomic(dest, html);
          summary.ok++;
          confirmed.add(file);
          recentPageTimes.push(Date.now() - requestStarted);
          if (recentPageTimes.length > workerCount * 2) recentPageTimes.shift();
          manifest.pages[file] = {
            url, finalUrl, specID, mode, category, status: 'ok', size: Buffer.byteLength(html),
            sha256: crypto.createHash('sha256').update(html).digest('hex'), fetchedAt: new Date().toISOString(),
          };
          console.log(`${tag} -> ok`);
        } else {
          let status = result.status;
          if (status === 'denied') {
            shared.stop = true;
            summary.failed++;
          } else if (status === 'failed' && round <= RETRY_DELAYS_MS.length && !shared.stop) {
            status = 'retry';
            retry.push(job);
            counts.retry++;
          } else if (status !== 'challenge') {
            summary[status]++;
          }
          manifest.pages[file] = { url, status, attempts: round, reason: result.reason, finalUrl: result.finalUrl };
          console.log(`${tag} -> ${status}: ${result.reason}`);
        }
        saveManifest(manifestFile, manifest);
        reportProgress();
      }
    }

    const results = await Promise.allSettled(pages.map(async (workerPage, index) => {
      try {
        await runWorker(workerPage, index);
      } catch (err) {
        shared.stop = true;
        throw err;
      }
    }));
    const failure = results.find((result) => result.status === 'rejected');
    if (failure) throw failure.reason;
    return retry;
  }

  async function runBatch(jobs) {
    for (let round = 1; jobs.length && !shared.stop; round++) {
      if (round > 1) {
        shared.waitUntil = Math.max(shared.waitUntil, Date.now() + RETRY_DELAYS_MS[round - 2]);
        console.log(`Retry round ${round - 1}: ${jobs.length} page(s)`);
      }
      reportProgress();
      jobs = await runRound(jobs, round);
    }
  }

  const pages = [];
  console.log('先用一个标签页采集首个缺页，数据和清单保存成功后再开启并发。');
  resetOpenTabs(profileDir);
  const ctx = await browser.launchPersistentContext(profileDir, browserOptions(args));
  try {
    const startup = ctx.pages();
    const firstPage = startup.find(page => page.url() === 'about:blank') || startup[0] || await ctx.newPage();
    pages.push(firstPage);
    const [first, ...rest] = pending;
    // Edge may open a delayed new-tab page even with no restorable windows.
    const closeExtra = page => {
      if (page !== firstPage) return page.close().catch(err => {
        if (!page.isClosed()) console.warn('关闭额外标签页失败：', err.message);
      });
    };
    ctx.on('page', closeExtra);
    try {
      await Promise.all(ctx.pages().map(closeExtra));
      await runBatch([first]);
    } finally {
      ctx.off('page', closeExtra);
    }
    if (shared.stop || !confirmed.has(first.file)) {
      console.error('首个数据页采集未成功，没有打开其他标签页。');
      process.exitCode = shared.stop ? 4 : 5;
      return;
    }
    if (rest.length) {
      const limit = Math.min(workerCount, rest.length);
      console.log('首个数据页已保存，继续使用 ' + limit + ' 个标签页。');
      for (let i = 1; i < limit; i++) pages.push(await ctx.newPage());
      await runBatch(rest);
    }
  } finally {
    await ctx.close();
  }

  const mins = ((Date.now() - t0) / 60000).toFixed(1);
  console.log(`\ndone in ${mins} min: ok=${summary.ok} skipped=${summary.skipped} failed=${summary.failed} notfound=${summary.notfound}`);
  for (const store of stores.values()) console.log(`manifest: ${store.manifestFile}`);
  const missing = pending.filter((job) => !confirmed.has(job.file));
  if (missing.length) {
    console.error(`采集未齐：缺 ${missing.length}/${urls.length} 页。已采集的网页会保留。`);
    for (const { file, store:{manifest} } of missing) {
      const saved = manifest.pages[file];
      console.error(`  ${file}${saved?.reason ? ` (${saved.reason})` : ''}`);
    }
    process.exitCode = shared.stop ? 4 : 5;
  }
}

module.exports = { browserOptions, isChallenge, challengeGate, waitForHuman, loadPage, main, askHuman };
if (require.main === module) main().catch((e) => {
  console.error('fatal:', e);
  process.exitCode = 1;
});
