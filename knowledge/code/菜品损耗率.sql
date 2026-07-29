--odps sql 
--********************************************************************--
--创建时间:2025-04-14 14:20:06
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--odps sql 
--********************************************************************--
--创建时间:2024-06-06 15:13:57
--创建者:刘杰 
--所属主题：
--功能说明：库存流水天级别汇总（替换物料处理加和）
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
,loss AS (SELECT dish_code,material_code,MAX(loss_rate) loss_rate,ROUND(1 - MAX(loss_rate)/100,2) AS use_rate
                FROM udi.ods_chain_pro_dish_loss_record_df
               WHERE ds = MAX_PT('udi.ods_chain_pro_dish_loss_record_df')
                 AND loss_rate > 0
                 AND dr = 'N'
                GROUP BY dish_code,material_code),
material_change_base AS
 (SELECT a.shop_id,
         a.material_code,
         a.material_unit,
         a.material_unit_code,
         change_type,
         IF(CAST(SUBSTR(change_time, 12, 2) AS BIGINT) >= 8,
            TO_CHAR(change_time, 'yyyymmdd'),
            TO_CHAR(DATEADD(change_time, -1, 'dd'), 'yyyymmdd')) AS busi_date,
         ROUND(SUM(NVL(change_amount, 0)), 2) AS change_amount,
         NVL(SUBSTRING_INDEX(SUBSTRING_INDEX(a.dish_info, '-(', -1),
                                     ',',
                                     1),
                     'xxxx') dish_code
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
               TO_CHAR(DATEADD(change_time, -1, 'dd'), 'yyyymmdd')),
            NVL(SUBSTRING_INDEX(SUBSTRING_INDEX(a.dish_info, '-(', -1),
                                     ',',
                                     1),
                     'xxxx')),
material_change AS 
    (SELECT 
        a.shop_id,d.store_name AS shop_name,a.material_code,a.material_unit AS material_unit,a.material_unit_code,a.change_type
        ,c.material_replace_code,a.busi_date,NVL(loss.use_rate,1) use_rate,a.dish_code,(a.change_amount * NVL(loss.use_rate,1)) AS change_amount,c.conversion_scale
    FROM 
        material_change_base a 
    LEFT JOIN loss
      ON a.material_code = loss.material_code and a.dish_code = loss.dish_code
    LEFT JOIN 
        replace_material c 
    ON a.material_code = c.material_code
    LEFT JOIN 
        (SELECT * FROM cmdm.dim_pub_store_basic WHERE ds = MAX_PT ('cmdm.dim_pub_store_basic')) d 
    ON a.shop_id = d.pos_store_id
),
--- B有销量，B替换物料集销量的损耗率取B有销量菜品损耗率最大值
loss_1 AS (
    SELECT shop_id,material_code,MAX(use_rate) use_rate
    FROM material_change 
    GROUP BY shop_id,material_code
),
--- B无销量，B所对应菜品有销量，则取有销量菜品损耗率最大值
loss_2 AS (
    SELECT  
        shop_id,material_code,MAX(a.use_rate) use_rate
    FROM loss a
    INNER JOIN 
        (SELECT shop_id,dish_code,MAX(use_rate) use_rate
        FROM material_change 
        GROUP BY shop_id,dish_code) b
    ON a.dish_code=b.dish_code
    GROUP BY material_code,shop_id
),
--- B无销量，B所对应菜品无销量，菜品在售，取B对应所有在售菜品损耗率最大值。
loss_3 AS (
    SELECT  
        shop_id,material_code,MAX(use_rate) use_rate
    FROM loss a
    INNER JOIN 
        (SELECT pos_store_id shop_id,
                dish_code
        FROM cmdm.dim_itm_dish
        WHERE ds = MAX_PT("cmdm.dim_itm_dish") and is_sale = 'Y' AND is_delete = 'N'
        GROUP BY pos_store_id, dish_code) b
    ON a.dish_code=b.dish_code
    GROUP BY material_code,shop_id
),
--- B无销量，B所对应菜品无销量，菜品未售，取B对应所有菜品损耗率最大值。
loss_4 AS (
    SELECT  
        material_code,MAX(use_rate) use_rate
    FROM loss a
    GROUP BY material_code
)

-- SELECT * FROM material_change 
-- WHERE loss_rate is null;

