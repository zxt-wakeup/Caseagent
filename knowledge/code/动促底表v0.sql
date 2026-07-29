-- 1. 动促日-动促门店-物料
WITH store_org_raw AS (
    SELECT DISTINCT
        customer_code,
        pos_store_id,
        store_code,
        store_name,
        prov_name,
        city_name
    FROM argo_2.ads_algo_gyl_base_organization_day_df
    WHERE ds = CONCAT('${bizdate}', '11')
      AND customer_code IS NOT NULL
      AND pos_store_id IS NOT NULL
      AND store_code IS NOT NULL
)

-- 近30天的动促
,dish_sale_task_raw as (
    select busi_date
            ,store_code
            ,dish_id
            ,standard_name
            ,dish_code
            ,dish_unicode
            ,dish_price
            ,dish_type
            ,task_id
            ,task_price 
            ,task_receive_time
            ,task_name
            ,discount_price
            ,inventory
            ,sale_quantity as task_sales_quantity
            , nvl((dish_price - task_price) * sale_quantity,0) as task_sale_money
            -- ,ori_sale_money
            -- ,real_dish_quantity
            -- ,complete_quantity
            -- ,adjust_reason
            ,type
            ,ds
    from edw_prd.dwt_trd_dish_sale_task_shop_di
    where ds >= '${bizdate}'
    and busi_date >= '${bizdate}'
    and dr = 'N'
    -- and sale_quantity > 0 
    -- and store_code is not null  -- 没有store_code需要确认一下什么原因？
    -- and task_price is not null
)
-- select * from dish_sale_task_raw

-- 30天动促次数
,dish_sale_task_cnt as (
    select store_code, dish_unicode, sum(task_cnt) as task_cnt_30 from 
    (
        select  busi_date,
                store_code,
                dish_unicode,
                1 as task_cnt
        from dish_sale_task_raw
        group by busi_date,store_code,dish_unicode
    )   
    group by store_code,dish_unicode
)

-- ,order_task AS 
-- (
--     SELECT  min(task_start_time), 
--             store_code,
--             TO_CHAR(task_start_time,'yyyymmdd') = task_start

--     FROM    edw_prd.dwd_trd_order_task_di
--     WHERE   ds >= TO_CHAR(DATE_SUB(TO_DATE('${today}','yyyymmdd'),7),'yyyymmdd')
--     AND     TO_CHAR(task_start_time,'yyyymmdd') = '${bizdate}'
--     GROUP BY store_code
--              ,dish_code
--              ,TO_CHAR(task_start_time,'yyyymmdd')
-- )

-- 今天的动促
,dish_sale_task_today as (
    select *
    from dish_sale_task_raw
    where busi_date = '${bizdate}'
    and ds = '${bizdate}'
)

,dish_sale_task as (
    select  busi_date
            ,store_code
            -- ,max(store_name) as store_name
            ,dish_code
            ,dish_unicode
            ,CONCAT_WS(',', COLLECT_SET(standard_name)) AS standard_name
            , sum(nvl(task_sales_quantity,0)) as task_sales_quantity
            , sum(nvl(task_sale_money,0)) as task_sale_money
    from dish_sale_task_today
    group by busi_date
            ,store_code
            ,dish_code
            ,dish_unicode
)

-- 菜品转物料
,dish_status AS (
    select distinct 
            dish_unicode
            , a.pos_store_id 
            , b.store_name
            , CASE WHEN is_sale = 'Y' and is_delete='N' THEN 1 ELSE 0 END AS is_dish_sale  
            , material_code
            , a.store_code 
            , b.customer_code
    from    argo_2.dwd_dish_status_df a
    left join store_org_raw b 
    on        a.store_code = b.store_code
    and       a.pos_store_id = b.pos_store_id 
    WHERE     ds = '${bizdate}'
    AND       dish_unicode <> '0000000000'
)

-- 门店-物料可替换集缺货
,replace_material AS (
    SELECT
        material_code,
        material_group_id,
        nvl(material_group_id, material_code) as material_group_id_adj, -- 无可替换集，用自身代替
        max(conversion_scale) as conversion_scale
    FROM argo_2.src_jxc_scm_material_group_relation_df
    WHERE ds = CONCAT('${bizdate}', '11')
      AND dr = 'N'
    GROUP BY material_code, material_group_id, NVL(material_group_id, material_code)
)

,badcase AS (
    SELECT
        a.busi_date,
        b.customer_code,
        b.pos_store_id,
        a.store_code,
        max(b.store_name) as store_name,
        a.standard_name,
        a.dish_code,
        a.dish_unicode,
        -- b.is_dish_sale,
        b.material_code,
        c.material_group_id,
        nvl(c.material_group_id_adj, b.material_code) as material_group_id_adj, -- 无可替换集，用自身代替
        CAST(SUM(NVL(a.task_sales_quantity,0)) AS DOUBLE) AS task_sales_quantity,
        CAST(SUM(NVL(a.task_sale_money,0)) AS DOUBLE) AS task_sale_money
    FROM dish_sale_task a 
    LEFT JOIN dish_status b 
    ON a.dish_unicode = b.dish_unicode
    AND a.store_code = b.store_code
    LEFT JOIN replace_material c
    ON b.material_code = c.material_code
    GROUP BY
        a.busi_date,
        b.customer_code,
        b.pos_store_id,
        a.store_code,
        a.standard_name,
        a.dish_code,
        a.dish_unicode,
        b.material_code,
        c.material_group_id,
        nvl(c.material_group_id_adj, b.material_code)
)

