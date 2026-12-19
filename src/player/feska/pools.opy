#!mainFile "../../main.opy"

# 共用临时生命池表。调用前必须先把目标玩家赋给全局 Target_Player;
# 入参用 Temp_Pool_Tag / Temp_Pool_Amount / Temp_Pool_Expire 传递(OverPy 子程序没有参数)。
#
# 一条记录 = 一个池。整池重建型来源(光子护盾/血肉再生/反应装甲/坚定)先按标签清旧记录再加;
# 叠加型来源(痛苦疗愈每次受击)直接追加, 由 "Feska - Temp pool expiry" 逐条移除。

def feskaAddTempPool():
    @Name "Feska - add temp pool"

    # 先判存活: addHealthPool 对死亡玩家无效, 记下来的会是空句柄, 到期移除时才炸。
    if Target_Player.isAlive():
        # 类型必须内联。每个分支只负责建池, 记账统一放在后面。
        if Temp_Pool_Tag == Temp_Pool_Id.SHIELD:
            Target_Player.addHealthPool(Health.SHIELDS, Temp_Pool_Amount, true, false)
        elif Temp_Pool_Tag == Temp_Pool_Id.FLESH_REGENERATION:
            # 不可恢复: 被打掉的部分不会回血, 池随伤害缩小直至消失。
            Target_Player.addHealthPool(Health.NORMAL, Temp_Pool_Amount, false, false)
        elif Temp_Pool_Tag == Temp_Pool_Id.REACTIVE:
            Target_Player.addHealthPool(Health.ARMOR, Temp_Pool_Amount, true, false)
        elif Temp_Pool_Tag == Temp_Pool_Id.STEADFAST:
            Target_Player.addHealthPool(Health.ARMOR, Temp_Pool_Amount, true, false)
        elif Temp_Pool_Tag == Temp_Pool_Id.PAINFUL_HEALING:
            Target_Player.addHealthPool(Health.NORMAL, Temp_Pool_Amount, true, false)
        # 上面必须覆盖全部标签。漏配时 getLastCreatedHealthPool() 会拿到上一个池,
        # 记录与实际池不对应, 到期时会误删别的来源。
        Target_Player.Temp_Pool_Ids.append(Temp_Pool_Tag)
        Target_Player.Temp_Pool_Handles.append(getLastCreatedHealthPool())
        Target_Player.Temp_Pool_Expire_At.append(Temp_Pool_Expire)


def feskaClearTempPoolsByTag():
    @Name "Feska - clear temp pools by tag"

    # 数组操作返回副本, 三张表必须同时重组后整体赋回, 否则下标会错位。
    # 未初始化玩家的数组字段还是默认值 0, 先按 Is_Initialized 挡住。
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

    # 重生与换英雄用: 临时池不跨命保留, 科技本身仍留在 Owned_Tech_Ids 里。
    if Target_Player.Is_Initialized:
        for Pool_Index in range(len(Target_Player.Temp_Pool_Handles)):
            removeHealthPool(Target_Player.Temp_Pool_Handles[Pool_Index])
        Target_Player.Temp_Pool_Ids = []
        Target_Player.Temp_Pool_Handles = []
        Target_Player.Temp_Pool_Expire_At = []


def feskaApplySteadfastPool():
    @Name "Feska - apply steadfast armor"

    # 加成只按英雄基础护甲、反应装甲与护甲强化现算, 不读 getMaxHealthOfType:
    # 该读数含自身旧池(移除当帧未反映), 每波重建会把自己再叠进 75% 里无限成长。
    if Tech_Id.STEADFAST in Target_Player.Owned_Tech_Ids and Target_Player.isAlive():
        Temp_Pool_Tag = Temp_Pool_Id.STEADFAST
        feskaClearTempPoolsByTag()
        Temp_Pool_Amount = 250 + ceil((Target_Player.Base_Armor + 25 * Target_Player.Bonus_By_Stat[Stat_Bonus.ARMOR] + (feskaReactiveArmor(Target_Player) if Tech_Id.REACTIVE in Target_Player.Owned_Tech_Ids else 0)) * 0.75)
        Temp_Pool_Expire = 0
        feskaAddTempPool()


def feskaApplyArmorPool():
    @Name "Feska - apply armor pool"

    if Target_Player.Bonus_By_Stat[Stat_Bonus.ARMOR] > 0:
        if Target_Player.Armor_Health_Pool != null:
            removeHealthPool(Target_Player.Armor_Health_Pool)
        Target_Player.addHealthPool(Health.ARMOR, 25 * Target_Player.Bonus_By_Stat[Stat_Bonus.ARMOR], true, false)
        Target_Player.Armor_Health_Pool = getLastCreatedHealthPool()
        # 坚定的 75% 加成基于全部护甲, 护甲强化池变动后重算。
        feskaApplySteadfastPool()


def feskaApplyHeartsteelPool():
    @Name "Feska - apply heartsteel pool"

    if Target_Player.Heartsteel_Flat_Health > 0:
        if Target_Player.Heartsteel_Health_Pool != null:
            removeHealthPool(Target_Player.Heartsteel_Health_Pool)
        Target_Player.addHealthPool(Health.NORMAL, Target_Player.Heartsteel_Flat_Health, true, false)
        Target_Player.Heartsteel_Health_Pool = getLastCreatedHealthPool()


def feskaApplyShieldToPlayer():
    @Name "Feska - apply photon shield"

    if len(shieldTechHolders()) > 0 and Target_Player.isAlive():
        Temp_Pool_Tag = Temp_Pool_Id.SHIELD
        feskaClearTempPoolsByTag()
        Temp_Pool_Amount = ceil(feskaPoolGrowthValue() + feskaMaxHealth(shieldTechHolders()[0]) * 0.15)
        Temp_Pool_Expire = 0
        feskaAddTempPool()


def feskaApplyReactivePool():
    @Name "Feska - apply reactive armor"

    # 护甲量按当前可计入最大生命结算; 池自身不计入 feskaMaxHealth, 重新应用不会自我放大。
    if Tech_Id.REACTIVE in Target_Player.Owned_Tech_Ids and Target_Player.isAlive():
        Temp_Pool_Tag = Temp_Pool_Id.REACTIVE
        feskaClearTempPoolsByTag()
        Temp_Pool_Amount = feskaReactiveArmor(Target_Player)
        Temp_Pool_Expire = 0
        feskaAddTempPool()
        # 反应装甲改变了总护甲, 坚定的 75% 加成跟着重算。
        feskaApplySteadfastPool()


rule "Feska - Temp pool expiry":
    @Event eachPlayer
    @Team 2
    @Condition isGameInProgress()
    # 先判初始化: 未初始化玩家的数组字段还是 0, 不能直接 len()。
    @Condition eventPlayer.Is_Initialized
    @Condition len(eventPlayer.Temp_Pool_Handles) > 0

    # 只处理按时间到期的记录(Expire > 0); 0 表示由来源自己刷新。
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
