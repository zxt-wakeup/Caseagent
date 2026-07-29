--odps sql 
--********************************************************************--
--创建时间:2025-04-14 16:06:27
--创建者:黄泽艺-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
---- 插入测试环境备份

-- INSERT OVERWRITE TABLE alg_prd_dev.ads_put_in_foundation_di PARTITION(ds)

-- SELECT  *
-- FROM    alg_prd.ads_put_in_foundation_di a
-- WHERE   ds = '${bizdate}';

-- ALTER TABLE alg_prd_dev.ads_put_in_learn_store_recommend_di
-- ADD COLUMNS (xs_tfl_old int);

------
set odps.sql.type.system.odps2 = true;
INSERT OVERWRITE TABLE alg_prd_dev.ads_put_in_learn_store_recommend_di PARTITION(ds='${bizdate}')
with contrast_day as (
    select   'weekday' as daytype
            ,0 as  week_type
    union all
    select   'weekend' as daytype
            ,CASE 
                WHEN WEEKDAY(TO_DATE('${today}',"yyyymmdd")) BETWEEN 0 and 3 then 5
                when WEEKDAY(TO_DATE('${today}',"yyyymmdd"))=4 then 5
                when WEEKDAY(TO_DATE('${today}',"yyyymmdd"))>=5 then WEEKDAY(TO_DATE('${today}',"yyyymmdd"))
                else 5 END as week_type
    union all
    select   'friday' as daytype
        , 4 as week_type      
),
base_recommend as (
    
                SELECT  adb_time
                        ,store_code
                        ,store_name
                        ,time
                        ,real_tabs_num
                        ,capacity
                        ,xs_tfl
                        ,pre_num
                        ,xs_tfl_recommend_new
                        ,daytype
                        ,week_type
                FROM    alg_prd.dwd_put_in_learn_num_di a
                WHERE   ds = '${bizdate}' and EXISTS (select 1 from contrast_day b 
                                                            WHERE  a.daytype=b.daytype and a.week_type = cast(b.week_type as STRING ))
)
-- select daytype,week_type 
-- from base_recommend GROUP BY daytype,week_type;

---- 
SELECT  a.adb_time
        ,a.store_code
        ,a.store_name
        ,a.time
        ,a.capacity
        ,nvl(cast(b.xs_tfl_recommend_new as int),cast(a.xs_tfl as INT))    --最终投放量
        ,a.limit_tfl
        ,a.tfl_dif
        ,IF(WEEKDAY(TO_DATE(a.adb_time,"yyyymmdd")) >= 5,'weekend',IF(WEEKDAY(TO_DATE(a.adb_time,"yyyymmdd")) = 4,'friday','weekday')) AS daytype
        ,cast(b.xs_tfl_recommend_new as int)
        ,b.adb_time as last_push_day
        ,cast(b.pre_num as int)
        ,cast(b.xs_tfl as int) as xs_tfl_last
        ,cast(a.xs_tfl as int) as xs_tfl_old
FROM    alg_prd.ads_put_in_foundation_di a
LEFT JOIN base_recommend  b
on a.store_code = b.store_code and a.capacity=b.capacity and a.time = b.time  
    and IF(WEEKDAY(TO_DATE(a.adb_time,"yyyymmdd")) >= 5,'weekend',IF(WEEKDAY(TO_DATE(a.adb_time,"yyyymmdd")) = 4,'friday','weekday')) = b.daytype
WHERE   ds = '${bizdate}'
;
 ---

--

-- select * from alg_prd.ads_put_in_learn_store_recommend_di 
-- where ds='${bizdate}' ORDER BY store_code,capacity,adb_time,time;
-- ---

-- select * from alg_prd_dev.ads_put_in_learn_store_recommend_di 
-- where ds='${bizdate}' ORDER BY store_code,capacity,adb_time,time;
-- -- --
-- drop table alg_prd_dev.ads_put_in_learn_store_recommend_di;
-- CREATE TABLE IF NOT EXISTS alg_prd_dev.ads_put_in_learn_store_recommend_di(
-- 	adb_time STRING,
-- 	 store_code STRING,
-- 	 store_name STRING,
-- 	 time STRING,
-- 	 capacity STRING,
-- 	 xs_tfl int,
-- 	 limit_tfl STRING,
-- 	 tfl_dif STRING,
-- 	 daytype STRING,
-- 	 xs_tfl_recommend_new int,
-- 	 last_push_day STRING,
-- 	 pre_num INT,
-- 	 xs_tfl_last INT 
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='参考门店最近投放') 
-- LIFECYCLE 300;
-- select * from alg_prd.ads_put_in_learn_store_recommend_di WHERE ds='${bizdate}';