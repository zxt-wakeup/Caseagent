# udi.src_ipms_pro_taste_name_df

## 来源任务
- `knowledge/code/dwd_pot_dish_month_ratio_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `STRING` | ID |
| `company_id` | `STRING` |  |
| `shop_id` | `STRING` |  |
| `relate_id` | `STRING` |  |
| `taste_type_id` | `STRING` | 口味类型ID |
| `taste_name` | `STRING` | 口味名称 |
| `enable` | `STRING` | 启用状态 |
| `disable_time` | `BIGINT` |  |
| `sort_no` | `BIGINT` | 排序号 |
| `remark` | `STRING` |  |
| `is_default` | `STRING` | 是否默认 |
| `dr` | `STRING` | 删除状态 |
| `ts` | `BIGINT` |  |
| `taste_code` | `STRING` |  |
| `parent_id` | `STRING` |  |
| `is_private` | `STRING` |  |
| `label_style` | `STRING` | 挡位样式  0  单选框 1 拖动条 |
| `i18n` | `STRING` |  |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
