--@exclude_input=cmdm.dim_date_ya
--@exclude_input=cmdm.dim_pub_store_basic_lite
--@exclude_output=alg_prd.ods_forecast_table_basedata_fix_di
--odps sql 
--********************************************************************--
--创建时间:2022-08-30 11:23:20
--创建者:孙文润 
--所属主题：算法
--功能说明：销售额、桌数预测合并节假日清洗表
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;





WITH data_replace AS 
    (SELECT store_code          --门店编码
           ,time_region         --营业日期
           ,real_qty            --开台时段/工作时段
           ,buss_income_total   --营业收入
           ,ds
           ,WEEKDAY(TO_DATE(ds,'yyyymmdd')) AS week_day     --星期
        ,ROW_NUMBER() OVER(PARTITION BY store_code,time_region,WEEKDAY(TO_DATE(ds,'yyyymmdd')) ORDER BY ds DESC) AS rn 
    FROM alg_prd.ods_forecast_sale_table_basedata_di a
    WHERE ds >= '${start}'
      AND ds < '${bizdate}'
      AND NOT EXISTS(SELECT 1 --日期/日期+门店
                    FROM alg_prd.ods_black_list_day b
                    where b.ds = a.ds 
                      and b.source in ('manual','low_sale','cp')
                      AND (a.store_code = b.store_code
                          OR (b.store_code = '*' AND b.category = '*' AND b.dish_code = '*'))
                      )
      AND NVL(real_qty,0) > 5
    )
INSERT OVERWRITE TABLE alg_prd.ods_forecast_sale_table_basedata_fix_di PARTITION (ds='${bizdate}',cycle='1')
SELECT a.store_code
      ,a.ds AS busi_date
      ,a.time_region
      ,CASE WHEN b1.flag IS NULL AND b2.store_code IS NULL THEN a.buss_income_total ELSE c.buss_income_total END AS buss_income_total
      ,CASE WHEN b1.flag IS NULL AND b2.store_code IS NULL THEN a.real_qty ELSE c.real_qty END AS real_qty
      ,GETDATE()
FROM 
    alg_prd.ods_forecast_sale_table_basedata_di a
LEFT JOIN 
    (SELECT DISTINCT '${bizdate}' AS flag 
    FROM alg_prd.ods_black_list_day b
    WHERE store_code = '*' AND category = '*' AND dish_code = '*'
    AND ds = '${bizdate}'
    ) b1 
ON  a.ds = b1.flag
LEFT JOIN 
    (SELECT DISTINCT '${bizdate}' AS flag,store_code 
    FROM alg_prd.ods_black_list_day b
    WHERE category = '*' AND dish_code = '*'
    AND ds = '${bizdate}'
    ) b2 
ON  a.ds = b2.flag
AND a.store_code = b2.store_code
LEFT JOIN 
    data_replace c
ON  a.store_code = c.store_code AND a.time_region = c.time_region
AND c.rn = 1
AND WEEKDAY(TO_DATE(a.ds,'yyyymmdd')) = c.week_day
WHERE 
    a.ds = '${bizdate}'

;
--select * from alg_prd.ods_forecast_sale_table_basedata_fix_di where ds = 20220702 and cycle = '7'

INSERT OVERWRITE TABLE alg_prd.ods_forecast_sale_table_basedata_fix_di PARTITION (ds='${bizdate}',cycle='7')
SELECT a.store_code
      ,'${ds_begin}' || '-' || '${bizdate}' AS busi_date
      ,a.time_region
      ,a.buss_income_total
      ,a.real_qty
      ,GETDATE()
FROM (SELECT store_code,time_region
            ,REGEXP_REPLACE(CONCAT_WS(',',SORT_ARRAY(
                COLLECT_LIST(CONCAT_WS(':',ds, CAST(NVL(buss_income_total,'0') AS DOUBLE ))))),'\\d{8}:','') 
                AS buss_income_total
            ,REGEXP_REPLACE(CONCAT_WS(',',SORT_ARRAY(
                COLLECT_LIST(CONCAT_WS(':',ds, CAST(NVL(real_qty,'0') AS BIGINT ))))),'\\d{8}:','') 
                AS real_qty
        FROM alg_prd.ods_forecast_sale_table_basedata_fix_di a                         
       WHERE ds >= '${ds_begin}' AND ds <= '${bizdate}'        
       AND cycle = '1'  

       GROUP BY store_code,time_region
    ) a
WHERE a.store_code IN (SELECT store_code 
                         FROM cmdm.dim_pub_store_basic_lite 
                        WHERE ds = '${yestdate}'
                          AND store_type = '大陆')


;

