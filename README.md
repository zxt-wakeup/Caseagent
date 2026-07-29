# CaseAgent

CaseAgent 是一个供应链 Case 归因系统。当前工程已经收敛为一个 Git 仓库和一个根级 Python 工程；Node workspace 仅服务于 `apps/` 下的 Web、Admin 前端，Hermes 上游源码隔离在 `third_party/`，CaseAgent 的 Hermes 扩展作为正式 Python 包位于 `src/`。CaseAgent 自有运行数据放在 `.local/`，Codex 登录态和 Thread 数据由 Codex Home 单独管理。

## 目录

```text
caseagent_project/
├── apps/                       # 前端 workspace、锁文件与本地 Node 依赖
│   ├── web/
│   ├── admin/
│   ├── package.json
│   └── package-lock.json
├── benchmarks/                 # 评测 Case 与答案集
├── config/                     # 归因、DataWorks 和知识配置
├── contracts/                  # 跨进程协议与 JSON Schema
├── deploy/                     # systemd 与 Hermes 部署模板
├── docs/                       # 产品、架构、操作与评测文档
├── knowledge/                  # 被分析系统的代码、文档、链路和表结构
├── scripts/                    # 运维、备份、审计脚本及兼容命令
├── skills/                     # Agent 工作流与操作约束
├── src/
│   ├── caseagent_protocol/     # 稳定请求、结果和事件协议
│   ├── caseagent/              # 归因领域能力与外部系统集成
│   ├── caseagent_host/         # 共享用例、执行端口和入站适配器
│   ├── caseagent_eval/         # 回放、评测和优化 Loop
│   └── caseagent_plugin/       # Hermes/飞书接入扩展
├── tests/                      # Python、架构和数据安全测试
├── third_party/hermes-agent/   # 受控的 Hermes 上游源码依赖
├── pyproject.toml
└── uv.lock
```

依赖方向固定为：

```text
inbound adapters -> host -> protocol
Hermes plugin -----> host
eval -------------> core(caseagent)
host -> Codex 子进程 -. AGENTS/Skill 约束 .-> core(caseagent)
```

`caseagent_host` 不依赖 Hermes 插件。`caseagent_plugin` 只保留飞书适配、
卡片回调、nonce 和渠道 Controller，共享模型和服务复用 Host。插件需要由部署
注册并启用；源码包和飞书配置键本身不构成 Hermes 插件接线。

## 初始化

```bash
UV_PROJECT_ENVIRONMENT=.local/venvs/runtime uv sync --locked --extra dev
npm ci --prefix apps
export HERMES_HOME="$PWD/.local/state/hermes-home"
```

Python 可执行环境固定为 `.local/venvs/runtime`。不要在仓库根创建另一个
`.venv`。

## 常用入口

```bash
.local/venvs/runtime/bin/caseagent --help
.local/venvs/runtime/bin/caseagent-web --host 127.0.0.1 --port 43868
.local/venvs/runtime/bin/caseagent-admin --host 127.0.0.1 --port 43867
.local/venvs/runtime/bin/hermes gateway run
```

归因产物写入 `.local/artifacts/`，评测产物写入 `.local/eval/`，Hermes
状态、Case、用户和会话数据写入 `.local/state/hermes-home/`。可重建的缓存、
临时文件和运行锁统一写入 `.local/runtime/{cache,tmp,locks}/`。这些目录均不属于源码，不应提交。Codex Home 不在上述边界内。

本地凭据也不进入 Git。MaxCompute 凭据由
`.local/state/hermes-home/caseagent/data_value_query.yaml` 加载，可从
`config/data_value_query.example.yaml` 初始化；飞书文档读取凭据保存在
`config/feishu_reader.local.yaml`，可从对应的 `.example.yaml` 初始化。

## 验证

```bash
NO_PROXY=127.0.0.1,localhost \
no_proxy=127.0.0.1,localhost \
.local/venvs/runtime/bin/python -m pytest tests -q -p no:cacheprovider

npm test --prefix apps
uv lock --check
.local/venvs/runtime/bin/python scripts/audit_monorepo.py --strict
```

## 数据备份

备份会使用 SQLite Online Backup、逐文件 SHA-256 和完整性检查，不会覆盖已有
目标：

```bash
.local/venvs/runtime/bin/python scripts/backup_caseagent_data.py create \
  --destination /tmp/caseagent-backup-YYYYMMDD

.local/venvs/runtime/bin/python scripts/backup_caseagent_data.py verify \
  /tmp/caseagent-backup-YYYYMMDD
```

恢复脚本只允许恢复到尚不存在的新目录，用于演练或人工切换：

```bash
.local/venvs/runtime/bin/python scripts/restore_caseagent_data.py \
  --backup /tmp/caseagent-backup-YYYYMMDD \
  --destination-root /tmp/caseagent-restore-rehearsal
```

## 文档

- [文档索引](docs/文档索引.md)：按受众列出每份文档的唯一职责和事实来源。
