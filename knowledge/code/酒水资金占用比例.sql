--odps sql 
--********************************************************************--
--创建时间:2023-04-27 14:15:45
--创建者:刘杰 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

SELECT  replace(SUBSTR(create_time,1,7),'-','') 月份
        ,customer_code
        ,parent_category_name
        ,SUM(total_amount) 开货金额
FROM    udi.ods_supc_gyl_t_hi_order_item_hh_df  a -- 蜀海开货
LEFT JOIN   (
                SELECT  DISTINCT category_name
                        ,parent_category_name
                        ,a.material_code
                        ,material_name
                FROM    udi.ods_chain_scm_material_category_rel_df a
                LEFT JOIN   (
                                SELECT  DISTINCT material_code
                                        ,material_name
                                FROM    edw_prd.dws_itm_scm_material_unit_conversion_df
                                WHERE   ds = '${bizdate}'
                            ) b
                ON      a.material_code = b.material_code
                WHERE   ds = '${bizdate-1}'
            ) b
ON      a.sap_product_code = b.material_code
WHERE   ds = '${today}'
and hh = ${hour}
AND     item_status = 'receipt'
AND     SUBSTR(create_time,1,10) <= '2023-04-26'
AND     SUBSTR(create_time,1,10) >= '2023-03-01'
AND customer_code IN ('0N50001211','0N50001197')
AND parent_category_name IS NOT NULL
GROUP BY parent_category_name,SUBSTR(create_time,1,7),customer_code
;