--@exclude_input=argo_2.dwd_algo_table_forecast_day_di
--@exclude_input=alg_prd.ads_forecast_table_evaluation_all_di
--@exclude_input=alg_prd.dwd_algo_takeout_forecast_di
--@exclude_input=argo_2.ads_alg_ieos_marketing_calendar_df
--odps sql 
--********************************************************************--
--创建时间:2026-01-08 17:31:34
--创建者:李杰-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


-- CREATE TABLE IF NOT EXISTS argo_2.ads_algo_future_refer_order_df(
-- 	pos_store_id STRING COMMENT '门店ID',
-- 	 shop_name STRING COMMENT '门店名称',
-- 	 material_code STRING COMMENT '物料编码',
-- 	 material_name STRING COMMENT '物料名称',
-- 	 store_code STRING COMMENT '门店编码',
-- 	 t_one_refer_order DOUBLE COMMENT '单物料T日参考订货',
-- 	 t1_one_refer_order DOUBLE COMMENT '单物料T+1日参考订货',
-- 	 t2_one_refer_order DOUBLE COMMENT '单物料T+2日参考订货',
-- 	 t3_one_refer_order DOUBLE COMMENT '单物料T+3日参考订货',
-- 	 t4_one_refer_order DOUBLE COMMENT '单物料T+4日参考订货',
-- 	 t5_one_refer_order DOUBLE COMMENT '单物料T+5日参考订货',
-- 	 t6_one_refer_order DOUBLE COMMENT '单物料T+6日参考订货',
-- 	 t7_one_refer_order DOUBLE COMMENT '单物料T+7日参考订货',
-- 	 t_set_refer_order DOUBLE COMMENT '物料集T日参考订货',
-- 	 t1_set_refer_order DOUBLE COMMENT '物料集T+1日参考订货',
-- 	 t2_set_refer_order DOUBLE COMMENT '物料集T+2日参考订货',
-- 	 t3_set_refer_order DOUBLE COMMENT '物料集T+3日参考订货',
-- 	 t4_set_refer_order DOUBLE COMMENT '物料集T+4日参考订货',
-- 	 t5_set_refer_order DOUBLE COMMENT '物料集T+5日参考订货',
-- 	 t6_set_refer_order DOUBLE COMMENT '物料集T+6日参考订货',
-- 	 t7_set_refer_order DOUBLE COMMENT '物料集T+7日参考订货'
-- ) 
-- PARTITIONED BY (ds STRING) 
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='未来参考订货推荐');

-- WITH store AS (
--     SELECT 
--         store_code,store_name,pos_store_id,sap_store_id
--         ,customer_code as code
--         ,city_name
--     FROM argo_2.ads_algo_gyl_base_organization_day_df
--     where ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
-- )
with material AS (
    select pos_store_id,store_name as shop_name,material_code,material_name,store_code,customer_code
    from argo_2.dwd_jxc_store_material_base_df
    where ds = max_pt('argo_2.dwd_jxc_store_material_base_df')
    group by pos_store_id,store_name,material_code,material_name,store_code,customer_code
)
,average_daily_num as (
    SELECT a.shop_id,
        a.shop_name,
        a.material_code,
        a.set_low_goods_arrived,
        a.one_low_goods_arrived,
        a.set_tall_goods_arrived,
        a.one_tall_goods_arrived,
        b.store_code 
    from argo_2.dws_chain_scm_material_wlj_dwl_df a
    left join material b
    on a.shop_id=b.pos_store_id
        and a.material_code=b.material_code
    where ds=MAX_PT('argo_2.dws_chain_scm_material_wlj_dwl_df')
)
,date_type as (
    select REPLACE(SUBSTR(use_date,1,10),'-','') as date_key,
        date_attribute as day_type --日期属性,1:高峰,2:低峰
    from argo_2.ads_alg_ieos_marketing_calendar_df
    where ds=max_pt('argo_2.ads_alg_ieos_marketing_calendar_df')
    -- SELECT a.date_key,
    --     a.month_of_year AS month,
    --     a.day_of_week AS weekday,
    --     CASE
    --     WHEN a.is_holiday = 1 THEN
    --     8
    --     WHEN a.holiday_tag = '节前一天' OR
    --         a.other_holiday_tag = '节前一天' THEN
    --     5
    --     WHEN a.is_weekend = 1 AND a.is_working_day = 1 THEN
    --     0
    --     WHEN a.is_weekend = 1 AND a.is_working_day = 0 THEN
    --     a.day_of_week
    --     WHEN a.is_weekend = 0 AND a.day_of_week = 5 THEN
    --     a.day_of_week
    --     ELSE
    --     0
    --     END AS day_type,
    --     a.is_weekend,
    --     a.is_holiday,
    --     a.is_working_day,
    --     a.holiday_tag
    -- FROM alg_prd.dim_date a
    -- WHERE a.date_key >= ${today} 
)

