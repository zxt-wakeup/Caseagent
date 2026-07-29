--- 套餐预测

SELECT
  store_code,
  store_name,
  package_dish_code,
  package_dish_name,
  dish_code,
  dish_unicode,
  dish_name,
  area_city_id,
  pro_id,
  day_of_week,
  is_weekend,
  combo_for_psnnum,
  real_qty,
  ds
 FROM alg_prd.dwd_pg_regularly_task_di
 WHERE ds = '20260309';

 ---
 SELECT
  id,
  shop_id,
  dish_code,
  dish_relate_id,
  applicable_people,
  i18n,
  dr,
  create_by,
  create_time,
  update_by,
  update_time,
  ts,
  combination_cost,
  combination_rate,
  combination_discount,
  combination_sell_begin_time,
  combination_sell_end_time,
  combination_use_type,
  combination_remark,
  is_lonely,
  ds
 FROM udi.src_ipms_pro_dish_normal_ext_df
 WHERE ds = '20260309'
 and combination_use_type=2
  ORDER BY create_time DESC;



--- 当前数据
select * from alg_prd.dwd_pg_regularly_task_di where ds='20260309';

---
SELECT
  poi_id,
  product_id,
  product_name,
  store_code,
  store_name,
  item_code,
  item_name,
  out_id,
  sold_start_time,
  sold_ent_time,
  use_start_date,
  use_end_date,
  update_time,
  create_time,
  origin_amount,
  actual_amount,
  show_channel,
  use_date_type,
  day_duration,
  can_no_use_date,
  enable,
  days_of_week,
  holidays,
  date_list,
  holiday_dates,
  use_time_type,
  status,
  time_period,
  template_type,
  dish_code,
  dish_unicode,
  dish_show_name,
  ds
 FROM uds.ads_mbr_marketing_sync_dy_product_info_df
 WHERE ds = '20260310' and template_type='兑换券' and dish_code is not null;

 ---- 
 --
 SELECT 
*
  FROM uds.ads_mbr_marketing_sync_dy_product_info_df
 WHERE ds = '20260310' and template_type='兑换券' and dish_code is not null ;


---店、菜品
SELECT store_code,dish_code,COUNT(1)  FROM uds.ads_mbr_marketing_sync_dy_product_info_df
 WHERE ds = '20260310' and template_type='兑换券' and dish_code is not null  GROUP BY store_code,dish_code;
-- 
 SELECT 
MAX(days_of_week),MAX(date_list)
  FROM uds.ads_mbr_marketing_sync_dy_product_info_df
 WHERE ds = '20260310' and template_type='兑换券' and store_code='110064' and dish_code='1000001294' and dish_code is not null ;
 ---

---
SELECT COUNT(1) from(
select
    store_code,
    dish_code
from uds.ads_mbr_marketing_sync_dy_product_info_df
where ds = '20260310'
    and template_type = '兑换券'
    and dish_code is not null
group by
    store_code,
    dish_code);



---
 select
        show_channel
from uds.ads_mbr_marketing_sync_dy_product_info_df
where ds > '20260101' AND template_type='兑换券' GROUP BY show_channel
;
 select
        use_date_type
from uds.ads_mbr_marketing_sync_dy_product_info_df
where ds > '20260101' AND template_type='兑换券' GROUP BY use_date_type
;
 select
        use_time_type
from uds.ads_mbr_marketing_sync_dy_product_info_df
where ds > '20260101' AND template_type='兑换券' GROUP BY use_time_type
;

---
 select
        date_list
from uds.ads_mbr_marketing_sync_dy_product_info_df
where ds > '20260110' GROUP BY date_list;

--- 
select
        time_period
from uds.ads_mbr_marketing_sync_dy_product_info_df
where ds > '20260110' GROUP BY time_period;

--- 
select
        days_of_week
from uds.ads_mbr_marketing_sync_dy_product_info_df
where ds > '20260110' GROUP BY days_of_week;
--- 

