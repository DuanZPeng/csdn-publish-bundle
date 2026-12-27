# DSH 文章技能 · 一键安装器

从这里安装 `article-writer` / `article-publish` / `csdn-publish` 三个技能到 `~/.dsh/skills/`。
**本仓库不再存放技能副本**，`install.sh` 直接从各自的独立仓库拉取（一个技能一个仓库，可单独使用）。

## 安装（Linux / macOS / Windows Git Bash）

```bash
git clone https://github.com/DuanZPeng/csdn-publish-bundle.git
cd csdn-publish-bundle
bash install.sh
```

装完得到：

```
~/.dsh/skills/article-writer/     # 写稿、配图、封面
~/.dsh/skills/article-publish/    # 分发编排
~/.dsh/skills/csdn-publish/       # CSDN 适配器（含 scripts/api-publish.mjs）
```

换组织/用户：`ORG=某组织 bash install.sh`。

## 三个技能的独立仓库

| 技能 | 仓库 |
|---|---|
| 写稿 | https://github.com/DuanZPeng/dsh-article-writer |
| 编排 | https://github.com/DuanZPeng/dsh-article-publish |
| CSDN 适配 | https://github.com/DuanZPeng/dsh-csdn-publish |

也可以只装其中一个：

```bash
git clone https://github.com/DuanZPeng/dsh-csdn-publish.git ~/.dsh/skills/csdn-publish
```

`ego-browser`（第三方 Citro Labs）由 ego lite 自带，**不要**用 https://github.com/DuanZPeng/dsh-ego-browser 覆盖本地 junction，仅供查阅。

## 装完先配 Cookie

```bash
# CSDN 的 Cookie 整行（含 UserToken、UserName）
~/.dsh/csdn-cookie.txt
```

拿法：浏览器打开 `editor.csdn.net` → F12 → Network → 任一请求 → 复制整行 `Cookie:`。

## 用

```powershell
$env:CSDN_META = "<文章目录>/meta.json"
node "$env:USERPROFILE\.dsh\skills\csdn-publish\scripts\api-publish.mjs"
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

## 注意

- `saveArticle` 必须**两段式**：`status=0` 建草稿拿 `id` → 带 `id` 发 `status=1`；直接 `status=1` + 空 `id` 是空操作。
- 封面 `cover_images` 必须是**数组**，且必须是最后一次落库时带上。
- CSDN 日发限额 3 篇（自然日）；限额满时接口连草稿更新都会被拒，但编辑器 UI 的「保存草稿」仍可用。
- 仓库不含任何凭据，`csdn-cookie.txt` 已在 `.gitignore`。
