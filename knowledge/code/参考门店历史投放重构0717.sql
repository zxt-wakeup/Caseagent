--创建时间:20250414
--创建者:黄泽艺
--所属主题：(例如：算法域)
--功能说明：智能投放 学习门店推荐量
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--

---
create table uat.ai_push_temp_1 LIFECYCLE 3 as 
WITH contrast_tfl as (
select store_code,store_name,sum(table_allowance) as table_allowance,
            CASE   WHEN position = '包间' THEN '包间'
                    WHEN table_type <= 4 THEN '2~4人桌'
                    WHEN table_type <= 6 THEN '6人桌'
                    WHEN table_type <= 8 THEN '8人桌'
                    WHEN table_type > 8 THEN '8人以上桌'
            END AS capacity ,start_time_str,end_time_str,time_slot,template_type,ds,
case when WEEKDAY(TO_DATE(ds,"yyyymmdd"))<=3 then 'weekday'
    when WEEKDAY(TO_DATE(ds,"yyyymmdd")) = 4 then 'friday'
    when WEEKDAY(TO_DATE(ds,"yyyymmdd"))= 5 then 'saturday'
    when WEEKDAY(TO_DATE(ds,"yyyymmdd")) = 6 then 'sunday' end as daytype
 FROM edw_prd.dwd_pub_tydc_table_launch_di 
where ds >= '${month_ago}' and ds<='${bizdate}' and store_name in (select store_name from alg_prd.ads_put_in_foundation_di where ds='${bizdate}' GROUP BY store_name)
GROUP BY store_code,store_name,
          CASE   WHEN position = '包间' THEN '包间'
                    WHEN table_type <= 4 THEN '2~4人桌'
                    WHEN table_type <= 6 THEN '6人桌'
                    WHEN table_type <= 8 THEN '8人桌'
                    WHEN table_type > 8 THEN '8人以上桌'END,
         start_time_str,end_time_str,time_slot,template_type,ds),
