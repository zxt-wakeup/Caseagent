--@exclude_input=argo_2.ads_algo_gyl_base_organization_day_df
--@exclude_input=udi.ods_supc_gyl_t_hi_order_hh_df
--@exclude_input=udi.ods_supc_gyl_t_hi_order_item_hh_df
--@exclude_input=argo_2_dev.dwd_jxc_order_store_material_price_df
--@exclude_input=argo_2.dwd_dish_status_df
--odps sql 
--********************************************************************--
--创建时间:2026-05-28 19:42:49
--创建者:张文修-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
-- set odps.sql.type.system.odps2 = true;

-- 1. 数据过滤
--- 过滤条件1:选择可售菜品
WITH dish_status AS (
    SELECT distinct material_code, pos_store_id 
    from argo_2.dwd_dish_status_df 
    WHERE   ds = '${bizdate}'
    and is_sale = 'Y'
    and is_delete = 'N'
    and dish_unicode <> '0000000000'
)

--- 过滤条件2:门店bizdate最近30日有订货
,earliest_date AS (
    SELECT TO_CHAR(DATEADD(TO_DATE(MIN(ds), 'yyyymmdd'),1,'dd'),'yyyymmdd') AS min_ds 
    FROM udi.ods_supc_gyl_t_hi_order_item_hh_df
)

,shop_order_base_raw AS (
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
        a.sap_product_code AS material_code
    FROM shop_order_base_raw a
    LEFT JOIN store_base b
    ON a.customer_code = b.customer_code
    WHERE REPLACE(SUBSTR(a.create_time, 1, 10), '-', '') between TO_CHAR(DATEADD(TO_DATE('${today}', 'yyyymmdd'), -30, 'dd'), 'yyyymmdd') and '${bizdate}'
    GROUP BY b.customer_code, b.pos_store_id, a.sap_product_code
)

-- ,shop_order_base AS (
-- SELECT
--     pos_store_id,
--     material_code, 
--     min(REPLACE(SUBSTR(create_time, 1, 10), '-', '')) AS create_date,
--     COUNT(*) AS cnt
-- FROM argo_2_dev.dwd_jxc_order_store_material_price_df
-- WHERE ds = GREATEST('20260502', '${bizdate}')
--   AND store_code IS NOT NULL
--   AND material_code IS NOT NULL
--   AND REPLACE(SUBSTR(create_time, 1, 10), '-', '') >=TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'),-30,'dd'),'yyyymmdd')
--   AND REPLACE(SUBSTR(create_time, 1, 10), '-', '') < TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'),-1,'dd'),'yyyymmdd')
-- GROUP BY
--     pos_store_id, material_code
-- ORDER BY
--     pos_store_id, material_code
-- )

-- 在聚合前，基于门店可售卖商品、近30天有订货条件，再次过滤条目（兜底）
,focus_result AS (
    SELECT  db.*
    -- from argo_2_dev.dwd_jxc_store_material_data_base_df db  --- 历史回刷数据用测试表
    from argo_2.dwd_jxc_store_material_data_base_df db  --- 实时计算用生产表
    inner join dish_status ds 
    on db.pos_store_id = ds.pos_store_id 
    and db.material_code = ds.material_code 
    inner join shop_order_base sob
    on      sob.pos_store_id = db.pos_store_id
    and     sob.material_code = db.material_code
    where   db.ds = '${bizdate}'   
)

