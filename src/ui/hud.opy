#!mainFile "../main.opy"

#!define MODE_VERSION "v26.1230.2"

#!define hudWaveRemaining() 100 * (Wave_Attack_Time_Left / Wave_Attack_Duration if Is_Attack_Phase else Wave_Prep_Time_Left / Wave_Prep_Duration)
#!define hudWaveNumber() (Current_Wave if Is_Attack_Phase else Current_Wave + 1)
#!define hudWaveLabel() ("第 {0}/∞ 波".format(hudWaveNumber()) if Endless_Enabled and hudWaveNumber() > Total_Wave_Count else "第 {0}/{1} 波".format(hudWaveNumber(), Total_Wave_Count))
#!define HUD_LEFT_PAD "　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　"
#!define hudTechName(slot) ("已质变：{0}".format(Upgrade_Catalog[localPlayer.Owned_Tech_Ids[slot]][UPGRADE_COLUMN_NAME]) if localPlayer.Owned_Tech_Ids[slot] in localPlayer.Transmuted_Tech_Ids else Upgrade_Catalog[localPlayer.Owned_Tech_Ids[slot]][UPGRADE_COLUMN_NAME])
#!define hudTechEntry(slot) ("【{0}】\n{1}\n".format(hudTechName(slot), "{0}".format(Upgrade_Catalog[localPlayer.Owned_Tech_Ids[slot]][UPGRADE_COLUMN_DESCRIPTION]).replace("\n", "")) if len(localPlayer.Owned_Tech_Ids) > slot else "")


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
    hudSubheader(getAllPlayers(), "植物大战僵尸 PvE  {0}".format(MODE_VERSION), HudPosition.TOP, 0, Color.WHITE, HudReeval.VISIBILITY_AND_STRING)
    progressBarHud(getAllPlayers(), hudWaveRemaining(), "{0}  {1} {2}s".format(hudWaveLabel(), "进攻" if Is_Attack_Phase else "准备", ceil(Wave_Attack_Time_Left if Is_Attack_Phase else Wave_Prep_Time_Left)), HudPosition.TOP, 1, Color.RED if Is_Attack_Phase else Color.GREEN, Color.WHITE, ProgressHudReeval.VISIBILITY_VALUES_AND_COLOR)


rule "Players - HUD - Show boss":
    hudSubheader(getPlayers(Team.2), ("小BOSS {0}·{1}  {2}%".format(bossDisplayName(), bossRoleLabel(), ceil(100 * Boss_Player.getHealth() / max(Boss_Player.getMaxHealth(), 1))) if Boss_Player != null else ""), HudPosition.RIGHT, 2, Color.RED, HudReeval.VISIBILITY_AND_STRING)


rule "Players - HUD - Show own tech":
    hudSubtext(getPlayers(Team.2), "费斯卡科技 {0}/{1}{2}\n{3}{4}{5}{6}".format(len(localPlayer.Owned_Tech_Ids), MAX_TECH_COUNT, HUD_LEFT_PAD, hudTechEntry(0), hudTechEntry(1), hudTechEntry(2), hudTechEntry(3)), HudPosition.LEFT, 0, Color.WHITE, HudReeval.VISIBILITY_AND_STRING)


rule "Players - HUD - Show own stats":
    hudSubtext(localPlayer if localPlayer.Is_Initialized else [], "{0}{1}".format("\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n", "{0}{1}{2}{3}".format(hudStat(true, "{0} {1}%".format(HUD_SYMBOL_HEALTH, 100 + hudBonus(Stat_Bonus.HEALTH))), hudStat(true, "+{0}%".format(hudBonus(Stat_Bonus.DAMAGE))), hudStat(true, "+{0}%".format(hudBonus(Stat_Bonus.HEALING))), hudStat(hudBonus(Stat_Bonus.DAMAGE_REDUCTION) != 0, "{0}%".format(hudBonus(Stat_Bonus.DAMAGE_REDUCTION))))), HudPosition.TOP, 9, Color.WHITE, HudReeval.VISIBILITY_AND_STRING)
