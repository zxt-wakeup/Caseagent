--odps sql 
--********************************************************************--
--创建时间:2025-12-15 19:10:17
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
SELECT * FROM fy_002;

SELECT 
    *
FROM 
alg_prd.ads_alg_anticheat_shop_cloud_operate_bill_log_di
WHERE ds = '20251222' and mbr_id= '1-12382805684'

SELECT count(1) FROM fy_002;
DROP TABLE fy_002;

-- CREATE TABLE fy_002 LIFECYCLE 10 AS 
WITH log_data as (
    SELECT 
        action_type,
        action_name,
        detail,
        -- GET_JSON_OBJECT(detail, '$.message.customer.id') AS mbr_id,
        -- GET_JSON_OBJECT(detail, '$.message.customer.level') as mbr_level,
        -- GET_JSON_OBJECT(detail, '$.message.customer.nickName') as nick_name,
        -- GET_JSON_OBJECT(detail, '$.message.customer.pnpName') AS pnp_name,
        -- GET_JSON_OBJECT(detail, '$.message.terminal') AS terminal,
        -- GET_JSON_OBJECT(detail, '$.bill.tableNo') as table_no,
        -- GET_JSON_OBJECT(detail, '$.bill.billNo') as bill_no,
        -- GET_JSON_OBJECT(detail, '$.bill.tableBillId') as pos_id,
        -- GET_JSON_OBJECT(detail, '$.shop.city') as city,
        -- GET_JSON_OBJECT(detail, '$.shop.name') as shop_name,
        -- GET_JSON_OBJECT(detail, '$.shop.id') as shop_id,
        -- GET_JSON_OBJECT(detail, '$.shop.ip') as ip,
        -- GET_JSON_OBJECT(detail, '$.operate.time') as time,
        ds
    FROM 
        udi.ods_pos_shop_cloud_operate_bill_log_di
    WHERE ds>='20250801'  
        AND nvl(GET_JSON_OBJECT(detail, '$.message.customer.id'),'') <> ''
        AND nvl(GET_JSON_OBJECT(detail, '$.message.terminal'),'') <> ''
        IN ('11628276',
            '10015161',
            '11721586',
            '11765534',
            '11769879',
            '11634305',
            '11769406',
            '11210256',
            '10925320',
            '11711046',
            '11457510',
            '11714393',
            '11732978',
            '11718300',
            '10670335',
            '11259033',
            '10968612',
            '11082776',
            '11680839',
            '11702494',
            '11762740',
            '11744644',
            '11711882')
)

SELECT *
    ,FROM_UNIXTIME(CAST(time / 1000 AS BIGINT)) adb_time
FROM log_data 

SELECT pos_id,create_time,bill_time,bill_no
FROM edw_prd.dwd_trd_pos_bill_di
WHERE ds>='20251218' and pos_id='6F27E93A6BE9B02D0D2FBC825B2E6000'


SELECT pos_id,create_time,bill_time,bill_no
FROM edw_prd.dwd_trd_pos_bill_di
WHERE ds>='20251218' and pos_id='6F2828DCF8E9B02D0D2FBC825B2E6000'

SELECT pos_id,create_time,bill_time
FROM edw_prd.dwd_trd_pos_bill_di
WHERE ds>='20251218' and mbr_id='1-12382805684'
;