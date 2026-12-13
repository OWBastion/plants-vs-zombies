#!mainFile "../../../main.opy"

# setMaxAmmo 对英雄不生效: 上限由英雄脚本管理, 写入后立即被重置。所以不改上限,
# 每帧把当前弹药压回 1; 上限只有 1 发的英雄不受影响。
# 附加伤害按 getMaxAmmo(0) 实时换算, 换英雄后自动跟随新英雄容量。
# 技能与副武器不触发。无弹夹英雄在选牌池里排除(与银质子弹同一处过滤)。
# 百分比部分按目标最大生命值结算, 高波次僵尸血量缩放后仍保值。
#!define FESKA_METHODICAL_DAMAGE_PER_AMMO 10
#!define FESKA_METHODICAL_MAX_HEALTH_SHARE 0.02
#!define UPGRADE_ROW_METHODICAL ["一板一眼", "弹匣上限变为 1，每次命中时附加 10 × 失去弹药数 + 目标最大生命值 2% 的额外伤害", UPGRADE_KIND_TECH, 0, 1, 0, 0, 0, abilityIconString(Hero.WIDOWMAKER, Button.PRIMARY_FIRE), []]

rule "Feska - Methodical clip":
    @Event eachPlayer
    @Team 2
    @Condition Tech_Id.METHODICAL in eventPlayer.Owned_Tech_Ids
    @Condition eventPlayer.isAlive()
    @Condition eventPlayer.getAmmo(0) > 1

    # 换弹完成或重生回满时压回 1; 开火后的 0 不补, 否则等于无限弹药。
    eventPlayer.setAmmo(0, 1)


rule "Feska - Methodical track ammo":
    @Event eachPlayer
    @Team 2
    @Condition Tech_Id.METHODICAL in eventPlayer.Owned_Tech_Ids
    @Condition eventPlayer.getAmmo(0) > 0
    @Condition eventPlayer.Methodical_Ammo_Before_Hit == 0

    eventPlayer.Methodical_Ammo_Before_Hit = eventPlayer.getAmmo(0)


rule "Feska - Methodical damage":
    @Event playerDealtDamage
    @Team 2
    @Condition victim.getTeam() == Team.1
    @Condition Tech_Id.METHODICAL in eventPlayer.Owned_Tech_Ids
    @Condition eventAbility == Button.PRIMARY_FIRE
    @Condition eventDamage > 0
    @Condition not eventPlayer.Is_Spawning_Derived_Damage

    # 弹匣只有 1 发, 每次命中都是"最后一发", 不看 getAmmo 避免换弹时序漏判;
    # Ammo_Before_Hit 只用于同一发的多只僵尸去重。
    if eventPlayer.Methodical_Ammo_Before_Hit >= 1 and eventPlayer.getMaxAmmo(0) > 1:
        eventPlayer.Methodical_Ammo_Before_Hit = 0
        eventPlayer.Is_Spawning_Derived_Damage = true
        damage(victim, eventPlayer, ceil((eventPlayer.getMaxAmmo(0) - 1) * FESKA_METHODICAL_DAMAGE_PER_AMMO + victim.getMaxHealth() * FESKA_METHODICAL_MAX_HEALTH_SHARE))
        wait(0.032)
        eventPlayer.Is_Spawning_Derived_Damage = false
