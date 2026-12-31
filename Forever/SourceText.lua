-- Short labels for comparison lists. The ranking tooltip can show every source.
local _, ns = ...
local locale = GetLocale()
local function tr(en, cn, tw)
    if locale == "zhCN" then return cn end
    if locale == "zhTW" then return tw end
    return en
end

local translations = {}
if locale == "zhCN" or locale == "zhTW" then
    for _, row in pairs(ns.ForeverData.sources) do
        translations[row.enUS] = row[locale]
    end
    local function add(en, cn, tw)
        translations[en] = locale == "zhCN" and cn or tw
    end
    -- Reuse the Forever client encounter names where available. Other new
    -- names are provisional, including the traditional Chinese transliterations.
    add("Theldren","塞尔德林","瑟爾倫")
    add("Illiyana Moonblaze","伊莉雅娜·月焰","伊莉雅娜·月焰")
    add("Ashenvale","灰谷","灰谷")
    add("Kelm Hargunth","凯尔姆·哈古斯","凱爾姆·哈古斯")
    add("The Barrens","贫瘠之地","貧瘠之地")
    add("Rot and Regret","腐朽与悔恨","腐朽與悔恨")
    add("Umbrinoth","乌姆布里诺斯","烏姆布里諾斯")
    add("Amethrax","阿梅斯拉克斯","阿梅斯拉克斯")
    add("Anara Chillwind","安娜拉·寒风","安娜拉·寒風")
    add("Ancient of Decay","腐朽古树","腐朽古樹")
    add("Balnazzar","巴纳扎尔","巴納札爾")
    add("Bandalar, Summit Guardian","班达拉尔，巅峰守卫","班達拉爾，巔峰守衛")
    add("Bolt","博尔特","博爾特")
    add("Cache of the Warden","守望者的宝箱","看守者的寶箱")
    add("Chillhowl","寒嚎","寒嚎")
    add("Cinderscale Warrior","烬鳞战士","燼鱗戰士")
    add("Darlissa","达莉萨","達莉薩")
    add("Del'lynar's Effects","德尔利纳的遗物","德爾利納的遺物")
    add("Doctor Theolen Krastinov","瑟尔林·卡斯迪诺夫教授","瑟爾林·卡斯迪諾夫教授")
    add("Elder Minderel","明德雷尔长老","明德雷爾長老")
    add("Elder Tangleclaw","长者纠爪","長者糾爪")
    add("Gharalis the Abyssal","深渊者加拉里斯","深淵者加拉里斯")
    add("Instructor Malicia","讲师玛丽希亚","講師瑪麗希亞")
    add("Kathris","鬼影缠身的卡斯里斯","鬼影纏身的卡斯里斯")
    add("Khalith the Dreadspinner","恐惧织网者卡莉丝","恐懼織網者卡莉絲")
    add("Lady Illucia Barov","伊露希亚·巴罗夫","伊露希亞·巴羅夫")
    add("Lord Alexei Barov","阿雷克斯·巴罗夫","阿萊克斯·巴羅夫")
    add("Lorekeeper Polkelt","博学者普克尔特","博學者普克爾特")
    add("Nythus the Dreambound","缚梦者尼苏斯","縛夢者尼蘇斯")
    add("Old Gloomlurker","老暮暗潜伏者","老暮暗潛伏者")
    add("Ravus","拉乌斯","拉烏斯")
    add("Sylvestris Dusksong","希尔维斯翠丝·暮歌","希爾維斯翠絲·暮歌")
    add("The Ravenian","拉文尼亚","拉文尼亞")
    add("Tor'Rel","托瑞尔","托瑞爾")
    add("Tracker Stillwind","追踪者静风","追蹤者靜風")
    add("Trash","小怪","小怪")
    add("Tribute","贡品宝箱","貢品寶箱")
    add("Vaelorian","维洛里安","維洛里安")
    add("Valdrus Blackthorne","瓦尔德鲁斯·黑棘","瓦爾德魯斯·黑棘")
    add("Vitrix","维特里克斯","維特里克斯")
    add("Well of Sorrow","悲伤之井","悲傷之井")
    add("World Drop","世界掉落","世界掉落")
    add("Alcaz Prison","奥卡兹监狱","奧卡茲監獄")
    add("Alterac Mountains","奥特兰克山脉","奧特蘭克山脈")
    add("Alterac Valley","奥特兰克山谷","奧特蘭克山谷")
    add("Blackmaw Hold","黑喉要塞","黑喉要塞")
    add("Blackrock Depths","黑石深渊","黑石深淵")
    add("Blackrock Spire","黑石塔","黑石塔")
    add("Dire Maul","厄运之槌","厄運之槌")
    add("Hyjal Summit","海加尔山之巅","海加爾山之巔")
    add("Ironforge","铁炉堡","鐵爐堡")
    add("Maraudon","玛拉顿","瑪拉頓")
    add("Mount Hyjal","海加尔山","海加爾山")
    add("Onyxia's Lair","奥妮克希亚的巢穴","奧妮克希亞的巢穴")
    add("Orgrimmar","奥格瑞玛","奧格瑪")
    add("Riverglades","河谷林地","河谷林地")
    add("Scholomance","通灵学院","通靈學院")
    add("Stranglethorn Vale","荆棘谷","荊棘谷")
    add("Stratholme","斯坦索姆","斯坦索姆")
    add("The Barrow Deeps","深穴","深穴")
    add("The Shaper's Terrace","塑造者之台","塑造者之臺")
    add("Uldaman","奥达曼","奧達曼")
    add("Dala Fairmaw","达拉·美颚","達拉·美顎")
    add("Deliana","德莉亚娜","德莉亞娜")
    add("Gaelden Hammersmith","盖尔丁·哈默史密斯","蓋爾丁·哈默史密斯")
    add("Grunnda Wolfheart","格伦达·狼心","格倫達·狼心")
    add("Jekyll Flandring","耶克里·弗兰德林","耶克里·弗蘭德林")
    add("Mokvar","莫克瓦尔","莫克瓦爾")
    add("Pix Xizzix","皮克斯·希克希克斯","皮克斯·希克希克斯")
    add("Thanthaldis Snowgleam","塔萨迪斯·雪光","塔薩迪斯·雪光")
    add("The Watchers","守望者","看守者")
    add("Unfinished Gordok Business","未完的戈多克事务","未完的戈多克事務")
    add("Divino-matic Rod","探水棒","探水棒")
    add("Saving Sharpbeak","拯救沙普比克","拯救沙普比克")
    add("Strange Sources","奇怪的源头","奇怪的源頭")
    add("Warlord's Command","高图斯的命令","高圖斯的命令")
    add("For The Horde!","为部落而战！","為部落而戰！")
    add("Maxwell's Mission","麦克斯韦尔的任务","麥克斯韋爾的任務")
    add("General Drakkisath's Demise","达基萨斯将军之死","達基薩斯將軍之死")
    add("Aurius' Reckoning","奥里克斯的清算","奧里克斯的清算")
    add("Legplates of the Chromatic Defier","多彩挑战者腿甲","多彩挑戰者腿甲")
    add("The Active Agent","活跃的探子","活躍的探子")
    add("In Dreams","在梦中","在夢中")
    add("The Legend of Korrak","科尔拉克的传说","科爾拉克的傳說")
    add("Korrak the Bloodrager","血怒者科尔拉克","血怒者科爾拉克")
    add("The Treasure of the Shen'dralar","辛德拉的宝藏","辛德拉的寶藏")
    add("Lethtendris's Web","蕾瑟塔蒂丝的网","蕾瑟塔蒂絲的網")
    add("For All To See","万众敬仰","萬眾敬仰")
    add("Celebrating Good Times","庆祝胜利","慶祝勝利")
    add("The Greatest Race of Hunters","最伟大的猎手","最偉大的獵手")
    add("WANTED: Vile Priestess Hexx and Her Minions","通缉：邪恶祭司海克斯和她的爪牙","通緝：邪惡祭司海克斯和她的爪牙")
    add("Job Opening: Guard Captain of Revantusk Village","招募：恶齿村卫兵队长","招募：惡齒村衛兵隊長")
    add("Darkmoon Elementals Deck","暗月元素套牌","暗月元素套牌")
    add("The Green Drake","绿色幼龙","綠色幼龍")
    add("Hero of the Stormpike","雷矛英雄","雷矛英雄")
    add("Hero of the Frostwolf","霜狼英雄","霜狼英雄")
    add("Your Final Reward","最终的奖励","最終的獎勵")
    add("Falrin's Vendetta","法尔林的复仇","法爾林的復仇")
    add("Blackmaw Reclamation","夺回黑喉要塞","奪回黑喉要塞")
    add("Bait the Beast","引诱野兽","引誘野獸")
    add("Work Well Done","干得漂亮","幹得漂亮")
    add("Mapping the Way Forward","绘制前路","繪製前路")
    add("Sunken Temple","沉没的神庙","沉沒的神廟")
    add("Jammal'an the Prophet","预言者迦玛兰","預言者迦瑪蘭")
    add("Emperor Dagran Thaurissan","达格兰·索瑞森大帝","達格蘭·索瑞森大帝")
    add("The Beast","比斯巨兽","比斯巨獸")
    add("Immol'thar","伊莫塔尔","伊莫塔爾")
    add("Guard Mol'dar","卫兵摩尔达","衛兵摩爾達")
    add("Guard Slip'kik","卫兵斯里基克","衛兵斯里基克")
    add("Nerub'enkan","奈鲁布恩坎","奈魯布恩坎")
    add("1200 Tickets - Amulet of the Darkmoon","1200张奖券 - 暗月护符","1200張獎券 - 暗月護符")
    add("Mor Grayhoof","莫尔·灰蹄","莫爾·灰蹄")
    add("Tarnished Treasures","失色的宝藏","失色的寶藏")
    add("Venomridge","毒脊","毒脊")
    add("Withermaw","凋喉","凋喉")
    add("Blackmaw Behemoth","黑喉巨兽","黑喉巨獸")
    add("1200 Tickets - Orb of the Darkmoon","1200张奖券 - 暗月宝珠","1200張獎券 - 暗月寶珠")
    add("A Better Ingredient","更好的材料","更好的材料")
    add("A Revenge Now Bitter","苦涩的复仇","苦澀的復仇")
    add("A Taste of Flame","烈焰精华","烈焰精華")
    add("Alzzin the Wildshaper","奥兹恩","奧茲恩")
    add("Ambassador Flamelash","弗莱拉斯大使","弗萊拉斯大使")
    add("Aquatic Form","水栖形态","水棲形態")
    add("Archivist Galford","档案管理员加尔福特","檔案管理員加爾福特")
    add("Armaments of War","战争军备","戰爭軍備")
    add("Avatar of Hakkar","哈卡的化身","哈卡的化身")
    add("Azshara","艾萨拉","艾薩拉")
    add("Baroness Anastari","安娜丝塔丽男爵夫人","安娜絲塔麗男爵夫人")
    add("Biding Our Time","静候时机","靜候時機")
    add("Black Guard Swordsmith","黑衣守卫铸剑师","黑衣守衛鑄劍師")
    add("Blackmaw Headhunter","黑喉猎头者","黑喉獵頭者")
    add("Blackmaw Thrall","黑喉奴仆","黑喉奴僕")
    add("Blazeroar","焰吼","焰吼")
    add("Blood of Morphaz","摩弗拉斯之血","摩弗拉斯之血")
    add("Bloodmaster's Ring","血主之戒","血主之戒")
    add("Bonesnout the Unbroken","不屈者骨吻","不屈者骨吻")
    add("Bossman Toof","工头图夫","工頭圖夫")
    add("Breastplate of Bloodthirst","嗜血胸甲","嗜血胸甲")
    add("Breastplate of the Chromatic Flight","多彩巨龙胸甲","多彩巨龍胸甲")
    add("Call of Fire","火焰的召唤","火焰的召喚")
    add("Captain Dreadrise","恐潮船长","恐潮船長")
    add("Captain Kromcrush","克罗卡斯","克羅卡斯")
    add("Celebras the Cursed","被诅咒的塞雷布拉斯","被詛咒的塞雷布拉斯")
    add("Celestial Power","星界之力","星界之力")
    add("Chest of The Seven","七贤宝箱","七賢寶箱")
    add("Cinder","烬火","燼火")
    add("Codex of Defense","防御宝典","防禦寶典")
    add("Council of Thorns","荆棘议会","荊棘議會")
    add("Crimson Hammersmith","红衣铸锤师","紅衣鑄錘師")
    add("Crowd Pummeler 9-60","群体打击者9-60","羣體打擊者9-60")
    add("Crystal Fang","水晶之牙","水晶之牙")
    add("Crystalline Elements","水晶元素","水晶元素")
    add("Da Voodoo","巫毒","巫毒")
    add("Dark Coffer","黑暗宝箱","黑暗寶箱")
    add("Darkmoon Beast Deck","暗月野兽套牌","暗月野獸套牌")
    add("Darkshore","黑海岸","黑海岸")
    add("Deadliest Catch","最危险的猎物","最危險的獵物")
    add("Death Knight Darkreaver","死亡骑士达克雷尔","死亡騎士達克雷爾")
    add("Del'lynar Songwood","德莉纳尔·歌木","德莉納爾·歌木")
    add("Destroy Morphaz","消灭摩弗拉斯","消滅摩弗拉斯")
    add("Digestible Research","易于消化的研究","易於消化的研究")
    add("Drawing Down the Malevolent","引出恶意","引出惡意")
    add("Dreamscythe","德姆塞卡尔","德姆塞卡爾")
    add("Drum Up Trouble","击鼓惹事","擊鼓惹事")
    add("Dustwraith","灰尘怨灵","灰塵怨靈")
    add("Earthen Rocksmasher","土灵碎石者","土靈碎石者")
    add("Eastern Plaguelands","东瘟疫之地","東瘟疫之地")
    add("Eastsea Musketeer","东海火枪手","東海火槍手")
    add("Elder Shaman Bloodmane","长者萨满血鬃","長者薩滿血鬃")
    add("Essence of Seeping Slimes","渗漏软泥怪的精华","滲漏軟泥怪的精華")
    add("Ezra Grimm","埃兹拉·格里姆","埃茲拉·格里姆")
    add("Fineous Darkvire","弗诺斯·达克维尔","弗諾斯·達克維爾")
    add("Forging the Mightstone","铸造力量之石","鑄造力量之石")
    add("Frost Shock and You","冰霜震击与你","冰霜震擊與你")
    add("Gahz'rilla","加兹瑞拉","加茲瑞拉")
    add("Garona: A Study on Stealth and Treachery","迦罗娜：潜行与诡计研究","迦羅娜：潛行與詭計研究")
    add("General Angerforge","安格弗将军","安格弗將軍")
    add("Ghostmaw","幽喉","幽喉")
    add("Gizrul the Slavener","奴役者基兹鲁尔","奴役者基茲魯爾")
    add("Gnomeregan","诺莫瑞根","諾莫瑞根")
    add("Golem Lord Argelmach","傀儡统帅阿格曼奇","傀儡統帥阿格曼奇")
    add("Goraluk Anvilcrack","古拉鲁克","古拉魯克")
    add("Gorosh the Dervish","修行者高罗什","修行者高羅什")
    add("Greater Friend of the Library","图书馆的挚友","圖書館的摯友")
    add("Grimlok","格瑞姆洛克","格瑞姆洛克")
    add("Guzzler","黑铁酒吧","黑鐵酒吧")
    add("Gyth","盖斯","蓋斯")
    add("Harnessing Shadows","束缚之影","束縛之影")
    add("Hazzas","哈扎斯","哈扎斯")
    add("Head Scratcher","挠头难题","撓頭難題")
    add("Hearthsinger Forresten","弗雷斯特恩","弗雷斯特恩")
    add("Hidden Treasures","隐藏的宝藏","隱藏的寶藏")
    add("High Inquisitor Fairbanks","大检察官法尔班克斯","大檢察官法爾班克斯")
    add("High Inquisitor Whitemane","大检察官怀特迈恩","大檢察官懷特邁恩")
    add("Highlord Omokk","欧莫克大王","歐莫克大王")
    add("Holy Bologna: What the Light Won't Tell You","圣光不会告诉你的事情","聖光不會告訴你的事情")
    add("Houndmaster Grebmar","驯犬者格雷布玛尔","馴犬者格雷布瑪爾")
    add("Hurley Blackbreath","霍尔雷·黑须","霍爾雷·黑鬚")
    add("Hydrospawn","海多斯博恩","海多斯博恩")
    add("Impaan the Imprisoner","囚禁者因潘","囚禁者因潘")
    add("In the Name of the Light","以圣光之名","以聖光之名")
    add("Into The Scarlet Monastery","深入血色修道院","深入血色修道院")
    add("It's Dangerous to Go Alone","孤身一人很危险","孤身一人很危險")
    add("Jandice Barov","詹迪斯·巴罗夫","詹迪斯·巴羅夫")
    add("Jed Runewatcher","杰德","傑德")
    add("King Op","欧普大王","歐普大王")
    add("Kormok","库尔莫克","庫爾莫克")
    add("Krol'dok Stronghold","克罗尔多克要塞","克羅爾多克要塞")
    add("Kroshius' Infernal Core","克罗苏斯的恶魔之核","克羅蘇斯的惡魔之核")
    add("Lethtendris","蕾瑟塔蒂丝","蕾瑟塔蒂絲")
    add("Lord Roccor","洛考尔","洛考爾")
    add("Lord Sinslayer","罪灭领主","罪滅領主")
    add("Lost Thunderbrew Recipe","遗失的雷酒秘方","遺失的雷酒祕方")
    add("Mage's Wand","法师的魔杖","法師的魔杖")
    add("Magister Kalendris","卡雷迪斯镇长","卡雷迪斯鎮長")
    add("Magmus","玛格姆斯","瑪格姆斯")
    add("Malor the Zealous","狂热的玛洛尔","狂熱的瑪洛爾")
    add("Marduk Blackpool","马杜克·布莱克波尔","馬杜克·布萊克波爾")
    add("Meddlesome Mages","多管闲事的法师","多管閒事的法師")
    add("Moonglade","月光林地","月光林地")
    add("Mopes","莫普斯","莫普斯")
    add("Mordresh Fire Eye","火眼莫德雷斯","火眼莫德雷斯")
    add("Morphaz","摩弗拉斯","摩弗拉斯")
    add("Multiple NPCs","多个首领或怪物","多個首領或怪物")
    add("Nanaya","娜娜雅","娜娜雅")
    add("Nekrum Gutchewer","耐克鲁姆","耐克魯姆")
    add("Ok'thor the Breaker","破坏者奥科索尔","破壞者奧科索爾")
    add("Operation: Death to Angerforge","行动：击杀安格弗","行動：擊殺安格弗")
    add("Order Must Be Restored","重铸秩序","重鑄秩序")
    add("Panic at the Digsite","挖掘场的恐慌","挖掘場的恐慌")
    add("Phalanx","法拉克斯","法拉克斯")
    add("Plugger Spazzring","普拉格","普拉格")
    add("Princess Moira Bronzebeard","茉艾拉·铜须公主","茉艾拉·銅須公主")
    add("Pusillin","普希林","普希林")
    add("Pyromancer Loregrain","控火师罗格雷恩","控火師羅格雷恩")
    add("Quartermaster Zigris","军需官兹格雷斯","軍需官茲格雷斯")
    add("Ramstein","拉姆斯登","拉姆斯登")
    add("Ramstein the Gorger","吞咽者拉姆斯登","吞嚥者拉姆斯登")
    add("Razorfen Downs","剃刀高地","剃刀高地")
    add("Restoring the Necklace","修复项链","修復項鍊")
    add("Return to Jereman","返回杰雷曼处","返回傑雷曼處")
    add("Rig Wars","设备之战","設備之戰")
    add("Rotgrip","洛特格里普","洛特格里普")
    add("Ruuzlu","卢兹鲁","盧茲魯")
    add("Scarlet Abbot","血色修道院院长","血色修道院院長")
    add("Scarlet Monastery","血色修道院","血色修道院")
    add("Shade of Eranikus","伊兰尼库斯的阴影","伊蘭尼庫斯的陰影")
    add("Shards of the Felvine","魔藤碎片","魔藤碎片")
    add("Shaw Needs To Know","向肖尔报告","向肖爾報告")
    add("Silithus","希利苏斯","希利蘇斯")
    add("Skul","斯库尔","斯庫爾")
    add("Snowtalon","雪爪","雪爪")
    add("Solakar Flamewreath","索拉卡·火冠","索拉卡·火冠")
    add("Soldier's Solace","士兵的慰藉","士兵的慰藉")
    add("Sothos and Jarien's Heirlooms","索托斯和亚雷恩的传家宝","索托斯和亞雷恩的傳家寶")
    add("Spirestone Butcher","尖石屠夫","尖石屠夫")
    add("Spirestone Lord Magus","尖石首席法师","尖石首席法師")
    add("Stonespine","石脊","石脊")
    add("Stormwind City","暴风城","暴風城")
    add("The Arcanist's Cookbook","奥法师的食谱","奧法師的食譜")
    add("The Argent Hold","银色要塞","銀色要塞")
    add("The Azure Key","碧蓝钥匙","碧藍鑰匙")
    add("The Completed Orb of Dar'Orahil","达奥拉赫宝珠","達奧拉赫寶珠")
    add("The Darkreaver Menace","达克雷尔的威胁","達克雷爾的威脅")
    add("The Drowned City","沉没之城","沉沒之城")
    add("The Dying Ancients","垂死的古树","垂死的古樹")
    add("The Emerald Dream...","翡翠梦境……","翡翠夢境……")
    add("The Essence of Eranikus","伊兰尼库斯精华","伊蘭尼庫斯精華")
    add("The Forging of Quel'Serrar","铸造奎尔塞拉","鑄造奎爾塞拉")
    add("The God Hakkar","神灵哈卡","神靈哈卡")
    add("The Grand Betrayal","大叛徒","大叛徒")
    add("The Hinterlands","辛特兰","辛特蘭")
    add("The Lich, Ras Frostwhisper","巫妖莱斯·霜语","巫妖萊斯·霜語")
    add("The Light and How To Swing It","圣光之力","聖光之力")
    add("The Love Potion","爱情药水","愛情藥水")
    add("The Pariah's Instructions","贱民的指引","賤民的指引")
    add("The Princess Saved?","公主获救了？","公主獲救了？")
    add("The Princess's Surprise","公主的惊喜","公主的驚喜")
    add("The Questioner","审讯者","審訊者")
    add("The Rise of the Machines","机器的崛起","機器的崛起")
    add("The Scarlet Oracle, Demetria","血色十字军圣者德米提雅","血色十字軍聖者德米提雅")
    add("The Temple of Atal'Hakkar","阿塔哈卡神庙","阿塔哈卡神廟")
    add("Theka the Martyr","殉教者塞卡","殉教者塞卡")
    add("Thrall Needs to Know","向萨尔报告","向薩爾報告")
    add("Tidemistress Ca'zass","潮汐女王卡扎斯","潮汐女王卡扎斯")
    add("Tinkerer Gizlock","工匠吉兹洛克","工匠吉茲洛克")
    add("Titanosaur","泰坦巨龙","泰坦巨龍")
    add("Trolls of a Feather","巨魔的羽毛","巨魔的羽毛")
    add("Un'Goro Crater","安戈洛环形山","安戈洛環形山")
    add("Var'Taka","瓦尔塔卡","瓦爾塔卡")
    add("Varrox Bleakhoof","瓦洛克斯·黯蹄","瓦洛克斯·黯蹄")
    add("Vectus","维克图斯","維克圖斯")
    add("Verek","维雷克","維雷克")
    add("Voodoo Feathers","巫毒羽毛","巫毒羽毛")
    add("Warder Stilgiss","典狱官斯迪尔基斯","典獄官斯迪爾基斯")
    add("Watchman Doomgrip","卫兵杜格瑞普","衛兵杜格瑞普")
    add("Weaver","编织者","編織者")
    add("Western Plaguelands","西瘟疫之地","西瘟疫之地")
    add("Winterfall Activity","冬泉熊怪的活动","冬泉熊怪的活動")
    add("Winterspring","冬泉谷","冬泉谷")
    add("Witch Doctor Zum'rah","巫医祖穆拉恩","巫醫祖穆拉恩")
    add("Yashiro's Windwalk","八代的疾风步","八代的疾風步")
    add("Zephras Isle","泽弗拉斯岛","澤弗拉斯島")
    add("Zerillis","泽雷利斯","澤雷利斯")
    add("Zul'Alai","祖尔阿莱","祖爾阿萊")
    add("Zul'Farrak","祖尔法拉克","祖爾法拉克")
    add("A Lesson in Literacy","识字课","識字課")
    add("The Restless Souls","永不安息的灵魂","永不安息的靈魂")
    add("A Thane's Gratitude","领主的谢意","領主的謝意")
    add("Scroll of Wit","智慧卷轴","智慧卷軸")
