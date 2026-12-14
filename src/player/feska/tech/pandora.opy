#!mainFile "../../../main.opy"

# 潘多拉的魔盒: 把持有的全部科技整体重掷, 数量不变, 只从 FESKA_PANDORA_TECH_POOL(vars.opy)里抽。
# 重掷先撤销旧科技带来的持久状态(progression.opy 的 feskaRevokeTechState), 再按新列表重放,
# 所以数值加成、生命池、按钮禁用与特效都跟随新持有。本文件只有目录行。
#!define UPGRADE_ROW_PANDORA_BOX ["潘多拉的魔盒", "将你持有的所有费斯卡科技变为随机科技\n数量不变，只从固定的预置池中抽取", UPGRADE_KIND_TECH, 0, 1, 0, 0, 0, []]
