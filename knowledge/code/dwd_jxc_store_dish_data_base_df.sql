--@exclude_input=argo_2.ads_algo_material_recommend_check_df
--@exclude_input=udi.ods_supc_gyl_t_hi_order_hh_df
--@exclude_input=udi.ods_supc_gyl_t_hi_order_item_hh_df
--@exclude_input=argo_2.dwd_jxc_store_material_agg_data_base_df
--@exclude_input=uds.ads_itm_sell_out_increase_di
--@exclude_input=udi.ods_pos_rep_dish_sale_shop_df
--@exclude_input=argo_2.dwd_dish_level_ABC_df
--@exclude_input=cmdm.dim_itm_dish
--@exclude_input=argo_2.dwd_dish_status_df
--@exclude_input=udi.ods_chain_scm_white_shop_list_receive_df
--@exclude_input=argo_2.src_feishu_argo_mid_store_df
--@exclude_input=argo_2.ads_algo_gyl_base_organization_day_df
--odps sql 
--********************************************************************--
--创建时间:2026-06-04 10:35:40
--创建者:张文修-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
set odps.sql.select.output.showcolumntype=true;

WITH 

-- 1. 门店
store_org_raw AS (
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
,mid_store AS (
    SELECT
        distinct store_name,
        REPLACE(take_date, '-', '') AS take_date
    FROM argo_2.src_feishu_argo_mid_store_df
    WHERE 
        ds = max_pt('argo_2.src_feishu_argo_mid_store_df')
      AND flag = '是'
      AND REPLACE(take_date, '-', '') <= '${bizdate}'
)

,store_base AS (
    SELECT
        a.customer_code,
        a.pos_store_id,
        a.store_code,
        a.store_name,
        a.prov_name,
        a.city_name,
        CASE WHEN b.take_date IS NULL THEN 0 ELSE 1 END AS mid_store_flag,
        c.area 
    FROM store_org_raw a
    LEFT JOIN mid_store b
        ON a.store_name = b.store_name
    LEFT JOIN (
        SELECT * FROM udi.ods_chain_scm_white_shop_list_receive_df
        WHERE ds = '${bizdate}'
    ) c
    ON c.customer_code = a.customer_code
    AND c.shop_id = a.pos_store_id
)


-- 2. 菜品
-- 当日门店可售菜品对应货物底表
,dish_status AS (
    select distinct 
            dish_unicode
            ,pos_store_id 
            , CASE WHEN is_sale = 'Y' and is_delete='N' THEN 1 ELSE 0 END AS is_dish_sale  
    from argo_2.dwd_dish_status_df 
    WHERE   ds = '${bizdate}'
    AND dish_unicode <> '0000000000'
)

,dish_info AS (
    SELECT  pos_store_id
            ,dish_code
            ,max(store_name) as store_name
            ,dish_unicode  
            ,dish_type_parent_code
            ,dish_type_parent_name
            ,dish_type_children_code
            ,dish_type_children_name
            -- ,standard_id
            -- ,standard_code
            ,standard_name
            ,max(dish_name) as dish_name
            , is_sale
            , is_delete   
            , CASE WHEN is_sale = 'Y' and is_delete='N' THEN 1 ELSE 0 END AS is_dish_sale         
    FROM    cmdm.dim_itm_dish
    WHERE   ds = '${bizdate}'
    -- AND     dish_unicode IS NOT NULL
    AND     dish_code IS NOT NULL
    group by    pos_store_id
            ,dish_code
            ,dish_unicode  
            ,dish_type_parent_code
            ,dish_type_parent_name
            ,dish_type_children_code
            ,dish_type_children_name
            ,standard_name
            , is_sale
            , is_delete   
)

-- 菜品分级
,dish_level as (
    select pos_store_id, 
            dish_unicode,
            is_abc 
    from argo_2.dwd_dish_level_ABC_df
    WHERE   ws = '${bizdate}'
) 

,dish_base_raw AS (
    SELECT  di.pos_store_id
            ,di.dish_name 
            ,di.dish_unicode
            ,di.dish_code
            ,di.dish_type_parent_name
            ,di.dish_type_children_name
            ,di.standard_name
            ,di.is_dish_sale      
            ,dl.is_abc          
    FROM    dish_info  di 
    -- INNER JOIN dish_status ds  
    -- on ds.dish_unicode = di.dish_unicode 
    -- and ds.pos_store_id = di.pos_store_id 
    LEFT JOIN dish_level dl 
    on di.pos_store_id = dl.pos_store_id
    and di.dish_unicode = dl.dish_unicode 
)

,dish_base_rn AS (
    SELECT  *
            ,ROW_NUMBER() OVER (
                PARTITION BY pos_store_id
                             ,dish_unicode
                             ,dish_code
                             ,standard_name
                ORDER BY is_dish_sale DESC
            ) AS rn
    FROM dish_base_raw
)

,dish_base AS (
    SELECT  pos_store_id
            ,dish_unicode
            ,dish_code
            ,dish_name
            ,dish_type_parent_name
            ,dish_type_children_name
            ,standard_name
            ,is_dish_sale
            ,is_abc
    FROM dish_base_rn
    WHERE rn = 1
)

--- 门店-菜品底表
,store_dish_base as (
    select 
        sb.customer_code
        ,sb.pos_store_id
        ,sb.store_code
        ,sb.store_name
        ,sb.prov_name
        ,sb.city_name
        ,sb.mid_store_flag
        ,db.dish_name 
        ,db.dish_code
        ,db.dish_unicode 
        ,db.dish_type_parent_name
        ,db.dish_type_children_name 
        -- ,db.standard_id
        -- ,db.standard_code
        ,db.standard_name
        ,db.is_dish_sale
        ,db.is_abc
    from store_base sb 
    inner join dish_base db 
    on sb.pos_store_id = db.pos_store_id 
)



-- 3. 门店菜品销量
-- ,store_dish_sale as (
--     select 
--     shop_id
--     ,dish_code
--     ,dish_unicode
--     ,standard_name
--     ,SUM(NVL(sale_quantity,0)) as sale_quantity
--     ,SUM(NVL(sale_money,0)) as sale_money
--     from udi.ods_pos_rep_dish_sale_shop_df
--     WHERE   ds = '${bizdate}'
--     group by ds, 
--             shop_id,
--             areas_name  
--             ,dish_code
--             ,dish_unicode
--             ,standard_name
-- )

-- 4. 菜品毛利(考虑半份菜)
,profit_base AS (
    SELECT
        store_name,
        dish_code,
        dish_name,
        standard_name,
        sale_quantity,
        -- actual_sale_price_ti,
        -- actual_sale_price,
        actual_cost_price AS unit_cost
        -- actual_dish_cost,
        -- actual_gross_profit_rate
    FROM uds.ads_itm_dish_rate_detail_di
    WHERE ds BETWEEN '20260101' AND  '${bizdate}'
      AND actual_gross_profit_rate IS NOT NULL
      AND actual_dish_cost <> 0
      AND actual_cost_price > 0
      AND actual_cost_price < 240
)


,profit_std AS (
    -- 门店 + 菜品 + 规格成本
    SELECT
        store_name,
        dish_code,
        standard_name,
        AVG(unit_cost) AS unit_cost
    FROM profit_base
    GROUP BY
        store_name,
        dish_code,
        standard_name
)

,profit_dish AS (
    -- 门店 + 菜品成本兜底
    SELECT
        store_name,
        dish_code,
        AVG(unit_cost) AS unit_cost
    FROM profit_base
    GROUP BY
        store_name,
        dish_code
)

,sale_detail AS (
    SELECT
        REPLACE(SUBSTR(busi_date, 1, 13), '-', '') AS biz_date,
        shop_id,
        b.store_code,
        shop_name,
        dish_code,
        dish_unicode,
        max(dish_name) as dish_name,
        standard_name,
        SUM(NVL(pay_quantity, 0)) AS pay_quantity,
        SUM(NVL(pay_money, 0))    AS pay_money
    FROM udi.ods_pos_rep_dish_sale_shop_df a 
    LEFT JOIN store_org_raw b 
    on a.shop_id = b.pos_store_id 
    WHERE ds = '${bizdate}'
      AND REPLACE(SUBSTR(busi_date, 1, 13), '-', '') = '${bizdate}'
      AND pay_money > 0
    --   AND dish_name NOT LIKE '%自选料台%'
    --   AND dish_parent_class <> '套餐'
    --   AND dish_code IN (SELECT dish_code FROM dish_scope)
    GROUP BY
        busi_date,
        shop_id,
        b.store_code,
        shop_name,
        dish_code,
        dish_unicode,
        standard_name
)


,sale_with_cost AS (
    SELECT
        s.biz_date,
        s.shop_id,
        s.shop_name,
        s.dish_code,
        s.dish_unicode,
        s.dish_name,
        s.standard_name,
        s.pay_quantity,
        s.pay_money,

        CASE
            WHEN ps.unit_cost IS NOT NULL THEN ps.unit_cost
            WHEN ps.unit_cost IS NULL AND pd.unit_cost IS NOT NULL THEN pd.unit_cost / 2
            ELSE NULL
        END AS unit_cost,

        s.pay_quantity * CASE
            WHEN ps.unit_cost IS NOT NULL THEN ps.unit_cost
            WHEN ps.unit_cost IS NULL AND pd.unit_cost IS NOT NULL THEN pd.unit_cost / 2
            ELSE 0
        END AS total_cost,

        s.pay_money - s.pay_quantity * CASE
            WHEN ps.unit_cost IS NOT NULL THEN ps.unit_cost
            WHEN ps.unit_cost IS NULL AND pd.unit_cost IS NOT NULL THEN pd.unit_cost / 2
            ELSE 0
        END AS gross_profit_money
    FROM sale_detail s
    LEFT JOIN profit_std ps
        ON s.shop_name = ps.store_name
       AND s.dish_code = ps.dish_code
       AND s.standard_name = ps.standard_name
    LEFT JOIN profit_dish pd
        ON s.shop_name = pd.store_name
       AND s.dish_code = pd.dish_code
)


-- 5. 动促优惠额 = 销售额-动促价 (是否只筛选有task_price的？)
,dish_sale_task_raw as (
    select busi_date
            ,store_code
            ,dish_id
            ,standard_name
            ,dish_code
            ,dish_unicode
            ,dish_price
            ,task_id
            ,task_price 
            ,sale_quantity as task_sales_quantity
            , nvl((dish_price - task_price) * sale_quantity,0) as task_sale_money
            -- ,ori_sale_money
            -- ,real_dish_quantity
            -- ,complete_quantity
            -- ,adjust_reason
            ,type
    from edw_prd.dwt_trd_dish_sale_task_shop_di
    where ds = '${bizdate}'
    and busi_date = '${bizdate}'
    and dr = 'N'
    and sale_quantity > 0 
)

,dish_sale_task as (
    select 
            store_code
            ,standard_name
            ,dish_code
            ,dish_unicode
            , sum(nvl(task_sales_quantity,0)) as task_sales_quantity
            , sum(nvl(task_sale_money,0)) as task_sale_money
    from dish_sale_task_raw
    group by busi_date
            ,store_code
            ,standard_name
            ,dish_code
            ,dish_unicode
)

-- 6. 菜品沽清（分区 = bizdate，到dish_code维度）
,sellout_store_dish AS (
    SELECT  data_time
            ,store_code
            ,store_name
            ,dish_name
            ,dish_code
            ,create_time
            ,cancle_time
            ,TO_CHAR(create_time, 'yyyymmddhh') as create_date
            ,1 as dish_sellout
    FROM    uds.ads_itm_sell_out_increase_di
    WHERE   ds = '${bizdate}'
    AND      TO_CHAR(create_time, 'yyyymmdd') = '${bizdate}' -- 改为自然日分区
    AND     store_code is not null 
    -- AND     TO_CHAR(create_time, 'yyyymmddhh') >= CONCAT('${bizdate}','08')
    -- AND     TO_CHAR(create_time, 'yyyymmddhh') < CONCAT('${today}','08')    
)

-- 每天菜品多次沽清，按一次沽清计算
,dish_sellout_numerator as (
    SELECT 
            store_code
            ,dish_code 
            , max(dish_sellout) AS dish_sellout
            , sum(dish_sellout) AS dish_sellout_cnt
    from sellout_store_dish
    group by store_code, dish_code
)

-- 7. 物料缺货率（售罄表分区 = bizdate，到dish_code维度）
,store_material_sellout_base_raw AS (
    SELECT customer_code
            , pos_store_id
            , store_code
            , dish_code
            , dish_unicode
            , material_code
            , material_name
            , material_group_id
            , nvl(material_group_id, material_code) as material_group_id_adj 
            , nvl(is_cover,0) as is_cover
            , nvl(wastage_material_flag,0) as wastage_material_flag
            , nvl(material_group_sellout,0) as material_group_sellout
    FROM argo_2_dev.dwd_jxc_store_dish_material_sellout_data_base_df
    where ds = '${bizdate}'
        and surplus_available_stock is not null 
        and customer_code is not NULL 
        and store_code is not null 
        and dish_code is not null
)

-- 30天有订货的物料
,earliest_date AS (
    SELECT TO_CHAR(DATEADD(TO_DATE(MIN(ds), 'yyyymmdd'),1,'dd'),'yyyymmdd') AS min_ds 
    FROM udi.ods_supc_gyl_t_hi_order_item_hh_df
)

,shop_order_base AS (
    SELECT b.customer_code,
        b.create_time,
        a.sap_product_code
    FROM (SELECT order_code,
            sap_product_code,
            max(create_time) as create_time
        FROM udi.ods_supc_gyl_t_hi_order_item_hh_df
        WHERE ds = (SELECT GREATEST('${today}', min_ds) FROM earliest_date)
          AND hh = 9
          AND item_status <> 'cancel'
        GROUP BY order_code, sap_product_code
    ) a
    INNER JOIN (SELECT order_code,
            customer_code,
            create_time,
            delivery_date
        FROM udi.ods_supc_gyl_t_hi_order_hh_df
        WHERE ds = (SELECT GREATEST('${today}', min_ds) FROM earliest_date)
          AND hh = 9
          AND order_status <> 'cancel'
          AND create_time <= delivery_date
    ) b
        ON a.order_code = b.order_code
)

-- 近30天所有开货物料集
,all_open_material AS (
    SELECT
        b.pos_store_id,
        a.sap_product_code AS material_code
    FROM shop_order_base a
    LEFT JOIN store_base b
    ON a.customer_code = b.customer_code
    WHERE REPLACE(SUBSTR(a.create_time, 1, 10), '-', '') between TO_CHAR(DATEADD(TO_DATE('${today}', 'yyyymmdd'), -30, 'dd'), 'yyyymmdd') and '${bizdate}'
    GROUP BY b.store_name, b.pos_store_id, a.sap_product_code
)

--- 过滤条件:门店bizdate最近30日有订货
,store_material_sellout_base AS (
    SELECT a.customer_code
            , a.pos_store_id
            , store_code
            , dish_code
            , dish_unicode
            , a.material_code
            , material_name
            , material_group_id
            , nvl(material_group_id, a.material_code) as material_group_id_adj 
            , nvl(is_cover,0) as is_cover
            , nvl(wastage_material_flag,0) as wastage_material_flag
            , nvl(material_group_sellout,0) as material_group_sellout
    FROM store_material_sellout_base_raw a 
    INNER JOIN all_open_material b 
    ON      a.pos_store_id = b.pos_store_id
    AND     a.material_code = b.material_code
)

-- 消耗品物料
,store_material_wastage_detail AS (
    SELECT  customer_code
            , pos_store_id
            , store_code
            , dish_code
            , dish_unicode
            , material_group_id_adj 
            , max(is_cover) as is_cover
            , max(wastage_material_flag) as wastage_material_flag
        FROM (
        SELECT  customer_code
                , pos_store_id
                , store_code
                , dish_code
                , dish_unicode
                , material_code
                , material_group_id_adj 
                , is_cover
                , wastage_material_flag
        FROM store_material_sellout_base
        where wastage_material_flag = 1 
        )
    group by customer_code
            , pos_store_id
            , store_code
            , dish_code
            , dish_unicode
            , material_group_id_adj
)

-- 菜品中消耗品物料分子
,dish_material_wastage AS (
    SELECT customer_code
        , pos_store_id
        , store_code
        , dish_code
        , dish_unicode
        , sum(wastage_material_flag) as wastage_numerator
    FROM store_material_wastage_detail
    group by customer_code
            , pos_store_id
            , store_code
            , dish_code
            , dish_unicode
)

-- 最近30天智能开货物料集,空值回退为物料编码。
,open_material AS (
    SELECT shop_id, material_code
    FROM argo_2.ads_algo_material_recommend_check_df
    WHERE  SUBSTR(ds, 1, 8) BETWEEN TO_CHAR(DATEADD(TO_DATE('${today}', 'yyyymmdd'), -30, 'dd'),'yyyymmdd') AND '${bizdate}'
      AND SUBSTR(ds, 9, 2) = '11'
    GROUP BY shop_id, material_code
)


-- 有智能开货的物料
,store_material_cover_detail AS (
    SELECT  customer_code
            , pos_store_id
            , store_code
            , dish_code
            , dish_unicode
            , material_group_id_adj 
            , max(is_cover) as is_cover
            , max(wastage_material_flag) as wastage_material_flag
        FROM (
        SELECT  customer_code
                , a.pos_store_id
                , store_code
                , dish_code
                , dish_unicode
                , a.material_code
                , material_group_id_adj 
                , 1 as is_cover
                , wastage_material_flag
        FROM store_material_sellout_base a 
        INNER JOIN open_material b 
        ON      a.material_code = b.material_code
        AND     a.pos_store_id = b.shop_id
        )
    group by customer_code
            , pos_store_id
            , store_code
            , dish_code
            , dish_unicode
            , material_group_id_adj
)

-- 菜品中有智能开货的物料分子
,dish_material_cover AS (
    SELECT customer_code
        , pos_store_id
        , store_code
        , dish_code
        , dish_unicode
        -- , count(material_group_id_adj) AS material_group_cover_cnt
        , sum(is_cover) AS material_cover_numerator
        , sum(wastage_material_flag) as cover_wastage_numerator
        , sum(is_cover) - sum(wastage_material_flag) as cover_nonwastage_numerator
    FROM store_material_cover_detail
    group by customer_code
            , pos_store_id
            , store_code
            , dish_code
            , dish_unicode
)

,store_material_group_sellout AS (
    SELECT customer_code
            , pos_store_id
            , store_code
            , dish_code
            , dish_unicode
            , material_group_id_adj
            -- ,max(material_name) as material_name
            , count(distinct material_code) AS material_cnt
            , nvl(min(material_group_sellout),0) as material_group_sellout
    FROM store_material_sellout_base
    group by customer_code
            , pos_store_id
            , store_code
            , dish_code
            , dish_unicode
            , material_group_id_adj
)


,sellout_store_material AS (
    SELECT customer_code
            , pos_store_id
            , store_code
            , dish_code
            , dish_unicode
            , count(material_group_id_adj) AS material_sellout_denominator
            , sum(material_group_sellout) AS material_sellout_numerator
            , sum(material_group_sellout) /count(material_group_id_adj) AS material_sellout_rate
    FROM store_material_sellout_base
    group by customer_code
            , pos_store_id
            , store_code
            , dish_code
            , dish_unicode
)

-- 8. 预测
,t1_forecast_raw AS (
    SELECT
        ds,
        store_code,
        dish_unicode,
        forecast_date,
        source AS source2,
        forecast_qty
    FROM alg_prd.dws_forecast_dish_sale_result_di
    WHERE ds = TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -1, 'dd'), 'yyyymmdd')
      AND forecast_date = '${bizdate}'
      AND forecast_qty IS NOT NULL
),

