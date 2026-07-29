---
name: dataworks-code-sync
description: 将 DataWorks 已发布任务代码定期同步到 knowledge/code，并维护代码位置索引和本地增量状态。需要刷新归因代码素材、按任务名抓取线上发布态代码、检查本地代码是否落后，或配置每日/每周 DataWorks 代码同步时使用。
---

# DataWorks Code Sync

## 同步原则

- 默认执行 `--mode auto`：周一至周六增量检查，周日全量校验。
- 只读取已发布且带 `NodeId` 的任务；使用配置中的 `published_env`，归因素材默认设为 `PROD`。
- 将代码写入 `knowledge/code/`，同步更新 `knowledge/manifests/code_position_index.jsonl`。
- 代码快照发生变化后运行 `python3 scripts/rebuild_subject_code_knowledge.py`，同步更新
  `knowledge/docs/modules/`、字段链路覆盖、代码知识索引和可由显式 DDL 确认的表结构。
- 将增量状态写入已忽略的 `.local/state/dataworks-code-sync/state.json`，不要提交该状态文件。
- 不删除 DataWorks 中已消失的本地文件；删除需人工核验。
- 不覆盖 Git 工作区中已有修改。只有用户明确确认时才使用 `--overwrite-dirty`。

## 执行流程

1. 检查 `config/dataworks.yaml` 只含项目元数据和本地凭证配置路径，不含 AccessKey、Secret 或 Token。
2. 首次接入时先对一个任务执行只读预演：

   ```bash
   uv run caseagent dataworks-sync \
     dws_chain_scm_material_change_record_df --mode full --dry-run
   ```

3. 预演通过后执行每日入口：

   ```bash
   uv run caseagent dataworks-sync --mode auto
   ```

   在 macOS 注册每日 06:30 自动运行：

   ```bash
   uv run caseagent dataworks-schedule
   ```

4. 检查 `SUMMARY`。`conflicts` 或 `failed` 非零时停止，不把该轮描述为成功。
5. 代码有变化时重建配套知识材料：

   ```bash
   python3 scripts/rebuild_subject_code_knowledge.py
   ```

   检查 `knowledge/manifests/subject_coverage_summary.json`，确认代码位置索引和代码
   知识索引行数与当前代码文件数一致。自动字段链路只补重复出现的供应链字段；
   单次字段保留在 `metric_link_coverage.json`。表结构只从明确 DDL 生成，不猜测类型。
6. 检查 `knowledge/code/`、`knowledge/docs/`、`knowledge/metric_links/`、
   `knowledge/table_schema/` 和 manifests 的 Git diff，再决定是否提交代码刷新。

## 手工抓取

按精确任务名抓取一个或多个任务：

```bash
uv run caseagent dataworks-sync \
  task_name_1 task_name_2 --mode full
```

不要用 `--max-tasks` 作为完整同步；它只用于连通性测试。

## 凭证与调度

读取 [config-and-scheduling.md](references/config-and-scheduling.md) 获取凭证链、Git 边界和调度器接入要求。配置 `credential_config` 时复用指定的本地只读身份；未配置时使用阿里云默认凭证链。凭证缺失或权限不足时停止，不尝试回退到写权限账号。

## 输出约定

每个任务输出制表符分隔行：

```text
STATUS\ttask_name\tnode_id\tfile_id\tpath
```

状态包括 `UPDATED`、`UNCHANGED`、`SKIPPED`、`WOULD_UPDATE`、`CONFLICT` 和 `FAILED`。定期任务必须以最终 `SUMMARY` 和进程退出码作为成功判断。
