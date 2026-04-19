---
name: skillsmp
description: Search the SkillsMP marketplace (skillsmp.com) for community-built Agent Skills. Use when the user asks to "search skills", "find a skill", "查 skill", "搜 skill", "skillsmp 上找", "marketplace 有没有 X skill", "推荐一个 skill 做 X", or describes a capability they want and asks if a skill exists for it. Supports keyword search (filters by category / occupation / sort) and AI semantic search (natural-language queries). Returns skill name, author, description, GitHub URL, SkillsMP URL, and stars.
---

# SkillsMP 检索 skill

调用 skillsmp.com REST API，帮用户在 SkillsMP 市场上查找 Agent Skill。

## 何时触发

用户出现这类意图时调用本 skill：

- 直接说要搜 skill：「搜一下 X 的 skill」「有没有做 Y 的 skill」「skillsmp 上找个 Z」
- 描述能力缺口：「我想让 Claude 帮我做 X，有现成的吗」
- 明确提到 marketplace / skillsmp / 市场

## 两种搜索模式，怎么选

| 场景 | 用哪个 |
|---|---|
| 用户给出**明确关键词**（"SEO"、"web scraper"、"PDF"） | `search` |
| 用户用**自然语言描述需求**（"帮我写能爬 JS 渲染页面的工具"） | `ai` |
| 需要按**分类 / 职业 / 按 stars 排序** | `search`（这些过滤参数 AI 模式不支持） |
| 拿不准 | 先 `ai` 找方向，再用命中 skill 的关键词 `search` 看更多 |

## 调用方式

调用脚本（已可执行，无需加 `bash`）：

```bash
~/.claude/skills/skillsmp/scripts/skillsmp.sh search "<query>" [--limit 10] [--sort stars|recent] [--category <slug>] [--occupation <slug>]
~/.claude/skills/skillsmp/scripts/skillsmp.sh ai "<natural language query>"
```

- stdout = 原始 JSON 响应（已是 UTF-8）
- stderr = 一行诊断：`[skillsmp] endpoint=... http=... daily_limit=... remaining=...`
- 非 2xx 时脚本退出码非零，stderr 会有 curl 错误

**默认 `limit=10`**（文档默认 20，但聊天里 10 条够用）。用户说"多来几个"再加到 20/50。最大 100。

## 响应结构（脚本已实测）

**keyword `search`** — `data.skills[]` 扁平：
```
data.skills[].{id, name, author, description, githubUrl, skillUrl, stars, updatedAt}
```

**AI `ai`** — `data.data[]` 带匹配分数，每项 `.skill` 嵌套对象：
```
data.data[].{file_id, filename, score, skill:{id, name, author, description, githubUrl, skillUrl, stars, updatedAt}}
```

错误响应：`{"success": false, "error": {"code": "...", "message": "..."}}` — 直接把 `code` 和 `message` 告诉用户。

## 结果展示约定

每条 skill 用这个格式（中文）：

```
N. <name>  · by <author>  · ⭐ <stars>
   <description 前 200 字，超长省略号>
   SkillsMP: <skillUrl>
   GitHub:   <githubUrl>
```

AI 搜索多一行匹配度：`   匹配度: 0.76`（保留两位小数，仅当 score ≥ 0.5 时显示，低分不强调）。

收尾：附上 stderr 里那行 `daily_limit / remaining`，让用户知道剩多少额度。比如：

```
（今日剩余 API 配额: 487 / 500）
```

## 常见场景示例

**场景 1：关键字 + 按热度排序**
```bash
~/.claude/skills/skillsmp/scripts/skillsmp.sh search "pdf" --sort stars --limit 5
```

**场景 2：自然语言找思路**
```bash
~/.claude/skills/skillsmp/scripts/skillsmp.sh ai "把会议录音转成结构化纪要"
```

**场景 3：按职业筛**（用户表明身份是开发者/数据分析师时）
```bash
~/.claude/skills/skillsmp/scripts/skillsmp.sh search "automation" --occupation software-developers-151252 --sort stars
```
category 和 occupation 的 slug 列表在 https://skillsmp.com/zh/docs/api 文档里（"查看可用值"），拿不准就让用户给或者省略。

## 配置文件

API key 存在 `~/.claude/skills/skillsmp/config.json`（权限 600）：
```json
{ "api_key": "sk_live_...", "base_url": "https://skillsmp.com/api/v1" }
```
脚本自动读取，不要在 shell 里手写 Bearer header。

## 限额（来自官方文档）

- 登录用户（本 skill 就是）：500 次/天，30 次/分钟，两种端点都能用
- 匿名（无 key）：50 次/天，10 次/分钟，仅 keyword
- 不支持通配符（`*`）

每次响应都回传 `X-RateLimit-Daily-Limit` 和 `X-RateLimit-Daily-Remaining`，脚本已抓出来放 stderr。

## 禁忌

- 不要构造 curl 命令自己跑——用脚本，省得泄漏 key 到 shell history
- 不要把 config.json 内容贴给用户或写进其他文件
- 返回结果别凭空编造 — 只展示 API 真实返回的字段
