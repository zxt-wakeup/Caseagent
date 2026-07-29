--odps sql 
--********************************************************************--
--创建时间:2025-12-17 18:06:15
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

SELECT 
    b.mbr_mobile,
    member_id,
    reg_time,
    case when substr(b.mbr_mobile,1,3) in ("162","165","167","170","171") then '异常号段'  else '非异常' end 是否异常号段,
    if(ds_max!='20251216','删除',if(mbr_status_current is NULL ,mbr_status_name,mbr_status_current)) mbr_status_current,
    enum_name
FROM (
    select a.member_id,mbr_status_current
    from fy_black_user3 a 
    LEFT JOIN (
        select * from alg_prd.ads_alg_anticheat_crm_black_record_df
        where ds='20251216' and type in (1,7) and gmt_create_dt>=20250101
    ) b on a.member_id=b.member_id
    GROUP BY a.member_id,mbr_status_current
)a
LEFT JOIN (
    select mbr_id,ENCRYPT_DECRYPT(mbr_mobile,'decrypt') mbr_mobile,reg_channel,reg_time
        ,max(ds) ds_max,mbr_status_name
    from cmdm.dim_mbr_basic where ds='20251216'
    GROUP BY mbr_id,ENCRYPT_DECRYPT(mbr_mobile,'decrypt'),reg_channel,reg_time,mbr_status_name
)b ON a.member_id=b.mbr_id
LEFT JOIN (
    select *
    from cmdm.dim_mbr_reg_channel_enum_code
    where ds='20251216'
) c ON b.reg_channel = c.enum_code;


-- DROP TABLE fy_black_user_login;
-- CREATE TABLE fy_black_user_login LIFECYCLE 1 AS
SELECT a.*,b.ip,b.city,b.province,shop_name,table_no,bill_no,
    FROM_UNIXTIME(CAST(time / 1000 AS BIGINT)) login_time
FROM (
    select member_id,
        concat_ws(';',COLLECT_SET(mbr_mobile)) mbr_mobile_list
    from 
    alg_prd_dev.fy_black_user3
    GROUP BY member_id
) a 
LEFT JOIN (
    SELECT 
        detail,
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
        GET_JSON_OBJECT(detail, '$.shop.province') as province,
        GET_JSON_OBJECT(detail, '$.shop.name') as shop_name,
        GET_JSON_OBJECT(detail, '$.shop.ip') as ip,
        GET_JSON_OBJECT(detail, '$.operate.time') as time
    FROM 
        udi.ods_pos_shop_cloud_operate_bill_log_di
    WHERE ds>='20250101' and action_type in ('memberLogin') 
        AND nvl(GET_JSON_OBJECT(detail, '$.message.customer.id'),'') <> ''
)b ON a.member_id = b.mbr_id;



-- DROP TABLE fy_black_user_trd;
-- CREATE TABLE fy_black_user_trd LIFECYCLE 1 AS
SELECT a.*,b.store_name,b.bill_no,b.table_no,b.bill_time,b.账单原始金额,b.实际收入,b.优惠金额
FROM (
    select member_id,
        concat_ws(';',COLLECT_SET(mbr_mobile)) mbr_mobile_list
    from 
    alg_prd_dev.fy_black_user3
    GROUP BY member_id
) a 
LEFT JOIN (
    SELECT 
        mbr_id,
        store_name,
        bill_no,
        table_no,
        bill_time,
        bill_origin_money 账单原始金额,
        actual_bill_money 实际收入,
        reduce_money 优惠金额
    FROM edw_prd.dwd_trd_pos_bill_di
    WHERE ds>='20250101'
)b ON a.member_id = b.mbr_id;



-- DROP TABLE fy_black_user_score;
-- CREATE TABLE fy_black_user_score LIFECYCLE 1 AS
SELECT a.*,b.*
FROM (
    select member_id,
        concat_ws(';',COLLECT_SET(mbr_mobile)) mbr_mobile_list
    from 
    alg_prd_dev.fy_black_user3
    GROUP BY member_id
) a 
LEFT JOIN (
    SELECT 
        mbr_id,
        store_code,
        store_name,
        change_type,
        change_reason,
        score_num,
        remain_num,
        create_time,
        modify_time,
        new_create_time,
        brand_id
    FROM edw_prd.dwd_mbr_score_detail_df a
    WHERE ds='20251216' and TO_CHAR(create_time,'yyyyMMdd')>=20250101
)b ON a.member_id = b.mbr_id;


select a.member_id,a.mbr_mobile,type_name,gmt_create,expire_time,rule_code,score
from fy_black_user3 a 
LEFT JOIN (
    select * from alg_prd.ads_alg_anticheat_crm_black_record_df
    where ds='20251216' and type in (1,7) and gmt_create_dt>=20250101
) b on a.member_id=b.member_id