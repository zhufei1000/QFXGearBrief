# QFX GearBrief — English Release and CurseForge Guide

Working release reference for the **QFX GearBrief** brand migration, version **v2.3.76**. Ready-to-paste listing copy is kept in the maintainer's local, ignored `docs/cf_backup/` directory (not part of the published repository); the full rename and rollback record is in [docs/REBRAND_QFX_GEARBRIEF.md](REBRAND_QFX_GEARBRIEF.md).

## Project fields

| Field | Value |
| --- | --- |
| Project name / display brand | QFX GearBrief |
| CurseForge title | QFX GearBrief – Gear Inspector, BiS & Upgrade Finder |
| CurseForge project ID | `1735274` (existing project; keep it for the update stream) |
| Existing listing | https://www.curseforge.com/wow/addons/qfx-gearbrief — renamed slug; legacy `/wow/addons/inspect-for-ellesmereui` redirects here |
| Game / edition | World of Warcraft, Retail 12.1.7 and Forever / 无限版 1.60.1 (both uploaded to CurseForge and GitHub Releases) |
| Current addon version | v2.3.76 (Retail and Forever TOCs share the same version) |
| Addon folder / TOC | `QFXGearBrief` / `QFXGearBrief.toc` (the Forever package's root TOC content comes from `Forever/QFXGearBrief.toc`) |
| Installable ZIPs | `dist/QFXGearBrief_2.3.76.zip` → `QFXGearBrief_<version>.zip` (Retail); `dist/QFXGearBrief_Forever_2.3.76.zip` → `QFXGearBrief_Forever_<version>.zip` (Forever) |
| Release tag / GitHub Release title | `v2.3.76` / `QFX GearBrief v2.3.76` |
| Declared SavedVariables | `QFXGearBriefDB`, `InspectForEllesmereUIDB` |
| Declared per-character SavedVariables | `QFXGearBriefCharacterDB`, `InspectForEllesmereUICharacterDB` |
| License | MIT, as declared in the bundled [LICENSE](../LICENSE) |
| Required external addons | None |
| Optional integrations | EllesmereUI styling and bags, Baganator / Bagnon / NDui / ElvUI bag overlays, QFX Addon Manager |
| TOC interfaces | Retail 12.1.7: `120107`; Forever 1.60.1: `16001` (game type `camelot`) |
| Source | https://github.com/zhufei1000/QFXGearBrief |
| Issues | https://github.com/zhufei1000/QFXGearBrief/issues |
| Downloads | https://github.com/zhufei1000/QFXGearBrief/releases |

The GitHub repository name stays unchanged for link stability. Game-version entries on CurseForge must match the tested versions only: `12.1.7` for Retail and `1.60.1` for Forever. Do not add older, PTR, or future versions preemptively, and keep Classic material out of the screenshots and gallery.

### Categories

- Keep **Addons** and **Tooltip**.
- Add **Bags & Inventory** for bag overlays and bag scanning.
- Remove **Unit Frames**; QFX GearBrief does not provide unit frames.
- **Miscellaneous** is optional.

### Short summary

The canonical English and Chinese short summaries (`summary.txt`, `summary_zh.txt`) are kept in the maintainer's local, ignored `docs/cf_backup/` directory and are not linked from the published repository.

### Project description

Use the local copy files in the maintainer's ignored `docs/cf_backup/` directory rather than an old saved description (these files are not part of the published repository):

- `title.txt` — CurseForge project title.
- `summary.txt` / `summary_zh.txt` — English / Chinese short summaries.
- `listing_qfx_gearbrief_en.md` — complete English long description.
- `listing_qfx_gearbrief_zh.md` — complete Chinese long description.
- `listing_qfx_gearbrief_combined.md` — single-page paste for CurseForge: the complete English version first, a horizontal divider, then the complete Chinese version with heading levels lowered for a clear hierarchy.
- `cf_changelog_2365.md` — local CurseForge changelog draft; refresh it for the current v2.3.76 release before uploading.
- `cf_listing_fields.md` — field-by-field mapping, gallery captions, categories, links and the pre-publish checklist.

The older `cf_description_*`, `cf_summary_*` and `cf_changelog_2359.md` files in that directory are historical pre-rename snapshots. Do not paste them into the updated listing.

### Product wording that must stay accurate

- Tie marks (`≈`) are a **display note** for adjacent stats. They do not change reference order, stat weights or upgrade-finder scoring.
- Custom stat targets are **tracking aids** with a completion bar. They do not retune recommendation data or upgrade scoring.
- `threshold N` applies to **weighted secondary-stat comparisons**. Reference rankings, item level, upgrade-track, set and unique-equipped checks follow their own rules.
- Recommendations are bundled **specialization reference picks**, not hard rules, simulations, real-time leaderboards or officially verified rankings. Available picks vary; the panel shows the reference update time when available.
- Upgrade arrows are a decision aid, not a DPS simulation or a loot guarantee.
- Do not describe the addon as a gear-rating score tool, label older features as newly added in an old version, call it a simulator or DPS calculator, or promise guaranteed rankings, loot or search positions.

## Branding and upgrade notes

- This migration renamed the folder, TOC, ZIP and display brand together, while keeping CurseForge project `1735274`; it shipped as `v2.3.63`.
- Existing users should remove the old `InspectForEllesmereUI` addon folder before starting the game, then install the new `QFXGearBrief` folder. Old SavedVariables remain in `WTF` as migration sources and must not be deleted during an upgrade.
- New tables `QFXGearBriefDB` and `QFXGearBriefCharacterDB` are authoritative. On first load, top-level keys missing from the new table are copied one way from the legacy table; existing new values win. Legacy tables remain declared, untouched by the addon and never receive reverse synchronization.
- `/gearbrief` and `/qfxgearbrief` are canonical; `/ifeui` and `/inspectforellesmereui` remain aliases to the same handler. All four support `threshold N`.
- The manager bridge tries key `QFXGearBrief` first and falls back to `InspectForEllesmereUI`. `_G.QFXGearBriefManagerAPI` is canonical; `_G.InspectForEllesmereUIManagerAPI` is kept as an alias.
- The bag overlay registers label `QFX GearBrief` and pluginID `QFXGearBrief`.

## Pre-release verification

Run from the repository root:

```sh
python -m pip install -r tests/requirements.txt
python tests/run_recommendation_tests.py --lazy-dir GearData --real-data --aggregate
python -m unittest tests/test_trinket_ranking.py tests/test_upload_curseforge.py
python tools/package_recommendations.py --tag v2.3.76
python tools/verify_packages.py dist/QFXGearBrief_2.3.76.zip dist/QFXGearBrief_Forever_2.3.76.zip
```

Confirm that the package verifier reports one `QFXGearBrief` addon root, TOC/XML closure and a clean payload for both the Retail and Forever ZIPs. Inspect the archive listings and confirm:

- top-level folder is `QFXGearBrief/` with `QFXGearBrief.toc`; in the Forever ZIP the root TOC is the content of `Forever/QFXGearBrief.toc`, Forever modules live under `QFXGearBrief/Forever/`, shared modules stay at `QFXGearBrief/`, and there is no second `.toc`;
- TOC title is `QFX GearBrief`, version is `v2.3.76`, and both new and legacy SavedVariables are declared;
- the Retail ZIP includes `Compatibility.lua`, `GearData/`, `locales/`, `libs/`, `texture/` and `LICENSE`; the Forever ZIP includes the shared `libs/`, `locales/`, `texture/`, shared root modules, `Forever/` modules and `LICENSE` referenced by its TOC; tests, docs, tools, backups and changelogs are absent;
- `GearData/core.lua` has `internalTest=false`; do not describe the dataset as simulated, real-time or officially verified.

Automated tests use mocked client APIs. Before a stable public release, complete a real-client installation check:

1. Fresh install: character and inspect panels, BIS/TOP1–TOP3/N/R labels, enchant star colors, upgrade tracks, Ascendant Venomforged markers, crafted quality, sets, durability, stats and tooltips.
2. Upgrade install: settings, recommendation mode, tolerance, custom stat targets and tie marks transfer from the legacy tables to the new tables; existing new values win; old tables stay unchanged.
3. Commands: all four slash commands open settings or the available manager page; `threshold N` validates 0–100 on all four; invalid values print usage without corrupting saved data.
4. Recommendations: Mythic+ and raid switching, spec changes, usage/source tooltips, missing/unavailable data states, reference gems/enchants/consumables/embellishments.
5. Bag upgrades: default bags, EllesmereUI Bags and Baganator; green arrows and the “Gear upgrade” tooltip line; tolerance only affects weighted secondary-stat comparisons.
6. Settings and layout: English, Simplified Chinese and Traditional Chinese at normal and high UI scale; partial Russian settings fall back to English; both native and EllesmereUI styles; optional QFX Addon Manager entry.
7. Save/reload in and out of combat, then check that no Lua error appears and the new SavedVariables contain the expected values.

Maintainer note on data provenance: the generator now writes `internalTest=false`, but the bundled gear manifest and upgrade-track metadata still have separate patch/provenance fields. Review those fields before making stronger claims such as “verified data”; avoid that claim in listing copy unless the data owner confirms it.

## Media and listing update

Use the new brand assets under [docs/media/qfx-gearbrief/](media/qfx-gearbrief/) for the project icon and gallery. The icon should remain recognizable at small listing sizes; do not keep an old UI text crop as the avatar.

The delivered gallery has five 1600×900 images; their order, titles and wording rules are kept in the maintainer's local `docs/cf_backup/cf_listing_fields.md` (section 2, 图库顺序与说明; not published in the repository). Cover, bag and recommendation panels are generated illustrations and must not be captioned as game screenshots; the inspection frame embeds one labeled legacy screenshot.

Use descriptive filenames, consistent typography and readable text. If real gameplay screenshots are placed in promotional compositions, label them as illustrative and do not alter gameplay evidence to imply a guarantee.

## Update the existing CurseForge project

1. Confirm the package, test results and real-client smoke check. If the same `v2.3.76` tag or published GitHub Release already exists, do not move or overwrite it; the release workflow preserves already-published assets. Any formal public re-release needs an explicit maintainer version/tag decision.
2. Copy the title from `title.txt`, the summary from `summary.txt`, and the description from `listing_qfx_gearbrief_combined.md` into the existing project `1735274`; use `summary_zh.txt` or the separate Chinese description where the platform exposes a localized field.
3. Replace the project icon and gallery with the QFX GearBrief media. Update categories as listed above. Paste `cf_changelog_2365.md` into the file changelog where the entry is still only a “Full Changelog” link. Check the public description for stale `Inspect for EllesmereUI` installation paths, old commands presented as the only options, or outdated claims.
4. Upload both `QFXGearBrief_2.3.76.zip` (Retail) and `QFXGearBrief_Forever_2.3.76.zip` (Forever) to the existing project. Tag the Retail file with `12.1.7` only (`120107`) and the Forever file with `1.60.1` only (`16001`); do not select older versions. Paste the changelog from `cf_changelog_2365.md` and choose the appropriate release type. EllesmereUI is optional; no external data addon is required for the bundled database.
5. Review moderation feedback if any, then confirm the approved files are public.
6. Download both ZIPs from the public listing and verify: `QFXGearBrief/QFXGearBrief.toc`, title `QFX GearBrief`, version `v2.3.76`, new SavedVariables, and a clean installation smoke test. Confirm that existing installations can update through project `1735274`.
7. Check the listing URL and search results after saving; search positions are not guaranteed. Update external links if the slug changes.

### Optional WoWInterface listing

Reuse the brand name, summary, description, screenshots, changelog and ZIP. Acknowledge the original Inspect for EllesmereUI project by 星野緣·羅寧 (MIT), TinyInspect and TinyInspect-Remake in the description. Follow the platform's current upload and category guidance, then verify the public download.

## Suggested release notes for the brand migration

These notes record the brand migration as it shipped in v2.3.63; adjust dates or version only when an actual public release is approved.

- Renamed the addon to **QFX GearBrief**; the addon folder and TOC are now `QFXGearBrief`, and release assets include `QFXGearBrief_<version>.zip` (Retail) and `QFXGearBrief_Forever_<version>.zip` (Forever).
- Added `QFXGearBriefDB` and `QFXGearBriefCharacterDB`, with one-way copying of missing values from the legacy SavedVariables. Existing new values win, and legacy tables remain untouched migration sources.
- Added `/gearbrief` and `/qfxgearbrief`; `/ifeui`, `/inspectforellesmereui` and the legacy manager API remain compatible.
- Updated the bag overlay label to QFX GearBrief and the manager bridge to prefer `QFXGearBrief` with a legacy fallback.
- Updated tooltip, settings, recommendation and listing copy for consistent product wording: tie marks are display-only, custom stat targets are tracking-only, and tolerance applies to weighted secondary-stat comparisons.
- Updated package verification, upload tooling, release titles and CurseForge copy to the new brand; project ID `1735274` is unchanged.

## Future releases

Version increments belong to an explicit formal release decision; local fixes, tests and synchronization keep the current version. When a release version is approved, update `## Version:` and `## LastUpdated:` in [QFXGearBrief.toc](../QFXGearBrief.toc), review the data and docs, then commit and push:

```sh
VERSION=v<approved-version>
git add <changed-files>
git commit -m "Release ${VERSION}"
git push origin main
git tag "${VERSION}"
git push origin "${VERSION}"
```

The `Release addon` workflow checks the tag against the TOC, runs Lua and recommendation tests, builds `QFXGearBrief_<version>.zip` (Retail) and `QFXGearBrief_Forever_<version>.zip` (Forever), verifies both archives, generates `dist/SHA256SUMS.txt` covering both ZIPs, and publishes a GitHub Release with title `QFX GearBrief <tag>`. The package script also accepts `--tag` to enforce the match and rejects a Retail/Forever TOC version mismatch.

To enable CurseForge uploads, create an upload token on the [CurseForge API Tokens](https://legacy.curseforge.com/account/api-tokens) page and add it as `CF_API_TOKEN` under the repository's Actions secrets. With the secret configured, the workflow uploads the Retail ZIP (`120107` → `12.1.7`) and the Forever ZIP (`16001` → `1.60.1`) to project `1735274` using the GitHub release notes as Markdown changelog. Game versions are derived from each edition's TOC `## Interface` line, and no other versions are declared. Without the secret, upload steps are skipped and only GitHub is published. Existing CurseForge files are skipped, and already-published GitHub Releases keep their assets. WoWInterface and other platforms remain manual steps; refresh the CurseForge description, icon, gallery, categories, supported versions and changelog separately from uploading a file.
