--odps sql 
--********************************************************************--
--创建时间:2026-07-17 16:02:01
--创建者:张文修-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


-- drop TABLE `argo_2_dev.src_scm_dimension_shop_material_approval_order_hf`;

-- CREATE TABLE IF NOT EXISTS `argo_2_dev.src_scm_dimension_shop_material_approval_order_df`
-- (
--     `id`                            STRING COMMENT '主键',
--     `material_approval_id`          STRING COMMENT '异常审批单ID',
--     `material_code`                 STRING COMMENT '物料编码',
--     `approver`                      STRING COMMENT '审批人',
--     `approver_code`                 STRING COMMENT '审批人编码',
--     `approve_time`                  STRING COMMENT '审批时间',
--     `this_append_quantity`          STRING COMMENT '本次追加量',
--     `this_order_id`                 STRING COMMENT '本次开货单号',
--     `this_order_item_id`            STRING COMMENT '开货单明细ID',
--     `create_time`                   STRING COMMENT '创建时间',
--     `modify_time`                   STRING COMMENT '修改时间',
--     `this_append_supplier_code`     STRING COMMENT '本次追加供应商编码',
--     `this_append_supplier_name`     STRING COMMENT '本次追加供应商名称',
--     `this_append_unit_code`         STRING COMMENT '本次追加单位编码',
--     `this_append_unit_name`         STRING COMMENT '本次追加单位名称'
-- )
-- COMMENT '门店物料异常审批开货单小时全量表'
-- PARTITIONED BY
-- (
--     `ds` STRING COMMENT '小时分区，格式yyyyMMddHH'
-- );


-- 二次补货
WITH order_detail AS (
    SELECT
        a.id
        ,a.shop_id
        ,a.shop_name
        ,a.material_code
        ,a.material_name
        ,ROUND(a.total_gap, 2) AS total_gap
        ,a.need_replenish_quantity
        ,a.is_processed
        ,a.appended_quantity
        ,b.this_order_id
        ,b.this_append_unit_code AS base_unit_code
        ,a.base_unit_name
        ,a.order_unit_code
        ,a.order_unit_name
        ,a.create_time
        ,a.modify_time
        ,a.ds
    FROM argo_2_dev.src_scm_dimension_shop_material_approval_pull_back a -- 海豹异常数据处理
    LEFT JOIN (
        select material_approval_id
                , material_code
                , this_append_quantity
                , this_order_id
                , this_append_unit_code        
        FROM argo_2_dev.src_scm_dimension_shop_material_approval_order_df 
        -- WHERE ds BETWEEN TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -30, 'dd'), 'yyyymmdd') AND '${bizdate}'
        WHERE ds = '${bizdate}'
    ) b 
        ON a.id = b.material_approval_id
       AND a.material_code = b.material_code
    -- WHERE a.ds BETWEEN TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -30, 'dd'), 'yyyymmdd') AND '${bizdate}'
    WHERE a.ds = '${bizdate}'
)

,recommend_base as (
    select shop_id
            , store_name
            , material_code
            , material_name
            , recommendunit
            , abnormal_type
            , round(total_gap,2) as total_gap_algo
            , need_replenish_quantity as recommend_replenish_quantity_algo
            , version  as recommend_date 
    from argo_2.ads_jxc_secondary_replenishment_df 
    -- WHERE   SUBSTR(ds,1,8) BETWEEN  TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -30, 'dd'), 'yyyymmdd') and '${bizdate}'
    WHERE   SUBSTR(ds,1,8) = '${bizdate}'
    AND     SUBSTR(ds,9,2) = '19' -- 取算法晚20点推送版本
)

,unit_base AS (
    SELECT distinct material_code
        , material_unit_code
        , material_base_unit_code
        , material_base_unit_name
        , unit_molecule
        , unit_denominator 
    FROM argo_2.dwd_jxc_scm_material_unit_base_df
    WHERE ds = '${bizdate}'
)

