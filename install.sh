#!/bin/bash
# 一键安装 article-writer / article-publish 两个技能到 ~/.dsh/skills
# 用法：bash install.sh
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
DEST="$HOME/.dsh/skills"

mkdir -p "$DEST"

# 老版本（单技能 csdn-publish 带脚本）先清掉脚本，避免和新结构混用
if [ -d "$DEST/csdn-publish/scripts" ]; then
  rm -rf "$DEST/csdn-publish/scripts"
  echo "已清理旧版 $DEST/csdn-publish/scripts"
fi

for k in article-writer article-publish csdn-publish ego-browser-tips; do
  mkdir -p "$DEST/$k"
  cp -rf "$HERE/skills/$k/." "$DEST/$k/"
  echo "已安装技能：$DEST/$k"
done

echo
echo "前置检查："
if [ -f "$HOME/.dsh/csdn-cookie.txt" ]; then
  echo "  ✓ Cookie 存在：$HOME/.dsh/csdn-cookie.txt ($(wc -c < "$HOME/.dsh/csdn-cookie.txt") 字节)"
else
  echo "  ✗ 缺少 Cookie：把 CSDN 的 Cookie 整行写到 ~/.dsh/csdn-cookie.txt（需含 UserToken）"
fi

echo
echo "自检（只校验，不写数据）："
cat > /tmp/_meta_check.json <<JSON
{ "markdown": "$HERE/README.md", "title": "安装自检：只读校验", "tags": ["自检"], "column": "人工智能", "publish": false }
JSON
CSDN_META=/tmp/_meta_check.json CSDN_DRY=1 node "$DEST/article-publish/scripts/api-publish.mjs" || true
rm -f /tmp/_meta_check.json

echo
echo "注意：ego-browser 由 ego lite 自带，仓库里这份仅供查阅，不要覆盖本地 junction。"
echo
echo "完成。写作看 skills/article-writer/SKILL.md，发布看 skills/article-publish/SKILL.md。"
