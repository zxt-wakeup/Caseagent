--@exclude_input=argo_2.ads_algo_gyl_base_organization_day_df
--@exclude_input=argo_2.dwd_dish_status_df
--odps sql 
--********************************************************************--
--创建时间:2026-04-18 13:20:32
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


-----小料台
WITH replace_material AS (
    SELECT
        material_code,material_group_id AS material_replace_code,material_name,sap_unit_code,sap_unit_name,CAST(conversion_scale AS DOUBLE ) AS conversion_scale
    FROM argo_2.src_jxc_scm_material_group_relation_df AS a
    WHERE ds = MAX_PT ('argo_2.src_jxc_scm_material_group_relation_df')
    AND EXISTS(SELECT 1 
            FROM argo_2.src_scm_material_configuration_item_df AS xlt
            WHERE xlt.ds = MAX_PT('argo_2.src_scm_material_configuration_item_df')
              AND a.material_code = xlt.material_code
              AND xlt.dr = 'N' and xlt.config_type = 'LABEL'
              AND xlt.config_value = 'WASTAGE'
            )
    AND dr = 'N'
    )
,loss AS (SELECT material_code,MAX(loss_rate),ROUND(1 - MAX(loss_rate)/100,2) AS loss_rate
                FROM udi.ods_chain_pro_dish_loss_record_df
               WHERE ds = MAX_PT('udi.ods_chain_pro_dish_loss_record_df')
                 AND loss_rate > 0
                 AND dr = 'N'
                GROUP BY material_code
)
,pd_new AS ( --获取物料每日的最后一次盘点时间
    SELECT a.shop_id, --盘点
         a.material_code,
         MAX(a.change_time) AS change_time, --最后变更时间
         IF(CAST(SUBSTR(a.change_time, 12, 2) AS BIGINT) >= 8,
            TO_CHAR(a.change_time, 'yyyymmdd'),
            TO_CHAR(DATEADD(a.change_time, -1, 'dd'), 'yyyymmdd')) AS busi_date
    FROM udi.ods_chain_scm_material_change_record_df a
    INNER JOIN argo_2.ads_algo_gyl_base_organization_day_df b
    ON b.ds = MAX_PT("argo_2.ads_algo_gyl_base_organization_day_df")
        AND b.pos_store_id = a.shop_id
    LEFT JOIN (SELECT pos_store_id, material_code, 'X' AS flag
                FROM argo_2.dwd_dish_status_df
               WHERE ds = MAX_PT("argo_2.dwd_dish_status_df")
                 AND is_sale = 'Y'
                 AND is_delete = 'N'
               GROUP BY pos_store_id, material_code) c
    ON a.shop_id = c.pos_store_id
        AND c.material_code = a.material_code
    WHERE a.ds = MAX_PT("udi.ods_chain_scm_material_change_record_df")
        AND a.change_time >= TO_DATE('${bizdate_62}', 'yyyymmdd')
        AND a.change_time <= TO_DATE('${today+1}', 'yyyymmdd') 
        AND change_type IN ('REDUCE_INVENTORY_LOSS','ADD_INVENTORY_PROFIT')
        AND EXISTS(SELECT 1 
            FROM argo_2.src_scm_material_configuration_item_df AS xlt
            WHERE xlt.ds = MAX_PT('argo_2.src_scm_material_configuration_item_df')
              AND a.material_code = xlt.material_code
              AND xlt.dr = 'N' and xlt.config_type = 'LABEL'
              AND xlt.config_value = 'WASTAGE'
            )
    GROUP BY a.shop_id, --盘点
         a.material_code,
         IF(CAST(SUBSTR(a.change_time, 12, 2) AS BIGINT) >= 8,
            TO_CHAR(a.change_time, 'yyyymmdd'),
            TO_CHAR(DATEADD(a.change_time, -1, 'dd'), 'yyyymmdd'))
)
,material_change_base AS ( --这里要拆分 把盘点 和 开货分开，原因是 盘点只取每天最后一次的结果
    SELECT a.shop_id, --盘点
         a.material_code,
         a.material_unit,
         a.material_unit_code,
         a.change_type,
         a.change_time, --变更时间
         IF(CAST(SUBSTR(a.change_time, 12, 2) AS BIGINT) >= 8,
            TO_CHAR(a.change_time, 'yyyymmdd'),
            TO_CHAR(DATEADD(a.change_time, -1, 'dd'), 'yyyymmdd')) AS busi_date,
         ROUND(NVL(old_amount, 0), 2) AS old_amount,
         ROUND(NVL(change_amount, 0), 2) AS change_amount,
         ROUND(NVL(new_amount, 0), 2) AS new_amount
    FROM udi.ods_chain_scm_material_change_record_df a
    INNER JOIN argo_2.ads_algo_gyl_base_organization_day_df b
    ON b.ds = MAX_PT("argo_2.ads_algo_gyl_base_organization_day_df")
        AND b.pos_store_id = a.shop_id
    LEFT JOIN (SELECT pos_store_id, material_code, 'X' AS flag
                FROM argo_2.dwd_dish_status_df
               WHERE ds = MAX_PT("argo_2.dwd_dish_status_df")
                 AND is_sale = 'Y'
                 AND is_delete = 'N'
               GROUP BY pos_store_id, material_code) c
    ON a.shop_id = c.pos_store_id
        AND c.material_code = a.material_code
    JOIN pd_new --限制为每日最后一次盘点
      ON a.shop_id = pd_new.shop_id
     AND a.material_code = pd_new.material_code
     AND a.change_time = pd_new.change_time
    WHERE a.ds = MAX_PT("udi.ods_chain_scm_material_change_record_df")
        AND a.change_time >= TO_DATE('${bizdate_62}', 'yyyymmdd')
        AND a.change_time <= TO_DATE('${today+1}', 'yyyymmdd') 
        AND change_type IN ('REDUCE_INVENTORY_LOSS','ADD_INVENTORY_PROFIT')
        AND EXISTS(SELECT 1 
            FROM argo_2.src_scm_material_configuration_item_df AS xlt
            WHERE xlt.ds = MAX_PT('argo_2.src_scm_material_configuration_item_df')
              AND a.material_code = xlt.material_code
              AND xlt.dr = 'N' and xlt.config_type = 'LABEL'
              AND xlt.config_value = 'WASTAGE'
            )
    UNION    --开货
    SELECT a.shop_id,
         a.material_code,
         a.material_unit,
         a.material_unit_code,
         a.change_type,
         a.change_time, --变更时间
         IF(CAST(SUBSTR(a.change_time, 12, 2) AS BIGINT) >= 8,
            TO_CHAR(a.change_time, 'yyyymmdd'),
            TO_CHAR(DATEADD(a.change_time, -1, 'dd'), 'yyyymmdd')) AS busi_date,
         ROUND(NVL(old_amount, 0), 2) AS old_amount,
         ROUND(NVL(change_amount, 0), 2) AS change_amount,
         ROUND(NVL(new_amount, 0), 2) AS new_amount
    FROM udi.ods_chain_scm_material_change_record_df a
    INNER JOIN argo_2.ads_algo_gyl_base_organization_day_df b
    ON b.ds = MAX_PT("argo_2.ads_algo_gyl_base_organization_day_df")
        AND b.pos_store_id = a.shop_id
    LEFT JOIN (SELECT pos_store_id, material_code, 'X' AS flag
                FROM argo_2.dwd_dish_status_df
               WHERE ds = MAX_PT("argo_2.dwd_dish_status_df")
                 AND is_sale = 'Y'
                 AND is_delete = 'N'
               GROUP BY pos_store_id, material_code) c
    ON a.shop_id = c.pos_store_id
        AND c.material_code = a.material_code
    WHERE a.ds = MAX_PT("udi.ods_chain_scm_material_change_record_df")
        AND a.change_time >= TO_DATE('${bizdate_62}', 'yyyymmdd')
        AND a.change_time <= TO_DATE('${today+1}', 'yyyymmdd') 
        AND change_type IN ('ADD_ALLOCATE','ADD_ORDER_GOODS','REDUCE_ALLOCATE_CHARGE_AGAINST','ADD_ORDER_GOODS_COMPENSATE','SCM_COLLECT_TYPE_08_CHARGE_AGAINST','SCM_COLLECT_TYPE_02_CHARGE_AGAINST','SCM_COLLECT_TYPE_10_CHARGE_AGAINST','SCM_COLLECT_TYPE_11_CHARGE_AGAINST','SCM_COLLECT_TYPE_12_CHARGE_AGAINST','SCM_BORROW_REPAY_ORDER_0_PROFIT','SCM_BORROW_REPAY_ORDER_1_PROFIT','RETURN_RELEASE','SCM_COLLECT_TYPE_14_CHARGE_AGAINST','SCM_COLLECT_TYPE_15_CHARGE_AGAINST','SCM_SHUHAI_TRANSFER_IN','SCM_SHUHAI_TRANSFER_AGAINST_IN','SCM_SHUHAI_TRANSFER_GOODS_IN','SCM_SHUHAI_TRANSFER_GOODS_AGAINST_IN','WRITE_OFF_ABANDONED')
        AND EXISTS(SELECT 1 
            FROM argo_2.src_scm_material_configuration_item_df AS xlt
            WHERE xlt.ds = MAX_PT('argo_2.src_scm_material_configuration_item_df')
              AND a.material_code = xlt.material_code
              AND xlt.dr = 'N' and xlt.config_type = 'LABEL'
              AND xlt.config_value = 'WASTAGE'
            )
    UNION    
    --为应对盘差为0
    SELECT a.shop_id      --门店id
        ,a.material_code
        ,material_unit
        ,material_unit_code
        ,'REDUCE_INVENTORY_LOSS' AS change_type
        ,CAST(a.inventory_date AS datetime) AS change_time 
        ,IF(CAST(SUBSTR(a.inventory_date, 12, 2) AS BIGINT) >= 8,
            TO_CHAR(CAST(a.inventory_date AS datetime), 'yyyymmdd'),
            TO_CHAR(DATEADD(CAST(a.inventory_date AS datetime), -1, 'dd'), 'yyyymmdd')) AS busi_date
        ,ROUND(NVL(available_stock, 0), 2) AS old_amount
        ,ROUND(NVL(change_amount, 0), 2) AS change_amount
        ,ROUND(NVL(surplus_available_stock, 0), 2) AS new_amount
    FROM udi.ods_chain_scm_inventory_count_details_df AS a
    WHERE ds = max_pt('udi.ods_chain_scm_inventory_count_details_df')
        AND REPLACE(SUBSTR(inventory_date,1,10),'-','') >= '${bizdate_62}'
        AND change_amount = 0
        AND EXISTS(SELECT 1 
            FROM argo_2.src_scm_material_configuration_item_df AS xlt
            WHERE xlt.ds = MAX_PT('argo_2.src_scm_material_configuration_item_df')
              AND a.material_code = xlt.material_code
              AND xlt.dr = 'N' and xlt.config_type = 'LABEL'
              AND xlt.config_value = 'WASTAGE'
            )
)
---判断最后一次有效盘点时间
,inventory_records AS (
    SELECT
        shop_id,
        material_code,
        change_type,
        change_time,
        busi_date,
        old_amount,
        new_amount,
        change_amount
    FROM material_change_base
    WHERE change_type IN ('REDUCE_INVENTORY_LOSS', 'ADD_INVENTORY_PROFIT')
),
prev_inventory_candidate AS (
    SELECT
        a.shop_id,
        a.material_code,
        a.change_type,
        a.change_time,
        a.busi_date,
        a.old_amount,
        a.new_amount,
        a.change_amount,
        b.change_time AS prev_change_time,
        b.busi_date AS prev_busi_date,
        b.new_amount AS prev_new_amount,
        ROW_NUMBER() OVER (
            PARTITION BY a.shop_id, a.material_code, a.change_time
            ORDER BY b.change_time DESC
        ) AS rn
    FROM inventory_records a
    LEFT JOIN inventory_records b
        ON a.shop_id = b.shop_id
       AND a.material_code = b.material_code
       AND b.change_time < a.change_time
       AND b.busi_date < a.busi_date
),
inventory_with_prev AS (
    SELECT
        shop_id,
        material_code,
        change_type,
        change_time,
        busi_date,
        old_amount,
        new_amount,
        change_amount,
        prev_change_time,
        prev_busi_date,
        prev_new_amount
    FROM prev_inventory_candidate
    WHERE rn = 1
),
inbound_sum AS (
    SELECT
        a.shop_id,
        a.material_code,
        a.change_time,
        SUM(b.change_amount) AS inbound_amount
    FROM inventory_with_prev a
    LEFT JOIN material_change_base b
        ON a.shop_id = b.shop_id
       AND a.material_code = b.material_code
       AND b.change_type IN ('ADD_ALLOCATE','ADD_ORDER_GOODS','REDUCE_ALLOCATE_CHARGE_AGAINST','ADD_ORDER_GOODS_COMPENSATE','SCM_COLLECT_TYPE_08_CHARGE_AGAINST','SCM_COLLECT_TYPE_02_CHARGE_AGAINST','SCM_COLLECT_TYPE_10_CHARGE_AGAINST','SCM_COLLECT_TYPE_11_CHARGE_AGAINST','SCM_COLLECT_TYPE_12_CHARGE_AGAINST','SCM_BORROW_REPAY_ORDER_0_PROFIT','SCM_BORROW_REPAY_ORDER_1_PROFIT','RETURN_RELEASE','SCM_COLLECT_TYPE_14_CHARGE_AGAINST','SCM_COLLECT_TYPE_15_CHARGE_AGAINST','SCM_SHUHAI_TRANSFER_IN','SCM_SHUHAI_TRANSFER_AGAINST_IN','SCM_SHUHAI_TRANSFER_GOODS_IN','SCM_SHUHAI_TRANSFER_GOODS_AGAINST_IN','WRITE_OFF_ABANDONED')
       AND b.change_time > a.prev_change_time
       AND b.change_time <= a.change_time
    WHERE a.prev_change_time IS NOT NULL
    GROUP BY
        a.shop_id,
        a.material_code,
        a.change_time
)insert overwrite table argo_2.dwd_chain_scm_ent_inv_di PARTITION (ds = '${bizdate}')
SELECT
    a.shop_id,
    a.material_code,
    a.change_type,
    a.change_time,
    a.busi_date,
    a.old_amount,
    a.new_amount,
    a.change_amount,
    a.prev_change_time,
    a.prev_busi_date,
    a.prev_new_amount,
    NVL(b.inbound_amount, 0) AS inbound_amount,
    (NVL(a.prev_new_amount, 0) + NVL(b.inbound_amount, 0)) * 1.5 AS threshold_amount,
    CASE
        WHEN a.prev_change_time IS NULL THEN '无上次跨天盘点'
        WHEN a.new_amount > (NVL(a.prev_new_amount, 0) + NVL(b.inbound_amount, 0)) * 1.5 THEN '盘点不可信'
        ELSE '盘点可信'
    END AS check_result
