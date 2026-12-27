---
name: article-publish
description: 分发编排器——读文章包和发布目标，决定发到哪些平台，逐个调用平台适配器，汇总结果并回填 id。Use when 用户说 把这篇文章发出去、同时发到几个平台、发布后核对结果、某平台失败了要不要重试。自己不做任何平台细节（CSDN 细节在 csdn-publish，其它平台走 csdn-article-sync MCP）。
---

# article-publish

**定位：编排层，不是实现层。** 它只做三件事：读目标 → 调适配器 → 汇总校验。平台接口、字段、坑，一概不在本技能里。

## 一、边界

| 层 | 技能 | 负责 |
|---|---|---|
| 生产 | `article-writer` | 正文 / 配图 / 封面 / meta |
| **编排** | **`article-publish`（本技能）** | 选目标、调适配器、汇总、重试策略、回填 id |
| 平台 | `csdn-publish` | CSDN 全部细节（两段式、封面数组、图床、草稿、定时、限额、校验） |
| 平台 | `csdn-article-sync` MCP | 掘金 / 知乎 / 博客园 / 思否 / 51CTO 等草稿同步 |
| 工具 | `ego-browser-tips` | 浏览器操作的通用坑（与平台无关） |

## 二、输入

一篇文一个目录（由 `article-writer` 产出）：

```
<文章目录>/
├─ 正文.md
├─ meta.json      # title / tags / column / publish / articleId / coverUrl
├─ 配图/
└─ 封面.png
```

外加一个目标：`csdn`、`其它平台列表`，或两者都有。

## 三、编排规则

1. **先确认目标可用**：CSDN 看 Cookie 是否有效；其它平台先在 `csdn-article-sync` 里 `list_platforms`，`authenticated:false` 的直接跳过并告知用户。
2. **CSDN 走 `csdn-publish`**：
   ```powershell
   $env:CSDN_META = "<文章目录>/meta.json"
   node "$env:USERPROFILE\.dsh\skills\csdn-publish\scripts\api-publish.mjs"
   ```
3. **其它平台走 `csdn-article-sync` MCP**：一次提交所有目标，**一个幂等键**，轮询 `get_sync_task` 到结束；超时保留原键继续查，不换键重发；只有 `retryable:true` 才用原输入 + `retry:true`。
4. **部分失败不要重发整批**：按平台记录结果，只重试失败的那几个。
5. **回填**：CSDN 返回的 `id` 写回 `meta.json` 的 `articleId`（下次就是"更新"而不是新建）；其它平台把草稿链接贴进结果里。

## 四、校验

| 目标 | 判据 |
|---|---|
| CSDN | 文章页 `og:image` 是否为 `i-blog.csdnimg.cn/direct/…`；`<pre>` 数 = 代码块数；` ``` ` 计数 0 |
| 其它平台 | `get_sync_task` 里每平台 `success:true` + 草稿链接能打开 |

CSDN 校验需要带 Cookie，否则会被 WAF 拦成 `521`（那不是文章不存在）。

## 五、明确不做的事

- 不写稿、不配图、不生成封面 → `article-writer`
- 不碰 CSDN 的接口细节、字段名、限额规则 → `csdn-publish`
- 不实现其它平台的上传逻辑 → `csdn-article-sync` MCP
- 不在本技能里存任何 Cookie / token

## 六、产物

一张结果表：每个平台一行（成功/失败、文章 id 或草稿链接、失败原因、是否可重试），以及 `meta.json` 里回填后的 `articleId`。