--- 没有material_group_id的用material_code填充
,focus_result_adj AS (
     SELECT
            material_code,
            material_name,
            sku_code,
            material_group_id,
            replace_material_names,
            replace_materials,
            parent_category_name,
            category_name,
            wastage_material_flag,
            storage_mode_label,
            material_base_unit_name,
            material_unit_name,
            area,
            customer_code,
            pos_store_id,
            store_code,
            store_name,
            bp_days,
            leading_time,
            NVL(sales_amount,0) as sales_amount,
            NVL(sales_money,0) as sales_money,
            CASE
                WHEN NVL(begin_available_stock, 0) < 0 THEN 0 -- 负库存置0
                ELSE NVL(begin_available_stock, 0)
            END AS begin_available_stock,
            CASE
                WHEN NVL(begin_available_stock_money, 0) < 0 THEN 0 -- 负库存置0
                ELSE NVL(begin_available_stock_money, 0)
            END AS begin_available_stock_money,
            NVL(receive_amount,0) as receive_amount,
            NVL(receive_money,0) as receive_money,
            NVL(return_amount,0) as return_amount,
            NVL(return_money,0) as return_money,

            NVL(sellout_numerator,0) as sellout_numerator,
            NVL(sellout_denominator,0) as sellout_denominator,
            sellout_rate,
            sellout_dish,
            sellout_hours,     

            CASE when material_group_id is null then nvl(sellout_numerator,0) else nvl(replace_sellout_numerator,0) end AS replace_sellout_numerator,   
            replace_sellout_denominator,
            replace_sellout_rate,
            turnover,

            NVL(actual_delivery_qty,0) as actual_delivery_qty,
            NVL(plan_delivery_qty,0) as plan_delivery_qty,
            cover_numerator,
            cover_denominator,
            cover_rate,
            algo_acceptance_numerator,
            algo_acceptance_denominator,
            algo_acceptance_rate,
            automation_numerator,
            automation_denominator,
            automation_rate,

            NVL(forecast_t1,0) as forecast_t1,
            t1_forecast_bias,
            NVL(forecast_t2,0) as forecast_t2,
            t2_forecast_bias,

            NVL(order_date_recommend_base_unit,0) as order_date_recommend_base_unit,
            NVL(order_date_recommend_unit,0) as order_date_recommend_unit,
            NVL(order_date_real_order_base_unit,0) as order_date_real_order_base_unit,
            NVL(order_date_real_order_unit,0) as order_date_real_order_unit,
            last_order_date,
            adjust_price,
            unit_price,
            material_unit_molecule,
            material_unit_denominator,
            prov_name,
            city_name,
            mid_store_flag,
            is_sale_dish,
            
            NVL(expire_amount,0) as expire_amount,
            NVL(expire_money,0) as expire_money,
            NVL(borrow_amount,0) as borrow_amount,
            NVL(borrow_money,0) as borrow_money,

            ds,
            nvl(material_group_id,material_code) as material_group_id_adj            
    from focus_result fr
)

