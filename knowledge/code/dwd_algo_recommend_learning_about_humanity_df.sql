--odps sql 
--********************************************************************--
--create time:2025-10-20 15:01:14
--********************************************************************--

WITH material_group AS 
    (SELECT
            material_code,material_group_id,CAST(conversion_scale AS DOUBLE ) AS conversion_scale
        FROM argo_2.src_jxc_scm_material_group_relation_df
        WHERE ds = MAX_PT ('argo_2.src_jxc_scm_material_group_relation_df')
        AND dr = 'N'
        )
,table1 AS 
    (SELECT 
        shop_id as pos_store_id,NVL(material_group_id,a.material_code) AS one_id,ds,IF(c.holiday_flag > 0,'非工作日','工作日') AS is_weekend
        ,SUM(IF(NVL(inventory,0)<0,0,NVL(inventory,0)) * NVL(conversion_scale,1)) AS inventory
        ,SUM(NVL(reduce_sale_out,0) * NVL(conversion_scale,1)) AS reduce_sale_out
        ,SUM(NVL(order_date_recommend,0) * NVL(conversion_scale,1)) AS order_date_recommend
        ,SUM(NVL(order_date_real_order,0) * NVL(conversion_scale,1)) AS order_date_real_order
        ,IF(SUM(IF(NVL(inventory,0)<0,0,NVL(inventory,0)) * NVL(conversion_scale,1)) > SUM(NVL(reduce_sale_out,0) * NVL(conversion_scale,1)),0,1) AS is_sale_out
        ,IF((SUM(IF(NVL(inventory,0)<0,0,NVL(inventory,0)) * NVL(conversion_scale,1)) + (SUM(NVL(order_date_recommend,0) * NVL(conversion_scale,1)) - SUM(NVL(order_date_real_order,0) * NVL(conversion_scale,1)))) > SUM(NVL(reduce_sale_out,0) * NVL(conversion_scale,1)),0,1) AS is_recommend_sale_out
        ,SUM(IF(NVL(inventory,0)<0,0,NVL(inventory,0)) * NVL(conversion_scale,1)) + (SUM(NVL(order_date_recommend,0) * NVL(conversion_scale,1)) - SUM(NVL(order_date_real_order,0) * NVL(conversion_scale,1))) AS recommend_inventory
    FROM argo_2.dwd_jxc_order_sale_stock_all_index_df  a 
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
        pos_store_id,NVL(material_group_id,a.material_code),ds,IF(c.holiday_flag > 0,'非工作日','工作日') 
    )

,table2 AS 
    (SELECT 
        pos_store_id,one_id,is_weekend
        ,SUM(inventory) inventory,SUM(recommend_inventory) recommend_inventory,SUM(order_date_real_order) order_date_real_order,SUM(order_date_recommend) order_date_recommend
        ,SUM(reduce_sale_out) reduce_sale_out
        ,SUM(is_recommend_sale_out) AS is_recommend_sale_out
        ,ROUND(SUM(inventory) / SUM(reduce_sale_out),2) AS turn_day
        ,ROUND(SUM(recommend_inventory) / SUM(reduce_sale_out),2) AS recommend_turn_day
        ,ROUND((SUM(recommend_inventory) / SUM(reduce_sale_out)) - (SUM(inventory) / SUM(reduce_sale_out)),2) AS turn_diff
    FROM table1
    WHERE reduce_sale_out > 0
    GROUP BY 
        pos_store_id,one_id,is_weekend
    HAVING SUM(is_sale_out) = 0
    AND SUM(order_date_recommend) > SUM(order_date_real_order) 
    AND SUM(order_date_real_order) > 0
    )

INSERT OVERWRITE TABLE argo_2.dwd_algo_recommend_learning_about_humanity_df PARTITION (ds = '${todayhh}')
SELECT 
    c.store_code
    ,a.pos_store_id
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
    (SELECT pos_store_id,one_id,to_json(map_agg(is_weekend,turn_day)) AS turn_day,to_json(map_agg(is_weekend,recommend_turn_day)) AS recommend_turn_day
    ,to_json(map_agg(is_weekend,turn_diff)) AS turn_diff
    FROM table2 GROUP BY pos_store_id,one_id) a 
LEFT JOIN 
    material_group b  
ON  a.one_id = b.material_group_id
LEFT JOIN 
    (SELECT * FROM argo_2.ads_algo_gyl_base_organization_day_df WHERE ds = MAX_PT("argo_2.ads_algo_gyl_base_organization_day_df")) c  
ON  a.pos_store_id = c.pos_store_id
-- LEFT JOIN 
--     (SELECT * FROM argo_2.ads_algo_gyl_base_organization_day_df WHERE ds = MAX_PT("argo_2.ads_algo_gyl_base_organization_day_df")) c1 
-- ON  a.store_code = c1.store_old_code
LEFT JOIN 
    (SELECT 
        material_code,MAX(material_name) AS material_name
    FROM 
        argo_2.dwd_jxc_scm_material_unit_base_df
    WHERE ds = MAX_PT('argo_2.dwd_jxc_scm_material_unit_base_df')
    GROUP BY 
        material_code
    ) d
ON  NVL(b.material_code,a.one_id) = d.material_code
LEFT JOIN 
    (SELECT 
        material_code,MAX(parent_category_name) AS parent_category_name
    FROM 
        argo_2.src_jxc_scm_material_category_rel_df
    WHERE ds = MAX_PT ('argo_2.src_jxc_scm_material_category_rel_df')
    GROUP BY material_code
    ) e  
ON  NVL(b.material_code,a.one_id) = e.material_code


;

-- CREATE TABLE IF NOT EXISTS argo_2.dwd_algo_recommend_learning_about_humanity_df(
-- 	store_code STRING COMMENT '门店编码',
-- 	 pos_store_id STRING COMMENT '门店编码',
-- 	 store_name STRING COMMENT '门店名称',
-- 	 material_code STRING COMMENT '物料code',
-- 	 material_name STRING COMMENT '物料名称',
-- 	 material_group_id STRING COMMENT '物料集编码',
-- 	 parent_category_name STRING COMMENT '分类名称',
-- 	 turn_day STRING COMMENT '门店平均周转',
-- 	 recommend_turn_day STRING COMMENT '算法平均周转',
-- 	 turn_diff STRING COMMENT '周转差异'
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='门店无售罄且周转优于算法数据');