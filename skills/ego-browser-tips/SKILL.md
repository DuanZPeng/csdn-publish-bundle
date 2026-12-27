---
name: ego-browser-tips
description: ego-browser 的实战补充（官方指南没写的坑）：窄视口按钮 0×0、弹窗内部滚动遮挡、同名按钮副本、浮层吞点击、paste 剪贴板失败、文件上传 diff 与 3 张上限。Use when 用 ego-browser 操作弹窗类页面、按钮点不到、截图尺寸不对、上传多张图片失败。
---

# ego-browser 实战补充

官方 `ego-browser skill` 讲的是 API 用法；这里是实际操作踩出来的坑。ego 升级后官方指南会更新，本文件不会自动跟着变，遇到冲突以官方为准。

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
