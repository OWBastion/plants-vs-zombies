#!mainFile "../../../main.opy"

#!define UPGRADE_ROW_STEADFAST ["坚定", "获得 250 点护甲；总护甲额外提高 75%", UPGRADE_KIND_TECH, 0, 1, 0, 0, 0, []]

rule "Feska - Steadfast armor pool":
    @Event eachPlayer
    @Team 2
    @Condition Tech_Id.STEADFAST in eventPlayer.Owned_Tech_Ids
    @Condition eventPlayer.isAlive()
    @Condition Temp_Pool_Id.STEADFAST not in eventPlayer.Temp_Pool_Ids

    Target_Player = eventPlayer
    feskaApplySteadfastPool()


rule "Feska - Steadfast armor rebuild":
    @Event eachPlayer
    @Team 2
    @Condition isGameInProgress()
    @Condition Tech_Id.STEADFAST in eventPlayer.Owned_Tech_Ids
    @Condition eventPlayer.isAlive()
    @Condition not Is_Attack_Phase

    Target_Player = eventPlayer
    feskaApplySteadfastPool()