-- 以物料集所有物料为基准，提取库存/推荐/销售数据
,badcase_key AS (
    SELECT DISTINCT
        a.pos_store_id,
        a.customer_code,
        a.material_group_id_adj,
        b.material_code
    FROM badcase a 
    left join replace_material b 
    on a.material_group_id_adj = b.material_group_id_adj
    WHERE b.material_code IS NOT NULL
)

-- 单位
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

-- 2.期初库存
-- 期初库存（快照分区 bizdate08，store_code 非空；店料去重取 change_time 最新一条） 
,begin_stock_raw AS (
    SELECT  material_code
            ,surplus_available_stock
            ,available_stock
            ,change_time AS last_stock_change_time
            ,material_unit_code
            ,material_unit_name
            ,pos_store_id
            -- ,material_name
            ,material_group_id_adj
    FROM    (
                SELECT  a.material_code
                        ,nvl(a.surplus_available_stock * c.unit_molecule / c.unit_denominator, a.available_stock) as surplus_available_stock
                        ,nvl(a.available_stock * c.unit_molecule / c.unit_denominator, a.available_stock) as available_stock
                        ,change_time
                        ,a.material_unit_code
                        ,a.material_unit_name
                        ,a.pos_store_id
                        -- ,material_name
                        ,material_group_id_adj
                        ,ROW_NUMBER() OVER (
                            PARTITION BY a.pos_store_id, a.material_code
                            ORDER BY a.change_time DESC
                        ) AS rn
                FROM    argo_2.dwd_stock_goods_inventory_snapshot_di a --- 只有过去60天数据
                INNER JOIN badcase_key b
                ON      a.pos_store_id = b.pos_store_id
                AND     a.material_code = b.material_code
                LEFT JOIN unit_base c 
                ON      a.material_code = c.material_code 
                AND     a.material_unit_code = c.material_unit_code 
                WHERE   ds = CONCAT('${bizdate}', '08') -- 动促当日早8库存
                AND NOT (a.material_code in (4064474,4065828,3729159) AND surplus_available_stock < -4000000) -- 6月15后脏数据过滤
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
        FROM udi.ods_supc_gyl_t_hi_order_hh_df   ---- 只有过去30个分区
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
    LEFT JOIN store_org_raw d
        ON a.customer_code = d.customer_code
    GROUP BY a.customer_code, b.sap_product_code, d.pos_store_id
)

,begin_stock AS (
    SELECT  material_code
            ,material_group_id_adj
            ,surplus_available_stock
            ,NVL(bsr.surplus_available_stock,0) + NVL(dro.deal_receive_order_nums,0) AS begin_available_stock
            ,NVL(dro.deal_receive_order_nums, 0) AS deal_receive_order_nums
            ,last_stock_change_time 
            ,material_unit_code
            ,material_unit_name
            ,bsr.pos_store_id
            -- ,material_name
    FROM    begin_stock_raw bsr
    LEFT JOIN deal_receive_order dro
    ON bsr.pos_store_id = dro.pos_store_id
    AND bsr.material_code = dro.sap_product_code
)

-- 可替换物料集期初库存
,begin_stock_group AS (
    SELECT  pos_store_id
            ,material_group_id_adj
            ,sum(nvl(surplus_available_stock,0)) as surplus_available_stock_group
            ,sum(NVL(begin_available_stock,0)) as begin_available_stock_group
            ,sum(NVL(deal_receive_order_nums,0)) as deal_receive_order_nums
            ,max(last_stock_change_time) as last_stock_change_time_max
    FROM    begin_stock bsr
    GROUP BY pos_store_id, material_group_id_adj
)

-- 3. 销售出库(是否滞销库存：正常库存、滞销库存)
-- 滞销库存：近30天无消耗库存
,stock_change_raw AS (
    SELECT  shop_id
            ,material_code
            ,change_amount
            ,change_type
            ,material_unit_code
            ,material_group_id_adj
            ,busi_date
    FROM    (
                SELECT  a.shop_id
                        ,a.material_code
                        ,a.change_amount
                        ,a.change_type
                        ,a.material_unit_code
                        ,b.material_group_id_adj
                        ,a.busi_date
                        ,ROW_NUMBER() OVER (
                            PARTITION BY id
                            ORDER BY etl_time DESC
                                    ,update_time DESC
                                    ,create_time DESC
                        ) AS rn
                FROM    udi.ods_chain_scm_material_change_record_df a 
                INNER JOIN badcase_key b
                ON      a.shop_id = b.pos_store_id
                AND     a.material_code = b.material_code
                WHERE   a.ds = '${bizdate}'
                AND     change_type IN ('REDUCE_SALE', 'ADD_ORDER_GOODS')
                AND     change_time >= DATEADD(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -30, 'dd'), 8, 'hh')
                AND     change_time < DATEADD(TO_DATE('${today}', 'yyyymmdd'), 8, 'hh')
                AND NOT ('${bizdate}'>='20260615' and a.material_code in (4064474,4065828,3729159) AND change_amount < -4000000) -- 6月15后脏数据过滤
            ) t
    WHERE   rn = 1
)

-- 2. pivot + 单位换算，每行 = 一个(shop_id, material_code, busi_date)
,stock_change_pivot AS (
    SELECT  a.shop_id
            ,a.material_code
            ,a.material_group_id_adj
            ,a.busi_date
            ,CASE WHEN a.change_type = 'REDUCE_SALE' 
                  THEN NVL(a.change_amount * c.unit_molecule / c.unit_denominator, 0) 
                  ELSE 0 END AS reduce_sale_amount
            ,CASE WHEN a.change_type = 'ADD_ORDER_GOODS' 
                  THEN NVL(a.change_amount * c.unit_molecule / c.unit_denominator, 0) 
                  ELSE 0 END AS add_order_amount
    FROM    stock_change_raw a
    LEFT JOIN unit_base c 
    ON      a.material_code = c.material_code 
    AND     a.material_unit_code = c.material_unit_code
)

