# argo_2.src_jxc_gyl_t_shsc_sale_price_df

## 来源任务
- `knowledge/code/dwd_algo_material_recommend_check_df.sql`
- `knowledge/code/src_jxc_gyl_t_shsc_sale_price_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `STRING` |  |
| `sale_org` | `STRING` | 销售组织 |
| `sale_desc` | `STRING` | 销售组织描述 |
| `factory_code` | `STRING` | 工厂 |
| `factory_desc` | `STRING` | 工厂描述 |
| `cust_code` | `STRING` | 客户代码 |
| `cust_name` | `STRING` | 客户名称 |
| `materiel_code` | `STRING` | 物料号 |
| `spu_id` | `STRING` | 商品名称（SPU） |
| `sku_name` | `STRING` | 商品名称（SKU） |
| `sku_id` | `STRING` | sku_id |
| `price` | `STRING` | 价格 |
| `sale_info` | `STRING` | 售卖单位 |
| `sale_unit` | `STRING` | 单位编码 |
| `start_time` | `DATETIME` | 有效开始时间 |
| `end_time` | `DATETIME` | 有效结束时间 |
| `match_status` | `STRING` | 匹配状态：0否；1：是 |
| `status` | `STRING` | 状态：0失效；1有效 |
| `create_time` | `DATETIME` | 同步时间 |
| `kpein` | `STRING` | 条件定价单位 |
| `kmein` | `STRING` | 条件单位 |
| `knumh` | `STRING` |  |
| `tax_rate` | `STRING` |  |
| `spu_name` | `STRING` |  |
| `fenz` | `STRING` |  |
| `fenm` | `STRING` |  |
| `basic_skuid` | `STRING` |  |
| `time_millis` | `BIGINT` | time_millis |
| `tax_price` | `STRING` | 是否含税价（P1- 含税价，P2- 不含税） |
| `currency` | `STRING` | 币种 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
