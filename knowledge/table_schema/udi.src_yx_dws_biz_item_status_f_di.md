# udi.src_yx_dws_biz_item_status_f_di

## 来源任务
- `knowledge/code/dwd_dish_status_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `tenant_id` | `BIGINT` | 租户ID |
| `shop_code` | `STRING` | 门店编码 |
| `shop_name` | `STRING` | 门店名称 |
| `shop_alias` | `STRING` | 门店别名 |
| `platform_shop_code` | `STRING` | 平台门店编码 |
| `sap_shop_code` | `STRING` | sap门店编码 |
| `channel_code` | `STRING` | 渠道编码 |
| `channel_name` | `STRING` | 渠道名称 |
| `platform_item_name` | `STRING` | 商品名称 |
| `item_type` | `BIGINT` | 商品类型 |
| `item_code` | `STRING` | 云徙商品编码 |
| `sku_code` | `STRING` | 商品云徙SKU编码 |
| `item_ipms_code` | `STRING` | 商品IPMS编码 |
| `item_ipms_sku_code` | `STRING` | sku商品IPMS编码 |
| `shelf_status` | `STRING` | 商品状态 |
| `state_date` | `BIGINT` | 数据更新时间 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
