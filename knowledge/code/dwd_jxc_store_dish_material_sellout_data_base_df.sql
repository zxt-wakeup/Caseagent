--@exclude_input=argo_2.dwd_jxc_scm_store_material_order_freq_hf
--@exclude_input=argo_2.src_scm_material_configuration_item_df
--@exclude_output=argo_2_dev.dwd_jxc_store_dish_material_sellout_data_base_df
--@exclude_input=argo_2.src_seal_stock_scm_inventory_day_di
--@exclude_input=udi.src_chain_scm_material_change_record_hi
--@exclude_input=argo_2.dwd_jxc_order_sale_stock_all_index_df
--@exclude_input=udi.src_chain_scm_material_change_record_hi_front
--@exclude_input=argo_2.dwd_stock_goods_inventory_snapshot_di
--@exclude_input=argo_2.dwd_jxc_scm_material_unit_base_df
--@exclude_input=udi.ods_chain_scm_material_change_record_df
--@exclude_input=argo_2.src_jxc_scm_material_group_relation_df
--@exclude_input=udi.ods_supc_gyl_t_hi_order_hh_df
--@exclude_input=udi.ods_supc_gyl_t_hi_order_item_hh_df
--@exclude_input=uds.ads_itm_sell_out_increase_di
--@exclude_input=cmdm.dim_itm_dish
--@exclude_input=argo_2.dwd_dish_status_df
--@exclude_input=argo_2.ads_algo_gyl_base_organization_day_df
--odps sql 
--********************************************************************--
--创建时间:2026-06-04
--创建者:数据团队
--所属主题：库存售罄分析
--功能说明：门店物料库存售罄明细
--加工逻辑：参数：${bizdate} 业务日 yyyymmdd；计算pos_store_id,material_code粒度的售罄字段
--影响说明：用于分析物料和替换物料组的售罄情况
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

-- 1. 门店基本信息
with 
store_base AS (
    SELECT DISTINCT
        customer_code,
        pos_store_id,
        store_code,
        store_name
        -- prov_name,
        -- city_name
    FROM argo_2.ads_algo_gyl_base_organization_day_df
    WHERE ds = CONCAT('${bizdate}', '11')
      AND customer_code IS NOT NULL
      AND pos_store_id IS NOT NULL
      AND store_code IS NOT NULL
)


-- 2. 菜品基本信息
-- 当日门店可售菜品对应货物底表
,dish_status AS (
    select distinct 
            dish_unicode
            ,pos_store_id 
            ,is_sale
            ,is_delete
    from argo_2.dwd_dish_status_df 
    WHERE   ds = '${bizdate}'
    AND dish_unicode <> '0000000000'
)

,dish_info AS (
    SELECT  pos_store_id
            ,dish_code
            ,dish_unicode  
            ,max(dish_name) as dish_name      
    FROM    cmdm.dim_itm_dish
    WHERE   ds = '${bizdate}'
    AND     dish_unicode IS NOT NULL
    AND     dish_code IS NOT NULL
    group by    pos_store_id
            ,dish_code
            ,dish_unicode  
)

,dish_base AS (
    SELECT  ds.pos_store_id
            ,di.dish_name 
            ,ds.dish_unicode
            ,di.dish_code
            ,CASE WHEN ds.is_sale = 'Y' and ds.is_delete='N' THEN 1 ELSE 0 END AS is_dish_sale      
    FROM    dish_status ds 
    INNER JOIN dish_info di  
    on ds.dish_unicode = di.dish_unicode 
    and ds.pos_store_id = di.pos_store_id 
)

-- 3. 门店-菜品缺货
--- 门店-菜品底表
,store_dish_base as (
    select 
        sb.customer_code
        ,sb.pos_store_id
        ,sb.store_code
        ,sb.store_name
        ,db.dish_name 
        ,db.dish_code
        ,db.dish_unicode 
        ,db.is_dish_sale
    from store_base sb 
    inner join dish_base db 
    on sb.pos_store_id = db.pos_store_id 
)


-- 门店-菜品售罄（售罄表分区 = bizdate）
,sellout_store_dish_raw AS (
    SELECT  data_time
            ,store_code
            ,store_name
            ,dish_name
            ,dish_code
            ,create_time
            ,cancle_time
            ,CAST(HOUR(create_time) AS BIGINT) AS sellout_hour
    FROM    uds.ads_itm_sell_out_increase_di
    WHERE   ds = '${bizdate}'
    AND     TO_CHAR(create_time, 'yyyymmddhh') >= CONCAT('${bizdate}','08')
    AND     TO_CHAR(create_time, 'yyyymmddhh') < CONCAT('${today}','08')    
    AND     buss_status_descr = '营业'
)

