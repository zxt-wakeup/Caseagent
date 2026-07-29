--odps sql 
--********************************************************************--
--创建时间:2025-04-22 17:18:40
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE alg_prd_dev.ods_alg_ieos_marketing_calendar_item_df PARTITION(ds)
SELECT 
*
FROM 
alg_prd.ods_alg_ieos_marketing_calendar_item_df
WHERE ds = '${today}'

SELECT 
	TO_CHAR(use_date, 'yyyymmdd') use_date
	,week_day
	,date_attribute
	,sales_blacklist
	,ds
FROM 
	alg_prd.ads_alg_ieos_marketing_calendar_df 
WHERE ds = MAX_PT(alg_prd.ads_alg_ieos_marketing_calendar_df)

select MAX_PT(alg_prd.ads_alg_ieos_marketing_calendar_df)

INSERT OVERWRITE alg_prd_dev.ods_alg_ieos_marketing_calendar_item_df PARTITION(ds)
SELECT 
*
FROM 
alg_prd.ads_alg_ieos_marketing_calendar_df 
WHERE ds = '${today}'

SELECT *
FROM alg_prd.ads_forecast_table_evaluation_di a
WHERE a.ds >= '${today}'
    AND a.model = 'final' and forecast_qty>0 AND  store_code='103551'

SELECT *
FROM alg_prd.dws_forecast_table_result_di
WHERE ds = '${bizdate}'

SELECT * FROM
alg_prd.ods_alg_ieos_marketing_calendar_df
WHERE ds = '${today}' AND sales_blacklist

SELECT 
use_date,week_day,
date_attribute,
case when week_day in ('星期六','星期日') and date_attribute=1 THEN 1
ELSE 0 END AS is_weekend
FROM
alg_prd.ads_alg_ieos_marketing_calendar_df
WHERE ds = '${today}';

SELECT * from alg_prd.dim_date



SELECT *
FROM alg_prd.ads_alg_ieos_marketing_calendar_item_df
WHERE ds = '${today}' and festival_holiday_num!=1;

SELECT *
FROM alg_prd.ods_alg_ieos_marketing_calendar_df
WHERE ds = '20250604';

SELECT *
FROM alg_prd.ods_alg_ieos_marketing_calendar_item_df a 
LEFT JOIN alg_prd.ods_alg_ieos_marketing_calendar_df b on a.use_date=b.use_date
WHERE a.ds = '${today}' and b.ds = '${today}' and nvl(sales_blacklist,0)!=0
AND TO_CHAR(a.use_date,'yyyymmdd')>20250501
;
