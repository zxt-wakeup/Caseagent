--odps sql 
--********************************************************************--
--create time:2025-10-13 13:39:16
--********************************************************************--
set odps.sql.type.system.odps2 = true;


--门店表
WITH store1 as (
    select store_code,store_name,pos_store_id,sap_store_id,customer_code as code,city_name,1 as flag,sale_status
    from argo_2.ads_algo_gyl_base_organization_day_df
    where ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
    -- AND sale_status = 0
)
--分类表
,category AS 
    (SELECT 
        material_code,category_name,parent_category_name,category_id,parent_category_id
    FROM 
        argo_2.src_jxc_scm_material_category_rel_df
    WHERE ds = MAX_PT ('argo_2.src_jxc_scm_material_category_rel_df')
    )
,relate_id AS 
    (SELECT 
        store_code,pos_store_id,relate_id,dish_code,bom_material_type,taste_relate_id
    FROM 
        (
        SELECT pos_store_id,
            store_code,
            bom_relate_id,
            dish_code
        FROM argo_2.dwd_bom_relate_view_df
        where ds = MAX_PT('argo_2.dwd_bom_relate_view_df')
    ) bom_relate
    INNER JOIN 
        (SELECT 
            bom_relate_id,taste_relate_id,bom_material_type,deduct_id,material_name,relate_id 
        FROM udi.src_ipms_pro_bom_material_df 
        WHERE dr = 'N' AND ds = MAX_PT ('udi.src_ipms_pro_bom_material_df') AND bom_material_type IN ('1','2')
        ) relate
    ON  bom_relate.bom_relate_id = relate.bom_relate_id
    --WHERE bom_relate.rn = 1
    )

--物料集关系
,bom_relate AS 
    （SELECT 
        bom_relate_id,materia_relate_id,material_code,material_name,standard_name,standard_relate_id
        ,stock_usage,stock_unit,stock_unit_code,dish_unicode
        ,priority
        ,DENSE_RANK() OVER(PARTITION BY dish_unicode,materia_relate_id ORDER BY CAST (priority AS INT) DESC) rn
    FROM 
        udi.src_aidish_pro_bom_stock_consume_df 
    WHERE 
        ds = MAX_PT ('udi.src_aidish_pro_bom_stock_consume_df') AND status = 'Y' AND dr ='N'
    ） 
--近1月物料开货记录
,order AS 
    (SELECT 
        a.customer_code,b.sap_product_code
        ,MAX(a.create_time) AS last_order_time
    FROM 
        (SELECT  
            order_code,customer_code,create_time 
        FROM udi.ods_supc_gyl_t_hi_order_hh_df 
        WHERE ds= MAX_PT ('udi.ods_supc_gyl_t_hi_order_hh_df')
        AND hh IN  (SELECT MAX(hh) FROM udi.ods_supc_gyl_t_hi_order_hh_df WHERE ds = MAX_PT ('udi.ods_supc_gyl_t_hi_order_hh_df'))
        and order_status <> 'cancel'
        ) a 
    INNER JOIN 
        (SELECT  
            order_code,sap_product_code  
        FROM  udi.ods_supc_gyl_t_hi_order_item_hh_df 
        WHERE ds= MAX_PT ('udi.ods_supc_gyl_t_hi_order_item_hh_df')
        AND hh IN  (SELECT MAX(hh) FROM udi.ods_supc_gyl_t_hi_order_item_hh_df WHERE ds = MAX_PT ('udi.ods_supc_gyl_t_hi_order_item_hh_df'))
        and item_status <> 'cancel'
        ) b 
    ON a.order_code = b.order_code
    GROUP BY 
        a.customer_code,b.sap_product_code
    )
