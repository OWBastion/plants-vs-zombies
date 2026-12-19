#!mainFile "../main.opy"

globalvar Zombie_Count_Before_Spawn
globalvar Zombie_Wave_Quota
# 全员被挤掉后按本波队列重建时的下一个英雄下标; >= 配额时退回复制最少英雄。
globalvar Zombie_Refill_Hero_Index

# 逐个生成以分散创建开销。
#!define AI_PRELOAD_INTERVAL 0.16

# 补齐窗口: 准备阶段(集结结束后)到进攻阶段前段。
#!define zombieSpawnWindow() (Wave_Attack_Time_Left > 10 if Is_Attack_Phase else not isAssemblingHeroes())
# 死亡的机器人仍占位，留给自动复活。
#!define zombieNeedsSpawn() (getNumberOfPlayers(Team.1) < zombieWaveQuotaNow())

# 队伍1人数低于本波配额时由该规则补齐; 空场时先逐个展开创建:
# 第 i 只用本波队列的第 i 个英雄, 槽位也手动指定为 i。
# 最多 18 只, 对应「生成更多机器人」扩展上限(基础 6 只 + 扩展 12 只), 配额之外的跳过。
# 英雄被拒绝时那个槽位留空, 由后面的补位循环复制场上数量最少的英雄补满。
rule "[ai]: Create AI Bot":
    @Condition isGameInProgress()

    while true:
        # 准备/进攻前段只要场上僵尸数低于配额就触发补齐。
        waitUntil(not isAssemblingHeroes() and zombieNeedsSpawn() and zombieSpawnWindow(), 999999986991104)
        wait(AI_PRELOAD_INTERVAL)
        Zombie_Wave_Quota = zombieWaveQuotaNow()
        if Debug_Enabled:
            logToInspector("[生成] 本波 第 {0} 波 配额 {1} 请求英雄 {2}".format(Current_Wave + 1, Zombie_Wave_Quota, Zombie_Wave_Heroes.slice(0, Zombie_Wave_Quota)))
        # 空场才展开建槽位; 场上已有僵尸时只按缺额补位, 避免固定槽位与现有僵尸冲突。
        if getNumberOfPlayers(Team.1) == 0:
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
        # 补齐: 有僵尸时复制场上数量最少的英雄; 全员归零时按本波队列逐个重建。
        Zombie_Refill_Hero_Index = Zombie_Wave_Quota
        while zombieNeedsSpawn() and zombieSpawnWindow():
            Zombie_Count_Before_Spawn = getNumberOfPlayers(Team.1)
            if Zombie_Count_Before_Spawn == 0 and Zombie_Refill_Hero_Index >= Zombie_Wave_Quota:
                Zombie_Refill_Hero_Index = 0
            if Zombie_Refill_Hero_Index < Zombie_Wave_Quota:
                createDummy(Zombie_Wave_Heroes[Zombie_Refill_Hero_Index], Team.1, -1, random.choice(Zombie_Spawn_Positions), Brain_Positions[0])
                Zombie_Refill_Hero_Index += 1
            else:
                createDummy(sorted(getPlayers(Team.1), lambda player: getNumberOfHeroes(player.getHero(), Team.1))[0].getHero(), Team.1, -1, random.choice(Zombie_Spawn_Positions), Brain_Positions[0])
            waitUntil(getNumberOfPlayers(Team.1) > Zombie_Count_Before_Spawn, 1)
            if Debug_Enabled:
                logToInspector("[生成] 补齐 {0} 队伍1 {1} 存活 {2}".format("成功" if getNumberOfPlayers(Team.1) > Zombie_Count_Before_Spawn else "失败", getNumberOfPlayers(Team.1), getNumberOfLivingPlayers(Team.1)))
            if not Is_Attack_Phase:
                getPlayers(Team.1).setStatusEffect(null, Status.INVINCIBLE, 999999986991104)
            wait(AI_PRELOAD_INTERVAL)