INSERT OVERWRITE TABLE argo_2.ads_algo_future_refer_order_df PARTITION (ds = '${todayhh}')
select a.pos_store_id
        ,a.shop_name
        ,a.material_code
        ,a.material_name
        ,a.store_code,
        case 
            when (select day_type from date_type where date_key = '${today}')=2 then b.one_low_goods_arrived
            else b.one_tall_goods_arrived
        end as t_one_refer_order,
        case 
            when (select day_type from date_type where date_key = '${today+1}')=2 then b.one_low_goods_arrived
            else b.one_tall_goods_arrived
        end as t1_one_refer_order,
        case 
            when (select day_type from date_type where date_key = '${today+2}')=2 then b.one_low_goods_arrived
            else b.one_tall_goods_arrived
        end as t2_one_refer_order,
        case 
            when (select day_type from date_type where date_key = '${today+3}')=2 then b.one_low_goods_arrived
            else b.one_tall_goods_arrived
        end as t3_one_refer_order,
        case 
            when (select day_type from date_type where date_key = '${today+4}')=2 then b.one_low_goods_arrived
            else b.one_tall_goods_arrived
        end as t4_one_refer_order,
        case 
            when (select day_type from date_type where date_key = '${today+5}')=2 then b.one_low_goods_arrived
            else b.one_tall_goods_arrived
        end as t5_one_refer_order,
        case 
            when (select day_type from date_type where date_key = '${today+6}')=2 then b.one_low_goods_arrived
            else b.one_tall_goods_arrived
        end as t6_one_refer_order,
        case 
            when (select day_type from date_type where date_key = '${today+7}')=2 then b.one_low_goods_arrived
            else b.one_tall_goods_arrived
        end as t7_one_refer_order,

        case 
            when (select day_type from date_type where date_key = '${today}')=2 then b.set_low_goods_arrived
            else b.set_tall_goods_arrived
        end as t_set_refer_order,
                case 
            when (select day_type from date_type where date_key = '${today+1}')=2 then b.set_low_goods_arrived
            else b.set_tall_goods_arrived
        end as t1_set_refer_order,
                case 
            when (select day_type from date_type where date_key = '${today+2}')=2 then b.set_low_goods_arrived
            else b.set_tall_goods_arrived
        end as t2_set_refer_order,
        case 
            when (select day_type from date_type where date_key = '${today+3}')=2 then b.set_low_goods_arrived
            else b.set_tall_goods_arrived
        end as t3_set_refer_order,
                case 
            when (select day_type from date_type where date_key = '${today+4}')=2 then b.set_low_goods_arrived
            else b.set_tall_goods_arrived
        end as t4_set_refer_order,
                case
            when (select day_type from date_type where date_key = '${today+5}')=2 then b.set_low_goods_arrived
            else b.set_tall_goods_arrived
        end as t5_set_refer_order,
                case 
            when (select day_type from date_type where date_key = '${today+6}')=2 then b.set_low_goods_arrived
            else b.set_tall_goods_arrived
        end as t6_set_refer_order,        
        case 
            when (select day_type from date_type where date_key = '${today+7}')=2 then b.set_low_goods_arrived
            else b.set_tall_goods_arrived
        end as t7_set_refer_order
        