contrast_tfl2 as(
select *,ROW_NUMBER() OVER (PARTITION BY store_code,store_name,capacity,start_time_str,end_time_str,time_slot,template_type,daytype ORDER BY ds DESC) AS rn1 from contrast_tfl)
-- select * from contrast_tfl2 where store_name='杭州十七店';
,
table2 as ( -- 此处小时投放量 为时段的投放量
    select a.store_code,a.store_name,a.table_allowance as xs_tfl,a.time_slot,a.capacity,a.template_type,a.daytype,
            b.user_reserve as pre_num,b.candidate_fail,b.empty_tab_aggregate as empty_tab,b.total_table,a.ds as adb_time,b.candidate
         from contrast_tfl2 a left JOIN alg_prd.ads_monitor_summary_aipush_di_new b on a.ds = b.ds and a.store_code = b.store_code  and a.capacity=b.capacity and a.time_slot = b.time_slot
    where a.rn1 = 1

)
-- SELECT * from table2 where store_name='杭州十七店';
,table3 AS 
(
    SELECT  adb_time
            ,store_code
            ,store_name,xs_tfl,time_slot,capacity,template_type,daytype,pre_num,candidate_fail,empty_tab,total_table
            ,time_decay_factor
            ,daytype_decay_factor -- 判断是否需要加量
            ,CASE   WHEN candidate_fail > 0
                        OR ( xs_tfl - pre_num > GREATEST(1,0.1*total_table)) THEN FALSE -- 候补失败直接不加量
                    ELSE (
                        empty_tab >= GREATEST(3,total_table * 0.15)
            ) -- 检查空桌数阈值
            END AS need_increase -- 计算加量值
            ,CASE   WHEN candidate_fail > 0
                        OR ( xs_tfl - pre_num >  GREATEST(1,0.1*total_table)) THEN 0 -- 候补失败加量值为0 或者投放出去也没人定
                    WHEN (
                                empty_tab >= GREATEST(3,total_table * 0.15)  -- 差值为投放加量值的上限
                    ) THEN GREATEST(
                    -- 最终结果至少为1
                    ROUND(
                    -- 四舍五入取整
                    LEAST(empty_tab * 0.2,total_table * b,empty_tab - GREATEST(3,total_table * 0.15)) -- 取20%空桌和10%总桌较小值 -- 担心加多 
                    ),1 -- 确保四舍五入后最小为1
                    )
                    ELSE 0 -- 不满足加量条件时加量值为0
            END AS increase_value
            ,CASE   WHEN candidate_fail > 0
                        OR ( xs_tfl - pre_num >  GREATEST(1,0.1*total_table)) THEN 0 -- 候补失败加量值为0
                    WHEN (
                                empty_tab >= GREATEST(3,total_table * 0.15)
                    ) THEN GREATEST(
                             
                             -- 最终结果至少为1
                             ROUND(
                             -- 四舍五入取整
                             LEAST(empty_tab * 0.2,total_table * b,empty_tab - GREATEST(3,total_table * 0.15)) * time_decay_factor * daytype_decay_factor -- 取20%空桌和10%总桌较小值 -- 担心加多
                             )
                    ,1 -- 确保四舍五入后最小为1
                    )
                    ELSE 0 -- 不满足加量条件时加量值为0
            END AS increase_value_with_factor
            ,b
    FROM    (
                SELECT  *
                        ,1 AS rn1
                        ,1 AS time_decay_factor
                        ,IF(WEEKDAY(TO_DATE(adb_time,"yyyymmdd")) >= 5,0.8,IF(WEEKDAY(TO_DATE(adb_time,"yyyymmdd")) = 4,0.9,1)) AS daytype_decay_factor
                        ,CASE
                            WHEN candidate <= total_table * 0.10 AND empty_tab <= total_table * 0.15 THEN 6
                            WHEN candidate > total_table * 0.10 AND empty_tab <= total_table * 0.15 THEN 8
                            WHEN candidate <= total_table * 0.10 AND empty_tab > total_table * 0.15 THEN 10
                            WHEN candidate > total_table * 0.10 AND empty_tab > total_table * 0.15 THEN 12
                        END AS b

                FROM    table2
            ) 
)SELECT    
        adb_time
        ,store_code
        ,store_name,xs_tfl,time_slot,capacity,template_type,daytype,pre_num,candidate_fail,empty_tab,total_table,
        time_decay_factor,
        daytype_decay_factor,
        need_increase,
        increase_value,
        increase_value_with_factor,
        CASE WHEN capacity in ('8人以上桌','8人桌','包间') then xs_tfl
            ELSE 
                LEAST(
                CASE
                    WHEN xs_tfl < pre_num 
                        THEN xs_tfl + LEAST(0.5 * (pre_num - xs_tfl),3)           -- 情况1：xs_tfl较小，按差值比例增长
                    ELSE 
                        CAST(xs_tfl AS FLOAT) + increase_value_with_factor  -- 情况2：原逻辑（已优化 GREATEST）
                END,
                total_table                                        -- 统一取最小值
                )    
            end AS xs_tfl_recommend_new
        ,cast(GREATEST(xs_tfl,pre_num) as FLOAT) as actual_tfl
FROM    table3
;
--
-- select capacity from  alg_prd.dwd_put_in_learn_num_di  WHERE ds='${bizdate}' GROUP BY capacity;
-- ALTER TABLE alg_prd.dwd_put_in_learn_num_di ADD COLUMNS (week_type STRING);
-- select * from alg_prd.dwd_put_in_learn_num_di where ds='${bizdate}' and xs_tfl_recommend_new<xs_tfl and xs_tfl<=total_table;

-- select * from alg_prd.dwd_put_in_learn_num_di 
-- where ds='${bizdate}' and store_name='合肥三店'
-- and capacity='2~4人桌' and adb_time='20250525';

