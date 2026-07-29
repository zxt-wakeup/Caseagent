--@exclude_input=argo_2.dwd_stock_opengoods_signfor_hi
--odps sql 
--********************************************************************--
--create time:2025-10-17 09:58:39
--********************************************************************--
-- create table if not EXISTS argo_2.dwd_stock_opengoods_ontheway_material_replace_hf(
--     store_code STRING COMMENT '门店编码',
-- 	shop_id STRING COMMENT 'pos门店id',
-- 	shop_name STRING COMMENT '门店名称',
-- 	material_code STRING COMMENT '物料编码',
-- 	material_name STRING COMMENT '物料名称',
-- 	onthewaydate DATETIME COMMENT '交货日期',
-- 	onthewaynum DOUBLE COMMENT '实时在途数量(基本单位)',
-- 	onthewaynum_signfor DOUBLE COMMENT '快照库存后签收数量(基本单位)',
-- 	onthewayunit STRING COMMENT '基本单位名称',
-- 	onthewayunitcode STRING COMMENT '基本单位code',
-- 	material_group_id STRING COMMENT '物料集ID'
-- )
-- comment '在途物料汇总表(处理替换物料)'
-- PARTITIONED BY
-- (
--   ds string comment '日期'
-- );



WITH trans_inventory_material AS (
	SELECT 
        store_code,shopid,material_code,onthewaydate
    FROM argo_2.dwd_stock_goods_ontheway_snapshot_hf
    WHERE 
        ds = '${today}'
    AND hh = (SELECT MAX(CAST(hh AS INT)) FROM argo_2.dwd_stock_goods_ontheway_snapshot_hf WHERE ds = '${today}')
    GROUP BY store_code,shopid,material_code,onthewaydate
    UNION ALL 
    SELECT 
        store_code,shopid,material_code,onthewaydate
    FROM argo_2.dwd_stock_opengoods_signfor_hi
    WHERE ds = '${today}'
    	AND hh = (select MAX(hh) from argo_2.dwd_stock_opengoods_signfor_hi where ds = '${today}') --CAST(hh AS int) >= 8
    GROUP BY 
        store_code,shopid,material_code,onthewaydate
),
data_base AS (
	SELECT 
        a.store_code
        ,a.shopid
        ,NVL(b.shopname,c.shopname) AS shopname
        ,a.material_code
        ,NVL(b.material_name,c.material_name) AS material_name
        ,a.onthewaydate
        ,NVL(b.onthewaynum,0) AS onthewaynum
        ,NVL(c.onthewaynum,0) AS onthewaynum_signfor
        ,NVL(b.onthewayunit,c.onthewayunit) AS onthewayunit
        ,NVL(b.onthewayunitcode,c.onthewayunitcode) AS onthewayunitcode
        ,NVL(d.material_group_id,'X') AS material_group_id
        ,d.conversion_scale
    FROM trans_inventory_material a 
    LEFT JOIN (
		SELECT 
            store_code,shopname,shopid,material_code,material_name,onthewaydate,onthewaynum,onthewayunitcode,onthewayunit
        FROM argo_2.dwd_stock_goods_ontheway_snapshot_hf
        WHERE ds = '${today}'
        	AND hh = (SELECT MAX(CAST(hh AS INT)) FROM argo_2.dwd_stock_goods_ontheway_snapshot_hf WHERE ds = '${today}')
    ) b  
    ON  a.shopid = b.shopid AND a.material_code = b.material_code AND a.onthewaydate = b.onthewaydate
    LEFT JOIN (
		SELECT 
            shopid,material_code,onthewaydate
            ,MAX(shopname) AS shopname,MAX(material_name) AS material_name
            ,SUM(onthewaynum) AS onthewaynum,MAX(onthewayunitcode) AS onthewayunitcode,MAX(onthewayunit) AS onthewayunit
        FROM argo_2.dwd_stock_opengoods_signfor_hi
        WHERE ds = '${today}'
        	AND hh = (select MAX(hh) from argo_2.dwd_stock_opengoods_signfor_hi where ds = '${today}') --CAST(hh AS int) >= 8
        GROUP BY shopid,material_code,onthewaydate
    ) c
    ON  a.shopid = c.shopid AND a.material_code = c.material_code AND a.onthewaydate = c.onthewaydate
    LEFT JOIN (
		SELECT  material_group_id,material_code,material_name,sap_unit_code,sap_unit_name,
			CAST(conversion_scale AS DOUBLE ) AS conversion_scale
        FROM argo_2.src_jxc_scm_material_group_relation_df
        WHERE ds = MAX_PT('argo_2.src_jxc_scm_material_group_relation_df')
        	AND dr = 'N'
    ) d 
    ON  a.material_code = d.material_code
),
data_base_replace AS (
	SELECT 
        store_code,shopid,material_group_id,onthewaydate
        ,MAX(shopname) AS shopname
        ,SUM(onthewaynum * conversion_scale) AS onthewaynum
        ,SUM(onthewaynum_signfor * conversion_scale) AS onthewaynum_signfor
    FROM data_base
    WHERE material_group_id <> 'X'
    GROUP BY 
        store_code,shopid,material_group_id,onthewaydate
)

INSERT OVERWRITE TABLE argo_2.dwd_stock_opengoods_ontheway_material_replace_hf PARTITION (ds = '${todayhh}')
SELECT 
    a.store_code,a.shopid,a.shopname,b.material_code,b.material_name,a.onthewaydate
    ,a.onthewaynum / b.conversion_scale AS onthewaynum
    ,a.onthewaynum_signfor / b.conversion_scale AS onthewaynum_signfor
    ,b.sap_unit_name
	,b.sap_unit_code
	,a.material_group_id
FROM data_base_replace a 
INNER JOIN (
	SELECT  material_group_id,material_code,material_name,sap_unit_code,sap_unit_name,
		CAST(conversion_scale AS DOUBLE ) AS conversion_scale
    FROM    argo_2.src_jxc_scm_material_group_relation_df
    WHERE   ds = MAX_PT('argo_2.src_jxc_scm_material_group_relation_df')
    AND     dr = 'N'
) b  
ON a.material_group_id = b.material_group_id
UNION 
SELECT 
    store_code
    ,shopid
    ,shopname
    ,material_code
    ,material_name
    ,onthewaydate
    ,onthewaynum
    ,onthewaynum_signfor
    ,onthewayunit
    ,onthewayunitcode
    ,material_group_id
FROM data_base
WHERE material_group_id = 'X'
;