--- 门店内销订单
,earliest_date AS (
    SELECT TO_CHAR(DATEADD(TO_DATE(MIN(ds), 'yyyymmdd'),1,'dd'),'yyyymmdd') AS min_ds 
    FROM udi.ods_supc_gyl_t_hi_order_item_hh_df
)

,real_order_raw AS (
    SELECT 
        b.customer_code,
        b.create_time,
        TO_CHAR(b.create_time,'yyyymmdd') AS order_date,
        a.sap_product_code,
        a.line_no,
        a.gaia_product_code,
        b.order_code,
        b.third_order_code,
        b.delivery_date,
        CASE WHEN a.item_status = 'cancel' or b.order_status = 'cancel' THEN 1 ELSE 0 END AS is_order_cancel,
        a.real_ship_num,
        a.org_order_num,
        a.unit_no,
        a.ds
    FROM (
        SELECT order_code,
            sap_product_code,
            max(gaia_product_code) as gaia_product_code,
            max(create_time) as create_time,
            max(item_status) as item_status,
            max(order_num) as org_order_num,
            max(nvl(real_ship_num,order_num)) as real_ship_num,
            max(unit_no) as unit_no,
            max(line_no) as line_no,
            ds
        FROM udi.ods_supc_gyl_t_hi_order_item_hh_df
        WHERE ds = (SELECT GREATEST('${today}', min_ds) FROM earliest_date)
          AND hh = 9
        --   AND item_status <> 'cancel'
        --   and REPLACE(SUBSTR(create_time, 1, 10), '-', '') between TO_CHAR(DATEADD(TO_DATE('${today}', 'yyyymmdd'), -30, 'dd'), 'yyyymmdd') and '${bizdate}'
          and REPLACE(SUBSTR(create_time, 1, 10), '-', '') between '${bizdate}' and '${today}'
        GROUP BY order_code, sap_product_code, ds
    ) a
    INNER JOIN (SELECT order_code,
            customer_code,
            max(create_time) as create_time,
            max(delivery_date) as delivery_date,
            max(third_order_code) as third_order_code,
            max(order_status) as order_status
        FROM udi.ods_supc_gyl_t_hi_order_hh_df
        WHERE ds = (SELECT GREATEST('${today}', min_ds) FROM earliest_date)
          AND hh = 9
          and REPLACE(SUBSTR(create_time, 1, 10), '-', '') between '${bizdate}' and '${today}'
        --   and REPLACE(SUBSTR(create_time, 1, 10), '-', '') between TO_CHAR(DATEADD(TO_DATE('${today}', 'yyyymmdd'), -30, 'dd'), 'yyyymmdd') and '${bizdate}'
        --   AND order_status <> 'cancel'
        --   AND create_time <= delivery_date
        GROUP BY order_code, customer_code
    ) b
        ON a.order_code = b.order_code
)

,store_base AS (
    SELECT DISTINCT customer_code,pos_store_id
    FROM argo_2.ads_algo_gyl_base_organization_day_df
    WHERE ds = CONCAT('${bizdate}', '11')
      AND customer_code IS NOT NULL
      AND pos_store_id IS NOT NULL
)

,real_order_raw_dedup AS (
    SELECT  customer_code
            ,sap_product_code
            ,line_no
            ,gaia_product_code
            ,order_code
            ,third_order_code
            ,order_date
            ,ds
            ,org_order_num
            ,real_ship_num
            ,is_order_cancel
            ,unit_no
            ,delivery_date
    FROM    (
                SELECT  a.*
                        ,ROW_NUMBER() OVER (
                            PARTITION BY order_code, sap_product_code, line_no, gaia_product_code
                            ORDER BY ds DESC, is_order_cancel DESC 
                        ) AS rn
                FROM    real_order_raw a
            ) t
    WHERE   rn = 1
)

,last_order_range AS (
    SELECT  MIN(order_date) AS min_order_dt
            ,MAX(order_date) AS max_order_dt
    FROM    real_order_raw_dedup
)


