--odps sql 
--********************************************************************--
--创建时间:2026-01-07 09:53:28
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

SELECT b.*,
    FROM_UNIXTIME(CAST(time / 1000 AS BIGINT)) login_time
FROM (
    select mbr_id as pos_id
    from 
    alg_prd_dev.houmh_mbr
    WHERE ds = '20260107'
    GROUP BY mbr_id
) a 
LEFT JOIN (
    SELECT 
        *,
        FROM_UNIXTIME(CAST(GET_JSON_OBJECT(detail, '$.operate.time') / 1000 AS BIGINT)) login_time
    FROM 
        udi.ods_pos_shop_cloud_operate_bill_log_di
    WHERE ds>='20250101' and action_type in ('memberLogin') 
        AND nvl(GET_JSON_OBJECT(detail, '$.message.customer.id'),'') <> '' 
        and table_bill_id in (select mbr_id as pos_id
            from 
            alg_prd_dev.houmh_mbr
            WHERE ds = '20260107'
            GROUP BY mbr_id
        )
)b ON a.pos_id = b.table_bill_id;