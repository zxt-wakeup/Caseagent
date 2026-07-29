--odps sql 
--********************************************************************--
--创建时间:2025-05-06 19:28:54
--创建者:黄泽艺-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
---

select *,'x' as flag from alg_prd.dim_date;

--- 
set odps.sql.type.system.odps2 = true;

DROP table if exists alg_prd.date_imformation_feature_hzy;
create table alg_prd.date_imformation_feature_hzy as 
WITH table1 as (
SELECT SUBSTR(date_key,1,4) as YEAR,holiday_type,MIN(date_key) as start_date,max(date_key) as end_date,
MIN(date_time) as min_d_date,MAX(date_time) as max_d_date
from alg_prd.dim_date where is_holiday=1 GROUP BY SUBSTR(date_key,1,4),holiday_type),

jq AS (SELECT replace(substr(date_time,1,10),'-','') AS adb_time
        FROM cmdm.dim_date_ya
        WHERE (holiday_type NOT IN ('1','9') OR is_working_day = '0' OR other_holiday_type <> '1')
          AND replace(substr(date_time,1,10),'-','') NOT IN ('20231023','20231101')
          ),

table2 as (
select *,DATEDIFF(max_d_date,min_d_date,'dd') + 1 as holiday_durations from table1),
table3 as (
select 
    a.date_key,
    a.date_time,
    a.is_holiday,
    a.holiday_type,
    a.other_holiday_type,
    a.quarter_of_year,
    a.month_of_year,
    a.day_of_week,
    a.day_of_month,
    a.week_of_year,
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
        end as holiday_rn,
CASE
                WHEN a.date_key NOT IN (SELECT adb_time FROM jq)
                AND TO_CHAR(DATEADD(TO_DATE(a.date_key,'yyyymmdd'), 1,'dd'),'yyyymmdd') IN (SELECT adb_time FROM jq)
                THEN 2 --今日工作日明日节假日
                WHEN a.date_key IN (SELECT adb_time FROM jq)
                AND TO_CHAR(DATEADD(TO_DATE(a.date_key,'yyyymmdd'), 1,'dd'),'yyyymmdd') NOT IN (SELECT adb_time FROM jq)
                THEN 3 --今日节假日明日工作日
                WHEN a.date_key IN (SELECT adb_time FROM jq)
                AND TO_CHAR(DATEADD(TO_DATE(a.date_key,'yyyymmdd'), 1,'dd'),'yyyymmdd') IN (SELECT adb_time FROM jq)
                THEN 4 --今日节假日明日节假日
                WHEN a.date_key NOT IN (SELECT adb_time FROM jq)
                AND TO_CHAR(DATEADD(TO_DATE(a.date_key,'yyyymmdd'), 1,'dd'),'yyyymmdd') NOT IN (SELECT adb_time FROM jq)
                AND DAYOFWEEK(TO_DATE(a.date_key,'YYYYMMDD')) = 2
                THEN 11 --今日工作日明日工作日 星期一
                WHEN a.date_key NOT IN (SELECT adb_time FROM jq)
                AND TO_CHAR(DATEADD(TO_DATE(a.date_key,'yyyymmdd'), 1,'dd'),'yyyymmdd') NOT IN (SELECT adb_time FROM jq)
                AND DAYOFWEEK(TO_DATE(a.date_key,'YYYYMMDD')) = 3
                THEN 12 --今日工作日明日工作日 星期二
                WHEN a.date_key NOT IN (SELECT adb_time FROM jq)
                AND TO_CHAR(DATEADD(TO_DATE(a.date_key,'yyyymmdd'), 1,'dd'),'yyyymmdd') NOT IN (SELECT adb_time FROM jq)
                AND DAYOFWEEK(TO_DATE(a.date_key,'YYYYMMDD')) = 4
                THEN 13 --今日工作日明日工作日 星期三
                WHEN a.date_key NOT IN (SELECT adb_time FROM jq)
                AND TO_CHAR(DATEADD(TO_DATE(a.date_key,'yyyymmdd'), 1,'dd'),'yyyymmdd') NOT IN (SELECT adb_time FROM jq)
                AND DAYOFWEEK(TO_DATE(a.date_key,'YYYYMMDD')) = 5
                THEN 14 --今日工作日明日工作日 星期四
            ELSE 11 END AS date_type
from (select *,'x' as flag from alg_prd.dim_date) a 
left join (select *,'x' as flag from alg_prd.dim_date) b on a.date_time>b.date_time and b.is_holiday=1 and a.flag=b.flag
left join (select *,'x' as flag from alg_prd.dim_date) c on a.date_time<c.date_time and c.is_holiday=1 and a.flag=c.flag
GROUP BY a.date_key,
    a.date_time,
    a.is_holiday,
    a.holiday_type,
    a.other_holiday_type,
    a.quarter_of_year,
    a.month_of_year,
    a.day_of_week,
    a.day_of_month,
    a.week_of_year)
