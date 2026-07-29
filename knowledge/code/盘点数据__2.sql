--odps sql 
--********************************************************************--
--创建时间:2023-07-26 15:15:59
--创建者:李越-数据组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

-- SELECT
-- t1.shop_id,t1.inventory_date,t1.material_code,sorting_inventory,sum(change_amount) as change_amount
-- FROM
-- (
--     SELECT 
--     shop_id,inventory_date,material_code,sorting_inventory
--     FROM 
--     (SELECT 
--         shop_id,SUBSTR(REPLACE(inventory_date,'-',''),1,8) AS inventory_date,sorting_inventory,material_code
--         ,ROW_NUMBER() OVER (PARTITION BY SUBSTR(REPLACE(inventory_date,'-',''),1,8),shop_id,material_code ORDER BY inventory_date DESC) rn 
--     FROM 
--         udi.ods_chain_scm_inventory_count_details_df
--     WHERE 
--         ds = max_pt('udi.ods_chain_scm_inventory_count_details_df')
--     )
--     WHERE rn = 1   
-- ) t1
-- JOIN 
-- (
--     SELECT 
--         shop_id,SUBSTR(REPLACE(inventory_date,'-',''),1,8) AS inventory_date,material_code,change_amount
--     FROM 
--         udi.ods_chain_scm_inventory_count_details_df
--     WHERE 
--         ds = max_pt('udi.ods_chain_scm_inventory_count_details_df')
-- ) t2
-- ON  t1.shop_id=t2.shop_id and t1.inventory_date=t2.inventory_date and t1.material_code=t2.material_code
-- group by t1.shop_id,t1.inventory_date,t1.material_code,t1.sorting_inventory   


-- SELECT 
-- *
-- FROM 
-- alg_prd.ads_material_recommend_num_di
-- WHERE 
-- ds='20230721' 
-- limit 10;

SELECT 
    shopid,shopname,material_code,material_name,store_code,business_type
    ,orderdate,recommendnum,recommendunit,recommendunitcode,version,status,sourcecode AS source_code
    ,GET_JSON_OBJECT(calc_log,'$.tgt_inv.target_inventory') AS safe_inventory
    ,GET_JSON_OBJECT(calc_log,'$.tgt_inv.divides') AS divides
    ,GET_JSON_OBJECT(calc_log,'$.tgt_inv.safe_day') AS safe_day
    ,GET_JSON_OBJECT(calc_log,'$.fc_inv.trans_inventory_all') AS trans_inventory_all
    ,NVL(GET_JSON_OBJECT(calc_log, CONCAT("$.fc_inv.trans_inventory.", '${today}', ".unsigned_inventory")),0) AS trans_inventory_today
    ,GET_JSON_OBJECT(calc_log,'$.fc_inv.real_calc_sell') AS real_calc_sell
    ,GET_JSON_OBJECT(calc_log,'$.tgt_inv.forecast') AS forecast
    ,GET_JSON_OBJECT(calc_log,'$.real_inventory') AS real_inventory
    ,GET_JSON_OBJECT(calc_log,'$.receive') AS receive
FROM 
    alg_prd.ads_material_recommend_num_di 
WHERE
    ds = 'result'
limit 10;
