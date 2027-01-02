#!mainFile "../main.opy"

# 本文件先于 ai/boss.opy 编译, BOSS 激活状态清理放在这里供两边共用:
# 停止 BOSS 增伤修改器并清空句柄与当前 BOSS 玩家。波次级状态(Boss_Hero 等)由波次规则另行清理。
def bossClearActive():
    @Name "Boss - clear active"

    if Boss_Damage_Modification_Id != null:
        stopDamageModification(Boss_Damage_Modification_Id)
        Boss_Damage_Modification_Id = null
    Boss_Player = null


rule "Players - Round Lead Time Start":
    @Condition isAssemblingHeroes() or isGameInProgress()
    @Condition Current_Wave < (ENDLESS_WAVE_LIMIT if Endless_Enabled else Total_Wave_Count)
    @Condition not Is_Attack_Phase

    waitUntil(not isAssemblingHeroes() and isGameInProgress(), 999999986991104)
    destroyAllDummies()
    bossClearActive()
    Boss_Hero = null
    Boss_Spawned_Wave = 0
    Zombie_Wave_Heroes = random.shuffle(Zombie_Hero_Pool)
    if Debug_Enabled:
        logToInspector("[波次] 备战开始 第 {0} 波 英雄池 {1} 队列 {2} 队伍1 {3} 备战时长 {4}".format(Current_Wave + 1, len(Zombie_Hero_Pool), len(Zombie_Wave_Heroes), getNumberOfPlayers(Team.1), Wave_Prep_Duration))
    chaseOverTime(Wave_Prep_Time_Left, 0, Wave_Prep_Duration, ChaseTimeReeval.NONE)
    bigMessage(getAllPlayers(), ("最后一波即将开始" if Current_Wave + 1 == (ENDLESS_WAVE_LIMIT if Endless_Enabled else Total_Wave_Count) else "第 {0} 波即将开始".format(Current_Wave + 1)))


rule "Players - Round Lead Time End":
    @Condition isGameInProgress()
    @Condition Current_Wave < (ENDLESS_WAVE_LIMIT if Endless_Enabled else Total_Wave_Count)
    @Condition not Is_Attack_Phase
    @Condition Wave_Prep_Time_Left <= 0

    if Debug_Enabled:
        logToInspector(
            "[波次] 开波 队伍1 {0} 存活 {1} 普通配额 {2} 队列 {3}".format(
                getNumberOfPlayers(Team.1),
                getNumberOfLivingPlayers(Team.1),
                (
                    min(
                        Zombie_Alive_Limit,
                        max(1, ceil(Zombie_Alive_Limit * min(Current_Wave + 1, [Total_Wave_Count, 6, 4, 1][Difficulty_Level]) / [Total_Wave_Count, 6, 4, 1][Difficulty_Level]))
                    )
                    - (1 if Boss_Player != null else 0)
                ),
                len(Zombie_Wave_Heroes)
            )
        )
    Current_Wave++
    Wave_Attack_Time_Left = Wave_Attack_Duration
    Wave_Prep_Time_Left = 0
    Is_Attack_Phase = true


rule "Players - Round Attack Start":
    @Condition isGameInProgress()
    @Condition Current_Wave <= (ENDLESS_WAVE_LIMIT if Endless_Enabled else Total_Wave_Count)
    @Condition Is_Attack_Phase

    getPlayers(Team.1).clearStatusEffect(Status.INVINCIBLE)
    if Boss_Player != null and Boss_Player.isAlive():
        Boss_Player.setKnockbackReceived(100)
    bigMessage(getAllPlayers(), ("最后一波" if Current_Wave == (ENDLESS_WAVE_LIMIT if Endless_Enabled else Total_Wave_Count) else "第 {0} 波进攻".format(Current_Wave)))
    chaseOverTime(Wave_Attack_Time_Left, 0, Wave_Attack_Duration, ChaseTimeReeval.NONE)


rule "Players - Round Attack End":
    @Condition isGameInProgress()
    @Condition Current_Wave < (ENDLESS_WAVE_LIMIT if Endless_Enabled else Total_Wave_Count)
    @Condition Is_Attack_Phase

    # BOSS 存活时即使倒计时归零也不结束本波, 等 BOSS 阵亡后再停止复活并清场; 超时上限放到无限避免兜底提前结算。
    waitUntil(Wave_Attack_Time_Left <= 0 and (Boss_Player == null or not Boss_Player.hasSpawned()) and getTotalTimeElapsed() >= Boss_Revive_Until, 999999986991104)
    Wave_Attack_Time_Left = 0
    getPlayers(Team.1).disableRespawn()
    waitUntil(getNumberOfLivingPlayers(Team.1) == 0, 30)
    destroyAllDummies()
    bossClearActive()
    getPlayers(Team.2).filter(lambda player: not player.isDummy() and len(player.Owned_Tech_Ids) == MAX_TECH_COUNT).Pending_Stat_Upgrade_Count += 1
    Finished_Wave_Count = Current_Wave
    Is_Attack_Phase = false
    Wave_Prep_Time_Left = Wave_Prep_Duration
    if isGameInProgress() and Finished_Wave_Count % Player_Respawn_Wave_Interval == 0:
        getDeadPlayers(Team.2).resurrect()


rule "Players - Final Wave Stop Respawn":
    @Condition isGameInProgress()
    @Condition Is_Attack_Phase
    @Condition Current_Wave == (ENDLESS_WAVE_LIMIT if Endless_Enabled else Total_Wave_Count)
    @Condition Wave_Attack_Time_Left == 0
    @Condition Boss_Player == null or not Boss_Player.hasSpawned()
    @Condition getTotalTimeElapsed() >= Boss_Revive_Until

    getPlayers(Team.1).disableRespawn()
