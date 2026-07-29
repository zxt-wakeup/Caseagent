--@exclude_input=argo_2.dwd_jxc_scm_material_unit_base_df
--@exclude_input=argo_2.ads_algo_gyl_base_organization_day_df
--@exclude_input=argo_2.dwd_seal_stock_extract_check_df_transfer
--@exclude_input=argo_2.src_argo_mid_store_df
--@exclude_input=udi.ods_supc_gyl_t_hi_order_hh_df
--@exclude_input=udi.ods_supc_gyl_t_hi_order_item_hh_df
--odps sql 
--********************************************************************--
--创建时间:2026-06-20 10:26:31
--创建者:张文修-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH 
-- 1. 堂食今日预测 = 预测桌数 × 桌使用量 + 预测外卖单量 × 单使用量
-- 中台门店桌数
table_analysis as (
    SELECT 
    pos_store_id,
    adb_date,
    date_attribute, 
    today_table_qty,
    history_avg_table_qty,
    today_sales_deviation_rate,
    today_sales_growth_rate,
    history_avg_table_qty_after,
    forecast_table_after_hour_quantity,
    forecast_today_table_qty,
    ds
    FROM argo_2.dwd_jxc_table_sales_deviation_analysis_df
    WHERE ds = '${todayhh}'
    and   adb_date = '${today}'
    )

-- 堂食今日预测消耗量
, dine_in_forecast_today as (
    SELECT  a.pos_store_id
            ,b.material_code
            ,'桌均' AS category_level2
            ,b.dine_in_one_table_use AS one_table_use
            ,CAST(t_day_qty AS DOUBLE) AS t_day_qty
            ,CAST(NULL AS DOUBLE) AS takeaway_forecast_today_qty
            ,b.dine_in_one_table_use -- 堂食每桌使用量
            ,a.forecast_today_table_qty
            ,b.dine_in_one_table_use * a.forecast_today_table_qty AS dine_in_forecast_today_qty
            ,b.dine_in_one_table_use * a.forecast_today_table_qty AS forecast_today_sales_quantity
            ,calc_inventory -- 消耗品计算日理论库存（不含今日到货）
    FROM    table_analysis a
    INNER JOIN (
        SELECT  shop_id
                ,material_code
                ,max(t_day_qty) AS t_day_qty
                ,max(CAST(one_table_use AS DOUBLE)) AS dine_in_one_table_use
                ,max(calc_inventory) as calc_inventory
        FROM    argo_2.dwd_small_start_inventory_df
        WHERE   ds = MAX_PT('argo_2.dwd_small_start_inventory_df')
        AND     lg LIKE '消耗品策略%'
        AND     one_table_use IS NOT NULL
        AND     category_level2 = '桌均'
        GROUP BY shop_id
                ,material_code
    ) b
    ON      a.pos_store_id = b.shop_id
)

-- 外卖今日预测消耗量
, takeaway_forecast_today as (
    SELECT  shop_id
        ,material_code
        ,MAX(category_level2) AS category_level2
        ,MAX(CAST(one_table_use AS DOUBLE)) AS one_table_use
        ,MAX(CAST(t_day_qty AS DOUBLE)) AS t_day_qty -- 外卖今日预测金额，千元口径
        ,MAX(CAST(t_day_qty AS DOUBLE) * CAST(one_table_use AS DOUBLE)) AS takeaway_forecast_today_qty -- 外卖今日预测消耗量
        ,CAST(NULL AS DOUBLE) AS dine_in_one_table_use
        ,CAST(NULL AS DOUBLE) AS forecast_today_table_qty
        ,CAST(NULL AS DOUBLE) AS dine_in_forecast_today_qty
        ,MAX(CAST(t_day_qty AS DOUBLE) * CAST(one_table_use AS DOUBLE)) AS forecast_today_sales_quantity
        ,max(calc_inventory) as calc_inventory -- 消耗品计算日理论库存（不含今日到货）
    FROM    argo_2.dwd_small_start_inventory_df
    WHERE   ds = MAX_PT('argo_2.dwd_small_start_inventory_df')
    AND     lg LIKE '消耗品策略%'
    AND     one_table_use is not null 
    AND     category_level2 <> '桌均'
    GROUP BY shop_id
            ,material_code
)


