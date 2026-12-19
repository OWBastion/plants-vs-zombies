#!mainFile "../../../main.opy"

# 坚定: 永久护甲池 = 250 + 其余护甲(英雄基础、反应装甲、护甲强化)的 75%。
# 池的创建与清旧在 pools.opy 的 feskaApplySteadfastPool, 本文件只负责缺池与准备阶段触发。
#!define UPGRADE_ROW_STEADFAST ["坚定", "获得 250 点护甲；总护甲额外提高 75%", UPGRADE_KIND_TECH, 0, 1, 0, 0, 0, []]

rule "Feska - Steadfast armor pool":
    @Event eachPlayer
    @Team 2
    @Condition Tech_Id.STEADFAST in eventPlayer.Owned_Tech_Ids
    @Condition eventPlayer.isAlive()
    # 该标签下没有记录即缺池: 选中科技、重生或换英雄后都从这里补建。
    @Condition Temp_Pool_Id.STEADFAST not in eventPlayer.Temp_Pool_Ids

    Target_Player = eventPlayer
    feskaApplySteadfastPool()


rule "Feska - Steadfast armor rebuild":
    @Event eachPlayer
    @Team 2
    @Condition isGameInProgress()
    @Condition Tech_Id.STEADFAST in eventPlayer.Owned_Tech_Ids
    @Condition eventPlayer.isAlive()
    # 进攻阶段条件为假, 每次进入准备阶段时条件重新成立, 整池重建一次。
    @Condition not Is_Attack_Phase

    Target_Player = eventPlayer
    feskaApplySteadfastPool()
