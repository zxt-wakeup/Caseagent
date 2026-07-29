--odps sql 
--********************************************************************--
--创建时间:2024-08-20 10:20:44
--创建者:刘杰 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH material_group AS 
    (SELECT
            material_code,material_group_id,CAST(conversion_scale AS DOUBLE ) AS conversion_scale
        FROM alg_prd.src_jxc_scm_material_group_relation_df
        WHERE ds = MAX_PT ('alg_prd.src_jxc_scm_material_group_relation_df')
        AND dr = 'N'
        )
,table1 AS 
    (SELECT 
        store_code,NVL(material_group_id,a.material_code) AS one_id,ds,IF(c.holiday_flag > 0,'非工作日','工作日') AS is_weekend
        ,SUM(IF(NVL(inventory,0)<0,0,NVL(inventory,0)) * NVL(conversion_scale,1)) AS inventory
        ,SUM(NVL(reduce_sale_out,0) * NVL(conversion_scale,1)) AS reduce_sale_out
        ,SUM(NVL(order_date_recommend,0) * NVL(conversion_scale,1)) AS order_date_recommend
        ,SUM(NVL(order_date_real_order,0) * NVL(conversion_scale,1)) AS order_date_real_order
        ,IF(SUM(IF(NVL(inventory,0)<0,0,NVL(inventory,0)) * NVL(conversion_scale,1)) > SUM(NVL(reduce_sale_out,0) * NVL(conversion_scale,1)),0,1) AS is_sale_out
        ,IF((SUM(IF(NVL(inventory,0)<0,0,NVL(inventory,0)) * NVL(conversion_scale,1)) + (SUM(NVL(order_date_recommend,0) * NVL(conversion_scale,1)) - SUM(NVL(order_date_real_order,0) * NVL(conversion_scale,1)))) > SUM(NVL(reduce_sale_out,0) * NVL(conversion_scale,1)),0,1) AS is_recommend_sale_out
        ,SUM(IF(NVL(inventory,0)<0,0,NVL(inventory,0)) * NVL(conversion_scale,1)) + (SUM(NVL(order_date_recommend,0) * NVL(conversion_scale,1)) - SUM(NVL(order_date_real_order,0) * NVL(conversion_scale,1))) AS recommend_inventory
    FROM alg_prd.ads_seal_stock_all_index_di a 
    LEFT JOIN 
        material_group b 
    ON  a.material_code = b.material_code
    LEFT JOIN 
        (SELECT  IF(day_of_week_name IN ('星期五','星期六','星期日') AND is_working_day = 0,1,0) + int(is_holiday) AS holiday_flag,date_time AS sale_date
    FROM    cmdm.dim_date_ya) c  
    ON  TO_DATE(a.ds,'yyyymmdd') = c.sale_date
    WHERE ds >= '${biz-14}'
    AND  ds < '${today}'
    AND a.is_recommend = '1'
    GROUP BY 
        store_code,NVL(material_group_id,a.material_code),ds,IF(c.holiday_flag > 0,'非工作日','工作日') 
    )
,table2 AS 
    (SELECT 
        store_code,one_id,is_weekend
        ,SUM(inventory) inventory,SUM(recommend_inventory) recommend_inventory,SUM(order_date_real_order) order_date_real_order,SUM(order_date_recommend) order_date_recommend
        ,SUM(reduce_sale_out) reduce_sale_out
        ,SUM(is_recommend_sale_out) AS is_recommend_sale_out
        ,ROUND(SUM(inventory) / SUM(reduce_sale_out),2) AS turn_day
        ,ROUND(SUM(recommend_inventory) / SUM(reduce_sale_out),2) AS recommend_turn_day
        ,ROUND((SUM(recommend_inventory) / SUM(reduce_sale_out)) - (SUM(inventory) / SUM(reduce_sale_out)),2) AS turn_diff
    FROM table1
    WHERE reduce_sale_out > 0
    GROUP BY 
        store_code,one_id,is_weekend
    HAVING SUM(is_sale_out) = 0
    AND SUM(order_date_recommend) > SUM(order_date_real_order) 
    AND SUM(order_date_real_order) > 0
    )
INSERT OVERWRITE TABLE alg_prd.dwd_algo_recommend_learning_about_humanity_di PARTITION (ds = '${today}')
SELECT 
    a.store_code
    ,c.pos_store_id
    ,c.store_name
    ,NVL(b.material_code,a.one_id) AS material_code
    ,d.material_name
    ,material_group_id
    ,e.parent_category_name
    ,a.turn_day 
    ,a.recommend_turn_day
    ,a.turn_diff 
    -- ,f.inventory / f.reduce_sale_out
    -- ,(f.inventory + (f.order_date_recommend - f.order_date_real_order)) / f.reduce_sale_out
FROM 
    (SELECT store_code,one_id,to_json(map_agg(is_weekend,turn_day)) AS turn_day,to_json(map_agg(is_weekend,recommend_turn_day)) AS recommend_turn_day
    ,to_json(map_agg(is_weekend,turn_diff)) AS turn_diff
    FROM table2 GROUP BY store_code,one_id) a 
LEFT JOIN 
    material_group b  
ON  a.one_id = b.material_group_id
LEFT JOIN 
    (SELECT * FROM cmdm.dim_pub_store_basic WHERE ds = MAX_PT("cmdm.dim_pub_store_basic")) c  
ON  a.store_code = c.store_code
LEFT JOIN 
    (SELECT 
        material_code,MAX(material_name) AS material_name
    FROM 
        alg_prd.dwd_jxc_scm_stock_material_unit_df
    WHERE ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
    GROUP BY 
        material_code
    ) d
ON  NVL(b.material_code,a.one_id) = d.material_code
LEFT JOIN 
    (SELECT 
        material_code,MAX(parent_category_name) AS parent_category_name
    FROM 
        udi.src_chain_scm_material_category_rel_df
    WHERE ds = MAX_PT ('udi.src_chain_scm_material_category_rel_df')
    GROUP BY material_code
    ) e  
ON  NVL(b.material_code,a.one_id) = e.material_code

-- LEFT JOIN
--     (SELECT * FROM alg_prd.ads_seal_stock_all_index_di WHERE ds = '20240819') f 
-- ON  NVL(b.material_code,a.one_id) = f.material_code
-- AND a.store_code = f.store_code

;
