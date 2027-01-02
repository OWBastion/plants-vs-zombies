#!mainFile "../main.opy"

# 动态难度: 减伤与伤害用伤害修正。僵尸生命值不随难度和人数量调整; 无尽曲线另在 ai/health.opy 与这里追加。
# 伤害修正与 settings 里的 damageReceived%/damageDealt% 相乘, 不会覆盖各英雄已有的属性设置。
rule "Difficulty - Apply zombie damage scaling":
    @Condition isGameInProgress()
    @Condition Difficulty_Applied_Player_Count != max(getNumberOfPlayers(Team.2), 1) or Difficulty_Applied_For_Wave != Current_Wave

    Difficulty_Applied_Player_Count = max(getNumberOfPlayers(Team.2), 1)
    Difficulty_Applied_For_Wave = Current_Wave
    if Zombie_Received_Modification_Id != null:
        stopDamageModification(Zombie_Received_Modification_Id)
    # BOSS 直接设置受到伤害, 不套用普通僵尸的伤害修正。
    startDamageModification(
        getPlayers(Team.1).filter(lambda player: not player.Is_Boss),
        getPlayers(Team.2),
        100 - DIFFICULTY_MITIGATION_PERCENT[Difficulty_Level] - 3 * (max(getNumberOfPlayers(Team.2), 1) - 1) - min(Current_Wave - 1 if Is_Attack_Phase else Current_Wave, ZOMBIE_WAVE_MITIGATION_CAP),
        DamageReeval.RECEIVERS_AND_DAMAGERS
    )
    Zombie_Received_Modification_Id = getLastDamageModification()
    if Zombie_Damage_Modification_Id != null:
        stopDamageModification(Zombie_Damage_Modification_Id)
    startDamageModification(
        getPlayers(Team.2),
        getPlayers(Team.1),
        DIFFICULTY_DAMAGE_PERCENT[Difficulty_Level] + 10 * (max(getNumberOfPlayers(Team.2), 1) - 1) + 3.5 * (Current_Wave - 1 if Is_Attack_Phase else Current_Wave) + 0.35 * (Current_Wave - 1 if Is_Attack_Phase else Current_Wave) * (Current_Wave - 1 if Is_Attack_Phase else Current_Wave),
        DamageReeval.RECEIVERS_AND_DAMAGERS
    )
    Zombie_Damage_Modification_Id = getLastDamageModification()