,sellout_store_dish as (
    SELECT  store_code
            ,dish_code
            ,count(distinct create_time) as dish_sellout_cnt
            ,max(dish_name) AS sellout_dish_name
            ,CONCAT_WS(',', COLLECT_LIST(sellout_hour_str)) AS sellout_hours
    FROM    (
            SELECT DISTINCT
                    store_code
                    ,dish_code
                    ,dish_name
                    ,create_time
                    ,CAST(sellout_hour AS STRING) AS sellout_hour_str
            FROM    sellout_store_dish_raw
            WHERE   dish_code IS NOT NULL
            AND     store_code IS NOT NULL 
            ) t
    GROUP BY store_code
             ,dish_code
)

,store_dish_sellout as (
    select  
            sdb.customer_code
            ,sdb.pos_store_id
            ,sdb.store_code
            ,sdb.store_name
            ,sdb.dish_name 
            ,sdb.dish_code
            ,sdb.dish_unicode 
            ,sdb.is_dish_sale

            ,nvl(ssd.dish_sellout_cnt,0) as dish_sellout_cnt
            ,ssd.sellout_dish_name
            ,ssd.sellout_hours
    from store_dish_base sdb  
    LEFT JOIN sellout_store_dish ssd  
    ON  sdb.store_code = ssd.store_code
    AND sdb.dish_code = ssd.dish_code 
)


-- 4. 门店-物料缺货
--- 门店物料底表
, store_material_raw as (
    select distinct 
            pos_store_id 
            ,material_code
    from argo_2.dwd_dish_status_df 
    WHERE   ds = '${bizdate}'
    AND dish_unicode <> '0000000000'
)

, store_material_base as (
    select  
            smr.pos_store_id 
            ,smr.material_code
    from store_material_raw smr
    INNER JOIN store_base sb 
    on smr.pos_store_id = sb.pos_store_id
)

--- 基本单位信息
, unit_base AS (
    SELECT distinct material_code
        , material_unit_code
        , material_base_unit_code
        , unit_molecule
        , unit_denominator 
    FROM argo_2.dwd_jxc_scm_material_unit_base_df
    WHERE ds = '${bizdate}'
)


-- #######################################################################
-- #######################################################################
-- 历史数据源切换

--------------------------------------------------------------------------
-- 情况一：过去8天以内数据

-- 期初库存（快照分区 bizdate08，store_code 非空；店料去重取 change_time 最新一条） 
,begin_stock_raw AS (
    SELECT  material_code
            ,surplus_available_stock
            ,available_stock
            ,change_time AS last_stock_change_time
            ,material_unit_code
            ,material_unit_name
            ,pos_store_id
            ,material_name
    FROM    (
                SELECT  material_code
                        ,surplus_available_stock
                        ,available_stock
                        ,change_time
                        ,material_unit_code
                        ,material_unit_name
                        ,pos_store_id
                        ,material_name
                        ,ROW_NUMBER() OVER (
                            PARTITION BY pos_store_id, material_code
                            ORDER BY change_time DESC
                        ) AS rn
                FROM    argo_2.dwd_stock_goods_inventory_snapshot_di --- 只有过去60天数据
                WHERE   ds = CONCAT('${bizdate}', '08')
                AND     pos_store_id IS NOT NULL
                AND NOT (material_code in (4064474,4065828,3729159) AND surplus_available_stock < -4000000) -- 6月15后脏数据过滤
            ) t
    WHERE   rn = 1
)

--应签未签订单(只有过去30天数据)
,deal_receive_order AS (
    SELECT 
        a.customer_code,
        b.sap_product_code,
        CAST(SUM(NVL(b.real_ship_num * c.unit_molecule / c.unit_denominator, 0)) AS DOUBLE) AS deal_receive_order_nums,
        d.pos_store_id
    FROM (
        SELECT  
            order_code,
            customer_code,
            TO_CHAR(create_time, 'yyyymmdd') AS order_data,
            receiver_time,
            delivery_date
        FROM udi.ods_supc_gyl_t_hi_order_hh_df   ---- 只有过去30天数据
        WHERE ds = '${bizdate}'
            AND hh = '11'
            AND order_status IN ('process') 
            AND TO_CHAR(delivery_date, 'yyyymmdd') < '${bizdate}'
    ) a
    INNER JOIN (
        SELECT  
            order_code,
            sap_product_code,
            NVL(real_ship_num, order_num) AS real_ship_num,
            unit_no          
        FROM udi.ods_supc_gyl_t_hi_order_item_hh_df 
        WHERE ds = '${bizdate}'
            AND hh = '23'
            AND item_status IN ('ready', 'delivery', 'init', 'receipt')
    ) b 
        ON a.order_code = b.order_code
    INNER JOIN unit_base c 
        ON b.sap_product_code = c.material_code 
        AND b.unit_no = c.material_unit_code
    LEFT JOIN store_base d
        ON a.customer_code = d.customer_code
    GROUP BY a.customer_code, b.sap_product_code, d.pos_store_id
)

