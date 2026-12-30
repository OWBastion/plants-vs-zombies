#!mainFile "../main.opy"

rule "Players - Round Lead Time Start":
    @Condition isAssemblingHeroes() or isGameInProgress()
    @Condition Current_Wave < waveProgressionLimit()
    @Condition not Is_Attack_Phase

    waitUntil(not isAssemblingHeroes() and isGameInProgress(), 999999986991104)
    destroyAllDummies()
    if Boss_Damage_Modification_Id != null:
        stopDamageModification(Boss_Damage_Modification_Id)
        Boss_Damage_Modification_Id = null
    Boss_Player = null
    Boss_Hero = null
    Boss_Spawned_Wave = 0
    Boss_Ult_Ready_At = 0
    Zombie_Wave_Heroes = random.shuffle(Zombie_Hero_Pool)
    # 属性强化波次起每波选一只小 BOSS, 并让普通僵尸队列首位也是该英雄:
    # BOSS 与普通僵尸共享同一模型名额, 引擎拒绝新模型加载时 BOSS 仍能复制已加载模型入场。
    if Current_Wave + 1 >= BOSS_START_WAVE:
        Boss_Hero = random.choice(BOSS_HERO_POOL)
        Zombie_Wave_Heroes = [Boss_Hero].concat(Zombie_Wave_Heroes.filter(lambda hero: hero != Boss_Hero))
    if Debug_Enabled:
        logToInspector("[波次] 备战开始 第 {0} 波 英雄池 {1} 队列 {2} 队伍1 {3} 备战时长 {4}".format(Current_Wave + 1, len(Zombie_Hero_Pool), len(Zombie_Wave_Heroes), getNumberOfPlayers(Team.1), Wave_Prep_Duration))
    chaseOverTime(Wave_Prep_Time_Left, 0, Wave_Prep_Duration, ChaseTimeReeval.NONE)
    bigMessage(getAllPlayers(), ("最后一波即将开始" if Current_Wave + 1 == waveProgressionLimit() else "第 {0} 波即将开始".format(Current_Wave + 1)))


rule "Players - Round Lead Time End":
    @Condition isGameInProgress()
    @Condition Current_Wave < waveProgressionLimit()
    @Condition not Is_Attack_Phase
    @Condition Wave_Prep_Time_Left <= 0

    if Debug_Enabled:
        logToInspector("[波次] 开波 队伍1 {0} 存活 {1} 普通配额 {2} 队列 {3}".format(getNumberOfPlayers(Team.1), getNumberOfLivingPlayers(Team.1), zombieNormalQuotaNow(), len(Zombie_Wave_Heroes)))
    Current_Wave++
    Wave_Attack_Time_Left = Wave_Attack_Duration
    Wave_Prep_Time_Left = 0
    Is_Attack_Phase = true


rule "Players - Round Attack Start":
    @Condition isGameInProgress()
    @Condition Current_Wave <= waveProgressionLimit()
    @Condition Is_Attack_Phase

    getPlayers(Team.1).clearStatusEffect(Status.INVINCIBLE)
    bigMessage(getAllPlayers(), ("最后一波" if Current_Wave == waveProgressionLimit() else "第 {0} 波进攻".format(Current_Wave)))
    chaseOverTime(Wave_Attack_Time_Left, 0, Wave_Attack_Duration, ChaseTimeReeval.NONE)


rule "Players - Round Attack End":
    @Condition isGameInProgress()
    @Condition Current_Wave < waveProgressionLimit()
    @Condition Is_Attack_Phase

    waitUntil(Wave_Attack_Time_Left <= 0, Wave_Attack_Duration * 2)
    Wave_Attack_Time_Left = 0
    getPlayers(Team.1).disableRespawn()
    waitUntil(getNumberOfLivingPlayers(Team.1) == 0, 30)
    destroyAllDummies()
    if Boss_Damage_Modification_Id != null:
        stopDamageModification(Boss_Damage_Modification_Id)
        Boss_Damage_Modification_Id = null
    Boss_Player = null
    getPlayers(Team.2).filter(lambda player: not player.isDummy() and len(player.Owned_Tech_Ids) == MAX_TECH_COUNT).Pending_Stat_Upgrade_Count += 1
    Finished_Wave_Count = Current_Wave
    Is_Attack_Phase = false
    Wave_Prep_Time_Left = Wave_Prep_Duration
    if isGameInProgress() and Finished_Wave_Count % Player_Respawn_Wave_Interval == 0:
        getDeadPlayers(Team.2).resurrect()


rule "Players - Final Wave Stop Respawn":
    @Condition isGameInProgress()
    @Condition Is_Attack_Phase
    @Condition Current_Wave == waveProgressionLimit()
    @Condition Wave_Attack_Time_Left == 0

    getPlayers(Team.1).disableRespawn()
