#!mainFile "../../main.opy"

# 共用临时生命池表。调用前必须先把目标玩家赋给全局 Target_Player;
# 入参用 Temp_Pool_Tag / Temp_Pool_Amount / Temp_Pool_Expire 传递(OverPy 子程序没有参数)。
# 一条记录 = 一个池。整池重建型来源(光子护盾/血肉再生/反应装甲/坚定)按标签移除旧记录再加;
# 叠加型来源(痛苦疗愈每次受击)直接追加, 由 "Feska - Temp pool expiry" 逐条移除。
# 整池重建只允许在固定触发点发生(每波开始、选牌确认、复活或换英雄), 不再逐帧轮询重建。

def feskaAddTempPool():
    @Name "Feska - add temp pool"

    # 先判存活: addHealthPool 对死亡玩家无效, 记下来的会是空句柄, 到期移除时才炸。
    if Target_Player.isAlive():
        # 同 Health 类型与是否可恢复的标签共用一个 addHealthPool 调用; Health Type 是枚举常量槽, 不能用变量中转。
        if Temp_Pool_Tag == Temp_Pool_Id.SHIELD:
            Target_Player.addHealthPool(Health.SHIELDS, Temp_Pool_Amount, true, false)
        elif Temp_Pool_Tag in [Temp_Pool_Id.REACTIVE, Temp_Pool_Id.STEADFAST]:
            Target_Player.addHealthPool(Health.ARMOR, Temp_Pool_Amount, true, false)
        elif Temp_Pool_Tag == Temp_Pool_Id.PAINFUL_HEALING:
            Target_Player.addHealthPool(Health.NORMAL, Temp_Pool_Amount, true, false)
        elif Temp_Pool_Tag in [Temp_Pool_Id.FLESH_REGENERATION, Temp_Pool_Id.BERSERK]:
            Target_Player.addHealthPool(Health.NORMAL, Temp_Pool_Amount, false, false)
        # 上面必须覆盖全部标签。漏配时 getLastCreatedHealthPool() 会拿到上一个池,
        Target_Player.Temp_Pool_Ids.append(Temp_Pool_Tag)
        Target_Player.Temp_Pool_Handles.append(getLastCreatedHealthPool())
        Target_Player.Temp_Pool_Expire_At.append(Temp_Pool_Expire)


def feskaClearTempPoolsByTag():
    @Name "Feska - clear temp pools by tag"

    # 数组操作返回副本, 三张表必须同时重组后整体赋回, 否则下标会错位。
    if Target_Player.Is_Initialized:
        Temp_Pool_Keep_Ids = []
        Temp_Pool_Keep_Handles = []
        Temp_Pool_Keep_Expire = []
        for Pool_Index in range(len(Target_Player.Temp_Pool_Handles)):
            if Target_Player.Temp_Pool_Ids[Pool_Index] == Temp_Pool_Tag:
                removeHealthPool(Target_Player.Temp_Pool_Handles[Pool_Index])
            else:
                Temp_Pool_Keep_Ids.append(Target_Player.Temp_Pool_Ids[Pool_Index])
                Temp_Pool_Keep_Handles.append(Target_Player.Temp_Pool_Handles[Pool_Index])
                Temp_Pool_Keep_Expire.append(Target_Player.Temp_Pool_Expire_At[Pool_Index])
        Target_Player.Temp_Pool_Ids = Temp_Pool_Keep_Ids
        Target_Player.Temp_Pool_Handles = Temp_Pool_Keep_Handles
        Target_Player.Temp_Pool_Expire_At = Temp_Pool_Keep_Expire


def feskaClearAllTempPools():
    @Name "Feska - clear all temp pools"

    if Target_Player.Is_Initialized:
        for Pool_Index in range(len(Target_Player.Temp_Pool_Handles)):
            removeHealthPool(Target_Player.Temp_Pool_Handles[Pool_Index])
        Target_Player.Temp_Pool_Ids = []
        Target_Player.Temp_Pool_Handles = []
        Target_Player.Temp_Pool_Expire_At = []


def feskaApplySteadfastPool():
    @Name "Feska - apply steadfast armor"

    # 加成只按英雄基础护甲、反应装甲与护甲强化现算, 不读 getMaxHealthOfType:
    if Tech_Id.STEADFAST in Target_Player.Owned_Tech_Ids and Target_Player.isAlive():
        Temp_Pool_Tag = Temp_Pool_Id.STEADFAST
        feskaClearTempPoolsByTag()
        Temp_Pool_Amount = Target_Player.Base_Armor + 25 * Target_Player.Bonus_By_Stat[Stat_Bonus.ARMOR]
        if Tech_Id.REACTIVE in Target_Player.Owned_Tech_Ids:
            Temp_Pool_Amount += ceil(
                100
                + (
                    Target_Player.Base_Max_Health * (100 + Target_Player.Bonus_By_Stat[Stat_Bonus.HEALTH]) / 100
                    + Target_Player.Heartsteel_Flat_Health
                    + 25 * Target_Player.Bonus_By_Stat[Stat_Bonus.ARMOR]
                ) * 0.1
            )
        Temp_Pool_Amount = 250 + ceil(Temp_Pool_Amount * 0.75)
        Temp_Pool_Expire = 0
        feskaAddTempPool()


