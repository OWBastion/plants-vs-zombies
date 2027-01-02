#!mainFile "../main.opy"

def feskaRefreshMods():
    @Name "Feska - refresh damage modifiers"

    # 复仇增伤直接计入伤害百分比公式, 修改器开启 DMGPERCENT 重算, 人数变化自动生效。
    Feska_Percent_Cache = (
        (
            100
            + eventPlayer.Bonus_By_Stat[Stat_Bonus.DAMAGE]
            + (20 if eventPlayer.Is_Alone else 0)
            + (25 * (getNumberOfPlayers(Team.2) - getNumberOfLivingPlayers(Team.2)) if Tech_Id.REVENGE in eventPlayer.Owned_Tech_Ids else 0)
            + eventPlayer.Missing_Health_Percent
        )
        * (0.1 if eventPlayer.Is_Modified_Version else 1)
    )
    if eventPlayer.Damage_Modification_Id == null or eventPlayer.Damage_Modification_Percent != Feska_Percent_Cache:
        if eventPlayer.Damage_Modification_Id != null:
            stopDamageModification(eventPlayer.Damage_Modification_Id)
        startDamageModification(getPlayers(Team.1), eventPlayer, Feska_Percent_Cache, DamageReeval.RECEIVERS_DAMAGERS_AND_DMGPERCENT)
        eventPlayer.Damage_Modification_Id = getLastDamageModification()
        eventPlayer.Damage_Modification_Percent = Feska_Percent_Cache
    Feska_Percent_Cache = (
        500 if eventPlayer.Is_Modified_Version
        else 100 - min(
            eventPlayer.Bonus_By_Stat[Stat_Bonus.DAMAGE_REDUCTION] + (15 if eventPlayer.Is_Alone else 0) + (40 if eventPlayer.Is_Resolute else 0) + eventPlayer.Missing_Health_Percent,
            90
        )
    )
    if Feska_Percent_Cache >= 100 and not eventPlayer.Is_Modified_Version:
        if eventPlayer.Received_Modification_Id != null:
            stopDamageModification(eventPlayer.Received_Modification_Id)
            eventPlayer.Received_Modification_Id = null
        eventPlayer.Received_Modification_Percent = 100
    elif eventPlayer.Received_Modification_Id == null or eventPlayer.Received_Modification_Percent != Feska_Percent_Cache:
        if eventPlayer.Received_Modification_Id != null:
            stopDamageModification(eventPlayer.Received_Modification_Id)
        startDamageModification(eventPlayer, getPlayers(Team.1), Feska_Percent_Cache, DamageReeval.RECEIVERS_DAMAGERS_AND_DMGPERCENT)
        eventPlayer.Received_Modification_Id = getLastDamageModification()
        eventPlayer.Received_Modification_Percent = Feska_Percent_Cache


def feskaApplyUpgradeStats():
    @Name "Feska - apply upgrade stats"

    eventPlayer.setMaxHealth(100 + eventPlayer.Bonus_By_Stat[Stat_Bonus.HEALTH])
    eventPlayer.setHealingDealt(100 + eventPlayer.Bonus_By_Stat[Stat_Bonus.HEALING])
    feskaRefreshMods()


def feskaStopBerserk():
    @Name "Feska - stop berserk"

    if Target_Player.Is_Berserk == true:
        Target_Player.Is_Berserk = false
        Target_Player.setHealingReceived(100 + 10 * Target_Player.Bonus_By_Stat[Stat_Bonus.HEALING_RECEIVED])
    Temp_Pool_Tag = Temp_Pool_Id.BERSERK
    feskaClearTempPoolsByTag()


def feskaApplyOnePunchAttackLocks():
    @Name "Feska - apply one punch attack locks"

    if Target_Player.getHero() in FESKA_ONE_PUNCH_PRIMARY_MELEE_HEROES:
        Target_Player.setPrimaryFireEnabled(true)
    else:
        Target_Player.setPrimaryFireEnabled(false)
    if Target_Player.getHero() in FESKA_ONE_PUNCH_SECONDARY_MELEE_HEROES:
        Target_Player.setSecondaryFireEnabled(true)
    else:
        Target_Player.setSecondaryFireEnabled(false)
    Target_Player.setAbility1Enabled(false)
    Target_Player.setAbility2Enabled(false)
    Target_Player.setUltEnabled(false)
    Target_Player.setMeleeEnabled(true)


def feskaRefreshWavePools():
    @Name "Feska - refresh wave pools"

    # 每波开始为所有存活玩家重建整池型额外生命(反应装甲/坚定/光子护盾), 按当前属性重算并补满。
    Player_List = getLivingPlayers(Team.2).filter(lambda player: not player.isDummy())
    for Loop_Index in range(len(Player_List)):
        Target_Player = Player_List[Loop_Index]
        feskaApplyWavePools()


# 科技共用的技能冷却扣减: 调用方先设置 Cooldown_Reduce_Buttons 与 Cooldown_Reduce_Amount。
# 只压缩正在冷却中的槽位, 写入值夹到 0; Cooldown_Slot / Cooldown_Button 与 cooldown_loop.opy 共用同一套按键下标。
def feskaReduceCooldowns():
    @Name "Feska - reduce cooldowns"

    for Cooldown_Slot in range(len(Cooldown_Reduce_Buttons)):
        Cooldown_Button = Cooldown_Reduce_Buttons[Cooldown_Slot]
        Cooldown_Current = eventPlayer.getAbilityCooldown(Cooldown_Button)
        if Cooldown_Current > 0:
            eventPlayer.setAbilityCooldown(Cooldown_Button, max(0, Cooldown_Current - Cooldown_Reduce_Amount))


def feskaBuildBasePool():
    @Name "Feska - build base tech pool"

    Target_Player.Tech_Pool_Base = Tech_Catalog_Indexes.filter(lambda upgrade: feskaTechHeroAllowed(Target_Player.getHero(), upgrade))
    Target_Player.Tech_Pool_Base_Hero = Target_Player.getHero()


def feskaBuildPool():
    @Name "Feska - build candidate pool"

    if Target_Player.Tech_Pool_Base_Hero != Target_Player.getHero() or len(Target_Player.Tech_Pool_Base) == 0:
        feskaBuildBasePool()
    if Target_Player.Current_Choice_Kind == Choice_Kind.TECH:
        # 单次过滤完成全部随局面变化的条件; 弹匣上限随英雄脚本变化, 不进静态抽池, 每次发牌按当前读数判断。
        Target_Player.Candidate_Upgrade_Ids = Target_Player.Tech_Pool_Base.filter(lambda upgrade: upgrade not in Target_Player.Owned_Tech_Ids and upgrade not in Target_Player.Seen_Tech_Ids and not feskaTechConflict(Target_Player, upgrade) and not (upgrade == Tech_Id.SILVER_BULLET and Target_Player.getMaxAmmo(0) <= 0) and not (upgrade == Tech_Id.METHODICAL and (Target_Player.getMaxAmmo(0) <= 10 or Target_Player.getMaxAmmo(0) > 150)) and not (upgrade == Tech_Id.PANDORA_BOX and len(Target_Player.Owned_Tech_Ids) == 0))
        # 限量科技名额已满时从候选池剔除, 名单与上限统一来自 unique.opy。
        for Loop_Index in range(len(FESKA_LIMITED_TECH_IDS)):
            Limited_Tech = FESKA_LIMITED_TECH_IDS[Loop_Index]
            if feskaTechQuotaFull(Limited_Tech):
                Target_Player.Candidate_Upgrade_Ids = Target_Player.Candidate_Upgrade_Ids.filter(lambda upgrade: upgrade != Limited_Tech)
    else:
        Target_Player.Candidate_Upgrade_Ids = Stat_Catalog_Indexes