FROM inventory_with_prev a
LEFT JOIN inbound_sum b
    ON a.shop_id = b.shop_id
   AND a.material_code = b.material_code
   AND a.change_time = b.change_time
;


--CREATE TABLE IF NOT EXISTS argo_2.dwd_chain_scm_ent_inv_di (
--    shop_id           STRING COMMENT '门店编码',
--    material_code     STRING COMMENT '物料编码',
--    change_type       STRING COMMENT '变更类型',
--    change_time       DATETIME COMMENT '本次盘点变更时间',
--    busi_date         BIGINT COMMENT '业务日期，格式yyyyMMdd',
--    old_amount        DOUBLE COMMENT '本次盘点前剩余数量',
--    new_amount        DOUBLE COMMENT '本次盘点后剩余数量',
--    change_amount     DOUBLE COMMENT '本次盘点差值，盘点后数量减盘点前数量',
--    prev_change_time  DATETIME COMMENT '上次跨天盘点时间',
--    prev_busi_date    BIGINT COMMENT '上次跨天盘点业务日期，格式yyyyMMdd',
--    prev_new_amount   DOUBLE COMMENT '上次跨天盘点后的剩余数量',
--    inbound_amount    DOUBLE COMMENT '上次跨天盘点到本次盘点之间的入库数量合计，包含开货收货入库和调拨入库',
--    threshold_amount  DOUBLE COMMENT '盘点可信阈值，等于(上次盘点后剩余数量+期间入库数量)*1.5',
--    check_result      STRING COMMENT '盘点可信校验结果：盘点可信、盘点不可信、无上次跨天盘点'
--)
--PARTITIONED BY (
--    ds STRING COMMENT '分区日期，格式yyyyMMdd'
--)
--TBLPROPERTIES (
--    'comment' = '盘点是否可信明细表'
--);
