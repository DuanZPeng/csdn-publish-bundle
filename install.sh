#!/bin/bash
# 在 140 服务器上一键安装 csdn-publish 技能与待发文章
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
DEST_SKILL="$HOME/.dsh/skills/csdn-publish"
DEST_ART="$HOME/创作中心/2026-12-26-AI编程实践"

mkdir -p "$DEST_SKILL/scripts" "$DEST_ART"
cp -f "$HERE"/skill/SKILL.md "$DEST_SKILL/SKILL.md"
cp -f "$HERE"/skill/scripts/* "$DEST_SKILL/scripts/"
cp -f "$HERE"/article/正文.md "$DEST_ART/正文.md"

cat > "$DEST_ART/发布参数.json" <<JSON
{
  "markdown": "$DEST_ART/正文.md",
  "title": "2026 年 AI Coding 实践：把 AI 关进流程里",
  "tags": ["人工智能", "AI编程", "代码质量", "工程实践"],
  "column": "人工智能",
  "publish": true
}
JSON

echo "已安装：$DEST_SKILL"
echo "文章目录：$DEST_ART"
echo
echo "校验 Cookie 与接口连通性（dry-run，不写任何数据）："
CSDN_META="$DEST_ART/发布参数.json" CSDN_DRY=1 node "$DEST_SKILL/scripts/api-publish.mjs"
