--odps sql 
--********************************************************************--
--创建时间:2025-03-06 11:05:44
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：物料下架报警表
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


WITH
customer_product AS 
    (SELECT 
        customer_code,sap_code FROM alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf 
        WHERE ds = MAX_PT ('alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf') 
        AND ((status = 1 AND tag!=2)OR (status = 0 AND business_type = 'ZS'))
    GROUP BY 
        customer_code,sap_code
    )
,bm AS (
SELECT  pos_store_id
        ,code
        ,store_code
FROM    cmdm.dim_pub_store_basic a
LEFT JOIN   (
                SELECT  code
                        ,sap_code
                FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                WHERE   ds = '${bizdate}'
                AND     hh = (
                            SELECT  MAX(CAST(hh AS INT))
                            FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                            WHERE   ds = '${bizdate}'
                        ) 
            ) b
ON      a.sap_store_id = sap_code
WHERE   ds = MAX_PT('cmdm.dim_pub_store_basic')
)
,store AS 
    (SELECT 
        store_code,store_name,pos_store_id,sap_store_id,code AS customer_code,city_name
    FROM 
        cmdm.dim_pub_store_basic a 
    LEFT JOIN 
        (SELECT code,sap_code
        FROM udi.ods_supc_gyl_t_base_organization_hh_df 
        WHERE  ds = MAX_PT('udi.ods_supc_gyl_t_base_organization_hh_df')
        AND hh = (SELECT MAX(CAST(hh AS int)) FROM udi.ods_supc_gyl_t_base_organization_hh_df WHERE ds = MAX_PT('udi.ods_supc_gyl_t_base_organization_hh_df')) 
        ) b 
    ON a.sap_store_id = sap_code
    WHERE 
        ds = MAX_PT('cmdm.dim_pub_store_basic')
    )
