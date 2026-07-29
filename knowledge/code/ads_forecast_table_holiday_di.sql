--odps sql 
--********************************************************************--
--创建时间:2025-04-23 20:08:06
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


WITH ro_f AS (
    SELECT
        store_code,
        --假期前后距上下节假日天数
        SUM(CASE WHEN if_x_num_old <= 3 AND if_x_num_new >= 4 THEN real_qty ELSE NULL END)
        /SUM(CASE WHEN if_x_num_old <= 3 AND if_x_num_new >= 4 THEN gf_real_qty ELSE NULL END) AS gf_ro_3_4,
        SUM(CASE WHEN if_x_num_old >= 4 AND if_x_num_new <= 3 THEN real_qty ELSE NULL END)
        /SUM(CASE WHEN if_x_num_old >= 4 AND if_x_num_new <= 3 THEN gf_real_qty ELSE NULL END) AS gf_ro_4_3, 
        SUM(CASE WHEN if_x_num_old <= 3 AND if_x_num_new >= 4 THEN real_qty ELSE NULL END)
        /SUM(CASE WHEN if_x_num_old <= 3 AND if_x_num_new >= 4 THEN df_real_qty ELSE NULL END) AS df_ro_3_4,
        SUM(CASE WHEN if_x_num_old >= 4 AND if_x_num_new <= 3 THEN real_qty ELSE NULL END)
        /SUM(CASE WHEN if_x_num_old >= 4 AND if_x_num_new <= 3 THEN df_real_qty ELSE NULL END) AS df_ro_4_3,
        --节日不放假特殊类型单独处理
        SUM(CASE WHEN is_calendar_type IN ('3','4','10','13') AND day_of_week_old IN ('5','6','7') AND day_of_week_new IN ('1','2','3','4') THEN real_qty ELSE NULL END)
        /SUM(CASE WHEN is_calendar_type IN ('3','4','10','13') AND day_of_week_old IN ('5','6','7') AND day_of_week_new IN ('1','2','3','4') THEN gf_real_qty ELSE NULL END) AS gf_ro_special_old_rest,
        SUM(CASE WHEN is_calendar_type IN ('3','4','10','13') AND day_of_week_old IN ('1','2','3','4') AND day_of_week_new IN ('5','6','7') THEN real_qty ELSE NULL END)
        /SUM(CASE WHEN is_calendar_type IN ('3','4','10','13') AND day_of_week_old IN ('1','2','3','4') AND day_of_week_new IN ('5','6','7') THEN gf_real_qty ELSE NULL END) AS gf_ro_special_new_rest, 
        SUM(CASE WHEN is_calendar_type IN ('3','4','10','13') AND day_of_week_old IN ('5','6','7') AND day_of_week_new IN ('1','2','3','4') THEN real_qty ELSE NULL END)
        /SUM(CASE WHEN is_calendar_type IN ('3','4','10','13') AND day_of_week_old IN ('5','6','7') AND day_of_week_new IN ('1','2','3','4') THEN df_real_qty ELSE NULL END) AS df_ro_special_old_rest,
        SUM(CASE WHEN is_calendar_type IN ('3','4','10','13') AND day_of_week_old IN ('1','2','3','4') AND day_of_week_new IN ('5','6','7') THEN real_qty ELSE NULL END)
        /SUM(CASE WHEN is_calendar_type IN ('3','4','10','13') AND day_of_week_old IN ('1','2','3','4') AND day_of_week_new IN ('5','6','7') THEN df_real_qty ELSE NULL END) AS df_ro_special_new_rest,
        --节后第二天工作日与休息日转换
        SUM(CASE WHEN is_calendar_day = 'after_2' AND day_of_week_old IN ('5','6','7') AND day_of_week_new IN ('1','2','3','4') THEN real_qty ELSE NULL END)
        /SUM(CASE WHEN is_calendar_day = 'after_2' AND day_of_week_old IN ('5','6','7') AND day_of_week_new IN ('1','2','3','4') THEN gf_real_qty ELSE NULL END) AS gf_ro_after_2_old_rest,
        SUM(CASE WHEN is_calendar_day = 'after_2' AND day_of_week_old IN ('1','2','3','4') AND day_of_week_new IN ('5','6','7') THEN real_qty ELSE NULL END)
        /SUM(CASE WHEN is_calendar_day = 'after_2' AND day_of_week_old IN ('1','2','3','4') AND day_of_week_new IN ('5','6','7') THEN gf_real_qty ELSE NULL END) AS gf_ro_after_2_new_rest, 
        SUM(CASE WHEN is_calendar_day = 'after_2' AND day_of_week_old IN ('5','6','7') AND day_of_week_new IN ('1','2','3','4') THEN real_qty ELSE NULL END)
        /SUM(CASE WHEN is_calendar_day = 'after_2' AND day_of_week_old IN ('5','6','7') AND day_of_week_new IN ('1','2','3','4') THEN df_real_qty ELSE NULL END) AS df_ro_after_2_old_rest,
        SUM(CASE WHEN is_calendar_day = 'after_2' AND day_of_week_old IN ('1','2','3','4') AND day_of_week_new IN ('5','6','7') THEN real_qty ELSE NULL END)
        /SUM(CASE WHEN is_calendar_day = 'after_2' AND day_of_week_old IN ('1','2','3','4') AND day_of_week_new IN ('5','6','7') THEN df_real_qty ELSE NULL END) AS df_ro_after_2_new_rest
    FROM alg_prd.dws_forecast_table_holiday_today_di
    WHERE ds = data_time
    AND ds >= '${bizdate_540}'
    AND ds <= '${bizdate_30}'
    GROUP BY store_code
)
,ro AS (
    SELECT store_code
        ,gf_ro_3_4/gf_ro_4_3 AS gf_3_4
        ,gf_ro_4_3/gf_ro_3_4 AS gf_4_3
        ,df_ro_3_4/df_ro_4_3 AS df_3_4
        ,df_ro_4_3/df_ro_3_4 AS df_4_3      
        ,gf_ro_special_old_rest/gf_ro_special_new_rest AS gf_ro_special_old_rest
        ,gf_ro_special_new_rest/gf_ro_special_old_rest AS gf_ro_special_new_rest
        ,df_ro_special_old_rest/df_ro_special_new_rest AS df_ro_special_old_rest
        ,df_ro_special_new_rest/df_ro_special_old_rest AS df_ro_special_new_rest
        ,gf_ro_after_2_old_rest/gf_ro_after_2_new_rest AS gf_ro_after_2_old_rest
        ,gf_ro_after_2_new_rest/gf_ro_after_2_old_rest AS gf_ro_after_2_new_rest
        ,df_ro_after_2_old_rest/df_ro_after_2_new_rest AS df_ro_after_2_old_rest
        ,df_ro_after_2_new_rest/df_ro_after_2_old_rest AS df_ro_after_2_new_rest
    FROM ro_f
)    
,tb AS (
    SELECT
    data_time,
    a.store_code,
    is_holiday_all,
    is_calendar_type_name,
    is_calendar_day,
    is_calendar_period,
    is_calendar_type,
    gf_real_qty,
    df_real_qty,
    CASE WHEN if_x_num_old <= 3 AND if_x_num_new >= 4 THEN gf_3_4*gf_ro
         WHEN if_x_num_old >= 4 AND if_x_num_new <= 3 THEN gf_4_3*gf_ro
        ELSE gf_ro
        END AS gf_ro,
    CASE WHEN if_x_num_old <= 3 AND if_x_num_new >= 4 THEN df_3_4*df_ro
         WHEN if_x_num_old >= 4 AND if_x_num_new <= 3 THEN df_4_3*df_ro
        ELSE df_ro
        END AS df_ro,
    gf_qty,
    df_qty,
    forecast_qty,
    real_qty,
    if_x_num_old,
    if_x_num_new,
    day_of_week_old,
    day_of_week_new
 FROM alg_prd.dws_forecast_table_holiday_today_di AS a
 LEFT JOIN ro
        ON a.store_code = ro.store_code
 WHERE ds = '${bizdate}'
)
,tb1 AS (
    SELECT
    data_time,
    a.store_code,
    is_holiday_all,
    is_calendar_type_name,
    is_calendar_day,
    is_calendar_period,
    is_calendar_type,
    gf_real_qty,
    df_real_qty,
    CASE WHEN is_calendar_type IN ('3','4','10','13') AND day_of_week_old IN ('5','6','7') AND day_of_week_new IN ('1','2','3','4') THEN gf_ro_special_old_rest*gf_ro
         WHEN is_calendar_type IN ('3','4','10','13') AND day_of_week_old IN ('1','2','3','4') AND day_of_week_new IN ('5','6','7') THEN gf_ro_special_new_rest*gf_ro
        ELSE gf_ro
        END AS gf_ro,
    CASE WHEN is_calendar_type IN ('3','4','10','13') AND day_of_week_old IN ('5','6','7') AND day_of_week_new IN ('1','2','3','4') THEN df_ro_special_old_rest*df_ro
         WHEN is_calendar_type IN ('3','4','10','13') AND day_of_week_old IN ('1','2','3','4') AND day_of_week_new IN ('5','6','7') THEN df_ro_special_new_rest*df_ro
        ELSE df_ro
        END AS df_ro,
    gf_qty,
    df_qty,
    forecast_qty,
    real_qty,
    day_of_week_old,
    day_of_week_new
 FROM tb AS a
 LEFT JOIN ro
        ON a.store_code = ro.store_code
)
,tb2 AS (
    SELECT
    data_time,
    store_code,
    is_holiday_all,
    is_calendar_type_name,
    is_calendar_day,
    is_calendar_period,
    is_calendar_type,
    gf_real_qty,
    df_real_qty,
    --跨年夜 七夕 情人节 预测低情况特殊加倍
    CASE WHEN is_calendar_type_name IN ('跨年夜','七夕','情人节') THEN gf_ro*1.1 
        ELSE gf_ro
        END AS gf_ro,
    CASE WHEN is_calendar_type_name IN ('跨年夜','七夕','情人节') THEN df_ro*1.1
        ELSE df_ro
        END AS df_ro,
    gf_qty,
    df_qty,
    forecast_qty,
    real_qty,
    day_of_week_old,
    day_of_week_new
 FROM tb1
)
,tb3 AS (
    SELECT
    data_time,
    a.store_code,
    is_holiday_all,
    is_calendar_type_name,
    is_calendar_day,
    is_calendar_period,
    is_calendar_type,
    gf_real_qty,
    df_real_qty,
    CASE 
        WHEN is_calendar_day = 'after_2' AND day_of_week_old IN ('5','6','7') AND day_of_week_new IN ('1','2','3','4') THEN gf_ro_after_2_old_rest*gf_ro
        WHEN is_calendar_day = 'after_2' AND day_of_week_old IN ('1','2','3','4') AND day_of_week_new IN ('5','6','7') THEN gf_ro_after_2_new_rest*gf_ro
        ELSE gf_ro
        END AS gf_ro,
    CASE 
        WHEN is_calendar_day = 'after_2' AND day_of_week_old IN ('5','6','7') AND day_of_week_new IN ('1','2','3','4') THEN df_ro_after_2_old_rest*df_ro
        WHEN is_calendar_day = 'after_2' AND day_of_week_old IN ('1','2','3','4') AND day_of_week_new IN ('5','6','7') THEN df_ro_after_2_new_rest*df_ro
        ELSE df_ro
        END AS df_ro,
    gf_qty,
    df_qty,
    forecast_qty,
    real_qty,
    day_of_week_old,
    day_of_week_new,
    'a' AS flag
 FROM tb2 AS a
 LEFT JOIN ro
        ON a.store_code = ro.store_code
)
,f AS (
    SELECT percentile_approx(gf_ro, 0.05) AS gf_ro_05
          ,percentile_approx(gf_ro, 0.95) AS gf_ro_95
          ,percentile_approx(df_ro, 0.05) AS df_ro_05
          ,percentile_approx(df_ro, 0.95) AS df_ro_95
          ,'a' AS flag
    FROM tb3 
)
,tb4 AS (
    SELECT 
     data_time
    ,store_code
    ,is_holiday_all
    ,is_calendar_type_name
    ,is_calendar_day
    ,is_calendar_period
    ,is_calendar_type
    ,gf_real_qty
    ,df_real_qty
    ,CASE WHEN gf_ro IS NULL THEN NULL 
          WHEN gf_ro <= gf_ro_05 THEN gf_ro_05
          WHEN gf_ro >= gf_ro_95 THEN gf_ro_95
        ELSE gf_ro
        END AS gf_ro
    ,CASE WHEN df_ro IS NULL THEN NULL 
          WHEN df_ro <= df_ro_05 THEN df_ro_05
          WHEN df_ro >= df_ro_95 THEN df_ro_95
        ELSE df_ro
        END AS df_ro
    ,forecast_qty
    ,real_qty
    FROM tb3 
    LEFT JOIN f
        ON tb3.flag = f.flag
)
INSERT OVERWRITE TABLE alg_prd.ads_forecast_table_holiday_di PARTITION (ds= '${bizdate}')
SELECT
    data_time,
    store_code,
    is_holiday_all,
    is_calendar_type_name,
    is_calendar_day,
    is_calendar_period,
    is_calendar_type,
    gf_real_qty,
    df_real_qty,
    gf_ro,
    df_ro,
    IF(gf_ro IS NULL,forecast_qty,gf_real_qty*NVL(gf_ro,1)) AS gf_qty,
    IF(df_ro IS NULL,forecast_qty,df_real_qty*NVL(df_ro,1)) AS df_qty,
    forecast_qty,
    real_qty
 FROM tb4
;