,stock_change_30 AS (
    SELECT  shop_id
            ,material_code
            ,MAX(material_group_id_adj) AS material_group_id_adj
            ,SUM(reduce_sale_amount)     AS reduce_sale_amount_30
            ,SUM(reduce_sale_amount) / 30 AS reduce_sale_avg_30
            ,SUM(add_order_amount)       AS add_order_amount_30
            ,SUM(add_order_amount) / 30  AS add_order_avg_30
    FROM    stock_change_pivot
    WHERE   busi_date >= DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -30, 'dd')
    GROUP BY shop_id, material_code
)

,stock_change_7 AS (
    SELECT  shop_id
            ,material_code
            ,MAX(material_group_id_adj) AS material_group_id_adj
            ,SUM(reduce_sale_amount)    AS reduce_sale_amount_7
            ,SUM(reduce_sale_amount) / 7 AS reduce_sale_avg_7
            ,SUM(add_order_amount)      AS add_order_amount_7
            ,SUM(add_order_amount) / 7  AS add_order_avg_7
    FROM    stock_change_pivot
    WHERE   busi_date >= DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -7, 'dd')
    GROUP BY shop_id, material_code
)

-- 可替换物料集库存流水
,stock_change_30_group AS (
    SELECT  shop_id
            ,material_group_id_adj
            ,SUM(reduce_sale_amount_30) AS reduce_sale_amount_30_group
            ,SUM(reduce_sale_avg_30)    AS reduce_sale_avg_30_group
            ,SUM(add_order_amount_30)   AS add_order_amount_30_group
            ,SUM(add_order_avg_30)      AS add_order_avg_30_group
    FROM    stock_change_30
    GROUP BY shop_id, material_group_id_adj
)

,stock_change_7_group AS (
    SELECT  shop_id
            ,material_group_id_adj
            ,SUM(reduce_sale_amount_7) AS reduce_sale_amount_7_group
            ,SUM(reduce_sale_avg_7)    AS reduce_sale_avg_7_group
            ,SUM(add_order_amount_7)   AS add_order_amount_7_group
            ,SUM(add_order_avg_7)      AS add_order_avg_7_group
    FROM    stock_change_7
    GROUP BY shop_id, material_group_id_adj
)

-- 5. 最近到货、到货量
,order_history AS (
    SELECT  order_code
            ,customer_code
            ,order_date
            ,delivery_date
            ,real_ship_num
            ,material_code
            ,material_group_id_adj
            ,unit_no
            ,ds
    FROM (
        SELECT  a.order_code
                ,a.customer_code
                ,REPLACE(SUBSTR(a.create_time, 1, 10), '-', '') AS order_date
                ,a.recent_delivery_date AS delivery_date
                ,a.recent_ship_num AS real_ship_num
                ,a.material_code
                ,b.material_group_id_adj
                -- ,0 AS is_order_cancel
                ,a.unit_no
                ,a.ds
                ,ROW_NUMBER() OVER (
                    PARTITION BY a.order_code,
                                 a.customer_code,
                                 REPLACE(SUBSTR(a.create_time, 1, 10), '-', ''),
                                 a.material_code
                    ORDER BY a.ds DESC
                ) AS rn
        FROM    alg_prd.ads_algo_recent_delivery_df a -- 最早有2025-03-17数据
        INNER JOIN badcase_key b
        ON      a.customer_code = b.customer_code
        AND     a.material_code = b.material_code 
        WHERE   SUBSTR(a.ds,1,8) BETWEEN TO_CHAR(TO_DATE(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -7, 'dd')),'yyyymmdd') AND '${bizdate}'
        AND     SUBSTR(a.ds,9,2) = '14'
        AND     REPLACE(SUBSTR(a.create_time, 1, 10), '-', '') < '${bizdate}'
        AND     REPLACE(SUBSTR(a.create_time, 1, 10), '-', '') >= TO_CHAR(TO_DATE(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -30, 'dd')),'yyyymmdd')
        AND     REPLACE(SUBSTR(a.recent_delivery_date, 1, 10), '-', '') BETWEEN TO_CHAR(TO_DATE(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -30, 'dd')),'yyyymmdd') AND '${bizdate}'
    ) t
    WHERE rn = 1
)

-- 最近30天到货订单数、到货量
,order_history_cnt AS (
    SELECT  customer_code
            ,material_code
            ,material_group_id_adj
            ,COUNT(DISTINCT order_code) AS order_cnt_30
            ,sum(real_ship_num) AS real_ship_num_30
    FROM    order_history
    GROUP BY customer_code
            ,material_code
            ,material_group_id_adj
)

-- 最近7天到货订单数、到货量
,order_history_cnt_7 AS (
    SELECT  customer_code
            ,material_code
            ,material_group_id_adj
            ,COUNT(DISTINCT order_code) AS order_cnt_7
            ,sum(real_ship_num) AS real_ship_num_7
    FROM    order_history
    where   order_date >= TO_CHAR(TO_DATE(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -7, 'dd')),'yyyymmdd')
    GROUP BY customer_code
            ,material_code
            ,material_group_id_adj
)

-- 最近30天物料组订单数、到货量
,order_history_replace_30 AS (
    SELECT  customer_code
            ,material_group_id_adj
            ,sum(order_cnt_30) AS order_cnt_30_group
            ,sum(real_ship_num_30) AS real_ship_num_30_group
    FROM    order_history_cnt
    GROUP BY customer_code
            ,material_group_id_adj
)

