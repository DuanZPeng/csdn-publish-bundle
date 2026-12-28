---
name: ego-browser-tips
description: ego-browser 的实战补充（官方指南没写的坑）：窄视口按钮 0×0、弹窗内部滚动遮挡、同名按钮副本、浮层吞点击、paste 剪贴板失败、文件上传 diff 与 3 张上限。Use when 用 ego-browser 操作弹窗类页面、按钮点不到、截图尺寸不对、上传多张图片失败。
---

# ego-browser 实战补充

官方 `ego-browser skill` 讲的是 API 用法；这里是实际操作踩出来的坑。ego 升级后官方指南会更新，本文件不会自动跟着变，遇到冲突以官方为准。

## 0. 先分清两个"ego"（这条最贵）

| | 是什么 | 怎么用 |
|---|---|---|
| **ego lite**（`ego-browser.exe`，PATH 上） | 你日常用的那个浏览器，带 CSDN/GitHub 等登录态 | `ego-browser nodejs -e "…"` 或 `ego-browser nodejs -e "await import('file:///…/x.mjs')"` |
| **DSH 的 `ego_*` 工具**（`ego_navigate` / `ego_snapshot` / `ego_js` …） | 插件自带 `runtime/ego-linux`，在 Windows 上**另起一个 Chrome**（profile：`%LOCALAPPDATA%\ego-lite-linux\profile`） | 只在没有登录态要求时用；要登录态的站点一律用 ego lite CLI |

**症状**：调用 `ego_navigate` 后用户说"你怎么老开 Chrome"，或打开站点跳到登录页——就是走了 DSH 那套。它的 `ego_tabs list` 还可能报 `running:false` / 只剩 `about:blank`，而真正带登录态的 ego lite 里页面还在。

**另一个坑**：对 DSH 那套调 `ego_auth_flush`（graceful `Browser.close`）会把它那套的 cookie 清掉，登录态一起丢。

**联网优先级**（用户定的规矩）：**MCP → 技能（含 ego lite CLI）→ ego（`ego_*` 工具）**。GitHub 一律走 GitHub MCP，不用 ego 点网页。

另一个相关现象：ego lite 的 agent 页面是**固定尺寸的任务空间面板**（常见 993×422、1268×630），由客户端控制。**放大要用户点面板上的 `+`**，CDP `Browser.setWindowBounds` 与 `Emulation.setDeviceMetricsOverride` 都改不动真实面板尺寸（前者被应用忽略，后者只改布局、点击坐标仍按真实窗口算）。

## 1. 窄视口：按钮量出 0×0，点击必超时

ego 默认窗口内容区约 **993×422**，页面里居中弹窗的底部按钮常常 `getBoundingClientRect()` 全是 0，`page.click` 直接报 3 秒超时。

处理顺序：

1. 先放大**浏览器窗口**：`window.resizeTo(1600, 1000)`，或 CDP：
   ```js
   const { windowId } = await page.cdp("Browser.getWindowForTarget", {});
   await page.cdp("Browser.setWindowBounds", { windowId, bounds: { width: 1600, height: 1000 } });
   ```
2. 仍不够时再叠一层布局覆盖：
   ```js
   await page.cdp("Emulation.setDeviceMetricsOverride", { width: 1600, height: 1000, deviceScaleFactor: 1, mobile: false });
   ```
   注意：**Emulation 只改布局，不改窗口截图尺寸**——截图仍是窗口大小，别拿截图尺寸判断覆盖是否生效。

## 2. 弹窗里的按钮被内部滚动容器挡住

取 rect 之前先把可见的滚动容器滚到底：

```js
const scrollers = [dlg, ...dlg.querySelectorAll("*")].filter(el => el.scrollHeight > el.clientHeight + 20);
scrollers.forEach(el => { el.scrollTop = el.scrollHeight; });
```

## 3. 同名按钮有两个副本

同一弹窗常见 `.modal__inner-1` / `.modal__inner-2` 两份，JS 里 `querySelector` 容易拿到隐藏那份，点完毫无反应。用可见性过滤：

```js
const btns = [...document.querySelectorAll("button")].filter(b => b.innerText.trim() === "定时发布");
const visible = btns.map(b => ({ b, r: b.getBoundingClientRect() })).filter(x => x.r.width > 0 && x.r.height > 0);
```

## 4. 浮层会吞掉点击

标签选择器、下拉菜单展开时，点别的按钮常常毫无反应（也不报错）。先 `Escape` 或点浮层里的关闭，再点目标。

## 5. `page.keyboard.paste` 在 Windows 上可能失败

报 `所请求的剪贴板操作失败`（剪贴板被别的进程占用）。改用 `page.keyboard.insertText(text)` 直接插入，长文本同样可靠，且不碰剪贴板。

## 6. 判断文件上传成功：用 diff，不要取最后一张

上传前后各取一次页面里所有 `img.src`，新增的那个才是本次结果；直接取最后一张会拿到页面上本来就有的旧图。

```js
const before = await page.evaluate(() => [...document.querySelectorAll("img")].map(i => i.src));
await page.setInputFiles("input[type=file]", [file]);
const diff = (await page.evaluate(() => [...document.querySelectorAll("img")].map(i => i.src)))
  .filter(s => /^https?:/.test(s) && !before.includes(s));
```

## 7. 一次最多连传 3 张

CSDN 编辑器等页面，第 4 张起会**静默失败**（不报错、也不出新地址）。做法：传满 3 张就换一个编辑器实例（新标签页 / 换一个 articleId）再来一轮。

## 8. 页面里的富文本编辑器不是 textarea

`document.querySelector("textarea")` 找到的往往是别的小输入框（值只有几个字符）。真正的正文编辑器是 `div.editor[contenteditable]`：先 `focus()`，再 `keyboard.insertText(全文)`。
