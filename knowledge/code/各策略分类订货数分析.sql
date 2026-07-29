--odps sql 
--********************************************************************--
--创建时间:2024-08-21 17:17:38
--创建者:刘杰 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--统计每个订货分支下店品日的订货结果表现好坏
WITH table1 AS 
    (SELECT 
        store_code,shopname,material_code,material_name,GET_JSON_OBJECT(calc_log,'$.route_categories') AS route_categories,ds
    FROM 
        alg_prd.ads_material_recommend_num_di
    WHERE ds >= '20240811' AND ds <= '20240817' AND SUBSTR(version,9,2) = 13 
    AND status IN (0,3)
    )
,material_group AS 
    (SELECT
            material_code,material_group_id,CAST(conversion_scale AS DOUBLE ) AS conversion_scale
        FROM alg_prd.src_jxc_scm_material_group_relation_df
        WHERE ds = MAX_PT ('alg_prd.src_jxc_scm_material_group_relation_df')
        AND dr = 'N'
        )
--门店实际数据，替换物料集维度
,table2 AS  
    (SELECT 
        store_code,NVL(material_group_id,a.material_code) AS one_id,ds,order_data
        ,SUM(IF(NVL(inventory,0)<0,0,NVL(inventory,0)) * NVL(conversion_scale,1)) AS inventory
        ,SUM(NVL(reduce_sale_out,0) * NVL(conversion_scale,1)) AS reduce_sale_out
        ,SUM(NVL(order_date_recommend,0) * NVL(conversion_scale,1)) AS order_date_recommend
        ,SUM(NVL(order_date_real_order,0) * NVL(conversion_scale,1)) AS order_date_real_order
    FROM alg_prd.ads_seal_stock_all_index_di a 
    LEFT JOIN 
        material_group b 
    ON  a.material_code = b.material_code
    WHERE ds >= '20240811'
    GROUP BY 
        store_code,NVL(material_group_id,a.material_code),ds,order_data
    )
SELECT 
    1
FROM 
    table1 a 
LEFT JOIN
    material_group b  
ON  a.material_code = b.material_code
;
