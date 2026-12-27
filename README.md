# article-skills 部署包

`article-writer`（写稿/配图/封面）+ `article-publish`（发 CSDN / 同步其它平台）两个技能的一键安装包。

## 安装（Linux / macOS / Windows Git Bash）

```bash
git clone https://github.com/DuanZPeng/csdn-publish-bundle.git
cd csdn-publish-bundle
bash install.sh
```

装完会在 `~/.dsh/skills/` 下出现三个目录：

```
~/.dsh/skills/article-writer/      # 写稿、配图、封面
~/.dsh/skills/article-publish/     # 发布、校验
~/.dsh/skills/csdn-publish/        # 仅指路（兼容旧引用）
```

## 装完先做一件事：配 Cookie

```bash
# CSDN 的 Cookie 整行（含 UserToken、UserName）写到：
~/.dsh/csdn-cookie.txt
```

拿法：浏览器打开 `editor.csdn.net` → F12 → Network → 任一请求 → 复制整行 `Cookie:`。

## 用

```powershell
# 写作：见 skills/article-writer/SKILL.md
# 发布：见 skills/article-publish/SKILL.md
$env:CSDN_META = "<文章目录>/meta.json"
node "$env:USERPROFILE\.dsh\skills\article-publish\scripts\api-publish.mjs"
```

`meta.json`：

```json
{
  "markdown": "正文.md",
  "title": "文章标题（5~100 字）",
  "tags": ["人工智能"],
  "column": "人工智能",
  "publish": true,
  "articleId": "173139662",
  "coverUrl": "https://i-blog.csdnimg.cn/direct/<hash>.png",
  "coverArray": true
}
```

## 前置

- Node >= 18（脚本零依赖）
- CSDN Cookie（发 CSDN 必需）
- 可选：ego-browser（传图到 CSDN 图床、走编辑器对话框设封面）
- 其它平台：浏览器已登录对应平台，由 `csdn-article-sync` MCP 存草稿

## 注意

- `saveArticle` 必须**两段式**：`status=0` 建草稿拿 `id` → 带 `id` 发 `status=1`；直接 `status=1` + 空 `id` 是空操作。
- 封面 `cover_images` 必须是**数组**，且必须是最后一次落库时带上。
- CSDN 日发限额 3 篇（自然日）。
- 仓库不含任何凭据，`csdn-cookie.txt` 已在 `.gitignore`。
