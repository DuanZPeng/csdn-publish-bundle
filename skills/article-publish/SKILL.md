---
name: article-publish
description: 把一篇文章发布到 CSDN（走站内 bizapi，两段式 + 封面数组）以及其它内容平台（走 csdn-article-sync MCP 的草稿同步）。Use when 用户说 发到 CSDN、更新 CSDN 文章、补/换封面、把这份稿子同步到掘金/知乎/博客园/思否等平台、或要核对线上文章是否真的发出去了。只管发布与校验，不负责写稿与画图（那是 article-writer）。
---

# article-publish

把 `article-writer` 产出的文章包发出去。**只负责发布与校验**。

```
<文章目录>/
├─ 正文.md      正文（图片必须是可外链的绝对地址）
├─ 配图/        本地图片，发布时先传图床
├─ 封面.png
└─ meta.json    发布参数
```

## 一、目标怎么路由

| 目标 | 走什么 | 结果 |
|---|---|---|
| **CSDN** | 本技能 `scripts/api-publish.mjs`（站内 bizapi + Cookie） | 直接发布或存草稿，可带专栏、可挂封面 |
| **其它平台**（掘金/知乎/博客园/思否/51CTO/腾讯云/开源中国/简书/B站/抖音长文…） | `csdn-article-sync` MCP（浏览器扩展的登录态） | **只存草稿**，需人工到平台后台确认后发布 |

## 二、前置

1. **CSDN Cookie**：`~/.dsh/csdn-cookie.txt`（一行，需含 `UserToken`、`UserName`）。从浏览器打开 `editor.csdn.net` → Network → 复制整行 `Cookie:`。失效就重取，**不要写进仓库**。
2. **ego-browser 已登录 CSDN**（只在上传图片/走封面对话框时需要）。没有它就只能用已经在图床上的地址。
3. 其它平台：对应的浏览器里已登录该平台，否则 `list_platforms` 会显示 `authenticated:false`。

## 三、CSDN 发布

### 1. meta.json

```json
{
  "markdown": "正文.md",
  "title": "文章标题（5~100 字，就是线上标题，不是正文里的 # 一级标题）",
  "tags": ["标签1", "标签2"],
  "column": "人工智能",
  "publish": true,
  "articleId": "173139662",
  "coverUrl": "https://i-blog.csdnimg.cn/direct/<hash>.png",
  "coverArray": true
}
```

| 字段 | 是什么 | 必填 |
|---|---|---|
| `markdown` | 正文文件；**相对路径按 meta.json 所在目录解析** | ✅ |
| `title` | 线上标题（5~100 字） | ✅ |
| `tags` / `column` | 标签；专栏名（不存在会自动建） | 可选 |
| `publish` | `true` 发布；`false`/省略=只存草稿 | 可选 |
| `articleId` | 填=更新这篇；不填=新建 | 可选 |
| `coverUrl` | 已传到图床的封面地址 | 可选 |
| `coverArray` | 必须 `true`，`cover_images` 才会用数组形式（字符串形式 CSDN 忽略） | 可选 |

### 2. 跑

```powershell
$env:CSDN_META = "D:\我的文章\2026-12-26-AI编程实践\meta.json"
node "$env:USERPROFILE\.dsh\skills\article-publish\scripts\api-publish.mjs"
# 想先验证 Cookie/参数而不写数据：
# $env:CSDN_DRY = "1"
```

输出 `{ok, id, url, phase}`。

### 3. 图片与封面怎么拿到图床地址

正文里的图片**必须是绝对地址**，否则别人打开就是坏图。做法：

1. ego-browser 打开任意 CSDN 编辑器（`editor.csdn.net/md/`）；
2. `setInputFiles` 到 `input.cfw-file-input`，等页面出现新图；
3. 从页面取回 `https://i-blog.csdnimg.cn/direct/<hash>.png`，写进 `正文.md` 的 `![说明](url)`；
4. 封面同理，拿到地址后填进 `meta.json` 的 `coverUrl` + `coverArray: true`。

**批量传图的固定做法（踩过的坑）：**

- **一个编辑器实例最多连传 3 张**，第 4 张起会静默失败（不报错、也不出新地址）。做法：传满 3 张就换一个编辑器实例（换一个 `articleId` 重开页面）再来一轮。
- **判断"传成功"要靠 diff，不能取最后一张**：上传前先记录页面里所有 `img.src`，上传后取新增的那个 URL。编辑器里本来就有图，直接取"最后一个"会拿到旧地址。
- **回填后再发布**：把 `配图/图N-xxx.png` 这类相对路径全部替换成 `direct/…` 绝对地址；发布前检查 `正文.md` 里 `配图/` 残留为 0。
- 封面单独传一次即可，拿到 URL 后写进 `meta.json`（`coverArray: true` 才会被 CSDN 接受）。

### 4. 校验（别省）