-- ---
-- SELECT
--   adb_time,
--   store_code,
--   store_name,
--   time,
--   real_tabs_num,
--   capacity,
--   total_table,
--   busi_table_cou,
--   max_tab_num,
--   disperse_num,
--   empty_tab,
--   candidate,
--   candidate_success,
--   candidate_fail,
--   user_cancel,
--   xs_tfl,
--   actual_tfl,
--   daytype,
--   pre_num,
--   rn1,
--   time_decay_factor,
--   daytype_decay_factor,
--   need_increase,
--   increase_value,
--   increase_value_with_factor,
--   xs_tfl_recommend_new,
--   b,
--   ds
--  FROM alg_prd.dwd_put_in_learn_num_di
--  WHERE ds = '20250414';
 --
--  ALTER TABLE alg_prd.dwd_put_in_learn_num_di
-- ADD COLUMNS (actual_tfl FLOAT);
-- drop TABLE alg_prd.dwd_put_in_learn_num_di;
-- drop table alg_prd_dev.dwd_put_in_learn_num_di;
-- CREATE TABLE IF NOT EXISTS alg_prd_dev.dwd_put_in_learn_num_di(
-- 	adb_time STRING,
-- 	 store_code STRING,
-- 	 store_name STRING,
-- 	 time STRING,
-- 	 real_tabs_num STRING,
-- 	 capacity STRING,
-- 	 total_table INT,
-- 	 busi_table_cou INT,
-- 	 max_tab_num STRING,
-- 	 disperse_num STRING,
-- 	 empty_tab INT,
-- 	 candidate INT,
-- 	 candidate_success INT,
-- 	 candidate_fail INT,
-- 	 user_cancel STRING,
-- 	 xs_tfl INT,
-- 	 daytype STRING,
-- 	 pre_num INT,
-- 	 rn1 BIGINT,
-- 	 time_decay_factor DOUBLE,
-- 	 daytype_decay_factor DOUBLE,
-- 	 need_increase BOOLEAN,
-- 	 increase_value DOUBLE,
-- 	 increase_value_with_factor DOUBLE,
-- 	 xs_tfl_recommend_new DOUBLE,
-- 	 b INT,
-- 	 actual_tfl FLOAT) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
--          'comment'='参考门店最近投放') 
-- LIFECYCLE 300;

-- ---
SELECT
 store_name,daytype,template_type,adb_time
 FROM alg_prd.ads_put_in_learn_store_recommend_time_period_di
 WHERE ds = '20250722' and  store_name in (select store_name from alg_prd.ads_put_in_foundation_di where ds='${bizdate}' GROUP BY store_name) 
  GROUP BY store_name,daytype,template_type,adb_time;

--
drop table if EXISTS uat.ai_push_temp_2;
CREATE table uat.ai_push_temp_2 LIFECYCLE 3 as 
with time_slot_aggregate as (
select       store_code,store_name,capacity,template_type,daytype,  CONCAT_WS(',', COLLECT_SET(time_slot)) AS combined_value
from alg_prd.ads_put_in_learn_store_recommend_time_period_di
 WHERE ds = '${bizdate}' GROUP BY store_code,store_name,capacity,template_type,daytype),
 table2 as(
 select a.store_code,a.store_name,    case when a.template_type = 0 then '工作日模板'
        when a.template_type = 1 then '周五模板'
        when a.template_type = 2 then '周末模板' 
        else '其它'
        end as day_category,
    a.time_slot, 
    b.combined_value, 
    a.capacity, 
    ROUND(IF(a.xs_tfl_recommend_new > a.total_table, a.total_table, a.xs_tfl_recommend_new),0) AS xs_tfl_recommend, 
    a.total_table,
    a.daytype,
    a.adb_time as last_day1
from alg_prd.ads_put_in_learn_store_recommend_time_period_di a 
left JOIN time_slot_aggregate b 
    ON a.store_code = b.store_code 
   AND a.capacity = b.capacity 
   AND a.template_type = b.template_type 
   AND a.daytype = b.daytype
 WHERE a.ds = '${bizdate}' and a.template_type!=3 and (a.template_type!=2 or(WEEKDAY(TO_DATE('${today}',"yyyymmdd"))!=6 and a.daytype='saturday') 
                                                            or(WEEKDAY(TO_DATE('${today}',"yyyymmdd"))=6 and a.daytype='sunday') ))
