--@exclude_input=alg_prd.src_shuhai_t_product_person_rel_df
--odps sql 
--********************************************************************--
--创建时间:2024-01-23 14:02:58
--创建者:孙文润 
--所属主题：(进销存)
--功能说明：（蜀海商品平台增量处理）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true; 


WITH tb1 AS (
    SELECT
   corp_id,
  MAX(corp_name) AS corp_name,
  MAX(business_type) AS business_type,
   item_code AS spu_id,
  MAX(item_name) AS spu_name,
  MAX(category_fourth_id) AS category_fourth_id,
  MAX(category_fourth_name) AS category_fourth_name,
  MAX(category_third_id) AS category_third_id,
  MAX(category_third_name) AS category_third_name,
  MAX(category_second_id) AS category_second_id,
  MAX(category_second_name) AS category_second_name, 
  MAX(category_first_id) AS category_first_id,
  MAX(category_first_name) AS category_first_name
FROM alg_prd.src_shuhai_product_data_sync_hdl_dx_df
WHERE ds = '${bizdate}'
GROUP BY corp_id,item_code
UNION ALL
SELECT
   corp_id,
  MAX(corp_name),
  MAX(business_type),
   item_code AS spu_id,
  MAX(item_name) AS spu_name,
  MAX(category_fourth_id),
  MAX(category_fourth_name),
  MAX(category_third_id),
  MAX(category_third_name),
  MAX(category_second_id),
  MAX(category_second_name),
  MAX(category_first_id),
  MAX(category_first_name)
FROM alg_prd.src_shuhai_product_data_sync_hdl_kc_df AS a
WHERE ds = '${bizdate}'
  AND NOT EXISTS(SELECT 1
                   FROM alg_prd.src_shuhai_product_data_sync_hdl_dx_df AS b
                  WHERE b.ds = '${bizdate}'
                    AND a.corp_id = b.corp_id
                    AND a.item_code = b.item_code
                )
GROUP BY corp_id,item_code
)
,tb2 AS (
    SELECT a.spu_id,
           a.product_owner_code,
           (SELECT WM_CONCAT(DISTINCT ',',b.city_id) 
               from alg_prd.src_shuhai_t_product_storehouse_rel_df AS b
               where b.tenant_code="shsc"
               AND b.ds = '${bizdate}'
               AND a.product_owner_code = b.product_owner_code 
               AND a.spu_id = b.spu_id
               ) as city_id,
           (
               SELECT WM_CONCAT(DISTINCT ',',org_name)
                       from alg_prd.src_shuhai_t_product_storehouse_rel_df AS c
                       JOIN alg_prd.src_shuhai_t_org_info_df AS b
                           ON b.org_code = c.city_id 
                           AND b.level = 3 
                       and b.tenant_code="shsc"
                       AND b.ds = '${bizdate}' 
                       where c.tenant_code="shsc"
                           AND c.ds = '${bizdate}'
                           AND a.product_owner_code = c.product_owner_code 
                           AND a.spu_id = c.spu_id
           )as city,
           '' as owner_user_id,
           '' as owner_user_name,
           (select MAX(b.name) 
               from alg_prd.src_shuhai_t_corp_df AS b 
               where a.product_owner_code = b.corp_id
               AND b.ds = '${bizdate}'
               --limit 1
               ) as product_owner_name,
           is_make,
           CASE  
               WHEN ((brand!=null and is_make=0) or ean_upc is not null ) THEN 1  
               ELSE 0  
           END as is_sample,
           spec,
           product_type
        --,is_make
        ,customization_type
        ,customer
    FROM alg_prd.src_shuhai_t_product_spu_df AS a
    where a.ds = '${bizdate}' 
      AND tenant_code = 'shsc'

)
INSERT OVERWRITE TABLE alg_prd.ads_shuhai_hpp_spu_info_df PARTITION (ds = '${bizdate}',type = 'all')
SELECT 
       tb1.spu_id,
       tb1.spu_name,
       tb1.category_first_id,
       tb1.category_second_id,
       tb1.category_third_id,
       tb1.category_fourth_id,
       product_type,
       tb2.city_id,
       tb2.city,
       is_make,
       is_sample,
       spec,
       owner_user_id,
       owner_user_name,
       0 AS status,
       0 AS creator_id,
       'system' AS creator,
       GETDATE() AS create_time,
       '' AS last_modifier_id,
       '' AS last_modifier,
       GETDATE() AS last_modify_time,
       tb2.product_owner_code,
       product_owner_name,
       category_first_name,
       category_second_name,
       category_third_name,
       category_fourth_name 
        ,tb2.customization_type
        ,tb2.customer
FROM tb1 
JOIN tb2
  ON tb1.spu_id = tb2.spu_id
 AND tb1.corp_id = tb2.product_owner_code
 --AND tb1.spu_id = '1000049' 
;



INSERT OVERWRITE TABLE alg_prd.ads_shuhai_hpp_spu_info_df PARTITION (ds = '${bizdate}',type = 'new')
SELECT 
       spu_id,
       spu_name,
       category_first_id,
       category_second_id,
       category_third_id,
       category_fourth_id,
       product_type,
       city_id,
       city,
       is_make,
       is_sample,
       spec,
       owner_user_id,
       owner_user_name,
       status,
       creator_id,
       creator,
       create_time,
       last_modifier_id,
       last_modifier,
       last_modify_time,
       product_owner_code,
       product_owner_name,
       category_first_name,
       category_second_name,
       category_third_name,
       category_fourth_name
        ,customization_type
        ,customer
FROM alg_prd.ads_shuhai_hpp_spu_info_df AS tb1 
WHERE NOT EXISTS(SELECT 1
                 FROM alg_prd.src_shuhai_hpp_spu_info_di AS a 
                 WHERE tb1.spu_id = a.spu_id
                   AND tb1.product_owner_code = a.product_owner_code
                   AND a.ds = '${bizdate}'
                   --AND a.type = 'all'
                    )
  AND tb1.ds = '${bizdate}'
  AND tb1.type = 'all'
;