--- 
drop table if EXISTS uat.ai_order_tc_forecast_0316;
create table uat.ai_order_tc_forecast_0316 as
with p_imf as (
    select
        store_code,
        dish_code,
        ds,
        min(sold_start_time)  as sold_start_time,
        max(sold_ent_time)    as sold_ent_time,
        min(use_start_date)   as use_start_date,
        max(use_end_date)     as use_end_date,
        max(show_channel)     as show_channel,
        max(use_date_type)    as use_date_type,
        max(use_time_type)    as use_time_type,
        max(days_of_week)     as days_of_week,
        max(holidays)         as holidays,
        max(date_list)        as date_list,
        max(time_period)      as time_period
    from uds.ads_mbr_marketing_sync_dy_product_info_df
    where ds >= ${month_2}
      and template_type = '兑换券'
      and dish_code is not null
    group by
        store_code,
        dish_code,
        ds
),
a_base as (
    select *
    from alg_prd.dwd_pg_regularly_task_di
    where ds >= ${month_2}
)
select
    a.*,
    b.sold_start_time,
    b.sold_ent_time,
    b.use_start_date,
    b.use_end_date,
  -- 将 show_channel 转为数值
    CASE show_channel
        WHEN '线下活动' THEN 1
        WHEN '不限制' THEN 2
        WHEN '仅直播间展示' THEN 3
        WHEN '直播间+获客卡' THEN 4
        ELSE NULL  -- 未知或异常值可根据需要处理，例如 -1 或 0
    END AS show_channel_num,

    -- 将 use_date_type 转为数值
    CASE use_date_type
        WHEN '指定日期' THEN 1
        WHEN '指定天数' THEN 2
        ELSE NULL
    END AS use_date_type_num,

    -- 将 use_time_type 转为数值
    CASE use_time_type
        WHEN '仅限定时间可用' THEN 1
        WHEN '全天可用' THEN 2
        ELSE NULL
    END AS use_time_type_num,
    b.days_of_week as no_use_day,
    b.holidays    as no_use_holiday,
    b.date_list   as no_use_date,
    b.time_period,
     case 
        when  b.days_of_week is not null 
             and array_contains(split(b.days_of_week, ','), cast(day_of_week as string))
            then 0
        
        when b.date_list is not null 
             and replace(b.date_list,'-','') LIKE concat('%',a.ds,'%')
            then 0
        else 1
    end as is_sale
from a_base a
RIGHT  join p_imf b
    on a.store_code = b.store_code
   and a.package_dish_code = b.dish_code
   and a.ds = b.ds
;
---
drop table if EXISTS uat.ai_order_tc_forecast_0316;

create table uat.ai_order_tc_forecast_0316 as
with p_imf as (
    select
        store_code,
        dish_code,
        ds,
        min(sold_start_time)  as sold_start_time,
        max(sold_ent_time)    as sold_ent_time,
        min(use_start_date)   as use_start_date,
        max(use_end_date)     as use_end_date,
        max(show_channel)     as show_channel,
        max(use_date_type)    as use_date_type,
        max(use_time_type)    as use_time_type,
        max(days_of_week)     as days_of_week,
        max(holidays)         as holidays,
        max(date_list)        as date_list,
        max(time_period)      as time_period
    from uds.ads_mbr_marketing_sync_dy_product_info_df
    where ds >= ${month_2}
      and template_type = '兑换券'
      and dish_code is not null
    group by
        store_code,
        dish_code,
        ds
),

a_base as (
    select *
    from alg_prd.dwd_pg_regularly_task_di
    where ds >= ${month_2}
),

weather as (
    select
        store_code,
        ds,
        case
            when day_weather = '雾' then '18'
            when day_weather = '大雨' then '09'
            when day_weather = '中雨' then '08'
            when day_weather = '大暴雨' then '11'
            when day_weather = '阵雨' then '03'
            when day_weather = '多云' then '01'
            when day_weather = '晴' then '00'
            when day_weather = '小雨' then '07'
            when day_weather = '阴' then '02'
            when day_weather = '暴雨' then '10'
            when day_weather = '雷阵雨' then '04'
            else day_weather_code
        end as day_weather_code,
        day_air_temperature,
        case
            when night_weather = '雾' then '18'
            when night_weather = '大雨' then '09'
            when night_weather = '中雨' then '08'
            when night_weather = '大暴雨' then '11'
            when night_weather = '阵雨' then '03'
            when night_weather = '多云' then '01'
            when night_weather = '晴' then '00'
            when night_weather = '小雨' then '07'
            when night_weather = '阴' then '02'
            when night_weather = '暴雨' then '10'
            when night_weather = '雷阵雨' then '04'
            else night_weather_code
        end as night_weather_code,
        night_air_temperature
    from alg_prd.ods_future_weather_week_di
    where ds >= ${month_2}
),

