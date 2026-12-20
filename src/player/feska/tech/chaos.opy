#!mainFile "../../../main.opy"

# (未持有、未出现、唯一/限量、英雄与弹药限制), 再剔除混沌与潘多拉自身。
#!define UPGRADE_ROW_CHAOS ["质变：混沌", "随机获得一个费斯卡科技", UPGRADE_KIND_TECH, 0, 1, 0, 0, 0, []]

def feskaChaosPickReplacement():
    @Name "Feska - Chaos pick replacement"

    feskaBuildPool()
    Target_Player.Candidate_Upgrade_Ids = Target_Player.Candidate_Upgrade_Ids.filter(lambda upgrade: upgrade != Tech_Id.CHAOS and upgrade != Tech_Id.PANDORA_BOX)
    if len(Target_Player.Candidate_Upgrade_Ids) == 0:
        Granted_Tech_Id = null
        return
    Granted_Tech_Id = random.choice(Target_Player.Candidate_Upgrade_Ids)