end

local function translate(s) return translations[s] or s end
local prefix = {
    use = tr("Use: ","使用：","使用："),
    drop = tr("Drop: ","掉落：","掉落："),
    quest = tr("Quest: ","任务：","任務："),
    soldBy = tr("Vendor: ","商人：","商人："),
    rep = tr("Reputation required: ","声望要求：","聲望要求："),
    crafted = tr("Crafted: ","制造：","製造："),
    pvp = tr("PvP: ","荣誉：","榮譽："),
}
local side = {tr("Alliance","联盟","聯盟"),tr("Horde","部落","部落")}
local standing = {[5]=tr("Friendly","友善","友善"),[6]=tr("Honored","尊敬","尊敬")}
local uncertain = tr(" (unconfirmed)","（待核实）","（待核實）")
local also = tr(" +%d more"," 等%d处"," 等%d處")
local professions = {
    [2]=tr("Blacksmithing","锻造","鍛造"), [3]=tr("Enchanting","附魔","附魔"),
    [4]=tr("Engineering","工程学","工程學"), [8]=tr("Leatherworking","制皮","製皮"),
    [11]=tr("Tailoring","裁缝","裁縫"),
}
local function describe(row, entry, full)
    local kind = row.kind
    local label
    if kind == "crafted" then
        label = professions[row.profession]
        if full then label = label.." #"..row.spellId end
    elseif kind == "rep" then
        label = translate(row.name).." · "..standing[row.repLevel]
    elseif kind == "pvp" then
        label = row.rankGear and tr("Rank gear","荣誉装备","榮譽裝備") or tr("Battlegrounds / honor","战场或荣誉","戰場或榮譽")
    elseif kind == "quest" then
        label = translate(row.name)
        if full then label = label.." #"..row.id end
    else
        label = translate(row.npcName or row.name)
        if entry.reason == "npc_name_id_conflict" then
            label = translate("Grand Crusader Dathrohan").." / "..translate("Balnazzar")
        end
        if row.zone then label = translate(row.zone).." · "..label end
        if row.otherName == "World Drop" then return label end
    end
    if row.faction then label = side[row.faction].." · "..label end
    return prefix[kind]..label
