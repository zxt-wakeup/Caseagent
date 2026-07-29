--odps sql 
--********************************************************************--
--创建时间:2026-06-25 09:58:52
--创建者:张敏-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
WITH gfr AS 
(
    SELECT  TO_CHAR(use_date,'yyyymmdd') use_date
    FROM    argo_2.ads_alg_ieos_marketing_calendar_df
    WHERE   ds = MAX_PT('argo_2.ads_alg_ieos_marketing_calendar_df')
    AND     DATEDIFF(use_date,TO_DATE('${bizdate}','yyyymmdd')) >= 2
    AND     DATEDIFF(TO_DATE('${bizdate+6}','yyyymmdd'),use_date) >= 0
    AND     date_attribute = 1
)
,history_sale_amt_pre_table AS 
(
    SELECT  COALESCE(t2.pos_store_id,t3.pos_store_id) pos_store_id
            ,SUM(account_dish_ti) sale_amt
            ,SUM(qty) table_cnt
            ,SUM(account_dish_ti) / SUM(qty) sale_amt_per_table
    FROM    (
                SELECT  store_code
                        ,busi_date
                        ,time_region
                        ,NVL(actual_bill_money,0) - NVL(goods_money,0) AS account_dish_ti
                        ,NVL(busi_table_cou,0) AS qty
                        ,ds
                FROM    edw_prd.dwd_trd_pos_bill_di
                WHERE   ds >= '${bizdate-60}'
                AND     ds <= '${bizdate-1}'
                AND     pay_status = 2
                AND     sales_mode = 1
            ) t1
    LEFT JOIN argo_2.ads_algo_gyl_base_organization_day_df t2
    ON      t1.store_code = t2.store_code
    AND     t2.ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
    LEFT JOIN argo_2.ads_algo_gyl_base_organization_day_df t3
    ON      t1.store_code = t3.store_old_code
    AND     t3.ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
    GROUP BY COALESCE(t2.pos_store_id,t3.pos_store_id)
    UNION
    SELECT  t2.pos_store_id pos_store_id
            ,SUM(orig_total) sale_amt
            ,SUM(table_num) table_cnt
            ,SUM(orig_total) / SUM(table_num) sale_amt_per_table
    FROM    uds.ads_trd_yqkr_daily_report_di t1
    LEFT JOIN   (
                    SELECT  shop_id
                            ,MAX(pos_store_id) pos_store_id
                    FROM    argo_2.dwd_algo_table_forecast_day_di
                    WHERE   ds = MAX_PT('argo_2.dwd_algo_table_forecast_day_di')
                    GROUP BY shop_id
                ) t2
    ON      t1.shop_id = t2.shop_id
    WHERE   t1.ds >= '${bizdate-60}'
    AND     t1.ds <= '${bizdate-1}'
    GROUP BY t2.pos_store_id
)
,wm_turnover AS 
(
    SELECT  wm.pos_store_id
            ,wm.forecast_date
            ,wm.forecast_turnover
    FROM    (
                SELECT  COALESCE(b.pos_store_id,b1.pos_store_id) pos_store_id
                        ,forecast_date
                        ,SUM(forecast_turnover) forecast_turnover
                FROM    alg_prd.dwd_algo_takeout_forecast_di a
                LEFT JOIN argo_2.ads_algo_gyl_base_organization_day_df b
                ON      a.ts_store_code = b.store_code
                AND     b.ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
                LEFT JOIN argo_2.ads_algo_gyl_base_organization_day_df b1
                ON      a.ts_store_code = b1.store_old_code
                AND     b1.ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
                WHERE   a.ds = MAX_PT('alg_prd.dwd_algo_takeout_forecast_di')
                AND     COALESCE(b.pos_store_id,b1.pos_store_id) IS NOT NULL
                GROUP BY COALESCE(b.pos_store_id,b1.pos_store_id)
                         ,forecast_date
            ) wm
    INNER JOIN gfr
    ON      wm.forecast_date = gfr.use_date
)
,wm_to_table AS 
(
    SELECT  a.pos_store_id
            ,a.forecast_date
            ,CAST(ROUND(a.forecast_turnover / b.sale_amt_per_table,0) AS INT) AS table_cnt
            ,a.forecast_turnover
            ,b.sale_amt_per_table
    FROM    wm_turnover a
    LEFT JOIN history_sale_amt_pre_table b
    ON      a.pos_store_id = b.pos_store_id
)
,forecast_table AS 
(
    SELECT  COALESCE(b.pos_store_id,b1.pos_store_id) pos_store_id
            ,forecast_date
            ,SUM(forecast_qty) forecast_table_qty
    FROM    (
                SELECT  t1.store_code
                        ,t1.forecast_date
                        ,t1.forecast_qty
                FROM    alg_prd.dws_forecast_table_result_di t1
                INNER JOIN gfr
                ON      t1.forecast_date = gfr.use_date
                WHERE   t1.ds = MAX_PT('alg_prd.dws_forecast_table_result_di')
            ) a
    LEFT JOIN argo_2.ads_algo_gyl_base_organization_day_df b
    ON      a.store_code = b.store_code
    AND     b.ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
    LEFT JOIN argo_2.ads_algo_gyl_base_organization_day_df b1
    ON      a.store_code = b1.store_old_code
    AND     b1.ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
    GROUP BY COALESCE(b.pos_store_id,b1.pos_store_id)
             ,forecast_date
    UNION
    SELECT  pos_store_id
            ,forecast_date
            ,SUM(forecast_qty) forecast_table_qty
    FROM    argo_2.dwd_algo_table_forecast_day_di t1
    INNER JOIN gfr
    ON      t1.forecast_date = gfr.use_date
    WHERE   ds = MAX_PT('argo_2.dwd_algo_table_forecast_day_di')
    GROUP BY pos_store_id
             ,forecast_date
)
,gfr_table_cnt AS 
(
    SELECT  pos_store_id
            ,forecast_date
            ,SUM(CAST(forecast_table_cnt AS INT)) AS forecast_table_cnt
    FROM    (
                SELECT  pos_store_id
                        ,forecast_date
                        ,table_cnt AS forecast_table_cnt
                FROM    wm_to_table
                UNION ALL
                SELECT  pos_store_id
                        ,forecast_date
                        ,forecast_table_qty AS forecast_table_cnt
                FROM    forecast_table
            ) 
    WHERE   pos_store_id IS NOT NULL
    GROUP BY pos_store_id
             ,forecast_date
)
INSERT OVERWRITE TABLE argo_2_dev.dwd_smooth_mid_ordering_peak_date_df_zhangmin_test PARTITION (ds = '${bizdate}11')
SELECT  pos_store_id
        ,forecast_date
        ,forecast_table_cnt
FROM    gfr_table_cnt
WHERE   forecast_table_cnt >= 450
AND     forecast_table_cnt <= 600
;