-- ######################################### 
-- 过滤今日预测异常值
-- 计算单位使用量分位数（用于异常值处理）
-- , one_table_use_stats as (
--     SELECT  material_code
--             ,PERCENTILE_CONT(CAST(one_table_use AS DOUBLE), 0.25) AS p25
--             ,PERCENTILE_CONT(CAST(one_table_use AS DOUBLE), 0.75) AS p75
--     FROM    argo_2.dwd_small_start_inventory_df
--     WHERE   ds = '${today}'
--     AND     lg LIKE '消耗品策略%'
--     AND     one_table_use is not null
--     AND     category_level2 <> '桌均'
--     GROUP BY material_code
-- )

-- -- 外卖今日预测消耗量（含异常值处理）
-- , takeaway_sale as (
--     SELECT  a.shop_id
--                 ,a.material_code
--                 ,a.category_level2
--                 ,CAST(a.t_day_qty AS DOUBLE) AS t_day_qty
--                 ,CAST(a.one_table_use AS DOUBLE) AS one_table_use
--                 ,LEAST(b.p75 + 1.5 * (b.p75 - b.p25), CAST(a.one_table_use AS DOUBLE)) AS one_table_use_capped
--                 ,calc_inventory -- 消耗品理论库存
--         FROM    argo_2.dwd_small_start_inventory_df a
--         LEFT JOIN one_table_use_stats b
--                 ON a.material_code = b.material_code
--         WHERE   a.ds = '${today}'
--         AND     a.lg LIKE '消耗品策略%'
--         AND     a.one_table_use is not null
--         AND     a.category_level2 <> '桌均'
-- )

-- , takeaway_forecast_today as (
--     SELECT  shop_id
--         ,material_code
--         ,MAX(category_level2) AS category_level2
--         ,MAX(one_table_use_capped) AS one_table_use
--         -- 外卖今日预测金额，千元口径
--         ,MAX(t_day_qty) AS t_day_qty
--         -- 外卖今日预测消耗量
--         ,MAX(t_day_qty * one_table_use_capped) AS takeaway_forecast_today_qty
--         ,CAST(NULL AS DOUBLE) AS dine_in_one_table_use
--         ,CAST(NULL AS DOUBLE) AS forecast_today_table_qty
--         ,CAST(NULL AS DOUBLE) AS dine_in_forecast_today_qty
--         ,MAX(t_day_qty * one_table_use_capped) AS forecast_today_sales_quantity
--         ,max(calc_inventory) as calc_inventory
--     FROM    takeaway_sale a
--     GROUP BY shop_id
--             ,material_code
-- )
-- ###########################################################

-- 合并堂食今日预测消耗、外卖今日预测消耗
, t_day_forecast as (
    SELECT  pos_store_id
            ,material_code
            -- ,MAX(category_level2) AS category_level2
            -- ,MAX(CAST(one_table_use AS DOUBLE)) AS one_table_use
            -- ,MAX(nvl(t_day_qty,0)) AS t_day_qty
            ,MAX(nvl(calc_inventory,0)) as calc_inventory
            ,SUM(NVL(forecast_today_sales_quantity,0)) AS forecast_today_sales_quantity
            ,CAST(NULL AS DOUBLE) AS today_sales_quantity
            ,CAST(NULL AS DOUBLE) AS today_sales_ratio
            ,CAST(NULL AS DOUBLE) AS today_sales_growth_rate
            ,CAST(NULL AS DOUBLE) AS today_sales_change
            ,CAST(NULL AS DOUBLE) AS today_sales_deviation_rate
    FROM    (
        SELECT  pos_store_id
                ,material_code
                -- ,category_level2
                -- ,one_table_use
                -- ,t_day_qty
                ,forecast_today_sales_quantity
                ,calc_inventory
        FROM    dine_in_forecast_today
        UNION ALL
        SELECT  shop_id AS pos_store_id
                ,material_code
                -- ,category_level2
                -- ,one_table_use
                -- ,t_day_qty
                ,forecast_today_sales_quantity
                ,calc_inventory
        FROM    takeaway_forecast_today
    ) t
    GROUP BY pos_store_id
            ,material_code
)

-- 2. 今日缺口
,unit AS (
    SELECT 
        material_unit_code,material_unit_name,material_code,unit_denominator ,
        unit_molecule,material_base_unit_code,material_base_unit_name
    FROM argo_2.dwd_jxc_scm_material_unit_base_df
    WHERE ds = MAX_PT('argo_2.dwd_jxc_scm_material_unit_base_df')
)

