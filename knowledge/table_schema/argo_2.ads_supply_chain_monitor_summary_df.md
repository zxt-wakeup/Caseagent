# argo_2.ads_supply_chain_monitor_summary_df

## 来源任务
- `knowledge/code/ads_supply_chain_monitor_summary_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `dt` | `STRING` | 监控日期，格式yyyyMMdd |
| `index_name` | `STRING` | 指标名称：桌数预测/沽清率/周转/菜品预测/采纳率/库存可信度/短保品端到端预测 |
| `store_code` | `STRING` | 门店编码 |
| `store_name` | `STRING` | 门店名称 |
| `dish_code` | `STRING` | 菜品编码（物料/菜品维度时有值） |
| `dish_name` | `STRING` | 菜品名称 |
| `material_code` | `STRING` | 物料编码（物料维度时有值） |
| `material_name` | `STRING` | 物料名称 |
| `category_code` | `STRING` | 分类编码（周转-物料维度时有值） |
| `category_name` | `STRING` | 分类名称 |
| `is_last_30_days` | `INT` | 是否近30天，逻辑固定为1 |
| `is_last_7_days` | `INT` | 是否近7天，1:是 0:否 |
| `is_last_3_days` | `INT` | 是否近3天，1:是 0:否 |
| `warning` | `INT` | 预警标记，1:预警 0:正常 |
| `dimension` | `STRING` | 维度 |
| `ds` | `STRING` | 分区日期，yyyyMMdd |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 分区日期，yyyyMMdd |
