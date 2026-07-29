--odps sql 
--********************************************************************--
--创建时间:2025-04-17 14:31:16
--创建者:黄泽艺-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
DROP table if exists  uat.ai_push_temporary_0417;
set odps.sql.type.system.odps2 = true;
--
CREATE table uat.ai_push_temporary_0417 as 
with table1 as (
SELECT
  adb_time,
  a.store_code,
  a.store_name,
  time,
  real_tabs_num,
  case when capacity='8人桌' then 3
  when capacity='2~4人桌' then 1
  when capacity='6人桌' then 2
  when capacity='8人以上桌' then 4
  when capacity='包间' then 5
  ELSE NULL 
  end as capacity ,
  total_table,
  busi_table_cou,
  busi_table_rate,
  pre_num,
  pre_store_num,
  pre_store_trade_num,
  max_tab_num,
  disperse_num,
  empty_tab,
  candidate,
  candidate_success,
  candidate_fail,
  user_cancel,
  ftl,
  xs_tfl,
  table_allowance,
  ds,
  WEEKDAY(TO_DATE(adb_time,"yyyymmdd")) as week_day,
  if(b.is_holiday=1 OR  b.next_day_is_holiday=1,1,0) as is_holiday
 FROM alg_prd.dwd_put_in_foundation_di a
 left JOIN (SELECT
                date_key,
                date_time,
                is_holiday,
                LEAD(is_holiday, 1) OVER (ORDER BY date_time) AS next_day_is_holiday
                FROM cmdm.dim_date_ya) b
on a.adb_time= replace(SUBSTR(b.date_time, 1, 10),'-','')
 WHERE ds >= '${bizdatemonth3}' and ds<='${bizdate}')
 select * from table1 where store_name = '深圳六十二店';

----
DROP table if exists uat.ai_push_temporary_0417a;
create table uat.ai_push_temporary_0417a as
with  ai_push_temporary as (
    SELECT
  adb_time,
  a.store_code,
  a.store_name,
  time,
  real_tabs_num,
  case when capacity='8人桌' then 3
  when capacity='2~4人桌' then 1
  when capacity='6人桌' then 2
  when capacity='8人以上桌' then 4
  when capacity='包间' then 5
  ELSE NULL 
  end as capacity ,
  total_table,
  busi_table_cou,
  busi_table_rate,
  pre_num,
  pre_store_num,
  pre_store_trade_num,
  max_tab_num,
  disperse_num,
  empty_tab,
  candidate,
  candidate_success,
  candidate_fail,
  user_cancel,
  ftl,
  xs_tfl,
  table_allowance,
  ds,
  WEEKDAY(TO_DATE(adb_time,"yyyymmdd")) as week_day,
  if(b.is_holiday=1 OR  b.next_day_is_holiday=1,1,0) as is_holiday
 FROM alg_prd.dwd_put_in_foundation_di a
 left JOIN (SELECT
                date_key,
                date_time,
                is_holiday,
                LEAD(is_holiday, 1) OVER (ORDER BY date_time) AS next_day_is_holiday
                FROM cmdm.dim_date_ya) b
on a.adb_time= replace(SUBSTR(b.date_time, 1, 10),'-','')
 WHERE ds >= '${bizdatemonth3}' and ds<='${bizdate}'
)


, table0 as(
    select store_code, store_name, capacity,real_tabs_num, total_table
             from ai_push_temporary 
             GROUP BY store_code, store_name, capacity,real_tabs_num, total_table
)
,
table1 as (
    SELECT
    DISTINCT 
  forecast_date,
  a.store_code,
  time as hour,
 case when capacity='8人桌' then 3
  when capacity='2~4人桌' then 1
  when capacity='6人桌' then 2
  when capacity='8人以上桌' then 4
  when capacity='包间' then 5
  ELSE NULL 
  end as capacity ,
  cast(disperse_num as INT)  as forecast_walkin_num,
  open_time,
  cast(reserve_num as int) as reserve_num,
  ds,
  c.real_tabs_num,
  c.total_table,
  b.store_name,
    WEEKDAY(TO_DATE(forecast_date,"yyyymmdd")) as week_day,
  if(d.is_holiday=1 OR  d.next_day_is_holiday=1,1,0) as is_holiday
 FROM alg_prd.ods_forecast_put_in_foundation_di a
  left JOIN (SELECT
  store_code,
  store_name
 FROM cmdm.dim_pub_store_basic
 WHERE ds=MAX_PT('cmdm.dim_pub_store_basic') GROUP BY store_code,
  store_name) b
 ON  a.store_code = b.store_code
 left join ( select store_code as sc1, store_name as s1, capacity as c1,real_tabs_num, total_table from table0) c
  on a.store_code = c.sc1 and  
            case when a.capacity='8人桌' then 3
                when a.capacity='2~4人桌' then 1
                when a.capacity='6人桌' then 2
                when a.capacity='8人以上桌' then 4
                when a.capacity='包间' then 5
                ELSE NULL end = c.c1 -- 添加桌型信息
  left JOIN (SELECT
                date_key,
                date_time,
                is_holiday,
                LEAD(is_holiday, 1) OVER (ORDER BY date_time) AS next_day_is_holiday
                FROM cmdm.dim_date_ya) d
on a.forecast_date= replace(SUBSTR(d.date_time, 1, 10),'-','')
 WHERE a.ds = '${bizdate}'
)
,
his_disperse_saturate as (
    SELECT
                            store_name,
                            capacity,
                            week_day as dayofweek,
                            time as hour,
                            PERCENTILE(CAST(100*disperse_num/max_tab_num AS bigint), 0.5)/100 AS disperse_saturate
                        FROM
                            ai_push_temporary
                        GROUP BY
                            store_name,
                            capacity,
                            week_day,
                            time
),
his_disperse_saturate1 as (SELECT
                                            store_name,
                                            capacity,
                                            is_holiday as day_type,
                                            time as hour,
                                            PERCENTILE(CAST(100*disperse_num/max_tab_num AS bigint), 0.5)/100 AS dif_disperse_saturate
                                        FROM
                                            ai_push_temporary
                                        GROUP BY
                                            store_name,
                                            capacity,
                                            is_holiday,
                                            time),
  his_compliance_rate as (SELECT
                                    store_name,
                                    capacity,
                                    week_day as dayofweek,
                                    time as hour,
                                    GREATEST(nvl(SUM(pre_store_num)/sum(pre_num),1),0.6) as compliance_rate
                                FROM
                                    ai_push_temporary
                                GROUP BY
                                    store_name,
                                    capacity,
                                    time,
                                    week_day),
