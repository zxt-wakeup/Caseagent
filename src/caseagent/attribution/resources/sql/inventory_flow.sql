-- ${start_date}    开始分区日期，格式 YYYYMMDD
-- ${end_date}      结束分区日期，格式 YYYYMMDD
-- ${flow_store_filter} 门店过滤条件，优先使用 shop_id，否则使用门店名称
-- ${material_code} 物料编码

SELECT
    ds                      AS 分区日期,
    change_time             AS 变更时间,
    change_type             AS 变更类型编码,
    change_type_name        AS 变更类型,
    change_amount           AS 变更数量,
    old_amount              AS 变更前库存,
    new_amount              AS 变更后库存,
    surplus_available_stock AS 剩余可用库存,
    material_unit           AS 单位,
    platform                AS 单据平台,
    extend_item_id          AS 关联单据ID,
    shop_id                 AS POS门店ID,
    shop_name               AS 门店名称,
    shop_code               AS 门店编码,
    material_code           AS 物料编码,
    material_name           AS 物料名称
FROM udi.ods_chain_scm_material_change_record_hi
WHERE ds BETWEEN '${start_date}' AND '${end_date}'
  AND (${flow_store_filter})
  AND material_code = '${material_code}'
ORDER BY change_time DESC
LIMIT 20;