,begin_stock AS (
    SELECT  material_code
            ,surplus_available_stock
            ,NVL(bsr.surplus_available_stock,0) + NVL(dro.deal_receive_order_nums,0) AS begin_available_stock
            ,NVL(dro.deal_receive_order_nums, 0) AS deal_receive_order_nums
            ,last_stock_change_time 
            ,material_unit_code
            ,material_unit_name
            ,bsr.pos_store_id
            ,material_name
    FROM    begin_stock_raw bsr
    LEFT JOIN deal_receive_order dro
    ON bsr.pos_store_id = dro.pos_store_id
    AND bsr.material_code = dro.sap_product_code
)

-- 销售出库（变更表分区 = bizdate）
,reduce_sale_raw AS (
    SELECT  shop_id
            ,material_code
            ,change_amount
            ,change_type
            ,material_unit_code
    FROM    (
                SELECT  shop_id
                        ,material_code
                        ,change_amount
                        ,change_type
                        ,material_unit_code
                        ,ROW_NUMBER() OVER (
                            PARTITION BY id
                            ORDER BY etl_time DESC
                                    ,update_time DESC
                                    ,create_time DESC
                        ) AS rn
                FROM    udi.ods_chain_scm_material_change_record_df --- 只有过去8天数据
                WHERE   ds = '${bizdate}'
                AND     change_type = 'REDUCE_SALE'
                AND     change_time >= DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), 8, 'hh')
                AND     change_time < DATEADD(TO_DATE('${today}', 'yyyymmdd'), 8, 'hh')
                AND NOT ('${bizdate}'>='20260615' and material_code in (4064474,4065828,3729159) AND change_amount < -4000000) -- 6月15后脏数据过滤
            ) t
    WHERE   rn = 1
)

-- ==============================================================
-- -- 情况二：过去8-30天以内数据
-- ,begin_stock_raw AS (
--     SELECT  material_code
--             ,surplus_available_stock
--             ,available_stock
--             ,change_time AS last_stock_change_time
--             ,material_unit_code
--             ,material_unit_name
--             ,pos_store_id
--             ,material_name
--     FROM    (
--                 SELECT  material_code
--                         ,surplus_available_stock
--                         ,available_stock
--                         ,change_time
--                         ,material_unit_code
--                         ,material_unit_name
--                         ,pos_store_id
--                         ,material_name
--                         ,ROW_NUMBER() OVER (
--                             PARTITION BY pos_store_id, material_code
--                             ORDER BY change_time DESC
--                         ) AS rn
--                 FROM    argo_2.dwd_stock_goods_inventory_snapshot_di --- 只有过去60天数据
--                 WHERE   ds = CONCAT('${bizdate}', '08')
--                 AND     pos_store_id IS NOT NULL
--                 AND NOT (material_code in (4064474,4065828,3729159) AND surplus_available_stock < -4000000) -- 6月15后脏数据过滤
--             ) t
--     WHERE   rn = 1
-- )


-- --应签未签订单(只有过去30天数据)
-- ,deal_receive_order AS (
--     SELECT 
--         a.customer_code,
--         b.sap_product_code,
--         CAST(SUM(NVL(b.real_ship_num * c.unit_molecule / c.unit_denominator, 0)) AS DOUBLE) AS deal_receive_order_nums,
--         d.pos_store_id
--     FROM (
--         SELECT  
--             order_code,
--             customer_code,
--             TO_CHAR(create_time, 'yyyymmdd') AS order_data,
--             receiver_time,
--             delivery_date
--         FROM udi.ods_supc_gyl_t_hi_order_hh_df   ---- 只有过去30天数据
--         WHERE ds = '${bizdate}'
--             AND hh = '11'
--             AND order_status IN ('process') 
--             AND TO_CHAR(delivery_date, 'yyyymmdd') < '${bizdate}'
--     ) a
--     INNER JOIN (
--         SELECT  
--             order_code,
--             sap_product_code,
--             NVL(real_ship_num, order_num) AS real_ship_num,
--             unit_no          
--         FROM udi.ods_supc_gyl_t_hi_order_item_hh_df 
--         WHERE ds = '${bizdate}'
--             AND hh = '23'
--             AND item_status IN ('ready', 'delivery', 'init', 'receipt')
--     ) b 
--         ON a.order_code = b.order_code
--     INNER JOIN unit_base c 
--         ON b.sap_product_code = c.material_code 
--         AND b.unit_no = c.material_unit_code
--     LEFT JOIN store_base d
--         ON a.customer_code = d.customer_code
--     GROUP BY a.customer_code, b.sap_product_code, d.pos_store_id
-- )

