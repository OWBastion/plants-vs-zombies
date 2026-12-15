#!mainFile "../main.opy"

# 动态难度: 减伤与伤害用伤害修正。僵尸生命值不随难度和人数量调整; 无尽曲线另在 ai/health.opy 与这里追加。
# 伤害修正与 settings 里的 damageReceived%/damageDealt% 相乘, 不会覆盖各英雄已有的属性设置。
# 无尽模式超过最大攻击波次后, 僵尸承受伤害降低、造成伤害提高。
rule "Difficulty - Apply zombie damage scaling":
    @Condition isGameInProgress()
    @Condition Difficulty_Applied_Player_Count != DIFFICULTY_PLAYER_COUNT() or Difficulty_Applied_For_Wave != Current_Wave

    Difficulty_Applied_Player_Count = DIFFICULTY_PLAYER_COUNT()
    Difficulty_Applied_For_Wave = Current_Wave
    # 接收者与施加者都按队伍取, 新生成的僵尸自动包括在内。
    if Zombie_Received_Modification_Id != null:
        stopDamageModification(Zombie_Received_Modification_Id)
    startDamageModification(getPlayers(Team.1), getPlayers(Team.2), zombieDamageReceivedPercent() - endlessZombieMitigationPercent(), DamageReeval.RECEIVERS_AND_DAMAGERS)
    Zombie_Received_Modification_Id = getLastDamageModification()
    if Zombie_Damage_Modification_Id != null:
        stopDamageModification(Zombie_Damage_Modification_Id)
    startDamageModification(getPlayers(Team.2), getPlayers(Team.1), zombieDamagePercent() + endlessZombieDamageBonusPercent(), DamageReeval.RECEIVERS_AND_DAMAGERS)
    Zombie_Damage_Modification_Id = getLastDamageModification()