def feskaDealCards():
    @Name "Feska - deal cards"

    # 仅在选牌节点判定: 合法上限 = 全局基础上限(含生命/护甲强化) + 由消灭数反推的心之钢满成长复利上界。
    # 实际层数 <= floor(消灭数/20)、每层成长 <= 25、真实基础血量 <= MAX_HERO_BASE_HEALTH, 故合法玩家不会越界。
    if not Target_Player.Is_Modified_Version:
        Legal_Max_Health = MAX_HERO_BASE_HEALTH * (100 + Target_Player.Bonus_By_Stat[Stat_Bonus.HEALTH]) / 100 + 25 * Target_Player.Bonus_By_Stat[Stat_Bonus.ARMOR]
        for Loop_Index in range(floor(Target_Player.getNumberOfElims() / 20)):
            Legal_Max_Health += round(25 + 0.03 * Legal_Max_Health)
        if (
            Target_Player.Base_Max_Health * (100 + Target_Player.Bonus_By_Stat[Stat_Bonus.HEALTH]) / 100
            + Target_Player.Heartsteel_Flat_Health
            + 25 * Target_Player.Bonus_By_Stat[Stat_Bonus.ARMOR]
        ) > Legal_Max_Health + 50:
            Target_Player.Is_Modified_Version = true
            feskaRefreshMods()

    Target_Player.Selected_Card_Index = 0
    Target_Player.Card_Rerolled_Flags = [false, false, false]
    Target_Player.Is_Card_Panel_Visible = true
    if len(Target_Player.Owned_Tech_Ids) < MAX_TECH_COUNT and len(Target_Player.Owned_Tech_Ids) < floor(Finished_Wave_Count / 2) + 1:
        Target_Player.Current_Choice_Kind = Choice_Kind.TECH
    elif len(Target_Player.Owned_Tech_Ids) == MAX_TECH_COUNT and Target_Player.Pending_Stat_Upgrade_Count > 0:
        Target_Player.Current_Choice_Kind = Choice_Kind.STAT_UPGRADE
    else:
        Target_Player.Current_Choice_Kind = Choice_Kind.NONE
    if Target_Player.Current_Choice_Kind != Choice_Kind.NONE:
        feskaBuildPool()
        if len(Target_Player.Candidate_Upgrade_Ids) < 3:
            Target_Player.Current_Choice_Kind = Choice_Kind.NONE
            Target_Player.Card_Upgrade_Ids = []
            Target_Player.Candidate_Upgrade_Ids = []
        else:
            Target_Player.Candidate_Upgrade_Ids = random.shuffle(Target_Player.Candidate_Upgrade_Ids)
            Target_Player.Card_Upgrade_Ids = Target_Player.Candidate_Upgrade_Ids.slice(0, 3)
            Target_Player.Candidate_Upgrade_Ids = Target_Player.Candidate_Upgrade_Ids.slice(3, 3)
            if Target_Player.Current_Choice_Kind == Choice_Kind.TECH:
                for Loop_Index in range(3):
                    Target_Player.Seen_Tech_Ids.append(Target_Player.Card_Upgrade_Ids[Loop_Index])
            if Target_Player.Choice_Sound_Effect_Id != null:
                destroyEffect(Target_Player.Choice_Sound_Effect_Id)
            createEffect(Target_Player, Effect.ANA_NANO_BOOSTED_SOUND, Color.WHITE, Target_Player, 10, EffectReeval.NONE)
            Target_Player.Choice_Sound_Effect_Id = getLastCreatedEntity()
            Target_Player.Choice_Sound_Until = getTotalTimeElapsed() + 8


# 从 Target_Player 当前候选池随机取一张并从池中移除; 池空时把 Refill_Tech_Id 置空, 由调用方决定保留原牌还是放弃本轮选择。
def feskaTakeRefillCard():
    @Name "Feska - take refill card"

    if len(Target_Player.Candidate_Upgrade_Ids) == 0:
        Refill_Tech_Id = null
        return
    Refill_Tech_Id = random.choice(Target_Player.Candidate_Upgrade_Ids)
    Target_Player.Candidate_Upgrade_Ids = Target_Player.Candidate_Upgrade_Ids.filter(lambda upgrade: upgrade != Refill_Tech_Id)


def feskaRefreshInvalidCards():
    @Name "Feska - refresh invalid cards"

    # 手牌里某张牌变得不合法(英雄不符/名额已满)时只替换这一张并补一张新牌:
    # 其余上屏卡、刷新预留与各槽刷新次数都不动。补位池复用 feskaBuildPool 的整套过滤,
    # 再排除已在手里的上屏卡(已在 Seen_Tech_Ids)与预留卡(未上屏, 单独排除)。
    if Target_Player.Current_Choice_Kind == Choice_Kind.TECH and len(Target_Player.Card_Upgrade_Ids) == 3:
        Reserve_Cards_Cache = Target_Player.Candidate_Upgrade_Ids
        feskaBuildPool()
        Target_Player.Candidate_Upgrade_Ids = Target_Player.Candidate_Upgrade_Ids.filter(lambda upgrade: upgrade not in Reserve_Cards_Cache)
        for Refresh_Index in range(3):
            Refresh_Tech_Id = Target_Player.Card_Upgrade_Ids[Refresh_Index]
            if not feskaTechHeroAllowed(Target_Player.getHero(), Refresh_Tech_Id) or feskaTechQuotaFull(Refresh_Tech_Id):
                feskaTakeRefillCard()
                if Refill_Tech_Id == null:
                    # 没有可补的牌: 放弃本轮选择, 下一帧由 Offer upgrade 按当前状态重新发牌。
                    Target_Player.Current_Choice_Kind = Choice_Kind.NONE
                    Target_Player.Card_Upgrade_Ids = []
                    Target_Player.Candidate_Upgrade_Ids = []
                    return
                Target_Player.Card_Upgrade_Ids[Refresh_Index] = Refill_Tech_Id
                Target_Player.Seen_Tech_Ids.append(Refill_Tech_Id)
        New_Reserve_Cards = []
        for Refresh_Index in range(len(Reserve_Cards_Cache)):
            Refresh_Tech_Id = Reserve_Cards_Cache[Refresh_Index]
            if not feskaTechHeroAllowed(Target_Player.getHero(), Refresh_Tech_Id) or feskaTechQuotaFull(Refresh_Tech_Id):
                feskaTakeRefillCard()
                if Refill_Tech_Id != null:
                    New_Reserve_Cards.append(Refill_Tech_Id)
                    # 预留牌未上屏, 不进 Seen_Tech_Ids; 被刷新换出时再记。
            else:
                New_Reserve_Cards.append(Refresh_Tech_Id)
        Target_Player.Candidate_Upgrade_Ids = New_Reserve_Cards


