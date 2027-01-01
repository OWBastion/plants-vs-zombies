#!mainFile "../main.opy"

#!define MODE_VERSION "v27.0101.14"

#!define hudWaveRemaining() 100 * (Wave_Attack_Time_Left / Wave_Attack_Duration if Is_Attack_Phase else Wave_Prep_Time_Left / Wave_Prep_Duration)
#!define hudWaveTimerText() ("击杀BOSS" if Is_Attack_Phase and Wave_Attack_Time_Left <= 0 and hasLivingBoss() else "{0}s".format(ceil(Wave_Attack_Time_Left if Is_Attack_Phase else Wave_Prep_Time_Left)))
#!define hudWaveNumber() (Current_Wave if Is_Attack_Phase else Current_Wave + 1)
#!define hudWaveLabel() ("第 {0}/∞ 波".format(hudWaveNumber()) if Endless_Enabled and hudWaveNumber() > Total_Wave_Count else "第 {0}/{1} 波".format(hudWaveNumber(), Total_Wave_Count))
#!define HUD_LEFT_PAD "　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　"
#!define hudTechName(slot) ("已质变：{0}".format(Upgrade_Catalog[localPlayer.Owned_Tech_Ids[slot]][UPGRADE_COLUMN_NAME]) if localPlayer.Owned_Tech_Ids[slot] in localPlayer.Transmuted_Tech_Ids else Upgrade_Catalog[localPlayer.Owned_Tech_Ids[slot]][UPGRADE_COLUMN_NAME])
#!define hudTechEntry(slot) ("【{0}】\n{1}\n".format(hudTechName(slot), "{0}".format(Upgrade_Catalog[localPlayer.Owned_Tech_Ids[slot]][UPGRADE_COLUMN_DESCRIPTION]).replace("\n", "")) if len(localPlayer.Owned_Tech_Ids) > slot else "")


# 观战席看不到 personal HUD, 也无法只筛出正在观战的对象; 右侧用单条全员可见的汇总给观战席看, 避免多条 ALWAYS HUD 级联刷屏。
def refreshFeskaTechSummary():
    @Name "Feska - refresh tech summary"

    Feska_Tech_Summary = ""
    Player_List = getPlayers(Team.2)
    for Loop_Index in range(len(Player_List)):
        if len(Player_List[Loop_Index].Owned_Tech_Ids) == 0:
            continue
        # Workshop 单条字符串运行上限 511 字节, 限制总长 150 字符防止极端汉字长度下溢出截断。
        if strLen(Feska_Tech_Summary) > 140:
            break
        Feska_Tech_Summary = "{0}{1}{2}: ".format(Feska_Tech_Summary, "\n" if Feska_Tech_Summary != "" else "", Player_List[Loop_Index])
        for Tech_Summary_Slot in range(len(Player_List[Loop_Index].Owned_Tech_Ids)):
            Feska_Tech_Summary = "{0}{1}{2}".format(Feska_Tech_Summary, " " if Tech_Summary_Slot > 0 else "", Upgrade_Catalog[Player_List[Loop_Index].Owned_Tech_Ids[Tech_Summary_Slot]][UPGRADE_COLUMN_NAME])


#!define HUD_SYMBOL_HEALTH "♥"
#!define hudBonus(stat) localPlayer.Bonus_By_Stat[stat]
#!define hudStat(shown, text) ("{0}    ".format(text) if shown else "")


rule "Players - HUD - Hide built-in HUD":
    @Event playerJoined
    @Team 2

    eventPlayer.disableGamemodeHud()


rule "Hud text":
    hudSubheader(getAllPlayers(), "选择植物并保护你的脑子（白色光柱）", HudPosition.RIGHT, 0, Color.WHITE, HudReeval.VISIBILITY_AND_STRING)
    hudSubheader(getAllPlayers(), "准备时间结束后将不能移动", HudPosition.RIGHT, 0, Color.WHITE, HudReeval.VISIBILITY_AND_STRING)
    hudSubheader(getAllPlayers(), "长按 {0}＋{1} 切换视角".format(inputBindingString(Button.CROUCH), inputBindingString(Button.JUMP)), HudPosition.RIGHT, 0, Color.WHITE, HudReeval.VISIBILITY_AND_STRING)


rule "Players - HUD - Show round":
    hudSubheader(getAllPlayers(), "植物大战僵尸 PvE  {0} | 英杰植物交流群：445152554".format(MODE_VERSION), HudPosition.TOP, 0, Color.WHITE, HudReeval.VISIBILITY_AND_STRING)
    progressBarHud(getAllPlayers(), hudWaveRemaining(), "{0}  {1} {2}".format(hudWaveLabel(), "进攻" if Is_Attack_Phase else "准备", hudWaveTimerText()), HudPosition.TOP, 1, Color.RED if Is_Attack_Phase else Color.GREEN, Color.WHITE, ProgressHudReeval.VISIBILITY_VALUES_AND_COLOR)


rule "Players - HUD - Show own tech":
    hudSubtext(getPlayers(Team.2), "费斯卡科技 {0}/{1}{2}\n{3}{4}{5}{6}".format(len(localPlayer.Owned_Tech_Ids), MAX_TECH_COUNT, HUD_LEFT_PAD, hudTechEntry(0), hudTechEntry(1), hudTechEntry(2), hudTechEntry(3)), HudPosition.LEFT, 0, Color.WHITE, HudReeval.VISIBILITY_AND_STRING)


rule "Players - HUD - Show tech summary":
    hudSubtext(getAllPlayers(), "{0}".format(Feska_Tech_Summary), HudPosition.RIGHT, 1, Color.WHITE, HudReeval.STRING)


rule "Players - HUD - Show own stats":
    hudSubtext(localPlayer if localPlayer.Is_Initialized else [], "{0}{1}".format("\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n", "{0}{1}{2}{3}".format(hudStat(true, "{0} {1}%".format(HUD_SYMBOL_HEALTH, 100 + hudBonus(Stat_Bonus.HEALTH))), hudStat(true, "+{0}%".format(hudBonus(Stat_Bonus.DAMAGE))), hudStat(true, "+{0}%".format(hudBonus(Stat_Bonus.HEALING))), hudStat(hudBonus(Stat_Bonus.DAMAGE_REDUCTION) != 0, "{0}%".format(hudBonus(Stat_Bonus.DAMAGE_REDUCTION))))), HudPosition.TOP, 9, Color.WHITE, HudReeval.VISIBILITY_AND_STRING)