-- ,begin_stock AS (
--     SELECT  material_code
--             ,surplus_available_stock
--             ,NVL(bsr.surplus_available_stock,0) + NVL(dro.deal_receive_order_nums,0) AS begin_available_stock
--             ,NVL(dro.deal_receive_order_nums, 0) AS deal_receive_order_nums
--             ,last_stock_change_time 
--             ,material_unit_code
--             ,material_unit_name
--             ,bsr.pos_store_id
--             ,material_name
--     FROM    begin_stock_raw bsr
--     LEFT JOIN deal_receive_order dro
--     ON bsr.pos_store_id = dro.pos_store_id
--     AND bsr.material_code = dro.sap_product_code
-- )

-- ,reduce_sale_raw AS (
--     SELECT  shop_id
--             ,material_code
--             ,change_amount
--             ,change_type
--             ,material_unit_code
--     FROM    (
--                 SELECT  shop_id
--                         ,material_code
--                         ,change_amount
--                         ,change_type
--                         ,material_unit_code
--                         ,ROW_NUMBER() OVER (
--                             PARTITION BY id
--                             ORDER BY etl_time DESC
--                                     ,update_time DESC
--                                     ,create_time DESC
--                         ) AS rn
--                 -- FROM    udi.ods_chain_scm_material_change_record_df
--                 FROM    udi.src_chain_scm_material_change_record_hi_front
--                 WHERE   hs <= concat('${today}','08') --- 最远到2026-01-22
--                 AND     hs >= concat('${bizdate}','08') --- 最远到2026-01-21
--                 AND     change_type = 'REDUCE_SALE'
--                 AND     change_time >= DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), 8, 'hh')
--                 AND     change_time < DATEADD(TO_DATE('${today}', 'yyyymmdd'), 8, 'hh')
--                 AND NOT ('${bizdate}'>='20260615' and material_code in (4064474,4065828,3729159) AND change_amount < -4000000) -- 6月15后脏数据过滤
--             ) t
--     WHERE   rn = 1
-- )
-----------------------------------------------------------------
-- -- 情况三：过去30-60天以内数据（需要补齐应签未签）：
-- ,begin_stock_raw AS (
--     SELECT  material_code
--             ,surplus_available_stock
--             ,available_stock
--             ,change_time AS last_stock_change_time
--             ,material_unit_code
--             ,material_unit_name
--             ,pos_store_id
--             ,material_name
--     FROM    (
--                 SELECT  material_code
--                         ,surplus_available_stock
--                         ,available_stock
--                         ,change_time
--                         ,material_unit_code
--                         ,material_unit_name
--                         ,pos_store_id
--                         ,material_name
--                         ,ROW_NUMBER() OVER (
--                             PARTITION BY pos_store_id, material_code
--                             ORDER BY change_time DESC
--                         ) AS rn
--                 FROM    argo_2.dwd_stock_goods_inventory_snapshot_di --- 只有过去60天数据
--                 WHERE   ds = CONCAT('${bizdate}', '08')
--                 AND     pos_store_id IS NOT NULL
--             ) t
--     WHERE   rn = 1
-- )

-- ,begin_stock_all_index AS (
--     select material_code
--             , inventory
--             , shop_id as pos_store_id 
--     from argo_2.dwd_jxc_order_sale_stock_all_index_df
--     where ds = ${bizdate}
-- )

-- ,begin_stock AS (
--     SELECT
--         bsr.material_code,
--         bsr.surplus_available_stock,
--         bsai.inventory as begin_available_stock_all_index, 
--         NVL(GREATEST(bsr.surplus_available_stock, NVL(bsai.inventory,0)),0) AS begin_available_stock,
--         0 AS deal_receive_order_nums,  -- 缺失数据补0
--         bsr.last_stock_change_time,
--         bsr.material_unit_code,
--         bsr.material_unit_name,
--         bsr.pos_store_id,
--         bsr.material_name
--     FROM begin_stock_raw bsr
--     LEFT JOIN begin_stock_all_index bsai
--         ON bsr.pos_store_id = bsai.pos_store_id
--        AND bsr.material_code = bsai.material_code
-- )


-- ,reduce_sale_raw AS (
--     SELECT  shop_id
--             ,material_code
--             ,change_amount
--             ,change_type
--             ,material_unit_code
--     FROM    (
--                 SELECT  shop_id
--                         ,material_code
--                         ,change_amount
--                         ,change_type
--                         ,material_unit_code
--                         ,ROW_NUMBER() OVER (
--                             PARTITION BY id
--                             ORDER BY etl_time DESC
--                                     ,update_time DESC
--                                     ,create_time DESC
--                         ) AS rn
--                 -- FROM    udi.ods_chain_scm_material_change_record_df
--                 FROM    udi.src_chain_scm_material_change_record_hi_front
--                 WHERE   hs <= concat('${today}','08') --- 最远到2026-01-22
--                 AND     hs >= concat('${bizdate}','08') --- 最远到2026-01-21
--                 AND     change_type = 'REDUCE_SALE'
--                 AND     change_time >= DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), 8, 'hh')
--                 AND     change_time < DATEADD(TO_DATE('${today}', 'yyyymmdd'), 8, 'hh')
--             ) t
--     WHERE   rn = 1
-- )

