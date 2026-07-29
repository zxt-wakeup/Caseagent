# argo_2.src_gyl_t_sap_shop_dict_df

## 来源任务
- `knowledge/code/dwd_algo_material_recommend_check_df.sql`
- `knowledge/code/src_gyl_t_sap_shop_dict_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `STRING` |  |
| `shop_id` | `STRING` | 门店编码 |
| `shop_short_name` | `STRING` | 门店简称 |
| `shop_name` | `STRING` | 门店名称 |
| `company_id` | `STRING` | 所属公司编码 |
| `company_name` | `STRING` | 所属公司名称 |
| `shop_type` | `BIGINT` | 门店类型 1自营 2加盟 |
| `sap_cust_code` | `STRING` | 客户名称 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
