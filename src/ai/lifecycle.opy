#!mainFile "../main.opy"

globalvar Zombie_Count_Before_Spawn
globalvar Zombie_Wave_Quota
globalvar Zombie_Refill_Hero_Index

#!define AI_PRELOAD_INTERVAL 0.16

# 普通僵尸数量按 not Is_Boss 过滤: 死亡的 BOSS 尸体在移除前仍占 Team.1 栏位但不应计入普通配额。
# 数量上限由工坊扩展「生成更多机器人」抬高(基础每队 6 只, 扩展 +12), 所以配额直接按设置发满。
# BOSS 在场时共用同一配额(1 只 BOSS + 配额减 1 只普通僵尸); BOSS 未生成时不扣普通配额, 避免白少一只普通僵尸。

# 最多 18 只, 对应「生成更多机器人」扩展上限(基础 6 只 + 扩展 12 只), 配额之外的跳过。
rule "[ai]: Create AI Bot":
    @Condition isGameInProgress()

    while true:
        waitUntil(
            not isAssemblingHeroes()
            and len(getPlayers(Team.1).filter(lambda player: not player.Is_Boss)) < (
                min(
                    Zombie_Alive_Limit,
                    max(
                        1,
                        ceil(
                            Zombie_Alive_Limit * min(Current_Wave if Is_Attack_Phase else Current_Wave + 1, [Total_Wave_Count, 6, 4, 1][Difficulty_Level]) / [Total_Wave_Count, 6, 4, 1][Difficulty_Level]
                        )
                    )
                )
                - (1 if Boss_Player != null else 0)
            )
            and ((Wave_Attack_Time_Left > 10 or (Boss_Player != null and Boss_Player.hasSpawned())) if Is_Attack_Phase else not isAssemblingHeroes()),
            999999986991104
        )
        wait(AI_PRELOAD_INTERVAL)
        Zombie_Wave_Quota = (
            min(
                Zombie_Alive_Limit,
                max(
                    1,
                    ceil(
                        Zombie_Alive_Limit * min(Current_Wave if Is_Attack_Phase else Current_Wave + 1, [Total_Wave_Count, 6, 4, 1][Difficulty_Level]) / [Total_Wave_Count, 6, 4, 1][Difficulty_Level]
                    )
                )
            )
            - (1 if Boss_Player != null else 0)
        )
        if Debug_Enabled:
            logToInspector("[生成] 本波 第 {0} 波 普通配额 {1} 请求英雄 {2}".format(Current_Wave + 1, Zombie_Wave_Quota, Zombie_Wave_Heroes.slice(0, Zombie_Wave_Quota)))
        if len(getPlayers(Team.1).filter(lambda player: not player.Is_Boss)) == 0:
            if Zombie_Wave_Quota > 0:
                createDummy(Zombie_Wave_Heroes[0], Team.1, 0, random.choice(Zombie_Spawn_Positions), Brain_Positions[0])
                wait(AI_PRELOAD_INTERVAL)
                if not Is_Attack_Phase:
                    getPlayers(Team.1).setStatusEffect(null, Status.INVINCIBLE, 999999986991104)
            if Zombie_Wave_Quota > 1:
                createDummy(Zombie_Wave_Heroes[1], Team.1, 1, random.choice(Zombie_Spawn_Positions), Brain_Positions[0])
                wait(AI_PRELOAD_INTERVAL)
                if not Is_Attack_Phase:
                    getPlayers(Team.1).setStatusEffect(null, Status.INVINCIBLE, 999999986991104)
            if Zombie_Wave_Quota > 2:
                createDummy(Zombie_Wave_Heroes[2], Team.1, 2, random.choice(Zombie_Spawn_Positions), Brain_Positions[0])
                wait(AI_PRELOAD_INTERVAL)
                if not Is_Attack_Phase:
                    getPlayers(Team.1).setStatusEffect(null, Status.INVINCIBLE, 999999986991104)
            if Zombie_Wave_Quota > 3:
                createDummy(Zombie_Wave_Heroes[3], Team.1, 3, random.choice(Zombie_Spawn_Positions), Brain_Positions[0])
                wait(AI_PRELOAD_INTERVAL)
                if not Is_Attack_Phase:
                    getPlayers(Team.1).setStatusEffect(null, Status.INVINCIBLE, 999999986991104)
            if Zombie_Wave_Quota > 4:
                createDummy(Zombie_Wave_Heroes[4], Team.1, 4, random.choice(Zombie_Spawn_Positions), Brain_Positions[0])
                wait(AI_PRELOAD_INTERVAL)
                if not Is_Attack_Phase:
                    getPlayers(Team.1).setStatusEffect(null, Status.INVINCIBLE, 999999986991104)
            if Zombie_Wave_Quota > 5:
                createDummy(Zombie_Wave_Heroes[5], Team.1, 5, random.choice(Zombie_Spawn_Positions), Brain_Positions[0])
                wait(AI_PRELOAD_INTERVAL)
                if not Is_Attack_Phase:
                    getPlayers(Team.1).setStatusEffect(null, Status.INVINCIBLE, 999999986991104)
            if Zombie_Wave_Quota > 6:
                createDummy(Zombie_Wave_Heroes[6], Team.1, 6, random.choice(Zombie_Spawn_Positions), Brain_Positions[0])
                wait(AI_PRELOAD_INTERVAL)
                if not Is_Attack_Phase:
                    getPlayers(Team.1).setStatusEffect(null, Status.INVINCIBLE, 999999986991104)
            if Zombie_Wave_Quota > 7:
                createDummy(Zombie_Wave_Heroes[7], Team.1, 7, random.choice(Zombie_Spawn_Positions), Brain_Positions[0])
                wait(AI_PRELOAD_INTERVAL)
                if not Is_Attack_Phase:
                    getPlayers(Team.1).setStatusEffect(null, Status.INVINCIBLE, 999999986991104)
            if Zombie_Wave_Quota > 8:
                createDummy(Zombie_Wave_Heroes[8], Team.1, 8, random.choice(Zombie_Spawn_Positions), Brain_Positions[0])
                wait(AI_PRELOAD_INTERVAL)
                if not Is_Attack_Phase:
                    getPlayers(Team.1).setStatusEffect(null, Status.INVINCIBLE, 999999986991104)
            if Zombie_Wave_Quota > 9:
                createDummy(Zombie_Wave_Heroes[9], Team.1, 9, random.choice(Zombie_Spawn_Positions), Brain_Positions[0])
                wait(AI_PRELOAD_INTERVAL)
                if not Is_Attack_Phase:
                    getPlayers(Team.1).setStatusEffect(null, Status.INVINCIBLE, 999999986991104)
            if Zombie_Wave_Quota > 10:
                createDummy(Zombie_Wave_Heroes[10], Team.1, 10, random.choice(Zombie_Spawn_Positions), Brain_Positions[0])
                wait(AI_PRELOAD_INTERVAL)
                if not Is_Attack_Phase:
                    getPlayers(Team.1).setStatusEffect(null, Status.INVINCIBLE, 999999986991104)
            if Zombie_Wave_Quota > 11:
                createDummy(Zombie_Wave_Heroes[11], Team.1, 11, random.choice(Zombie_Spawn_Positions), Brain_Positions[0])
                wait(AI_PRELOAD_INTERVAL)
                if not Is_Attack_Phase:
                    getPlayers(Team.1).setStatusEffect(null, Status.INVINCIBLE, 999999986991104)
            if Zombie_Wave_Quota > 12:
                createDummy(Zombie_Wave_Heroes[12], Team.1, 12, random.choice(Zombie_Spawn_Positions), Brain_Positions[0])
                wait(AI_PRELOAD_INTERVAL)
                if not Is_Attack_Phase:
                    getPlayers(Team.1).setStatusEffect(null, Status.INVINCIBLE, 999999986991104)
            if Zombie_Wave_Quota > 13:
                createDummy(Zombie_Wave_Heroes[13], Team.1, 13, random.choice(Zombie_Spawn_Positions), Brain_Positions[0])
                wait(AI_PRELOAD_INTERVAL)
                if not Is_Attack_Phase:
                    getPlayers(Team.1).setStatusEffect(null, Status.INVINCIBLE, 999999986991104)
            if Zombie_Wave_Quota > 14:
                createDummy(Zombie_Wave_Heroes[14], Team.1, 14, random.choice(Zombie_Spawn_Positions), Brain_Positions[0])
                wait(AI_PRELOAD_INTERVAL)
                if not Is_Attack_Phase:
                    getPlayers(Team.1).setStatusEffect(null, Status.INVINCIBLE, 999999986991104)
            if Zombie_Wave_Quota > 15:
                createDummy(Zombie_Wave_Heroes[15], Team.1, 15, random.choice(Zombie_Spawn_Positions), Brain_Positions[0])
                wait(AI_PRELOAD_INTERVAL)
                if not Is_Attack_Phase:
                    getPlayers(Team.1).setStatusEffect(null, Status.INVINCIBLE, 999999986991104)
            if Zombie_Wave_Quota > 16:
                createDummy(Zombie_Wave_Heroes[16], Team.1, 16, random.choice(Zombie_Spawn_Positions), Brain_Positions[0])
                wait(AI_PRELOAD_INTERVAL)
                if not Is_Attack_Phase:
                    getPlayers(Team.1).setStatusEffect(null, Status.INVINCIBLE, 999999986991104)
            if Zombie_Wave_Quota > 17:
                createDummy(Zombie_Wave_Heroes[17], Team.1, 17, random.choice(Zombie_Spawn_Positions), Brain_Positions[0])
                wait(AI_PRELOAD_INTERVAL)
                if not Is_Attack_Phase:
                    getPlayers(Team.1).setStatusEffect(null, Status.INVINCIBLE, 999999986991104)
        if Debug_Enabled:
            logToInspector("[生成] 展开创建完成 队伍1 {0} 存活 {1} 配额 {2} 在场英雄 {3}".format(getNumberOfPlayers(Team.1), getNumberOfLivingPlayers(Team.1), Zombie_Wave_Quota, getPlayers(Team.1).map(lambda player: player.getHero())))
        Zombie_Refill_Hero_Index = Zombie_Wave_Quota
        while (
            len(getPlayers(Team.1).filter(lambda player: not player.Is_Boss)) < (
                min(
                    Zombie_Alive_Limit,
                    max(
                        1,
                        ceil(
                            Zombie_Alive_Limit * min(Current_Wave if Is_Attack_Phase else Current_Wave + 1, [Total_Wave_Count, 6, 4, 1][Difficulty_Level]) / [Total_Wave_Count, 6, 4, 1][Difficulty_Level]
                        )
                    )
                )
                - (1 if Boss_Player != null else 0)
            )
            and ((Wave_Attack_Time_Left > 10 or (Boss_Player != null and Boss_Player.hasSpawned())) if Is_Attack_Phase else not isAssemblingHeroes())
        ):
            Zombie_Count_Before_Spawn = getNumberOfPlayers(Team.1)
            if Zombie_Count_Before_Spawn == 0 and Zombie_Refill_Hero_Index >= Zombie_Wave_Quota:
                Zombie_Refill_Hero_Index = 0
            if Zombie_Refill_Hero_Index < Zombie_Wave_Quota:
                createDummy(Zombie_Wave_Heroes[Zombie_Refill_Hero_Index], Team.1, -1, random.choice(Zombie_Spawn_Positions), Brain_Positions[0])
                Zombie_Refill_Hero_Index += 1
            else:
                Player_List = getPlayers(Team.1).filter(lambda player: not player.Is_Boss)
                createDummy(
                    sorted(Player_List, lambda player: getNumberOfHeroes(player.getHero(), Team.1))[0].getHero() if len(Player_List) > 0 else Zombie_Wave_Heroes[0],
                    Team.1,
                    -1,
                    random.choice(Zombie_Spawn_Positions),
                    Brain_Positions[0]
                )
            waitUntil(getNumberOfPlayers(Team.1) > Zombie_Count_Before_Spawn, 1)
            if Debug_Enabled:
                logToInspector("[生成] 补齐 {0} 队伍1 {1} 存活 {2}".format("成功" if getNumberOfPlayers(Team.1) > Zombie_Count_Before_Spawn else "失败", getNumberOfPlayers(Team.1), getNumberOfLivingPlayers(Team.1)))
            if not Is_Attack_Phase:
                getPlayers(Team.1).setStatusEffect(null, Status.INVINCIBLE, 999999986991104)
            wait(AI_PRELOAD_INTERVAL)
