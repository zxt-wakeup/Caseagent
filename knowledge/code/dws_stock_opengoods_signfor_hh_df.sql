--odps sql 
--********************************************************************--
--创建时间:2023-01-10 18:23:32
--创建者:朱朋洋 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE TABLE alg_prd.dws_stock_opengoods_signfor_hh_df PARTITION (ds,hh)
SELECT 
    ''          -- sap门店编码
    ,b.store_name       -- 门店简称
    ,''    -- 客户编码
    ,b.store_code       -- 门店编码 
    ,b.store_name AS shopName   -- 门店名称
    ,a.shop_id AS shopId   -- pos门店id
    ,a.material_code AS material_code    -- 物料编码
    ,a.material_name                        -- 物料名称
    ,TO_DATE('${bizdate}','yyyymmdd') AS onthewaydate        -- 交货日期
    ,a.receive_qty as onTheWayNum  -- 在途数量
    ,a.material_base_unit_code AS onTheWayUnitCode  -- 在途物料基本单位编码
    ,a.material_base_unit_name AS onTheWayUnit            -- 在途物料基本单位名称
    ,GETDATE() AS currentDate               -- 当前时间
    ,to_char(GETDATE(),'yyyymmddhh') AS version     -- 数据版本
    ,GETDATE()
    ,c.parent_category_name
    ,${today} AS ds  
    ,a.receive_hour
FROM(SELECT  
        shop_id
        ,a.material_code
        ,a.material_name
        ,CAST(SUM((change_amount * unit_molecule) / unit_denominator) AS DOUBLE) AS receive_qty
        ,TO_CHAR(change_time,'hh') AS receive_hour
        ,b.material_base_unit_code,b.material_base_unit_name
    FROM    udi.src_chain_scm_material_change_record_hi a 
    LEFT JOIN 
    (SELECT 
        material_base_unit_code,material_base_unit_name,material_unit_code AS material_unit,material_code AS material,unit_denominator ,unit_molecule 
    FROM 
        alg_prd.dwd_jxc_scm_stock_material_unit_df
    WHERE ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
    ) b 
    ON a.material_code = b.material AND a.material_unit_code = b.material_unit
    WHERE   ds = MAX_PT("udi.src_chain_scm_material_change_record_hi") 
    AND change_type_name = '开货收货入库' 
    AND change_time >= TO_DATE(${today},'yyyymmdd')
    GROUP BY shop_id
        ,material_code
        ,material_name
        ,TO_CHAR(change_time,'hh')   
        ,b.material_base_unit_code,b.material_base_unit_name 
    ) a 
LEFT JOIN 
    (SELECT 
        pos_store_id    -- pos门店id
        ,store_code     -- 门店编码
        ,store_name     -- 门店名称
        ,sap_store_id   -- sap门店id
    FROM cmdm.dim_pub_store_basic 
    WHERE ds = MAX_PT('cmdm.dim_pub_store_basic ')
    ) b 
ON a.shop_id = b.pos_store_id
LEFT JOIN 
    (SELECT material_code,MAX(parent_category_name) AS parent_category_name
    FROM udi.ods_chain_scm_material_category_rel_df 
    WHERE ds = MAX_PT('udi.ods_chain_scm_material_category_rel_df')
    group by material_code
    ) c 
ON a.material_code = c.material_code
WHERE a.receive_hour < ${hour}
;