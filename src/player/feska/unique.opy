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
# 这张卡已无名额(抽池过滤与在场候选替换共用)。写成布尔宏而不是"已占用数组": 空数组字面量的类型推断不可靠,
#!define feskaTechQuotaFull(upgrade) ((upgrade == Tech_Id.SHIELD and len(shieldTechHolders()) > 0) or (upgrade == Tech_Id.DHARMA and len(feskaDharmaHolders()) > 0) or (upgrade == Tech_Id.ULTIMATE_BOT and feskaUltimateBotFull()) or (upgrade == Tech_Id.DEATH_RATTLE and feskaDeathRattleFull()))
#!define feskaUniqueTechTaken(upgrade) ((upgrade == Tech_Id.SHIELD and len(shieldTechHolders()) > 0) or (upgrade == Tech_Id.DHARMA and len(feskaDharmaHolders()) > 0))