SELECT *
 FROM table2 where store_name in (select store_name from alg_prd.ads_put_in_foundation_di where ds='${bizdate}' GROUP BY store_name) 
 ; -- 如果是周末模板，得区分今天是周几,如果是周天，则取周天的推荐值，如果不是。
--  ---
CREATE TABLE IF NOT EXISTS alg_prd.ads_aggregate_put_in_foundation_di_base_time_period(
	store_code STRING,
	 store_name STRING,
	 day_category STRING COMMENT '日类型跟模板012一致',
	 time_slot STRING COMMENT '投放时段',
	 combined_value STRING COMMENT '整体投放时段',
	 capacity STRING COMMENT '桌型',
	 xs_tfl_recommend STRING COMMENT '投放量推荐',
	 total_table STRING COMMENT '该桌型总数',
     	 daytype STRING COMMENT '日期类型',
	 last_day1 STRING COMMENT '上次投放日'

) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('columnar.nested.type'='true',
	 'comment'='投放量时段聚合') 
LIFECYCLE 400;
--
SELECT a.*,b.combined_value as c1 from uat.ai_push_temp_2 a 
left JOIN (SELECT
  store_code,
  store_name,
  day_category,
  time_slot,
  combined_value,
  capacity,
  xs_tfl_recommend,
  total_table,
  ds
 FROM alg_prd.ads_aggregate_put_in_foundation_di
 WHERE ds = '20250722') b 
 ON a.store_code = b.store_code AND a.day_category = b.day_category and a.time_slot = b.time_slot 
 and a.combined_value = b.combined_value;
--

SELECT * FROM uat.ai_push_temp_2;
--
SELECT store_name,COUNT(1) from(
SELECT store_name,day_category from uat.ai_push_temp_2 GROUP BY store_name,day_category) GROUP BY store_name;
--
SELECT store_name,day_category,last_day1 
from uat.ai_push_temp_2 GROUP BY store_name,day_category,last_day1;
--

select * from uat.ai_push_temp_2 where store_name='杭州十七店';
--
SELECT
  store_code,
  store_name,
  day_category,
  time_slot,
  combined_value,
  capacity,
  xs_tfl_recommend,
  total_table,
  ds
 FROM alg_prd.ads_aggregate_put_in_foundation_di
 WHERE ds = '20250722' and  store_name = '北京三十九店';
--  SELECT
--  *
--  FROM alg_prd.ads_put_in_learn_store_recommend_time_period_di
--  WHERE ds = '20250722';
select a.*,b.template_type,b.daytype,b.xs_tfl_recommend_new,b.xs_tfl as xs_tfl_b from alg_prd.ads_aggregate_put_in_foundation_di a 
LEFT JOIN alg_prd.ads_put_in_learn_store_recommend_time_period_di b
on a.store_code = b.store_code and a.day_category=b.template_type and a.time_slot=b.time_slot and a.capacity=b.capacity
and case when b.template_type=0 then '工作日模板' 
            when b.template_type=1 then '周五模板' 
            when b.template_type=2 then '周末模板' else '节假日模板' end 
                                                    =a.day_category
where a.ds = '20250722' and b.ds='20250722';   



--
select * from alg_prd.ads_aggregate_put_in_foundation_di a where a.ds='20250721';
select * from alg_prd.ads_aggregate_put_in_foundation_di a where a.ds='20250721';


