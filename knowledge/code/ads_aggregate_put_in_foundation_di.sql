--odps sql 
--********************************************************************--
--创建时间:2025-02-24 11:40:09
--创建者:黄泽艺-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--

INSERT OVERWRITE TABLE  alg_prd.ads_aggregate_put_in_foundation_di PARTITION(ds='${bizdate}')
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
    a.adb_time as last_day1,
    a.xs_tfl as last_day_tfl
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

--
-- ALTER table alg_prd_dev.ads_aggregate_put_in_foundation_di
--  ADD COLUMNS (
-- daytype STRING  COMMENT '参考日类型',
-- last_day1 STRING  COMMENT '上次投放日',
-- last_day_tfl STRING  COMMENT '上次投放量'
--  );
-- ALTER table alg_prd_dev.ads_aggregate_put_in_foundation_di
--  ADD COLUMNS (
-- first_time STRING  COMMENT '首次数据生成时间',
--  );
-- set odps.sql.hive.compatible=true;
-- INSERT OVERWRITE TABLE alg_prd.ads_aggregate_put_in_foundation_di PARTITION(ds=${bizdate})
-- with table0 as ( --模板次数统计
--     SELECT   store_code,
--     store_name,
--     template_type,
--     桌型,
--     position,
--     b_combined,
--     max(ds) as last_time,
--     COUNT(1) as 出现次数
--     from(
--         SELECT
--         store_code,
--         store_name,
--         table_type as 桌型,
--         position,
--         template_type,
--         ds,
--         CONCAT_WS(',', COLLECT_SET(time_slot)) AS b_combined
--         FROM edw_prd.dwd_pub_tydc_table_launch_di
--         WHERE ds > ${monthago} 
--         GROUP BY store_code,store_name,table_type,position,template_type,ds) 
--     WHERE store_name is not NULL 
--     GROUP BY store_code,store_name,桌型,position,template_type,b_combined)
-- ,
-- table01 as( -- 次数统计
--     select store_code,store_name,template_type,b_combined,last_time,COUNT(1) as 出现次数 
--     from table0 
--     GROUP BY store_code,store_name,template_type,b_combined,last_time 
--     ORDER BY store_name,template_type)
-- ,
-- table1 as( --建立优先级
--     SELECT *,ROW_NUMBER() OVER (PARTITION BY store_name,template_type ORDER BY last_time DESC,b_combined DESC) as rn,
--             ROW_NUMBER() OVER (PARTITION BY store_name ORDER BY last_time DESC) AS rn1 
--             from table01 a),
-- table2 as(  -- 建立主表
--     select store_name,store_code,0 as template_type from cmdm.dim_pub_store_basic where ds=MAX_PT('cmdm.dim_pub_store_basic') and store_status_code!=2 and store_type='大陆'
--         UNION ALL 
--     select store_name,store_code,1 as template_type from cmdm.dim_pub_store_basic where ds=MAX_PT('cmdm.dim_pub_store_basic')and store_status_code!=2 and store_type='大陆'
--         UNION ALL 
--     select store_name,store_code,2 as template_type from cmdm.dim_pub_store_basic where ds=MAX_PT('cmdm.dim_pub_store_basic')and store_status_code!=2 and store_type='大陆'
-- ),
-- table3 as( -- 备选
--     select store_code,'00:00~03:00,03:01~05:00,05:01~07:00,09:31~12:00,12:01~14:00,14:01~16:00,16:01~18:00,18:01~20:00,20:01~22:00,22:01~23:59' as b_combined 
--     from cmdm.dim_pub_store_basic where ds=MAX_PT('cmdm.dim_pub_store_basic')

-- ),
-- table4 as(  -- 建立主表
--     select a.store_name,a.store_code,a.template_type,
--             CASE 
--                 WHEN b.b_combined IS NOT NULL THEN b.b_combined
--                 WHEN c.b_combined IS NOT NULL THEN c.b_combined
--                 WHEN d.b_combined IS NOT NULL THEN d.b_combined
--                 ELSE '00:00~03:00,09:31~12:00,12:01~14:00,14:01~16:00,16:01~18:00,18:01~20:00,20:01~22:00,22:01~23:59'
--             END AS combined_value,
--             CASE 
--                 WHEN b.b_combined IS NOT NULL THEN 'Source B store-type'
--                 WHEN c.b_combined IS NOT NULL THEN 'Source C store'
--                 WHEN d.b_combined IS NOT NULL THEN 'Source D general-store'
--                 ELSE 'Default'
--             END AS source
--          from table2 a 
--     left JOIN (select * from table1 where rn=1) b on a.store_code=b.store_code and a.template_type = b.template_type 
--     left JOIN (select * from table1 where rn1=1) c on a.store_code=c.store_code
--     left JOIN (select * from table3) d on a.store_code=d.store_code)
-- ,
-- table5 AS ( -- 去重
--     select *, ROW_NUMBER() OVER (PARTITION BY store_name,store_code,template_type ORDER BY combined_value DESC) AS rn1  
--     from(
--     select store_name,store_code,template_type,combined_value,SOURCE from table4 
--         GROUP BY store_name,store_code,template_type,combined_value,source
-- )),
-- table_slot_end as ( -- 最终模板
--     select * from table5 where rn1=1)
-- ,
-- tfl_recommend_old as(  --旧小时投放，平均到分钟
--     SELECT *,nvl(xs_tfl,0)/60 as xs_tfl_minute from(
--     SELECT *,SEQUENCE(start_minutes,end_minutes,1) as index1 from(
--     select *,    cast(time * 60 as bigint) AS start_minutes, -- 每小时的开始分钟
--                 cast((time + 1) * 60 - 1 as bigint) AS end_minutes
--                 ,CASE
--             WHEN WEEKDAY(TO_DATE(adb_time, 'yyyymmdd')) BETWEEN 0 AND 3 THEN 0
--             WHEN WEEKDAY(TO_DATE(adb_time, 'yyyymmdd')) = 4 THEN 1
--             WHEN WEEKDAY(TO_DATE(adb_time, 'yyyymmdd')) IN (5, 6) THEN 2
--             ELSE '未知'
--         END AS day_category
--                 from alg_prd.ads_put_in_learn_store_recommend_di where ds=MAX_PT('alg_prd.ads_put_in_learn_store_recommend_di'))) LATERAL VIEW EXPLODE(index1) adTable AS time_slot_piecce),
-- template_explode as(  -- 模板拆到分钟
--     SELECT
--         store_name,store_code,template_type,combined_value,SOURCE,
--         time_slot,    CAST(SUBSTR(SPLIT(time_slot, '~')[0], 1, 2) AS INT) * 60 + 
--             CAST(SUBSTR(SPLIT(time_slot, '~')[0], 4, 2) AS INT) AS start_minutes1,
--             -- 计算结束时间的分钟数
--             CAST(SUBSTR(SPLIT(time_slot, '~')[1], 1, 2) AS INT) * 60 + 
--             CAST(SUBSTR(SPLIT(time_slot, '~')[1], 4, 2) AS INT) AS end_minutes1
--         FROM
--         table_slot_end  LATERAL VIEW
--         EXPLODE(SPLIT(combined_value, ',')) adTable  AS time_slot
-- ),
-- capacity_imf as (
--     select 
--         store_code,capacity,     
--         total_table, -- 桌型桌子数,
--         real_tabs_num -- 门店桌子数, 
--     from   alg_prd.dwd_put_in_foundation_di a  where a.ds=${bizdate}
--     GROUP BY 
--         store_code,capacity,     
--         total_table, -- 桌型桌子数,
--         real_tabs_num -- 门店桌子数, 
-- ),
-- aggregate_by_day AS (
--     SELECT 
--         a.*, 
--         b.combined_value, 
--         b.time_slot, 
--         b.start_minutes1, 
--         b.end_minutes1, 
--         c.combined_value AS c2 
--     FROM 
--         tfl_recommend_old a 
--     LEFT JOIN 
--         template_explode b 
--         ON a.store_code = b.store_code 
--         AND a.day_category = b.template_type 
--         AND a.time_slot_piecce >= b.start_minutes1 
--         AND a.time_slot_piecce <= b.end_minutes1
--     LEFT JOIN 
--         (SELECT 
--             store_name, 
--             store_code, 
--             template_type, 
--             combined_value, 
--             SOURCE 
--          FROM 
--             table_slot_end) c 
--         ON a.store_code = c.store_code 
--         AND a.day_category = c.template_type
-- ),
-- aggregate_by_type AS (
--     SELECT 
--         store_code, 
--         store_name, 
--         day_category, 
--         time_slot, 
--         combined_value, 
--         capacity, 
--         round(AVG(xs_tfl_recommend),0) AS xs_tfl_recommend 
--     FROM (
--         SELECT 
--             store_code, 
--             store_name, 
--             day_category, 
--             time_slot, 
--             combined_value, 
--             adb_time, 
--             capacity, 
--             SUM(xs_tfl_minute) AS xs_tfl_recommend 
--         FROM 
--             aggregate_by_day 
--         GROUP BY 
--             store_code, 
--             store_name, 
--             day_category, 
--             time_slot, 
--             combined_value, 
--             adb_time, 
--             capacity
--     ) t 
--     GROUP BY 
--         store_code, 
--         store_name, 
--         day_category, 
--         time_slot, 
--         combined_value, 
--         capacity
-- )
-- SELECT 
--     a.store_code, 
--     a.store_name, 
--     case when a.day_category = 0 then '工作日模板'
--         when a.day_category = 1 then '周五模板'
--         when a.day_category = 2 then '周末模板' 
--         else '其它'
--         end as day_category,
--     a.time_slot, 
--     a.combined_value, 
--     a.capacity, 
--     ROUND(IF(a.xs_tfl_recommend > b.total_table, b.total_table, a.xs_tfl_recommend),0) AS xs_tfl_recommend, 
--     b.total_table  
-- FROM 
--     aggregate_by_type a 
-- LEFT JOIN 
--     capacity_imf b 
--     ON a.store_code = b.store_code 
--     AND a.capacity = b.capacity
-- WHERE time_slot is not NULL
-- ORDER BY store_code,store_name,day_category,capacity,time_slot 
-- ;
---