--------------------------------------------------------------------------
-- -- 情况四：过去60天前的数据
-- ,table1 as (
--     SELECT
--         shop_id,
--         shop_code,
--         material_code,
--         material_name,
--         material_unit,
--         material_unit_code,
--         change_time,
--         surplus_available_stock,
--         refund_lock_inventory,
--         seal_order_lock_inventory,
--         ROW_NUMBER() OVER (PARTITION BY shop_id,material_code ORDER BY id DESC) AS rn
--     FROM udi.src_chain_scm_material_change_record_hi
--     WHERE ds = TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -1, 'dd'), 'yyyymmdd')
--         and   -- 等于业务日期，其实是最新数据
--         create_time< TO_DATE(concat('${bizdate}','08'), 'yyyymmddhh')  -- 必须小于小时快照
--         ORDER BY id DESC 
-- )
-- ,
-- table2 as (
--     SELECT shop_code,shop_id,material_code,surplus_available_stock,refund_lock_inventory, 
--         seal_order_lock_inventory,change_time,material_unit_code,material_name,material_unit
--     from table1 
--     where rn=1
-- ),
-- table3 as (
--     select * 
--     from argo_2.src_seal_stock_scm_inventory_day_di 
--     WHERE ds=${bizdate}
-- )

-- ,inventory_snapshot as (
-- select shop_code,material_code,surplus_available_stock,
--     round((surplus_available_stock - nvl(seal_order_lock_inventory, 0) -nvl(refund_lock_inventory, 0)),3) as available_stock,
--     'change_recode' as source,change_time,material_unit_code,shop_id,material_name,material_unit 
-- from table2
-- union 
-- select shop_code,material_code,surplus_available_stock,available_stock,'inventory' as source,
--     update_time as change_time,material_unit_code,shop_id,  material_name,material_unit 
-- from table3 a 
-- WHERE not EXISTS (
--     SELECT 1 from table2 b where a.shop_id=b.shop_id and a.material_code=b.material_code
-- )
-- )

-- ,begin_stock_raw AS (
--     SELECT  material_code
--             ,surplus_available_stock
--             ,available_stock
--             ,change_time AS last_stock_change_time
--             ,material_unit_code
--             ,material_unit_name
--             ,pos_store_id
--             ,material_name
--     FROM    (
--                 SELECT  material_code
--                         ,surplus_available_stock
--                         ,available_stock
--                         ,change_time
--                         ,material_unit_code
--                         ,material_unit as material_unit_name
--                         ,shop_id as pos_store_id
--                         ,material_name
--                         ,ROW_NUMBER() OVER (
--                             PARTITION BY shop_id, material_code
--                             ORDER BY change_time DESC
--                         ) AS rn
--                 FROM    inventory_snapshot
--                 WHERE   shop_id IS NOT NULL
--             ) t
--     WHERE   rn = 1
-- )

-- ,begin_stock_all_index AS (
--     select material_code
--             , inventory
--             , shop_id as pos_store_id 
--     from argo_2.dwd_jxc_order_sale_stock_all_index_df
--     where ds = ${bizdate}
-- )


-- ,begin_stock AS (
--     SELECT
--         bsr.material_code,
--         bsr.surplus_available_stock,
--         bsai.inventory as begin_available_stock_all_index, 
--         NVL(GREATEST(bsr.surplus_available_stock, NVL(bsai.inventory,0)),0) AS begin_available_stock,
--         0 AS deal_receive_order_nums,  -- 缺失数据补0
--         bsr.last_stock_change_time,
--         bsr.material_unit_code,
--         bsr.material_unit_name,
--         bsr.pos_store_id,
--         bsr.material_name
--     FROM begin_stock_raw bsr
--     LEFT JOIN begin_stock_all_index bsai
--         ON bsr.pos_store_id = bsai.pos_store_id
--        AND bsr.material_code = bsai.material_code
-- )


-- ,reduce_sale_raw AS (
--     SELECT  shop_id
--             ,material_code
--             ,change_amount
--             ,change_type
--             ,material_unit_code
--     FROM    (
--                 SELECT  shop_id
--                         ,material_code
--                         ,change_amount
--                         ,change_type
--                         ,material_unit_code
--                         ,ROW_NUMBER() OVER (
--                             PARTITION BY id
--                             ORDER BY etl_time DESC
--                                     ,update_time DESC
--                                     ,create_time DESC
--                         ) AS rn
--                 -- FROM    udi.ods_chain_scm_material_change_record_df
--                 FROM    udi.src_chain_scm_material_change_record_hi_front
--                 WHERE   hs <= concat('${today}','08') --- 最远到2026-01-22
--                 AND     hs >= concat('${bizdate}','08') --- 最远到2026-01-21
--                 AND     change_type = 'REDUCE_SALE'
--                 AND     change_time >= DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), 8, 'hh')
--                 AND     change_time < DATEADD(TO_DATE('${today}', 'yyyymmdd'), 8, 'hh')
--             ) t
--     WHERE   rn = 1
-- )