poi as (
    select
        store_code,
        nvl(num_residence, 0) as num_residence,
        if(nvl(num_school, 0) >= 1, 1, 0) as num_school,
        if(nvl(num_shopping, 0) >= 1, 1, 0) as num_shopping,
        case
            when nvl(num_catering, 0) > 0  and nvl(num_catering, 0) <= 5  then 1
            when nvl(num_catering, 0) > 5  and nvl(num_catering, 0) <= 10 then 2
            when nvl(num_catering, 0) > 10 and nvl(num_catering, 0) <= 15 then 3
            when nvl(num_catering, 0) > 15 and nvl(num_catering, 0) <= 20 then 4
            when nvl(num_catering, 0) > 20 and nvl(num_catering, 0) <= 25 then 5
            when nvl(num_catering, 0) > 25 and nvl(num_catering, 0) <= 30 then 6
            when nvl(num_catering, 0) > 30 and nvl(num_catering, 0) <= 35 then 7
            when nvl(num_catering, 0) > 35 and nvl(num_catering, 0) <= 40 then 8
            when nvl(num_catering, 0) > 40 and nvl(num_catering, 0) <= 45 then 9
            when nvl(num_catering, 0) > 45 then 0
            else 0
        end as num_catering,
        case
            when nvl(num_sights, 0) = 0 then 0
            when nvl(num_sights, 0) = 1 then 1
            when nvl(num_sights, 0) = 2 then 2
            when nvl(num_sights, 0) = 3 then 3
            when nvl(num_sights, 0) = 4 then 4
            when nvl(num_sights, 0) >= 5 then 5
            else 0
        end as num_sights
    from alg_prd.ods_store_poi_features_df
    where ds = '20240710'
)

select
    a.*,
    b.sold_start_time,
    b.sold_ent_time,
    b.use_start_date,
    b.use_end_date,

    case b.show_channel
        when '线下活动' then 1
        when '不限制' then 2
        when '仅直播间展示' then 3
        when '直播间+获客卡' then 4
        else null
    end as show_channel_num,

    case b.use_date_type
        when '指定日期' then 1
        when '指定天数' then 2
        else null
    end as use_date_type_num,

    case b.use_time_type
        when '仅限定时间可用' then 1
        when '全天可用' then 2
        else null
    end as use_time_type_num,

    b.days_of_week as no_use_day,
    b.holidays     as no_use_holiday,
    b.date_list    as no_use_date,
    b.time_period,

    case
        when b.days_of_week is not null
             and array_contains(split(b.days_of_week, ','), cast(a.day_of_week as string))
            then 0
        when b.date_list is not null
             and replace(b.date_list, '-', '') like concat('%', a.ds, '%')
            then 0
        else 1
    end as is_sale,

    w.day_weather_code,
    w.day_air_temperature,
    w.night_weather_code,
    w.night_air_temperature,

    p.num_residence,
    p.num_school,
    p.num_shopping,
    p.num_catering,
    p.num_sights
        ,CAST((NVL(w.day_air_temperature,0) + NVL(w.night_air_temperature,0)) / 2.0 AS DOUBLE) AS avg_temp
        ,CAST(NVL(w.day_air_temperature,0) - NVL(w.night_air_temperature,0) AS DOUBLE) AS diurnal_temp_diff
        ,CASE   WHEN w.day_weather_code IN ('07','08','09','10','11','04') THEN 1
                ELSE 0
        END AS is_bad_weather
from a_base a
right join p_imf b
    on a.store_code = b.store_code
   and a.package_dish_code = b.dish_code
   and a.ds = b.ds
left join weather w
    on b.store_code = w.store_code
   and b.ds = w.ds
left join poi p
    on b.store_code = p.store_code
