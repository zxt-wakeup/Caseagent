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
    FROM argo_2_dev.src_scm_dimension_shop_material_approval_pull_back a
    LEFT JOIN (
        select material_approval_id
                , material_code
                , this_append_quantity
                , this_order_id
                , this_append_unit_code        
        FROM argo_2_dev.src_scm_dimension_shop_material_approval_order_df 
        WHERE ds BETWEEN TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -30, 'dd'), 'yyyymmdd') AND '${bizdate}'
    ) b 
        ON a.id = b.material_approval_id
       AND a.material_code = b.material_code
    WHERE a.ds BETWEEN TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -30, 'dd'), 'yyyymmdd') AND '${bizdate}'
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
    WHERE   SUBSTR(ds,1,8) BETWEEN  TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -30, 'dd'), 'yyyymmdd') and '${bizdate}'
    AND     SUBSTR(ds,9,2) = '19'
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

--- 过滤条件2:门店bizdate最近30日有订货
,earliest_date AS (
    SELECT TO_CHAR(DATEADD(TO_DATE(MIN(ds), 'yyyymmdd'),1,'dd'),'yyyymmdd') AS min_ds 
    FROM udi.ods_supc_gyl_t_hi_order_item_hh_df
)

,shop_order_base_raw AS (
    SELECT 
        b.customer_code,
        b.create_time,
        a.sap_product_code as material_code,
        b.order_code,
        b.third_order_code,
        b.delivery_date,
        CASE WHEN a.item_status = 'cancel' or b.order_status = 'cancel' THEN 1 ELSE 0 END AS is_order_cancel,
        a.real_ship_num,
        a.unit_no
    FROM (
        SELECT order_code,
            sap_product_code,
            max(create_time) as create_time,
            max(item_status) as item_status,
            max(nvl(real_ship_num,order_num)) as real_ship_num,
            max(unit_no) as unit_no
        FROM udi.ods_supc_gyl_t_hi_order_item_hh_df
        WHERE ds = (SELECT GREATEST('${today}', min_ds) FROM earliest_date)
          AND hh = 9
        --   AND item_status <> 'cancel'
          and REPLACE(SUBSTR(create_time, 1, 10), '-', '') between TO_CHAR(DATEADD(TO_DATE('${today}', 'yyyymmdd'), -30, 'dd'), 'yyyymmdd') and '${bizdate}'
        GROUP BY order_code, sap_product_code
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
        --   AND order_status <> 'cancel'
          and REPLACE(SUBSTR(create_time, 1, 10), '-', '') between TO_CHAR(DATEADD(TO_DATE('${today}', 'yyyymmdd'), -30, 'dd'), 'yyyymmdd') and '${bizdate}'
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

,shop_order_base AS (
    SELECT
        b.pos_store_id,
        a.material_code,
        a.create_time,
        a.third_order_code,
        a.order_code ,
        a.delivery_date,
        a.is_order_cancel
        ,CAST(NVL(a.real_ship_num * c.unit_molecule / c.unit_denominator,0) AS DOUBLE) AS real_order
    FROM shop_order_base_raw a
    LEFT JOIN store_base b
    ON a.customer_code = b.customer_code
    LEFT JOIN unit_base c    
    ON a.material_code = c.material_code 
    AND     a.unit_no = c.material_unit_code
)

-- -- 收货单明细表：用于判断订单项是否已签收
-- ,receive_detail AS (
--     SELECT  r.open_bill_id
--             ,r.receiving_status
--             ,r.receive_time
--             ,r.material_id
--             ,r.line_no
--             ,r.open_bill_status
--             ,r.sku_id
--             ,r.consignment_order_item_status
--             ,r.submit_receive_time
--             ,r.ds
--             ,r.receive_num
--     FROM    udi.ods_chain_scm_receive_bill_detail_used_inventory_hf r -- 只保留最近5日分区，分区含2023年至今天结果
--     INNER JOIN receive_key k
--     ON      r.open_bill_id = k.order_code
--     AND     r.material_id = k.sap_product_code
--     AND     r.sku_id = k.gaia_product_code
--     AND     (NVL(r.line_no, '') = k.line_no_key OR NVL(r.line_no, '') = '')
--     WHERE   r.ds >= GREATEST((SELECT min_order_dt FROM last_order_range),TO_CHAR(DATEADD(TO_DATE('${today}', 'yyyymmdd'), -3, 'dd'), 'yyyymmdd'))
--     AND     r.ds <= GREATEST((SELECT max_order_dt FROM last_order_range),TO_CHAR(DATEADD(TO_DATE('${today}', 'yyyymmdd'), -3, 'dd'), 'yyyymmdd'))
--     AND     r.hh = 23
--     AND     ((REPLACE(SUBSTR(r.receive_time, 1, 10), '-', '') >= (SELECT min_order_dt FROM last_order_range)
--                 AND REPLACE(SUBSTR(r.receive_time, 1, 10), '-', '') <= '${bizdate}')
--             OR r.receive_time IS NULL)
--     AND     ((NVL(r.open_bill_status, '') NOT IN ('cancel', 'reject')
--             AND NVL(r.consignment_order_item_status, '') NOT IN ('CANCEL'))
--             OR r.open_bill_id IS NULL)
-- )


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
            , d.real_order

            , b.is_processed

            , b.appended_quantity * unit_denominator / unit_molecule - a.recommend_replenish_quantity_algo as dff_open_unit
            , b.appended_quantity - a.recommend_replenish_quantity_algo * unit_molecule / unit_denominator as dff_base_unit

            , b.this_order_id
            , d.order_code
            , d.create_time as order_open_time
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
    left join shop_order_base d 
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
            , real_order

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
            , order_open_time

    from compare_base 
)

select count(*) from compare_res 
where recommend_quantity >0



-- select * from argo_2.dwd_jxc_store_material_data_base_df  
-- where ds = MAX_PT('argo_2.dwd_jxc_store_material_data_base_df')