def feskaCreateTechEffect():
    @Name "Feska - create tech effect"

    # 无敌类科技不在这里建特效: 共用初始化时按玩家只建一次的 Invincible_Effect_Ids,
    # 各科技只负责抬高 Invincible_Effect_Until。
    if Granted_Tech_Id == Tech_Id.BERSERK:
        createEffect(getPlayers(Team.2) if isGameInProgress() and Is_Attack_Phase and Target_Player.isAlive() and Target_Player.Is_Berserk else [], Effect.WINSTON_PRIMAL_RAGE, Color.RED, Target_Player, 1, EffectReeval.VISIBILITY)
        Target_Player.Tech_Effect_Ids.append(getLastCreatedEntity())
    elif Granted_Tech_Id == Tech_Id.LONE_WOLF:
        createEffect(getPlayers(Team.2) if isGameInProgress() and Is_Attack_Phase and Target_Player.isAlive() and Target_Player.Is_Alone else [], Effect.MERCY_DAMAGE_BOOSTED, Color.BLUE, Target_Player, 1, EffectReeval.VISIBILITY)
        Target_Player.Tech_Effect_Ids.append(getLastCreatedEntity())


def feskaAcquireTech():
    @Name "Feska - acquire tech"

    Target_Player.Owned_Tech_Ids.append(Granted_Tech_Id)
    if Granted_Tech_Is_Transmuted:
        Target_Player.Transmuted_Tech_Ids.append(Granted_Tech_Id)
    feskaCreateTechEffect()
    # 额外生命池不在这里建: 选牌确认末尾统一经 feskaApplyWavePools 按当前属性重建。
    if Granted_Tech_Id == Tech_Id.HEARTSTEEL:
        Target_Player.Elimination_Baseline = Target_Player.getNumberOfElims()
    # 限量/唯一科技被选走后, 其他未被锁定的玩家手里(上屏或刷新预留)若还留着这张牌, 只替换那一张。
    if Granted_Tech_Id in FESKA_LIMITED_TECH_IDS:
        Player_List = getPlayers(Team.2)
        for Loop_Index in range(len(Player_List)):
            if not Player_List[Loop_Index].isDummy() and Player_List[Loop_Index].Current_Choice_Kind == Choice_Kind.TECH and not Player_List[Loop_Index].Is_Choice_Locked and len(Player_List[Loop_Index].Card_Upgrade_Ids) == 3:
                Target_Player = Player_List[Loop_Index]
                feskaRefreshInvalidCards()


# def 必须先定义后使用, 而这两张卡的选择分支就在下面的确认规则里, 所以它们的子程序要在规则之前展开。
# 两个文件都只有目录行与子程序, 没有规则, 放在这里不影响规则顺序。
#!include "feska/tech/chaos.opy"
#!include "feska/tech/pandora.opy"


rule "Feska - Initialize player":
    @Event eachPlayer
    @Team 2
    @Condition not eventPlayer.isDummy()
    @Condition not eventPlayer.Is_Initialized

    eventPlayer.Owned_Tech_Ids = []
    eventPlayer.Transmuted_Tech_Ids = []
    eventPlayer.Seen_Tech_Ids = []
    eventPlayer.Conduit_Data = [[], [], [], []]
    eventPlayer.Bonus_By_Stat = [0, 0, 0, 0, 0, 0, 0, 0]
    # 首次生成时没有任何本模式生命池与 setMaxHealth 修改, 读取到的就是英雄原始生命组成。
    eventPlayer.Base_Health = eventPlayer.getMaxHealthOfType(Health.NORMAL)
    eventPlayer.Base_Armor = eventPlayer.getMaxHealthOfType(Health.ARMOR)
    eventPlayer.Base_Shields = eventPlayer.getMaxHealthOfType(Health.SHIELDS)
    eventPlayer.Base_Max_Health = eventPlayer.getMaxHealth()
    eventPlayer.Card_Upgrade_Ids = []
    eventPlayer.Candidate_Upgrade_Ids = []
    # 加入时预生成静态抽池, 首次发牌只叠加随局面变化的过滤。
    eventPlayer.Tech_Pool_Base = []
    eventPlayer.Tech_Pool_Base_Hero = null
    eventPlayer.Cooldown_Last_Seen = [0, 0, 0, 0, 0]
    eventPlayer.Cooldown_Applied = [false, false, false, false, false]
    eventPlayer.Pending_Stat_Upgrade_Count = 0
    eventPlayer.Taken_Stat_Upgrade_Count = 0
    eventPlayer.Current_Choice_Kind = Choice_Kind.NONE
    eventPlayer.Chosen_Upgrade_Id = null
    eventPlayer.Is_Card_Panel_Visible = true
    eventPlayer.Is_Choice_Locked = false
    eventPlayer.Selected_Card_Index = 0
    eventPlayer.Card_Rerolled_Flags = [false, false, false]
    eventPlayer.Restored_For_Hero = eventPlayer.getHero()
    eventPlayer.Needs_Stat_Restore = false
    eventPlayer.Choice_Sound_Effect_Id = null
    eventPlayer.Choice_Sound_Until = 0
    eventPlayer.Armor_Health_Pool = null
    eventPlayer.Elimination_Baseline = 0
    eventPlayer.Heartsteel_Flat_Health = 0
    eventPlayer.Heartsteel_Stacks = 0
    eventPlayer.Heartsteel_Health_Pool = null
    eventPlayer.Temp_Pool_Ids = []
    eventPlayer.Temp_Pool_Handles = []
    eventPlayer.Temp_Pool_Expire_At = []
    eventPlayer.Victory_Will_Used_This_Wave = false
    eventPlayer.Invincible_Effect_Until = 0
    eventPlayer.Invincible_Effect_Ids = null
    eventPlayer.Tech_Effect_Ids = []
    eventPlayer.Missing_Health_Percent = 0
    eventPlayer.Is_Resolute = false
    eventPlayer.Resolute_Until = 0
    eventPlayer.Bloodbath_Next_At = 0
    eventPlayer.Ammo_Before_Hit = 0
    eventPlayer.Methodical_Ammo_Before_Hit = 0
    eventPlayer.Is_Alone = false
    eventPlayer.Is_Spawning_Derived_Damage = false
    eventPlayer.Is_Berserk = false
    eventPlayer.Is_Berserk_Guard_Armed = false
    eventPlayer.Damage_Modification_Id = null
    eventPlayer.Received_Modification_Id = null
    eventPlayer.Sword_Range_Modification_Id = null
    eventPlayer.Judgment_Modification_Id = null
    eventPlayer.Giant_Slayer_Modification_Id = null
    eventPlayer.Is_Armor_Impact_Armed = false
    eventPlayer.Is_Mercy_Strike_Armed = false
    eventPlayer.Damage_Modification_Percent = 0
    eventPlayer.Received_Modification_Percent = 100
    feskaRefreshMods()
    Target_Player = eventPlayer
    feskaBuildBasePool()
    eventPlayer.Is_Initialized = true


rule "Feska - Initialize invincible effect":
    @Event eachPlayer
    @Team 2
    @Condition not eventPlayer.isDummy()
    @Condition eventPlayer.Is_Initialized
    @Condition eventPlayer.hasSpawned()
    @Condition eventPlayer.isAlive()
    @Condition eventPlayer.Invincible_Effect_Ids == null

    # 共享无敌特效: 每个玩家只创建一次视觉特效, 可见性由 Invincible_Effect_Until 变量持续重估;
    # 胜利意志、神圣光辉等只抬高时间戳, 不再各自创建/销毁特效。
    # 半径 200 与 VISIBILITY_POSITION_AND_RADIUS 对齐 Bastion 单体(胜利意志)与群体(向我靠拢)无敌事件的写法:
    # 群体无敌是每个实际获得无敌的玩家各显示一份自己的视觉特效, 而不是只给施法者挂一份。
    createEffect(getPlayers(Team.2) if Is_Attack_Phase and eventPlayer.isAlive() and getTotalTimeElapsed() < eventPlayer.Invincible_Effect_Until else [], Effect.BAPTISTE_IMMORTALITY_FIELD_PROTECTED, Color.YELLOW, eventPlayer, 200, EffectReeval.VISIBILITY_POSITION_AND_RADIUS)
    eventPlayer.Invincible_Effect_Ids = [getLastCreatedEntity()]