def feskaApplyArmorPool():
    @Name "Feska - apply armor pool"

    if Target_Player.Bonus_By_Stat[Stat_Bonus.ARMOR] > 0:
        if Target_Player.Armor_Health_Pool != null:
            removeHealthPool(Target_Player.Armor_Health_Pool)
        Target_Player.addHealthPool(Health.ARMOR, 25 * Target_Player.Bonus_By_Stat[Stat_Bonus.ARMOR], true, false)
        Target_Player.Armor_Health_Pool = getLastCreatedHealthPool()


def feskaApplyHeartsteelPool():
    @Name "Feska - apply heartsteel pool"

    if Target_Player.Heartsteel_Flat_Health > 0:
        if Target_Player.Heartsteel_Health_Pool != null:
            removeHealthPool(Target_Player.Heartsteel_Health_Pool)
        Target_Player.addHealthPool(Health.NORMAL, Target_Player.Heartsteel_Flat_Health, true, false)
        Target_Player.Heartsteel_Health_Pool = getLastCreatedHealthPool()


def feskaApplyShieldToPlayer():
    @Name "Feska - apply photon shield"

    # 护盾只作用于持有者本人, 金额按持有者自己的最大生命计算。
    if Tech_Id.SHIELD in Target_Player.Owned_Tech_Ids and Target_Player.isAlive():
        Temp_Pool_Tag = Temp_Pool_Id.SHIELD
        feskaClearTempPoolsByTag()
        Temp_Pool_Amount = ceil(
            round(40 + 160 * min(max((Current_Wave - 1) / max((Total_Wave_Count - 1) / 2, 1), 0), 1))
            + (
                Target_Player.Base_Max_Health * (100 + Target_Player.Bonus_By_Stat[Stat_Bonus.HEALTH]) / 100
                + Target_Player.Heartsteel_Flat_Health
                + 25 * Target_Player.Bonus_By_Stat[Stat_Bonus.ARMOR]
            ) * 0.10
        )
        Temp_Pool_Expire = 0
        feskaAddTempPool()


def feskaApplyReactivePool():
    @Name "Feska - apply reactive armor"

    if Tech_Id.REACTIVE in Target_Player.Owned_Tech_Ids and Target_Player.isAlive():
        Temp_Pool_Tag = Temp_Pool_Id.REACTIVE
        feskaClearTempPoolsByTag()
        Temp_Pool_Amount = ceil(
            100
            + (
                Target_Player.Base_Max_Health * (100 + Target_Player.Bonus_By_Stat[Stat_Bonus.HEALTH]) / 100
                + Target_Player.Heartsteel_Flat_Health
                + 25 * Target_Player.Bonus_By_Stat[Stat_Bonus.ARMOR]
            ) * 0.1
        )
        Temp_Pool_Expire = 0
        feskaAddTempPool()


def feskaApplyWavePools():
    @Name "Feska - apply wave pools"

    # 整池重建统一入口: 按当前最大生命/护甲重算, 每个来源先移除自己 tag 的旧池再添加新池。
    # 只由固定触发点调用, 不放进逐帧规则, 避免变身等导致旧句柄失效时反复叠加。
    if Target_Player.isAlive():
        feskaApplyReactivePool()
        feskaApplySteadfastPool()
        feskaApplyShieldToPlayer()


rule "Feska - Temp pool expiry":
    @Event eachPlayer
    @Team 2
    @Condition isGameInProgress()
    @Condition eventPlayer.Is_Initialized
    @Condition len(eventPlayer.Temp_Pool_Handles) > 0

    # 这里用规则自己的 Loop_Index 而不是 Pool_Index: 本规则不调用池表子程序, 不会互相干扰。
    Target_Player = eventPlayer
    Temp_Pool_Keep_Ids = []
    Temp_Pool_Keep_Handles = []
    Temp_Pool_Keep_Expire = []
    for Loop_Index in range(len(eventPlayer.Temp_Pool_Handles)):
        if eventPlayer.Temp_Pool_Expire_At[Loop_Index] > 0 and eventPlayer.Temp_Pool_Expire_At[Loop_Index] <= getTotalTimeElapsed():
            removeHealthPool(eventPlayer.Temp_Pool_Handles[Loop_Index])
        else:
            Temp_Pool_Keep_Ids.append(eventPlayer.Temp_Pool_Ids[Loop_Index])
            Temp_Pool_Keep_Handles.append(eventPlayer.Temp_Pool_Handles[Loop_Index])
            Temp_Pool_Keep_Expire.append(eventPlayer.Temp_Pool_Expire_At[Loop_Index])
    eventPlayer.Temp_Pool_Ids = Temp_Pool_Keep_Ids
    eventPlayer.Temp_Pool_Handles = Temp_Pool_Keep_Handles
    eventPlayer.Temp_Pool_Expire_At = Temp_Pool_Keep_Expire
    wait(0.25, Wait.ABORT_WHEN_FALSE)
    if ruleCondition:
        loop()
