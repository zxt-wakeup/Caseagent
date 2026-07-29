--odps sql 
--********************************************************************--
--创建时间:2025-02-19 16:35:10
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--金华三店，下面两个物料爆出了多款物料。我看了一下，菜品配置的是全的，堂食外卖都是全的。开货配置，算法配置也没有重复。正常来说就应该只推一个品。可以看一下都是什么菜品出的推荐。。。另外有一点。门店这两个物料确实是同时在开
--4052024	红甸山药
--4052025	红甸山药（去皮）
SELECT *
FROM alg_prd.dwd_forecast_dish_sale_data_di
WHERE ds = '${bizdate}'
  AND material_code IN ('4052024','4052025')
  AND store_code IN ('121272')
;

SELECT *
FROM cmdm.dim_itm_dish 
WHERE ds = 20250216
  AND dish_code IN ('90004558','90004559','90004390')
  AND store_code IN ('106727','118371','111334')


 SELECT *
 FROM alg_prd.ads_algo_material_recommend_check_df
 WHERE ds = 2025021911
   AND store_name = '金华三店'

--4018759	豆花（银祥，375G/盒）
--德化一店，这个豆花怎么给的是异常-替换物料其他物料开货？这个也没有别的可用物料啊

 SELECT *
 FROM alg_prd.ads_algo_material_recommend_check_df
 WHERE ds = 2025021911
   AND store_name = '德化一店'

SELECT *
FROM alg_prd.dwd_forecast_dish_sale_data_di
WHERE ds = '${bizdate}'
  AND material_code IN ('4018759')
  AND store_code IN ('123614')
;

--优先级表
SELECT *
FROM alg_prd_dev.dwd_material_relate_priority_df
WHERE ds = 2025021910
  AND material_code IN ('4018759')
  AND store_code IN ('123614')

SELECT *
FROM alg_prd.ads_material_recommend_num_di
WHERE ds=20250219
  AND material_code IN ('4018759')
  AND store_code IN ('123614')
;

SELECT *
FROM cmdm.dim_pub_store_basic 
WHERE ds = 20250218

---------------上午版本
WITH store AS 
    (SELECT 
        store_code,store_name,pos_store_id,sap_store_id,code AS customer_code,city_name
    FROM 
        cmdm.dim_pub_store_basic a 
    LEFT JOIN 
        (SELECT code,sap_code
        FROM udi.ods_supc_gyl_t_base_organization_hh_df 
        WHERE  ds = '20250219' 
        AND hh = (SELECT MAX(CAST(hh AS int)) FROM udi.ods_supc_gyl_t_base_organization_hh_df WHERE ds = '20250219') 
        ) b 
    ON a.sap_store_id = sap_code
    WHERE 
        ds = MAX_PT('cmdm.dim_pub_store_basic')
    )
,customer_product AS 
    (SELECT 
        customer_code,sap_code FROM alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf 
        WHERE ds = MAX_PT ('alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf') 
        AND ((status = 1 AND tag!=2)OR (status = 0 AND business_type = 'ZS'))
    GROUP BY 
        customer_code,sap_code
    ) 
SELECT *
            FROM alg_prd.ads_alg_materia_relate_di AS a
                INNER JOIN 
                    store c  
                ON  a.shopid = c.pos_store_id
                INNER JOIN 
                    customer_product cp1
                ON  c.customer_code = cp1.customer_code
                AND a.material_code = cp1.sap_code
            WHERE ds = 2025021910
        AND a.shopid IN ('4DB9A73E67A7D4D8000163E32A492043')    
        AND a.materia_relate_id IN ('67CEFD52105CC44C00000000119CE000','67C9ACBCC9D6D94D0000000001FD7000')        
        

SELECT *
            FROM alg_prd.ads_alg_materia_relate_di AS a
            WHERE ds = 2025021910
        AND a.shopid IN ('4DB9A73E67A7D4D8000163E32A492043')    
        AND a.material_code IN ('4018759')    



