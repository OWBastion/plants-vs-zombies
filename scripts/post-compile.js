// 编译后对最终文本的修正。用法: node scripts/post-compile.js <编译输出路径>
// wright 0.43.1 把 chase 全局变量动作的变量参数输出成「全局.变量名」, 客户端只接受裸变量名 (workshop-rs#620, 修复后删除本脚本)。
// #!postCompileHook 在 wright 重新解析之前运行, 前缀会被再次加上, 所以只能在这里处理。
const fs = require("fs");
const path = process.argv[2];
let content = fs.readFileSync(path, "utf8").replace(/(持续追踪全局变量\()全局\./g, "$1");

// wright 0.50.1 缺少 hero.doctrine / hero.hudson 的 zh-CN 映射。源码用占位英雄编译，这里改回真正的英雄与技能名。
const heroBlocks = [
    [/^(\s*)金驭 \{\n\s*音速斥力场冷却时间: 50%\n(\s*)\}$/gm, "$1血律 {\n$1    焕生无人机冷却时间: 50%\n$2}"],
    [/^(\s*)安燃 \{\n\s*怒炎冲冷却时间: 50%\n(\s*)\}$/gm, "$1哈德逊 {\n$1    大摆拳冷却时间: 50%\n$2}"],
];
for (const [from, to] of heroBlocks) {
    content = content.replace(from, to);
}

fs.writeFileSync(path, content);