-- #####################################################
-- #####################################################

-- 3. 计算门店-物料缺货

,reduce_sale AS (
    SELECT
        a.shop_id,
        a.material_code,
        -1 * SUM(a.change_amount * NVL(c.unit_molecule, 1) / NVL(c.unit_denominator, 1)) AS sales_amount
    FROM reduce_sale_raw a
    LEFT JOIN unit_base c
        ON a.material_code = c.material_code
       AND a.material_unit_code = c.material_unit_code
    GROUP BY
        a.shop_id,
        a.material_code
)

,store_material_sellout as (
    select 
        sdb.pos_store_id
        ,sdb.material_code
        ,bs.surplus_available_stock
        ,bs.begin_available_stock
        ,bs.deal_receive_order_nums
        ,bs.begin_available_stock - NVL(rs.sales_amount, 0) AS end_available_stock
        ,CASE WHEN bs.begin_available_stock - NVL(rs.sales_amount, 0) <= 0 THEN 1 ELSE 0 END AS material_sellout
        ,bs.last_stock_change_time
        ,bs.material_unit_code
        ,bs.material_unit_name
        ,bs.material_name
        ,rs.sales_amount
    from store_material_base sdb
    left join begin_stock bs
    on sdb.pos_store_id = bs.pos_store_id
    and sdb.material_code = bs.material_code
    left join reduce_sale rs 
    on sdb.pos_store_id = rs.shop_id
    and sdb.material_code = rs.material_code
)
-- 门店-物料可替换集缺货
,replace_material AS (
    SELECT
        material_code,
        material_group_id,
        max(material_name) as material_name
    FROM argo_2.src_jxc_scm_material_group_relation_df
    WHERE ds = CONCAT('${bizdate}', '11')
      AND dr = 'N'
      AND material_group_id IS NOT NULL
    GROUP BY material_code, material_group_id
)

--- 只统计物料组在门店有期初库存的物料
,replace_material_sellout_base AS (
    SELECT  
            a.pos_store_id
            ,a.material_code
            ,nvl(a.material_name,c.material_name) as material_name
            ,c.material_group_id
            ,nvl(c.material_group_id, a.material_code) as material_group_id_adj --- 没有material_group_id的，用material_code临时聚合
            ,NVL(a.surplus_available_stock, 0) as surplus_available_stock
            ,NVL(a.deal_receive_order_nums, 0) as deal_receive_order_nums
            ,NVL(a.begin_available_stock, 0) as begin_available_stock
            ,NVL(a.sales_amount, 0) as sales_amount
            ,NVL(a.end_available_stock, 0) as end_available_stock
            ,NVL(a.material_sellout, 0) as material_sellout
            ,last_stock_change_time
    FROM store_material_sellout a
    LEFT JOIN replace_material c
        ON a.material_code = c.material_code
    WHERE a.surplus_available_stock is not null 
)

,replace_material_sellout_adj AS (
    SELECT 
        pos_store_id
        ,material_code
        ,material_group_id
        ,material_group_id_adj
        ,CASE WHEN surplus_available_stock<0 THEN 0 ELSE surplus_available_stock END AS surplus_available_stock -- 负库存置0
        ,CASE WHEN deal_receive_order_nums<0 THEN 0 ELSE deal_receive_order_nums END AS deal_receive_order_nums
        ,CASE WHEN begin_available_stock<0 THEN 0 ELSE begin_available_stock END AS begin_available_stock -- 负库存置0
        ,CASE WHEN sales_amount<0 THEN 0 ELSE sales_amount END AS sales_amount 
        ,CASE WHEN end_available_stock<0 THEN 0 ELSE end_available_stock END AS end_available_stock -- 负库存置0
        ,material_sellout
    FROM replace_material_sellout_base   
)

,replace_material_sellout AS (
    SELECT 
        pos_store_id
        ,material_group_id
        ,material_group_id_adj
        ,SUM(surplus_available_stock) AS material_group_surplus_available_stock
        ,SUM(deal_receive_order_nums) AS material_group_deal_receive_order_nums
        ,SUM(begin_available_stock) AS material_group_begin_available_stock
        ,SUM(sales_amount) AS material_group_sales_amount
        ,SUM(begin_available_stock) - SUM(sales_amount) AS material_group_end_available_stock
        ,CASE WHEN SUM(begin_available_stock) - SUM(sales_amount) > 0 THEN 0 ELSE 1 END AS material_group_sellout
        ,SUM(material_sellout) AS material_group_sellout_cnt
        ,count(DISTINCT material_code) as material_group_material_cnt
    FROM replace_material_sellout_adj
    GROUP BY pos_store_id, material_group_id, material_group_id_adj
)