--- 2.维度聚合(门店-一级分类-温层-是否消耗品-物料组)
,material_group_agg AS (
    SELECT
        customer_code,
        pos_store_id,
        store_code,
        max(store_name) as store_name,
        max(prov_name) as prov_name,
        max(city_name) as city_name,
        max(mid_store_flag) as mid_store_flag,

        material_group_id_adj,
        parent_category_name,
        max(category_name) as category_name,
        max(is_sale_dish) as is_sale_dish,
        count(distinct material_code) as material_cnt,

        wastage_material_flag,
        storage_mode_label,
        MAX(material_base_unit_name) AS material_base_unit_name,
        MAX(material_unit_name) AS material_unit_name,
        MAX(area) AS area,
        MAX(bp_days) AS bp_days,
        MAX(leading_time) AS leading_time,

        SUM(sales_amount) AS sales_amount,
        SUM(sales_money) AS sales_money,
        SUM(begin_available_stock) AS begin_available_stock,
        SUM(begin_available_stock_money) AS begin_available_stock_money,
        SUM(receive_amount) AS receive_amount,
        SUM(receive_money) AS receive_money,
        SUM(return_amount) AS return_amount,
        SUM(return_money) AS return_money,

        min(sellout_numerator) as sellout_numerator,
        1 as sellout_denominator,
        min(sellout_denominator)  as sellout_rate,

        min(replace_sellout_numerator) as replace_sellout_numerator,
        1 as replace_sellout_denominator,
        min(replace_sellout_numerator) as replace_sellout_rate,
        
        sum(begin_available_stock)/sum(sales_amount) as turnover,
        
        sum(actual_delivery_qty) as actual_delivery_qty,
        sum(plan_delivery_qty) as plan_delivery_qty,
        
        max(cover_numerator) as cover_numerator,
        1 as cover_denominator,
        max(cover_numerator) as cover_rate,

        max(algo_acceptance_numerator) as algo_acceptance_numerator,
        1 as algo_acceptance_denominator,
        max(algo_acceptance_numerator) as algo_acceptance_rate,

        max(automation_numerator) as automation_numerator,
        1 as automation_denominator,
        max(automation_numerator) as automation_rate,

        sum(forecast_t1) as forecast_t1,
        AVG(t1_forecast_bias) as t1_forecast_bias,
        sum(forecast_t2) as forecast_t2,
        AVG(t2_forecast_bias) as t2_forecast_bias,

        sum(order_date_recommend_base_unit) as order_date_recommend_base_unit,
        sum(order_date_recommend_unit) as order_date_recommend_unit,

        sum(order_date_real_order_base_unit) as order_date_real_order_base_unit,
        sum(order_date_real_order_unit) as order_date_real_order_unit,

        max(last_order_date) as last_order_date,

        sum(expire_amount) as expire_amount,
        sum(expire_money) as expire_money,

        sum(borrow_amount) as borrow_amount,
        sum(borrow_money) as borrow_money,

        ds

    FROM focus_result_adj
    GROUP BY
        customer_code,
        pos_store_id,
        store_code,
        material_group_id_adj,
        parent_category_name,
        storage_mode_label,
        wastage_material_flag,
        ds
)

--- 2.维度聚合(门店-一级分类-温层-是否消耗品)
,agg as (
SELECT  
        customer_code,
        pos_store_id,
        store_code,
        max(store_name) as store_name,
        max(prov_name) as prov_name,
        max(city_name) as city_name,
        max(area) as area, 
        max(mid_store_flag) as mid_store_flag

        ,parent_category_name
        ,storage_mode_label
        ,wastage_material_flag

        ,sum(material_cnt) as material_cnt

        ,SUM(NVL(sales_amount,0)) as sales_amount
        ,SUM(NVL(sales_money,0)) as sales_money
        ,SUM(NVL(begin_available_stock,0)) as begin_available_stock
        ,SUM(NVL(begin_available_stock_money,0)) as begin_available_stock_money
        ,SUM(NVL(receive_amount,0)) as receive_amount
        ,SUM(NVL(receive_money,0)) as receive_money
        ,SUM(NVL(return_amount,0)) as return_amount
        ,SUM(NVL(return_money,0)) as return_money

        ,SUM(NVL(expire_amount,0)) as expire_amount
        ,SUM(NVL(expire_money,0)) as expire_money
        ,SUM(NVL(borrow_amount,0)) as borrow_amount
        ,SUM(NVL(borrow_money,0)) as borrow_money 

        -- ,SUM(NVL(sellout_numerator,0)) as sellout_numerator
        -- ,SUM(NVL(sellout_denominator,0)) as sellout_denominator
        ,SUM(NVL(replace_sellout_numerator,0)) as sellout_numerator
        ,SUM(NVL(replace_sellout_denominator,0)) as sellout_denominator
        ,SUM(NVL(replace_sellout_numerator,0)) / SUM(NVL(replace_sellout_denominator,0)) as sellout_rate

        ,SUM(NVL(begin_available_stock_money,0))/SUM(NVL(sales_money,0)) as turnover

        ,SUM(NVL(actual_delivery_qty,0)) as actual_delivery_qty
        ,SUM(NVL(plan_delivery_qty,0)) as plan_delivery_qty

        ,SUM(NVL(cover_numerator,0)) as cover_numerator
        ,SUM(NVL(cover_denominator,0)) as cover_denominator
        ,SUM(NVL(cover_numerator,0))/SUM(NVL(cover_denominator,0)) as cover_rate

        ,SUM(NVL(algo_acceptance_numerator,0)) as algo_acceptance_numerator
        ,SUM(NVL(algo_acceptance_denominator,0)) as algo_acceptance_denominator
        ,SUM(NVL(algo_acceptance_numerator,0)) / SUM(NVL(algo_acceptance_denominator,0)) as algo_acceptance_rate


        ,SUM(NVL(automation_numerator,0)) as automation_numerator
        ,SUM(NVL(automation_denominator,0)) as automation_denominator
        ,SUM(NVL(automation_numerator,0)) / SUM(NVL(automation_denominator,0)) as automation_rate

        ,SUM(NVL(forecast_t1,0)) as forecast_t1
        ,AVG(t1_forecast_bias) as t1_forecast_bias
        ,SUM(NVL(forecast_t2,0)) as forecast_t2
        ,AVG(t2_forecast_bias) as t2_forecast_bias

        ,SUM(NVL(order_date_recommend_base_unit,0)) as order_date_recommend_base_unit
        ,SUM(NVL(order_date_recommend_unit,0)) as order_date_recommend_unit
        ,SUM(NVL(order_date_real_order_base_unit,0)) as order_date_real_order_base_unit
        ,SUM(NVL(order_date_real_order_unit,0)) as order_date_real_order_unit

        ,'${bizdate}' AS biz_date

from material_group_agg
group by ds 
        ,customer_code
        , pos_store_id
        , store_code
        , parent_category_name
        , storage_mode_label
        , wastage_material_flag
)