select a.*,b.start_date,b.end_date,nvl(b.holiday_durations,0) as holiday_durations,if(a.date_key=b.end_date,1,0)  as is_end_holiday_date from table3 a 
        left join table2 b on a.holiday_type=b.holiday_type and SUBSTR(a.date_key,1,4)=b.year;

----
SELECT * from alg_prd.date_imformation_feature_hzy;

---
select store_code,qty,adb_time from alg_prd.dwd_forecast_table_basedata_lgbm_di
where ds=20250505 GROUP BY store_code,qty,adb_time ORDER BY store_code,adb_time;



--- 销量特征
CREATE table uat.ai_sale_hzy_feature1 as 
with table1 as (
SELECT
  store_code,
  busi_date,
  sum(real_qty) as real_qty
 FROM alg_prd.ods_forecast_sale_table_basedata_fix_di 
 WHERE ds > '20220101' 
 AND cycle = '1' GROUP BY store_code, busi_date ORDER BY store_code, busi_date)
 select a.store_code,a.real_qty,a.busi_date as b1,b.* from table1 a left JOIN (SELECT
                    date_key,
                    date_time,
                    is_holiday,
                    holiday_type,
                    other_holiday_type,
                    quarter_of_year,
                    month_of_year,
                    day_of_week,
                    day_of_month,
                    week_of_year,
                    last_holiday,
                    dif_last,
                    next_holiday,
                    dif_next,
                    is_next_holiday_and_today_work,
                    is_next_work_and_today_holiday,
                    holiday_rn,
                    start_date,
                    end_date,
                    holiday_durations,
                    is_end_holiday_date
                    FROM alg_prd.date_imformation_feature_hzy
) b on a.busi_date = b.date_key ;

--- 
select * from uat.ai_sale_hzy_feature1;

---
SELECT
 date_key,
 date_time,
 calendar_year,
 other_holiday_type,
 is_calendar_type
FROM alg_prd.dim_date_ya_new;
---


--
select  date_key,other_holiday_type  FROM alg_prd.dim_date where SUBSTR(date_key,1,4)='2025';


---
select * from alg_prd.date_imformation_feature_hzy;
---
SELECT  a.adb_time
        ,a.store_code
        ,max(a.real_tabs_num) as real_tabs_num
        ,max(a.total_table) as total_table
        ,a.capacity
FROM    alg_prd.dwd_put_in_foundation_di a
WHERE   a.ds> '${today800}';

---
drop table if exists uat.ai_push_forecast_basedata_v1;
CREATE table uat.ai_push_forecast_basedata_v1 as
with table1 as (
SELECT  a.adb_time
        ,a.store_code
        ,max(a.real_tabs_num) as real_tabs_num
        ,max(a.total_table) as total_table
        ,a.capacity
FROM    alg_prd.dwd_put_in_foundation_di a
WHERE   a.ds> '${today800}' and a.ds<='${bizdate}'
GROUP BY  a.adb_time
        ,a.store_code
        ,a.capacity),
base_imf as(
     SELECT 
        a.store_code
        ,max(a.real_tabs_num) as real_tabs_num
        ,max(a.total_table) as total_table
        ,a.capacity
FROM    alg_prd.dwd_put_in_foundation_di a
WHERE   a.ds='${bizdate}' GROUP BY a.store_code,a.capacity
 ),
 base_imf2 as(
 select replace(substr(adb_time,1,10),'-','') as adb_time,store_code,real_tabs_num,total_table,capacity from base_imf  
 LATERAL VIEW explode(sequence(TO_DATE('${today}', 'yyyymmdd'),TO_DATE('${today6}', 'yyyymmdd'),INTERVAL  1 DAY)) t as adb_time)
 ,
 base_imf3 as(
     select * from base_imf2
     UNION 
     select * from table1
 )
 ,
