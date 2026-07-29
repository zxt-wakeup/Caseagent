--odps sql 
--********************************************************************--
--创建时间:2023-05-30 19:23:10
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

SELECT *
FROM udi.ods_chain_scm_inventory_df
WHERE ds = 20230529
  AND shop_name = '渭南三店'
  AND material_code = '4000392'
;


   SELECT werks AS sap_store_code
            ,replace(matnr,'00000000000','') AS material_code
            ,labst
    FROM udi.src_caiwu_mard_df 
    WHERE ds = '${bizdate}'
        AND mandt = '800'
        AND labst != 0
        AND replace(matnr,'00000000000','') = '4000392'
        ;







SELECT t_inventory.material_code AS MATNR -- 物料编码
        ,conn.store_name
        ,(CASE 
            WHEN t_inventory.surplus_available_stock > t_limit2.labst THEN t_limit2.labst
            ELSE t_inventory.surplus_available_stock
         END) AS MENGE_PD -- 库存值
        ,t_inventory.material_unit_code AS MSEHI1 -- 单位code
        ,'${bizdate}' AS pdate -- 盘点日期
        ,t_limit2.labst
        ,GETDATE()
FROM(
    -- 盘点快照
    SELECT shop_id,material_code
            ,(CASE 
                WHEN surplus_available_stock < 0 THEN 0 
                ELSE surplus_available_stock
             END) AS surplus_available_stock -- 剩余可用库存
            ,material_unit_code -- 单位编码
    FROM udi.src_chain_scm_inventory_df 
    WHERE ds = '${bizdate}'
)t_inventory
LEFT OUTER JOIN(
    SELECT sap_store_id AS sap_store_code,pos_store_id,store_name
    FROM cmdm.dim_pub_store_basic_lite 
    WHERE ds = MAX_PT('cmdm.dim_pub_store_basic_lite')
)conn
ON t_inventory.shop_id = conn.pos_store_id
LEFT OUTER JOIN(
    SELECT werks AS sap_store_code
            ,replace(matnr,'00000000000','') AS material_code
            ,labst
    FROM udi.src_caiwu_mard_df 
    WHERE ds = '${bizdate}'
        AND mandt = '800'
        AND labst != 0
)t_limit2
ON conn.sap_store_code = t_limit2.sap_store_code 
    AND t_inventory.material_code = t_limit2.material_code
WHERE conn.store_name IN ('渭南三店')
;