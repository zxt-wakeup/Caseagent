--odps sql 
--********************************************************************--
--创建时间:2023-05-18 10:19:06
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--一份459家门店自4月14日-5月18日在海豹系统领用过账的明细数据
--CREATE TABLE uat.ipms_detailed_0401_0414 LIFECYCLE 3 AS 

SELECT  
        shop_name
        --,b.category_name
        ,parent_category_name
        ,a.material_code
        ,material_name
        ,collect_time
        ,collect_number
        ,material_unit_name
        ,collect_type_name
        ,collect_reason
        ,general_ledger_name
        ,cost_name
        ,sap_code
        ,charge_against_status
        ,collect_status
FROM    (
            SELECT  shop_name
                    ,material_code
                    ,material_name
                    ,collect_time
                    ,collect_number
                    ,material_unit_name
                    ,collect_type_name
                    ,collect_reason
                    ,attachment_url
                    ,creator
                    ,general_ledger_name
                    ,cost_name
                    ,sap_code
                    ,CASE   WHEN charge_against_status = 0 THEN '已领用'
                            WHEN charge_against_status = 1 THEN '已作废'
                            ELSE charge_against_status
                    END AS charge_against_status --0:未冲销（已领用），1:已冲销(已作废)
                    ,CASE   WHEN collect_status = 0 THEN '已过账'
                            WHEN collect_status = 1 THEN '未过账'
                            ELSE '计入成本'
                    END AS collect_status --冲销状态:0：已过账，1:未过账 2:计入成本
            FROM    udi.ods_chain_scm_collect_df
            WHERE   ds = TO_CHAR(DATEADD(GETDATE(),-1,'dd'),'yyyymmdd')
            AND     collect_time BETWEEN '2023-04-01 08:00:00' AND '2023-04-14 08:00:00'
        ) a
LEFT JOIN   (
                SELECT  material_code
                        ,category_name
                        ,parent_category_name
                FROM    udi.ods_chain_scm_material_category_rel_df --物料分类表
                WHERE   ds = '20230527'
            ) b
ON      b.material_code = a.material_code
ORDER BY shop_name
;


--SELECT * FROM uat.ipms_detailed_0414_0428;