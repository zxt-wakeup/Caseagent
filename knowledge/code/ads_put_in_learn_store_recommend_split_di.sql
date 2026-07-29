--odps sql 
--********************************************************************--
--创建时间:2025-04-23 16:24:39
--创建者:黄泽艺-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
SET odps.sql.type.system.odps2 = true
;

INSERT OVERWRITE TABLE alg_prd.ads_put_in_learn_store_recommend_split_di PARTITION (ds = '${bizdate}')
WITH table1 AS 
(
    SELECT  store_code
            ,store_name
            ,day_category
            ,capacity
            ,xs_tfl_recommend
            ,total_table
            ,time_slot
            ,CAST(SUBSTR(time_slot,1,2) AS INT) * 60 + CAST(SUBSTR(time_slot,4,2) AS INT) AS time_slot_value_start
            ,CAST(SUBSTR(time_slot,7,2) AS INT) * 60 + CAST(SUBSTR(time_slot,10,2) AS INT) AS time_slot_value_end
            ,SUBSTR(time_slot,1,2)
            ,SUBSTR(time_slot,4,2)
            ,SUBSTR(time_slot,7,2)
            ,SUBSTR(time_slot,10,2)
    FROM    alg_prd.ads_aggregate_put_in_foundation_di
    WHERE   ds = '${bizdate}'
)
,base_imf AS 
(
    SELECT  store_code
            ,store_name
            ,day_category
            ,capacity
            ,SEQUENCE(0,23,1) AS hour1
    FROM    table1
    GROUP BY store_code
             ,store_name
             ,day_category
             ,capacity
)
,table_and_time AS 
(
    SELECT  store_code
            ,store_name
            ,day_category
            ,capacity
            ,hour_index
            ,CAST(hour_index * 60 AS BIGINT) AS start_minutes -- 每小时的开始分钟
            ,CAST((hour_index + 1) * 60 - 1 AS BIGINT) AS end_minutes
    FROM    base_imf
    LATERAL VIEW EXPLODE(hour1) t AS hour_index
)
,table2 AS 
(
    SELECT  *
            ,SEQUENCE(time_slot_value_start,time_slot_value_end,1) s1
    FROM    table1
)
,base_tfl AS 
(
    SELECT  store_code
            ,store_name
            ,day_category
            ,capacity
            ,xs_tfl_recommend
            ,total_table
            ,time_slot
            ,time_slot_value_start
            ,time_slot_value_end
            ,hour_index
            ,xs_tfl_recommend / (time_slot_value_end - time_slot_value_start + 1) AS avg_tfl
    FROM    table2
    LATERAL VIEW EXPLODE(s1) t AS hour_index
)
,merge_tfl AS 
(
    SELECT  a.store_code
            ,a.store_name
            ,a.day_category
            ,a.capacity
            ,a.hour_index
            ,start_minutes
            ,end_minutes
            ,b.avg_tfl
            ,b.time_slot
            ,b.time_slot_value_start
            ,b.time_slot_value_end
            ,b.hour_index AS b_index
    FROM    table_and_time a
    LEFT JOIN base_tfl b
    ON      a.store_code = b.store_code
    AND     a.day_category = b.day_category
    AND     a.capacity = b.capacity
    AND     b.hour_index >= a.start_minutes
    AND     b.hour_index <= a.end_minutes
)
,end_tfl AS 
(
    SELECT  store_code
            ,store_name
            ,day_category
            ,capacity
            ,hour_index
            ,round(SUM(avg_tfl),0) AS xs_tfl_recommend
    FROM    merge_tfl
    GROUP BY store_code
             ,store_name
             ,day_category
             ,capacity
             ,hour_index
)SELECT  adb_time
        ,a.store_code
        ,a.store_name
        ,time
        ,a.capacity
        ,cast(b.xs_tfl_recommend as int) AS xs_tfl
        ,limit_tfl
        ,tfl_dif
        ,daytype
        ,xs_tfl_recommend_new
        ,last_push_day
        ,pre_num
        ,xs_tfl_last
        ,xs_tfl_old
FROM    alg_prd.ads_put_in_learn_store_recommend_di a
LEFT JOIN end_tfl b
ON      a.store_code = b.store_code
AND     a.time = b.hour_index
AND     a.capacity = b.capacity
AND     a.daytype = CASE   WHEN b.day_category = '周五模板' THEN 'friday'
        WHEN b.day_category = '工作日模板' THEN 'weekday'
        ELSE 'weekend'
END
WHERE   a.ds = '${bizdate}'
;

----

-- SELECT
--   sum(if(ABS(a.xs_tfl - b.xs_tfl)<=2,1,0))/COUNT(1)
--  FROM alg_prd.ads_put_in_learn_store_recommend_di a 
--  left JOIN (select  * from alg_prd.ads_put_in_learn_store_recommend_split_di where ds = '20250422') b
--  ON a.store_code = b.store_code and a.adb_time=b.adb_time and a.capacity=b.capacity and a.time=b.time  
--  WHERE a.ds = '20250422' and b.xs_tfl is not NULL ;