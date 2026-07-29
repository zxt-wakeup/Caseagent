-- ============================================================
-- 参数说明
-- ${issue_date}              ：缺货结果日/归因日，格式 YYYYMMDD
-- ${attribution_store_filter}：归因主表门店过滤条件，优先使用 pos_store_id
-- ${material_code}           ：物料编码
-- ============================================================

SELECT
    adb_time,
    store_code,
    pos_store_id AS shop_id,
    store_name,
    dish_code,
    dish_name,
    material_code,
    material_name,
    material_group_id,
    material_group_id_adj,
    open_goods,
    order_date,
    recommend_date,
    est_receive_dt,
    replace_recommendnum,
    org_order_qty,
    real_order_qty,
    received_qty_until_bizdate,
    begin_available_stock_group,
    sales_amount_group,
    sellout_group,
    begin_available_stock,
    sales_amount,
    sellout,
    target_inventory,
    calc_beginning_inventory,
    recommendnum,
    adjust_num,
    hood_sign,
    reason,
    sub_reason,
    order_issue_flag,
    ds
FROM argo_2.dwd_jxc_store_material_sellout_attribution_main_df
WHERE ds = '${issue_date}'
  AND adb_time = '${issue_date}'
  AND (${attribution_store_filter})
  AND material_code = '${material_code}'
ORDER BY
    dish_code,
    material_group_id_adj,
    material_code
LIMIT 20;