--- 区分新品、非新品预测模型打标
t1_forecast_mark AS (
    SELECT
        ds,
        store_code,
        dish_unicode,
        forecast_date,
        source2,
        forecast_qty,
        MAX(CASE WHEN source2 != 'dish_new_v2' THEN 1 ELSE 0 END) OVER (
            PARTITION BY store_code, dish_unicode, forecast_date, ds) AS has_non_new_source
    FROM t1_forecast_raw
),

t1_forecast AS (
    SELECT
        ds,
        store_code,
        dish_unicode,
        forecast_date AS target_ds,
        source2,
        MAX(forecast_qty) AS forecast_qty
    FROM t1_forecast_mark
    WHERE 
        ( has_non_new_source = 1 AND source2 != 'dish_new_v2') --- 同时有 dish_new_v2 和其他 source，只保留其他 source
        OR
        ( has_non_new_source = 0 AND source2 = 'dish_new_v2')  --- 只有 dish_new_v2，保留dish_new_v2
    GROUP BY
        ds,
        store_code,
        dish_unicode,
        forecast_date,
        source2
)

,t2_forecast_raw AS (
    SELECT
        ds,
        store_code,
        dish_unicode,
        forecast_date,
        source AS source2,
        forecast_qty
    FROM alg_prd.dws_forecast_dish_sale_result_di
    WHERE ds = TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -2, 'dd'), 'yyyymmdd')
      AND forecast_date = '${bizdate}'
      AND forecast_qty IS NOT NULL
),