INSERT overwrite TABLE argo_2.dwd_jxc_store_material_agg_data_base_df partition(ds='${bizdate}')  
select * from agg
;

-- select biz_date, SUM(sellout_numerator) as sellout_numerator,
--             SUM(sellout_denominator) as sellout_denominator,
--          SUM(sellout_numerator)/ SUM(sellout_denominator) as sellout_rate
--          , count(*) as total_cnt 
--          , sum(expire_amount) as expire_amount
--          , sum(borrow_amount) as borrow_amount
-- from agg
-- group by biz_date 
-- order by biz_date 
-- ;

-- select ds,count(distinct store_code), sum(wastage_material_flag), sum(begin_available_stock_money), sum(sales_money), sum(begin_available_stock_money)/sum(sales_money)
-- FROM argo_2.dwd_jxc_store_material_agg_data_base_df
-- WHERE ds >= '${bizdate}'
-- -- and mid_store_flag = 1 
-- and store_name like '%北京七十二%'
-- and wastage_material_flag = 0 
-- group by ds 




-- CREATE TABLE IF NOT EXISTS argo_2_dev.dwd_jxc_store_material_agg_data_base_df (
--     customer_code                       STRING  COMMENT '客户编码',
--     pos_store_id                        STRING  COMMENT 'POS门店ID',
--     store_code                          STRIN3G  COMMENT '门店编码',
--     store_name                          STRING  COMMENT '门店名称',
--     prov_name                           STRING  COMMENT '省份',
--     city_name                           STRING  COMMENT '城市',
--     area                                STRING  COMMENT '大仓',
--     mid_store_flag                      BIGINT  COMMENT '中台门店标识',
--     parent_category_name                STRING  COMMENT '一级名称',
--     storage_mode_label                  STRING  COMMENT '温层',
--     wastage_material_flag               BIGINT  COMMENT '消耗品标识',
--     material_cnt                        BIGINT  COMMENT '物料数',
--     sales_amount                        DOUBLE  COMMENT '销售出库数量',
--     sales_money                         DOUBLE  COMMENT '销售出库金额',
--     begin_available_stock               DOUBLE  COMMENT '期初可用库存',
--     begin_available_stock_money         DOUBLE  COMMENT '期初可用库存金额',
--     receive_amount                      DOUBLE  COMMENT '到货数量',
--     receive_money                       DOUBLE  COMMENT '到货金额',
--     return_amount                       DOUBLE  COMMENT '退货数量',
--     return_money                        DOUBLE  COMMENT '退货金额',
--     expire_amount                       DOUBLE  COMMENT '过期数量',
--     expire_money                        DOUBLE  COMMENT '过期金额',
--     borrow_amount                       DOUBLE  COMMENT '借货数量',
--     borrow_money                        DOUBLE  COMMENT '借货金额',
--     sellout_numerator                   DOUBLE  COMMENT '缺货分子',
--     sellout_denominator                 DOUBLE  COMMENT '缺货分母',
--     sellout_rate                        DOUBLE  COMMENT '缺货率',
--     turnover                            DOUBLE  COMMENT '周转天数',
--     actual_delivery_qty                 DOUBLE  COMMENT '实际到货数量',
--     plan_delivery_qty                   DOUBLE  COMMENT '计划到货数量',
--     cover_numerator                     DOUBLE  COMMENT '物料覆盖分子',
--     cover_denominator                   DOUBLE  COMMENT '物料覆盖分母',
--     cover_rate                          DOUBLE  COMMENT '物料覆盖率',
--     algo_acceptance_numerator           DOUBLE  COMMENT '推荐开货采纳分子',
--     algo_acceptance_denominator         DOUBLE  COMMENT '推荐开货采纳分母',
--     algo_acceptance_rate                DOUBLE  COMMENT '推荐开货采纳率',
--     automation_numerator                DOUBLE  COMMENT '自动化率分子',
--     automation_denominator              DOUBLE  COMMENT '自动化率分母',
--     automation_rate                     DOUBLE  COMMENT '自动化率',
--     forecast_t1                         DOUBLE  COMMENT 'T-1预测量',
--     t1_forecast_bias                    DOUBLE  COMMENT 'T-1预测偏差',
--     forecast_t2                         DOUBLE  COMMENT 'T-2预测量',
--     t2_forecast_bias                    DOUBLE  COMMENT 'T-2预测偏差',
--     order_date_recommend_base_unit      DOUBLE  COMMENT 'T-2算法开货量-基础单位',
--     order_date_recommend_unit           DOUBLE  COMMENT 'T-2算法开货量-订货单位',
--     order_date_real_order_base_unit     DOUBLE  COMMENT 'T-2实际开货量-基础单位',
--     order_date_real_order_unit          DOUBLE  COMMENT 'T-2实际开货量-订货单位'
-- )
-- COMMENT '门店物料基础数据聚合底表'
-- PARTITIONED BY (
--     ds STRING COMMENT '业务日期yyyymmdd'
-- );



