--odps sql 
--********************************************************************--
--创建时间:2023-09-08 14:52:12
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--odps sql 
--********************************************************************--
--创建时间:2023-09-08 13:42:40
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑： 成品菜门店与自备菜门店 折扣汇总 先以成品菜为主 之后选自备菜
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

with dws AS (
SELECT 
store_code
,store_name
,store_type
,discount
,if_allow_self
,level
FROM 
(
SELECT 
store_code
,store_name
,store_type
,discount
,if_allow_self
,ds
,level
,ROW_NUMBER()OVER (PARTITION BY store_code ORDER BY level ) AS rn
FROM 
(
SELECT  
store_code
,store_name
,"成品菜门店" AS store_type
,CAST(discount AS STRING) AS discount
,CAST(is_manual_support AS STRING)  AS if_allow_self
,'${bizdate}' AS ds
,"1" AS level
FROM    (
            SELECT  activity_name
                    ,join_shop_id
                    ,shop_name
                    ,push_model
                    ,discount
                    ,last_join_time
                    ,tenant_id
                    ,create_id
                    ,FROM_UNIXTIME(CAST(create_time / 1000 AS BIGINT)) AS create_time
                    ,FROM_UNIXTIME(CAST(modify_time / 1000 AS BIGINT)) AS modify_time
                    ,modify_id
                    ,FROM_UNIXTIME(CAST(ts / 1000 AS BIGINT)) AS ts
                    ,sort
                    ,is_manual_support
            FROM    udi.src_ikms_promotion_activity_df --成品菜门店 当天有效的动促活动
            LATERAL VIEW EXPLODE(SPLIT(join_shop_name,',')) col1 AS shop_name
            WHERE   ds = ${bizdate}
            AND     enable = 'Y'
            AND     del_flag = 0
        ) a
JOIN   (
                SELECT  store_name
                        ,store_code
                        ,manager_name
                        ,manager_fmy_name
                        ,manager_region_name
                        ,store_number
                FROM    cmdm.dim_pub_store_basic
                WHERE   ds = ${bizdate}
            ) store
ON      a.shop_name = store.store_number

UNION

SELECT 
store_code
,store_name
,"自备菜门店" AS store_type
,CAST(discount AS STRING) AS discount
,CAST(self_promotion AS STRING) if_allow_self
,'${bizdate}' AS ds
,"2" AS level
FROM    (
SELECT  promotion_name
        ,'' AS shop_id --自备菜只存了shop_code 与 成品菜 shop id 并不一样
        ,shop_code
        ,shop_name
        ,self_promotion --自建动促开关
        ,discount
        ,group_id
        ,push_type
        ,status
        ,task_code
        ,task_cycle_id
        ,tdate
        ,task_begin_time
        ,task_end_time
        ,self_prepared_start_time
        ,self_prepared_end_time
        ,modify_user
        ,del_tag
        ,create_time
        ,update_time
        ,ROW_NUMBER()OVER (PARTITION BY shop_name ORDER BY shop_name  ) AS rn
FROM    alg_prd.src_ipms_scm_promotion_config_df --自备菜
WHERE   ds = ${bizdate}
AND     del_tag = 0
        ) a
JOIN   (
                SELECT  store_name
                        ,store_code
                        ,manager_name
                        ,manager_fmy_name
                        ,manager_region_name
                        ,store_number
                        ,pos_store_id
                FROM    cmdm.dim_pub_store_basic
                WHERE   ds = ${bizdate}
            ) store
ON      a.shop_code = store.pos_store_id --避免改名问题
GROUP BY 
store_code
,store_name
,discount
,if_allow_self --因为有相同重复

))
WHERE rn = 1
)


INSERT OVERWRITE TABLE alg_prd.ads_jxc_scm_promotion_config_di PARTITION (ds = '${bizdate}')
SELECT 
uuid() AS data_id
,*
,'${bizdate}'   AS  adb_time
,TO_DATE('${bizdate}','yyyymmdd') AS data_time
,getdate() AS etl_time
FROM 
dws



-- DROP TABLE IF EXISTS alg_prd.ads_jxc_scm_promotion_config_di;
-- CREATE TABLE IF NOT EXISTS alg_prd.ads_jxc_scm_promotion_config_di (
--   data_id STRING,
--   store_code STRING,
--   store_name STRING,
--   store_type STRING,
--   discount STRING,
--   if_allow_self STRING,
--   level STRING,
--   adb_time STRING,
--   data_time DATETIME,
--   etl_time DATETIME
-- )
-- COMMENT "动促活动表"
-- PARTITIONED BY (ds STRING)