-- 收货单明细表：用于判断订单项是否已签收
,receive_key AS (
    SELECT  DISTINCT
            order_code
            ,sap_product_code
            ,gaia_product_code
            ,NVL(line_no, '') AS line_no_key
    FROM    real_order_raw_dedup
)

,receive_detail AS (
    SELECT  r.open_bill_id
            ,r.receiving_status
            ,r.receive_time
            ,r.material_id
            ,r.line_no
            ,r.open_bill_status
            ,r.sku_id
            ,r.consignment_order_item_status
            ,r.submit_receive_time
            ,r.ds
            ,r.receive_num
    FROM    udi.ods_chain_scm_receive_bill_detail_used_inventory_hf r -- 只保留最近5日分区，分区含2023年至今天结果
    INNER JOIN receive_key k
    ON      r.open_bill_id = k.order_code
    AND     r.material_id = k.sap_product_code
    AND     r.sku_id = k.gaia_product_code
    AND     (NVL(r.line_no, '') = k.line_no_key OR NVL(r.line_no, '') = '')
    WHERE   r.ds >= GREATEST((SELECT min_order_dt FROM last_order_range),TO_CHAR(DATEADD(TO_DATE('${today}', 'yyyymmdd'), -3, 'dd'), 'yyyymmdd'))
    AND     r.ds <= GREATEST((SELECT max_order_dt FROM last_order_range),TO_CHAR(DATEADD(TO_DATE('${today}', 'yyyymmdd'), -3, 'dd'), 'yyyymmdd'))
    AND     r.hh = 23
    AND     ((REPLACE(SUBSTR(r.receive_time, 1, 10), '-', '') >= (SELECT min_order_dt FROM last_order_range)
                AND REPLACE(SUBSTR(r.receive_time, 1, 10), '-', '') <= '${bizdate}')
            OR r.receive_time IS NULL)
    AND     ((NVL(r.open_bill_status, '') NOT IN ('cancel', 'reject')
            AND NVL(r.consignment_order_item_status, '') NOT IN ('CANCEL'))
            OR r.open_bill_id IS NULL)
)

,receive_detail_dedup AS (
    SELECT  open_bill_id
            ,receiving_status
            ,receive_time
            ,material_id
            ,line_no
            ,open_bill_status
            ,sku_id
            ,consignment_order_item_status
            ,submit_receive_time
            ,ds
            ,receive_num
    FROM    (
                SELECT  a.*
                        ,ROW_NUMBER() OVER (
                            PARTITION BY open_bill_id, material_id, sku_id, NVL(line_no, '')
                            ORDER BY ds DESC
                                    ,submit_receive_time DESC
                                    ,receive_time DESC
                        ) AS rn
                FROM    receive_detail a
            ) t
    WHERE   rn = 1
)

,real_order_receive_raw AS (
    SELECT  a.customer_code
            ,a.sap_product_code
            ,a.order_code
            ,a.third_order_code
            ,a.line_no
            ,a.gaia_product_code
            ,a.order_date
            ,a.org_order_num
            ,a.real_ship_num
            ,a.is_order_cancel
            ,b.receive_num
            ,b.receiving_status
            ,b.receive_time
            ,b.open_bill_status
            ,b.consignment_order_item_status
            ,b.submit_receive_time
            ,a.unit_no
            ,REPLACE(SUBSTR(a.delivery_date, 1, 10), '-', '') AS delivery_date
            ,REPLACE(SUBSTR(b.receive_time, 1, 10), '-', '') AS receive_date
            ,NVL(REPLACE(SUBSTR(a.delivery_date, 1, 10), '-', ''), REPLACE(SUBSTR(b.receive_time, 1, 10), '-', '')) AS est_receive_dt
    FROM    real_order_raw_dedup a
    LEFT JOIN receive_detail_dedup b
    ON      a.order_code = b.open_bill_id
    AND     a.sap_product_code = b.material_id
    AND     a.gaia_product_code = b.sku_id
    AND     (b.line_no = a.line_no OR b.line_no IS NULL OR b.line_no = '' OR b.line_no = '\\N')
)

