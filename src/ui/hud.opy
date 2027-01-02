#!mainFile "../main.opy"

#!define MODE_VERSION "v27.0102.17"

#!define HUD_LEFT_PAD "　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　"

#!define HUD_SYMBOL_HEALTH "♥"


rule "Players - HUD - Hide built-in HUD":
    @Event playerJoined

    eventPlayer.disableGamemodeHud()

rule "Players - HUD - Hide built-in HUD":

    getAllPlayers().disableGamemodeHud()

rule "Hud text":
    hudSubheader(getAllPlayers(), "选择植物并保护你的脑子（白色光柱）", HudPosition.RIGHT, 0, Color.WHITE, HudReeval.VISIBILITY_AND_STRING)
    hudSubheader(getAllPlayers(), "准备时间结束后将不能移动", HudPosition.RIGHT, 0, Color.WHITE, HudReeval.VISIBILITY_AND_STRING)
    hudSubheader(getAllPlayers(), "长按 {0}＋{1} 切换视角".format(inputBindingString(Button.CROUCH), inputBindingString(Button.JUMP)), HudPosition.RIGHT, 0, Color.WHITE, HudReeval.VISIBILITY_AND_STRING)


rule "Players - HUD - Show round":
    hudSubheader(getAllPlayers(), "植物大战僵尸 PvE  {0} | 英杰植物交流群：445152554".format(MODE_VERSION), HudPosition.TOP, 0, Color.WHITE, HudReeval.VISIBILITY_AND_STRING)
    progressBarHud(
        getAllPlayers(),
        100 * (Wave_Attack_Time_Left / Wave_Attack_Duration if Is_Attack_Phase else Wave_Prep_Time_Left / Wave_Prep_Duration),
        "{0}  {1} {2}".format(
            ("第 {0}/∞ 波".format(Current_Wave if Is_Attack_Phase else Current_Wave + 1) if Endless_Enabled and (Current_Wave if Is_Attack_Phase else Current_Wave + 1) > Total_Wave_Count else "第 {0}/{1} 波".format(Current_Wave if Is_Attack_Phase else Current_Wave + 1, Total_Wave_Count)),
            "进攻" if Is_Attack_Phase else "准备",
            "击杀BOSS" if Is_Attack_Phase and Wave_Attack_Time_Left <= 0 and Boss_Player != null and Boss_Player.hasSpawned() else "{0}s".format(ceil(Wave_Attack_Time_Left if Is_Attack_Phase else Wave_Prep_Time_Left))
        ),
        HudPosition.TOP, 1, Color.RED if Is_Attack_Phase else Color.GREEN, Color.WHITE, ProgressHudReeval.VISIBILITY_VALUES_AND_COLOR
    )


rule "Players - HUD - Show own tech":
    hudSubtext(
        getPlayers(Team.2),
        "费斯卡科技 {0}/{1}{2}\n{3}{4}{5}{6}".format(
            len(localPlayer.Owned_Tech_Ids),
            MAX_TECH_COUNT,
            HUD_LEFT_PAD,
            (
                "【{0}】\n{1}\n".format(
                    "已质变：{0}".format(Upgrade_Catalog[localPlayer.Owned_Tech_Ids[0]][UPGRADE_COLUMN_NAME]) if localPlayer.Owned_Tech_Ids[0] in localPlayer.Transmuted_Tech_Ids else Upgrade_Catalog[localPlayer.Owned_Tech_Ids[0]][UPGRADE_COLUMN_NAME],
                    "{0}".format(Upgrade_Catalog[localPlayer.Owned_Tech_Ids[0]][UPGRADE_COLUMN_DESCRIPTION]).replace("\n", "")
                )
                if len(localPlayer.Owned_Tech_Ids) > 0 else ""
            ),
            (
                "【{0}】\n{1}\n".format(
                    "已质变：{0}".format(Upgrade_Catalog[localPlayer.Owned_Tech_Ids[1]][UPGRADE_COLUMN_NAME]) if localPlayer.Owned_Tech_Ids[1] in localPlayer.Transmuted_Tech_Ids else Upgrade_Catalog[localPlayer.Owned_Tech_Ids[1]][UPGRADE_COLUMN_NAME],
                    "{0}".format(Upgrade_Catalog[localPlayer.Owned_Tech_Ids[1]][UPGRADE_COLUMN_DESCRIPTION]).replace("\n", "")
                )
                if len(localPlayer.Owned_Tech_Ids) > 1 else ""
            ),
            (
                "【{0}】\n{1}\n".format(
                    "已质变：{0}".format(Upgrade_Catalog[localPlayer.Owned_Tech_Ids[2]][UPGRADE_COLUMN_NAME]) if localPlayer.Owned_Tech_Ids[2] in localPlayer.Transmuted_Tech_Ids else Upgrade_Catalog[localPlayer.Owned_Tech_Ids[2]][UPGRADE_COLUMN_NAME],
                    "{0}".format(Upgrade_Catalog[localPlayer.Owned_Tech_Ids[2]][UPGRADE_COLUMN_DESCRIPTION]).replace("\n", "")
                )
                if len(localPlayer.Owned_Tech_Ids) > 2 else ""
            ),
            (
                "【{0}】\n{1}\n".format(
                    "已质变：{0}".format(Upgrade_Catalog[localPlayer.Owned_Tech_Ids[3]][UPGRADE_COLUMN_NAME]) if localPlayer.Owned_Tech_Ids[3] in localPlayer.Transmuted_Tech_Ids else Upgrade_Catalog[localPlayer.Owned_Tech_Ids[3]][UPGRADE_COLUMN_NAME],
                    "{0}".format(Upgrade_Catalog[localPlayer.Owned_Tech_Ids[3]][UPGRADE_COLUMN_DESCRIPTION]).replace("\n", "")
                )
                if len(localPlayer.Owned_Tech_Ids) > 3 else ""
            )
        ),
        HudPosition.LEFT, 0, Color.WHITE, HudReeval.VISIBILITY_AND_STRING
    )


rule "Players - HUD - Show own stats":
    hudSubtext(
        localPlayer if localPlayer.Is_Initialized else [],
        "{0}{1}".format(
            "\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n",
            "{0}{1}{2}{3}".format(
                "{0}    ".format("{0} {1}%".format(HUD_SYMBOL_HEALTH, 100 + localPlayer.Bonus_By_Stat[Stat_Bonus.HEALTH])),
                "{0}    ".format("+{0}%".format(localPlayer.Bonus_By_Stat[Stat_Bonus.DAMAGE])),
                "{0}    ".format("+{0}%".format(localPlayer.Bonus_By_Stat[Stat_Bonus.HEALING])),
                ("{0}    ".format("{0}%".format(localPlayer.Bonus_By_Stat[Stat_Bonus.DAMAGE_REDUCTION])) if localPlayer.Bonus_By_Stat[Stat_Bonus.DAMAGE_REDUCTION] != 0 else "")
            )
        ),
        HudPosition.TOP, 9, Color.WHITE, HudReeval.VISIBILITY_AND_STRING
    )
