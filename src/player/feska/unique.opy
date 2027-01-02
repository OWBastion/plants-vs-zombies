#!mainFile "../../main.opy"

# 注意: 本版本的 def 不支持带返回值的 return, 需要取值的地方用全局量或宏, 不要写成子程序。

# 持有某科技的真人玩家列表; 限量名单与名额上限集中在下方的 FESKA_LIMITED_TECH_IDS / FESKA_LIMITED_TECH_CAP。
#!define feskaTechHolders(upgrade) getPlayers(Team.2).filter(lambda player: not player.isDummy() and upgrade in player.Owned_Tech_Ids)
#!define feskaDharmaHolders() feskaTechHolders(Tech_Id.DHARMA)
#!define feskaAliveDharmaHolders() feskaDharmaHolders().filter(lambda player: player.isAlive())
# 抽池过滤、单卡替换与选走后替换他人手牌都从这一份名单派生, 新增限量科技只改名单与上限。
#!define FESKA_LIMITED_TECH_IDS [Tech_Id.SHIELD, Tech_Id.DHARMA, Tech_Id.ULTIMATE_BOT, Tech_Id.DEATH_RATTLE, Tech_Id.INFERNAL_CONDUIT]
#!define FESKA_LIMITED_TECH_CAP(upgrade) (1 if upgrade in [Tech_Id.SHIELD, Tech_Id.DHARMA] else 2)
# 这张卡已无名额(抽池过滤与在场单卡替换共用)。写成布尔宏而不是"已占用数组": 空数组字面量的类型推断不可靠,
#!define feskaTechQuotaFull(upgrade) (upgrade in FESKA_LIMITED_TECH_IDS and len(feskaTechHolders(upgrade)) >= FESKA_LIMITED_TECH_CAP(upgrade))
# 受名额限制的科技: 被选走一张就可能让其他玩家手里的同一张失效。
#!define feskaTechIsLimited(upgrade) (upgrade in FESKA_LIMITED_TECH_IDS)
# 与已持有科技互斥的组合: 回归基本功 vs 我按Q辣/绝对零度, 循环往复 vs 无限循环往复。
# 抽池过滤与确认卡片共用这一份, 被过滤掉的组合与确认时拒绝的组合不会走偏。
#!define feskaTechConflict(p, upgrade) (((upgrade == Tech_Id.NO_ULTIMATE and (Tech_Id.ULTIMATE_CHARGE in p.Owned_Tech_Ids or Tech_Id.FREEZE_ALL in p.Owned_Tech_Ids)) or (upgrade in [Tech_Id.FREEZE_ALL, Tech_Id.ULTIMATE_CHARGE] and Tech_Id.NO_ULTIMATE in p.Owned_Tech_Ids) or (upgrade == Tech_Id.COOLDOWN_LOOP and Tech_Id.COOLDOWN_LOOP_GROWTH in p.Owned_Tech_Ids) or (upgrade == Tech_Id.COOLDOWN_LOOP_GROWTH and Tech_Id.COOLDOWN_LOOP in p.Owned_Tech_Ids)))
# 英雄资格判定集中在这里: 技能强化的英雄池列、近战/辅助限定科技、生命值科技英雄池、炼狱熔硫英雄池, 以及半藏不吃大招工具人、飞天猫不吃弹匣类科技、多种弹药英雄不吃一板一眼、无法暴击英雄不吃暴击类科技。
# 基池构建、单卡替换与确认阶段共用这一份, 避免各抽池路径各写一份过滤。
#!define feskaTechHeroAllowed(hero, upgrade) ((Upgrade_Catalog[upgrade][UPGRADE_COLUMN_KIND] != UPGRADE_KIND_SKILL or hero in Upgrade_Catalog[upgrade][UPGRADE_COLUMN_HERO_POOL]) and (hero in FESKA_BLOODBATH_HERO_POOL or upgrade not in [Tech_Id.BLOODBATH, Tech_Id.ARMOR_IMPACT]) and (hero in FESKA_MERCY_STRIKE_HERO_POOL or upgrade != Tech_Id.MERCY_STRIKE) and (upgrade not in FESKA_HEALTH_TECH_IDS or hero in FESKA_HEALTH_TECH_HERO_POOL) and (hero in FESKA_CONDUIT_HERO_POOL or upgrade != Tech_Id.INFERNAL_CONDUIT) and (hero != Hero.HANZO or upgrade != Tech_Id.ULTIMATE_BOT) and (hero != Hero.JETPACK_CAT or upgrade not in [Tech_Id.METHODICAL, Tech_Id.SILVER_BULLET]) and (hero not in FESKA_MULTI_AMMO_HERO_POOL or upgrade != Tech_Id.METHODICAL) and (hero not in FESKA_NO_CRIT_HERO_POOL or upgrade not in [Tech_Id.CRIT, Tech_Id.NIMBLE_STRIKE]))
# 这张牌对当前英雄或当前名额已不合法; 发牌后只剔除并替换这一张, 不重发整手牌。
#!define feskaTechCardInvalid(hero, upgrade) (not feskaTechHeroAllowed(hero, upgrade) or feskaTechQuotaFull(upgrade))