rule "Feska - Initialize invincible sound":
    @Event eachPlayer
    @Team 2
    @Condition not eventPlayer.isDummy()
    @Condition eventPlayer.Invincible_Effect_Ids != null
    @Condition len(eventPlayer.Invincible_Effect_Ids) < 2
    @Condition eventPlayer.hasSpawned()
    @Condition eventPlayer.isAlive()
    @Condition (Tech_Id.VICTORY_WILL in eventPlayer.Owned_Tech_Ids or Tech_Id.RADIANT in eventPlayer.Owned_Tech_Ids)

    # 音效只在科技拥有者身上: 只有拿到无敌类科技的玩家才补建一次共享音效句柄(同一玩家多个无敌科技共用),
    # 可见性直接复用 Invincible_Effect_Until, 不另设音效时间戳。新增无敌科技时把它的 Tech_Id 加进上面的拥有条件。
    createEffect(getPlayers(Team.2) if Is_Attack_Phase and eventPlayer.isAlive() and getTotalTimeElapsed() < eventPlayer.Invincible_Effect_Until else [], Effect.BAPTISTE_IMMORTALITY_FIELD_PROTECTED_SOUND, Color.YELLOW, eventPlayer, 200, EffectReeval.VISIBILITY_POSITION_AND_RADIUS)
    eventPlayer.Invincible_Effect_Ids.append(getLastCreatedEntity())


rule "Feska - Release player modifier":
    @Event playerLeft
    @Team 2
    @Condition eventPlayer.Is_Initialized

    if eventPlayer.Damage_Modification_Id != null:
        stopDamageModification(eventPlayer.Damage_Modification_Id)
    if eventPlayer.Received_Modification_Id != null:
        stopDamageModification(eventPlayer.Received_Modification_Id)
    if eventPlayer.Sword_Range_Modification_Id != null:
        stopDamageModification(eventPlayer.Sword_Range_Modification_Id)
    if eventPlayer.Judgment_Modification_Id != null:
        stopDamageModification(eventPlayer.Judgment_Modification_Id)
    if eventPlayer.Giant_Slayer_Modification_Id != null:
        stopDamageModification(eventPlayer.Giant_Slayer_Modification_Id)
    if eventPlayer.Choice_Sound_Effect_Id != null:
        destroyEffect(eventPlayer.Choice_Sound_Effect_Id)
        eventPlayer.Choice_Sound_Effect_Id = null
    eventPlayer.Damage_Modification_Id = null
    eventPlayer.Received_Modification_Id = null
    eventPlayer.Sword_Range_Modification_Id = null
    eventPlayer.Judgment_Modification_Id = null
    eventPlayer.Giant_Slayer_Modification_Id = null
    for Loop_Index in range(len(eventPlayer.Tech_Effect_Ids)):
        destroyEffect(eventPlayer.Tech_Effect_Ids[Loop_Index])
    eventPlayer.Tech_Effect_Ids = []
    if eventPlayer.Invincible_Effect_Ids != null:
        for Loop_Index in range(len(eventPlayer.Invincible_Effect_Ids)):
            destroyEffect(eventPlayer.Invincible_Effect_Ids[Loop_Index])
        eventPlayer.Invincible_Effect_Ids = null
    eventPlayer.Invincible_Effect_Until = 0
    if Tech_Id.DHARMA in eventPlayer.Owned_Tech_Ids:
        Dharma_Mod_Owner = null


rule "Feska - Offer upgrade":
    @Event eachPlayer
    @Team 2
    @Condition eventPlayer.Is_Initialized
    @Condition isGameInProgress()
    @Condition not Is_Attack_Phase
    @Condition not eventPlayer.Is_Choice_Locked
    @Condition eventPlayer.Current_Choice_Kind == Choice_Kind.NONE
    @Condition (
        len(eventPlayer.Owned_Tech_Ids) < min(MAX_TECH_COUNT, floor(Finished_Wave_Count / 2) + 1)
        or (len(eventPlayer.Owned_Tech_Ids) == MAX_TECH_COUNT and eventPlayer.Pending_Stat_Upgrade_Count > 0)
    )

    Target_Player = eventPlayer
    feskaDealCards()


rule "Feska - Toggle selection":
    @Event eachPlayer
    @Team 2
    @Condition not eventPlayer.Is_Choice_Locked
    @Condition eventPlayer.Current_Choice_Kind != Choice_Kind.NONE
    @Condition eventPlayer.isHoldingButton(Button.INTERACT)

    eventPlayer.Is_Card_Panel_Visible = not eventPlayer.Is_Card_Panel_Visible


rule "Feska - Next card":
    @Event eachPlayer
    @Team 2
    @Condition not eventPlayer.Is_Choice_Locked
    @Condition eventPlayer.Current_Choice_Kind != Choice_Kind.NONE
    @Condition eventPlayer.Is_Card_Panel_Visible
    @Condition eventPlayer.isHoldingButton(Button.MELEE)

    eventPlayer.Selected_Card_Index = (eventPlayer.Selected_Card_Index + 1) % 3


rule "Feska - Reroll card":
    @Event eachPlayer
    @Team 2
    @Condition not eventPlayer.Is_Choice_Locked
    @Condition eventPlayer.Current_Choice_Kind != Choice_Kind.NONE
    @Condition eventPlayer.Is_Card_Panel_Visible
    @Condition eventPlayer.isHoldingButton(Button.RELOAD)

    if eventPlayer.Card_Rerolled_Flags[eventPlayer.Selected_Card_Index]:
        smallMessage(eventPlayer, "这张卡已刷新过")
    else:
        for Loop_Index in range(len(eventPlayer.Candidate_Upgrade_Ids)):
            if len(eventPlayer.Candidate_Upgrade_Ids) == 0:
                break
            Refresh_Tech_Id = eventPlayer.Candidate_Upgrade_Ids[0]
            if feskaTechHeroAllowed(eventPlayer.getHero(), Refresh_Tech_Id) and not feskaTechQuotaFull(Refresh_Tech_Id):
                break
            eventPlayer.Candidate_Upgrade_Ids = eventPlayer.Candidate_Upgrade_Ids.slice(1, len(eventPlayer.Candidate_Upgrade_Ids) - 1)
        if len(eventPlayer.Candidate_Upgrade_Ids) == 0:
            smallMessage(eventPlayer, "没有可刷新的卡")
            return
        eventPlayer.Card_Upgrade_Ids[eventPlayer.Selected_Card_Index] = eventPlayer.Candidate_Upgrade_Ids[0]
        eventPlayer.Candidate_Upgrade_Ids = eventPlayer.Candidate_Upgrade_Ids.slice(1, len(eventPlayer.Candidate_Upgrade_Ids) - 1)
        if eventPlayer.Current_Choice_Kind == Choice_Kind.TECH:
            eventPlayer.Seen_Tech_Ids.append(eventPlayer.Card_Upgrade_Ids[eventPlayer.Selected_Card_Index])
        eventPlayer.Card_Rerolled_Flags[eventPlayer.Selected_Card_Index] = true


