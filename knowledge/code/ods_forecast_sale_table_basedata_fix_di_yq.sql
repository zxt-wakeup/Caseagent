--odps sql 
--********************************************************************--
--创建时间:2022-11-09 10:18:30
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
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
      --排除节假日
      AND NOT EXISTS(SELECT 1 --日期/日期+门店
                    FROM alg_prd.ods_black_list_day b
                    where b.ds = a.ds 
                      and b.source in ('manual','low_sale','cp')
                      AND (a.store_code = b.store_code
                          OR (b.store_code = '*' AND b.category = '*' AND b.dish_code = '*'))
                      )
      --排除填报疫情日期
      AND NOT EXISTS(SELECT 1 --日期/日期+门店
                    FROM uds.ads_kunlun_epidemic_effect_df b
                    where b.ds = '${yestdate}'
                      and replace(substr(b.d_date,1,10),'-','') = a.ds
                      AND b.store_code = a.store_code
                      )
      AND NVL(real_qty,0) > 5
      --AND a.store_code = '109840'
    )
INSERT OVERWRITE TABLE alg_prd.ods_forecast_sale_table_basedata_fix_di PARTITION (ds='${bizdate}',cycle='yq')
SELECT a.store_code
      ,a.ds AS busi_date
      ,a.time_region
      ,CASE WHEN b1.flag IS NULL AND b2.store_code IS NULL AND b3.store_code IS NULL THEN a.buss_income_total ELSE c.buss_income_total END AS buss_income_total
      ,CASE WHEN b1.flag IS NULL AND b2.store_code IS NULL AND b3.store_code IS NULL THEN a.real_qty ELSE c.real_qty END AS real_qty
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
    (SELECT DISTINCT '${bizdate}' AS flag,store_code 
    FROM uds.ads_kunlun_epidemic_effect_df b
     where b.ds = '${yestdate}'
       and replace(substr(b.d_date,1,10),'-','') = '${bizdate}'
    ) b3
ON  a.ds = b3.flag
AND a.store_code = b3.store_code
LEFT JOIN 
    data_replace c
ON  a.store_code = c.store_code AND a.time_region = c.time_region
AND c.rn = 1
AND WEEKDAY(TO_DATE(a.ds,'yyyymmdd')) = c.week_day
WHERE 
    a.ds = '${bizdate}'
--AND a.store_code = '109840'

;
 