end

local function unescape(value)
    if not value:find("\\", 1, true) then return value end
    return (value:gsub("\\(.)", function(code)
        if code == "n" then return "\n"
        elseif code == "p" then return "|"
        elseif code == "r" then return "\r"
        else return code end
    end))
end

local function decodeRow(line)
    local fields, index = {}, 0
    for part in (line .. "|"):gmatch("(.-)|") do
        index = index + 1
        if part ~= "" then fields[index] = part end
    end
    local row = {}
    if fields[1] then row.kind = unescape(fields[1]) end
    if fields[2] then row.profession = tonumber(fields[2]) end
    if fields[3] then row.spellId = tonumber(fields[3]) end
    if fields[4] then row.name = unescape(fields[4]) end
    if fields[5] then row.repLevel = tonumber(fields[5]) end
    if fields[6] then row.rankGear = true end
    if fields[7] then row.id = tonumber(fields[7]) end
    if fields[8] then row.npcName = unescape(fields[8]) end
    if fields[9] then row.zone = unescape(fields[9]) end
    if fields[10] then row.otherName = unescape(fields[10]) end
    if fields[11] then row.faction = tonumber(fields[11]) end
    return row
end

local function decodeEntry(encoded)
    local review, reason, count, body = encoded:match("^([01]?)|([^|]*)|(%d+)|(.*)$")
    if not count then return end
    local rows, index = {}, 0
    for line in body:gmatch("[^\n]+") do
        index = index + 1
        rows[index] = decodeRow(line)
    end
    return {
        review = review == "1",
        reason = reason ~= "" and unescape(reason) or nil,
        sources = rows,
    }