-- SELECT
--     1 as newrese,
--     '${bizdate}' AS ds,
--     SUM(sellout_numerator) as sellout_numerator,
--     SUM(sellout_denominator) as sellout_denominator,
--     SUM(sellout_numerator) / SUM(sellout_denominator) AS rate,
--     SUM(CASE WHEN sales_amount > 0 THEN 1 ELSE 0 END) AS cnt,
--     count(*) as total_cnt,
--     sum(begin_available_stock) as begin_available_stock,
--     sum(sales_amount) as sales_amount
--     -- FROM agg 
-- FROM argo_2_dev.dwd_jxc_store_material_agg_data_base_df
-- WHERE ds = '${bizdate}'

-- UNION ALL

-- SELECT
--     0 as newrese,
--     '${bizdate}' AS ds,
--     SUM(sellout_numerator) as sellout_numerator,
--     SUM(sellout_denominator) as sellout_denominator,
--     SUM(sellout_numerator) / SUM(sellout_denominator) AS rate,
--     SUM(CASE WHEN sales_amount > 0 THEN 1 ELSE 0 END) AS cnt,
--     count(*) as total_cnt,
--     sum(begin_available_stock) as begin_available_stock,
--     sum(sales_amount) as sales_amount
-- FROM argo_2.dwd_jxc_store_material_agg_data_base_df
-- WHERE ds = '${bizdate}'

-- UNION ALL