table2 as (
    select * from base_imf3 
    LATERAL VIEW explode(SEQUENCE(0, 23, 1)) t AS time

),
table3 as(
SELECT a.adb_time,a.store_code,a.real_tabs_num,a.total_table,a.capacity,a.time,if(NVL(busi_table_cou,0)<0,0,NVL(busi_table_cou,0)) as disperse_num
from table2 a 
left JOIN alg_prd.dwd_put_in_foundation_di b 
        on a.adb_time = b.adb_time 
            and a.store_code = b.store_code 
            and a.capacity=b.capacity
            and a.time=b.time
            and a.total_table=b.total_table
            and a.real_tabs_num = b.real_tabs_num
            and b.ds>'${today800}'),
weather_position as (
select a.*,b.weather_code as weather_code_night from(
SELECT
  store_code,
  city,
  city_level,
  province,
  mj,
  wk,
  adb_time,
  weather_code,
  air_temperature,
  num_residence,
  num_school,
  num_shopping,
  num_catering,
  num_sights FROM alg_prd.dwd_forecast_table_basedata_lgbm_di
 WHERE ds >0 and adb_time= ds and type='day' GROUP BY   store_code,
  city,
  city_level,
  province,
  mj,
  wk,
  adb_time,
  weather_code,
  air_temperature,
  num_residence,
  num_school,
  num_shopping,
  num_catering,
  num_sights) a left JOIN (SELECT
  store_code,
  city,
  city_level,
  province,
  mj,
  wk,
  adb_time,
  weather_code,
  air_temperature,
  num_residence,
  num_school,
  num_shopping,
  num_catering,
  num_sights FROM alg_prd.dwd_forecast_table_basedata_lgbm_di
 WHERE ds >0 and adb_time= ds and type='night' GROUP BY   store_code,
  city,
  city_level,
  province,
  mj,
  wk,
  adb_time,
  weather_code,
  air_temperature,
  num_residence,
  num_school,
  num_shopping,
  num_catering,
  num_sights) b on a.store_code=b.store_code and a.adb_time = b.adb_time 
),
position as (
    SELECT
  store_code,
  city,
  city_level,
  province,
  mj,wk,
  adb_time,
  num_residence,
  num_school,
  num_shopping,
  num_catering,
  num_sights FROM alg_prd.dwd_forecast_table_basedata_lgbm_di
 WHERE ds = ${bizdate} and adb_time= ds and type='day' GROUP BY   store_code,
  city,
  city_level,
  province,
  mj,
  wk,
  adb_time,
  num_residence,
  num_school,
  num_shopping,
  num_catering,
  num_sights
)
---  预测的特征1
SELECT 
        a.store_code,
        disperse_num,
        capacity,time,
        total_table,
        real_tabs_num,
        a.adb_time,
        b.is_holiday
        ,b.holiday_type
        ,b.other_holiday_type
        ,b.quarter_of_year
        ,b.date_type,
        month_of_year,
        day_of_week,
        day_of_month,
        week_of_year,
        dif_last,
        dif_next,
        is_next_holiday_and_today_work,
        is_next_work_and_today_holiday,
        holiday_rn,
        holiday_durations,
        is_end_holiday_date,
        d.city,
        d.city_level,
        d.province,
        d.mj,
        c.weather_code,
        c.air_temperature,
        d.num_residence,
        d.num_school,
        d.num_shopping,
        d.num_catering,
        d.num_sights,
        c.weather_code_night
from table3 a 
left JOIN alg_prd.date_imformation_feature_hzy b
on a.adb_time=b.date_key
left JOIN weather_position c
on a.store_code=c.store_code and a.adb_time=c.adb_time
left join position d  
on a.store_code=d.store_code
where  a.store_code 
    in (SELECT store_code from alg_prd.ads_aggregate_put_in_foundation_di 
            where ds=MAX_PT('alg_prd.ads_aggregate_put_in_foundation_di') GROUP BY store_code);

---

--- 
-- select *
-- from uat.ai_push_forecast_basedata_v1 
-- ORDER BY adb_time DESC;

---
select store_code,capacity,adb_time,SUM(disperse_num) as disperse_num_day
 from uat.ai_push_forecast_basedata_v1 GROUP BY store_code,capacity,adb_time;