# 放弃本轮选牌: 隐藏面板状态复位为可再次发牌。只在 Confirm card 规则里调用, 操作对象是该规则的 eventPlayer。
def feskaCancelChoice():
    @Name "Feska - cancel choice"

    eventPlayer.Current_Choice_Kind = Choice_Kind.NONE
    eventPlayer.Is_Card_Panel_Visible = true
    eventPlayer.Is_Choice_Locked = false


rule "Feska - Confirm card":
    @Event eachPlayer
    @Team 2
    @Condition eventPlayer.isAlive()
    @Condition not eventPlayer.Is_Choice_Locked
    @Condition eventPlayer.Current_Choice_Kind != Choice_Kind.NONE
    @Condition eventPlayer.Is_Card_Panel_Visible
    @Condition eventPlayer.isHoldingButton(Button.CROUCH)

    eventPlayer.Is_Choice_Locked = true
    wait(0.35, Wait.IGNORE_CONDITION)
    if not eventPlayer.isAlive() or not eventPlayer.isHoldingButton(Button.CROUCH):
        eventPlayer.Is_Choice_Locked = false
        # 锁定期间被跳过的单卡替换在解锁后补上, 避免手牌长时间留着不合法或已被别人拿满的牌。
        if eventPlayer.Current_Choice_Kind == Choice_Kind.TECH and len(eventPlayer.Card_Upgrade_Ids) == 3:
            Target_Player = eventPlayer
            feskaRefreshInvalidCards()
        return
    eventPlayer.Chosen_Upgrade_Id = eventPlayer.Card_Upgrade_Ids[eventPlayer.Selected_Card_Index]
    if eventPlayer.Current_Choice_Kind == Choice_Kind.TECH:
        Granted_Tech_Is_Transmuted = false
        if eventPlayer.Chosen_Upgrade_Id == Tech_Id.CHAOS:
            Target_Player = eventPlayer
            feskaChaosPickReplacement()
            if Granted_Tech_Id == null:
                smallMessage(eventPlayer, "质变：混沌：已没有可获得的科技")
                feskaCancelChoice()
                return
            eventPlayer.Chosen_Upgrade_Id = Granted_Tech_Id
            Granted_Tech_Is_Transmuted = true
        # 长按等待期间英雄或名额可能已经变化: 只替换不可用的那一张, 保留其余手牌与刷新预留,
        # 等玩家松开按键后再重新确认(避免把替换后的卡直接当作原选择确认)。
        if not feskaTechHeroAllowed(eventPlayer.getHero(), eventPlayer.Chosen_Upgrade_Id) or feskaTechQuotaFull(eventPlayer.Chosen_Upgrade_Id):
            Target_Player = eventPlayer
            feskaRefreshInvalidCards()
            smallMessage(eventPlayer, "该科技已不可用，已更换为其他科技")
            waitUntil(not eventPlayer.isHoldingButton(Button.CROUCH))
            eventPlayer.Is_Choice_Locked = false
            return
        if feskaTechConflict(eventPlayer, eventPlayer.Chosen_Upgrade_Id):
            smallMessage(eventPlayer, "与已持有的科技冲突")
            feskaCancelChoice()
            return
        if eventPlayer.Chosen_Upgrade_Id == Tech_Id.PANDORA_BOX:
            Target_Player = eventPlayer
            feskaPandoraReroll()
            # 新科技的数值由各自规则累加; 这里先把退掉的旧数值落到最大生命与伤害修改器上。
            feskaApplyUpgradeStats()
        else:
            Granted_Tech_Id = eventPlayer.Chosen_Upgrade_Id
            Target_Player = eventPlayer
            feskaAcquireTech()
    else:
        eventPlayer.Pending_Stat_Upgrade_Count -= 1
        eventPlayer.Taken_Stat_Upgrade_Count += 1
        eventPlayer.Bonus_By_Stat[Stat_Bonus.DAMAGE] += Upgrade_Catalog[eventPlayer.Chosen_Upgrade_Id][UPGRADE_COLUMN_DAMAGE]
        eventPlayer.Bonus_By_Stat[Stat_Bonus.HEALTH] += Upgrade_Catalog[eventPlayer.Chosen_Upgrade_Id][UPGRADE_COLUMN_HEALTH]
        eventPlayer.Bonus_By_Stat[Stat_Bonus.HEALING] += Upgrade_Catalog[eventPlayer.Chosen_Upgrade_Id][UPGRADE_COLUMN_HEALING]
        feskaApplyUpgradeStats()
    Target_Player = eventPlayer
    if eventPlayer.Chosen_Upgrade_Id == Stat_Upgrade_Id.ARMOR:
        eventPlayer.Bonus_By_Stat[Stat_Bonus.ARMOR] += 1
        feskaApplyArmorPool()
    elif eventPlayer.Chosen_Upgrade_Id == Stat_Upgrade_Id.DAMAGE_REDUCTION:
        eventPlayer.Bonus_By_Stat[Stat_Bonus.DAMAGE_REDUCTION] += 3
        feskaRefreshMods()
    elif eventPlayer.Chosen_Upgrade_Id == Stat_Upgrade_Id.HEALING:
        eventPlayer.Bonus_By_Stat[Stat_Bonus.HEALING_RECEIVED] += 1
        eventPlayer.setHealingReceived(100 + 10 * eventPlayer.Bonus_By_Stat[Stat_Bonus.HEALING_RECEIVED])
    elif eventPlayer.Chosen_Upgrade_Id == Stat_Upgrade_Id.LIFESTEAL:
        eventPlayer.Bonus_By_Stat[Stat_Bonus.LIFESTEAL] += FESKA_STAT_LIFESTEAL_PERCENT
    elif eventPlayer.Chosen_Upgrade_Id == Stat_Upgrade_Id.OMNIVAMP:
        eventPlayer.Bonus_By_Stat[Stat_Bonus.OMNIVAMP] += FESKA_STAT_OMNIVAMP_PERCENT
    Target_Player = eventPlayer
    feskaApplyWavePools()
    smallMessage(eventPlayer, "已选择：{0}".format(Upgrade_Catalog[eventPlayer.Chosen_Upgrade_Id][UPGRADE_COLUMN_NAME]))
    eventPlayer.Card_Upgrade_Ids = []
    eventPlayer.Candidate_Upgrade_Ids = []
    eventPlayer.Current_Choice_Kind = Choice_Kind.NONE
    eventPlayer.Is_Card_Panel_Visible = false
    waitUntil(not eventPlayer.isHoldingButton(Button.CROUCH))
    eventPlayer.Is_Choice_Locked = false
    eventPlayer.Is_Card_Panel_Visible = true


rule "Feska - Stop choice sound":
    @Event eachPlayer
    @Team 2
    @Condition eventPlayer.Choice_Sound_Effect_Id != null
    @Condition getTotalTimeElapsed() >= eventPlayer.Choice_Sound_Until

    destroyEffect(eventPlayer.Choice_Sound_Effect_Id)
    eventPlayer.Choice_Sound_Effect_Id = null


