# CaseAgent

CaseAgent 是面向 HDL 进销存供应链的 Case 快速归因系统。项目采用单仓库模块化单体：业务用户只通过 Web 工作台提交和追问 Case，Admin 提供控制面，原生 Scheduler 执行定时任务；不依赖应用 Gateway、Hermes 或外置插件仓库。

## 目录

```text
caseagent_project/
├── apps/                       # Web 与 Admin 的静态前端源码
├── config/                     # 可提交的示例配置和非敏感业务配置
├── deploy/                     # Web、Admin、Scheduler systemd 单元
├── docs/                       # 产品、架构、用户和运维文档
├── knowledge/                  # 被分析项目的代码、表结构和业务知识
├── scripts/                    # 安装、备份、恢复和兼容命令
├── skills/                     # Codex 使用的归因与资料维护 Skill
├── src/
│   ├── caseagent/              # 确定性归因核心与只读查询
│   ├── caseagent_host/         # Web/Admin 用例、存储、Codex 适配和调度
│   ├── caseagent_protocol/     # 跨边界请求、结果和进度协议
│   └── caseagent_eval/         # 离线评测与优化工具
└── tests/                      # 单元、契约、架构和端到端测试
```

CaseAgent 自有主要运行数据放在 `.local/`，不混入源码目录：

```text
.local/
├── artifacts/                  # Case 查询、证据和分析产物
├── backups/                    # 可验证数据备份
├── eval/                       # 离线评测产物
├── node/node_modules/          # 两个前端共享的 Node 依赖
├── runtime/{cache,tmp,locks}/  # 可重建运行时缓存，目录必须保留
├── state/caseagent/            # Case、用户、认证、配置和调度状态
└── venvs/runtime/              # Python 运行环境
```

`apps/` 下不保存 `node_modules`，仓库也不设置含义宽泛的 `tools/`、`plugins/` 或 `third_party/` 业务目录。

`CASEAGENT_STATE_HOME` 只统一 Host 状态。Codex Home、Core ODPS 凭据、飞书文档配置和 DataWorks 同步状态仍有独立路径，详见[架构设计](docs/架构设计.md)。

## 安装

```bash
UV_PROJECT_ENVIRONMENT="$PWD/.local/venvs/runtime" uv sync --locked --extra dev
./scripts/install_frontend_dependencies.sh
install -d -m 0700 .local/state/caseagent
install -m 0600 config/caseagent.example.yaml .local/state/caseagent/config.yaml
```

前端安装脚本将依赖写入 `.local/node/node_modules`。Python 命令推荐直接使用 `.local/venvs/runtime/bin/` 下的入口，避免在仓库根目录生成第二个 `.venv`。首次启动还必须按部署环境创建受保护的 `codex-proxy.env`、Web 初始密码和 Admin 认证文件；三个 systemd 模板不会忽略环境文件缺失。

## 启动

```bash
export CASEAGENT_STATE_HOME="$PWD/.local/state/caseagent"

.local/venvs/runtime/bin/caseagent-web --host 127.0.0.1 --port 8080
.local/venvs/runtime/bin/caseagent-admin --host 127.0.0.1 --port 8090
.local/venvs/runtime/bin/caseagent-scheduler
```

生产环境使用 `deploy/` 中的三个 systemd 单元。若需要 TLS、统一域名或负载均衡，可在服务外部使用 Nginx/Ingress；项目内部不需要应用 Gateway。

## 快速归因

Web 首轮默认使用 GPT-5.6 Terra/medium，并启用 Codex fast service tier。Host 会发送固定快速通道约束：

1. 从用户输入确定性生成并校验 Case Profile。
2. 立即 dispatch，四条公共查询并行执行；实际缺货 Case 同批增加缺货主表查询。
3. 查询完成后只加载命中的知识和代码。
4. 通过证据门禁后直接输出中文结论。

上述步骤是发送给 Codex 的 Agent 约束。Host 当前只校验最终文本和 Thread，不会读取 `case_run.json` 机械证明每个步骤已经执行。

普通追问使用 Terra/high 核验最小证据集；只有用户明确要求全面、深入或穷举调查时才使用 Sol/high。上下文由 Web Case 根会话与 Codex thread 绑定，不引入第二套对话上下文或全局自由记忆。

## 数据保护

核心数据位于：

- `.local/state/caseagent/web_cases.sqlite3`
- `.local/state/caseagent/web_users.sqlite3`
- `.local/state/caseagent/web_auth.json`
- `.local/state/caseagent/admin_auth.json`
- `.local/state/caseagent/config.yaml`
- `.local/state/caseagent/cron/`

备份与恢复：

```bash
.local/venvs/runtime/bin/python scripts/backup_caseagent_data.py create \
  --destination "$PWD/.local/backups/caseagent-<timestamp>" \
  --project-root "$PWD" \
  --state-home "$PWD/.local/state/caseagent"

.local/venvs/runtime/bin/python scripts/restore_caseagent_data.py --help
```

删除、迁移或切换服务前必须先生成备份并通过清单、文件哈希及 SQLite `integrity_check`。该备份不包含 Codex Home 或所有外部集成配置。

## 验证

```bash
PYTHONDONTWRITEBYTECODE=1 .local/venvs/runtime/bin/pytest -q
NODE_PATH="$PWD/.local/node/node_modules" node --test apps/web/app.test.cjs
NODE_PATH="$PWD/.local/node/node_modules" node --test apps/admin/app.test.cjs
```

产品边界、架构取舍和性能优化依据见 [docs/文档索引.md](docs/文档索引.md)。