--- 区分新品、非新品预测模型打标
t2_forecast_mark AS (
    SELECT
        ds,
        store_code,
        dish_unicode,
        forecast_date,
        source2,
        forecast_qty,
        MAX(CASE WHEN source2 != 'dish_new_v2' THEN 1 ELSE 0 END) OVER (
            PARTITION BY store_code, dish_unicode, forecast_date, ds) AS has_non_new_source
    FROM t2_forecast_raw
),

t2_forecast AS (
    SELECT
        ds,
        store_code,
        dish_unicode,
        forecast_date AS target_ds,
        source2,
        MAX(forecast_qty) AS forecast_qty
    FROM t2_forecast_mark
    WHERE 
        ( has_non_new_source = 1 AND source2 != 'dish_new_v2') --- 同时有 dish_new_v2 和其他 source，只保留其他 source
        OR
        ( has_non_new_source = 0 AND source2 = 'dish_new_v2')  --- 只有 dish_new_v2，保留dish_new_v2
    GROUP BY
        ds,
        store_code,
        dish_unicode,
        forecast_date,
        source2
)

-- ,t2_forecast AS (
--     SELECT
--         ds, 
--         store_code,
--         dish_unicode,
--         forecast_date AS target_ds,
--         source AS source2,
--         MAX(forecast_qty) AS forecast_qty
--     FROM alg_prd.dws_forecast_dish_sale_result_di
--     WHERE ds = TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-2,'dd'),'yyyymmdd')
--     AND forecast_date = '${bizdate}'
--     and forecast_qty is not null 
--     GROUP BY
--         store_code,
--         dish_unicode,
--         forecast_date,
--         source,
--         ds 
-- ) 