---
with table1 as(
select *,case when b.template_type=0 then '工作日模板' 
            when b.template_type=1 then '周五模板' 
            when b.template_type=2 then '周末模板' else '节假日模板' end  as template_type_name,b.adb_time as last_day1
 from alg_prd.ads_put_in_learn_store_recommend_time_period_di b WHERE b.ds='20250722')
 select a.*,b.template_type,b.daytype,b.xs_tfl_recommend_new,b.xs_tfl as xs_tfl_b,b.last_day1
  from alg_prd.ads_aggregate_put_in_foundation_di a 
            LEFT JOIN table1 b
            on a.store_code=b.store_code
            and a.day_category=b.template_type_name
            and a.time_slot=b.time_slot
            and a.capacity=b.capacity
  where a.ds = '20250722' and abs(a.xs_tfl_recommend-b.xs_tfl_recommend_new)>2;



---
select store_code,store_name,sum(table_allowance) as table_allowance,
            CASE   WHEN position = '包间' THEN '包间'
                    WHEN table_type <= 4 THEN '2~4人桌'
                    WHEN table_type <= 6 THEN '6人桌'
                    WHEN table_type <= 8 THEN '8人桌'
                    WHEN table_type > 8 THEN '8人以上桌'
            END AS capacity ,start_time_str,end_time_str,time_slot,template_type,ds,
case when WEEKDAY(TO_DATE(ds,"yyyymmdd"))<=3 then 'weekday'
    when WEEKDAY(TO_DATE(ds,"yyyymmdd")) = 4 then 'friday'
    when WEEKDAY(TO_DATE(ds,"yyyymmdd"))= 5 then 'saturday'
    when WEEKDAY(TO_DATE(ds,"yyyymmdd")) = 6 then 'sunday' end as daytype
 FROM edw_prd.dwd_pub_tydc_table_launch_di 
where ds='20250718' and store_name='北京十六店' and  CASE   WHEN position = '包间' THEN '包间'
                    WHEN table_type <= 4 THEN '2~4人桌'
                    WHEN table_type <= 6 THEN '6人桌'
                    WHEN table_type <= 8 THEN '8人桌'
                    WHEN table_type > 8 THEN '8人以上桌' end ='6人桌'
GROUP BY store_code,store_name,
          CASE   WHEN position = '包间' THEN '包间'
                    WHEN table_type <= 4 THEN '2~4人桌'
                    WHEN table_type <= 6 THEN '6人桌'
                    WHEN table_type <= 8 THEN '8人桌'
                    WHEN table_type > 8 THEN '8人以上桌'END,
         start_time_str,end_time_str,time_slot,template_type,ds;

         --

---
select store_code,store_name,table_allowance,
            CASE   WHEN position = '包间' THEN '包间'
                    WHEN table_type <= 4 THEN '2~4人桌'
                    WHEN table_type <= 6 THEN '6人桌'
                    WHEN table_type <= 8 THEN '8人桌'
                    WHEN table_type > 8 THEN '8人以上桌'
            END AS capacity ,start_time_str,end_time_str,time_slot,template_type,ds,
case when WEEKDAY(TO_DATE(ds,"yyyymmdd"))<=3 then 'weekday'
    when WEEKDAY(TO_DATE(ds,"yyyymmdd")) = 4 then 'friday'
    when WEEKDAY(TO_DATE(ds,"yyyymmdd"))= 5 then 'saturday'
    when WEEKDAY(TO_DATE(ds,"yyyymmdd")) = 6 then 'sunday' end as daytype
 FROM edw_prd.dwd_pub_tydc_table_launch_di 
where ds='20250720' and store_name='北京十七店' and  CASE   WHEN position = '包间' THEN '包间'
                    WHEN table_type <= 4 THEN '2~4人桌'
                    WHEN table_type <= 6 THEN '6人桌'
                    WHEN table_type <= 8 THEN '8人桌'
                    WHEN table_type > 8 THEN '8人以上桌' end ='6人桌';