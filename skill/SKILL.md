---
name: csdn-publish
description: 把 Markdown 文章发布/更新到 CSDN，自动选专栏、自动挂封面。Use when 用户说 发到 CSDN、更新 CSDN 文章、给 CSDN 文章换封面 / 补封面、批量把稿子发 CSDN。走 CSDN 站内 bizapi（HMAC 签名 + Cookie）+ ego-browser 真实登录态，不抓页面、不需要用户逐次授权。
---

# csdn-publish

把一篇 Markdown 发到 CSDN（或更新已有的 CSDN 文章 / 补封面）。分两段，缺一段就会出问题：

| 阶段 | 手段 | 负责 |
|---|---|---|
| A 正文 | `scripts/api-publish.mjs`（bizapi + Cookie） | 建草稿、写入渲染好的 HTML、发布、归入专栏 |
| B 封面 | `scripts/cover-publish.mjs`（ego-browser 真实登录态） | 上传封面、确认裁剪、点“发布文章”落库 |

**为什么必须两段**：`saveArticle` 的 `cover_images` 不接受本地文件，CSDN 封面走华为 OBS 直传（`resource-api/v1/image/direct/upload/signature` 的必填参数不在前端可见），只能由编辑器上传；而正文走 API 比走编辑器稳定得多。

## 前置

1. Cookie 在 `~/.dsh/csdn-cookie.txt`（一行，需含 `UserToken`、`UserName`）。失效时从 Chrome 的 `editor.csdn.net` 请求头整行复制；也可用 `ego-browser` 拿（`Network.getAllCookies` 或 `Storage.getCookies`）。
2. ego-browser 已登录 CSDN（打开 `https://editor.csdn.net/md/` 能看到写作页即正常）。未登录：停下来让用户登录，不要猜密码。

## A 正文（必需）

```powershell
$env:CSDN_MD      = "E:\path\article.md"        # 必填，Markdown 文件
$env:CSDN_TITLE   = "文章标题（5~100字）"        # 必填
$env:CSDN_TAGS    = "标签1,标签2"                # 可选
$env:CSDN_COLUMN  = "人工智能"                   # 可选，不存在的专栏 CSDN 会自动建
$env:CSDN_PUBLISH = "true"                       # true=发布；缺省=只存草稿
$env:CSDN_ARTICLE_ID = "173101237"               # 可选，填了就是更新已有文章
node "C:\Users\dzp\.dsh\skills\csdn-publish\scripts\api-publish.mjs"
```

输出 `{ok, id, url, phase}`。`id` 是后续补封面要用的。

**坑（已经踩过）**

- **表格**：转换器支持 GitHub 风格表格（`| 表头 | … |` + `| --- |` 分隔行），会生成 `<table>`；不支持的话整块会被当成普通段落，线上就变成一堆竖线。
- `status=1` + 空 `id` 是**空操作**：接口回 `{"code":200,"data":"成功"}`，但库里什么都没写。必须先 `status=0` 建草稿拿到 `id`，再带 `id` 发 `status=1`。脚本已内置两段式。
- `content` 必须是**渲染后的 HTML**，`markdowncontent` 才是 Markdown 原文。只塞 Markdown 到 `content`，页面会把 `##`、`**` 原样显示。
- `description` 不要超过 256 字；`tags` 用逗号字符串；`type=original`。
- 签名串是 6 行：`METHOD\n*/*\n\n<content-type>\n\n<path>`，HMAC-SHA256，secret 见脚本常量；带 query 的 GET 要把 query 拼进签名路径。

## B 封面 + 落库

先有图。**首选 `dsh-html-to-image` 插件**（`render_html_image`）渲染 `scripts/cover.html`：

```
render_html_image({ html: <cover.html 内容>, width: 1200, height: 675, scale: 2, path: "E:/path/cover.png" })
```

改标题/要点直接改 `cover.html` 里的文字；它输出 2400×1350（scale=2），比 Pillow 版排版更稳。
备选：`scripts/make-cover.py`（Pillow，无插件时用）。

```powershell
# 写任务文件（ego 的 nodejs 不继承 shell 环境变量，只能读文件）
# %USERPROFILE%\.dsh\csdn-cover-task.json
# { "articleId": "173101237", "cover": "E:/path/cover.png" }
ego-browser nodejs -e "await import('file:///C:/Users/dzp/.dsh/skills/csdn-publish/scripts/cover-publish.mjs')"
```

流程：打开 `editor.csdn.net/md/?articleId=<id>` → 点「发布文章」→ 弹窗里 `input.el-upload__input` 塞文件 → 等「确认上传」→ **用 `page.evaluate` 派发一次点击** → 等封面预览变成 http 图 → 在弹窗内点最后一个「发布文章」→ 等弹窗关闭 → `task.finish`。

**当前状态：封面「能传上去、但落不到文章」**

实测：图片确实上传成功，能拿到 `i-blog.csdnimg.cn/direct/<hash>.png` 的图床地址；但随后点弹窗里的「发布文章」并不会把它写进文章，重新打开编辑器弹窗时「添加封面」仍是空的（`scripts/cover-publish.mjs` 会回 `verified:false`，就是这个现象）。og:image 也不能当判据——它取的是**专栏封面**，不是文章封面。

所以现阶段把封面当作**半自动**：脚本负责上传并拿图床 URL，落库这一步请人工在编辑器里完成（约 10 秒）：
`mp.csdn.net/mp_blog/creation/editor/<id>` → 右侧「文章设置 → 添加封面 → 从本地上传」→ 选图 → 点「更新文章」。

**已知的坑（踩过，别再踩）**

- 弹窗里的「确认上传」在小视口（993×422）下**判定为不可见**，`page.click` 会 3 秒超时；必须 `page.evaluate` 找到文本为「确认上传」的元素，只点一次（连点父节点会把弹窗关掉，封面丢失）。
- 预览图的 `src` 是本地 blob，判断是否真的上传成功，要看是否出现**非头像的 http(s) 图片**。
- 弹窗不是 `.el-dialog`，可能是原生 `dialog`；找按钮要在“含『添加封面』的那个容器”里找，取文本为「发布文章」的**最后一个** button（第一个是工具栏的）。
- **顺序**：任何一次 `saveArticle` 重新落库都会清掉编辑器里设的封面，所以封面必须是最后一步，且之后不要再跑阶段 A。

## 验证（别省）

```powershell
$ck = Get-Content "$env:USERPROFILE\.dsh\csdn-cookie.txt" -Raw
$r = curl.exe -sSL -A "Mozilla/5.0" -H "Cookie: $ck" "https://blog.csdn.net/<用户名>/article/details/<id>"
# 正文：<pre> 数量 = 代码块数量，``` 计数 = 0
# 封面：og:image 不可信；要判断封面是否生效，重开编辑器弹窗看「添加封面」有无缩略图
```

## 相关

- MCP `csdn-publish`（`mcp__csdn-publish__*`）：纯文字两段式发布/存草稿，不含封面，适合批量草稿。
- 自建脚本目录 `E:\data\DSH_Desktop\CreationCenter\csdn-publish-mcp\` 里有同逻辑的 MCP 实现。