,forecast_deviation AS (
    SELECT
        -- s.ds, 
        -- a.bizdate,
        a.shop_id,
        a.store_code,
        a.dish_unicode,
        a.dish_code,
        a.standard_name,
        a.pay_quantity as sale_quantity,
        round(s.forecast_qty,4) as forecast_t1,
        round(t.forecast_qty,4) as forecast_t2,
        round((ABS(a.pay_quantity - NVL(s.forecast_qty, 0))) / a.pay_quantity,4) AS t1_forecast_comprehensive_deviation,
        round((ABS(a.pay_quantity - NVL(t.forecast_qty, 0))) / a.pay_quantity,4) AS t2_forecast_comprehensive_deviation
    FROM sale_detail a
    LEFT JOIN t1_forecast s
        ON a.store_code = s.store_code
       AND a.dish_unicode = s.dish_unicode
       AND a.biz_date = s.target_ds
    LEFT JOIN t2_forecast t 
        ON a.store_code = t.store_code
       AND a.dish_unicode = t.dish_unicode
       AND a.biz_date = t.target_ds
    WHERE a.pay_quantity > 0
      AND a.dish_unicode IS NOT NULL
      AND a.dish_unicode != ''
    --   and s.source2!='dish_new_v2'  -- 新品与非新品
)

