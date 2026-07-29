--@exclude_input=alg_prd.src_jxc_ipms_kpad_task_df
--@exclude_input=cmdm.dim_pub_store_basic
WITH detail_cp AS (

--成品菜门店

SELECT
shop_name
,create_time
,CASE WHEN  activity_id IS NOT NULL THEN "执行" ELSE "未执行" END if_execute
,push_time
,end_time
,"今日创建" AS tag
,"成品菜门店" AS store_type
FROM    (
            SELECT  id
                    ,activity_name
                    ,shop_name
                    ,FROM_UNIXTIME(CAST(create_time / 1000 AS BIGINT)) AS create_time
            FROM    udi.src_ikms_promotion_activity_df --成品菜门店 当天有效的动促活动
            LATERAL VIEW EXPLODE(SPLIT(join_shop_name,',')) col1 AS shop_name
            WHERE   ds = ${bizdate}
            AND     TO_CHAR(FROM_UNIXTIME(CAST(create_time / 1000 AS BIGINT)) ,"yyyymmdd") = ${bizdate} --今天创建的任务
            AND     enable = 'Y'
            AND     del_flag = 0
        ) a
LEFT JOIN   (
                SELECT  activity_id
                        ,push_time
                        ,CASE WHEN day_span=0 THEN CONCAT(activity_end_hour,":",activity_end_min)
                        ELSE "23:59"
                        END AS end_time
                FROM    udi.src_ikms_promotion_push_cfg_df
                WHERE   pt = ${bizdate}
                AND     TO_CHAR(FROM_UNIXTIME(CAST(create_time / 1000 AS BIGINT)) ,"yyyymmdd") = ${bizdate}--以9.5日的数据做示例
                AND     del_flag = 0
            ) b
ON a.id = b.activity_id

UNION --昨天未结束的

SELECT
shop_name
,create_time
,CASE WHEN  activity_id IS NOT NULL THEN "执行" ELSE "未执行" END if_execute
,push_time
,end_time
,"昨日创建" AS tag
,"成品菜门店" AS store_type
FROM    (
            SELECT  id
                    ,activity_name
                    ,shop_name
                    ,FROM_UNIXTIME(CAST(create_time / 1000 AS BIGINT)) AS create_time
            FROM    udi.src_ikms_promotion_activity_df --成品菜门店 当天有效的动促活动
            LATERAL VIEW EXPLODE(SPLIT(join_shop_name,',')) col1 AS shop_name
            WHERE   ds=${yesterday}
            AND     TO_CHAR(FROM_UNIXTIME(CAST(create_time / 1000 AS BIGINT)) ,"yyyymmdd") = ${yesterday} --昨天创建的任务
            AND     enable = 'Y'
            AND     del_flag = 0
        ) a
JOIN   (
                SELECT 
                activity_id
                        ,"00:00" AS push_time
                        ,CONCAT(if(LENGTH(activity_end_hour)<2,CONCAT("0",activity_end_hour),activity_end_hour),":",activity_end_min)
                         AS end_time
                FROM    udi.src_ikms_promotion_push_cfg_df
                WHERE   pt = ${yesterday}
                AND     TO_CHAR(FROM_UNIXTIME(CAST(create_time / 1000 AS BIGINT)) ,"yyyymmdd") = ${yesterday} 
                AND     del_flag = 0
                AND     day_span=1
            ) b
ON a.id = b.activity_id
)
,detail_zb AS (

SELECT  
        shop_name
        ,create_time
        ,CASE   WHEN task_status IN (11,4) THEN "执行"
                ELSE "未执行"
        END if_execute
        ,TO_CHAR(task_begin_time,"hh:mi") AS push_time
        ,CASE WHEN TO_CHAR(task_end_time ,"yyyymmdd")>${bizdate} THEN "23:59" ELSE TO_CHAR(task_end_time ,"hh:mi") END  AS end_time
        ,"今日创建" AS tag
        ,"自备菜门店" AS store_type
FROM    alg_prd.src_jxc_ipms_kpad_task_df
WHERE   ds = ${bizdate}
AND     local_type = 'SHOP_DC'
-- AND     TO_CHAR(create_time,"yyyymmdd") = ${bizdate} 
AND     TO_CHAR(task_begin_time,"yyyymmdd") = ${bizdate} --今天创建的

UNION --昨天未结束的

SELECT  
        shop_name
        ,create_time
        ,"执行" AS if_execute
        ,"00:00" AS push_time
        ,TO_CHAR(task_end_time ,"hh:mi") AS  end_time
        ,"昨日创建" AS tag
        ,"自备菜门店" AS store_type
FROM    alg_prd.src_jxc_ipms_kpad_task_df
WHERE   ds = ${yesterday}
AND     local_type = 'SHOP_DC'
AND     TO_CHAR(create_time,"yyyymmdd") = ${yesterday} --昨天创建的
AND     TO_CHAR(task_end_time,"yyyymmdd") = ${bizdate}
AND     task_status IN (11,4)
)

INSERT OVERWRITE TABLE alg_prd.dwd_jxc_ikip_promotion_task_di PARTITION (ds = '${bizdate}')

SELECT
"${bizdate}" AS day
,store_code
,detail_cp.* 
FROM detail_cp
JOIN    (
SELECT  store_code
        ,store_number
FROM    cmdm.dim_pub_store_basic
WHERE   ds = MAX_PT("cmdm.dim_pub_store_basic")
        ) store
ON      detail_cp.shop_name = store.store_number

UNION 

SELECT
"${bizdate}" AS day
,store_code
,detail_zb.* 
FROM detail_zb
JOIN    (
SELECT  store_code
        ,store_name
FROM    cmdm.dim_pub_store_basic
WHERE   ds = MAX_PT("cmdm.dim_pub_store_basic")
        ) store
ON      detail_zb.shop_name = store.store_name


-- DROP TABLE IF EXISTS alg_prd_dev.dwd_jxc_ikip_promotion_task_di;
-- CREATE TABLE IF NOT EXISTS alg_prd.dwd_jxc_ikip_promotion_task_di (
--   day STRING COMMENT '日期' ,
--   store_code STRING ,
--   store_name STRING,
--   create_time DATETIME ,
--   if_execute STRING,
--   push_time STRING COMMENT'活动开始时间',
--   end_time STRING COMMENT'活动结束时间',
--   tag STRING,
--   store_type STRING
-- )
-- COMMENT "动促活动表"
-- PARTITIONED BY (ds STRING)
