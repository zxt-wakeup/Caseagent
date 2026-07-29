--odps sql 
--********************************************************************--
--创建时间:2023-11-10 17:51:43
--创建者:李越-数据组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


with inv as
(SELECT
    shop_id,material_code,material_base_unit_code,TO_CHAR(change_time,'yyyymmdd') as change_time
    ,IF(change_type IN ('ADD_ORDER_GOODS'),'add','reduce') AS type
    ,CAST(SUM((ABS(change_amount) * unit_molecule) / unit_denominator) AS DOUBLE) as open_num_today -- 本期购进
FROM udi.ods_chain_scm_material_change_record_df a 
LEFT JOIN 
    (SELECT 
        material_base_unit_code,material_unit_code AS material_unit,material_code AS material,unit_denominator ,unit_molecule 
    FROM 
        alg_prd.dwd_jxc_scm_stock_material_unit_df
    WHERE ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
    ) b 
ON a.material_code = b.material AND a.material_unit_code = b.material_unit
WHERE ds = MAX_PT ('udi.ods_chain_scm_material_change_record_df')
AND change_type IN ('ADD_ORDER_GOODS','REDUCE_SALE') 
AND change_time                             
BETWEEN CONCAT(TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-2,'dd'),'yyyy-mm-dd'),' ','08:00:00') 
AND CONCAT(TO_CHAR(TO_DATE('${today}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
GROUP BY 
    shop_id,material_code,material_base_unit_code,TO_CHAR(change_time,'yyyymmdd')
    ,IF(change_type IN ('ADD_ORDER_GOODS'),'add','reduce')
)
,
date_type as (
    SELECT 
     '${today}' as order_date
     ,'${today-1}' as yes_date
     ,'${today-2}' as yyes_date
)
SELECT d.*,c.change_time,c.open_num_today,b.change_time,b.open_num_today
FROM 
date_type a
JOIN 
inv b
ON 
b.change_time = a.yes_date
JOIN 
inv c
ON 
a.yyes_date = c.change_time
JOIN 
inv d
ON 
a.order_date = d.change_time