-- 最近7天物料组订单数、到货量
,order_history_replace_7 AS (
    SELECT  customer_code
            ,material_group_id_adj
            ,sum(order_cnt_7) AS order_cnt_7_group
            ,sum(real_ship_num_7) AS real_ship_num_7_group
    FROM    order_history_cnt_7
    GROUP BY customer_code
            ,material_group_id_adj
)

,order_history_replace AS (
    SELECT  a.customer_code
            ,a.material_group_id_adj
            ,order_cnt_7_group
            ,real_ship_num_7_group
            ,order_cnt_30_group
            ,real_ship_num_30_group
    FROM    order_history_replace_30 a
    left join order_history_replace_7 b
    on      a.customer_code = b.customer_code
    and     a.material_group_id_adj = b.material_group_id_adj
)

,recent_order AS (
    SELECT  t.order_code
            ,t.customer_code
            ,t.order_date
            ,t.delivery_date
            ,t.real_ship_num
            -- ,t.is_order_cancel
            ,t.material_code
            ,t.material_group_id_adj
            ,t.unit_no AS order_unit_no
            ,t.ds AS recent_order_date
            ,c.order_cnt_30
            ,c.real_ship_num_30
    FROM    (
                SELECT  a.*
                        ,ROW_NUMBER() OVER (
                            PARTITION BY a.customer_code, a.material_code
                            ORDER BY a.delivery_date DESC, a.order_date DESC, a.ds DESC
                        ) AS rn
                FROM    order_history a
            ) t
    LEFT JOIN order_history_cnt c
    ON      t.customer_code = c.customer_code
    AND     t.material_code = c.material_code
    AND     t.material_group_id_adj = c.material_group_id_adj
    WHERE   t.rn = 1
)

-- 5. 算法最近一次推荐日、推荐量
,recommend_order AS (
    SELECT  DISTINCT
            SUBSTR(a.ds,1,8) AS ds
            ,a.store_code
            ,a.shop_id
            ,a.material_code
            ,b.material_group_id_adj
            ,a.recommendnum
            ,a.forecast
            ,a.forecast_after_tomorrow
            ,NVL(a.leading_time,1) AS leading_time
            ,TO_CHAR(DATEADD(TO_DATE(SUBSTR(a.ds,1,8),'yyyymmdd'), CAST(NVL(a.leading_time,1) AS INT) + 1, 'dd'), 'yyyymmdd') AS sale_start_dt
            ,TO_CHAR(DATEADD(TO_DATE(SUBSTR(a.ds,1,8),'yyyymmdd'), CAST(NVL(a.leading_time,1) AS INT) + CAST(NVL(a.day_diff,1) AS INT), 'dd'), 'yyyymmdd') AS sale_end_dt
            ,a.surplus_available_stock
            ,a.theory_stock
            ,a.trans_inventory_today
            ,a.trans_inventory_all_real
            ,a.open_num_low
            ,a.open_num_high
            ,IF(a.is_distribute = '是', 1, 0) AS is_distribute_flag
            ,IF(a.is_open_gyl = '是', 1, 0) AS open_gyl_flag
            ,IF(a.wastage = '是', 1, 0) AS wastage_material_flag
            ,NVL(a.day_diff, '1') AS day_diff
            ,IF(NVL(a.day_diff, '1') = '1', 1, 0) AS daily_material_flag
            ,IF(a.status = 0 OR a.status = 3, 1, 0) AS is_status
            -- ,1 AS is_recommend
    FROM    argo_2.ads_algo_material_recommend_check_df a  -- 从2025-11-20有数
    INNER JOIN badcase_key b
    ON      a.shop_id = b.pos_store_id
    AND     a.material_code = b.material_code
    WHERE   SUBSTR(a.ds,1,8) >= TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-30,'dd'),'yyyymmdd')
    AND     SUBSTR(a.ds,1,8) <= '${bizdate}'
    AND     SUBSTR(a.ds,9,2) = '11'
    AND     a.is_order_day = '是'
)

,recommendnum_30_material AS (
    SELECT  shop_id
            ,material_code
            ,material_group_id_adj
            ,sum(recommendnum) AS recommendnum_30
            ,count(distinct ds) AS recommend_cnt_30
    FROM    recommend_order
    GROUP BY shop_id, material_code, material_group_id_adj
)

,recommendnum_30_replace AS (
    SELECT  shop_id
            ,material_group_id_adj
            ,sum(recommendnum) AS recommendnum_30_group
            ,count(distinct ds) AS recommend_cnt_30_group
    FROM    recommend_order
    GROUP BY shop_id, material_group_id_adj
)

,recommend_30 as (
    select a.shop_id
            ,a.material_code
            ,a.material_group_id_adj
            ,recommendnum_30
            ,recommend_cnt_30
            ,b.recommendnum_30_group
            ,b.recommend_cnt_30_group
    from recommendnum_30_material a
    left join recommendnum_30_replace b
    on a.shop_id = b.shop_id
    and a.material_group_id_adj = b.material_group_id_adj
)


,recommendnum_7_material AS (
    SELECT  shop_id
            ,material_code
            ,material_group_id_adj
            ,sum(recommendnum) AS recommendnum_7
            ,count(distinct ds) AS recommend_cnt_7
    FROM    recommend_order
    where  ds >= TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-7,'dd'),'yyyymmdd')
    GROUP BY shop_id, material_code, material_group_id_adj
)

,recommendnum_7_replace AS (
    SELECT  shop_id
            ,material_group_id_adj
            ,sum(recommendnum) AS recommendnum_7_group
            ,count(distinct ds) AS recommend_cnt_7_group
    FROM    recommend_order
    where  ds >= TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-7,'dd'),'yyyymmdd')
    GROUP BY shop_id, material_group_id_adj
)

