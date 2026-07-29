--odps sql 
--********************************************************************--
--create time:2025-10-21 18:01:41
--********************************************************************--

WITH kz AS 
(SELECT a.shop_id,
         a.material_code,
         a.material_unit,
         a.material_unit_code,
         change_type,
         a.dish_info,
         change_time,
         change_amount,
         new_amount,
   ROW_NUMBER() OVER (PARTITION BY shop_id,material_code ORDER BY id DESC) AS rn
    FROM udi.ods_chain_scm_material_change_record_df a
   WHERE a.ds = MAX_PT('udi.ods_chain_scm_material_change_record_df')
     AND REPLACE(REPLACE(SUBSTR(change_time,1,13),'-',''),' ','') <= '${today08}'
)
,replace_material AS 
    (SELECT
        material_code,material_group_id AS material_replace_code,material_name,sap_unit_code,sap_unit_name,CAST(conversion_scale AS DOUBLE ) AS conversion_scale
    FROM argo_2.src_jxc_scm_material_group_relation_df
    WHERE ds = MAX_PT ('argo_2.src_jxc_scm_material_group_relation_df')
    AND dr = 'N'
    ),
material_change_base AS
 (SELECT a.shop_id,
         a.material_code,
         a.material_unit,
         a.material_unit_code,
         change_type,
         NVL(SUBSTRING_INDEX(SUBSTRING_INDEX(a.dish_info, '-(', -1),',', 1),'xxxx') dish_code,
         IF(CAST(SUBSTR(change_time, 12, 2) AS BIGINT) >= 8,
            TO_CHAR(change_time, 'yyyymmdd'),
            TO_CHAR(DATEADD(change_time, -1, 'dd'), 'yyyymmdd')) AS busi_date,
         ROUND(SUM(NVL(change_amount, 0)), 2) AS change_amount,
         ROUND(SUM(NVL(new_amount, 0)), 2) AS new_amount         
    FROM kz a
   INNER JOIN argo_2.ads_algo_gyl_base_organization_day_df b
      ON b.ds = MAX_PT("argo_2.ads_algo_gyl_base_organization_day_df")
     AND b.pos_store_id = a.shop_id
    LEFT JOIN (SELECT store_code, material_code, 'X' AS flag
                FROM argo_2.dwd_dish_status_df
               WHERE ds = MAX_PT("argo_2.dwd_dish_status_df")
                 AND is_sale = 'Y'
                 AND is_delete = 'N'
               GROUP BY store_code, material_code) c
      ON c.store_code = b.store_code
     AND c.material_code = a.material_code
   WHERE a.rn = 1
     AND NOT EXISTS
   (SELECT 1
            FROM (SELECT pos_store_id,
                         dish_code,
                         SUM(IF(is_sale = 'Y' AND is_delete = 'N', 1, 0)) AS dish_status
                    FROM cmdm.dim_itm_dish
                   WHERE ds = MAX_PT("cmdm.dim_itm_dish")
                   GROUP BY pos_store_id, dish_code
                   union 
                   select shop_id as pos_store_id,
                        dish_code,
                        sum(if(eff_status=1 and state=1,1,0)) as dish_status
                   from argo_2.ads_yc_store_dish_df
                   where ds = max_pt('argo_2.ads_yc_store_dish_df')
                   group by shop_id,dish_code) d
           WHERE dish_status = 0
             AND a.shop_id = d.pos_store_id
             AND NVL(SUBSTRING_INDEX(SUBSTRING_INDEX(a.dish_info, '-(', -1),
                                     ',',
                                     1),
                     'xxxx') = d.dish_code)
   GROUP BY a.shop_id,
            a.material_code,
            a.material_unit,
            a.material_unit_code,
            change_type,
            NVL(SUBSTRING_INDEX(SUBSTRING_INDEX(a.dish_info, '-(', -1),',', 1),'xxxx'),
            IF(CAST(SUBSTR(change_time, 12, 2) AS BIGINT) >= 8,
               TO_CHAR(change_time, 'yyyymmdd'),
               TO_CHAR(DATEADD(change_time, -1, 'dd'), 'yyyymmdd'))),
material_change AS 
    (SELECT 
        a.shop_id,d.store_name AS shop_name,a.material_code,a.material_unit AS material_unit,a.material_unit_code,a.change_type
        ,c.material_replace_code,a.busi_date,a.dish_code
        ,a.change_amount
        ,a.new_amount
        ,c.conversion_scale
    FROM 
        material_change_base a 
    LEFT JOIN 
        replace_material c 
    ON a.material_code = c.material_code
    LEFT JOIN 
        (SELECT * FROM argo_2.ads_algo_gyl_base_organization_day_df WHERE ds = MAX_PT ('argo_2.ads_algo_gyl_base_organization_day_df')) d 
    ON a.shop_id = d.pos_store_id
)
INSERT OVERWRITE TABLE argo_2.dws_chain_scm_material_change_record_08_df PARTITION (ds = '${todayhh}')
-- 非替换物理集物料
SELECT 
    UUID(),shop_id,shop_name,material_code,material_unit,material_unit_code,material_replace_code
    ,busi_date,sum(new_amount) new_amount
FROM 
    material_change
WHERE NVL(material_replace_code,'X') = 'X'
GROUP BY shop_id,shop_name,material_code,material_unit,material_unit_code,material_replace_code
    ,busi_date,change_type
UNION ALL 
-- 替换物料集物料
SELECT 
    UUID(),a.shop_id,a.shop_name,b.material_code,b.sap_unit_name AS material_base_unit_name,b.sap_unit_code AS material_base_unit_code,a.material_replace_code
    ,a.busi_date
    ,ROUND(a.new_amount / b.conversion_scale,2) AS new_amount
FROM 
    (SELECT 
        a.shop_id,a.shop_name,a.material_replace_code
        ,a.busi_date,a.change_type
        ,SUM(NVL(a.change_amount*a.conversion_scale,0)) AS change_amount
        ,SUM(NVL(a.new_amount*a.conversion_scale,0)) AS new_amount
    FROM 
        material_change a 
    WHERE NVL(a.material_replace_code,'X') <> 'X'
    GROUP BY 
        a.shop_id,a.shop_name,a.material_replace_code
        ,a.busi_date,a.change_type
    ) a 
LEFT JOIN 
    replace_material b  
ON  a.material_replace_code = b.material_replace_code
;


-- CREATE TABLE IF NOT EXISTS argo_2.dws_chain_scm_material_change_record_08_df(
-- 	data_id STRING COMMENT 'data_id',
-- 	 shop_id STRING COMMENT '门店id',
-- 	 shop_name STRING COMMENT '门店名称',
-- 	 material_code STRING COMMENT '物料编码',
-- 	 material_unit_name STRING COMMENT '物料单位',
-- 	 material_unit_code STRING COMMENT '物料单位编码',
-- 	 material_replace_code STRING COMMENT '物料集编码',
-- 	 busi_date STRING COMMENT '业务日期',
-- 	 new_amount DOUBLE COMMENT '变更后数量'
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='库存流水8点快照（替换物料处理加和）');