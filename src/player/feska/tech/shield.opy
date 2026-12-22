#!mainFile "../../../main.opy"

#!define shieldTechHolders() getPlayers(Team.2).filter(lambda player: not player.isDummy() and Tech_Id.SHIELD in player.Owned_Tech_Ids)

#!define UPGRADE_ROW_SHIELD ["费斯卡光子护盾", "全体队友获得护盾：40～200 点（随波次成长）+ 10% 最大生命值", UPGRADE_KIND_TECH, 1, 1, 0, 0, 0, []]