rule "Feska - Restore stats on hero change or respawn":
    @Event eachPlayer
    @Team 2
    @Condition eventPlayer.Is_Initialized
    @Condition eventPlayer.isAlive()
    @Condition eventPlayer.hasSpawned()
    @Condition eventPlayer.Restored_For_Hero != eventPlayer.getHero() or eventPlayer.Needs_Stat_Restore

    # 先清理本模式生命池: 生命池是否跨死亡/换英雄保留未在工坊文档中明确, 先移除再重建,
    if eventPlayer.Armor_Health_Pool != null:
        removeHealthPool(eventPlayer.Armor_Health_Pool)
    if eventPlayer.Heartsteel_Health_Pool != null:
        removeHealthPool(eventPlayer.Heartsteel_Health_Pool)
    eventPlayer.Armor_Health_Pool = null
    eventPlayer.Heartsteel_Health_Pool = null
    Target_Player = eventPlayer
    feskaClearAllTempPools()
    # 换英雄后工坊重置 setMaxHealth 百分比, 清理生命池后读到的就是新英雄原始生命组成。
    if eventPlayer.Restored_For_Hero != eventPlayer.getHero():
        eventPlayer.Base_Health = eventPlayer.getMaxHealthOfType(Health.NORMAL)
        eventPlayer.Base_Armor = eventPlayer.getMaxHealthOfType(Health.ARMOR)
        eventPlayer.Base_Shields = eventPlayer.getMaxHealthOfType(Health.SHIELDS)
        eventPlayer.Base_Max_Health = eventPlayer.getMaxHealth()
        # 手牌按旧英雄抽的: 换成新英雄后只替换不再适用的单张牌, 其余手牌与刷新预留保留。
        if eventPlayer.Current_Choice_Kind == Choice_Kind.TECH:
            Target_Player = eventPlayer
            feskaRefreshInvalidCards()
    eventPlayer.Restored_For_Hero = eventPlayer.getHero()
    eventPlayer.Needs_Stat_Restore = false
    eventPlayer.Is_Choice_Locked = false
    # 换英雄/重生会重置全部技能冷却, 旧的读数比新冷却大时会把第一次施放误判成"冷却下降"。
    eventPlayer.Cooldown_Last_Seen = [0, 0, 0, 0, 0]
    eventPlayer.Cooldown_Applied = [false, false, false, false, false]
    eventPlayer.Is_Armor_Impact_Armed = false
    eventPlayer.Is_Mercy_Strike_Armed = false
    Target_Player = eventPlayer
    feskaStopBerserk()
    if eventPlayer.getHero() in FREE_MOVE_HEROES:
        eventPlayer.clearStatusEffect(Status.ROOTED)
        eventPlayer.stopForcingThrottle()
    elif Is_Attack_Phase:
        eventPlayer.startForcingThrottle(0, 0.01, 0, 0.01, 0, 0.01)
    # setMaxHealth 的参数是百分比, 不是生命点数。
    eventPlayer.setMaxHealth(100 + eventPlayer.Bonus_By_Stat[Stat_Bonus.HEALTH])
    if Tech_Id.GIANT in eventPlayer.Owned_Tech_Ids or Tech_Id.HEARTSTEEL in eventPlayer.Owned_Tech_Ids:
        eventPlayer.startScalingSize((2 if Tech_Id.GIANT in eventPlayer.Owned_Tech_Ids else 1) + 0.06 * eventPlayer.Heartsteel_Stacks, false)
    eventPlayer.setHealingDealt(100 + eventPlayer.Bonus_By_Stat[Stat_Bonus.HEALING])
    eventPlayer.setHealingReceived(100 + 10 * eventPlayer.Bonus_By_Stat[Stat_Bonus.HEALING_RECEIVED])
    if Tech_Id.NO_ULTIMATE in eventPlayer.Owned_Tech_Ids:
        eventPlayer.setUltEnabled(false)
    if Tech_Id.ULTIMATE_BOT in eventPlayer.Owned_Tech_Ids:
        # 换英雄/重生会重置技能启用状态, 和回归基本功一样按持有状态重放。
        eventPlayer.setAbility1Enabled(false)
        eventPlayer.setAbility2Enabled(false)
    if Tech_Id.ONE_PUNCH in eventPlayer.Owned_Tech_Ids:
        feskaApplyOnePunchAttackLocks()
    Target_Player = eventPlayer
    feskaApplyArmorPool()
    feskaApplyHeartsteelPool()
    feskaApplyWavePools()
    feskaRefreshMods()
    if Tech_Id.METHODICAL in eventPlayer.Owned_Tech_Ids:
        eventPlayer.setAmmo(0, 1)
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


rule "Feska - Invalidate hero on death":
    @Event playerDied
    @Team 2

    eventPlayer.Needs_Stat_Restore = true
    eventPlayer.Is_Berserk = false
    eventPlayer.Is_Berserk_Guard_Armed = false
    eventPlayer.Is_Choice_Locked = false
    eventPlayer.Is_Armor_Impact_Armed = false
    eventPlayer.Is_Mercy_Strike_Armed = false
    eventPlayer.Invincible_Effect_Until = 0


rule "Feska - Wave start":
    @Condition isGameInProgress()
    @Condition Is_Attack_Phase

    wait(0.016)
    getPlayers(Team.2).Victory_Will_Used_This_Wave = false
    feskaRefreshWavePools()


rule "Feska - Wave end cleanup":
    @Condition isGameInProgress()
    @Condition not Is_Attack_Phase

    Player_List = getPlayers(Team.2)
    for Loop_Index in range(len(Player_List)):
        Target_Player = Player_List[Loop_Index]
        feskaStopBerserk()
        Temp_Pool_Tag = Temp_Pool_Id.FLESH_REGENERATION
        feskaClearTempPoolsByTag()
        Player_List[Loop_Index].Victory_Will_Used_This_Wave = false


# include 顺序决定编译后的规则顺序, 所以有规则的科技按原规则顺序排列;
#!include "feska/tech/brutal.opy"
#!include "feska/tech/giant.opy"
#!include "feska/tech/cannon.opy"
#!include "feska/tech/basics.opy"
#!include "feska/tech/sword.opy"
#!include "feska/tech/aidkit.opy"
#!include "feska/tech/crusader.opy"
#!include "feska/tech/lone.opy"
#!include "feska/tech/repair.opy"
#!include "feska/tech/battery.opy"
#!include "feska/tech/lifesteal.opy"
#!include "feska/tech/heartsteel.opy"
#!include "feska/tech/thorns.opy"
#!include "feska/tech/cooker.opy"
#!include "feska/tech/purge.opy"
#!include "feska/tech/ice.opy"
#!include "feska/tech/sniper.opy"
#!include "feska/tech/freeze_all.opy"
#!include "feska/tech/f5.opy"
#!include "feska/tech/flesh.opy"
#!include "feska/tech/tower.opy"
#!include "feska/tech/will.opy"
#!include "feska/tech/berserk.opy"
#!include "feska/tech/radiant.opy"
#!include "feska/tech/reactive.opy"
#!include "feska/tech/ignite.opy"
#!include "feska/tech/crit.opy"
#!include "feska/tech/ultloop.opy"
#!include "feska/tech/execute.opy"
#!include "feska/tech/steadfast.opy"
#!include "feska/tech/painful_healing.opy"
#!include "feska/tech/indomitable.opy"
#!include "feska/tech/resolute.opy"
#!include "feska/tech/knockdown.opy"
#!include "feska/tech/silver_bullet.opy"
#!include "feska/tech/dharma.opy"
#!include "feska/tech/death_rattle.opy"
#!include "feska/tech/unyielding.opy"
#!include "feska/tech/death_dance.opy"
#!include "feska/tech/methodical.opy"
#!include "feska/tech/ultimate_bot.opy"
#!include "feska/tech/judgment.opy"
#!include "feska/tech/bloodbath.opy"
#!include "feska/tech/cooldown_loop.opy"
#!include "feska/tech/revenge.opy"
#!include "feska/tech/one_punch.opy"
#!include "feska/tech/armor_impact.opy"
#!include "feska/tech/mercy_strike.opy"
#!include "feska/tech/giant_slayer.opy"
#!include "feska/tech/uppercut.opy"
#!include "feska/tech/nimble_strike.opy"
#!include "feska/tech/infernal_conduit.opy"


