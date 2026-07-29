--odps sql 
--********************************************************************--
--创建时间:2025-11-25 17:19:59
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;



WITH cou AS (SELECT --全国
        bom_relate_id,dish_code
    FROM 
        udi.src_aidish_pro_bom_area_df AS a
    WHERE a.area_type = 1
    AND a.ds = '${bizdate}'
    AND a.change_status = "1" 
    --AND a.nation_code = 'CN'
    AND channel_code IN ('POS','SFWM')
    AND a.dr ='N')
,order AS
    (SELECT 
        b.sap_product_code AS material_code
        ,MAX(a.create_time) AS last_order_time
    FROM 
        (SELECT  
            order_code,customer_code,create_time 
        FROM udi.ods_supc_gyl_t_hi_order_hh_df 
        WHERE ds= MAX_PT ('udi.ods_supc_gyl_t_hi_order_hh_df')
        AND hh IN  (SELECT MAX(hh) FROM udi.ods_supc_gyl_t_hi_order_hh_df WHERE ds = MAX_PT ('udi.ods_supc_gyl_t_hi_order_hh_df'))
        ) a 
    INNER JOIN 
        (SELECT  
            order_code,sap_product_code  
        FROM  udi.ods_supc_gyl_t_hi_order_item_hh_df 
        WHERE ds= MAX_PT ('udi.ods_supc_gyl_t_hi_order_item_hh_df')
        AND hh IN  (SELECT MAX(hh) FROM udi.ods_supc_gyl_t_hi_order_item_hh_df WHERE ds = MAX_PT ('udi.ods_supc_gyl_t_hi_order_item_hh_df'))
        ) b 
    ON a.order_code = b.order_code
    GROUP BY b.sap_product_code
    )
