--odps sql 
--********************************************************************--
--创建时间:2025-02-11 11:06:03
--创建者:黄泽艺-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--- 
set odps.sql.hive.compatible=true;
drop table if EXISTS hzy_toufang_linshi_0122;
create table hzy_toufang_linshi_0122 as
with table0 as (
SELECT   store_code,
  store_name,
  template_type,
  桌型,
  position,
  b_combined,
  max(ds) as last_time,
  COUNT(1) as 出现次数
   from(
SELECT
  store_code,
  store_name,
  table_type as 桌型,
  position,
  template_type,
  ds,
CONCAT_WS(',', COLLECT_SET(time_slot)) AS b_combined
 FROM edw_prd.dwd_pub_tydc_table_launch_di
 WHERE ds > 20250101 
 GROUP BY store_code,store_name,table_type,position,template_type,ds) 
 WHERE store_name is not NULL 
 GROUP BY store_code,store_name,桌型,position,template_type,b_combined)
--  select store_code,template_type,COUNT(distinct b_combined) from table1 GROUP BY store_code,template_type;
,
table01 as(
 select store_code,store_name,template_type,b_combined,last_time,COUNT(1) as 出现次数 from table0 GROUP BY store_code,store_name,template_type,b_combined,last_time ORDER BY store_name,template_type)
,
table1 as(
SELECT *,ROW_NUMBER() OVER (PARTITION BY store_name,template_type ORDER BY last_time DESC,b_combined DESC) as rn,
        ROW_NUMBER() OVER (PARTITION BY store_name ORDER BY last_time DESC) AS rn1 from table01 a),
table2 as(
    select store_name,store_code,0 as template_type from cmdm.dim_pub_store_basic where ds=MAX_PT('cmdm.dim_pub_store_basic') and store_status_code!=2 and store_type='大陆'
        UNION ALL 
    select store_name,store_code,1 as template_type from cmdm.dim_pub_store_basic where ds=MAX_PT('cmdm.dim_pub_store_basic')and store_status_code!=2 and store_type='大陆'
        UNION ALL 
    select store_name,store_code,2 as template_type from cmdm.dim_pub_store_basic where ds=MAX_PT('cmdm.dim_pub_store_basic')and store_status_code!=2 and store_type='大陆'
),
table3 as(
        select store_code,'00:00~03:00,03:01~05:00,05:01~07:00,09:31~12:00,12:01~14:00,14:01~16:00,16:01~18:00,18:01~20:00,20:01~22:00,22:01~23:59' as b_combined from cmdm.dim_pub_store_basic where ds=MAX_PT('cmdm.dim_pub_store_basic')

),
table4 as(
select a.store_name,a.store_code,a.template_type,
            CASE 
                WHEN b.b_combined IS NOT NULL THEN b.b_combined
                WHEN c.b_combined IS NOT NULL THEN c.b_combined
                WHEN d.b_combined IS NOT NULL THEN d.b_combined
                ELSE '00:00~03:00,09:31~12:00,12:01~14:00,14:01~16:00,16:01~18:00,18:01~20:00,20:01~22:00,22:01~23:59'
            END AS combined_value,
            CASE 
                WHEN b.b_combined IS NOT NULL THEN 'Source B store-type'
                WHEN c.b_combined IS NOT NULL THEN 'Source C store'
                WHEN d.b_combined IS NOT NULL THEN 'Source D general-store'
                ELSE 'Default'
            END AS source
         from table2 a 
        left JOIN (select * from table1 where rn=1) b on a.store_code=b.store_code and a.template_type = b.template_type 
        left JOIN (select * from table1 where rn1=1) c on a.store_code=c.store_code
        left JOIN (select * from table3) d on a.store_code=d.store_code)
,
table5 AS (
    select *, ROW_NUMBER() OVER (PARTITION BY store_name,store_code,template_type ORDER BY combined_value DESC) AS rn1  from(
    select store_name,store_code,template_type,combined_value,SOURCE from table4 
        GROUP BY store_name,store_code,template_type,combined_value,source
))
select * from table5 where rn1=1;