end

function ns.ForeverSourceCount(id)
    local encoded = ns.ForeverSourceCandidates[id]
    if not encoded then return 0 end
    return tonumber(encoded:match("^[01]?|[^|]*|(%d+)|")) or 0
end

local cache, store = ns.NewGearItemCache()
function ns.FormatForeverSource(id, full)
    local encoded = ns.ForeverSourceCandidates[id]
    if not encoded then return end
    local player = UnitFactionGroup and ns.Readable(UnitFactionGroup("player"))
    local faction = player=="Alliance" and 1 or player=="Horde" and 2 or 0
    local saved = cache[id]
    if not saved or saved.faction ~= faction then
        local entry = decodeEntry(encoded)
        if not entry or #entry.sources == 0 then return end
        local lines, seen, abbreviated = {}, {}, {}
        local first, count = nil, 0
        for _, row in ipairs(entry.sources) do
            local line = describe(row, entry, true)
            if not seen[line] then
                lines[#lines+1], seen[line] = line, true
            end
            if not row.faction or faction==0 or faction==row.faction then
                local short = describe(row, entry, false)
                if not abbreviated[short] then
                    first, count = first or short, count+1
                    abbreviated[short] = true
                end
            end
        end
        first = first or describe(entry.sources[1], entry, false)
        if count > 1 then first = first..also:format(locale:sub(1,2)=="zh" and count or count-1) end
        local note = entry.review and entry.reason~="requirement_only" and uncertain or ""
        saved = {faction=faction, short=first..note, full=table.concat(lines,"\n")..note}
        store(id,saved)
    end
    return full and saved.full or saved.short
end