-- 今日到货
,today_ship_num AS (
    SELECT 
        d.pos_store_id
        ,b.sap_product_code AS material_code
        ,SUM(b.real_ship_num * c.unit_molecule / c.unit_denominator) AS real_ship_num_base
    FROM (
        SELECT  
            order_code
            ,customer_code
            ,create_time
            ,receiver_time
            ,product_num
            ,TO_CHAR(create_time,'yyyymmdd') AS create_day
        FROM udi.ods_supc_gyl_t_hi_order_hh_df 
        WHERE ds = MAX_PT('udi.ods_supc_gyl_t_hi_order_hh_df')
        -- where ds = '${today}'
            and hh = '${hour}'
          AND TO_CHAR(receiver_time,'yyyymmdd') = '${today}'
          AND HOUR(receiver_time) <= ${hour}
          AND order_status <> 'cancel'
        GROUP BY order_code
                ,customer_code
                ,create_time
                ,receiver_time
                ,product_num
    ) a
    INNER JOIN (
        SELECT  
            order_code
            ,sap_product_code
            ,CAST(real_ship_num AS DOUBLE) AS real_ship_num
            ,unit_no
        FROM udi.ods_supc_gyl_t_hi_order_item_hh_df 
        WHERE ds = MAX_PT('udi.ods_supc_gyl_t_hi_order_item_hh_df')
        -- where ds = '${today}'
        and hh = '${hour}'
          AND item_status <> 'cancel'
          AND real_ship_num > 0
          AND TO_CHAR(last_modifier_time,'yyyymmdd') = '${today}'
        GROUP BY order_code
                ,sap_product_code
                ,real_ship_num
                ,unit_no
    ) b 
        ON a.order_code = b.order_code
    LEFT JOIN unit c 
        ON b.unit_no = c.material_unit_code 
       AND b.sap_product_code = c.material_code
    INNER JOIN (
        SELECT pos_store_id ,customer_code
        FROM argo_2.ads_algo_gyl_base_organization_day_df
        WHERE ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
    ) d 
        ON a.customer_code = d.customer_code
    GROUP BY d.pos_store_id
            ,b.sap_product_code
)

,material_recommend AS (
    SELECT 
        a.data_id
        ,a.shop_id
        ,a.store_name
        ,a.material_code
        ,a.material_name,
        a.sell_num_avg_tomorrow
        ,a.trans_inventory_today,
        a.parent_category_name
        ,a.parent_category_id
        ,a.sell_num_avg_sellday,
        a.category_name
        ,a.category_id
        ,a.material_base_unit_code
        ,a.material_base_unit_name
        ,open_unit_code
        ,open_unit_name
        ,business_type,sell_num_avg_today
        ,t_one_refer_order
        ,t_set_refer_order
        ,recent_ship_num,wastage
        , final_date
    FROM 
        argo_2.ads_algo_material_recommend_check_df a
    INNER JOIN (
        select pos_store_id,material_code,get_json_object(unit_no,'$.1') as open_unit_code,
            get_json_object(unit_name,'$.1') as open_unit_name
        from argo_2.dwd_algo_material_strategy_optimize_df
        where ds = MAX_PT('argo_2.dwd_algo_material_strategy_optimize_df') 
        AND get_json_object(unit_no,'$.1') IS NOT NULL
    )b on a.shop_id=b.pos_store_id and a.material_code=b.material_code
    INNER JOIN (
        select store_name from argo_2.src_argo_mid_store_df where ds=MAX_PT('argo_2.src_argo_mid_store_df') and take_date <='${today}'
    )c ON a.store_name=c.store_name
    WHERE ds = concat('${today}','11') 
    and wastage='是'
)

,today_gap as (
    SELECT a.shop_id as pos_store_id
        ,a.material_code
        ,a.material_name
        ,nvl(today_sales_quantity,0) AS today_sales_quantity
        ,nvl(forecast_today_sales_quantity,0) AS forecast_today_sales_quantity
        ,nvl(b.calc_inventory,0) + nvl(c.real_ship_num_base,0) AS available_stock
        ,nvl(today_sales_deviation_rate,0) AS today_sales_ratio
        ,nvl(today_sales_growth_rate,0) AS today_sales_growth_rate
        ,nvl(today_sales_change,0) AS today_sales_change
        ,nvl(forecast_today_sales_quantity,0) - nvl(b.calc_inventory,0) - nvl(c.real_ship_num_base,0) AS today_gap
    FROM material_recommend a
    INNER JOIN t_day_forecast b on a.shop_id = b.pos_store_id and a.material_code = b.material_code -- 只输出今日有预测消耗的物料
    LEFT JOIN today_ship_num c ON a.shop_id = c.pos_store_id AND a.material_code = c.material_code
)

