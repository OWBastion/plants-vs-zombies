#!mainFile "../main.opy"

# 与 main.opy 设置说明里的版本号保持一致。
#!define MODE_VERSION "v26.1220.3"

# 当前阶段剩余时间的比例(0-100): 进攻期按进攻计时, 准备期按准备计时, 条随时间缩短。
#!define hudWaveRemaining() 100 * (Wave_Attack_Time_Left / Wave_Attack_Duration if Is_Attack_Phase else Wave_Prep_Time_Left / Wave_Prep_Duration)
#!define hudWaveNumber() (Current_Wave if Is_Attack_Phase else Current_Wave + 1)
# 无尽模式超过设置的最大波次后分母显示 ∞; 非无尽模式打完设置的最大波次即结束, 不会超过。
#!define hudWaveLabel() ("第 {0}/∞ 波".format(hudWaveNumber()) if Endless_Enabled and hudWaveNumber() > Total_Wave_Count else "第 {0}/{1} 波".format(hudWaveNumber(), Total_Wave_Count))
# 首行末尾的 100 个全角空格(同 HEX.ow 的 TxT)把文本块撑得比左侧可用宽度更宽, 块被钉在屏幕左缘, 各行靠左对齐。
# 描述去掉手动换行, 单行显示; 选牌卡片仍使用带换行的原描述。
#!define HUD_LEFT_PAD "　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　　"
#!define hudTechName(slot) ("已质变：{0}".format(Upgrade_Catalog[localPlayer.Owned_Tech_Ids[slot]][UPGRADE_COLUMN_NAME]) if localPlayer.Owned_Tech_Ids[slot] in localPlayer.Transmuted_Tech_Ids else Upgrade_Catalog[localPlayer.Owned_Tech_Ids[slot]][UPGRADE_COLUMN_NAME])
#!define hudTechEntry(slot) ("【{0}】\n{1}\n".format(hudTechName(slot), "{0}".format(Upgrade_Catalog[localPlayer.Owned_Tech_Ids[slot]][UPGRADE_COLUMN_DESCRIPTION]).replace("\n", "")) if len(localPlayer.Owned_Tech_Ids) > slot else "")


# 只有生命符号能渲染, 其余项不加前缀。
#!define HUD_SYMBOL_HEALTH "♥"
#!define hudBonus(stat) localPlayer.Bonus_By_Stat[stat]
# 生命/增伤/治疗强度始终显示, 减伤为 0 时不显示, 避免一排 0 挤在一起。
#!define hudStat(shown, text) ("{0}    ".format(text) if shown else "")


rule "Players - HUD - Hide built-in HUD":
    @Event playerJoined
    @Team 2

    eventPlayer.disableGamemodeHud()


rule "Hud text":
    hudSubheader(getAllPlayers(), "选择植物并保护你的脑子（白色光柱）", HudPosition.RIGHT, 0, Color.WHITE, HudReeval.VISIBILITY_AND_STRING)
    hudSubheader(getAllPlayers(), "准备时间结束后将不能移动", HudPosition.RIGHT, 0, Color.WHITE, HudReeval.VISIBILITY_AND_STRING)


rule "Players - HUD - Show round":
    hudSubheader(getAllPlayers(), "植物大战僵尸 PvE  {0}".format(MODE_VERSION), HudPosition.TOP, 0, Color.WHITE, HudReeval.VISIBILITY_AND_STRING)
    progressBarHud(getAllPlayers(), hudWaveRemaining(), "{0}  {1} {2}s".format(hudWaveLabel(), "进攻" if Is_Attack_Phase else "准备", ceil(Wave_Attack_Time_Left if Is_Attack_Phase else Wave_Prep_Time_Left)), HudPosition.TOP, 1, Color.RED if Is_Attack_Phase else Color.GREEN, Color.WHITE, ProgressHudReeval.VISIBILITY_VALUES_AND_COLOR)


rule "Players - HUD - Show own tech":
    hudSubtext(getPlayers(Team.2), "费斯卡科技 {0}/{1}{2}\n{3}{4}{5}{6}".format(len(localPlayer.Owned_Tech_Ids), MAX_TECH_COUNT, HUD_LEFT_PAD, hudTechEntry(0), hudTechEntry(1), hudTechEntry(2), hudTechEntry(3)), HudPosition.LEFT, 0, Color.WHITE, HudReeval.VISIBILITY_AND_STRING)


# 个人属性放在屏幕下方: HUD 文本无法直接贴底, 与 Bastion 一样用开头的换行把内容挤到底部。
rule "Players - HUD - Show own stats":
    hudSubtext(localPlayer if localPlayer.Is_Initialized else [], "{0}{1}".format("\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n\n", "{0}{1}{2}{3}".format(hudStat(true, "{0} {1}%".format(HUD_SYMBOL_HEALTH, 100 + hudBonus(Stat_Bonus.HEALTH))), hudStat(true, "+{0}%".format(hudBonus(Stat_Bonus.DAMAGE))), hudStat(true, "+{0}%".format(hudBonus(Stat_Bonus.HEALING))), hudStat(hudBonus(Stat_Bonus.DAMAGE_REDUCTION) != 0, "{0}%".format(hudBonus(Stat_Bonus.DAMAGE_REDUCTION))))), HudPosition.TOP, 9, Color.WHITE, HudReeval.VISIBILITY_AND_STRING)
