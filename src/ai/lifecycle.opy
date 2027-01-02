#!mainFile "../main.opy"

globalvar Zombie_Count_Before_Spawn
globalvar Zombie_Wave_Quota
globalvar Zombie_Refill_Hero_Index

#!define AI_PRELOAD_INTERVAL 0.16

# BOSS 存活时普通僵尸的补生成窗口不受最后 10 秒与倒计时归零限制, BOSS 阵亡后立即关闭。
#!define zombieSpawnWindow() ((Wave_Attack_Time_Left > 10 or hasLivingBoss()) if Is_Attack_Phase else not isAssemblingHeroes())
# 死亡的机器人仍占位，留给自动复活。小 BOSS 与普通僵尸共用配额, 普通僵尸只填满配额减去 BOSS 的位置。
#!define zombieNormalCount() len(getPlayers(Team.1).filter(lambda player: not player.Is_Boss))
#!define zombieNeedsSpawn() (zombieNormalCount() < zombieNormalQuotaNow())
#!define zombieNormalRarestHero() (sorted(getPlayers(Team.1).filter(lambda player: not player.Is_Boss), lambda player: getNumberOfHeroes(player.getHero(), Team.1))[0].getHero() if zombieNormalCount() > 0 else Zombie_Wave_Heroes[0])

# 最多 18 只, 对应「生成更多机器人」扩展上限(基础 6 只 + 扩展 12 只), 配额之外的跳过。
rule "[ai]: Create AI Bot":
    @Condition isGameInProgress()

    while true:
        waitUntil(not isAssemblingHeroes() and zombieNeedsSpawn() and zombieSpawnWindow(), 999999986991104)
        wait(AI_PRELOAD_INTERVAL)
        Zombie_Wave_Quota = zombieNormalQuotaNow()
        if Debug_Enabled:
            logToInspector("[生成] 本波 第 {0} 波 普通配额 {1} 请求英雄 {2}".format(Current_Wave + 1, Zombie_Wave_Quota, Zombie_Wave_Heroes.slice(0, Zombie_Wave_Quota)))
        if zombieNormalCount() == 0:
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
        while zombieNeedsSpawn() and zombieSpawnWindow():
            Zombie_Count_Before_Spawn = getNumberOfPlayers(Team.1)
            if Zombie_Count_Before_Spawn == 0 and Zombie_Refill_Hero_Index >= Zombie_Wave_Quota:
                Zombie_Refill_Hero_Index = 0
            if Zombie_Refill_Hero_Index < Zombie_Wave_Quota:
                createDummy(Zombie_Wave_Heroes[Zombie_Refill_Hero_Index], Team.1, -1, random.choice(Zombie_Spawn_Positions), Brain_Positions[0])
                Zombie_Refill_Hero_Index += 1
            else:
                createDummy(zombieNormalRarestHero(), Team.1, -1, random.choice(Zombie_Spawn_Positions), Brain_Positions[0])
            waitUntil(getNumberOfPlayers(Team.1) > Zombie_Count_Before_Spawn, 1)
            if Debug_Enabled:
                logToInspector("[生成] 补齐 {0} 队伍1 {1} 存活 {2}".format("成功" if getNumberOfPlayers(Team.1) > Zombie_Count_Before_Spawn else "失败", getNumberOfPlayers(Team.1), getNumberOfLivingPlayers(Team.1)))
            if not Is_Attack_Phase:
                getPlayers(Team.1).setStatusEffect(null, Status.INVINCIBLE, 999999986991104)
            wait(AI_PRELOAD_INTERVAL)