from material a
left join average_daily_num b
on a.pos_store_id=b.shop_id
and a.material_code=b.material_code
WHERE not exists(
    SELECT 1
    FROM argo_2.dwd_small_start_inventory_df AS t
    WHERE t.ds = '${today}'
      AND a.pos_store_id = t.shop_id
      AND a.material_code = t.material_code
)
;



INSERT INTO argo_2.ads_algo_future_refer_order_df PARTITION (ds = '${todayhh}')
WITH x_n AS (
    SELECT a.ts_store_code AS store_code
        ,a.forecast_date AS data_time
        ,a.type AS busi_type
        ,a.forecast_turnover AS income_tax
        ,b.income_tax_all
    from 
    (
        select ts_store_code,
            forecast_date,
            type,
            sum(forecast_turnover) as forecast_turnover
        from alg_prd.dwd_algo_takeout_forecast_di
        where ds = MAX_PT('alg_prd.dwd_algo_takeout_forecast_di')
        group by ts_store_code,forecast_date,type
    ) AS a 
    LEFT JOIN (
        SELECT ts_store_code,forecast_date,SUM(forecast_turnover) AS income_tax_all
        FROM alg_prd.dwd_algo_takeout_forecast_di
        WHERE ds = MAX_PT('alg_prd.dwd_algo_takeout_forecast_di') 
        GROUP BY ts_store_code,forecast_date
    ) AS b
    ON a.ts_store_code = b.ts_store_code
        AND a.forecast_date = b.forecast_date
    where a.forecast_date >= '${today}'
)
,st AS (
    SELECT pos_store_id,store_code,store_old_code
    FROM argo_2.ads_algo_gyl_base_organization_day_df
    where ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
)
,dt_q_low AS (  --营业额
    SELECT 
        COALESCE(s1.pos_store_id,s2.pos_store_id) as pos_store_id
        ,n.data_time
        ,COALESCE(s1.store_code,s2.store_code) AS store_code
        ,n.busi_type AS busi_type
        ,n.income_tax/1000 AS income_tax
        ,n.income_tax_all/1000 AS income_tax_all
    FROM x_n AS n
    left join st as s1
    on n.store_code = s1.store_code
    left join st as s2
    on n.store_code = s2.store_old_code
)
,dt_q_new AS (    
    SELECT dt_q.pos_store_id
        ,dt_q.data_time
        ,dt_q.store_code
        ,l1.income_tax AS income_tax_xfc
        ,l2.income_tax AS income_tax_dhg
        ,l3.income_tax AS income_tax_bf
        ,dt_q.income_tax_all
    FROM (
        SELECT pos_store_id,data_time,store_code,income_tax_all 
        FROM dt_q_low GROUP BY pos_store_id,data_time,store_code,income_tax_all
    ) AS dt_q
    LEFT JOIN dt_q_low AS l1
    ON dt_q.data_time = l1.data_time
    AND dt_q.pos_store_id = l1.pos_store_id
    AND l1.busi_type = '下饭菜'
    LEFT JOIN dt_q_low AS l2
    ON dt_q.data_time = l2.data_time
    AND dt_q.pos_store_id = l2.pos_store_id
    AND l2.busi_type = '大火锅'
    LEFT JOIN dt_q_low AS l3
    ON dt_q.data_time = l3.data_time
    AND dt_q.pos_store_id = l3.pos_store_id
    AND l3.busi_type = '拌饭' 
)
,dt AS (
    SELECT REPLACE(SUBSTR(use_date,1,10),'-','') AS date_time
      ,CASE WHEN c.date_attribute = '2' THEN 2
              WHEN c.date_attribute = '1' AND NVL(c.festival_holiday,'') <> '' THEN 3
              WHEN c.date_attribute = '1' AND NVL(c.festival_holiday,'') = '' THEN 1
            END AS if_date --1高峰2低峰3节假日
    FROM argo_2.ads_alg_ieos_marketing_calendar_df AS c
    WHERE c.ds = MAX_PT('argo_2.ads_alg_ieos_marketing_calendar_df')
        AND REPLACE(SUBSTR(use_date,1,10),'-','') >= '${today}'
        AND REPLACE(SUBSTR(use_date,1,10),'-','') <= '${today+7}'
)
,qty_l AS (
    select COALESCE(t2.pos_store_id,t3.pos_store_id) as pos_store_id
        ,COALESCE(t2.store_code,t3.store_code) AS store_code
        ,ds
        ,sum(forecast_qty) as forecast_qty
    from (
        SELECT store_code,ds,SUM(forecast_qty) AS forecast_qty
        FROM alg_prd.ads_forecast_table_evaluation_all_di 
        WHERE ds >= '${today}'
            AND ds <= '${today+7}'
            AND calc_date_t = 0
            AND model_name = 'final'
        GROUP BY store_code,ds
        union 
        select store_code,forecast_date as ds,SUM(forecast_qty) AS forecast_qty
        from argo_2.dwd_algo_table_forecast_day_di
        where ds = max_pt('argo_2.dwd_algo_table_forecast_day_di')
            and forecast_date >= '${today}'
            and forecast_date <= '${today+7}'
        group by store_code,forecast_date
    ) t1
    left join st t2
    on t1.store_code = t2.store_code
    left join st t3
    on t1.store_code = t3.store_old_code
    group by COALESCE(t2.pos_store_id,t3.pos_store_id),
        COALESCE(t2.store_code,t3.store_code),
        ds
)
,qty AS (
    SELECT a.pos_store_id
        ,a.store_code
        ,a.ds
        ,a.forecast_qty --路由:桌均
        ,b.income_tax_xfc --路由:下饭菜
        ,b.income_tax_dhg --路由:大火锅
        ,b.income_tax_bf --路由:拌饭
        ,b.income_tax_all --路由:外卖总营业额
    FROM qty_l AS a
    LEFT JOIN dt_q_new AS b
      ON a.pos_store_id = b.pos_store_id
     AND a.ds = b.data_time
)

