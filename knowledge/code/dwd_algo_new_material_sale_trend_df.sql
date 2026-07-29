--@exclude_input=argo_2.dws_chain_scm_material_change_record_df
--@exclude_input=udi.ods_chain_scm_material_change_record_df
--odps sql 
--********************************************************************--
--create time:2025-10-20 10:04:35
--********************************************************************--
create table if not EXISTS argo_2.dwd_algo_new_material_sale_trend_df(
    pos_store_id STRING COMMENT '门店编码',
    material_code STRING COMMENT '物料编码',
    is_type STRING COMMENT '新品标识',
    sale_quantity DOUBLE COMMENT '昨日销量',
    rate DOUBLE COMMENT '上涨趋势'
)
COMMENT '物料新品销量表'
PARTITIONED BY
(
  ds string comment '日期'
);


WITH sale_base AS (
    SELECT shop_id,
        material_code,
        IF(CAST(SUBSTR(change_time, 12, 2) AS BIGINT) >= 8,
            TO_CHAR(change_time, 'yyyymmdd'),
            TO_CHAR(DATEADD(change_time, -1, 'dd'), 'yyyymmdd')
        ) AS busi_date,
        ABS(ROUND(SUM(NVL(change_amount, 0)), 2)) AS sale_quantity
    FROM udi.ods_chain_scm_material_change_record_df a
    WHERE ds = MAX_PT("udi.ods_chain_scm_material_change_record_df")
        AND change_type = 'REDUCE_SALE'
        AND change_time >= TO_DATE('${last_7}', 'yyyymmdd')
    GROUP BY shop_id,
        material_code,
        IF(CAST(SUBSTR(change_time, 12, 2) AS BIGINT) >= 8,
            TO_CHAR(change_time, 'yyyymmdd'),
            TO_CHAR(DATEADD(change_time, -1, 'dd'), 'yyyymmdd')
        )
),
new_material_flag AS (
    SELECT pos_store_id, material_code, is_type
    FROM (
        SELECT pos_store_id,
            store_code,
            material_code,
            CASE
            WHEN is_type = '1' THEN
            'sale_new'
            WHEN is_type = '2' THEN
            'reference_new'
            WHEN is_type = '3' THEN
            'no_reference_new'
            ELSE
            ''
            END AS is_type
        FROM argo_2.dwd_dishnew_bom_material_df
        WHERE ds = MAX_PT('argo_2.dwd_dishnew_bom_material_df')
    ) a
    LEFT ANTI JOIN (
        SELECT DISTINCT a.shop_id, a.material_code
        FROM argo_2.dws_chain_scm_material_change_record_df a
        WHERE a.ds = MAX_PT('argo_2.dws_chain_scm_material_change_record_df')
            AND a.change_type = 'REDUCE_SALE'
            AND TO_DATE(a.busi_date, 'yyyymmdd') < TO_DATE('${today-14}', 'yyyymmdd')
            AND TO_DATE(a.busi_date, 'yyyymmdd') > TO_DATE('${today-44}', 'yyyymmdd')
    ) c
    ON c.shop_id = a.pos_store_id
    AND c.material_code = a.material_code
)

INSERT OVERWRITE TABLE argo_2.dwd_algo_new_material_sale_trend_df PARTITION(ds = '${bizdate}')
SELECT a.pos_store_id,
    a.material_code,
    a.is_type,
    NVL(b.sale_quantity, 0) sale_quantity,
    ROUND(NVL(b.sale_quantity / c.sale_quantity_avg, 0), 2) AS rate
FROM new_material_flag a
LEFT JOIN sale_base b
ON a.pos_store_id = b.shop_id
    AND a.material_code = b.material_code
    AND b.busi_date = '${bizdate}'
LEFT JOIN (
    SELECT shop_id,
        material_code,
        AVG(sale_quantity) AS sale_quantity_avg
    FROM sale_base
    GROUP BY shop_id, material_code
) c
ON a.pos_store_id = c.shop_id
    AND a.material_code = c.material_code;
