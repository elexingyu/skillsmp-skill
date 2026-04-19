# skillsmp-skill

一个 **Claude Code Skill**，让 Claude 在对话里直接帮你到 [SkillsMP](https://skillsmp.com) 市场检索社区 Agent Skill。支持关键字搜索和 AI 语义搜索。

对接的是官方 REST API：<https://skillsmp.com/zh/docs/api>

## 能做什么

装好以后，直接跟 Claude Code 说：

- 「搜一下飞书相关的 skill」→ 关键字搜索
- 「有没有能爬 JS 渲染页面的 skill」→ AI 语义搜索（自然语言）
- 「按 stars 排序再来 10 个」→ 带 `--sort stars --limit 10`
- 「只看开发者职业下的」→ 带 `--occupation software-developers-151252`

Claude 会自动选对搜索模式、调脚本、按统一格式展示结果（name / author / ⭐ / description / GitHub / SkillsMP 链接），并在末尾附上当日剩余 API 配额。

## 安装

### 1. Clone 到 Claude Code 全局 skills 目录

```bash
git clone https://github.com/elexingyu/skillsmp-skill.git ~/.claude/skills/skillsmp
```

> Claude Code 会自动从 `~/.claude/skills/<name>/SKILL.md` 加载所有 skill，不需要额外注册。

### 2. 获取 API Key

到 <https://skillsmp.com/zh/docs/api> 登录后生成。Key 形如 `sk_live_skillsmp_...`。

- **纯关键字搜索**可以不要 key（匿名 50 次/天），但无法用 AI 语义搜索
- **AI 语义搜索必须有 key**（登录用户 500 次/天）

### 3. 配置 key

```bash
cd ~/.claude/skills/skillsmp
cp config.example.json config.json
# 把 config.json 里的 PASTE_YOUR_KEY_HERE 替换成你的真实 key
chmod 600 config.json
```

`config.json` 已经在 `.gitignore` 里，不会被误提交。

### 4. 验证

打开 Claude Code，随便问一句：「在 skillsmp 上帮我搜 pdf 相关的 skill」。Claude 应该会自动触发本 skill 并返回 10 条结果，最后一行显示 `今日剩余 API 配额: 499 / 500`。

你也可以直接命令行试：

```bash
~/.claude/skills/skillsmp/scripts/skillsmp.sh search "pdf" --limit 3
~/.claude/skills/skillsmp/scripts/skillsmp.sh ai "把会议录音转成结构化纪要"
```

## 文件结构

```
skillsmp-skill/
├── SKILL.md              # Claude Code 自动加载，告诉 Claude 何时/如何用
├── scripts/
│   └── skillsmp.sh       # 封装 curl，读 config.json，调 SkillsMP API
├── config.example.json   # 配置模板（安全提交）
├── config.json           # 你自己的 key（.gitignore 保护，不要提交）
├── .gitignore
├── LICENSE               # MIT
└── README.md
```

## 命令参考

```bash
skillsmp.sh search <query> [--page N] [--limit N] [--sort stars|recent]
                           [--category SLUG] [--occupation SLUG]
skillsmp.sh ai <query>
```

- stdout = 原始 JSON 响应
- stderr = `[skillsmp] endpoint=... http=... daily_limit=... remaining=...`
- 非 2xx 退出码非零

分类和职业的 slug 列表见官方文档 <https://skillsmp.com/zh/docs/api>（"查看可用值"）。

## 安全说明

- **API key 只存在 `config.json`，永远不会被提交**。`.gitignore` 已经排除这个文件。
- 建议给 `config.json` 设 `chmod 600`（只有你自己能读）。
- 脚本读 key 用的是 `python3` 解析 JSON，不把 key 拼进 shell 变量或命令行，所以不会出现在 `ps` / shell history 里。
- **不要把自己的 key 贴进 Issue / PR / 聊天截图**。如果泄漏了，去 skillsmp.com 撤销并重新生成。

## 速率限制（来自官方）

| 身份 | 每天 | 每分钟 | 可用端点 |
|---|---|---|---|
| 匿名 | 50 | 10 | 仅 `search` |
| 登录（带 key） | 500 | 30 | `search` + `ai-search` |

每次响应都回传 `X-RateLimit-Daily-Limit` 和 `X-RateLimit-Daily-Remaining`，脚本抓到后打在 stderr，Claude 会在每次搜索收尾自动告知剩余额度。

## 许可

MIT，见 [LICENSE](./LICENSE)。
