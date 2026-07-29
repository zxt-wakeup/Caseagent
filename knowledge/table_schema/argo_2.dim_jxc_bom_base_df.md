# argo_2.dim_jxc_bom_base_df

## 来源任务
- `knowledge/code/ads_jxc_dish_sales_analysis_df.sql`
- `knowledge/code/dim_jxc_bom_base_df.sql`
- `knowledge/code/dim_jxc_store_material_base_df.sql`
- `knowledge/code/dwd_jxc_dish_sales_deviation_analysis_df_check.sql`
- `knowledge/code/dws_stagint_jxc_dish_off_detail_di.sql`
- `knowledge/code/dws_stagint_jxc_dish_on_detail_di.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `pos_store_id` | `STRING` | 门店POS系统ID |
| `dish_code` | `STRING` | 菜品编码 |
| `material_code` | `STRING` | 物料编码 |
| `store_name` | `STRING` | 门店名称 |
| `material_name` | `STRING` | 物料名称 |
| `re_name` | `STRING` | 物料集信息 |
| `loss_rate` | `STRING` | 损耗率 |
| `main_dish_flag` | `STRING` | 0=不是主菜，1=是主菜 |
| `ds` | `STRING` | 日期分区 |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 日期分区 |