-- ###########################################################
-- 过滤明日预测异常值
-- 明日销量参考量分位数（用于异常值处理）
-- ,sell_num_avg_tomorrow_stats AS (
--     SELECT  material_code
--             ,PERCENTILE_CONT(CAST(sell_num_avg_tomorrow AS DOUBLE), 0.25) AS p25
--             ,PERCENTILE_CONT(CAST(sell_num_avg_tomorrow AS DOUBLE), 0.75) AS p75
--     FROM    material_recommend
--     WHERE   sell_num_avg_tomorrow IS NOT NULL
--     GROUP BY material_code
-- )

-- ---- 明日缺口
-- ,tomorrow_gap AS (
--     SELECT  shop_id
--             ,store_name
--             ,material_code
--             ,material_name
--             ,sell_num_avg_tomorrow_capped AS sell_num_avg_tomorrow
--             ,trans_inventory_today
--             ,sell_num_avg_tomorrow_capped - trans_inventory_today AS tomorrow_gap
--     FROM (
--         SELECT  a.shop_id
--                 ,a.store_name
--                 ,a.material_code
--                 ,a.material_name
--                 ,CASE 
--                     WHEN b.p25 IS NULL OR b.p75 IS NULL THEN CAST(a.sell_num_avg_tomorrow AS DOUBLE)
--                     ELSE LEAST(b.p75 + 1.5 * (b.p75 - b.p25), CAST(a.sell_num_avg_tomorrow AS DOUBLE))
--                 END AS sell_num_avg_tomorrow_capped
--                 ,a.trans_inventory_today
--         FROM    material_recommend a
--         LEFT JOIN sell_num_avg_tomorrow_stats b
--                 ON a.material_code = b.material_code
--     ) t
-- )
-- ###########################################################

---- 菜品销量预测
,dish_sale_forecast AS (
    SELECT
        pos_store_id,
        material_code,
        biz_date,
        forecast_qty
    FROM (
        SELECT
            a.pos_store_id,
            a.material_code,
            a.biz_date,
            a.forecast_qty,
            ROW_NUMBER() OVER (
                PARTITION BY a.pos_store_id, a.material_code, a.biz_date
                ORDER BY a.forecast_qty DESC
            ) AS rn
        FROM argo_2.ads_forecast_dish_sale_data_df a
        WHERE a.ds = '${yesterday}'
        -- WHERE a.ds = 20260622
    ) t
    WHERE rn = 1
)


---- 明日缺口
,tomorrow_gap AS (
    SELECT shop_id
        ,store_name
        ,a.material_code
        ,material_name
        -- ,sell_num_avg_tomorrow
        ,forecast_qty as forecast_tomorrow_sales_quantity -- 消耗品预测
        ,trans_inventory_today
        ,forecast_qty-trans_inventory_today AS tomorrow_gap
    FROM material_recommend a 
    LEFT JOIN (select * 
            from dish_sale_forecast 
            where biz_date = TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),1,'dd'),'yyyymmdd') ) b 
    on a.shop_id = b.pos_store_id 
    and a.material_code = b.material_code 
)

---- 销售日缺口
,sellday_gap AS (
    SELECT a.data_id,b.shop_id,b.store_name,b.material_code,b.material_name,recommend as recommend_base,
        recommend*unit_molecule/unit_denominator as recommend,
        b.final_date
        ,d.forecast_qty  AS sellday_forecast_qty
        ,(d.forecast_qty - recommend*unit_molecule/unit_denominator) AS sellday_gap
    FROM (
        select a.data_id,recommend,recommend_unit
        from argo_2.dwd_seal_stock_extract_check_df_transfer a 
        WHERE ds=MAX_PT('argo_2.dwd_seal_stock_extract_check_df_transfer')
        -- AND type = 'experiment01' 
    ) a 
    INNER JOIN material_recommend b ON a.data_id = b.data_id
    LEFT JOIN unit e on b.open_unit_code = e.material_unit_code and b.material_code=e.material_code
    INNER JOIN dish_sale_forecast d 
    ON d.pos_store_id=b.shop_id 
    and b.material_code=d.material_code 
    and b.final_date=d.biz_date
)


