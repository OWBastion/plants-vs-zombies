#!mainFile "../../../main.opy"

# 大运来咯: 你造成的击退会把目标击倒 1 秒。
# 工坊有击退事件, 不需要白名单也不需要坐标差分: playerDealtKnockback(Team 2) 的 Event Player 就是击退来源。
# 击退事件不提供 Attacker, 施加者必须显式写 eventPlayer; 传 null 时 Set Status 不生效。
# 只覆盖击退事件, 不含路霸钩拉拽、末日铁拳上勾拳这类非击退位移。
# setStatusEffect 的接收者是调用方: 受击方(victim).setStatusEffect(施加者, ...)。
# AI 已把 KNOCKED_DOWN 当作行动中止(src/ai/core.opy), 僵尸会原地停顿。
#!define FESKA_KNOCKDOWN_SECONDS 1
#!define UPGRADE_ROW_KNOCKDOWN ["大运来咯", "你造成的击退会将敌人击倒 1 秒", UPGRADE_KIND_TECH, 0, 1, 0, 0, 0, abilityIconString(Hero.LUCIO, Button.ABILITY_2), []]

rule "Feska - Knockdown":
    @Event playerDealtKnockback
    @Team 2
    @Condition Is_Attack_Phase
    @Condition Tech_Id.KNOCKDOWN in eventPlayer.Owned_Tech_Ids
    @Condition victim.getTeam() == Team.1
    @Condition not victim.hasStatus(Status.KNOCKED_DOWN)

    victim.setStatusEffect(eventPlayer, Status.KNOCKED_DOWN, FESKA_KNOCKDOWN_SECONDS)