-- SELECT
--     0 as newres,
--     '20260531' AS ds,
--     SUM(sellout_numerator) as sellout_numerator,
--     SUM(sellout_denominator) as sellout_denominator,
--     SUM(sellout_numerator) / SUM(sellout_denominator) AS rate,
--     SUM(CASE WHEN sales_amount > 0 THEN 1 ELSE 0 END) AS cnt,
--     count(*) as total_cnt,
--     sum(begin_available_stock) as begin_available_stock,
--     sum(sales_amount) as sales_amount
-- FROM argo_2.dwd_jxc_store_material_agg_data_base_df
-- WHERE ds = '20260531'
-- ;

-- select ds, SUM(sellout_numerator) as sellout_numerator,
--             SUM(sellout_denominator) as sellout_denominator,
--          SUM(sellout_numerator)/ SUM(sellout_denominator) as sellout_rate
--          , count(*) as total_cnt 
--          , sum(expire_amount) as expire_amount
--          , sum(borrow_amount) as borrow_amount
-- from argo_2.dwd_jxc_store_material_agg_data_base_df
-- where ds >= '${bizdate}'
-- -- and pos_store_id = 'C13352C28C000000A60000000016E000'
-- -- and parent_category_name = '保鲜'
-- -- and storage_mode_label = '冷藏'
-- -- and wastage_material_flag = 0
-- group by ds 
-- order by ds 
-- ;


-- select ds, storage_mode_label, parent_category_name
--         , sum(sellout_numerator) as sellout_numerator
--         , sum(sellout_denominator) as sellout_denominator 
-- from argo_2.dwd_jxc_store_material_agg_data_base_df
-- WHERE ds >= '${bizdate}'
-- and pos_store_id = 'C13352C28C000000A60000000016E000'
-- group by parent_category_name, storage_mode_label, ds  
-- order by parent_category_name, ds 


-- select ds
--         , sum(sellout_numerator) as sellout_numerator
--         , sum(sellout_denominator) as sellout_denominator
--         , sum(sellout_numerator)/sum(sellout_denominator) as sellout_rt 
-- from argo_2.dwd_jxc_store_material_agg_data_base_df
-- WHERE ds >= '${bizdate}'
-- group by ds 
-- order by ds 

-- with 
-- table1 as (
--     select store_name, store_code, 
--             parent_category_name, storage_mode_label, wastage_material_flag,
--             cover_numerator, cover_denominator, sellout_numerator, sellout_denominator, 
--             begin_available_stock_money, sales_money
--     from argo_2.dwd_jxc_store_material_agg_data_base_df
--     WHERE ds = '${bizdate}'
--     and store_name like '%北京一百零五店%'
-- )

-- ,table2 as (
--     select store_name, store_code, 
--             parent_category_name, storage_mode_label, wastage_material_flag, 
--             cover_numerator as cover_numerator_new, cover_denominator as cover_denominator_new, sellout_numerator as sellout_numerator_new, sellout_denominator as sellout_denominator_new,
--             begin_available_stock_money as begin_available_stock_money_new, sales_money as sales_money_new
--     from argo_2.dwd_jxc_store_material_agg_data_base_df
--     WHERE ds = '${today}'
--     and store_name like '%北京一百零五店%'
-- )

-- select a.store_name, a.store_code, 
--         a.parent_category_name, a.storage_mode_label, a.wastage_material_flag, 
--         begin_available_stock_money, begin_available_stock_money_new, sales_money, sales_money_new
-- from table2  a 
-- left join table1 b 
--         on a.store_name = b.store_name
--         and a.store_code = b.store_code 
--         and a.parent_category_name = b.parent_category_name
--         and a.storage_mode_label = b.storage_mode_label
--         and a.wastage_material_flag = b.wastage_material_flag


-- select * 
-- from argo_2.dwd_jxc_store_material_data_base_df
-- where ds between '${bizdate}' and '${today}'
-- and store_code = 122463
-- and storage_mode_label = 'REFRIGERATE'