,recommend_7 as (
    select a.shop_id
            ,a.material_code
            ,a.material_group_id_adj
            ,recommendnum_7
            ,recommend_cnt_7
            ,b.recommendnum_7_group
            ,b.recommend_cnt_7_group
    from recommendnum_7_material a
    left join recommendnum_7_replace b
    on a.shop_id = b.shop_id
    and a.material_group_id_adj = b.material_group_id_adj
)

,recommend_history AS (
    SELECT  a.shop_id
            ,a.material_code
            ,a.material_group_id_adj
            ,b.recommendnum_7
            ,b.recommend_cnt_7
            ,b.recommendnum_7_group
            ,b.recommend_cnt_7_group
            ,a.recommendnum_30
            ,a.recommend_cnt_30
            ,a.recommendnum_30_group
            ,a.recommend_cnt_30_group
    FROM    recommend_30 a
    LEFT JOIN recommend_7 b
    ON      a.shop_id = b.shop_id
    AND     a.material_code = b.material_code
    AND     a.material_group_id_adj = b.material_group_id_adj
)

-- 最近一次推荐日、推荐量
,latest_recommend_order AS (
    SELECT  ds AS recommend_date
            ,store_code
            ,shop_id
            ,material_code
            ,material_group_id_adj
            ,recommendnum
            ,forecast
            ,forecast_after_tomorrow
            ,leading_time
            ,sale_start_dt
            ,sale_end_dt
            ,day_diff
            -- ,is_recommend
    FROM    (
                SELECT  a.*
                        ,ROW_NUMBER() OVER (
                            PARTITION BY shop_id, material_code
                            ORDER BY ds DESC
                        ) AS rn
                FROM    recommend_order a
                -- WHERE   sale_start_dt <= '${bizdate}' --- 开货对应本次bp
                -- AND     sale_end_dt >= '${bizdate}' --- 开货对应本次bp
            ) t
    WHERE   rn = 1
)

,last_order_recommend AS (
    SELECT  a.order_code
            -- ,a.customer_code
            ,b.pos_store_id
            -- ,b.store_code
            -- ,b.store_name
            -- ,b.prov_name
            -- ,b.city_name
            -- ,a.order_date
            ,a.material_code
            ,a.material_group_id_adj
            ,a.order_unit_no
            ,a.recent_order_date
            ,c.recommend_date
            ,a.delivery_date
            ,a.real_ship_num
            ,c.recommendnum
            ,c.forecast
            -- ,c.forecast_after_tomorrow
            -- ,c.leading_time
            ,c.sale_start_dt
            -- ,c.sale_end_dt
            ,c.day_diff
            -- ,c.is_recommend
            ,a.order_cnt_30 -- 一个月内的订货次数
            ,a.real_ship_num_30 -- 一个月内的订货总量
    FROM    recent_order a 
    inner join store_org_raw b
    on     a.customer_code = b.customer_code
    LEFT JOIN latest_recommend_order c 
    on      b.pos_store_id = c.shop_id
    AND     a.material_code = c.material_code
    AND     a.material_group_id_adj = c.material_group_id_adj
    AND     a.recent_order_date = c.recommend_date
)

-- 5. 基本信息
,dish_info AS (
    SELECT  pos_store_id
            -- ,dish_code
            ,max(store_name) as store_name
            ,dish_unicode  
            ,dish_type_parent_code
            ,dish_type_parent_name
            ,dish_type_children_code
            ,dish_type_children_name
            ,standard_name
            ,max(dish_name) as dish_name
            , CASE WHEN is_sale = 'Y' and is_delete='N' THEN 1 ELSE 0 END AS is_dish_sale         
    FROM    cmdm.dim_itm_dish
    WHERE   ds = '${bizdate}'
    -- AND     dish_unicode IS NOT NULL
    AND     dish_code IS NOT NULL
    group by    pos_store_id
            -- ,dish_code
            ,dish_unicode  
            ,dish_type_parent_code
            ,dish_type_parent_name
            ,dish_type_children_code
            ,dish_type_children_name
            ,standard_name
            ,is_sale
            ,is_delete
)

,dish_base_detail AS (
    SELECT  pos_store_id
            ,dish_unicode
            -- ,dish_code
            ,dish_name
            ,dish_type_parent_name
            ,dish_type_children_name
            ,standard_name
            ,is_dish_sale
    FROM    (
                SELECT  di.pos_store_id
                        ,di.dish_name
                        ,di.dish_unicode
                        -- ,di.dish_code
                        ,di.dish_type_parent_name
                        ,di.dish_type_children_name
                        ,di.standard_name
                        ,di.is_dish_sale
                        ,ROW_NUMBER() OVER (
                            PARTITION BY di.pos_store_id
                                         ,di.dish_unicode
                                         -- ,di.dish_code
                                         ,di.standard_name
                            ORDER BY di.is_dish_sale DESC
                        ) AS rn
                FROM    dish_info di
            ) t
    WHERE   rn = 1
)


-- 菜品分级
,dish_level as (
    select pos_store_id, 
            dish_unicode,
            is_abc 
    from argo_2.dwd_dish_level_ABC_df
    WHERE   ws = '${bizdate}'
) 

-- 聚合到
,dish_base AS (
    select di.pos_store_id
            ,di.dish_unicode
            ,max(dish_name) as dish_name
            , max(dish_type_parent_name) as dish_type_parent_name
            , max(dish_type_children_name) as dish_type_children_name
            , max(is_dish_sale) as is_dish_sale
            , max(dl.is_abc) as is_abc
    from dish_base_detail di 
    LEFT JOIN dish_level dl
    ON      di.pos_store_id = dl.pos_store_id
    AND     di.dish_unicode = dl.dish_unicode
    group by di.pos_store_id, di.dish_unicode
)