-- 汇总
,combine_result AS (
    select 
        sdb.customer_code
        ,sdb.pos_store_id
        ,sdb.store_code
        ,sdb.store_name
        ,sdb.prov_name
        ,sdb.city_name
        ,sdb.mid_store_flag

        ,nvl(swc.dish_name, sdb.dish_name) as dish_name
        ,sdb.dish_code
        ,sdb.dish_unicode 
        ,sdb.dish_type_parent_name
        ,sdb.dish_type_children_name 
        -- ,db.standard_id
        -- ,db.standard_code
        ,sdb.standard_name
        ,CAST(sdb.is_dish_sale AS BIGINT) as is_dish_sale
        ,sdb.is_abc

        ,swc.pay_quantity
        ,swc.pay_money
        ,swc.unit_cost
        ,swc.total_cost
        ,round(swc.gross_profit_money,4) as gross_profit_money
        ,CAST(dst.task_sales_quantity AS DOUBLE) as task_sales_quantity
        ,CAST(round(dst.task_sale_money,4) AS DOUBLE) as task_sale_money

        ,CAST(NVL(ssd.dish_sellout,0) AS BIGINT) as dish_sellout_numerator 
        ,sdb.is_dish_sale as dish_sellout_denominator                     -- 在售的计入分母
        ,CAST(NVL(ssd.dish_sellout,0) AS BIGINT) as dish_sellout_rate

        , CAST(nvl(ssm.material_sellout_numerator,0) AS DOUBLE) as material_sellout_numerator
        , CAST(nvl(ssm.material_sellout_denominator,0) AS DOUBLE) as material_sellout_denominator
        , CAST(nvl(ssm.material_sellout_rate,0) AS DOUBLE) as material_sellout_rate

        ,CASE
            WHEN NVL(swc.pay_money, 0) = 0 THEN 0
            ELSE CAST(round(NVL(dst.task_sale_money, 0) / swc.pay_money, 4) AS DOUBLE)
        END AS task_sale_rate 

        ,fd.sale_quantity
        ,fd.forecast_t1
        ,fd.forecast_t2
        ,fd.t1_forecast_comprehensive_deviation
        ,fd.t2_forecast_comprehensive_deviation

        ,'${bizdate}' as biz_date

        , nvl(smcd.material_cover_numerator,0) as material_cover_numerator -- 菜品bom中，是智能开货的可替换物料集个数（无可替换物料用物料编码代替）
        , nvl(ssm.material_sellout_denominator,0) as material_cover_denominator -- 菜品bom中全部可替换物料集个数（无可替换物料用物料编码代替）
        , nvl(smcd.cover_wastage_numerator,0) as cover_wastage_numerator -- 菜品bom中，是智能开货且为消耗品的可替换物料集个数（无可替换物料用物料编码代替）
        , nvl(smcd.cover_nonwastage_numerator,0) as cover_nonwastage_numerator -- 菜品bom中，是智能开货且非消耗品的可替换物料集个数（无可替换物料用物料编码代替）
        , nvl(dmw.wastage_numerator,0) as wastage_numerator -- 菜品bom中，是消耗品的可替换物料集个数（无可替换物料用物料编码代替）

    from store_dish_base sdb 
    left join sale_with_cost swc 
    on sdb.pos_store_id = swc.shop_id 
    and sdb.dish_unicode = swc.dish_unicode 
    and sdb.dish_code = swc.dish_code 
    and sdb.standard_name = swc.standard_name 
    left join dish_sale_task dst 
    on sdb.store_code = dst.store_code
    and sdb.standard_name = dst.standard_name 
    and sdb.dish_code = dst.dish_code 
    and sdb.dish_unicode = dst.dish_unicode 
    left join dish_sellout_numerator ssd 
    on sdb.store_code = ssd.store_code
    and sdb.dish_code = ssd.dish_code 
    left join sellout_store_material ssm 
    on sdb.pos_store_id = ssm.pos_store_id 
    and sdb.customer_code = ssm.customer_code   
    and sdb.store_code = ssm.store_code
    and sdb.dish_code = ssm.dish_code 
    and sdb.dish_unicode = ssm.dish_unicode 
    left join forecast_deviation fd 
    on sdb.pos_store_id = fd.shop_id  
    and sdb.dish_unicode = fd.dish_unicode 
    and sdb.dish_code = fd.dish_code 
    and sdb.standard_name = fd.standard_name 
    left join dish_material_cover smcd 
    on  sdb.customer_code = smcd.customer_code
    and sdb.pos_store_id = smcd.pos_store_id
    and sdb.store_code = smcd.store_code
    and sdb.dish_code = smcd.dish_code 
    and sdb.dish_unicode = smcd.dish_unicode 
    left join dish_material_wastage dmw 
    on  sdb.customer_code = dmw.customer_code
    and sdb.pos_store_id = dmw.pos_store_id
    and sdb.store_code = dmw.store_code
    and sdb.dish_code = dmw.dish_code 
    and sdb.dish_unicode = dmw.dish_unicode 
)