--- 
DROP table if exists uat.ai_push_forecast_basedata_v2;
CREATE table if not exists uat.ai_push_forecast_basedata_v2 LIFECYCLE 30 as
select *,
    LAG(disperse_num, 7)  OVER (
        PARTITION BY store_code,capacity,time 
        ORDER BY adb_time ASC
    )  AS lag7_24_value
    ,LAG(disperse_num, 14)  OVER (
        PARTITION BY store_code,capacity,time 
        ORDER BY adb_time ASC
    )  AS lag14_24_value
    ,LAG(disperse_num, 21)  OVER (
        PARTITION BY store_code,capacity,time 
        ORDER BY adb_time ASC
    )  AS lag21_24_value
    ,LAG(disperse_num, 28)  OVER (
        PARTITION BY store_code,capacity,time 
        ORDER BY adb_time ASC
    )  AS lag28_24_value
    ,LAG(disperse_num, 35)  OVER (
        PARTITION BY store_code,capacity,time 
        ORDER BY adb_time ASC
    )  AS lag35_24_value
    ,LAG(disperse_num, 42)  OVER ( PARTITION BY store_code,capacity,time ORDER BY adb_time ASC ) AS lag42_24_value
    ,LAG(disperse_num, 49)  OVER ( PARTITION BY store_code,capacity,time ORDER BY adb_time ASC ) AS lag49_24_value
    ,LAG(disperse_num, 365)  OVER ( PARTITION BY store_code,capacity,time ORDER BY adb_time ASC ) AS lag365_24_value
    ,avg(disperse_num)  OVER (
        PARTITION BY store_code,capacity,time 
        ORDER BY adb_time ASC
        ROWS BETWEEN 13 PRECEDING AND 7 PRECEDING
    )  AS avg7_13_value
    ,avg(disperse_num)  OVER (
        PARTITION BY store_code,capacity,time 
        ORDER BY adb_time ASC
        ROWS BETWEEN 20 PRECEDING AND 14 PRECEDING
    )  AS avg14_20_value
from uat.ai_push_forecast_basedata_v1  ORDER BY adb_time desc;

--- 位置及历史天气
select adb_time,COUNT(1) from(
select a.*,b.weather_code as weather_code_night from(
SELECT
  store_code,
  city,
  city_level,
  province,
  mj,
  wk,
  adb_time,
  weather_code,
  air_temperature,
  num_residence,
  num_school,
  num_shopping,
  num_catering,
  num_sights FROM alg_prd.dwd_forecast_table_basedata_lgbm_di
 WHERE ds >0 and adb_time= ds and type='day' GROUP BY   store_code,
  city,
  city_level,
  province,
  mj,
  wk,
  adb_time,
  weather_code,
  air_temperature,
  num_residence,
  num_school,
  num_shopping,
  num_catering,
  num_sights) a left JOIN (SELECT
  store_code,
  city,
  city_level,
  province,
  mj,
  wk,
  adb_time,
  weather_code,
  air_temperature,
  num_residence,
  num_school,
  num_shopping,
  num_catering,
  num_sights FROM alg_prd.dwd_forecast_table_basedata_lgbm_di
 WHERE ds >0 and adb_time= ds and type='night' GROUP BY   store_code,
  city,
  city_level,
  province,
  mj,
  wk,
  adb_time,
  weather_code,
  air_temperature,
  num_residence,
  num_school,
  num_shopping,
  num_catering,
  num_sights) b on a.store_code=b.store_code and a.adb_time = b.adb_time ) GROUP BY adb_time;


---

SELECT COUNT(1) from  uat.ai_push_forecast_basedata_v2;

---
select * from uat.ai_push_forecast_basedata_v2 ORDER BY adb_time DESC ;


---
SELECT supplier from alg_prd.dwd_strategy_inputdata_merge_di 
where ds=MAX_PT('alg_prd.dwd_strategy_inputdata_merge_di') GROUP BY supplier;


---



