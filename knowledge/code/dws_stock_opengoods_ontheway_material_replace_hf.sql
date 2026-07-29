--odps sql 
--********************************************************************--
--创建时间:2025-06-09 15:53:40
--创建者:黄泽艺-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

set odps.sql.type.system.odps2 = true;

WITH trans_inventory_material AS 
    (SELECT 
        sap_code,
        short_name,
        customer_code,
        store_code,
        shopname,
        shopid,
        material_code,
        material_name,
        onthewaydate,
        onthewaynum,
        onthewayunitcode,
        onthewayunit,
        currentdate,
        version,
        etl_time,
        order_codes,
        ds,
        hh
    FROM 
        alg_prd.dws_stock_goods_ontheway_snapshot_hh_df
    WHERE 
        ds = '${today}'
    AND hh = (SELECT MAX(CAST(hh AS INT)) FROM alg_prd.dws_stock_goods_ontheway_snapshot_hh_df WHERE ds = '${today}')
    )
,data_base AS 
    (SELECT 
        a.store_code
        ,a.shopid
        ,a.shopname AS shopname
        ,a.material_code
        ,a.material_name
        ,a.onthewaydate
        ,NVL(a.onthewaynum,0) AS onthewaynum
        ,a.onthewayunit
        ,a.onthewayunitcode
        ,NVL(d.material_group_id,'X') AS material_group_id
        ,d.conversion_scale
    FROM 
        trans_inventory_material a 
    LEFT JOIN 
        (SELECT  material_group_id,material_code,material_name,sap_unit_code,sap_unit_name,CAST(conversion_scale AS DOUBLE ) AS conversion_scale
        FROM    alg_prd.src_jxc_scm_material_group_relation_df
        WHERE   ds = MAX_PT('alg_prd.src_jxc_scm_material_group_relation_df')
        AND     dr = 'N'
        ) d 
    ON  a.material_code = d.material_code
    )
,data_base_replace AS 
    (SELECT 
        store_code,shopid,material_group_id,onthewaydate
        ,MAX(shopname) AS shopname
        ,SUM(onthewaynum * conversion_scale) AS onthewaynum
    FROM 
        data_base
    WHERE material_group_id <> 'X'
    GROUP BY 
        store_code,shopid,material_group_id,onthewaydate
    )

INSERT OVERWRITE TABLE alg_prd.dws_stock_opengoods_ontheway_material_replace_hf PARTITION (ds = '${todayhh}')
SELECT 
    a.store_code,a.shopid,a.shopname,b.material_code,b.material_name,a.onthewaydate
    ,a.onthewaynum / b.conversion_scale AS onthewaynum
    ,b.sap_unit_name,b.sap_unit_code,a.material_group_id
FROM 
    data_base_replace a 
INNER JOIN
    (SELECT  material_group_id,material_code,material_name,sap_unit_code,sap_unit_name,CAST(conversion_scale AS DOUBLE ) AS conversion_scale
    FROM    alg_prd.src_jxc_scm_material_group_relation_df
    WHERE   ds = MAX_PT('alg_prd.src_jxc_scm_material_group_relation_df')
    AND     dr = 'N'
    ) b  
ON  a.material_group_id = b.material_group_id
UNION 
SELECT 
    store_code
    ,shopid
    ,shopname
    ,material_code
    ,material_name
    ,onthewaydate
    ,onthewaynum
    ,onthewayunit
    ,onthewayunitcode
    ,material_group_id

FROM 
    data_base
WHERE material_group_id = 'X'
;
---
-- CREATE TABLE IF NOT EXISTS alg_prd.dws_stock_opengoods_ontheway_material_replace_hf(
-- 	store_code STRING COMMENT '门店编码',
-- 	 shop_id STRING COMMENT 'pos门店id',
-- 	 shop_name STRING COMMENT '门店名称',
-- 	 material_code STRING COMMENT '物料编码',
-- 	 material_name STRING COMMENT '物料名称',
-- 	 onthewaydate DATETIME COMMENT '交货日期',
-- 	 onthewaynum DOUBLE COMMENT '实时在途数量(基本单位)',
-- 	 onthewayunit STRING COMMENT '基本单位名称',
-- 	 onthewayunitcode STRING COMMENT '基本单位code',
-- 	 material_group_id STRING COMMENT '物料集ID'
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='在途物料汇总表(处理替换物料)');