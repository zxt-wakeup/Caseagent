# 配置、凭证与调度

## Git 边界

`config/dataworks.yaml` 可以提交，但只能保存以下非敏感元数据：

- `project_identifier`
- `project_id`
- `project_env`
- `published_env`
- `endpoint`
- `timeout_sec`
- `credential_config`（只保存本地配置路径，不保存凭证值）

AccessKey ID、AccessKey Secret、STS Token、账号密码和个人凭证文件不得进入该 YAML 或 Git。同步脚本发现疑似凭证字段时会拒绝启动。

## 凭证来源

配置 `credential_config` 时，客户端读取该本地配置并兼容现有 ODPS 只读身份字段；未配置时使用 `alibabacloud-credentials` 默认凭证链。生产环境优先使用可 AssumeRole 的 RAM Role 或 STS 临时凭证；不要把凭证写进调度命令或日志。

RAM 身份至少需要 DataWorks 代码读取所需的 `ListFiles` 和 `GetNodeCode` 权限，并具备目标工作空间只读成员权限。

## 调度策略

每天调用同一条命令：

```bash
uv run caseagent dataworks-sync --mode auto
```

`auto` 在周一至周六执行增量检查，周日执行全量校验。建议在每日业务发布完成后运行，例如当地时间 06:30；具体时间由部署环境的 cron、launchd 或企业调度平台负责。

macOS 可直接安装 LaunchAgent：

```bash
uv run caseagent dataworks-schedule
```

默认每天 06:30 运行，不在安装时立即触发全量同步。使用 `--hour`、`--minute` 调整时间，使用 `--uninstall` 卸载。

调度器必须：

1. 将工作目录设置为仓库根目录。
2. 使用固定的 Python/uv 环境。
3. 通过安全凭证链提供只读身份。
4. 将非零退出码配置为告警。
5. 将日志写到 `.local/runtime/dataworks-code-sync/` 或集中日志系统，不提交日志。

## 增量行为

增量模式优先比较 DataWorks 返回的最后编辑时间、NodeId 和本地哈希。接口未返回最后编辑时间时，会重新读取代码并以内容哈希判断，保证不会因缺少时间字段漏掉变更。周日全量模式会重新读取全部发布态任务，但只写入内容实际变化的文件。