--- 落表前去重
,combine_result_dedup AS (
    SELECT  customer_code
            ,pos_store_id
            ,store_code
            ,store_name
            ,prov_name
            ,city_name
            ,mid_store_flag
            ,dish_name
            ,dish_code
            ,dish_unicode
            ,dish_type_parent_name
            ,dish_type_children_name
            ,standard_name
            ,is_dish_sale
            ,is_abc
            ,pay_quantity
            ,pay_money
            ,unit_cost
            ,total_cost
            ,gross_profit_money
            ,task_sales_quantity
            ,task_sale_money
            ,dish_sellout_numerator
            ,dish_sellout_denominator
            ,dish_sellout_rate
            ,material_sellout_numerator
            ,material_sellout_denominator
            ,material_sellout_rate
            ,task_sale_rate
            ,sale_quantity
            ,forecast_t1
            ,forecast_t2
            ,t1_forecast_comprehensive_deviation
            ,t2_forecast_comprehensive_deviation
            ,biz_date
            ,material_cover_numerator 
            ,material_cover_denominator 
            ,cover_wastage_numerator 
            ,cover_nonwastage_numerator 
            ,wastage_numerator
    FROM    (
                SELECT  a.*
                        ,ROW_NUMBER() OVER (
                            PARTITION BY pos_store_id
                                         ,dish_code
                                         ,dish_unicode
                                         ,standard_name
                                         ,dish_type_parent_name
                                         ,dish_type_children_name
                            ORDER BY NVL(pay_money, 0) DESC
                                    ,NVL(pay_quantity, 0) DESC
                                    ,biz_date DESC
                                    ,store_code
                        ) AS rn
                FROM    combine_result a
            ) t
    WHERE   rn = 1
)