```powershell
$ck = Get-Content "$env:USERPROFILE\.dsh\csdn-cookie.txt" -Raw
$r = curl.exe -sSL -A "Mozilla/5.0" -H "Cookie: $ck" "https://blog.csdn.net/<用户名>/article/details/<id>"
# 正文：<pre 数量 = 代码块数量；``` 计数 = 0
# 封面：og:image 是否为 i-blog.csdnimg.cn/direct/…（默认的 img-bss 图 = 没封面）
```

不带 Cookie 会拿到 `521`（WAF），不是文章不存在。

发布成功后**把返回的 id 回填到 `meta.json` 的 `articleId`**：之后同一篇再跑就是"更新"而不是"又新建一篇"。

## 四、其它平台（草稿同步）

用 `csdn-article-sync` MCP，**一次提交所有目标平台，用一个幂等键，轮询到结束**：

1. `list_platforms` → 确认目标平台 `authenticated: true`（没登录先让用户在浏览器登录）；
2. `sync_article`：`idempotencyKey`（每篇唯一）+ `platforms: [...]` + `title` + `markdown`（或 `content`）+ `tags`；
3. `get_sync_task`：用同一个 key 查各平台结果，拿到草稿链接；
4. **超时/断线只保留原 key 继续查**，不要换 key 重发；只有返回 `retryable: true` 才用原输入 + `retry: true` 重试。

注意：该通路的产物是**草稿**，不是已发布；各平台对标题长度、正文格式（Markdown/HTML）要求不同，`list_platforms` 会给出 `preconditions` 和 `supportsFormat`。

## 五、日限额被打满时：用「保存草稿」和「定时发布」

CSDN 的日限额只拦"发表"，**不等于什么都做不了**。编辑器里有两个入口可以继续推进：

### 1. 保存草稿（限额下仍然可用）

发布弹窗底部和编辑器底栏都有「保存为草稿 / 保存草稿」。API 的 `status=0` 在限额满时会一起被拒（实测 `400300001 / 400300011 / 400300013` 都是「今天发表文章数量已达到限制的3篇」），但**走 UI 点「保存草稿」可以成功**，并立即拿到 `articleId`（地址栏会变成 `editor.csdn.net/md?articleId=<id>`）。

拿到 id 之后把 `meta.json` 的 `articleId` 填上，次日用 `api-publish.mjs` 更新并发布即可 —— 因为 id 已存在，走的是"更新"，不会重复新建。

**注意：保存草稿不包含封面。** 封面只有在发布弹窗里「添加封面 → 从本地上传」，或者发布时用 `cover_images` 数组带上去；草稿阶段没设，发布阶段补上也有效。

### 2. 定时发布（UI）

同一发布弹窗底部还有「定时发布」：点击后会弹出时间选择面板，选日期 + 时间，确认即可，CSDN 到点自动发。

用 ego 自动化时的要点：

- **先看视口**：ego 默认窗口内容区只有约 993×422，弹窗底部按钮常常量出 `0×0`。先把浏览器窗口放大（`window.resizeTo` 或 CDP `Browser.setWindowBounds`），必要时再叠一层 `Emulation.setDeviceMetricsOverride`（只影响布局，不影响窗口截图尺寸）。
- **先滚到底**：按钮在弹窗内部滚动容器里，`scrollTop = scrollHeight` 之后再取 `getBoundingClientRect()`。
- **过滤重复按钮**：同一个弹窗常有两个副本（`.modal__inner-1` / `.modal__inner-2`），按 `rect.width > 0` 选可见的那个。
- **先关浮层**：标签选择器、活动下拉这些浮层会吞掉点击，先按 Esc 或点浮层里的关闭。
- **标签是必填**：标题旁「文章标签」带 `*`，没加标签时点「定时发布」可能毫无反应，而不是报错。

### 3. 兜底：交给另一台机器定点发

如果 UI 这条一直点不通，就退回到最稳的一条：把文章与 `meta.json`（含 `articleId`、`coverUrl`）放到一台常开的机器上，用 cron 在次日 0 点后跑 `api-publish.mjs`；成功后自动删掉 cron，避免重复发。

## 六、已踩过的坑

- `saveArticle` 传 `status=1` + 空 `id` 是**空操作**：接口回 `{"code":200,"data":"成功"}`，库里什么都没有。必须两段式（先 `status=0` 拿 `id`，再带 `id` 发 `status=1`）。
- `content` 必须是**渲染后的 HTML**，`markdowncontent` 才是 Markdown 原文；塞错线上会把 `##`、`**` 原样显示。
- `cover_images` 传 **JSON 字符串无效**，必须数组 + `cover_type: 1`。
- 任何一次 `saveArticle` 重新落库都会**覆盖**封面状态 → 顺序是「先正文、最后一次落库时一并带封面」，之后不要再重跑正文发布。
- CSDN **日发限额 3 篇**（自然日），超了连草稿都存不进：`今天发表文章数量已达到限制的3篇`。
- 编辑器「发布文章」对话框里的「确认上传」在窄视口下判定不可见，`page.click` 会超时；要用 `page.evaluate` 点一次（连点父节点会关掉弹窗）。这条路不如 `cover_images` 数组稳，`scripts/cover-publish.mjs` 只作备选。

## 七、脚本

| 文件 | 用途 |
|---|---|
| `scripts/api-publish.mjs` | CSDN 两段式发布/更新（meta.json 驱动，支持 dry-run） |
| `scripts/cover-publish.mjs` | 备选：ego-browser 走编辑器对话框设封面 |

写稿与画图不在本技能内，见 `article-writer`。