--,thd AS (
        SELECT a.shopid,a.material_code
        FROM alg_prd.ads_alg_materia_relate_di AS a
        JOIN (SELECT shopid,materia_relate_id
            FROM alg_prd.ads_alg_materia_relate_di AS a
                INNER JOIN 
                    store c  
                ON  a.shopid = c.pos_store_id
                INNER JOIN 
                    customer_product cp1
                ON  c.customer_code = cp1.customer_code
                AND a.material_code = cp1.sap_code
            WHERE ds = 2025021910
            
            GROUP BY shopid,materia_relate_id HAVING COUNT(1) = 1) AS b
        ON a.materia_relate_id = b.materia_relate_id
        AND a.shopid = b.shopid
        WHERE a.ds = 2025021910
        AND a.material_code IN ('4018759')
        AND a.shopid IN ('4DB9A73E67A7D4D8000163E32A492043')
        GROUP BY a.shopid,a.material_code
        )

 SELECT a.shopid,shopname,a.material_code,a.material_name,a.store_code,
        thd.material_code,CASE WHEN status IN ('0','3') THEN '正常'
            WHEN NOT EXISTS(
                 SELECT 1
                 FROM (
                     SELECT store.store_code,ll.product_id
                        FROM alg_prd.dwd_algo_material_price_df AS ll
                        JOIN store 
                          ON ll.customer_id = store.customer_code
                        WHERE ll.ds = MAX_PT('alg_prd.dwd_algo_material_price_df')
                    ) AS ll
                 WHERE ll.store_code = a.store_code
                   AND ll.product_id = a.sourcecode
                ) 
                THEN '物料无价格信息'
            WHEN sourcecode IS NULL OR sourcecode = '' THEN '蜀海不可开货'
            WHEN GET_JSON_OBJECT(calc_log,'$.tgt_inv.is_not_order_day') = 'true' THEN '配置今日不开货'
            WHEN GET_JSON_OBJECT(calc_log,'$.tgt_inv.status') = 1 AND GET_JSON_OBJECT(calc_log,'$.material_status') = 0 THEN '菜品未售卖'
            WHEN GET_JSON_OBJECT(calc_log,'$.tgt_inv.status') = 1 AND GET_JSON_OBJECT(calc_log,'$.material_status') = -1 THEN '缺失BOM数据'
            WHEN thd.material_code IS NULL THEN '替换物料的其他物料开货'
            ELSE '其他'
        END AS data_status
      FROM 
        alg_prd.ads_material_recommend_num_di AS a
        LEFT JOIN thd
          ON a.shopid = thd.shopid
         AND a.material_code = thd.material_code
    WHERE
        a.ds = 'result'
  AND a.material_code IN ('4018759')
  AND a.store_code IN ('123614')
  ;
---------------下午版本
WITH store AS 
    (SELECT 
        store_code,store_name,pos_store_id,sap_store_id,code AS customer_code,city_name
    FROM 
        cmdm.dim_pub_store_basic a 
    LEFT JOIN 
        (SELECT code,sap_code
        FROM udi.ods_supc_gyl_t_base_organization_hh_df 
        WHERE  ds = '20250219' 
        AND hh = (SELECT MAX(CAST(hh AS int)) FROM udi.ods_supc_gyl_t_base_organization_hh_df WHERE ds = '20250219') 
        ) b 
    ON a.sap_store_id = sap_code
    WHERE 
        ds = MAX_PT('cmdm.dim_pub_store_basic')
    )
,customer_product AS 
    (SELECT 
        customer_code,sap_code FROM alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf 
        WHERE ds = MAX_PT ('alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf') 
        AND ((status = 1 AND tag!=2)OR (status = 0 AND business_type = 'ZS'))
    GROUP BY 
        customer_code,sap_code
    ) 
--,thd AS (
        SELECT a.shopid,a.material_code
        FROM alg_prd.ads_alg_materia_relate_di AS a
        JOIN (SELECT shopid,materia_relate_id
            FROM alg_prd.ads_alg_materia_relate_di AS a
                INNER JOIN 
                    store c  
                ON  a.shopid = c.pos_store_id
                INNER JOIN 
                    customer_product cp1
                ON  c.customer_code = cp1.customer_code
                AND a.material_code = cp1.sap_code
            WHERE ds = 2025021914
            
            GROUP BY shopid,materia_relate_id HAVING COUNT(1) = 1) AS b
        ON a.materia_relate_id = b.materia_relate_id
        AND a.shopid = b.shopid
        WHERE a.ds = 2025021914
        --AND a.material_code IN ('4018759')
        AND a.shopid IN ('4DB9A73E67A7D4D8000163E32A492043')
        GROUP BY a.shopid,a.material_code
        
        )

 SELECT a.shopid,shopname,a.material_code,a.material_name,a.store_code,
        thd.material_code,CASE WHEN status IN ('0','3') THEN '正常'
            WHEN NOT EXISTS(
                 SELECT 1
                 FROM (
                     SELECT store.store_code,ll.product_id
                        FROM alg_prd.dwd_algo_material_price_df AS ll
                        JOIN store 
                          ON ll.customer_id = store.customer_code
                        WHERE ll.ds = MAX_PT('alg_prd.dwd_algo_material_price_df')
                    ) AS ll
                 WHERE ll.store_code = a.store_code
                   AND ll.product_id = a.sourcecode
                ) 
                THEN '物料无价格信息'
            WHEN sourcecode IS NULL OR sourcecode = '' THEN '蜀海不可开货'
            WHEN GET_JSON_OBJECT(calc_log,'$.tgt_inv.is_not_order_day') = 'true' THEN '配置今日不开货'
            WHEN GET_JSON_OBJECT(calc_log,'$.tgt_inv.status') = 1 AND GET_JSON_OBJECT(calc_log,'$.material_status') = 0 THEN '菜品未售卖'
            WHEN GET_JSON_OBJECT(calc_log,'$.tgt_inv.status') = 1 AND GET_JSON_OBJECT(calc_log,'$.material_status') = -1 THEN '缺失BOM数据'
            WHEN thd.material_code IS NULL THEN '替换物料的其他物料开货'
            ELSE '其他'
        END AS data_status
      FROM 
        alg_prd.ads_material_recommend_num_di AS a
        LEFT JOIN thd
          ON a.shopid = thd.shopid
         AND a.material_code = thd.material_code
    WHERE
        a.ds = 'result'
  AND a.material_code IN ('4018759')
  AND a.store_code IN ('123614')
  ;


SELECT *
FROM cmdm.dim_pub_store_basic 
WHERE ds = 20250218