--- 今日11点至当前时点 新增在途、取消在途
,afternoon_trans_inventory_chg AS (
    SELECT 
        shop_id,
        material_code,
        SUM(onthewaynum_increase) AS onthewaynum_increase,
        SUM(onthewaynum_decrease) AS onthewaynum_decrease
    FROM argo_2.dwd_jxc_afternoon_trans_inventory_chg_hf
    WHERE ds= '${todayhh}'
    GROUP BY shop_id, material_code
)
,total_gap as (
    SELECT 
        a.shop_id,
        a.store_name,
        a.material_code,
        a.material_name,
        a.parent_category_name,
        a.parent_category_id,
        a.category_name,a.category_id,
        recent_ship_num AS recent_order_quantity,
        nvl(b.today_gap,0) today_gap,
        nvl(b.today_sales_quantity,0) today_sales_quantity, 
        nvl(b.forecast_today_sales_quantity,0) forecast_today_sales_quantity,
        nvl(b.available_stock,0) today_available_stock,
        nvl(b.today_sales_ratio,0) today_sales_ratio,
        nvl(b.today_sales_growth_rate,0) today_sales_growth_rate,
        nvl(b.today_sales_change,0) today_sales_change,
        nvl(c.tomorrow_gap,0) tomorrow_gap,
        nvl(c.forecast_tomorrow_sales_quantity,0) forecast_tomorrow_sales_quantity,
        nvl(c.trans_inventory_today,0) today_trans_inventory,
        nvl(d.sellday_gap,0) sellday_gap,
        nvl(d.sellday_forecast_qty,0) sellday_forecast_qty,
        nvl(d.recommend,0) today_recommend,
        0 as total_abnormal_gap,  --- 消耗品不考虑异常情况产生量
        '{}' as total_abnormal_gap_detail_json, --- 消耗品不考虑异常情况产生量
        nvl(g.onthewaynum_increase,0) afternoon_increase_trans_inventory, 
        nvl(g.onthewaynum_decrease,0) afternoon_decrease_trans_inventory, 
        nvl(b.today_gap,0)+nvl(c.tomorrow_gap,0)+nvl(d.sellday_gap,0)+0-nvl(g.onthewaynum_increase,0) AS total_gap,
        (nvl(b.today_gap,0)+nvl(c.tomorrow_gap,0)+nvl(d.sellday_gap,0)+0-nvl(g.onthewaynum_increase,0))* unit_denominator/unit_molecule AS need_replenish_quantity_tmp,
        a.material_base_unit_code,
        f.material_base_unit_name,
        a.open_unit_code,
        f.material_unit_name,
        a.business_type,
        sell_num_avg_today,t_one_refer_order,t_set_refer_order
        ,unit_denominator,unit_molecule
    FROM material_recommend a 
    INNER JOIN today_gap b ON a.shop_id=b.pos_store_id and a.material_code=b.material_code  -- 只输出今日有预测消耗的物料
    LEFT JOIN tomorrow_gap c ON a.shop_id=c.shop_id and a.material_code=c.material_code
    LEFT JOIN sellday_gap d ON a.shop_id=d.shop_id and a.material_code=d.material_code
    LEFT JOIN unit f ON a.material_code=f.material_code and a.open_unit_code=f.material_unit_code
    LEFT JOIN afternoon_trans_inventory_chg g ON a.material_code=g.material_code and a.shop_id=g.shop_id
)

,need_replenish_quantity as (
    SELECT *,
        case 
            when parent_category_name in ('冷冻')  
                then if(need_replenish_quantity_tmp<1,CEIL(need_replenish_quantity_tmp),CEIL(need_replenish_quantity_tmp))
            when parent_category_name in ('常温','底料','粮油干货')  
                then if(need_replenish_quantity_tmp<0.5,FLOOR(need_replenish_quantity_tmp),CEIL(need_replenish_quantity_tmp))
            else if(need_replenish_quantity_tmp<0.4, FLOOR(need_replenish_quantity_tmp),CEIL(need_replenish_quantity_tmp)) end need_replenish_quantity
    FROM total_gap
    -- where forecast_today_sales_quantity > 0 -- 只输出今日有预测消耗的物料
)

--- 同一门店同一物料可能存在多条记录（不同单位），按照缺口数量最大原则去重，优先保留大单位
,need_replenish_quantity_dedup as (
    SELECT * 
    FROM (
        SELECT
            a.*,
            ROW_NUMBER() OVER (
                PARTITION BY shop_id, material_code
                ORDER BY need_replenish_quantity DESC, total_gap DESC
            ) AS rn
        FROM need_replenish_quantity a
    ) t
    WHERE rn = 1
)

