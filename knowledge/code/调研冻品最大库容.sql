--odps sql 
--********************************************************************--
--创建时间:2023-03-17 16:59:54
--创建者:刘杰 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
WITH TABLE1 AS (
SELECT 
        shop_id
        ,shop_name
        ,material_code
        ,material_name
        ,material_unit_code
        ,material_unit
        ,MAX(surplus_available_stock) surplus_available_stock       
    FROM udi.ods_chain_scm_material_change_record_df
    WHERE ds = MAX_PT ("udi.ods_chain_scm_material_change_record_df")
    AND change_time 
    BETWEEN CONCAT(TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-4,'dd'),'yyyy-mm-dd'),' ','08:00:00')
    AND CONCAT(TO_CHAR(TO_DATE('${bizdate}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00') 
    AND shop_name IN ('上海三十四店','上海四十九店')
    AND material_code IN ('4027151'
,'4019021'
,'4019983'
,'4027829'
,'4032226'
,'4020651'
,'4228957'
,'4028514'
,'4019265'
,'4029141'
,'4027854'
,'4028836'
,'4027411'
,'4028356'
,'4027070'
,'4032563'
,'4026928'
,'4021680'
,'4020832'
,'4028667'
,'4032226'
,'4020651'
,'4228957'
,'4028514'
,'4029141'
,'4027854'
,'4028836'
,'4027411'
,'4028356'
,'4020178'
,'4026928'
,'4021680'
,'4020832')
    GROUP BY 
        shop_id
        ,shop_name
        ,material_code
        ,material_name
        ,material_unit_code
        ,material_unit
)
,table2 AS 
(SELECT 
    shopid,material_code,calc_log 
    ,GET_JSON_OBJECT(calc_log,'$.tgt_inv.target_inventory') target_inventory
    ,GET_JSON_OBJECT(calc_log,'$.fc_inv.inventory') inventory

FROM 
alg_prd.ads_material_recommend_num_di
WHERE ds = 'result')
SELECT 
    a.*,b.target_inventory,b.inventory
FROM 
    table1 a 
LEFT JOIN 
    table2 b     
ON a.shop_id = b.shopid
AND a.material_code = b.material_code

;



SELECT 
        shop_id
        ,shop_name
        ,material_code
        ,material_name
        ,material_unit_code
        ,material_unit
        ,change_time
        ,change_amount
        ,change_type_name
        ,surplus_available_stock       
    FROM udi.ods_chain_scm_material_change_record_df
    WHERE ds = MAX_PT ("udi.ods_chain_scm_material_change_record_df")
    AND change_time 
    BETWEEN CONCAT(TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-7,'dd'),'yyyy-mm-dd'),' ','08:00:00')
    AND CONCAT(TO_CHAR(TO_DATE('${bizdate}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00') 
    AND shop_name IN ('上海三十四店')
    AND material_code IN ('4019265')