---
SELECT sequence(cast(to_date('2018-01-01 00:00:00') as DATETIME ),cast(to_date('2018-01-02 00:00:00') as DATETIME ), interval 1 MINUTE);

--
select col1_new  lateral view explode(sequence(cast(to_date('2018-01-01 00:00:00') as DATETIME ),
    cast(to_date('2018-01-02 00:00:00') as DATETIME ), interval 1 MINUTE)) adTable as col1_new;
--
select cast(to_date('2018-01-01 00:00:00') as DATETIME );

--
select store_name,COUNT(template_type) from hzy_toufang_linshi_0122 GROUP BY store_name;
select store_name,COUNT(template_type) 
    from (select store_name,store_code,template_type,combined_value,SOURCE from hzy_toufang_linshi_0122 
        GROUP BY store_name,store_code,template_type,combined_value,source) GROUP BY store_name;
---
select * from hzy_toufang_linshi_0122;
--- 逆操作
SELECT
  store_name,store_code,template_type,combined_value,SOURCE,
  time_slot
FROM
  hzy_toufang_linshi_0122  LATERAL VIEW
  EXPLODE(SPLIT(combined_value, ',')) adTable  AS time_slot
  WHERE store_code='119571' and template_type=0;


---
drop table if exists hzy_toufang_linshi_0122_test;
CREATE table hzy_toufang_linshi_0122_test as
with table1 as(
SELECT *,nvl(xs_tfl,0)/60 as xs_tfl_minute from(
SELECT *,SEQUENCE(start_minutes,end_minutes,1) as index1 from(
select *,    cast(time * 60 as bigint) AS start_minutes, -- 每小时的开始分钟
            cast((time + 1) * 60 - 1 as bigint) AS end_minutes
            ,CASE
        WHEN WEEKDAY(TO_DATE(adb_time, 'yyyymmdd')) BETWEEN 0 AND 3 THEN 0
        WHEN WEEKDAY(TO_DATE(adb_time, 'yyyymmdd')) = 4 THEN 1
        WHEN WEEKDAY(TO_DATE(adb_time, 'yyyymmdd')) IN (5, 6) THEN 2
        ELSE '未知'
    END AS day_category
            from alg_prd.ads_put_in_foundation_di where ds=MAX_PT('alg_prd.ads_put_in_foundation_di'))) LATERAL VIEW EXPLODE(index1) adTable AS time_slot_piecce),
table2 as(
    SELECT
  store_name,store_code,template_type,combined_value,SOURCE,
  time_slot,    CAST(SUBSTR(SPLIT(time_slot, '~')[0], 1, 2) AS INT) * 60 + 
    CAST(SUBSTR(SPLIT(time_slot, '~')[0], 4, 2) AS INT) AS start_minutes1,
    -- 计算结束时间的分钟数
    CAST(SUBSTR(SPLIT(time_slot, '~')[1], 1, 2) AS INT) * 60 + 
    CAST(SUBSTR(SPLIT(time_slot, '~')[1], 4, 2) AS INT) AS end_minutes1
FROM
  hzy_toufang_linshi_0122  LATERAL VIEW
  EXPLODE(SPLIT(combined_value, ',')) adTable  AS time_slot
)
select a.*,b.combined_value,b.time_slot,b.start_minutes1,b.end_minutes1,c.combined_value as c2 from table1 a left JOIN table2 b 
            on a.store_code=b.store_code and a.day_category=b.template_type and a.time_slot_piecce>=b.start_minutes1 and a.time_slot_piecce<=b.end_minutes1
            left JOIN (SELECT
                        store_name,store_code,template_type,combined_value,SOURCE
                        FROM
                        hzy_toufang_linshi_0122) c ON a.store_code=c.store_code and a.day_category=c.template_type;

