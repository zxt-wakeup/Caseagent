--odps sql 
--********************************************************************--
--创建时间:2025-04-29 14:34:32
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


----先出来节假日系数，然后再将去年系数转换成今年的
WITH tb AS (
    SELECT store_code
      FROM cmdm.dim_pub_store_basic 
      WHERE store_name IN (SELECT st.store_name
                                FROM alg_prd.src_scm_white_list_common_configuration_shop_df AS a
                                JOIN cmdm.dim_pub_store_basic AS st
                                    ON a.shop_id = st.pos_store_id
                                AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
                                WHERE a.ds = MAX_PT ('alg_prd.src_scm_white_list_common_configuration_shop_df')
                                    AND a.config_id = 10062
                                    AND a.dr = 'N')
        AND ds = MAX_PT('cmdm.dim_pub_store_basic')
)
----将高低峰日期炸裂开
,rl AS (
    SELECT 1 AS flag,
        date_key AS data_time,
        is_holiday_all,
        --is_calendar_type,
        is_calendar_type_name,
        is_calendar_day,
        is_calendar_period,
        calendar_peak,
        split_value AS is_calendar_type
    FROM alg_prd.dim_date_ya_new
    LATERAL VIEW EXPLODE(split(is_calendar_type, '\\|')) t AS split_value
)
,jc AS (
    SELECT a.store_code
        ,rl.data_time
        ,rl.is_holiday_all
        ,rl.is_calendar_type
        ,rl.is_calendar_type_name
        ,rl.is_calendar_day
        ,rl.is_calendar_period
        ,rl.calendar_peak
        ,SUM(forecast_qty) AS forecast_qty
        ,SUM(real_qty) AS real_qty 
    FROM alg_prd.ads_forecast_table_evaluation_all_di AS a
    JOIN rl
      ON a.ds = rl.data_time
    JOIN tb 
    ON a.store_code = tb.store_code
    WHERE calc_date_t = 0
    AND model_name = 'final'
    GROUP BY a.store_code
        ,rl.data_time
        ,rl.is_holiday_all
        ,rl.is_calendar_type
        ,rl.is_calendar_type_name
        ,rl.is_calendar_day
        ,rl.is_calendar_period
        ,rl.calendar_peak
)
---节日前高低峰平均数据 
,gdf AS (
        SELECT store_code 
            ,is_holiday_all
            ,is_calendar_type
            ,is_calendar_type_name
            ,is_calendar_day
            ,is_calendar_period
            ,calendar_peak
            ,AVG(forecast_qty) AS forecast_qty
            ,AVG(real_qty) AS real_qty 
            ,1 AS flag
        FROM (
            SELECT store_code
            ,data_time
            ,is_holiday_all
            ,is_calendar_type
            ,is_calendar_type_name
            ,is_calendar_day
            ,is_calendar_period
            ,calendar_peak
            ,forecast_qty
            ,real_qty 
            ,row_number() OVER (PARTITION BY store_code,is_calendar_type ORDER BY data_time DESC) AS rn
        FROM jc
        WHERE is_holiday_all = 0
        AND data_time < '${bizdate}'
        AND real_qty > 0
        AND EXISTS(
                SELECT 1
                FROM jc AS b
                WHERE jc.is_calendar_type = b.is_calendar_type
                    AND jc.store_code = b.store_code
                    AND b.is_holiday_all = 1
                    AND b.data_time = '${bizdate}'
        )
        )
        WHERE rn <= 7
        GROUP BY store_code
            ,is_holiday_all
            ,is_calendar_type
            ,is_calendar_type_name
            ,is_calendar_day
            ,is_calendar_period
            ,calendar_peak

)
--前一次节日系数
,q_jjr AS (
        SELECT a.store_code,
               a.data_time,
               a.is_holiday_all,
               a.is_calendar_type,
               a.is_calendar_type_name,
               a.is_calendar_day,
               a.is_calendar_period,
               a.if_x_num_new,
               a.day_of_week_new,
               a.forecast_qty,
               a.real_qty,
               a.gf_real_qty,
               a.df_real_qty
            FROM alg_prd.dws_forecast_table_holiday_di AS a
            WHERE a.ds <= '${bizdate_180}'
            AND a.ds >= '${bizdate_540}'
            --AND store_code = '101737'
            AND EXISTS(
                        SELECT 1
                        FROM alg_prd.dws_forecast_table_holiday_di AS b
                        WHERE b.ds = '${bizdate}'
                        AND a.store_code = b.store_code
                        AND a.is_calendar_type = b.is_calendar_type
                        --AND a.is_calendar_day = b.is_calendar_day
            )
)
,jq_gdf AS (
    SELECT rl.data_time,
           gf.store_code,
           rl.is_holiday_all, 
           rl.is_calendar_type_name,
           rl.is_calendar_day,
           rl.is_calendar_period,
           rl.is_calendar_type,
           gf.real_qty AS gf_real_qty,
           df.real_qty AS df_real_qty
    FROM rl  
    JOIN gdf AS gf 
    ON gf.calendar_peak = 1
    AND rl.flag = gf.flag
    JOIN gdf AS df 
    ON df.calendar_peak = 2
    AND gf.store_code = df.store_code
    WHERE rl.is_holiday_all = 1
    AND rl.data_time >= '${bizdate}'
    AND rl.data_time <= '${today_7}'
)
,hy AS (
     SELECT a.store_code
                  ,a.ds 
                  ,SUM(forecast_qty) AS forecast_qty
                  ,SUM(real_qty) AS real_qty 
                FROM (
                    SELECT store_code
                            ,ds
                            ,forecast_qty
                            ,real_qty
                            ,row_number() OVER (PARTITION BY store_code,ds,time_region ORDER BY model_name ASC) AS rn
                        FROM alg_prd.ads_forecast_table_evaluation_all_di
                        WHERE calc_date_t = 1
                            AND model_name IN ('lgbm','holiday')
                ) AS a
                WHERE rn = 1
                --AND a.store_code = '100644'
                GROUP BY  a.store_code
                         ,a.ds 
)
INSERT OVERWRITE TABLE alg_prd.dws_forecast_table_holiday_today_di PARTITION (ds= '${bizdate}')
SELECT a.data_time,
       a.store_code,
       a.is_holiday_all, 
       a.is_calendar_type_name,
       a.is_calendar_day,
       a.is_calendar_period,
       a.is_calendar_type,
       a.gf_real_qty,
       a.df_real_qty,
       q_jjr.gf_real_qty AS gf_ro,
       q_jjr.df_real_qty AS df_ro,
       IF(q_jjr.gf_real_qty IS NULL,re.forecast_qty,a.gf_real_qty*NVL(q_jjr.gf_real_qty,1)) AS gf_qty,
       IF(q_jjr.df_real_qty IS NULL,re.forecast_qty,a.df_real_qty*NVL(q_jjr.df_real_qty,1)) AS df_qty,
       re.forecast_qty,
       re.real_qty,
       q_jjr.if_x_num_new AS if_x_num_old,      --前一节假日距休息日天数,
       dim.if_x_num AS if_x_num_new,
       q_jjr.day_of_week_new AS day_of_week_old,   --前一节假日对应星期几
       dim.day_of_week AS day_of_week_new
FROM jq_gdf AS a
LEFT JOIN q_jjr
       ON a.store_code = q_jjr.store_code
      AND a.is_calendar_day = q_jjr.is_calendar_day
LEFT JOIN hy AS re
       ON a.store_code = re.store_code 
      AND a.data_time = re.ds
LEFT JOIN alg_prd.dim_date_ya_new AS dim
       ON a.data_time = dim.date_key
--WHERE a.store_code = '101737'
;