max_tab_num_st as (SELECT
                                store_name,
                                capacity,
                                time as hour,
                                PERCENTILE(CAST(max_tab_num AS bigint), 0.9) AS max_tab_num_90percent,
                                max(max_tab_num) as max_tab_num_max
                            FROM
                                ai_push_temporary
                            GROUP BY
                                store_name,
                                capacity,
                                time),
store_and_capacity as (
    SELECT
            store_code,
            capacity,
            total_table
        FROM
            ai_push_temporary
        GROUP BY
            store_code,
            capacity,
            total_table
),
his_push_week as (
    SELECT
            store_name,
            capacity,
            week_day as dayofweek,
            time as hour,
            nvl(PERCENTILE(CAST(xs_tfl AS bigint), 0.9),0) AS his_push_num
        FROM
            ai_push_temporary
        GROUP BY
            store_name,
            capacity,
            time,
            week_day
),
his_push_day_type as (
    SELECT
            store_name,
            capacity,
            is_holiday as day_type,
            time as hour,
            nvl(PERCENTILE(CAST(xs_tfl AS bigint), 0.9),0) AS his_push_num_type
        FROM
            ai_push_temporary
        GROUP BY
            store_name,
            capacity,
            time,
            is_holiday
)
SELECT DISTINCT 
        a.*,b.disperse_saturate,
       c.dif_disperse_saturate,
       d.compliance_rate,
       e.max_tab_num_90percent,
       g.his_push_num 
    ,h.his_push_num_type
       from table1 a
left join his_disperse_saturate b on a.store_name = b.store_name and a.capacity = b.capacity and a.hour = b.hour and a.week_day = b.dayofweek
left join his_disperse_saturate1 c on a.store_name = c.store_name and a.capacity = c.capacity and a.hour = c.hour and a.is_holiday = c.day_type
left join his_compliance_rate d on a.store_name = d.store_name and a.capacity = d.capacity and a.hour = d.hour and a.week_day = d.dayofweek
left join max_tab_num_st e on a.store_name = e.store_name and a.capacity = e.capacity and a.hour = e.hour
left join store_and_capacity f on a.store_code = f.store_code and a.capacity = f.capacity
left join his_push_week g on a.store_name = g.store_name and a.capacity = g.capacity and a.hour = g.hour and a.week_day = g.dayofweek
LEFT JOIN his_push_day_type h on a.store_name = h.store_name and a.capacity = h.capacity and a.hour = h.hour and a.is_holiday = h.day_type;


--
select COUNT(1)
from uat.ai_push_temporary_0417a 
;
--
select store_code,capacity,forecast_date,hour,COUNT(1) 
from uat.ai_push_temporary_0417a 
GROUP BY store_code,capacity,forecast_date,hour HAVING COUNT(1) > 1;


---
select * from uat.ai_push_temporary_0417a  
where store_code='104054' and capacity=3 and forecast_date='20250417' and hour=17;
 ---- uat.ai_push_temporary_0417
-- 散客饱和度 weekday
--  SELECT
--     store_code,
--     capacity,
--     week_day as dayofweek,
--     time as hour,
--     PERCENTILE(CAST(100*disperse_num/max_tab_num AS bigint), 0.5)/100 AS disperse_saturate
-- FROM
--     uat.ai_push_temporary_0417
-- GROUP BY
--     store_code,
--     capacity,
--     week_day,
--     time;
 
 --- 散客饱和度是否节假日
 SELECT
    store_code,
    capacity,
    is_holiday as day_type,
    time as hour,
    PERCENTILE(CAST(100*disperse_num/max_tab_num AS bigint), 0.5)/100 AS dif_disperse_saturate
