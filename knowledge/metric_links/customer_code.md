# customer_code

## 业务含义

供应链客户商品关系中的客户编码，用于连接订单客户、门店组织和可开货商品关系。

## 关键链路

- `ods_jxc_gyl_t_customer_product_rel_hf.sql`
- `ods_sealstock_gyl_t_customer_product_rel_hf.sql`
- `ads_scm_customer_product_consumables_rel_df.sql`
- `ads_scm_customer_product_shelflife_rel_df.sql`

## 排查边界

客户编码与 `shop_id`、`store_code` 不是同一对象键，连接前需通过组织关系表核对映射。

