# argo_2.dwd_jxc_consumables_income_tax_df

## 来源任务
- `knowledge/code/dwd_small_start_inventory_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `pos_store_id` | `STRING` | 门店id |
| `store_cdoe` | `STRING` | 门店编码 |
| `material_code` | `STRING` | 物料编码 |
| `busi_date` | `STRING` | 计算日期 |
| `category_level2` | `STRING` | 策略二级分支 |
| `one_category_level2` | `STRING` | 第一个策略二级分支 |
| `income_tax` | `DOUBLE` | 营业额 |
| `date_attribute` | `STRING` | 日期属性,1:高峰,2:低峰 |
| `ds` | `STRING` | 日期 |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 日期 |
