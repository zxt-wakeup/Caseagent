--@exclude_input=udi.ods_chain_scm_material_category_rel_df
--@exclude_input=argo_2.dwd_jxc_scm_material_unit_base_df
--odps sql 
--********************************************************************--
--create time:2025-10-17 11:15:50
--********************************************************************--

create table if not EXISTS argo_2.dwd_stock_opengoods_signfor_hi(
    sap_code STRING COMMENT 'sap门店编码',
	 short_name STRING COMMENT '门店简称',
	 customer_code STRING COMMENT '客户编码',
	 store_code STRING COMMENT '门店编码',
	 shopname STRING COMMENT '门店名称',
	 shopid STRING COMMENT 'pos门店id',
	 material_code STRING COMMENT 'SAP 商品编码',
	 material_name STRING COMMENT '物料名称',
	 onthewaydate DATETIME COMMENT '交货日期',
	 onthewaynum DOUBLE COMMENT '实发数量(基本单位)',
	 onthewayunitcode STRING COMMENT '基本单位code',
	 onthewayunit STRING COMMENT '基本单位名称',
	 currentdate DATETIME COMMENT '当前时间',
	 `version` STRING COMMENT '版本号',
	 etl_time DATETIME COMMENT '数据时间',
	 parent_category_name STRING COMMENT '分类'
)
COMMENT '每天8点后签收物料汇总表'
PARTITIONED BY (
    ds STRING,
	hh STRING
) ;

INSERT OVERWRITE TABLE argo_2.dwd_stock_opengoods_signfor_hi PARTITION (ds,hh)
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
FROM(
    SELECT  
        shop_id
        ,a.material_code
        ,a.material_name
        ,CAST(SUM((change_amount * unit_molecule) / unit_denominator) AS DOUBLE) AS receive_qty
        ,TO_CHAR(change_time,'hh') AS receive_hour
        ,b.material_base_unit_code,b.material_base_unit_name
    FROM (
        select *
        from udi.src_chain_scm_material_change_record_hi
        WHERE ds = MAX_PT("udi.src_chain_scm_material_change_record_hi") 
            AND change_type_name = '开货收货入库' 
            AND change_time >= TO_DATE(${today},'yyyymmdd')
    ) a 
    LEFT JOIN (
        SELECT 
            material_base_unit_code,material_base_unit_name,material_unit_code AS material_unit,
            material_code AS material,unit_denominator ,unit_molecule 
        FROM argo_2.dwd_jxc_scm_material_unit_base_df
        WHERE ds = MAX_PT('argo_2.dwd_jxc_scm_material_unit_base_df')
    ) b 
    ON a.material_code = b.material AND a.material_unit_code = b.material_unit
    GROUP BY shop_id
        ,material_code
        ,material_name
        ,TO_CHAR(change_time,'hh')   
        ,b.material_base_unit_code,b.material_base_unit_name 
) a 
LEFT JOIN (
    SELECT 
        pos_store_id    -- pos门店id
        ,store_code     -- 门店编码
        ,store_name     -- 门店名称
        ,sap_store_id   -- sap门店id
    FROM argo_2.ads_algo_gyl_base_organization_day_df 
    WHERE ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
    ) b 
ON a.shop_id = b.pos_store_id
LEFT JOIN (
    SELECT 
        material_code,MAX(parent_category_name) AS parent_category_name
    FROM udi.ods_chain_scm_material_category_rel_df 
    WHERE ds = MAX_PT('udi.ods_chain_scm_material_category_rel_df')
    group by material_code
) c 
ON a.material_code = c.material_code
WHERE a.receive_hour < ${hour}
;