---
INSERT OVERWRITE TABLE alg_prd_dev.ads_algo_material_recommend_check_df PARTITION (ds)
SELECT 
  city_name,
  store_code,
  store_name,
  parent_category_name,
  parent_category_id,
  category_name,
  category_id,
  material_code,
  material_name,
  real_qty_last5,
  open_num_last7,
  forecast_qty_2,
  nvl(recommendnum, 0),
  sorting_inventory,
  nvl(change_amount, 0),
  sorting_inventory_last1,
  nvl(change_amount_last1, 0),
  nvl(open_num_low, 0),
  nvl(open_num_high, 0),
  material_base_unit_code,
  material_base_unit_name,
  safe_inventory,
  nvl(surplus_available_stock, 0),
  version,
  business_type,
  divides,
  safe_day,
  add_last1,
  nvl(reduce_last1, 0),
  sell_num,
  nvl(trans_inventory_all, 0),
  nvl(sell_num_low, 0),
  nvl(sell_num_hight, 0),
  safe_inventory_avg,
  forecast_inventory_avg,
  recommendnum_hc,
  status,
  nvl(real_calc_sell, 0),
  forecast,
  recommendnum_1,
  recommendunit,
  nvl(max_qty, 0),
  shop_id,
  source_code,
  nvl(real_inventory, 0),
  nvl(receive, 0),
  nvl(trans_inventory_all_real, 0),
  nvl(trans_inventory_today, 0),
  nvl(trans_inventory_tomorrow, 0),
  material_replace_code,
  is_short_sku,
  expiration_date,
  max_inventory_date,
  date_of_stocking,
  non_daily_leading_time,
  recent_order_forbid_date_cnt,
  inventory_level,
  store_delivery_type,
  order_type,
  hood_sign,
  deliver_date,
  short_insurance_inventory,
  leading_time,
  sell_num_avg_today,
  sell_num_avg_tomorrow,
  sell_num_avg_after_tomorrow,
  sell_num_avg_yesterday,
  nvl(sell_num_avg_begin_inventory, 0),
  sell_num_avg_sellday,
  trans_sell_num_avg,
  spec_proportion,
  real_order_num,
  min_target_inventory,
  max_target_inventory,
  is_weekend,
  redeuce_today,
  is_thaw_time,
  is_chao_ma,
  forecast_today,
  forecast_tomorrow,
  forecast_after_tomorrow,
  rule_value,
  beginning_inventory,
  data_id,
  next_order_date,
  is_order_day,
  sales_days,
  is_open_gyl,
  is_sale,
  recommendunitcode,
  turnover_day,
  data_status,
  replace_material_status,
  area,
  order_inspection,
  is_distribute,
  if_manual_buffer,
  forecast_today_4,
  forecast_today_5,
  forecast_today_6,
  forecast_today_7,
  forecast_yesterday,
  calc_date_sale_log,
  foc_rate,
  hood_order_type,
  order_real_json,
  min_quantity,
  final_date,
  limit_quantity_day,
  nvl(one_low_goods_arrived, 0),
  nvl(one_tall_goods_arrived, 0),
  today_plan_shipment,
  recent_delivery_date,
  recent_ship_num,
  recent_delivery_date1,
  open_store_type,
  days_since_inventory,
  days_since_opengoods,
  recent_open_days,
  count_is_normal,
  dish_dd,
  dish_new_online_dd,
  is_new_type,
  nvl(future_onthewaynum, 0),
  t_one_refer_order,
  t1_one_refer_order,
  t2_one_refer_order,
  t3_one_refer_order,
  t4_one_refer_order,
  t5_one_refer_order,
  t6_one_refer_order,
  t7_one_refer_order,
  t_set_refer_order,
  t1_set_refer_order,
  t2_set_refer_order,
  t3_set_refer_order,
  t4_set_refer_order,
  t5_set_refer_order,
  t6_set_refer_order,
  t7_set_refer_order,
  0 ,
  ds
FROM alg_prd.ads_algo_material_recommend_check_df
WHERE ds = 2025052511;  
;  

---
select * from alg_prd_dev.ads_algo_material_recommend_check_df 
where ds=2025052511 and max_qty is NULL;

--
select spec_proportion,count(1) from alg_prd_dev.ads_algo_material_recommend_check_df 
where ds=2025052511 GROUP BY spec_proportion;


---
select unitmolecule/unitdenominator from alg_prd.ads_material_recommend_num_di where ds='result' and unitdenominator is NULL  GROUP BY 
unitmolecule/unitdenominator;



---
SELECT
  date_key,
  date_time,
  calendar_year,
  is_first_half_year,
  half_year_name,
  is_leap_year,
  quarter_of_year,
  quarter_name,
  month_of_year,
  month_of_year_name,
  week_of_year,
  day_of_week,
  day_of_week_name,
  day_of_month,
  day_of_year,
  is_last_day_of_month,
  is_weekend,
  is_holiday,
  lunar_date,
  is_solar_term,
  solar_term_name,
  is_working_day,
  holiday_type,
  other_holiday_type,
  holiday_tag,
  other_holiday_tag
 FROM alg_prd.dim_date
 WHERE  is_holiday=1 or other_holiday_type>1;


 ---
 SELECT
  recommendunit
 FROM alg_prd_dev.ads_algo_material_recommend_check_df
 WHERE ds = '2025052611' GROUP BY recommendunit;