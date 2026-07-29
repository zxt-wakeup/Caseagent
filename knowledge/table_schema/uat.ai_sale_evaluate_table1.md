<!-- generated-from-code-ddl -->
# `uat.ai_sale_evaluate_table1`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/cui随机发券特征获取.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `mbr_id` | `STRING` | 会员唯一标识 |
| `init_name` | `STRING` | 会员初始名称 |
| `benefit_name` | `STRING` | 福利名称 |
| `uplift` | `FLOAT` | 提升情况 |
| `group` | `STRING` | 会员组别 |

## 分区

DDL 中未声明分区字段。
