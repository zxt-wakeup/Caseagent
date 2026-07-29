--odps sql 
--********************************************************************--
--创建时间:2025-12-16 13:41:33
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE TABLE alg_prd.ads_alg_anticheat_shop_cloud_operate_bill_log_di PARTITION(ds='${bizdate}')
WITH log_data as (
    SELECT 
        action_type,
        action_name,
        GET_JSON_OBJECT(detail, '$.message.customer.id') AS mbr_id,
        GET_JSON_OBJECT(detail, '$.message.customer.level') as mbr_level,
        GET_JSON_OBJECT(detail, '$.message.customer.nickName') as nick_name,
        GET_JSON_OBJECT(detail, '$.message.customer.pnpName') AS pnp_name,
        GET_JSON_OBJECT(detail, '$.message.terminal') AS terminal,
        GET_JSON_OBJECT(detail, '$.bill.tableNo') as table_no,
        GET_JSON_OBJECT(detail, '$.bill.billNo') as bill_no,
        GET_JSON_OBJECT(detail, '$.bill.tableBillId') as pos_id,
        GET_JSON_OBJECT(detail, '$.shop.city') as city,
        GET_JSON_OBJECT(detail, '$.shop.name') as shop_name,
        GET_JSON_OBJECT(detail, '$.shop.id') as shop_id,
        GET_JSON_OBJECT(detail, '$.shop.ip') as ip,
        GET_JSON_OBJECT(detail, '$.operate.time') as time
    FROM 
        udi.ods_pos_shop_cloud_operate_bill_log_di
    WHERE ds='${bizdate}' and action_type in ('memberLogin', 'memberLogout') 
        AND nvl(GET_JSON_OBJECT(detail, '$.message.customer.id'),'') <> ''
)

SELECT a.action_type,a.action_name,
    a.mbr_id,a.mbr_level,a.nick_name,a.pnp_name,a.terminal,
    a.table_no,a.bill_no,a.pos_id,a.city,a.shop_name,
    a.shop_id,a.ip,a.time,b.bill_time,b.create_time,
    FROM_UNIXTIME(CAST(a.time / 1000 AS BIGINT)) adb_time
FROM log_data a 
LEFT JOIN (
    SELECT pos_id,create_time,bill_time
    FROM edw_prd.dwd_trd_pos_bill_di
    WHERE ds = '${bizdate}' 
)b on a.pos_id=b.pos_id


-- CREATE TABLE IF NOT EXISTS ads_alg_anticheat_shop_cloud_operate_bill_log_di(
-- 	action_type STRING,
--     action_name STRING,
--     mbr_id STRING,
--     mbr_level STRING,
--     nick_name STRING,
--     pnp_name STRING,
--     terminal STRING,
--     table_no STRING,
--     bill_no STRING,
--     pos_id STRING,
--     city STRING,
--     shop_name STRING,
--     shop_id STRING,
--     ip STRING,
--     time STRING,
--     bill_time DATETIME,
--     create_time DATETIME,
-- 	adb_time STRING) 
-- PARTITIONED BY (ds STRING)
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true') 
