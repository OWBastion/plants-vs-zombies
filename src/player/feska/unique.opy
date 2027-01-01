#!mainFile "../../main.opy"

# 注意: 本版本的 def 不支持带返回值的 return, 需要取值的地方用全局量或宏, 不要写成子程序。

#!define feskaDharmaHolders() getPlayers(Team.2).filter(lambda player: not player.isDummy() and Tech_Id.DHARMA in player.Owned_Tech_Ids)
#!define feskaAliveDharmaHolders() feskaDharmaHolders().filter(lambda player: player.isAlive())
#!define FESKA_ULTIMATE_BOT_MAX_HOLDERS 2
#!define feskaUltimateBotHolders() getPlayers(Team.2).filter(lambda player: not player.isDummy() and Tech_Id.ULTIMATE_BOT in player.Owned_Tech_Ids)
#!define feskaUltimateBotFull() (len(feskaUltimateBotHolders()) >= FESKA_ULTIMATE_BOT_MAX_HOLDERS)
#!define FESKA_DEATH_RATTLE_MAX_HOLDERS 2
#!define feskaDeathRattleHolders() getPlayers(Team.2).filter(lambda player: not player.isDummy() and Tech_Id.DEATH_RATTLE in player.Owned_Tech_Ids)
#!define feskaDeathRattleFull() (len(feskaDeathRattleHolders()) >= FESKA_DEATH_RATTLE_MAX_HOLDERS)
#!define FESKA_CONDUIT_MAX_HOLDERS 2
#!define feskaConduitHolders() getPlayers(Team.2).filter(lambda player: not player.isDummy() and Tech_Id.INFERNAL_CONDUIT in player.Owned_Tech_Ids)
#!define feskaConduitFull() (len(feskaConduitHolders()) >= FESKA_CONDUIT_MAX_HOLDERS)
# 这张卡已无名额(抽池过滤与在场单卡替换共用)。写成布尔宏而不是"已占用数组": 空数组字面量的类型推断不可靠,
#!define feskaTechQuotaFull(upgrade) ((upgrade == Tech_Id.SHIELD and len(shieldTechHolders()) > 0) or (upgrade == Tech_Id.DHARMA and len(feskaDharmaHolders()) > 0) or (upgrade == Tech_Id.ULTIMATE_BOT and feskaUltimateBotFull()) or (upgrade == Tech_Id.DEATH_RATTLE and feskaDeathRattleFull()) or (upgrade == Tech_Id.INFERNAL_CONDUIT and feskaConduitFull()))
# 受名额限制的科技: 被选走一张就可能让其他玩家手里的同一张失效。
#!define feskaTechIsLimited(upgrade) (upgrade in [Tech_Id.SHIELD, Tech_Id.DHARMA, Tech_Id.ULTIMATE_BOT, Tech_Id.DEATH_RATTLE, Tech_Id.INFERNAL_CONDUIT])
# 英雄资格判定集中在这里: 技能强化的英雄池列、近战/辅助限定科技、生命值科技英雄池、炼狱熔硫英雄池, 以及半藏不吃大招工具人、飞天猫不吃弹匣类科技。
# 基池构建、单卡替换与确认阶段共用这一份, 避免各抽池路径各写一份过滤。
#!define feskaTechHeroAllowed(hero, upgrade) ((Upgrade_Catalog[upgrade][UPGRADE_COLUMN_KIND] != UPGRADE_KIND_SKILL or hero in Upgrade_Catalog[upgrade][UPGRADE_COLUMN_HERO_POOL]) and (hero in FESKA_BLOODBATH_HERO_POOL or upgrade not in [Tech_Id.BLOODBATH, Tech_Id.ARMOR_IMPACT]) and (hero in FESKA_MERCY_STRIKE_HERO_POOL or upgrade != Tech_Id.MERCY_STRIKE) and (upgrade not in FESKA_HEALTH_TECH_IDS or hero in FESKA_HEALTH_TECH_HERO_POOL) and (hero in FESKA_CONDUIT_HERO_POOL or upgrade != Tech_Id.INFERNAL_CONDUIT) and (hero != Hero.HANZO or upgrade != Tech_Id.ULTIMATE_BOT) and (hero != Hero.JETPACK_CAT or upgrade not in [Tech_Id.METHODICAL, Tech_Id.SILVER_BULLET]))
# 这张牌对当前英雄或当前名额已不合法; 发牌后只剔除并替换这一张, 不重发整手牌。
#!define feskaTechCardInvalid(hero, upgrade) (not feskaTechHeroAllowed(hero, upgrade) or feskaTechQuotaFull(upgrade))