--
SELECT  adb_time
        ,ds
        ,store_code
        ,store_name
        ,capacity
        ,day_category
        ,combined_value
        ,time_slot
        ,sum(xs_tfl_minute) as xs_tfl_sum
FROM    hzy_toufang_linshi_0122_test 
GROUP BY adb_time
        ,ds
        ,store_code
        ,store_name
        ,capacity
        ,day_category
        ,combined_value
        ,time_slot
;
--


SELECT
  store_name,store_code,template_type,combined_value,SOURCE,
  time_slot
FROM
  hzy_toufang_linshi_0122  LATERAL VIEW
  EXPLODE(SPLIT(combined_value, ',')) adTable  AS time_slot
  WHERE store_code='108056' and template_type=0;

--
SELECT
  store_name,store_code,template_type,combined_value,SOURCE,
  time_slot,    CAST(SUBSTR(SPLIT(time_slot, '~')[0], 1, 2) AS INT) * 60 + 
    CAST(SUBSTR(SPLIT(time_slot, '~')[0], 4, 2) AS INT) AS start_minutes,
    -- 计算结束时间的分钟数
    CAST(SUBSTR(SPLIT(time_slot, '~')[1], 1, 2) AS INT) * 60 + 
    CAST(SUBSTR(SPLIT(time_slot, '~')[1], 4, 2) AS INT) AS end_minutes
FROM
  hzy_toufang_linshi_0122  LATERAL VIEW
  EXPLODE(SPLIT(combined_value, ',')) adTable  AS time_slot;

--
SELECT
    -- 计算开始时间的分钟数
    CAST(SUBSTR(SPLIT('08:31~12:00', '~')[0], 1, 2) AS INT) * 60 + 
    CAST(SUBSTR(SPLIT('08:31~12:00', '~')[0], 4, 2) AS INT) AS start_minutes,
    -- 计算结束时间的分钟数
    CAST(SUBSTR(SPLIT('08:31~12:00', '~')[1], 1, 2) AS INT) * 60 + 
    CAST(SUBSTR(SPLIT('08:31~12:00', '~')[1], 4, 2) AS INT) AS end_minutes
;














----
SELECT store_type,store_status_code,store_status_name from cmdm.dim_pub_store_basic where ds=MAX_PT('cmdm.dim_pub_store_basic');
---
select b_combined,COUNT(1) from hzy_toufang_linshi_0122 where template_type!=3 GROUP BY b_combined;
---
SELECT
  template_type
 FROM edw_prd.dwd_pub_tydc_table_launch_di
 WHERE ds >20241212  and store_name='南京七店' group by template_type;
-- table2 as (
--  SELECT   store_code,
--   template_type,
--   COUNT(1) as 出现次数
--    from(
-- SELECT
--   store_code,
--   store_name,
--   table_type as 桌型,
--   position,
--   template_type,
--   ds,
-- CONCAT_WS(',', COLLECT_SET(time_slot)) AS b_combined
--  FROM edw_prd.dwd_pub_tydc_table_launch_di
--  WHERE ds > '20241212' GROUP BY store_code,store_name,table_type,position,template_type,ds) WHERE store_name is not NULL 
--  GROUP BY store_code,template_type)

--  SELECT a.*,b.出现次数 as 总出现次数,a.出现次数/b.出现次数 as 出现概率 from table1 a LEFT JOIN table2 b on a.store_code = b.store_code and a.template_type = b.template_type where a.template_type!=3;
---
SELECT
  id,
  start_time,
  end_time,
  priority_name,
  priority_level,
  template_id,
  template_type,
  store_id,
  table_allowance,
  table_shape_id,
  status,
  gmt_create,
  creator_id,
  modifier_id,
  gmt_modify,
  position,
  group_id,
  table_type,
  start_time_str,
  end_time_str,
  etl_flag,
  etl_date,
  etl_time,
  ds
 FROM udi.src_tydc_available_quantity_time_di
 WHERE ds = '20250210';