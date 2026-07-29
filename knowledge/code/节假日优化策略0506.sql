WITH tb AS (
    SELECT
        store_code,
        --假期前后距上下节假日天数
        SUM(CASE WHEN if_x_num_old <= 3 AND if_x_num_new >= 4 THEN real_qty ELSE NULL END)
        /SUM(CASE WHEN if_x_num_old <= 3 AND if_x_num_new >= 4 THEN gf_real_qty ELSE NULL END) AS gf_ro_3_4,
        SUM(CASE WHEN if_x_num_old <= 4 AND if_x_num_new >= 3 THEN real_qty ELSE NULL END)
        /SUM(CASE WHEN if_x_num_old <= 4 AND if_x_num_new >= 3 THEN gf_real_qty ELSE NULL END) AS gf_ro_4_3, 
        SUM(CASE WHEN if_x_num_old <= 3 AND if_x_num_new >= 4 THEN real_qty ELSE NULL END)
        /SUM(CASE WHEN if_x_num_old <= 3 AND if_x_num_new >= 4 THEN df_real_qty ELSE NULL END) AS df_ro_3_4,
        SUM(CASE WHEN if_x_num_old <= 4 AND if_x_num_new >= 3 THEN real_qty ELSE NULL END)
        /SUM(CASE WHEN if_x_num_old <= 4 AND if_x_num_new >= 3 THEN df_real_qty ELSE NULL END) AS df_ro_4_3,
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
        SUM(CASE WHEN 'after_2' AND day_of_week_old IN ('1','2','3','4') AND day_of_week_new IN ('5','6','7') THEN real_qty ELSE NULL END)
        /SUM(CASE WHEN 'after_2' AND day_of_week_old IN ('1','2','3','4') AND day_of_week_new IN ('5','6','7') THEN gf_real_qty ELSE NULL END) AS gf_ro_after_2_new_rest, 
        SUM(CASE WHEN is_calendar_day = 'after_2' AND day_of_week_old IN ('5','6','7') AND day_of_week_new IN ('1','2','3','4') THEN real_qty ELSE NULL END)
        /SUM(CASE WHEN is_calendar_day = 'after_2' AND day_of_week_old IN ('5','6','7') AND day_of_week_new IN ('1','2','3','4') THEN df_real_qty ELSE NULL END) AS df_ro_after_2_old_rest,
        SUM(CASE WHEN 'after_2' AND day_of_week_old IN ('1','2','3','4') AND day_of_week_new IN ('5','6','7') THEN real_qty ELSE NULL END)
        /SUM(CASE WHEN 'after_2' AND day_of_week_old IN ('1','2','3','4') AND day_of_week_new IN ('5','6','7') THEN df_real_qty ELSE NULL END) AS df_ro_after_2_new_rest
    FROM alg_prd.dws_forecast_table_holiday_today_di
    WHERE ds = data_time
    AND ds >= '${bizdate_540}'
    AND ds <= '${bizdate_30}'
    GROUP BY store_code
)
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
FROM tb