;
--- null 25000 not null 624w
select * from uat.ai_order_tc_forecast_0316 where store_code is not NULL;
--
drop TABLE uat.ai_order_tc_forecast_0316_o;
create table uat.ai_order_tc_forecast_0316_o as 
SELECT
  store_code,
  package_dish_code,
  dish_code,
  dish_unicode,
  area_city_id,
  pro_id,
  day_of_week,
  is_weekend,
  combo_for_psnnum,
  real_qty,
  ds,
  sold_start_time,
  sold_ent_time,
  show_channel_num,
  use_date_type_num,
  use_time_type_num,
  no_use_day,
  no_use_holiday,
  no_use_date,
  time_period,
  is_sale,
  day_weather_code,
  day_air_temperature,
  night_weather_code,
  night_air_temperature,
  num_residence,
  num_school,
  num_shopping,
  num_catering,
  num_sights,
  avg_temp,
  diurnal_temp_diff,
  is_bad_weather
 FROM uat.ai_order_tc_forecast_0316;
---
SELECT * from uat.ai_order_tc_forecast_0316_o;

--
SELECT COUNT(1) from uat.ai_order_tc_forecast_0316_o;

--- 
---
select ds,is_sale,no_use_day,no_use_holiday,no_use_date from(
select *,    case 
        when no_use_day is not null 
             and array_contains(split(no_use_day, ','), cast(day_of_week as string))
            then 0
        
        when no_use_date is not null 
             and replace(no_use_date,'-','') LIKE concat('%',ds,'%')
            then 0
        else 1
    end as is_sale, replace(no_use_date,'-','') from  uat.ai_order_tc_forecast_0316)
    GROUP BY ds,is_sale,no_use_day,no_use_holiday,no_use_date;
--

-- 查看缺失了那些
select *
 from alg_prd.dwd_pg_regularly_task_di a 
left join( SELECT *  FROM uds.ads_mbr_marketing_sync_dy_product_info_df
 WHERE ds = '20260310' and template_type='兑换券' and dish_code is not null ) b 
 on a.store_code = b.store_code
 and a.package_dish_code = b.dish_code
where a.ds='20260309' and b.store_code is  NULL;

---

---
SELECT FROM_UNIXTIME(effect_time  DIV 1000) AS effect_time1,*, FROM_UNIXTIME(create_time  DIV 1000) AS datetime_value,FROM_UNIXTIME(modify_time DIV 1000) AS datetime_value2
    FROM udi.ods_ipms_wf_task_record_df 
    WHERE ds = '${bizdate}'
        AND dish_code='1000001296'         AND task_type IN ('20','SC24')
        AND nation_code IN ('CN','CHN')
        AND dr = 'N'
        AND product_name NOT LIKE '%测试%';

--
select a.store_code,a.package_dish_code
 from alg_prd.dwd_pg_regularly_task_di a 
left join( SELECT *  FROM uds.ads_mbr_marketing_sync_dy_product_info_df
 WHERE ds = '20260310' and template_type='兑换券' and dish_code is not null ) b 
 on a.store_code = b.store_code
 and a.package_dish_code = b.dish_code
where a.ds='20260309' and b.store_code is NULL GROUP BY a.store_code,a.package_dish_code;

--
select package_dish_name,package_dish_code from  alg_prd.dwd_pg_regularly_task_di a 
where ds>'20250101' GROUP BY  package_dish_name,package_dish_code;

--
SELECT *  FROM uds.ads_mbr_marketing_sync_dy_product_info_df
 WHERE ds = '20260310' and dish_code='1000000808';


----
select * from uat.ai_order_tc_forecast_0316 where store_code is not NULL
and store_code='102365' and package_dish_code='1000001296' and dish_unicode='1004202';

---
SELECT  *
FROM    edw_prd.dwd_trd_order_di
WHERE   ds = '20260308'
AND     dish_type = '4'
AND     dish_code = '1000001296' --AND ds <= '20230831'
--AND store_code = '100644'
AND     pos_id IN (
            SELECT  pos_id
            FROM    edw_prd.dwd_trd_pos_bill_di
            WHERE   ds = '20260308'
            AND     pay_status = '2'
        )  and store_code='102365'
;

--
SELECT cnt,count(1) 
from(
select store_name,package_dish_name,MIN(ds),MAX(ds),COUNT(DISTINCT ds) as cnt from uat.ai_order_tc_forecast_0316 where store_code is not NULL
GROUP BY store_name,package_dish_name)GROUP BY cnt;

