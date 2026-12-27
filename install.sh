#!/bin/bash
# 一键安装 DSH 文章技能：直接从各自的独立仓库拉取，本仓库不再自带技能副本。
# 用法：bash install.sh            安装 article-writer / article-publish / csdn-publish
#       ORG=某组织 bash install.sh  换 GitHub 组织/用户
set -euo pipefail

ORG="${ORG:-DuanZPeng}"
DEST="$HOME/.dsh/skills"
WORK="$(mktemp -d)"
FAILED=0

cleanup() { rm -rf "$WORK"; }
trap cleanup EXIT

mkdir -p "$DEST"

if ! command -v curl >/dev/null 2>&1; then
  echo "需要 curl。" >&2
  exit 1
fi

# 技能目录名:GitHub 仓库名
SKILLS="article-writer:dsh-article-writer article-publish:dsh-article-publish csdn-publish:dsh-csdn-publish"

install_one() {
  local dir="$1" repo="$2"
  local url="https://codeload.github.com/$ORG/$repo/tar.gz/refs/heads/main"
  local out="$WORK/$repo"

  echo "→ 拉取 $repo"
  mkdir -p "$out"
  if ! curl -fsSL --max-time 180 "$url" | tar -xz -C "$out" --strip-components=1; then
    echo "  ✗ 拉取失败：$url（检查网络，或用 ORG=... 指定组织）" >&2
    return 1
  fi

  rm -rf "$DEST/$dir"
  mkdir -p "$DEST/$dir"
  cp -rf "$out/." "$DEST/$dir/"
  rm -rf "$DEST/$dir/.git"
  echo "  ✓ 已安装 $DEST/$dir"
}

for pair in $SKILLS; do
  install_one "${pair%%:*}" "${pair#*:}" || FAILED=1
done

echo
echo "ego-browser：由 ego lite 自带，请勿用仓库副本覆盖 ~/.dsh/skills/ego-browser 的 junction。"
echo "如需查阅：https://github.com/$ORG/dsh-ego-browser"

echo
echo "前置检查："
if [ -f "$HOME/.dsh/csdn-cookie.txt" ]; then
  echo "  ✓ Cookie 存在：$HOME/.dsh/csdn-cookie.txt ($(wc -c < "$HOME/.dsh/csdn-cookie.txt") 字节)"
else
  echo "  ✗ 缺少 Cookie：把 CSDN 的 Cookie 整行写到 ~/.dsh/csdn-cookie.txt（需含 UserToken）"
fi

if [ -f "$DEST/csdn-publish/scripts/api-publish.mjs" ]; then
  echo
  echo "自检（只校验，不写数据）："
  cat > "$WORK/_meta_check.json" <<JSON
{ "markdown": "$DEST/article-writer/SKILL.md", "title": "安装自检：只读校验", "tags": ["自检"], "column": "人工智能", "publish": false }
JSON
  CSDN_META="$WORK/_meta_check.json" CSDN_DRY=1 node "$DEST/csdn-publish/scripts/api-publish.mjs" || true
fi

echo
if [ "$FAILED" -ne 0 ]; then
  echo "部分技能安装失败，见上面的 ✗。" >&2
  exit 1
fi
echo "完成。写作看 $DEST/article-writer/SKILL.md，发布看 $DEST/article-publish/SKILL.md。"