SELECT 
    UUID(),a.shop_id,a.shop_name,b.material_code,b.sap_unit_name AS material_base_unit_name,b.sap_unit_code AS material_base_unit_code,a.material_replace_code
    ,a.busi_date,a.change_type
    ,ROUND(a.change_amount / b.conversion_scale/if(
        loss_1.use_rate is NOT NULL,loss_1.use_rate,
        if(loss_2.use_rate is NOT NULL,loss_2.use_rate,
            if(loss_3.use_rate is NOT NULL,loss_3.use_rate,
                if(loss_4.use_rate is NOT NULL,loss_4.use_rate,1)
            )
        )
    ),2) AS change_amount
FROM 
    (SELECT 
        a.shop_id,a.shop_name,a.material_replace_code
        ,a.busi_date,a.change_type
        ,SUM(NVL(a.change_amount*a.conversion_scale,0)) AS change_amount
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
LEFT JOIN loss_1
ON b.material_code = loss_1.material_code and a.shop_id = loss_1.shop_id
LEFT JOIN loss_2
ON b.material_code = loss_2.material_code and a.shop_id = loss_2.shop_id
LEFT JOIN loss_3
ON b.material_code = loss_3.material_code and a.shop_id = loss_3.shop_id
LEFT JOIN loss_4
ON b.material_code = loss_4.material_code 
;


-- INSERT OVERWRITE TABLE alg_prd.dws_chain_scm_material_change_record_df PARTITION (ds = '${bizdate}')
-- 非替换物理集物料
-- SELECT 
--     UUID(),shop_id,shop_name,material_code,material_unit,material_unit_code,material_replace_code
--     ,busi_date,change_type,change_amount
-- FROM 
--     material_change
-- WHERE NVL(material_replace_code,'X') = 'X'
-- UNION ALL 
-- 替换物料集物料
SELECT 
    UUID(),a.shop_id,a.shop_name,b.material_code,b.sap_unit_name AS material_base_unit_name,b.sap_unit_code AS material_base_unit_code,a.material_replace_code
    ,a.busi_date,a.change_type
    ,ROUND(a.change_amount / b.conversion_scale/NVL(loss.loss_rate,1),2) AS change_amount
FROM 
    (SELECT 
        a.shop_id,a.shop_name,a.material_replace_code
        ,a.busi_date,a.change_type
        ,COLLECT_SET(dish_code) dish_code_list
        ,SUM(NVL(a.change_amount*a.conversion_scale,0)) AS change_amount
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
LEFT JOIN loss
  ON b.material_code = loss.material_code
;










SELECT dish_code,material_code,loss_rate
FROM udi.ods_chain_pro_dish_loss_record_df
WHERE ds = MAX_PT('udi.ods_chain_pro_dish_loss_record_df')
AND loss_rate > 0
AND dr = 'N' AND material_code = '4020421' AND dish_code = '4020421'


SELECT *
FROM udi.ods_chain_pro_dish_loss_record_df
WHERE ds=20250407
    AND loss_rate > 0
    AND dr = 'N' and material_code in ('4051839','4047140')


SELECT a.shop_id,
        a.dish_code,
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
    AND a.change_time >= TO_DATE('${today-60}', 'yyyymmdd')


;

SELECT 
    *,NVL(SUBSTRING_INDEX(SUBSTRING_INDEX(a.dish_info, '-(', -1),',',1),'xxxx')
FROM udi.ods_chain_scm_material_change_record_df a
WHERE ds=MAX_PT('udi.ods_chain_scm_material_change_record_df') and material_code=

;

SELECT *
FROM udi.src_chain_scm_material_change_record_di
WHERE ds = '${bizdate}' and shop_name='成都三十四店' AND material_code = '3004565'


SELECT *
FROM udi.ods_chain_pro_dish_loss_record_df
WHERE ds=20250407
    AND loss_rate > 0
    AND dr = 'N' and material_code in ('3004565') and dish_code='90000258'


SELECT * FROM 
(SELECT a.shop_id,
         a.material_code,
         a.material_unit,
         a.material_unit_code,
         change_type,
         NVL(SUBSTRING_INDEX(SUBSTRING_INDEX(a.dish_info, '-(', -1),',', 1),'xxxx') dish_code,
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
            NVL(SUBSTRING_INDEX(SUBSTRING_INDEX(a.dish_info, '-(', -1),',', 1),'xxxx'),
            IF(CAST(SUBSTR(change_time, 12, 2) AS BIGINT) >= 8,
               TO_CHAR(change_time, 'yyyymmdd'),
               TO_CHAR(DATEADD(change_time, -1, 'dd'), 'yyyymmdd')))t WHERE dish_code is NULL OR dish_code=''