--蜀海可开货
,customer_product AS 
    (SELECT 
        customer_code,sap_code FROM argo_2.ods_sealstock_gyl_t_customer_product_rel_hf AS a
        WHERE ds = MAX_PT ('argo_2.ods_sealstock_gyl_t_customer_product_rel_hf') 
        AND ((status = 1 AND tag!=2)OR (status = 0 AND business_type = 'ZS'))

        AND  EXISTS(
                        SELECT 1
                        FROM alg_prd.dwd_algo_material_price_df AS b
                        WHERE b.ds = MAX_PT('alg_prd.dwd_algo_material_price_df') 
                        AND a.customer_code = b.customer_id
                        AND a.source_code = b.product_id
                    )     
    GROUP BY 
        customer_code,sap_code
    ) 
--上架时间
,grounding_history AS 
    (SELECT shop_id,material_code,MAX(grounding_time) AS grounding_time 
    FROM alg_prd.src_sealstock_scm_material_grounding_history_hf WHERE ds = MAX_PT ('alg_prd.src_sealstock_scm_material_grounding_history_hf')
    GROUP BY 
        shop_id,material_code
    )
--智能开货名单
,recommend_material_list AS 
    (SELECT t1.pos_store_id,t2.store_code,t1.material_code,1 AS recommend_flag
FROM( SELECT pos_store_id,material_code,1 AS recommend_flag
        FROM argo_2.dwd_jxc_store_material_base_df
        where ds=MAX_PT('argo_2.dwd_jxc_store_material_base_df')
        GROUP BY pos_store_id,material_code
    ) t1
JOIN
    (SELECT pos_store_id,store_code
        FROM argo_2.ads_algo_gyl_base_organization_day_df
        where ds=MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
           ) t2
ON t1.pos_store_id = t2.pos_store_id
)

INSERT OVERWRITE TABLE argo_2.dwd_material_relate_priority_df PARTITION (ds = '${today}')
--锅底数据
SELECT 
    UUID()
    ,c.pos_store_id
    ,c.store_code 
    ,c.sap_store_id
    ,c.store_name
    ,a.dish_code
    ,b.bom_relate_id
    ,a.bom_material_type
    ,b.materia_relate_id
    ,b.material_code
    ,b.material_name
    ,b.dish_unicode
    ,b.priority 
    ,d.last_order_time
    ,CAST (e.grounding_time AS DATETIME )
    ,ROW_NUMBER() OVER (PARTITION BY c.pos_store_id,b.dish_unicode,b.materia_relate_id ORDER BY NVL(f.recommend_flag,0) DESC,b.priority DESC, NVL(d.last_order_time,'1900-01-01 00:00:00') DESC,NVL(e.grounding_time,'1900-01-01 00:00:00') DESC,b.material_code DESC) rn 
    ,taste_relate_id
    ,cp1.sap_code AS sap_code_new
    ,f.recommend_flag AS recommend_flag_new
FROM
    relate_id a 
INNER JOIN 
    bom_relate b  
ON  a.relate_id = b.materia_relate_id
AND b.rn = 1
INNER JOIN 
    category ca1 
ON  b.material_code = ca1.material_code AND ca1.parent_category_name = '火锅底料'
INNER JOIN 
    store1 c  
ON  a.pos_store_id = c.pos_store_id
INNER JOIN 
    customer_product cp1
ON  c.code = cp1.customer_code
AND b.material_code = cp1.sap_code
LEFT JOIN 
    order d
ON  c.code = d.customer_code
AND b.material_code = d.sap_product_code
LEFT JOIN 
    grounding_history e 
ON  c.pos_store_id = e.shop_id
AND b.material_code = e.material_code
LEFT JOIN 
    recommend_material_list f 
