#!mainFile "../../../main.opy"

#!define shieldTechHolders() getPlayers(Team.2).filter(lambda player: not player.isDummy() and Tech_Id.SHIELD in player.Owned_Tech_Ids)

#!define UPGRADE_ROW_SHIELD ["费斯卡光子护盾", "全体队友获得护盾：50～250 点（随波次成长）+ 15% 最大生命值", UPGRADE_KIND_TECH, 1, 1, 0, 0, 0, []]