insert overwrite table argo_2_dev.dwd_jxc_store_dish_data_base_df partition(ds='${bizdate}')
select * from combine_result_dedup
;
-- CREATE TABLE IF NOT EXISTS argo_2_dev.dwd_jxc_store_dish_data_base_df (
--     customer_code                           STRING  COMMENT '客户编码',
--     pos_store_id                            STRING  COMMENT 'POS门店ID',
--     store_code                              STRING  COMMENT '门店编码',
--     store_name                              STRING  COMMENT '门店名称',
--     prov_name                               STRING  COMMENT '省份',
--     city_name                               STRING  COMMENT '城市',
--     mid_store_flag                          BIGINT  COMMENT '中台门店标识',
--     dish_name                               STRING  COMMENT '菜品名称',
--     dish_code                               STRING  COMMENT '菜品编码',
--     dish_unicode                            STRING  COMMENT '菜品短码',
--     dish_type_parent_name                   STRING  COMMENT '菜品一级分类名称',
--     dish_type_children_name                 STRING  COMMENT '菜品二级分类名称',
--     standard_name                           STRING  COMMENT '规格名称',
--     is_dish_sale                            BIGINT  COMMENT '菜品是否可售',
--     is_abc                                  STRING  COMMENT '菜品ABC分级',
--     pay_quantity                            DOUBLE  COMMENT '支付销量',
--     pay_money                               DOUBLE  COMMENT '支付金额',
--     unit_cost                               DOUBLE  COMMENT '单位成本',
--     total_cost                              DOUBLE  COMMENT '总成本',
--     gross_profit_money                      DOUBLE  COMMENT '毛利金额',
--     task_sales_quantity                     DOUBLE  COMMENT '动促销量',
--     task_sale_money                         DOUBLE  COMMENT '动促优惠金额',
--     dish_sellout_numerator                  BIGINT  COMMENT '菜品沽清分子',
--     dish_sellout_denominator                BIGINT  COMMENT '菜品沽清分母',
--     dish_sellout_rate                       BIGINT  COMMENT '菜品沽清率',
--     material_sellout_numerator              DOUBLE  COMMENT '物料缺货分子',
--     material_sellout_denominator            DOUBLE  COMMENT '物料缺货分母',
--     material_sellout_rate                   DOUBLE  COMMENT '物料缺货率',
--     task_sale_rate                          DOUBLE  COMMENT '动促优惠金额占比',
--     sale_quantity                           DOUBLE  COMMENT '预测评估销量',
--     forecast_t1                             DOUBLE  COMMENT 'T-1预测量',
--     forecast_t2                             DOUBLE  COMMENT 'T-2预测量',
--     t1_forecast_comprehensive_deviation     DOUBLE  COMMENT 'T-1预测综合偏差',
--     t2_forecast_comprehensive_deviation     DOUBLE  COMMENT 'T-2预测综合偏差',
--     biz_date                                STRING  COMMENT '业务日期'
-- )
-- COMMENT '门店菜品基础数据底表'
-- PARTITIONED BY (
--     ds STRING COMMENT '业务日期yyyymmdd'
-- )
-- ;


-- select * 
-- from argo_2_dev.dwd_jxc_store_dish_data_base_df
-- where store_name like '%烟台二店%'
-- and ds = '${bizdate}'
-- and is_dish_sale = 1


-- select sum(dish_sellout_numerator)/sum(dish_sellout_denominator) as dish_sellout_rt 
--     ,sum(material_sellout_numerator)/sum(material_sellout_denominator) as material_sellout_rt 
-- from argo_2_dev.dwd_jxc_store_dish_data_base_df
-- where store_name like '%烟台二店%'
-- and ds = '${bizdate}'
-- and is_dish_sale = 1


-- select * from argo_2_dev.dwd_jxc_store_dish_data_base_df
-- where ds = '${bizdate}'
-- and store_name like '%北京新十五店%'
-- and pos_store_id = 'C78781F89C0000009000000000140002'

