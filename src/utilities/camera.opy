#!mainFile "../main.opy"

# Bastion 第三人称: 以眼高 + 0.5 为锚点, 射线防穿墙; 相机后方距离随体型倍率等比拉远。
def setThirdPerson():
    @Name "[utilities/Player]: Set Third Person"

    eventPlayer.Is_Third_Person = not eventPlayer.Is_Third_Person
    if eventPlayer.Is_Third_Person:
        eventPlayer.startCamera(
            raycastHitPosition(
                eventPlayer + Vector.UP * (distance(eventPlayer.getEyePosition(), eventPlayer) + 0.5),
                eventPlayer + Vector.UP * (distance(eventPlayer.getEyePosition(), eventPlayer) + 0.5) + eventPlayer.getFacingDirection() * (
                    -3 * ((2 if Tech_Id.GIANT in eventPlayer.Owned_Tech_Ids else 1) + 0.06 * eventPlayer.Heartsteel_Stacks)
                ),
                null,
                eventPlayer,
                true
            ),
            eventPlayer + eventPlayer.getFacingDirection() * 100,
            100
        )
    else:
        eventPlayer.stopCamera()


rule "[Player]: Toggle third person camera":
    @Event eachPlayer
    @Team 2
    @Condition eventPlayer.isAlive()
    @Condition eventPlayer.Current_Choice_Kind == Choice_Kind.NONE
    @Condition eventPlayer.isHoldingButton(Button.CROUCH)
    @Condition eventPlayer.isHoldingButton(Button.JUMP)

    wait(0.4, Wait.ABORT_WHEN_FALSE)
    setThirdPerson()
    waitUntil(not eventPlayer.isHoldingButton(Button.CROUCH) or not eventPlayer.isHoldingButton(Button.JUMP))


rule "[Player]: Stop third person camera on death":
    @Event playerDied
    @Team 2

    eventPlayer.stopCamera()