-- 物料保质期
,safe_day as (
    select pos_store_id
        , material_code
        , min(shelf_life) as shelf_life
        , min(safe_day) as safe_day
        , max(case when safe_day<= 5 and safe_day > 0 then 1 else 0 end) as short_flag  
    from argo_2.dwd_strategy_inputdata_merge_hf 
    where ds >= 2026060111
    group by pos_store_id, material_code
)

,material_information AS (
    SELECT  a.material_code
            ,a.material_name
            ,a.category_name
            ,a.parent_category_name
            ,a.category_id
            ,a.parent_category_id
            ,a.storage_mode_label
            ,NVL(c.wastage_material_flag, 0) AS wastage_material_flag
    FROM    (
                SELECT  material_code
                        ,material_name
                        ,category_name
                        ,parent_category_name
                        ,category_id
                        ,parent_category_id
                        ,storage_mode_label
                        ,ROW_NUMBER() OVER (
                            PARTITION BY material_code
                            ORDER BY material_name
                        ) AS rn
                FROM    argo_2.dwd_jxc_material_grading_df
                WHERE   ds = '${bizdate}'
            ) a
    LEFT JOIN (
                SELECT  DISTINCT
                        material_code
                        ,1 AS wastage_material_flag
                FROM    argo_2.src_scm_material_configuration_item_df
                WHERE ds = CONCAT('${bizdate}', '11')
                AND     dr = 'N'
                AND     config_type = 'LABEL'
                AND     config_value = 'WASTAGE'
            ) c
	    ON      a.material_code = c.material_code
    WHERE   a.rn = 1
)

,shop_material_cover_base as (
select a.customer_code
        ,b.material_code
        ,1 as is_cover
from store_org_raw a
inner join (
    select distinct pos_store_id, material_code 
    from argo_2.dwd_jxc_scm_store_material_order_freq_hf
    where ds = CONCAT('${bizdate}', '11')
) b 
on a.pos_store_id = b.pos_store_id )

-- 6. 总表
,combine_result AS (
    SELECT  a.busi_date
            ,a.customer_code
            ,a.pos_store_id
            ,a.store_code
            ,a.store_name
            ,a.standard_name
            ,a.dish_code
            ,a.dish_unicode
            ,a.material_code
            ,a.material_group_id
            ,a.material_group_id_adj
            ,a.task_sales_quantity
            ,a.task_sale_money
            ,b.surplus_available_stock
            ,b.begin_available_stock
            ,b.deal_receive_order_nums
            ,b.last_stock_change_time
            ,b.material_unit_code
            ,b.material_unit_name
            ,c.surplus_available_stock_group
            ,c.begin_available_stock_group
            ,c.deal_receive_order_nums AS deal_receive_order_nums_group
            ,c.last_stock_change_time_max
            ,d.reduce_sale_amount_30
            ,d.reduce_sale_avg_30
            ,d.add_order_amount_30
            ,d.add_order_avg_30
            ,e.reduce_sale_amount_7
            ,e.reduce_sale_avg_7
            ,e.add_order_amount_7
            ,e.add_order_avg_7
            ,f.reduce_sale_amount_30_group
            ,f.reduce_sale_avg_30_group
            ,f.add_order_amount_30_group
            ,f.add_order_avg_30_group
            ,g.reduce_sale_amount_7_group
            ,g.reduce_sale_avg_7_group
            ,g.add_order_amount_7_group
            ,g.add_order_avg_7_group
            ,i.order_code
            ,i.recent_order_date
            ,i.delivery_date
            ,i.real_ship_num            
            ,i.order_unit_no
            
            ,n.order_cnt_30
            ,n.real_ship_num_30 as order_num_30
            ,o.order_cnt_7
            ,o.real_ship_num_7 as order_num_7

            ,p.order_cnt_7_group
            ,p.real_ship_num_7_group as order_num_7_group
            ,p.order_cnt_30_group
            ,p.real_ship_num_30_group as order_num_30_group

            ,r.recommend_cnt_7
            ,r.recommendnum_7 as recommend_num_7
            ,r.recommend_cnt_7_group as recommend_cnt_7_group
            ,r.recommendnum_7_group as recommend_num_7_group
            ,r.recommend_cnt_30 as recommend_cnt_30
            ,r.recommendnum_30 as recommend_num_30
            ,r.recommend_cnt_30_group as recommend_cnt_30_group
            ,r.recommendnum_30_group as recommend_num_30_group

            ,i.recommend_date AS last_order_recommend_date
            ,i.recommendnum AS last_order_recommendnum
            ,i.forecast AS last_order_forecast
            ,i.sale_start_dt AS last_order_sale_start_dt
            ,i.day_diff AS last_order_day_diff

            ,h.recommend_date
            ,h.recommendnum
            ,h.forecast
            ,h.sale_start_dt
            ,h.day_diff

            ,j.dish_name
            ,j.dish_type_parent_name
            ,j.dish_type_children_name
            ,j.is_dish_sale 
            ,j.is_abc
            ,q.task_cnt_30

            ,k.material_name
            ,k.category_name
            ,k.parent_category_name
            ,k.category_id
            ,k.parent_category_id
            ,k.storage_mode_label
            ,k.wastage_material_flag
            
            ,l.safe_day
            ,l.short_flag
            ,l.shelf_life
            ,NVL(m.is_cover, 0) AS is_cover
    FROM    badcase a
    LEFT JOIN begin_stock b
    ON      a.pos_store_id = b.pos_store_id
    AND     a.material_code = b.material_code
    AND     a.material_group_id_adj = b.material_group_id_adj
    LEFT JOIN begin_stock_group c
    ON      a.pos_store_id = c.pos_store_id
    AND     a.material_group_id_adj = c.material_group_id_adj
    LEFT JOIN stock_change_30 d
    ON      a.pos_store_id = d.shop_id
    AND     a.material_code = d.material_code
    AND     a.material_group_id_adj = d.material_group_id_adj
    LEFT JOIN stock_change_7 e
    ON      a.pos_store_id = e.shop_id
    AND     a.material_code = e.material_code
    AND     a.material_group_id_adj = e.material_group_id_adj
    LEFT JOIN stock_change_30_group f
    ON      a.pos_store_id = f.shop_id
    AND     a.material_group_id_adj = f.material_group_id_adj
    LEFT JOIN stock_change_7_group g
    ON      a.pos_store_id = g.shop_id
    AND     a.material_group_id_adj = g.material_group_id_adj
    LEFT JOIN latest_recommend_order h
    ON      a.pos_store_id = h.shop_id
    AND     a.material_code = h.material_code
    AND     a.material_group_id_adj = h.material_group_id_adj
    LEFT JOIN last_order_recommend i
    ON      a.pos_store_id = i.pos_store_id
    AND     a.material_code = i.material_code
    AND     a.material_group_id_adj = i.material_group_id_adj
    LEFT JOIN dish_base j
    ON      a.pos_store_id = j.pos_store_id
    AND     a.dish_unicode = j.dish_unicode
    LEFT JOIN material_information k
    ON      a.material_code = k.material_code
    LEFT JOIN safe_day l
    ON      a.pos_store_id = l.pos_store_id
    AND     a.material_code = l.material_code
    LEFT JOIN shop_material_cover_base m
    ON      a.customer_code = m.customer_code
    AND     a.material_code = m.material_code
    LEFT JOIN order_history_cnt n
    ON      a.customer_code = n.customer_code
    AND     a.material_code = n.material_code
    AND     a.material_group_id_adj = n.material_group_id_adj
    LEFT JOIN order_history_cnt_7 o
    ON      a.customer_code = o.customer_code
    AND     a.material_code = o.material_code
    AND     a.material_group_id_adj = o.material_group_id_adj
    LEFT JOIN order_history_replace p
    ON      a.customer_code = p.customer_code
    AND     a.material_group_id_adj = p.material_group_id_adj
    LEFT JOIN dish_sale_task_cnt q
    ON      a.store_code = q.store_code
    AND     a.dish_unicode = q.dish_unicode
    left join recommend_history r
    ON      a.pos_store_id = r.shop_id
    AND     a.material_code = r.material_code
    AND     a.material_group_id_adj = r.material_group_id_adj
)

