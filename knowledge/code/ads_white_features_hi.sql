--@exclude_input=edw_prd.dwd_trd_pos_bill_di
--@exclude_input=alg_prd.dws_anticheat_blackwhite_list_hi
--@exclude_input=cmdm.dim_mbr_basic
--@exclude_input=udi.src_shence_events_di
--@exclude_input=udi.src_pos_pro_table_bill_hi
--@exclude_input=cmdm.dim_pub_store_basic
--odps sql 
--********************************************************************--
--创建时间:2023-06-08 13:35:22
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--1.近30天设备数量 2.近30天消费次数 3.近30天消费城市数量  to_do:推至看板

WITH 
white_list AS  (
SELECT   ENCRYPT_DECRYPT(mbr_mobile,'encrypt') AS mbr_mobile
        ,mbr_id
        ,create_time
        ,expire_time
        ,type
        ,ds
FROM    alg_prd.dws_anticheat_blackwhite_list_hi
WHERE   TYPE = "white"
AND     ds = '${today}'
AND     hh in ("white_list","white_list_highpro","white_list_temporary")
)
,mbr AS 
(
SELECT  mbr_mobile
        ,mbr_level_name
        ,mbr_id
FROM    cmdm.dim_mbr_basic
WHERE   ds = MAX_PT("cmdm.dim_mbr_basic")
AND     mbr_status_code = '0'
)
,
mbr_device AS (
    select mbr_id ,count(distinct device_id) as device_cnt,count(distinct city) as device_city_cnt from
    (
        select
        CONCAT(GET_JSON_OBJECT(value,'$.properties.$model'),"_",GET_JSON_OBJECT(value,'$.properties.$track_signup_original_id')) as device_id,
        GET_JSON_OBJECT(value,'$.login_id') as mbr_id,
        GET_JSON_OBJECT(value,'$.properties.all_platform') as all_platform,
        GET_JSON_OBJECT(value,'$.properties.$city') as city
        from udi.src_shence_events_di a 
        where EXISTS (SELECT 1 FROM white_list WHERE a.GET_JSON_OBJECT(value,'$.login_id') = white_list.mbr_id )
        AND  concat(ys,ms,ds) <= '${today}' AND concat(ys,ms,ds) >= TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-30,'dd'),'yyyymmdd')
        AND  GET_JSON_OBJECT(value,'$.properties.$track_signup_original_id') is not null
        AND  GET_JSON_OBJECT(value,'$.properties.all_platform') not in ('门店点餐（iPad）','海外ipad')
    ) a 
    group by mbr_id
)
,
pos AS (
--SELECT  mbr_id
--        ,COUNT(1) AS pos_cnt
--        ,COUNT(DISTINCT store_code) AS pos_store_cnt
--        ,COUNT(DISTINCT city_name) AS pos_city_cnt
--        ,MAX(bill_time) AS last_pos_time
--FROM    (
--SELECT  member_id AS mbr_id
--        ,shop_id
--        ,FROM_UNIXTIME(int(bill_time / 1000)) AS bill_time
--FROM    udi.src_pos_pro_table_bill_hi a 
--WHERE   ds < ${today} AND ds >= TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-31,'dd'),'yyyymmdd') --这里有个坑，这个小时级别的账单表，当天的数据更新到了前一天的分区
--AND     pay_status = 2
--AND     EXISTS (SELECT 1 FROM white_list WHERE a.member_id = white_list.mbr_id )
--        ) a
--JOIN    (
--            SELECT  pos_store_id
--                    ,store_code
--                    ,city_name
--            FROM    cmdm.dim_pub_store_basic
--            WHERE   ds = MAX_PT("cmdm.dim_pub_store_basic")
--            AND     store_status_code = 0
--        ) b
--ON      a.shop_id = b.pos_store_id
--GROUP BY mbr_id
----HAVING mbr_id = "n-59663485"--

SELECT  mbr_id
        ,COUNT(1) AS pos_cnt
        ,COUNT(DISTINCT a.store_code) AS pos_store_cnt
        ,COUNT(DISTINCT city_name) AS pos_city_cnt
        ,MAX(bill_time) AS last_pos_time
FROM    (
SELECT  mbr_id
        ,bill_time
        ,store_code
FROM    edw_prd.dwd_trd_pos_bill_di a 
WHERE   ds < ${today} AND ds >= TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-30,'dd'),'yyyymmdd')
AND     pay_status = '2'
AND     EXISTS (SELECT 1 FROM white_list WHERE a.mbr_id = white_list.mbr_id )
        ) a
JOIN    (
            SELECT  pos_store_id
                    ,store_code
                    ,city_name
            FROM    cmdm.dim_pub_store_basic
            WHERE   ds = MAX_PT("cmdm.dim_pub_store_basic")
            AND     store_status_code = 0
        ) b
ON      a.store_code = b.store_code
GROUP BY mbr_id
--HAVING mbr_id = "n-59663485"
)

INSERT OVERWRITE TABLE alg_prd.ads_white_features_hi PARTITION (ds)
SELECT 
uuid() AS data_id
,white_list.mbr_mobile
,mbr.mbr_id
,mbr.mbr_level_name
,NVL(device_cnt,0) AS device_cnt
,NVL(pos_cnt,0) AS pos_cnt
,NVL(pos_city_cnt,0) AS pos_city
,getdate() AS etl_time
,'${today}'   AS  adb_date
,TO_DATE('${today}','yyyymmdd') AS adb_time
,ds
FROM 
white_list
LEFT JOIN 
mbr
ON white_list.mbr_mobile = mbr.mbr_mobile
LEFT JOIN    
mbr_device
ON white_list.mbr_id = mbr_device.mbr_id
LEFT JOIN 
pos
ON white_list.mbr_id = pos.mbr_id
WHERE ds = '${today}' 







--建表语句
--DROP TABLE  alg_prd_dev.ads_white_features_hi;
--CREATE TABLE IF NOT EXISTS  alg_prd_dev.ads_white_features_hi(
--        data_id STRING    COMMENT 'data_id'
--        ,mbr_mobile STRING    COMMENT '会员手机号'
--        ,mbr_id STRING    COMMENT '会员id'
--        ,mbr_level_name STRING    COMMENT '会员等级' 
--        ,device_cnt STRING    COMMENT '近30天设备数量'
--        ,pos_cnt STRING    COMMENT '近30天消费次数'
--        ,pos_city STRING    COMMENT '近30天消费城市数量'
--        ,etl_time datetime    COMMENT 'etl_time'
--        ,adb_date STRING    COMMENT 'adb_date'
--        ,adb_time datetime    COMMENT 'adb_time'
--)  COMMENT '白名单会员特征'
--PARTITIONED BY (ds STRING) 
