--@exclude_input=alg_prd.ods_alg_ieos_marketing_calendar_df
--@exclude_input=alg_prd.ads_alg_src_ieos_marketing_calendar_df
--@exclude_input=alg_prd.dim_date
--odps sql 
--********************************************************************--
--创建时间:2025-02-20 10:27:15
--创建者:侯明辉-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH details AS
 (SELECT a.store_code,
         a.ds,
         b.week_day,
         b.use_date,
         b.date_attribute,
         a.forecast_qty,
         a.real_qty AS table_num,
         ROW_NUMBER() OVER(PARTITION BY a.store_code, b.week_day ORDER BY b.use_date DESC) AS rn
    FROM (SELECT a.store_code,
                 a.ds,
                 sum(if(real_qty>0,1,NULL )) flg,
                 SUM(a.forecast_qty) AS forecast_qty,
                 SUM(a.real_qty) AS real_qty
            FROM alg_prd.ads_forecast_table_evaluation_di a
           WHERE a.ds >= TO_CHAR(DATE_SUB(TO_DATE('${today}', 'yyyymmdd'), 50),
                                 'yyyymmdd')
             AND a.ds <= TO_CHAR(DATE_SUB(TO_DATE('${today}', 'yyyymmdd'), 1),
                                 'yyyymmdd')
             AND a.model = 'final' and real_qty<>0
           GROUP BY a.store_code, a.ds
           HAVING flg=2) a
    INNER JOIN (
        SELECT TO_CHAR(use_date,'yyyymmdd') use_date,week_day,date_attribute,sales_blacklist
        FROM alg_prd.ods_alg_ieos_marketing_calendar_df
        WHERE ds = '${today}' AND nvl(sales_blacklist,0)=0 
      ) b
      ON b.use_date = a.ds
),
base AS
 (SELECT a.store_code,
         CAST(ROUND(SUM(IF(a.date_attribute=2, a.table_num, 0)) /
                  SUM(IF(a.date_attribute=2, 1, 0)),0) AS INT) AS table_num_min
         ,CAST(ROUND(SUM(IF(a.date_attribute=1, a.table_num, 0)) /
                  SUM(IF(a.date_attribute=1, 1, 0)),0) AS INT) AS table_num_max
    FROM details a
   WHERE a.rn <= 2
   GROUP BY a.store_code
)

INSERT OVERWRITE TABLE alg_prd.ads_store_table_min_max_di PARTITION(ds = '${today}')
SELECT a.store_code,
       a.table_num_min,
       a.table_num_max
FROM base a
ORDER BY a.store_code;