,real_order_receive AS (
    SELECT  a.customer_code
            ,max(b.pos_store_id) as pos_store_id
            ,a.sap_product_code as material_code 
            ,a.line_no
            ,a.gaia_product_code
            ,max(a.order_code) as order_code
            ,a.order_date
            ,max(a.third_order_code) as third_order_code
            ,a.est_receive_dt
            ,CAST(SUM(NVL(a.org_order_num * c.unit_molecule / c.unit_denominator,0)) AS DOUBLE) AS org_order_qty
            ,CAST(SUM(NVL(a.real_ship_num * c.unit_molecule / c.unit_denominator,0)) AS DOUBLE) AS real_order_qty
            ,CAST(SUM(NVL(a.receive_num * c.unit_molecule / c.unit_denominator,0)) AS DOUBLE) AS received_qty_until_bizdate
            ,max(is_order_cancel) as is_order_cancel
    FROM    real_order_receive_raw a
    left join store_base b 
    on a.customer_code = b.customer_code
    INNER JOIN unit_base c
    ON      a.sap_product_code = c.material_code
    AND     a.unit_no = c.material_unit_code
    GROUP BY a.customer_code
             ,a.sap_product_code
             ,a.line_no
             ,a.gaia_product_code
             ,a.order_date
             ,a.est_receive_dt
)

,compare_base as (
    select 
            a.recommend_date 
            , a.shop_id
            , a.store_name
            , a.material_code
            , a.material_name
            , a.recommendunit
            , a.abnormal_type
            , a.total_gap_algo
            , b.total_gap
            , a.recommend_replenish_quantity_algo as recommend_replenish_qty_open_unit
            , b.need_replenish_quantity
            , b.appended_quantity * unit_denominator / unit_molecule as appended_qty_open_unit

            , a.recommend_replenish_quantity_algo * unit_molecule / unit_denominator as recommend_quantity
            , b.appended_quantity
            , d.org_order_qty
            , d.real_order_qty
            , d.received_qty_until_bizdate

            , b.is_processed

            , b.appended_quantity * unit_denominator / unit_molecule - a.recommend_replenish_quantity_algo as dff_open_unit
            , b.appended_quantity - a.recommend_replenish_quantity_algo * unit_molecule / unit_denominator as dff_base_unit

            , b.this_order_id
            , d.order_code
            , d.order_date as order_open_date
            , d.is_order_cancel

            , b.base_unit_code
            , b.base_unit_name
            , b.order_unit_code
            , b.order_unit_name
            , b.create_time
            , b.modify_time
            , c.unit_molecule
            , c.unit_denominator

    from recommend_base a 
    left join order_detail b 
    on a.shop_id = b.shop_id  
    and a.material_code = b.material_code 
    and a.recommend_date = b.ds 
    left join unit_base c 
    on a.material_code = c.material_code
    and a.recommendunit = c.material_unit_code
    left join real_order_receive d 
    on a.shop_id = d.pos_store_id   
    and a.material_code = d.material_code
    and b.this_order_id = d.third_order_code
)

, compare_res as ( 
    select  shop_id
            , store_name
            , material_code
            , material_name
            , recommendunit
            , abnormal_type
            
            , total_gap_algo
            , total_gap
            , recommend_replenish_qty_open_unit
            , appended_qty_open_unit

            , recommend_quantity
            , appended_quantity
            , org_order_qty
            , real_order_qty
            , received_qty_until_bizdate

            , is_processed

            , dff_open_unit
            , dff_base_unit
            , case when appended_quantity > 0 then 1 else 0 end as is_open -- 是否补货
            , case when appended_qty_open_unit = 1 and recommend_replenish_qty_open_unit = 0 then 1 
                    when dff_base_unit = 0 then 1 
                    else 0 end as is_accept -- 采纳
            , this_order_id
            , order_code
            , is_order_cancel

            , base_unit_code
            , base_unit_name
            , order_unit_code
            , order_unit_name
            , unit_molecule
            , unit_denominator
            , create_time
            , modify_time
            , order_open_date

    from compare_base 
)

select * from compare_res 