--关联出BOM和物料扣减用量
,px AS (    
SELECT a.dish_code
      ,b.materia_relate_id
      ,b.material_code
      ,b.material_name
      ,b.dish_unicode
      ,b.standard_name
      ,b.stock_usage
      ,b.stock_unit
      ,ROW_NUMBER() OVER (PARTITION BY a.dish_code,b.dish_unicode,b.materia_relate_id ORDER BY NVL(order.last_order_time,'1900-01-01 00:00:00') DESC) rn 
FROM cou AS a
INNER JOIN 
    (SELECT 
        bom_relate_id,materia_relate_id,material_code,material_name,standard_name,standard_relate_id
        ,stock_usage,stock_unit,stock_unit_code,dish_unicode
        ,priority
        -- ,ROW_NUMBER() OVER(PARTITION BY dish_unicode,materia_relate_id ORDER BY CAST (priority AS INT) DESC) rn1
    FROM 
        udi.src_aidish_pro_bom_stock_consume_df a
    WHERE 
        ds = '${bizdate}' AND status = 'Y' AND dr ='N'
    ) b
ON  a.bom_relate_id = b.bom_relate_id
JOIN order
  ON b.material_code = order.material_code
)
,ma AS (
    SELECT a.dish_code
      ,a.materia_relate_id
      ,a.material_code
      ,a.material_name
      ,a.dish_unicode
      ,a.standard_name
      ,a.stock_usage
      ,a.stock_unit
    FROM px AS a
    WHERE rn = 1
)
,tb AS (
    SELECT MAX(ds) AS m_ds
    FROM udi.src_aidish_pro_dish_df  
    WHERE ds < MAX_PT('udi.src_aidish_pro_dish_df')
    AND shop_id IS NULL
    AND dr = 'N'
    AND mainland_sell_status = '2'
)
,tb2 AS (
    SELECT dish_code
    FROM udi.src_aidish_pro_dish_df
    WHERE ds = (SELECT m_ds FROM tb)
    AND shop_id IS NULL
    AND dr = 'N'
    AND mainland_sell_status = '2'
)
,tb_sf AS (
    SELECT MAX(ds) AS m_ds
    FROM alg_prd.src_ipms_third_party_dish_df
    WHERE ds < MAX_PT('alg_prd.src_ipms_third_party_dish_df')
    AND shop_id IS NULL
    AND dr = 'N'
)
,tb2_sf AS (
    SELECT dish_code
    FROM alg_prd.src_ipms_third_party_dish_df
    WHERE ds = (SELECT m_ds FROM tb_sf)
    AND shop_id IS NULL
    AND dr = 'N'
)
,w_z AS (
    SELECT '海底捞' AS brand_name
          ,'堂食' AS type_name
          ,dish_code
          ,dish_name
          ,dish_short_code AS dish_unicode
          ,CAST(from_unixtime(CAST(modify_time/1000 AS  BIGINT))AS STRING) AS modify_time
FROM udi.src_aidish_pro_dish_df AS a
WHERE ds = MAX_PT('udi.src_aidish_pro_dish_df')
  AND shop_id IS NULL
  AND dr = 'N'
  AND mainland_sell_status = '2'
  AND LENGTH(dish_code) <= 8 --排除套餐
  AND NOT EXISTS(SELECT 1
                  FROM tb2 AS b
                  WHERE a.dish_code = b.dish_code
                  )
  AND NOT EXISTS(SELECT 1
                  FROM alg_prd.dwd_dish_basck_classify_df AS b 
                  WHERE a.dish_code = b.dish_code
                    AND b.ds = MAX_PT('alg_prd.dwd_dish_basck_classify_df')
                    AND b.category_name = '套餐'
                  )
UNION ALL
SELECT '海底捞' AS brand_name
      ,'外卖' AS type_name
      ,dish_code
      ,dish_name
      ,'' AS dish_unicode
      ,CAST(updated_time AS STRING) AS modify_time
FROM alg_prd.src_ipms_third_party_dish_df AS a
WHERE ds = MAX_PT('alg_prd.src_ipms_third_party_dish_df')
  AND shop_id IS NULL
  AND LENGTH(dish_code) <= 8 --排除套餐
  AND a.dr = 'N'
  AND a.is_takeout = 'Y'
  AND NOT EXISTS(SELECT 1
                  FROM tb2_sf AS b
                  WHERE a.dish_code = b.dish_code
                  )
  AND NOT EXISTS(SELECT 1
                  FROM alg_prd.dwd_dish_basck_classify_df AS b 
                  WHERE a.dish_code = b.dish_code
                    AND b.ds = MAX_PT('alg_prd.dwd_dish_basck_classify_df')
                    AND b.category_name = '套餐'
                  )
)
-----开货配置店物料
,znmat AS (SELECT  x.material_code,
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
                    --x.pos_store_id,
                    --x.shop_name,
                    x.material_code,
                    z.material_name
)
,oa AS (
    SELECT dish_code,MAX(creator_name) AS creator_name
    FROM udi.src_ipms_wf_task_record_di
    WHERE ds = MAX_PT('udi.src_ipms_wf_task_record_di')
    GROUP BY dish_code
)
INSERT INTO alg_prd.ads_ipms_pro_dish_diff_df PARTITION (ds = '${today}')
SELECT w_z.brand_name
      ,w_z.type_name
      ,IF(znmat.material_code IS NOT NULL,'是','否') AS if_open
      ,w_z.dish_code
      ,w_z.dish_unicode
      ,w_z.dish_name
      ,ma.material_code
      ,ma.material_name
      ,ma.standard_name
      ,ma.stock_usage
      ,ma.stock_unit
      ,w_z.modify_time
      ,oa.creator_name
FROM w_z
LEFT JOIN ma 
  ON w_z.dish_code = ma.dish_code
 AND w_z.dish_unicode = ma.dish_unicode
LEFT JOIN oa 
  ON w_z.dish_code = oa.dish_code
LEFT JOIN znmat --智能物料菜品（是&否）
  ON ma.material_code = znmat.material_code
WHERE brand_name = '海底捞'
  AND type_name = '堂食'
UNION ALL 
SELECT w_z.brand_name
      ,w_z.type_name
      ,IF(znmat.material_code IS NOT NULL,'是','否') AS if_open
      ,w_z.dish_code
      ,w_z.dish_unicode
      ,w_z.dish_name
      ,ma.material_code
      ,ma.material_name
      ,ma.standard_name
      ,ma.stock_usage
      ,ma.stock_unit
      ,w_z.modify_time
      ,oa.creator_name
FROM w_z
LEFT JOIN ma 
  ON w_z.dish_code = ma.dish_code
LEFT JOIN oa 
  ON w_z.dish_code = oa.dish_code
LEFT JOIN znmat --智能物料菜品（是&否）
  ON ma.material_code = znmat.material_code
WHERE brand_name = '海底捞'
  AND type_name = '外卖'
;