FROM
    uat.ai_push_temporary_0417
GROUP BY
    store_code,
    capacity,
    is_holiday,
    time;

--- 最大可承接桌数 到 小时
 SELECT
    store_code,
    capacity,
    time,
    PERCENTILE(CAST(max_tab_num AS bigint), 0.9) AS max_tab_num_90percent,
    max(max_tab_num) as max_tab_num_max
FROM
    uat.ai_push_temporary_0417
GROUP BY
    store_code,
    capacity,
    time;

--- 履约率 
 SELECT
    store_code,
    capacity,
    week_day as dayofweek,
    time as hour,
    GREATEST(nvl(SUM(pre_store_num)/sum(pre_num),1),0.6) as compliance_rate
FROM
    uat.ai_push_temporary_0417
GROUP BY
    store_code,
    capacity,
    time,
    week_day;


--- 历史参考投放量
 SELECT
    store_code,
    capacity,
    week_day as dayofweek,
    time as hour,
    nvl(PERCENTILE(CAST(xs_tfl AS bigint), 0.9),0) AS his_push_num
FROM
    uat.ai_push_temporary_0417
GROUP BY
    store_code,
    capacity,
    time,
    week_day;
---

--- 历史参考投放量
 SELECT
    store_code,
    capacity,
    is_holiday as day_type,
    time as hour,
    nvl(PERCENTILE(CAST(xs_tfl AS bigint), 0.9),0) AS his_push_num_type
FROM
    uat.ai_push_temporary_0417
GROUP BY
    store_code,
    capacity,
    time,
    is_holiday;

-- 基础信息
 SELECT
    store_code,
    capacity,
    total_table
FROM
    uat.ai_push_temporary_0417
GROUP BY
    store_code,
    capacity,
   total_table;
--
 SELECT
    store_code,
    capacity,
    is_holiday,
    time,
    CAST(disperse_num/max_tab_num AS DOUBLE ) AS disperse_saturate
FROM
    uat.ai_push_temporary_0417;
--
select store_code, store_name, capacity,real_tabs_num, total_table
 from uat.ai_push_temporary_0417 
 GROUP BY store_code, store_name, capacity,real_tabs_num, total_table;

---
INSERT OVERWRITE TABLE alg_prd.dwd_strategy_inputdata_merge_di PARTITION(ds='2025042123')
SELECT
  pos_store_id,
  material_code,
  material_name,
  category_id,
  category_name,
  parent_category_id,
  parent_category_name,
  material_base_unit_code,
  material_base_unit_name,
  stock_days,
  work_time,
  city_name,
  sap_store_id,
  shop_name,
  store_status_code,
  store_code,
  logistic,
  bom,
  receive,
  sell,
  spec,
  order_freq,
  dish_status,
  avg_hight_dailysales,
  avg_low_dailysales,
  max_qty,
  open_num_today,
  date_type_list,
  max_30_in,
  recommend_abnormal_flag,
  recommend_diff,
  learning_about_humanity,
  inventory_y,
  order_real_json,
  order_real_rate,
  order_date_real_order,
  fc_list,
  material_sale,
  safe_day,
  recommend_list,
  sale_out_list,
  inventory,
  material_unit_x,
  trans_inventory,
  out_sale,
  residue,
  proportion,
  stockpile_type,
  thaw_time,
  is_rate_30,
  order_date_real_order_11add,
  is_inventory_trust,
  is_short_article,
  order_count,
  order_details,
  unit_no,
  busi_date,
  qty_add,
  up_ratio,
  moq,
  order_result_manual,
  new_material_flag,
  new_material_json,
  short_black,
  supplier,
  min_spec,
  min_unit,
  real_inventory,
  material_unit_y,
  cutoff_flag,
  max_target_inventory,
  min_target_inventory,
  a_1,
  a_2,
  a_3,
  a_4,
  b_1_1,
  b_1_2,
  b_2_1,
  b_2_2,
  c_1_1,
  c_1_2,
  primers_hood_json,
  upper_coefficients,
  lower_coefficient_1,
  lower_coefficient_2,
  lower_coefficient_3,
  lower_coefficients,
  upper_coefficient_1,
  upper_coefficient_2,
  upper_coefficient_3,
  round_unit_code,
  round_safe,
  round_threshold,
  inventory_level,
  inventory_level_unit,
  inventory_level_unit_code,
  order_num,
  order_type,
  order_num_unit,
  order_num_unit_code,
  _low_peakordercoefficient,
  _high_peakordercoefficient,
  safe_min_cot,
  safe_max_cot,
  is_deal_busi_day,
  day_nums,
  special_material_dosage_json,
  shelf_life,
  open_quantity,
  base_unit_code
 FROM alg_prd.dwd_strategy_inputdata_merge_di
 WHERE ds = '2025042120';



 ----
 select * from alg_prd.dwd_put_in_learn_num_di 
 where ds='20250421' and store_name='北京三十五店';

 --
 select * from alg_prd.ads_aggregate_put_in_foundation_di
 where  ds='20250421' and store_name='北京三十五店';

 --