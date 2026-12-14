#!mainFile "../../../main.opy"

# 质变：混沌: 确认时从当前可发牌科技里随机取一项直接持有, 本卡自身不占科技槽。
# 抽法与发牌共用 feskaBuildPool 的过滤(未持有、未出现、唯一/限量、英雄与弹药限制), 结果由
# progression.opy 的确认分支处理, 因此本文件只有目录行。
#!define UPGRADE_ROW_CHAOS ["质变：混沌", "随机获得一个你还没有的费斯卡科技", UPGRADE_KIND_TECH, 0, 1, 0, 0, 0, []]