ON  a.pos_store_id = f.pos_store_id
AND b.material_code = f.material_code
-- WHERE c.store_name = '西安三十八店'
-- AND b.dish_unicode = '86563'
UNION ALL 
--非锅底数据
SELECT 
    UUID()
    ,c.pos_store_id
    ,c.store_code 
    ,c.sap_store_id
    ,c.store_name
    ,a.dish_code
    ,b.bom_relate_id
    ,a.bom_material_type
    ,b.materia_relate_id
    ,b.material_code
    ,b.material_name
    ,b.dish_unicode
    ,b.priority 
    ,d.last_order_time
    ,CAST (e.grounding_time AS DATETIME )
    ,ROW_NUMBER() OVER (PARTITION BY c.pos_store_id,b.dish_unicode,b.materia_relate_id ORDER BY IF(cp1.sap_code IS NULL,0,1) DESC,NVL(f.recommend_flag,0) DESC,b.priority DESC, NVL(d.last_order_time,'1900-01-01 00:00:00') DESC,NVL(e.grounding_time,'1900-01-01 00:00:00') DESC,b.material_code DESC) rn 
    ,taste_relate_id
    ,cp1.sap_code AS sap_code_new
    ,f.recommend_flag AS recommend_flag_new
FROM
    relate_id a 
INNER JOIN 
    bom_relate b  
ON  a.relate_id = b.materia_relate_id
INNER JOIN 
    category ca1 
ON  b.material_code = ca1.material_code AND NVL(ca1.parent_category_name,'X') <> '火锅底料'
INNER JOIN 
    store1 c  
ON  a.pos_store_id = c.pos_store_id
LEFT JOIN 
    customer_product cp1
ON  c.code = cp1.customer_code
AND b.material_code = cp1.sap_code
LEFT JOIN 
    order d
ON  c.code = d.customer_code
AND b.material_code = d.sap_product_code
LEFT JOIN 
    grounding_history e 
ON  c.pos_store_id = e.shop_id
AND b.material_code = e.material_code
LEFT JOIN 
    recommend_material_list f 
ON  a.pos_store_id = f.pos_store_id
AND b.material_code = f.material_code
-- WHERE c.store_name = '北京一百零三店'
-- AND b.dish_unicode = '1000610'
;


INSERT OVERWRITE TABLE argo_2_dev.dwd_material_relate_priority_df PARTITION (ds = '${todayhh}')
SELECT
  id,
  pos_store_id,
  store_code,
  sap_store_id,
  store_name,
  dish_code,
  bom_relate_id,
  bom_material_type,
  materia_relate_id,
  material_code,
  material_name,
  dish_unicode,
  priority,
  last_order_time,
  grounding_time,
  rn,
  dwd_material_relate_priority_df
  ,sap_code_new
  ,recommend_flag_new
 FROM argo_2.dwd_material_relate_priority_df
 WHERE ds = '${today}'
;



-- CREATE TABLE IF NOT EXISTS argo_2_dev.dwd_material_relate_priority_df(
-- 	id STRING COMMENT '主键',
-- 	 pos_store_id STRING,
-- 	 store_code STRING,
-- 	 sap_store_id STRING,
-- 	 store_name STRING COMMENT '门店名称',
-- 	 dish_code STRING COMMENT '菜品code',
-- 	 bom_relate_id STRING COMMENT 'bom主表关系id',
-- 	 bom_material_type STRING COMMENT '1:非口味，2:口味',
-- 	 materia_relate_id STRING COMMENT '物料集关系id',
-- 	 material_code STRING COMMENT '物料编码',
-- 	 material_name STRING COMMENT '物料名称',
-- 	 dish_unicode STRING COMMENT '菜品短编码',
-- 	 priority STRING COMMENT '物料集扣减优先级',
-- 	 last_order_time DATETIME COMMENT '最后一次下单时间',
-- 	 grounding_time DATETIME COMMENT '上架时间',
-- 	 rn STRING COMMENT '物料订货优先级',
-- 	 dwd_material_relate_priority_df STRING COMMENT '口味id',
-- 	 sap_code_new STRING COMMENT '蜀海是否可开货',
-- 	 recommend_flag_new STRING COMMENT '是否配置可智能开货'
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('comment'='物料订货优先级');