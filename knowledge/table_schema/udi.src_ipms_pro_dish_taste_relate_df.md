# udi.src_ipms_pro_dish_taste_relate_df

## 来源任务
- `knowledge/code/dwd_pot_dish_month_ratio_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `STRING` | ID |
| `company_id` | `STRING` | 商户ID |
| `shop_id` | `STRING` | 门店ID |
| `dish_relate_id` | `STRING` | 菜品关联ID |
| `taste_type_relate_id` | `STRING` | 口味类型关联ID |
| `taste_name_relate_id` | `STRING` | 口味名称关联ID |
| `ts` | `BIGINT` | 时间戳 |
| `dr` | `STRING` | 删除标志 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
