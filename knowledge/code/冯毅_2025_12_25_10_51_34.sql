--odps sql 
--********************************************************************--
--创建时间:2025-12-25 10:51:39
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH log_data as (
    SELECT 
        -- action_type,
        -- action_name,
        -- detail,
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
        *
    FROM 
        udi.ods_pos_shop_cloud_operate_bill_log_di 
    WHERE ds>='20250801'  
        AND table_bill_id IN 
            (SELECT mbr_id as table_bill_id FROM alg_prd_dev.houmh_mbr where ds='20251226')
)
SELECT * from log_data limit 10