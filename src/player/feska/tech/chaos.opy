#!mainFile "../../../main.opy"

# 质变：混沌: 确认时从当前可发牌科技里随机取一项直接持有, 本卡自身不占科技槽。
# 抽法与发牌共用 feskaBuildPool 的过滤(未持有、未出现、唯一/限量、英雄与弹药限制), 再剔除这两张卡自身。
#!define UPGRADE_ROW_CHAOS ["质变：混沌", "随机获得一个你还没有的费斯卡科技", UPGRADE_KIND_TECH, 0, 1, 0, 0, 0, []]

def feskaChaosGrantTech():
    @Name "Feska - Chaos grant tech"

    # 抽到的科技由 feskaAcquireTech 写入持有列表, 它的数值与常驻规则照常生效。
    feskaBuildPool()
    Target_Player.Candidate_Upgrade_Ids = Target_Player.Candidate_Upgrade_Ids.filter(lambda upgrade: upgrade != Tech_Id.CHAOS and upgrade != Tech_Id.PANDORA_BOX)
    if len(Target_Player.Candidate_Upgrade_Ids) == 0:
        smallMessage(Target_Player, "质变：混沌：已没有可获得的科技")
        return
    Granted_Tech_Id = random.choice(Target_Player.Candidate_Upgrade_Ids)
    # 先发提示再发放: 抽到光子护盾时整队重发会改写 Target_Player, 之后的提示就找错人了。
    smallMessage(Target_Player, "质变：混沌 → {0}".format(Upgrade_Catalog[Granted_Tech_Id][UPGRADE_COLUMN_NAME]))
    feskaAcquireTech()
