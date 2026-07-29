---
name: feishu-doc-reader
description: 读取飞书 Wiki/Doc 正文并判断链接是否可访问。输入含 feishu.cn/wiki 链接、/wiki/ token、单独飞书 token，或用户询问飞书文档能否读取、要求摘要/导出时使用。
---

# 飞书文档读取

命中飞书 Wiki/Doc 链接或 token 后必须先调用统一入口，不回退成普通对话。

## 执行

短查询（“能读吗、可读吗、能打开吗、读取一下”）：

```bash
uv run caseagent feishu --prefer-app --short "<链接或 token>"
```

需要正文、摘要或元数据：

```bash
uv run caseagent feishu --prefer-app "<链接或 token>"
uv run caseagent feishu --prefer-app --metadata "<链接或 token>"
uv run caseagent feishu --prefer-app \
  --output .local/eval/results/feishu_wiki_content.txt "<链接或 token>"
```

## 返回规则

- 短查询成功只返回 `可读`。
- 短查询失败返回 `不可读`，并给出一个可执行修复方向：公开分享、确认应用账号权限，
  或切换到对文档可见的账号。
- 用户要求正文或摘要时，基于脚本返回内容完成，不把“能建立连接”误报为“读到正文”。
- 不在回复、命令参数或日志中复述 token、app secret 等凭据。

## 认证边界

默认 `--prefer-app`，凭据顺序为：

1. `config/feishu_reader.yaml`
2. `config/feishu_reader.local.yaml`
3. 明确提供的用户 token 环境变量
4. 应用凭据环境变量

配置和故障排查见 [access-and-troubleshooting.md](references/access-and-troubleshooting.md)。