INSERT OVERWRITE TABLE argo_2.dws_jxc_secondary_replenishment_wastage_df PARTITION(ds='${todayhh}')
SELECT 
    a.shop_id,
    a.store_name,
    a.material_code,
    a.material_name,
    a.parent_category_name,
    a.parent_category_id,
    a.category_name,a.category_id,
    recent_order_quantity,
    today_gap,
    today_sales_quantity, 
    forecast_today_sales_quantity,
    today_available_stock,
    today_sales_ratio,
    today_sales_growth_rate,
    today_sales_change,
    tomorrow_gap,
    forecast_tomorrow_sales_quantity,
    today_trans_inventory,
    sellday_gap,
    sellday_forecast_qty,
    today_recommend,
    total_abnormal_gap,
    total_abnormal_gap_detail_json,
    total_gap,
    need_replenish_quantity,
    a.material_base_unit_code,
    open_unit_code,
    a.business_type,
    sell_num_avg_today,t_one_refer_order,t_set_refer_order,
    material_unit_name,
    material_base_unit_name,
    afternoon_increase_trans_inventory,
    afternoon_decrease_trans_inventory
FROM need_replenish_quantity_dedup a
;

-- CREATE TABLE IF NOT EXISTS argo_2_dev.dws_jxc_secondary_replenishment_wastage_df(
-- 	 shop_id STRING COMMENT '门店ID',
-- 	 store_name STRING COMMENT '门店名称',
-- 	 material_code STRING COMMENT '物料编码',
-- 	 material_name STRING COMMENT '物料名称',
-- 	 parent_category_name STRING COMMENT '父品类名称',
-- 	 parent_category_id STRING COMMENT '父品类ID',
-- 	 category_name STRING COMMENT '品类名称',
-- 	 category_id STRING COMMENT '品类ID',
-- 	 recent_order_quantity DOUBLE COMMENT '最近订单量',
-- 	 today_gap DOUBLE COMMENT '今日缺口',
-- 	 today_sales_quantity DOUBLE COMMENT '今日销售量',
-- 	 forecast_today_sales_quantity DOUBLE COMMENT '预测销售量',
-- 	 today_available_stock DOUBLE COMMENT '今日实际库存',
-- 	 today_sales_ratio DOUBLE COMMENT '销售比例',
-- 	 today_sales_growth_rate DOUBLE COMMENT '销售增长率',
-- 	 today_sales_change DOUBLE COMMENT '销售变化量',
-- 	 tomorrow_gap DOUBLE COMMENT '明日缺口',
-- 	 forecast_tomorrow_sales_quantity DOUBLE COMMENT '明日预测销售量',
-- 	 today_trans_inventory DOUBLE COMMENT '今日在途库存',
-- 	 sellday_gap DOUBLE COMMENT '销售日缺口',
-- 	 sellday_forecast_qty DOUBLE COMMENT '销售日预测销售量',
-- 	 today_recommend DOUBLE COMMENT '推荐量',
-- 	 total_abnormal_gap DOUBLE COMMENT '异常缺口总量',
-- 	 total_abnormal_gap_detail_json STRING COMMENT '缺口详情JSON',
-- 	 total_gap DOUBLE COMMENT '总缺口',
-- 	 need_replenish_quantity DOUBLE COMMENT '需补货数量',
-- 	 material_base_unit_code STRING COMMENT '物料基本单位编码',
-- 	 recommendunit STRING COMMENT '开货单位',
-- 	 business_type STRING COMMENT '是否直送',
-- 	 sell_num_avg_today STRING COMMENT '参考销量',
-- 	 t_one_refer_order STRING COMMENT '单物料参考订货',
-- 	 t_set_refer_order STRING COMMENT '物料集参考订货',
-- 	 material_unit_name STRING COMMENT '开货单位名称',
-- 	 material_base_unit_name STRING COMMENT '基本单位名称',
-- 	 afternoon_increase_trans_inventory DOUBLE COMMENT '11点至当前时间新增在途',
-- 	 afternoon_decrease_trans_inventory DOUBLE COMMENT '11点至当前时间取消在途'
-- ) 
-- PARTITIONED BY (ds STRING COMMENT '分区日期') STORED AS aliorc 
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='消耗品二次补货物料缺口汇总表');