,store_material_sellout_final as (
    select 
        rmsb.pos_store_id
        ,rmsb.material_code
        ,rmsb.material_name
        ,rmsb.surplus_available_stock
        ,rmsb.deal_receive_order_nums
        ,rmsb.begin_available_stock
        ,rmsb.sales_amount
        ,rmsb.end_available_stock
        ,rmsb.material_sellout
        ,rmsb.last_stock_change_time
        
        ,rmsb.material_group_id
        ,rmsb.material_group_id_adj
        ,rms.material_group_surplus_available_stock
        ,rms.material_group_deal_receive_order_nums
        ,rms.material_group_begin_available_stock
        ,rms.material_group_sales_amount
        ,rms.material_group_end_available_stock
        ,rms.material_group_sellout
        ,rms.material_group_sellout_cnt
        ,rms.material_group_material_cnt

    from replace_material_sellout_base rmsb 
    left join replace_material_sellout rms 
    on rmsb.pos_store_id = rms.pos_store_id
    and rmsb.material_group_id_adj = rms.material_group_id_adj
) 

-- #####################
-- 智能开货
,shop_material_cover as (
    SELECT  DISTINCT pos_store_id, material_code, 1 as is_cover
    from argo_2.dwd_jxc_scm_store_material_order_freq_hf
    where ds = CONCAT('${bizdate}', '11')
) 

,wastage_material as (
    SELECT  DISTINCT material_code, 1 AS wastage_material_flag
    FROM    argo_2.src_scm_material_configuration_item_df
    WHERE ds = CONCAT('${bizdate}', '11')
    AND     dr = 'N'
    AND     config_type = 'LABEL'
    AND     config_value = 'WASTAGE'
)

-- 最终结果表
,store_dish_material_raw AS (
    select distinct 
            dish_unicode
            ,pos_store_id 
            ,material_code
    from argo_2.dwd_dish_status_df 
    WHERE   ds = '${bizdate}'
    AND dish_unicode <> '0000000000'
)

,store_dish_material_base AS (
    select distinct 
            sdmr.dish_unicode
            ,sdmr.pos_store_id 
            ,sdmr.material_code
            ,nvl(smc.is_cover,0) as is_cover
            ,nvl(wm.wastage_material_flag,0) as wastage_material_flag
    from store_dish_material_raw sdmr 
    inner join store_base sb
    on sdmr.pos_store_id = sb.pos_store_id
    left join shop_material_cover smc 
    on sdmr.pos_store_id = smc.pos_store_id
    and sdmr.material_code = smc.material_code
    left join wastage_material wm 
    on sdmr.material_code = wm.material_code
)

,result_table AS (
    SELECT  sds.customer_code
            ,sdmb.pos_store_id
            ,sds.store_code
            ,sds.store_name
            ,sds.dish_name 
            ,sds.dish_code
            ,sdmb.dish_unicode 
            ,sds.is_dish_sale

            ,sds.dish_sellout_cnt
            ,sds.sellout_dish_name
            ,sds.sellout_hours

            ,sdmb.material_code
            ,smsf.material_name
            ,smsf.surplus_available_stock
            ,smsf.deal_receive_order_nums
            ,smsf.begin_available_stock
            ,smsf.sales_amount
            ,smsf.end_available_stock
            ,smsf.material_sellout
            ,smsf.last_stock_change_time
            
            ,smsf.material_group_id
            ,smsf.material_group_surplus_available_stock
            ,smsf.material_group_deal_receive_order_nums
            ,smsf.material_group_begin_available_stock
            ,smsf.material_group_sales_amount
            ,smsf.material_group_end_available_stock
            ,smsf.material_group_sellout
            ,smsf.material_group_sellout_cnt
            ,smsf.material_group_material_cnt

            ,sdmb.is_cover
            ,sdmb.wastage_material_flag

    FROM store_dish_material_base sdmb  
    LEFT JOIN store_dish_sellout sds 
        ON sdmb.pos_store_id = sds.pos_store_id
        AND sdmb.dish_unicode = sds.dish_unicode
    LEFT JOIN store_material_sellout_final smsf  
        ON sdmb.pos_store_id = smsf.pos_store_id
        AND sdmb.material_code = smsf.material_code
)

