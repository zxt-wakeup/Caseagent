--odps sql 
--********************************************************************--
--创建时间:2025-04-09 10:30:47
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


WITH replace_material AS 
    (SELECT
        material_code,material_group_id AS material_replace_code,material_name,sap_unit_code,sap_unit_name,CAST(conversion_scale AS DOUBLE ) AS conversion_scale
    FROM alg_prd.src_jxc_scm_material_group_relation_df
    WHERE ds = MAX_PT ('alg_prd.src_jxc_scm_material_group_relation_df')
    AND dr = 'N'
    )
,loss AS (SELECT material_code,MAX(loss_rate),ROUND(1 - MAX(loss_rate)/100,2) AS loss_rate
                FROM udi.ods_chain_pro_dish_loss_record_df
               WHERE ds = MAX_PT('udi.ods_chain_pro_dish_loss_record_df')
                 AND loss_rate > 0
                 AND dr = 'N' 
                GROUP BY material_code),
material_change_base AS
 (SELECT a.shop_id,
         a.material_code,
         a.material_unit,
         a.material_unit_code,
         change_type,
         IF(CAST(SUBSTR(change_time, 12, 2) AS BIGINT) >= 8,
            TO_CHAR(change_time, 'yyyymmdd'),
            TO_CHAR(DATEADD(change_time, -1, 'dd'), 'yyyymmdd')) AS busi_date,
         ROUND(SUM(NVL(change_amount, 0)), 2) AS change_amount
    FROM udi.ods_chain_scm_material_change_record_df a
   INNER JOIN cmdm.dim_pub_store_basic b
      ON b.ds = MAX_PT("cmdm.dim_pub_store_basic")
     AND b.pos_store_id = a.shop_id
    LEFT JOIN (SELECT store_code, material_code, 'X' AS flag
                FROM alg_prd.dwd_dish_status_df
               WHERE ds = MAX_PT("alg_prd.dwd_dish_status_df")
                 AND is_sale = 'Y'
                 AND is_delete = 'N' 
               GROUP BY store_code, material_code) c
      ON c.store_code = b.store_code
     AND c.material_code = a.material_code
   WHERE a.ds = MAX_PT("udi.ods_chain_scm_material_change_record_df")
   AND a.change_type IN ('REDUCE_SALE')
     AND a.change_time >= TO_DATE('${today-60}', 'yyyymmdd')
     AND NOT EXISTS
   (SELECT 1
            FROM (SELECT pos_store_id,
                         dish_code,
                         SUM(IF(is_sale = 'Y' AND is_delete = 'N', 1, 0)) AS dish_status
                    FROM cmdm.dim_itm_dish
                   WHERE ds = MAX_PT("cmdm.dim_itm_dish")
                   GROUP BY pos_store_id, dish_code) d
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
            IF(CAST(SUBSTR(change_time, 12, 2) AS BIGINT) >= 8,
               TO_CHAR(change_time, 'yyyymmdd'),
               TO_CHAR(DATEADD(change_time, -1, 'dd'), 'yyyymmdd'))),
material_change AS 
    (SELECT 
        a.shop_id,d.store_name AS shop_name,a.material_code,a.material_unit AS material_unit,a.material_unit_code,a.change_type
        ,c.material_replace_code,a.busi_date,(a.change_amount * NVL(loss.loss_rate,1)) AS change_amount,c.conversion_scale
    FROM 
        material_change_base a 
    LEFT JOIN loss
      ON a.material_code = loss.material_code
    LEFT JOIN 
        replace_material c 
    ON a.material_code = c.material_code
    LEFT JOIN 
        (SELECT * FROM cmdm.dim_pub_store_basic WHERE ds = MAX_PT ('cmdm.dim_pub_store_basic')) d 
    ON a.shop_id = d.pos_store_id
    )

-- SELECT * FROM material_change
-- WHERE material_code in ('4051839','4047140') and shop_id='43EDBBF047B50A00000163E06628F01B'


-- SELECT * FROM material_change
-- WHERE shop_id='43EDBBF047B50A00000163E06628F01B' and material_replace_code='40499'


-- INSERT OVERWRITE TABLE alg_prd_dev.dws_chain_scm_material_change_record_df PARTITION (ds = '${bizdate}')
-- -- 非替换物理集物料
-- SELECT 
--     UUID(),shop_id,shop_name,material_code,material_unit,material_unit_code,material_replace_code
--     ,busi_date,change_type,change_amount
-- FROM 
--     material_change
-- WHERE NVL(material_replace_code,'X') = 'X'
-- UNION ALL 
-- 替换物料集物料
SELECT 
    UUID(),a.shop_id,a.shop_name,b.material_code,b.sap_unit_name AS material_base_unit_name
    ,b.sap_unit_code AS material_base_unit_code,a.material_replace_code
    ,a.busi_date,a.change_type,loss.loss_rate,b.conversion_scale
    ,ROUND(a.change_amount / b.conversion_scale/NVL(loss.loss_rate,1),2) AS change_amount
FROM 
    (SELECT 
        a.shop_id,a.shop_name,a.material_replace_code
        ,a.busi_date,a.change_type
        ,SUM(NVL(a.change_amount*a.conversion_scale,0)) AS change_amount
    FROM 
        material_change a 
    WHERE NVL(a.material_replace_code,'X') <> 'X' 
        and material_code in ('4051839','4047140') and shop_id='43EDBBF047B50A00000163E06628F01B'
    GROUP BY 
        a.shop_id,a.shop_name,a.material_replace_code
        ,a.busi_date,a.change_type
    ) a 
LEFT JOIN 
    replace_material b  
ON  a.material_replace_code = b.material_replace_code
LEFT JOIN loss
  ON b.material_code = loss.material_code
;




SELECT 
    *
FROM
    alg_prd_dev.dws_chain_scm_material_change_record_df a
    WHERE a.ds = MAX_PT ('alg_prd.dws_chain_scm_material_change_record_df')
AND change_type = 'REDUCE_SALE'
AND TO_DATE(busi_date,'yyyymmdd') >= DATEADD(TO_DATE(${today},'yyyymmdd'),-2,'mm')
and a.material_code='4051839' and a.shop_name='杭州二十五店';


SELECT
    material_code,material_group_id AS material_replace_code,material_name,sap_unit_code,sap_unit_name,CAST(conversion_scale AS DOUBLE ) AS conversion_scale
FROM alg_prd.src_jxc_scm_material_group_relation_df
WHERE ds = MAX_PT ('alg_prd.src_jxc_scm_material_group_relation_df')
AND dr = 'N' and shop_id='43EDBBF047B50A00000163E06628F01B' and material_group_id='40499'



SELECT material_code,MAX(loss_rate),ROUND(1 - MAX(loss_rate)/100,2) AS loss_rate
                FROM udi.ods_chain_pro_dish_loss_record_df
               WHERE ds = MAX_PT('udi.ods_chain_pro_dish_loss_record_df')
                 AND loss_rate > 0
                 AND dr = 'N' 
                GROUP BY material_code