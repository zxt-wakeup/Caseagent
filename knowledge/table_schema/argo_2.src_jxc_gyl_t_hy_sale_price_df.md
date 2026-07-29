# argo_2.src_jxc_gyl_t_hy_sale_price_df

## 来源任务
- `knowledge/code/dwd_algo_material_recommend_check_df.sql`
- `knowledge/code/src_jxc_gyl_t_hy_sale_price_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `STRING` |  |
| `sale_org` | `STRING` | 销售组织 |
| `sale_desc` | `STRING` | 销售组织描述 |
| `factory_code` | `STRING` | 门店对应的发货工厂编码 |
| `factory_desc` | `STRING` | 门店对应的发货工厂描述 |
| `cust_code` | `STRING` | 海底捞门店编码 |
| `cust_name` | `STRING` | 海底捞门店名称 |
| `materiel_code` | `STRING` | 商品编码 |
| `spu_id` | `STRING` | spu |
| `sku_name` | `STRING` | sku |
| `sku_id` | `STRING` | skuid |
| `price` | `STRING` | 销售价(不含税) |
| `sale_info` | `STRING` | 销售单位 |
| `start_time` | `DATETIME` | 有效起始时间 |
| `end_time` | `DATETIME` | 有效结束时间 |
| `match_status` | `STRING` | 匹配状态：0否；1：是 |
| `status` | `STRING` | 状态：0失效；1有效 |
| `create_time` | `DATETIME` | 同步时间 |
| `base_code` | `STRING` | 基础数据公司代码 |
| `spu_name` | `STRING` | spu名称 |
| `kmein` | `STRING` | kmein |
| `kpein` | `STRING` | kpein |
| `knumh` | `STRING` |  |
| `tax_rate` | `STRING` |  |
| `fenz` | `STRING` |  |
| `time_millis` | `BIGINT` | 推送时间戳 |
| `fenm` | `STRING` |  |
| `basic_skuid` | `STRING` |  |
| `tenant_code` | `STRING` | 租户编号 |
| `tax_price` | `STRING` | 是否含税价（P1- 含税价，P2- 不含税） |
| `currency` | `STRING` | 币种 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