SELECT a.shop_id AS pos_store_id
      ,a.shop_name
      ,a.material_code
      ,'' AS material_name
      ,st.store_code
      ,CASE WHEN (SELECT if_date FROM dt WHERE date_time = '${today}') = 3 THEN 
                CASE 
                    WHEN a.category_level2 = '下饭菜' THEN qty.income_tax_xfc
                    WHEN a.category_level2 = '大火锅' THEN qty.income_tax_dhg
                    WHEN a.category_level2 = '拌饭' THEN qty.income_tax_bf
                    WHEN a.category_level2 = '外卖总营业额' THEN qty.income_tax_all
                ELSE qty.forecast_qty
                END
                *one_table_use
            WHEN (SELECT if_date FROM dt WHERE date_time = '${today}') = 1 THEN top_table2
        ELSE low_table2 
        END AS t_one_refer_order --T日单物料
      ,CASE WHEN (SELECT if_date FROM dt WHERE date_time = '${today+1}') = 3 THEN 
                CASE 
                    WHEN a.category_level2 = '下饭菜' THEN qty1.income_tax_xfc
                    WHEN a.category_level2 = '大火锅' THEN qty1.income_tax_dhg
                    WHEN a.category_level2 = '拌饭' THEN qty1.income_tax_bf
                    WHEN a.category_level2 = '外卖总营业额' THEN qty1.income_tax_all
                ELSE qty1.forecast_qty
                END
                *one_table_use
            WHEN (SELECT if_date FROM dt WHERE date_time = '${today+1}') = 1 THEN top_table2
        ELSE low_table2 
        END AS t1_one_refer_order --T1日单物料
      ,CASE WHEN (SELECT if_date FROM dt WHERE date_time = '${today+2}') = 3 THEN 
                CASE 
                    WHEN a.category_level2 = '下饭菜' THEN qty2.income_tax_xfc
                    WHEN a.category_level2 = '大火锅' THEN qty2.income_tax_dhg
                    WHEN a.category_level2 = '拌饭' THEN qty2.income_tax_bf
                    WHEN a.category_level2 = '外卖总营业额' THEN qty2.income_tax_all
                ELSE qty2.forecast_qty
                END
                *one_table_use
            WHEN (SELECT if_date FROM dt WHERE date_time = '${today+2}') = 1 THEN top_table2
        ELSE low_table2 
        END AS t2_one_refer_order --T2日单物料
      ,CASE WHEN (SELECT if_date FROM dt WHERE date_time = '${today+3}') = 3 THEN 
                CASE 
                    WHEN a.category_level2 = '下饭菜' THEN qty3.income_tax_xfc
                    WHEN a.category_level2 = '大火锅' THEN qty3.income_tax_dhg
                    WHEN a.category_level2 = '拌饭' THEN qty3.income_tax_bf
                    WHEN a.category_level2 = '外卖总营业额' THEN qty3.income_tax_all
                ELSE qty3.forecast_qty
                END
                *one_table_use
            WHEN (SELECT if_date FROM dt WHERE date_time = '${today+3}') = 1 THEN top_table2
        ELSE low_table2 
        END AS t3_one_refer_order --T3日单物料
      ,CASE WHEN (SELECT if_date FROM dt WHERE date_time = '${today+4}') = 3 THEN 
                CASE 
                    WHEN a.category_level2 = '下饭菜' THEN qty4.income_tax_xfc
                    WHEN a.category_level2 = '大火锅' THEN qty4.income_tax_dhg
                    WHEN a.category_level2 = '拌饭' THEN qty4.income_tax_bf
                    WHEN a.category_level2 = '外卖总营业额' THEN qty4.income_tax_all
                ELSE qty4.forecast_qty
                END
                *one_table_use
            WHEN (SELECT if_date FROM dt WHERE date_time = '${today+4}') = 1 THEN top_table2
        ELSE low_table2 
        END AS t4_one_refer_order --T4日单物料
      ,CASE WHEN (SELECT if_date FROM dt WHERE date_time = '${today+5}') = 3 THEN 
                CASE 
                    WHEN a.category_level2 = '下饭菜' THEN qty5.income_tax_xfc
                    WHEN a.category_level2 = '大火锅' THEN qty5.income_tax_dhg
                    WHEN a.category_level2 = '拌饭' THEN qty5.income_tax_bf
                    WHEN a.category_level2 = '外卖总营业额' THEN qty5.income_tax_all
                ELSE qty5.forecast_qty
                END
                *one_table_use
            WHEN (SELECT if_date FROM dt WHERE date_time = '${today+5}') = 1 THEN top_table2
        ELSE low_table2 
        END AS t5_one_refer_order --T5日单物料
      ,CASE WHEN (SELECT if_date FROM dt WHERE date_time = '${today+6}') = 3 THEN 
                CASE 
                    WHEN a.category_level2 = '下饭菜' THEN qty6.income_tax_xfc
                    WHEN a.category_level2 = '大火锅' THEN qty6.income_tax_dhg
                    WHEN a.category_level2 = '拌饭' THEN qty6.income_tax_bf
                    WHEN a.category_level2 = '外卖总营业额' THEN qty6.income_tax_all
                ELSE qty6.forecast_qty
                END
                *one_table_use
            WHEN (SELECT if_date FROM dt WHERE date_time = '${today+6}') = 1 THEN top_table2
        ELSE low_table2 
        END AS t6_one_refer_order --T6日单物料
      ,CASE WHEN (SELECT if_date FROM dt WHERE date_time = '${today+7}') = 3 THEN 
                CASE 
                    WHEN a.category_level2 = '下饭菜' THEN qty7.income_tax_xfc
                    WHEN a.category_level2 = '大火锅' THEN qty7.income_tax_dhg
                    WHEN a.category_level2 = '拌饭' THEN qty7.income_tax_bf
                    WHEN a.category_level2 = '外卖总营业额' THEN qty7.income_tax_all
                ELSE qty7.forecast_qty
                END
                *one_table_use
            WHEN (SELECT if_date FROM dt WHERE date_time = '${today+7}') = 1 THEN top_table2
        ELSE low_table2 
        END AS t7_one_refer_order --T7日单物料
      ,CASE WHEN (SELECT if_date FROM dt WHERE date_time = '${today}') = 3 THEN 
                CASE 
                    WHEN a.category_level2 = '下饭菜' THEN qty.income_tax_xfc
                    WHEN a.category_level2 = '大火锅' THEN qty.income_tax_dhg
                    WHEN a.category_level2 = '拌饭' THEN qty.income_tax_bf
                    WHEN a.category_level2 = '外卖总营业额' THEN qty.income_tax_all
                ELSE qty.forecast_qty
                END
                *one_table_use
            WHEN (SELECT if_date FROM dt WHERE date_time = '${today}') = 1 THEN re_top_table2
        ELSE re_low_table2 
        END AS t_set_refer_order --T日物料集
      ,CASE WHEN (SELECT if_date FROM dt WHERE date_time = '${today+1}') = 3 THEN 
                CASE 
                    WHEN a.category_level2 = '下饭菜' THEN qty1.income_tax_xfc
                    WHEN a.category_level2 = '大火锅' THEN qty1.income_tax_dhg
                    WHEN a.category_level2 = '拌饭' THEN qty1.income_tax_bf
                    WHEN a.category_level2 = '外卖总营业额' THEN qty1.income_tax_all
                ELSE qty1.forecast_qty
                END
                *one_table_use
            WHEN (SELECT if_date FROM dt WHERE date_time = '${today+1}') = 1 THEN re_top_table2
        ELSE re_low_table2 
        END AS t1_set_refer_order --T1日物料集
      ,CASE WHEN (SELECT if_date FROM dt WHERE date_time = '${today+2}') = 3 THEN 
                CASE 
                    WHEN a.category_level2 = '下饭菜' THEN qty2.income_tax_xfc
                    WHEN a.category_level2 = '大火锅' THEN qty2.income_tax_dhg
                    WHEN a.category_level2 = '拌饭' THEN qty2.income_tax_bf
                    WHEN a.category_level2 = '外卖总营业额' THEN qty2.income_tax_all
                ELSE qty2.forecast_qty
                END
                *one_table_use
            WHEN (SELECT if_date FROM dt WHERE date_time = '${today+2}') = 1 THEN re_top_table2
        ELSE re_low_table2 
        END AS t2_set_refer_order --T2日物料集
      ,CASE WHEN (SELECT if_date FROM dt WHERE date_time = '${today+3}') = 3 THEN 
                CASE 
                    WHEN a.category_level2 = '下饭菜' THEN qty3.income_tax_xfc
                    WHEN a.category_level2 = '大火锅' THEN qty3.income_tax_dhg
                    WHEN a.category_level2 = '拌饭' THEN qty3.income_tax_bf
                    WHEN a.category_level2 = '外卖总营业额' THEN qty3.income_tax_all
                ELSE qty3.forecast_qty
                END
                *one_table_use
            WHEN (SELECT if_date FROM dt WHERE date_time = '${today+3}') = 1 THEN re_top_table2
        ELSE re_low_table2 
        END AS t3_set_refer_order --T3日物料集
      ,CASE WHEN (SELECT if_date FROM dt WHERE date_time = '${today+4}') = 3 THEN 
                CASE 
                    WHEN a.category_level2 = '下饭菜' THEN qty4.income_tax_xfc
                    WHEN a.category_level2 = '大火锅' THEN qty4.income_tax_dhg
                    WHEN a.category_level2 = '拌饭' THEN qty4.income_tax_bf
                    WHEN a.category_level2 = '外卖总营业额' THEN qty4.income_tax_all
                ELSE qty4.forecast_qty
                END
                *one_table_use
            WHEN (SELECT if_date FROM dt WHERE date_time = '${today+4}') = 1 THEN re_top_table2
        ELSE re_low_table2 
        END AS t4_set_refer_order --T4日物料集
      ,CASE WHEN (SELECT if_date FROM dt WHERE date_time = '${today+5}') = 3 THEN 
                CASE 
                    WHEN a.category_level2 = '下饭菜' THEN qty5.income_tax_xfc
                    WHEN a.category_level2 = '大火锅' THEN qty5.income_tax_dhg
                    WHEN a.category_level2 = '拌饭' THEN qty5.income_tax_bf
                    WHEN a.category_level2 = '外卖总营业额' THEN qty5.income_tax_all
                ELSE qty5.forecast_qty
                END
                *one_table_use
            WHEN (SELECT if_date FROM dt WHERE date_time = '${today+5}') = 1 THEN re_top_table2
        ELSE re_low_table2 
        END AS t5_set_refer_order --T5日物料集
      ,CASE WHEN (SELECT if_date FROM dt WHERE date_time = '${today+6}') = 3 THEN 
                CASE 
                    WHEN a.category_level2 = '下饭菜' THEN qty6.income_tax_xfc
                    WHEN a.category_level2 = '大火锅' THEN qty6.income_tax_dhg
                    WHEN a.category_level2 = '拌饭' THEN qty6.income_tax_bf
                    WHEN a.category_level2 = '外卖总营业额' THEN qty6.income_tax_all
                ELSE qty6.forecast_qty
                END
                *one_table_use
            WHEN (SELECT if_date FROM dt WHERE date_time = '${today+6}') = 1 THEN re_top_table2
        ELSE re_low_table2 
        END AS t6_set_refer_order --T6日物料集
      ,CASE WHEN (SELECT if_date FROM dt WHERE date_time = '${today+7}') = 3 THEN 
                CASE 
                    WHEN a.category_level2 = '下饭菜' THEN qty7.income_tax_xfc
                    WHEN a.category_level2 = '大火锅' THEN qty7.income_tax_dhg
                    WHEN a.category_level2 = '拌饭' THEN qty7.income_tax_bf
                    WHEN a.category_level2 = '外卖总营业额' THEN qty7.income_tax_all
                ELSE qty7.forecast_qty
                END
                *one_table_use
            WHEN (SELECT if_date FROM dt WHERE date_time = '${today+7}') = 1 THEN re_top_table2
        ELSE re_low_table2 
        END AS t7_set_refer_order --T7日物料集