,result_table_dedup AS (
    SELECT  customer_code
            ,pos_store_id
            ,store_code
            ,store_name
            ,dish_name
            ,dish_code
            ,dish_unicode
            ,is_dish_sale
            ,dish_sellout_cnt
            ,sellout_dish_name
            ,sellout_hours
            ,material_code
            ,material_name
            ,surplus_available_stock
            ,deal_receive_order_nums
            ,begin_available_stock
            ,sales_amount
            ,end_available_stock
            ,material_sellout
            ,last_stock_change_time
            ,material_group_id
            ,material_group_surplus_available_stock
            ,material_group_deal_receive_order_nums
            ,material_group_begin_available_stock
            ,material_group_sales_amount
            ,material_group_end_available_stock
            ,material_group_sellout
            ,material_group_sellout_cnt
            ,material_group_material_cnt
            ,is_cover
            ,wastage_material_flag
    FROM    (
                SELECT  a.*
                        ,ROW_NUMBER() OVER (
                            PARTITION BY pos_store_id
                                         ,dish_unicode
                                         ,material_code
                            ORDER BY NVL(is_dish_sale, 0) DESC
                                    ,NVL(dish_sellout_cnt, 0) DESC
                                    ,NVL(material_sellout, 0) DESC
                                    ,last_stock_change_time DESC
                                    ,dish_code
                        ) AS rn
                FROM    result_table a
            ) t
    WHERE   rn = 1
)

INSERT OVERWRITE TABLE argo_2_dev.dwd_jxc_store_dish_material_sellout_data_base_df PARTITION(ds='${bizdate}')
SELECT * FROM result_table_dedup
;


-- CREATE TABLE IF NOT EXISTS argo_2_dev.dwd_jxc_store_dish_material_sellout_data_base_df (
--     customer_code                                  STRING   COMMENT '客户编码',
--     pos_store_id                                   STRING   COMMENT 'POS门店ID',
--     store_code                                     STRING   COMMENT '门店编码',
--     store_name                                     STRING   COMMENT '门店名称',
--     dish_name                                      STRING   COMMENT '菜品名称',
--     dish_code                                      STRING   COMMENT '菜品编码',
--     dish_unicode                                   STRING   COMMENT '菜品短码',
--     is_dish_sale                                   BIGINT   COMMENT '菜品是否可售',
--     dish_sellout_cnt                               BIGINT   COMMENT '菜品沽清次数',
--     sellout_dish_name                              STRING   COMMENT '沽清菜品名称',
--     sellout_hours                                  STRING   COMMENT '沽清小时集合',
--     material_code                                  STRING   COMMENT '物料编码',
--     material_name                                  STRING   COMMENT '物料名称',
--     surplus_available_stock                        DOUBLE   COMMENT '剩余可用库存',
--     deal_receive_order_nums                        DOUBLE   COMMENT '应签未签数量',
--     begin_available_stock                          DOUBLE   COMMENT '期初可用库存',
--     sales_amount                                   DOUBLE   COMMENT '销售出库数量',
--     end_available_stock                            DOUBLE   COMMENT '期末可用库存',
--     material_sellout                               BIGINT   COMMENT '物料是否缺货',
--     last_stock_change_time                         DATETIME COMMENT '最近库存变更时间',
--     material_group_id                              STRING   COMMENT '替换物料组ID',
--     material_group_surplus_available_stock         DOUBLE   COMMENT '替换物料组剩余可用库存',
--     material_group_deal_receive_order_nums         DOUBLE   COMMENT '替换物料组应签未签数量',
--     material_group_begin_available_stock           DOUBLE   COMMENT '替换物料组期初可用库存',
--     material_group_sales_amount                    DOUBLE   COMMENT '替换物料组销售出库数量',
--     material_group_end_available_stock             DOUBLE   COMMENT '替换物料组期末可用库存',
--     material_group_sellout                         BIGINT   COMMENT '替换物料组是否缺货',
--     material_group_sellout_cnt                     BIGINT   COMMENT '替换物料组缺货物料数',
--     material_group_material_cnt                    BIGINT   COMMENT '替换物料组物料数'
-- )
-- COMMENT '门店菜品物料售罄缺货明细底表'
-- PARTITIONED BY (
--     ds STRING COMMENT '业务日期yyyymmdd'
-- );




-- select pos_store_id, mid_store_flag, city_name 
--         , dish_code, dish_unicode, standard_name
--         , pay_quantity, pay_money, task_sales_quantity, task_sale_money
--         , ROW_NUMBER(group by pos_store_id, dish_code, dish_unicode, standard_name PARTITION BY dish_type_parent_name) as rn 
-- from argo_2_dev.dwd_jxc_store_dish_data_base_df 
-- where ds='${bizdate}'
-- and is_dish_sale = 1 





-- select a.pos_store_id
--     , a.material_code
--     , a.material_group_begin_available_stock as begin_available_stock_group
--     , begin_available_stock
-- from argo_2_dev.dwd_jxc_store_dish_material_sellout_data_base_df a -- 从2026-01-21有数
-- where material_code = 3029548 and pos_store_id = 'DF6F515A18000000910000000014000A'
-- and ds = '${bizdate}'


-- select * from argo_2_dev.dwd_jxc_store_dish_data_base_df  a
-- where ds = '${bizdate}'
-- and pos_store_id = '4C46DD61DFA7D4D8000163E32A49202A'