rule "Feska - Upgrade catalog":
    Upgrade_Catalog = [
        UPGRADE_ROW_BRUTAL,
        UPGRADE_ROW_GIANT,
        UPGRADE_ROW_SELF_REPAIR,
        UPGRADE_ROW_LIFESTEAL,
        UPGRADE_ROW_THORNS,
        UPGRADE_ROW_PRESSURE_COOKER,
        UPGRADE_ROW_GLASS_CANNON,
        ["属性强化：伤害", "造成的伤害提高 8%", UPGRADE_KIND_STAT, 0, 1, 8, 0, 0, []],
        ["属性强化：生命", "最大生命值提高 12%", UPGRADE_KIND_STAT, 0, 1, 0, 12, 0, []],
        ["属性强化：治疗强度", "造成与受到的治疗提高 10%", UPGRADE_KIND_STAT, 0, 1, 0, 0, 10, []],
        ["属性强化：均衡", "伤害提高 4%，最大生命值提高 6%", UPGRADE_KIND_STAT, 0, 1, 4, 6, 0, []],
        ["属性强化：共鸣", "伤害提高 4%，造成的治疗效果提高 6%", UPGRADE_KIND_STAT, 0, 1, 4, 0, 6, []],
        ["属性强化：养护", "最大生命值提高 6%，造成的治疗效果提高 6%", UPGRADE_KIND_STAT, 0, 1, 0, 6, 6, []],
        UPGRADE_ROW_SOUL_PURGE,
        UPGRADE_ROW_ICE,
        UPGRADE_ROW_NO_ULTIMATE,
        UPGRADE_ROW_DRAW_SWORD,
        UPGRADE_ROW_SNIPER,
        UPGRADE_ROW_FREEZE_ALL,
        UPGRADE_ROW_ABILITY_REFRESH,
        UPGRADE_ROW_HEARTSTEEL,
        UPGRADE_ROW_SHIELD,
        UPGRADE_ROW_FLESH_REGENERATION,
        UPGRADE_ROW_HEALING_TOWER,
        UPGRADE_ROW_VICTORY_WILL,
        UPGRADE_ROW_ULTIMATE_CHARGE,
        UPGRADE_ROW_LONE_WOLF,
        ["属性强化：护甲", "永久获得 25 点可治疗护甲", UPGRADE_KIND_STAT, 0, 1, 0, 0, 0, []],
        ["属性强化：减伤", "受到的伤害降低 3%", UPGRADE_KIND_STAT, 0, 1, 0, 0, 0, []],
        UPGRADE_ROW_FIRST_AID_KIT,
        UPGRADE_ROW_RADIANT,
        UPGRADE_ROW_CRUSADER,
        UPGRADE_ROW_REACTIVE,
        UPGRADE_ROW_BERSERK,
        UPGRADE_ROW_IGNITE,
        UPGRADE_ROW_CRIT,
        UPGRADE_ROW_ULTIMATE_LOOP,
        UPGRADE_ROW_EXECUTE,
        UPGRADE_ROW_STEADFAST,
        UPGRADE_ROW_PAINFUL_HEALING,
        UPGRADE_ROW_INDOMITABLE,
        UPGRADE_ROW_RESOLUTE,
        UPGRADE_ROW_KNOCKDOWN,
        UPGRADE_ROW_SILVER_BULLET,
        UPGRADE_ROW_DHARMA,
        UPGRADE_ROW_DEATH_RATTLE,
        UPGRADE_ROW_UNYIELDING,
        UPGRADE_ROW_DEATH_DANCE,
        UPGRADE_ROW_METHODICAL,
        UPGRADE_ROW_ULTIMATE_BOT,
        UPGRADE_ROW_JUDGMENT,
        UPGRADE_ROW_BLOODBATH,
        UPGRADE_ROW_COOLDOWN_LOOP,
        UPGRADE_ROW_COOLDOWN_LOOP_GROWTH,
        UPGRADE_ROW_REVENGE,
        UPGRADE_ROW_ONE_PUNCH,
        UPGRADE_ROW_CHAOS,
        UPGRADE_ROW_PANDORA_BOX,
        UPGRADE_ROW_ARMOR_IMPACT,
        UPGRADE_ROW_MERCY_STRIKE,
        UPGRADE_ROW_GIANT_SLAYER,
        UPGRADE_ROW_UPPERCUT,
        UPGRADE_ROW_NIMBLE_STRIKE,
        ["属性强化：生命汲取", "获得{0}%生命汲取".format(FESKA_STAT_LIFESTEAL_PERCENT), UPGRADE_KIND_STAT, 0, 1, 0, 0, 0, []],
        ["属性强化：全能吸血", "获得{0}%全能吸血".format(FESKA_STAT_OMNIVAMP_PERCENT), UPGRADE_KIND_STAT, 0, 1, 0, 0, 0, []],
        UPGRADE_ROW_INFERNAL_CONDUIT
    ]
    Tech_Catalog_Indexes = []
    Stat_Catalog_Indexes = []
    for Loop_Index in range(len(Upgrade_Catalog)):
        if Upgrade_Catalog[Loop_Index][UPGRADE_COLUMN_ENABLED] != 1:
            continue
        if Upgrade_Catalog[Loop_Index][UPGRADE_COLUMN_KIND] == UPGRADE_KIND_STAT:
            Stat_Catalog_Indexes.append(Loop_Index)
        else:
            Tech_Catalog_Indexes.append(Loop_Index)