FROM argo_2.dwd_small_start_inventory_df AS a
LEFT JOIN st
    ON a.shop_id = st.pos_store_id
LEFT JOIN qty AS qty
    ON st.pos_store_id = qty.pos_store_id
   AND qty.ds = '${today}'
LEFT JOIN qty AS qty1
    ON st.pos_store_id = qty1.pos_store_id
   AND qty1.ds = '${today+1}'
LEFT JOIN qty AS qty2
    ON st.pos_store_id = qty2.pos_store_id
   AND qty2.ds = '${today+2}'
LEFT JOIN qty AS qty3
    ON st.pos_store_id = qty3.pos_store_id
   AND qty3.ds = '${today+3}'
LEFT JOIN qty AS qty4
    ON st.pos_store_id = qty4.pos_store_id
   AND qty4.ds = '${today+4}'
LEFT JOIN qty AS qty5
    ON st.pos_store_id = qty5.pos_store_id
   AND qty5.ds = '${today+5}'
LEFT JOIN qty AS qty6
    ON st.pos_store_id = qty6.pos_store_id
   AND qty6.ds = '${today+6}'
LEFT JOIN qty AS qty7
    ON st.pos_store_id = qty7.pos_store_id
   AND qty7.ds = '${today+7}'
WHERE a.ds = '${today}'
;