,config_status AS (
    SELECT sap_code,customer_code,MAX(task_config_status) AS task_config_status
              FROM udi.ods_chain_scm_material_df
             WHERE ds = MAX_PT('udi.ods_chain_scm_material_df')
             GROUP BY sap_code,customer_code
)
,ma_type AS (
    SELECT material_code
            ,MAX(parent_category_name) AS parent_category_name
            ,MAX(category_name) AS category_name
        FROM udi.ods_chain_scm_material_category_rel_df
        WHERE ds = MAX_PT('udi.ods_chain_scm_material_category_rel_df')
        GROUP BY material_code 
)
,zs_type AS (
     SELECT 
         a.shop_id,
         a.material_code,
         MAX(a.direct_delivery_open_status) AS direct_delivery_open_status
     FROM
         alg_prd.src_jxc_scm_open_goods_shop_material_df a 
     WHERE
         a.deleted = 0 
         AND a.ds = MAX_PT('alg_prd.src_jxc_scm_open_goods_shop_material_df')
    GROUP BY a.shop_id,a.material_code
),tb AS (SELECT  x.pos_store_id,
            x.shop_name,
            x.material_code,
            z.material_name
        FROM
            (
            ---单独配置物料
            SELECT
                a.shop_id AS pos_store_id,
                a.shop_name,
                a.material_code
            FROM
                alg_prd.src_jxc_scm_open_goods_shop_material_df a
            WHERE
                a.deleted = 0 
                AND a.ds = MAX_PT('alg_prd.src_jxc_scm_open_goods_shop_material_df')
            UNION
            ----配置物料分类
            SELECT
                c.shop_id,
                c.shop_name,
                d.material_code
            FROM
                alg_prd.src_jxc_scm_open_goods_shop_category_df c
                INNER JOIN alg_prd.src_jxc_scm_material_category_rel_df d 
                        ON c.category_id = d.category_id 
                    AND d.ds = MAX_PT('alg_prd.src_jxc_scm_material_category_rel_df')

            WHERE c.deleted = 0 
                AND c.type = 0 
                AND c.ds = MAX_PT('alg_prd.src_jxc_scm_open_goods_shop_category_df')
            ) X
            LEFT JOIN alg_prd.src_jxc_scm_material_unit_conversion_df z
                    ON x.material_code = z.material_code
                AND z.ds = MAX_PT('alg_prd.src_jxc_scm_material_unit_conversion_df')
            LEFT JOIN alg_prd.src_jxc_scm_unit_df w 
                    ON z.material_base_unit_code = w.unit_code 
                AND w.ds = MAX_PT('alg_prd.src_jxc_scm_unit_df')
        WHERE
            NOT EXISTS (
                    SELECT
                        1 
                    FROM
                        alg_prd.src_jxc_scm_open_goods_shop_material_df y
                    WHERE
                        x.pos_store_id = y.shop_id 
                        AND x.material_code = y.material_code 
                        AND y.black_list_status = 1 
                        AND y.deleted = 0 
                        AND y.ds = MAX_PT('alg_prd.src_jxc_scm_open_goods_shop_material_df')
                        ) 
        GROUP BY
            x.pos_store_id,
            x.shop_name,
            x.material_code,
            z.material_name
)
,zj AS (
    SELECT '物料下架' AS material_updown_type
      ,last_modify_time
      ,bm.store_code
      ,tb2.shop_name AS store_name
      ,dish_list
      ,tb2.material_code
      ,tb2.material_name
      ,if_open
      ,if_replace_open
      ,CASE WHEN NOT EXISTS(
                 SELECT 1
                 FROM (
                     SELECT store.store_code,ll.product_id
                        FROM alg_prd.dwd_algo_material_price_df AS ll
                        JOIN store 
                          ON ll.customer_id = store.customer_code
                        WHERE ll.ds = MAX_PT('alg_prd.dwd_algo_material_price_df')
                    ) AS ll
                 WHERE ll.store_code = bm.store_code
                   AND SUBSTR(ll.product_id,1,7) = re_material_code
                ) 
                THEN '否'
       WHEN cu.sap_code IS NOT NULL THEN '是'
       ELSE '否'
       END AS is_open_material --蜀海是否可开货
      ,cs.task_config_status --是否可加入智能物料
      ,bom_name
      ,re_material_code
      ,re_material_name
      ,ma_type.parent_category_name --一级物料分类
      ,ma_type.category_name        --二级物料分类
      ,IF(zs_type.direct_delivery_open_status = 1,'是','否') AS direct_delivery_open_status --直送是否可开货
      ,area
      ,IF(tb.material_code IS NOT NULL,'是','否') AS bp_if_open
      ,IF(dish.dish_code IS NOT NULL,'是','否') AS dish_is_sale
FROM alg_prd.ads_shop_material_takedown_di AS tb2
JOIN bm
  ON bm.pos_store_id = tb2.pos_store_id
LEFT JOIN customer_product AS cu --限制为只取可开货物料
  ON cu.customer_code = bm.code
 AND cu.sap_code = re_material_code
LEFT JOIN config_status AS cs
  ON cs.sap_code = tb2.material_code
 AND cs.customer_code = bm.code
LEFT JOIN ma_type
  ON ma_type.material_code = tb2.material_code 
LEFT JOIN zs_type
  ON zs_type.material_code = tb2.material_code 
 AND zs_type.shop_id = tb2.pos_store_id
LEFT JOIN tb 
  ON tb2.shop_name = tb.shop_name AND tb2.material_code = tb.material_code
LEFT JOIN (
    SELECT pos_store_id,dish_code
    FROM  cmdm.dim_itm_dish 
    WHERE ds = MAX_PT('cmdm.dim_itm_dish')
    AND is_delete='N' and is_sale='Y' and dish_code is not null
)dish  ON SPLIT(tb2.dish_list,':')[0]=dish.dish_code and tb2.pos_store_id=dish.pos_store_id
WHERE (
    (ds = '${bizdatehh}')
    OR 
    (
         ds >= '${bizdate_3hh}'
     AND ds < '${bizdatehh}'
     AND EXISTS(
         SELECT 1
         FROM alg_prd.src_feishu_shop_material_takedown_di AS yc
         JOIN tb 
        ON tb.shop_name = yc.on_3 AND tb.material_code = yc.on_7
        WHERE yc.ds = MAX_PT('alg_prd.src_feishu_shop_material_takedown_di')
        AND yc.on_21 = '延迟处理'
        AND tb2.last_modify_time = yc.on_2 --下架时间
        AND bm.store_code = yc.on_3 --门店名称
        AND tb2.material_code = yc.on_7 --物料编码
     )
    )
  AND is_type = '物料下架'
)
GROUP BY last_modify_time
      ,bm.store_code
      ,tb2.shop_name
      ,dish_list
      ,tb2.material_code
      ,tb2.material_name
      ,if_open
      ,if_replace_open
      ,cu.sap_code
      ,cs.task_config_status
      ,bom_name
      ,re_material_code
      ,re_material_name
      ,ma_type.parent_category_name --一级物料分类
      ,ma_type.category_name        --二级物料分类
      ,zs_type.direct_delivery_open_status
      ,area
      ,IF(tb.material_code IS NOT NULL,'是','否')
      ,IF(dish.dish_code IS NOT NULL,'是','否')
)
,mat_xj AS (
SELECT material_updown_type,
  MAX(last_modify_time) AS last_modify_time,
  store_code,
  MAX(store_name) AS store_name,
  WM_CONCAT(DISTINCT ',',dish_list) AS dish_list,
  material_code,
  MAX(material_name) AS material_name,
  MAX(if_open) AS if_open,
  MAX(if_replace_open) AS if_replace_open,
  MAX(is_open_material) AS is_open_material,
  MAX(task_config_status) AS task_config_status,
  MAX(bom_name) AS bom_name,
  re_material_code,
  MAX(re_material_name) AS re_material_name,
  parent_category_name,
  category_name,
  MAX(direct_delivery_open_status) AS direct_delivery_open_status,
  MAX(area) AS area,
  MAX(bp_if_open) AS bp_if_open,
  MAX(dish_is_sale) AS dish_if_sale
FROM zj
GROUP BY material_updown_type
        ,store_code
        ,material_code
        ,parent_category_name
        ,category_name
        ,re_material_code
)
INSERT OVERWRITE TABLE alg_prd.ads_open_material_off_di PARTITION (ds = '${bizdatehh}')
SELECT
  material_updown_type,
  last_modify_time,
  store_code,
  store_name,
  dish_list,
  material_code,
  material_name,
  if_open,
  if_replace_open,
  is_open_material,
  task_config_status,
  bom_name,
  re_material_code,
  re_material_name,
  parent_category_name,
  category_name,
  direct_delivery_open_status,
  area,
  bp_if_open,
  dish_if_sale    
  ,CASE 
   WHEN dish_if_sale = '否' THEN '不配置'
   WHEN parent_category_name NOT IN ('保鲜','果蔬','常温','冷冻','火锅底料','酒水','粮油干货') THEN '不配置'
   WHEN re_material_code IS NULL AND re_material_name IS NULL THEN '延迟处理'
   WHEN material_code IS NULL 
   AND ((material_name = '贡菜（%' AND (re_material_name LIKE '%贡菜段%' OR re_material_name LIKE '%贡菜粒%' OR re_material_name LIKE '%贡菜碎%'))
      OR (material_name = '贡菜段%' AND (re_material_name LIKE '贡菜（%' OR re_material_name LIKE '%贡菜粒%' OR re_material_name LIKE '%贡菜碎%'))
      OR (material_name = '%贡菜粒%' AND (re_material_name LIKE '%贡菜段%' OR re_material_name LIKE '贡菜（%')))
   THEN '不配置'
   WHEN if_open = '是' 
   AND re_material_code IS NOT NULL
   THEN '建议配置'
   WHEN if_open = '否' 
   AND re_material_code IS NOT NULL
   THEN '必须配置'
   END AS mat_status, --店物料处理状态
IF(
    EXISTS (
            SELECT 1 
            FROM alg_prd.src_jxc_scm_open_goods_shop_material_df y
            JOIN cmdm.dim_pub_store_basic AS st
              ON y.shop_id = st.pos_store_id
             AND st.ds = MAX_PT('cmdm.dim_pub_store_basic') 
            WHERE st.store_code = a.store_code 
              AND a.material_code = y.material_code 
              AND y.black_list_status = 1 
              AND y.deleted = 0 
              AND y.ds = MAX_PT('alg_prd.src_jxc_scm_open_goods_shop_material_df')
            ),'是','否'
) AS is_blacklist,
IF(
    EXISTS(SELECT 1 
            FROM alg_prd.src_scm_material_configuration_item_df AS xlt
            WHERE xlt.ds = MAX_PT('alg_prd.src_scm_material_configuration_item_df')
              AND a.material_code = xlt.material_code
              AND xlt.dr = 'N' and xlt.config_type = 'LABEL'
            ),'是','否'
) AS is_clutter --小料台
FROM mat_xj AS a
;