rule "Feska - Selection HUD":
    hudSubheader(localPlayer if localPlayer.Current_Choice_Kind != Choice_Kind.NONE and localPlayer.Is_Card_Panel_Visible else [], "选择费斯卡科技（{0}/4）".format(len(localPlayer.Owned_Tech_Ids) + 1) if localPlayer.Current_Choice_Kind == Choice_Kind.TECH else "属性强化（待选 {0} 次）".format(localPlayer.Pending_Stat_Upgrade_Count), HudPosition.TOP, 2, Color.YELLOW, HudReeval.VISIBILITY_AND_STRING)
    hudSubtext(localPlayer if localPlayer.Current_Choice_Kind != Choice_Kind.NONE and localPlayer.Is_Card_Panel_Visible else [], "{0} 切换    长按 {1} 确认".format(inputBindingString(Button.MELEE), inputBindingString(Button.CROUCH)), HudPosition.TOP, 3, Color.WHITE, HudReeval.VISIBILITY_AND_STRING)
    hudSubtext(localPlayer if localPlayer.Current_Choice_Kind != Choice_Kind.NONE and localPlayer.Is_Card_Panel_Visible else [], "{0} 刷新    {1} 隐藏".format(inputBindingString(Button.RELOAD), inputBindingString(Button.INTERACT)), HudPosition.TOP, 4, Color.WHITE, HudReeval.VISIBILITY_AND_STRING)
    createInWorldText(
        localPlayer if localPlayer.Current_Choice_Kind != Choice_Kind.NONE and localPlayer.Is_Card_Panel_Visible else [],
        "▶ 【{0}】 ◀".format(Upgrade_Catalog[localPlayer.Card_Upgrade_Ids[0]][UPGRADE_COLUMN_NAME]) if localPlayer.Selected_Card_Index == 0 else "【{0}】".format(Upgrade_Catalog[localPlayer.Card_Upgrade_Ids[0]][UPGRADE_COLUMN_NAME]),
        localPlayer.getEyePosition() + 30 * (
            1.7 * worldVector(Vector.LEFT, localPlayer, Transform.ROTATION)
            + 0.4 * directionFromAngles(localPlayer.getHorizontalFacingAngle(), localPlayer.getVerticalFacingAngle() - 90)
            + 3 * localPlayer.getFacingDirection()
        ),
        2.2,
        Clip.NONE,
        WorldTextReeval.VISIBILITY_POSITION_STRING_AND_COLOR,
        Color.YELLOW if localPlayer.Selected_Card_Index == 0 else Color.WHITE,
        SpecVisibility.NEVER
    )
    createInWorldText(
        localPlayer if localPlayer.Current_Choice_Kind != Choice_Kind.NONE and localPlayer.Is_Card_Panel_Visible else [],
        "{0}\n\n刷新 {1}/1".format(Upgrade_Catalog[localPlayer.Card_Upgrade_Ids[0]][UPGRADE_COLUMN_DESCRIPTION], 0 if localPlayer.Card_Rerolled_Flags[0] else 1),
        localPlayer.getEyePosition() + 30 * (
            1.7 * worldVector(Vector.LEFT, localPlayer, Transform.ROTATION)
            + -0.15 * directionFromAngles(localPlayer.getHorizontalFacingAngle(), localPlayer.getVerticalFacingAngle() - 90)
            + 3 * localPlayer.getFacingDirection()
        ),
        1.1,
        Clip.NONE,
        WorldTextReeval.VISIBILITY_POSITION_STRING_AND_COLOR,
        Color.YELLOW if localPlayer.Selected_Card_Index == 0 else Color.WHITE,
        SpecVisibility.NEVER
    )
    createInWorldText(
        localPlayer if localPlayer.Current_Choice_Kind != Choice_Kind.NONE and localPlayer.Is_Card_Panel_Visible else [],
        "▶ 【{0}】 ◀".format(Upgrade_Catalog[localPlayer.Card_Upgrade_Ids[1]][UPGRADE_COLUMN_NAME]) if localPlayer.Selected_Card_Index == 1 else "【{0}】".format(Upgrade_Catalog[localPlayer.Card_Upgrade_Ids[1]][UPGRADE_COLUMN_NAME]),
        localPlayer.getEyePosition() + 30 * (
            0 * worldVector(Vector.LEFT, localPlayer, Transform.ROTATION)
            + 0.4 * directionFromAngles(localPlayer.getHorizontalFacingAngle(), localPlayer.getVerticalFacingAngle() - 90)
            + 3 * localPlayer.getFacingDirection()
        ),
        2.2,
        Clip.NONE,
        WorldTextReeval.VISIBILITY_POSITION_STRING_AND_COLOR,
        Color.YELLOW if localPlayer.Selected_Card_Index == 1 else Color.WHITE,
        SpecVisibility.NEVER
    )
    createInWorldText(
        localPlayer if localPlayer.Current_Choice_Kind != Choice_Kind.NONE and localPlayer.Is_Card_Panel_Visible else [],
        "{0}\n\n刷新 {1}/1".format(Upgrade_Catalog[localPlayer.Card_Upgrade_Ids[1]][UPGRADE_COLUMN_DESCRIPTION], 0 if localPlayer.Card_Rerolled_Flags[1] else 1),
        localPlayer.getEyePosition() + 30 * (
            0 * worldVector(Vector.LEFT, localPlayer, Transform.ROTATION)
            + -0.15 * directionFromAngles(localPlayer.getHorizontalFacingAngle(), localPlayer.getVerticalFacingAngle() - 90)
            + 3 * localPlayer.getFacingDirection()
        ),
        1.1,
        Clip.NONE,
        WorldTextReeval.VISIBILITY_POSITION_STRING_AND_COLOR,
        Color.YELLOW if localPlayer.Selected_Card_Index == 1 else Color.WHITE,
        SpecVisibility.NEVER
    )
    createInWorldText(
        localPlayer if localPlayer.Current_Choice_Kind != Choice_Kind.NONE and localPlayer.Is_Card_Panel_Visible else [],
        "▶ 【{0}】 ◀".format(Upgrade_Catalog[localPlayer.Card_Upgrade_Ids[2]][UPGRADE_COLUMN_NAME]) if localPlayer.Selected_Card_Index == 2 else "【{0}】".format(Upgrade_Catalog[localPlayer.Card_Upgrade_Ids[2]][UPGRADE_COLUMN_NAME]),
        localPlayer.getEyePosition() + 30 * (
            -1.7 * worldVector(Vector.LEFT, localPlayer, Transform.ROTATION)
            + 0.4 * directionFromAngles(localPlayer.getHorizontalFacingAngle(), localPlayer.getVerticalFacingAngle() - 90)
            + 3 * localPlayer.getFacingDirection()
        ),
        2.2,
        Clip.NONE,
        WorldTextReeval.VISIBILITY_POSITION_STRING_AND_COLOR,
        Color.YELLOW if localPlayer.Selected_Card_Index == 2 else Color.WHITE,
        SpecVisibility.NEVER
    )
    createInWorldText(
        localPlayer if localPlayer.Current_Choice_Kind != Choice_Kind.NONE and localPlayer.Is_Card_Panel_Visible else [],
        "{0}\n\n刷新 {1}/1".format(Upgrade_Catalog[localPlayer.Card_Upgrade_Ids[2]][UPGRADE_COLUMN_DESCRIPTION], 0 if localPlayer.Card_Rerolled_Flags[2] else 1),
        localPlayer.getEyePosition() + 30 * (
            -1.7 * worldVector(Vector.LEFT, localPlayer, Transform.ROTATION)
            + -0.15 * directionFromAngles(localPlayer.getHorizontalFacingAngle(), localPlayer.getVerticalFacingAngle() - 90)
            + 3 * localPlayer.getFacingDirection()
        ),
        1.1,
        Clip.NONE,
        WorldTextReeval.VISIBILITY_POSITION_STRING_AND_COLOR,
        Color.YELLOW if localPlayer.Selected_Card_Index == 2 else Color.WHITE,
        SpecVisibility.NEVER
    )


rule "Feska - Stat lifesteal":
    @Event playerDealtDamage
    @Team 2
    @Condition eventPlayer.Bonus_By_Stat[Stat_Bonus.LIFESTEAL] > 0
    @Condition victim.getTeam() == Team.1
    @Condition eventDamage > 0
    @Condition eventPlayer.isAlive()
    @Condition not eventPlayer.Is_Berserk
    @Condition eventAbility in [Button.PRIMARY_FIRE, Button.SECONDARY_FIRE, Button.MELEE]

    heal(eventPlayer, eventPlayer, eventDamage * eventPlayer.Bonus_By_Stat[Stat_Bonus.LIFESTEAL] / 100)


rule "Feska - Stat omnivamp":
    @Event playerDealtDamage
    @Team 2
    @Condition eventPlayer.Bonus_By_Stat[Stat_Bonus.OMNIVAMP] > 0
    @Condition victim.getTeam() == Team.1
    @Condition eventDamage > 0
    @Condition eventPlayer.isAlive()
    @Condition not eventPlayer.Is_Berserk
    @Condition not eventPlayer.Is_Spawning_Derived_Damage

    heal(eventPlayer, eventPlayer, eventDamage * eventPlayer.Bonus_By_Stat[Stat_Bonus.OMNIVAMP] / 100)