INSERT OVERWRITE TABLE argo_2_dev.wenxiuzhang PARTITION (ds = '${bizdate}')
SELECT * FROM combine_result
;

-- -- 6. 归因
-- case when task_name  = ‘系统促销’ then task_name else ‘非系统促销’ end as reason 
-- case when 近30天无消耗库存 then ‘滞销库存’ else ‘正常库存’ end as stock_type

-- drop table argo_2_dev.wenxiuzhang;
-- CREATE TABLE IF NOT EXISTS argo_2_dev.wenxiuzhang (
--     -- badcase (动促日-动促门店-物料)
--     busi_date                       STRING   COMMENT '动促日期',
--     customer_code                   STRING   COMMENT '客户编码',
-- 	    pos_store_id                    STRING   COMMENT 'POS门店ID',
--     store_code                      STRING   COMMENT '门店编码',
--         store_name                     STRING   COMMENT '门店名称', 
--     standard_name                   STRING   COMMENT '菜品标准名称',
--     dish_code                       STRING   COMMENT '菜品编码',
--     dish_unicode                    STRING   COMMENT '菜品唯一码',
-- 	    material_code                   STRING   COMMENT '物料编码',
-- 	    material_group_id               STRING   COMMENT '替换物料集',
--     material_group_id_adj           STRING   COMMENT '物料集ID(无替换集时用物料编码兜底)',
--     task_sales_quantity             DOUBLE   COMMENT '动促销售数量',
--     task_sale_money                 DOUBLE   COMMENT '动促销售金额',
--     -- begin_stock (期初库存-物料级)
--     surplus_available_stock         DOUBLE   COMMENT '期初可用库存(基本单位)',
--     begin_available_stock           DOUBLE   COMMENT '期初可用库存+应签未签',
--     deal_receive_order_nums         DOUBLE   COMMENT '应签未签订单量',
--     last_stock_change_time          STRING   COMMENT '最近库存变动时间',
--     material_unit_code              STRING   COMMENT '物料单位编码',
--     material_unit_name              STRING   COMMENT '物料单位名称',
--     -- begin_stock_group (期初库存-物料集)
--     surplus_available_stock_group   DOUBLE   COMMENT '物料集期初可用库存',
--     begin_available_stock_group     DOUBLE   COMMENT '物料集期初可用库存+应签未签',
--     deal_receive_order_nums_group   DOUBLE   COMMENT '物料集应签未签订单量',
--     last_stock_change_time_max      STRING   COMMENT '物料集最近库存变动时间',
--     -- stock_change_30 (30天库存变动-物料级)
--     reduce_sale_amount_30           DOUBLE   COMMENT '近30天销售出库量',
--     reduce_sale_avg_30              DOUBLE   COMMENT '近30天日均销售出库量',
--     add_order_amount_30             DOUBLE   COMMENT '近30天订货入库量',
--     add_order_avg_30                DOUBLE   COMMENT '近30天日均订货入库量',
--     -- stock_change_7 (7天库存变动-物料级)
--     reduce_sale_amount_7            DOUBLE   COMMENT '近7天销售出库量',
--     reduce_sale_avg_7               DOUBLE   COMMENT '近7天日均销售出库量',
--     add_order_amount_7              DOUBLE   COMMENT '近7天订货入库量',
--     add_order_avg_7                 DOUBLE   COMMENT '近7天日均订货入库量',
--     -- stock_change_30_group (30天库存变动-物料集)
--     reduce_sale_amount_30_group     DOUBLE   COMMENT '物料集近30天销售出库量',
--     reduce_sale_avg_30_group        DOUBLE   COMMENT '物料集近30天日均销售出库量',
--     add_order_amount_30_group       DOUBLE   COMMENT '物料集近30天订货入库量',
--     add_order_avg_30_group          DOUBLE   COMMENT '物料集近30天日均订货入库量',
--     -- stock_change_7_group (7天库存变动-物料集)
--     reduce_sale_amount_7_group      DOUBLE   COMMENT '物料集近7天销售出库量',
--     reduce_sale_avg_7_group         DOUBLE   COMMENT '物料集近7天日均销售出库量',
--     add_order_amount_7_group        DOUBLE   COMMENT '物料集近7天订货入库量',
--     add_order_avg_7_group           DOUBLE   COMMENT '物料集近7天日均订货入库量',
--     -- last_order_recommend (上次开货+推荐)
--     order_code                      STRING   COMMENT '最近订单编号',
--     recent_order_date               STRING   COMMENT '最近订单快照日期',
--     delivery_date                   STRING   COMMENT '最近订单到货日期',
--     real_ship_num                   DOUBLE   COMMENT '最近订单到货数量',
--     order_unit_no                   STRING   COMMENT '最近订单单位',
--     order_cnt_30                    BIGINT   COMMENT '近30天订货次数',
--     order_num_30                    DOUBLE   COMMENT '近30天订货总量',
--     order_cnt_7                     BIGINT   COMMENT '近7天订货次数',
--     order_num_7                     DOUBLE   COMMENT '近7天订货总量',
--     order_cnt_30_group              BIGINT   COMMENT '物料集近30天订货次数',
--     order_num_30_group              DOUBLE   COMMENT '物料集近30天订货总量',
--     order_cnt_7_group               BIGINT   COMMENT '物料集近7天订货次数',
--     order_num_7_group               DOUBLE   COMMENT '物料集近7天订货总量',
--     recommend_cnt_7                 BIGINT   COMMENT '近7天推荐次数',
--     recommend_num_7                 DOUBLE   COMMENT '近7天推荐总量',
--     recommend_cnt_7_group           BIGINT   COMMENT '物料集近7天推荐次数',
--     recommend_num_7_group           DOUBLE   COMMENT '物料集近7天推荐总量',
--     recommend_cnt_30                BIGINT   COMMENT '近30天推荐次数',
--     recommend_num_30                DOUBLE   COMMENT '近30天推荐总量',
--     recommend_cnt_30_group          BIGINT   COMMENT '物料集近30天推荐次数',
--     recommend_num_30_group          DOUBLE   COMMENT '物料集近30天推荐总量',
--     last_order_recommend_date       STRING   COMMENT '上次开货对应的推荐日期',
--     last_order_recommendnum         DOUBLE   COMMENT '上次开货对应的推荐量',
--     last_order_forecast             DOUBLE   COMMENT '上次开货对应的预测量',
--     last_order_sale_start_dt        STRING   COMMENT '上次开货对应的开货日期',
--     last_order_day_diff             STRING   COMMENT '上次开货对应的订货间隔天数',
--     -- latest_recommend_order (最近一次推荐)
--     recommend_date                  STRING   COMMENT '最近推荐日期',
--     recommendnum                    DOUBLE   COMMENT '最近推荐量',
--     forecast                        DOUBLE   COMMENT '最近预测量',
--     sale_start_dt                   STRING   COMMENT '最近推荐对应开货日期',
--     day_diff                        STRING   COMMENT '最近推荐对应订货间隔天数',
--     -- dish_base (菜品基础信息)
--     dish_name                       STRING   COMMENT '菜品名称',
--     dish_type_parent_name           STRING   COMMENT '菜品父类名称',
--     dish_type_children_name         STRING   COMMENT '菜品子类名称',
--     is_dish_sale                    BIGINT   COMMENT '菜品基础表是否在售(1=在售,0=下架)',
--     is_abc                          STRING   COMMENT '菜品ABC分级',
--     task_cnt_30                     BIGINT   COMMENT '近30天动促次数', 
--     -- material_information (物料基础信息)
--     material_name                   STRING   COMMENT '物料名称',
--     category_name                   STRING   COMMENT '物料小类名称',
--     parent_category_name            STRING   COMMENT '物料大类名称',
--     category_id                     STRING   COMMENT '物料小类ID',
--     parent_category_id              STRING   COMMENT '物料大类ID',
--     storage_mode_label              STRING   COMMENT '存储方式',
--     wastage_material_flag           BIGINT   COMMENT '是否消耗品',
--     -- safe_day (保质期)
--     safe_day                        DOUBLE   COMMENT '安全库存天数',
--     short_flag                      BIGINT   COMMENT '是否短保',
--     shelf_life                      DOUBLE   COMMENT '保质期',
--     -- shop_material_cover_base (门店物料覆盖)
--     is_cover                        BIGINT   COMMENT '门店是否覆盖该物料'
-- )
-- PARTITIONED BY (ds STRING COMMENT '业务日期分区')
-- ;
