#!mainFile "../main.opy"

# 动态难度: 减伤与伤害用伤害修正。僵尸生命值不随难度和人数量调整; 无尽曲线另在 ai/health.opy 与这里追加。
# 伤害修正与 settings 里的 damageReceived%/damageDealt% 相乘, 不会覆盖各英雄已有的属性设置。
rule "Difficulty - Apply zombie damage scaling":
    @Condition isGameInProgress()
    @Condition Difficulty_Applied_Player_Count != DIFFICULTY_PLAYER_COUNT() or Difficulty_Applied_For_Wave != Current_Wave

    Difficulty_Applied_Player_Count = DIFFICULTY_PLAYER_COUNT()
    Difficulty_Applied_For_Wave = Current_Wave
    if Zombie_Received_Modification_Id != null:
        stopDamageModification(Zombie_Received_Modification_Id)
    if Boss_Received_Modification_Id != null:
        stopDamageModification(Boss_Received_Modification_Id)
    # BOSS 与普通僵尸拆分接收者列表, 避免两条修正叠加在同一目标上。
    startDamageModification(getPlayers(Team.1).filter(lambda player: not player.Is_Boss), getPlayers(Team.2), zombieDamageReceivedPercent() - zombieWaveMitigationPercent(), DamageReeval.RECEIVERS_AND_DAMAGERS)
    Zombie_Received_Modification_Id = getLastDamageModification()
    startDamageModification(getPlayers(Team.1).filter(lambda player: player.Is_Boss), getPlayers(Team.2), zombieDamageReceivedPercent() - zombieWaveMitigationPercent() - BOSS_MITIGATION_PERCENT, DamageReeval.RECEIVERS_AND_DAMAGERS)
    Boss_Received_Modification_Id = getLastDamageModification()
    if Zombie_Damage_Modification_Id != null:
        stopDamageModification(Zombie_Damage_Modification_Id)
    startDamageModification(getPlayers(Team.2), getPlayers(Team.1), zombieDamagePercent() + zombieWaveDamageBonusPercent(), DamageReeval.RECEIVERS_AND_DAMAGERS)
    Zombie_Damage_Modification_Id = getLastDamageModification()