--- 套餐粒度销量统计
SELECT  store_code
        ,dish_code -- 菜品编码
        ,MAX(dish_name) AS dish_name -- 菜品名称
        ,COUNT(1)
        ,COUNT(DISTINCT pos_id)
        ,ds
FROM    edw_prd.dwd_trd_order_di
WHERE   ds >= '${bizdate}'
AND     dish_type = '4' --AND ds <= '20230831'
--AND store_code = '100644'
AND     pos_id IN (
            SELECT  pos_id
            FROM    edw_prd.dwd_trd_pos_bill_di
            WHERE   ds >= '${bizdate}'
            AND     pay_status = '2'
        )  AND   store_code='102365'
GROUP BY store_code
         ,dish_code
         ,ds
;

---
--- 套餐粒度销量统计
SELECT  
        dish_code -- 菜品编码
        ,MAX(dish_name) AS dish_name -- 菜品名称
        ,COUNT(1)
        ,COUNT(DISTINCT pos_id)
        ,ds
FROM    edw_prd.dwd_trd_order_di
WHERE   ds >= '${bizdate}'
AND     dish_type = '4' --AND ds <= '20230831'
--AND store_code = '100644'
AND     pos_id IN (
            SELECT  pos_id
            FROM    edw_prd.dwd_trd_pos_bill_di
            WHERE   ds >= '${bizdate}'
            AND     pay_status = '2'
        ) 
GROUP BY 
         dish_code
         ,ds
;


--- 查看下该套餐的初始结束时间
SELECT sold_start_time,sold_ent_time,COUNT(1)  FROM uds.ads_mbr_marketing_sync_dy_product_info_df
 WHERE ds = '20260310' and dish_code='1000001296' GROUP BY sold_start_time,sold_ent_time;

 --- 看下具体情况
SELECT * FROM uds.ads_mbr_marketing_sync_dy_product_info_df
 WHERE ds = '20260310' and dish_code='1000001296' and sold_start_time='2026-03-11 00:00:00';



 ---
SELECT
    t.*,
    IF(
        (dt_8  >= start_min AND dt_8  < end_max)
        OR
        (dt_32 >= start_min AND dt_32 < end_max),
        1,
        0
    ) AS is_sale1
FROM (
    SELECT
        *,
        DATEADD(TO_DATE(ds, 'yyyymmdd'), 8, 'hh')  AS dt_8,
        DATEADD(TO_DATE(ds, 'yyyymmdd'), 32, 'hh') AS dt_32,
        CASE
            WHEN sold_start_time <= use_start_date THEN sold_start_time
            ELSE use_start_date
        END AS start_min,
        CASE
            WHEN use_end_date >= sold_ent_time THEN use_end_date
            ELSE sold_ent_time
        END AS end_max
    FROM uat.ai_order_tc_forecast_0316
    WHERE real_qty != 0
) t
WHERE   if((DATEADD(TO_DATE(ds, 'yyyymmdd'), 8, 'hh')>=use_start_date AND DATEADD(TO_DATE(ds, 'yyyymmdd'), 8, 'hh')<use_end_date)
 or (DATEADD(TO_DATE(ds, 'yyyymmdd'), 32, 'hh')>=use_start_date AND DATEADD(TO_DATE(ds, 'yyyymmdd'), 32, 'hh')<use_end_date),1,0)=0;

 ---
 --- 统计三角洲情况
SELECT  
        *
FROM    edw_prd.dwd_trd_order_di
WHERE   ds >= '20260121' and ds <= '20260125'
and dish_code='1000001250'
AND     dish_type = '4' --AND ds <= '20230831'
--AND store_code = '100644'
AND     pos_id IN (
            SELECT  pos_id
            FROM    edw_prd.dwd_trd_pos_bill_di
            WHERE   ds >= '20260121'
            AND     pay_status = '2'
        ) 
;
--
SELECT MIN(ds),MIN(sold_start_time),MIN(use_start_date) FROM uds.ads_mbr_marketing_sync_dy_product_info_df
 WHERE ds > '20260125' and dish_code='1000001250';



 --
 select MIN(ds) from uat.ai_order_tc_forecast_0316 
 where dish_code='1000001250';