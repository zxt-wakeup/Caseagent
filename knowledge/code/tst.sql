SELECT * from hzy_predict_future_sales0731;


select count(1) from (SELECT DISTINCT store_code,adb_time,qty from alg_prd.dwd_forecast_table_basedata_lgbm_di where ds = MAX_PT("alg_prd.dwd_forecast_table_basedata_lgbm_di") or ds = 20230624 or ds =20230326);


SELECT DISTINCT adb_time from alg_prd.dwd_forecast_table_basedata_lgbm_di where ds = MAX_PT("alg_prd.dwd_forecast_table_basedata_lgbm_di") or ds = 20230624 or ds =20230326;


SELECT store_code,ds,time_region,sum(real_qty) as real_qty from alg_prd.ods_forecast_sale_table_basedata_di where ds>20230101 GROUP BY store_code,ds,time_region;



SELECT * from alg_prd.ods_forecast_sale_table_basedata_di where ds=MAX_PT("alg_prd.ods_forecast_sale_table_basedata_di");

select *from (SELECT DISTINCT store_code,dish_unicode,ds,sale_quantity from alg_prd.ods_forecast_dish_sale_statistics_fix_di where ds>20230801);

--- 桌数信息
select adb_time,sum(qty) as qty from alg_prd.dwd_forecast_table_basedata_lgbm_di 
where ds='20250505' and store_code='100656' GROUP BY adb_time;


---
SELECT 
        ds,SUM(real_qty) as qty                                         
    FROM     
        alg_prd.ods_forecast_sale_table_basedata_di a                            
    WHERE    
        ds > 20250405 and store_code='100656' GROUP BY ds;
---


SELECT date_time,date_key,is_holiday,is_weekend,holiday_type,other_holiday_type
 from cmdm.dim_date_ya;


---
SELECT SUBSTR(date_key,1,4) as YEAR,date_time,date_key,is_holiday,is_weekend,holiday_type,other_holiday_type
from alg_prd.dim_date;
--- 


-- 节假日长度
WITH table1 as (
SELECT SUBSTR(date_key,1,4) as YEAR,holiday_type,MIN(date_key) as start_date,max(date_key) as end_date,
MIN(date_time) as min_d_date,MAX(date_time) as max_d_date
from alg_prd.dim_date where is_holiday=1 GROUP BY SUBSTR(date_key,1,4),holiday_type)
select *,DATEDIFF(max_d_date,min_d_date,'dd') + 1 as holiday_durations from table1;

---
WITH table1 as (
SELECT SUBSTR(date_key,1,4) as YEAR,holiday_type,MIN(date_key) as start_date,max(date_key) as end_date,
MIN(date_time) as min_d_date,MAX(date_time) as max_d_date
from alg_prd.dim_date where is_holiday=1 GROUP BY SUBSTR(date_key,1,4),holiday_type),
table2 as (
select *,DATEDIFF(max_d_date,min_d_date,'dd') + 1 as holiday_durations from table1),
table3 as (
select 
    a.date_key,
    a.date_time,
    a.is_holiday,
    a.holiday_type,
    a.other_holiday_type,
    max(b.date_time) as last_holiday,
    DATEDIFF(a.date_time,max(b.date_time),'dd') as dif_last,
    min(c.date_time) as next_holiday,
    DATEDIFF(min(c.date_time),a.date_time,'dd') as dif_next,
    CASE 
        when a.is_holiday=0 and DATEDIFF(min(c.date_time),a.date_time,'dd')=1 then 1 
        else 0 end as is_next_holiday_and_today_work,
    CASE 
        when a.is_holiday=1 and DATEDIFF(min(c.date_time),a.date_time,'dd')>1 then 1 
        else 0 end as is_next_work_and_today_holiday,
    CASE 
        when a.is_holiday=0  then 0 
        else ROW_NUMBER() OVER (PARTITION BY SUBSTR(a.date_key,1,4),a.holiday_type ORDER BY a.date_time) 
        end as holiday_rn
from (select *,'x' as flag from alg_prd.dim_date) a 
left join (select *,'x' as flag from alg_prd.dim_date) b on a.date_time>b.date_time and b.is_holiday=1 and a.flag=b.flag
left join (select *,'x' as flag from alg_prd.dim_date) c on a.date_time<c.date_time and c.is_holiday=1 and a.flag=c.flag
GROUP BY a.date_key,
    a.date_time,
    a.is_holiday,
    a.holiday_type,
    a.other_holiday_type)
select a.*,b.start_date,b.end_date,nvl(b.holiday_durations,0),if(a.date_key=b.end_date,1,0) is_end_holiday_date from table3 a 
        left join table2 b on a.holiday_type=b.holiday_type and SUBSTR(a.date_key,1,4)=b.year;

-- 3. 节后几天
-- 4. 节前几天
-- 5. 节假日长度
-- 6. 该节假日的第几天
-- 7. 是否节假日最后一天
---