---
name: csdn-publish
description: 已拆分。写稿/配图/封面见 article-writer，发布到 CSDN 与其它平台见 article-publish。本文件只作兼容入口。
---

# csdn-publish（已拆分，仅兼容）

本技能原来把「写稿」和「发布」混在一起。现在拆成两个，各自职责单一：

| 需要做什么 | 用哪个技能 |
|---|---|
| 从参考文章重写一篇稿子、画配图、生成封面 | `article-writer` |
| 发布/更新到 CSDN、补封面、同步到掘金/知乎等平台、核对线上文章 | `article-publish` |

脚本位置也搬家了：

- 发布脚本：`~/.dsh/skills/article-publish/scripts/api-publish.mjs`
- 封面备选脚本：`~/.dsh/skills/article-publish/scripts/cover-publish.mjs`
- 封面模板与 Pillow 备用：`~/.dsh/skills/article-writer/scripts/{cover.html,make-cover.py}`

本目录不再包含脚本，仅保留这个指路文件。
