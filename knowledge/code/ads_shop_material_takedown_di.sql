--@exclude_input=udi.ods_supc_gyl_t_base_organization_hh_df
--@exclude_input=alg_prd.src_jxc_scm_material_category_rel_df
--@exclude_input=alg_prd.ods_jxc_gyl_t_customer_product_rel_hf
--@exclude_input=cmdm.dim_pub_store_basic
--odps sql 
--********************************************************************--
--创建时间:2023-09-11 15:33:55
--创建者:孙文润 
--所属主题：(算法域)
--功能说明：（自动开货物料下架信息表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


WITH 
bm AS (
SELECT  pos_store_id
        ,store_code
        ,code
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
,customer_product_old AS (SELECT customer_code
              ,sap_code
              ,last_modify_time
              ,status
        FROM alg_prd.ods_jxc_gyl_t_customer_product_rel_hf AS a
        WHERE ds = MAX_PT ('alg_prd.ods_jxc_gyl_t_customer_product_rel_hf') 
          AND status = '1'
        )
,customer_product AS (
    SELECT customer_code
              ,sap_code
              ,last_modify_time
              ,status
              ,REPLACE(REPLACE(SUBSTR(last_modify_time,1,13),'-',''),' ','') AS todayhs
              --,row_number() OVER (PARTITION BY customer_code, sap_code ORDER BY last_modify_time DESC) AS rn
              ,CASE WHEN EXISTS(SELECT 1 
                                FROM customer_product_old AS old 
                                WHERE old.sap_code = a.sap_code 
                                  AND old.customer_code = a.customer_code)
                    THEN '单位下架' ELSE '物料下架' 
                END AS is_type
               ,a.unit_code
               ,a.unit_name
               ,a.sku_code
        FROM alg_prd.ods_jxc_gyl_t_customer_product_rel_hf AS a
        WHERE ds = MAX_PT ('alg_prd.ods_jxc_gyl_t_customer_product_rel_hf') 
            --AND NOT EXISTS(SELECT 1
            --                FROM alg_prd.ods_jxc_gyl_t_customer_product_rel_hf AS b
            --                WHERE b.ds = MAX_PT ('alg_prd.ods_jxc_gyl_t_customer_product_rel_hf') 
            --                  AND a.customer_code = b.customer_code
            --                  AND a.sap_code = b.sap_code
            --                  AND b.status = '1'
            --)
          --AND customer_code = '0N50001242'
          AND status <> '1'
          --AND customer_code = '0N50001722'
          --AND sap_code = '4701610'
        AND REPLACE(REPLACE(SUBSTR(last_modify_time,1,13),'-',''),' ','') >
            (SELECT MAX(todayhs) FROM alg_prd.ads_shop_material_takedown_di 
            WHERE ds = MAX_PT('alg_prd.ads_shop_material_takedown_di') 
            --WHERE ds = '2024042309'
            ) --这里需要填写新建的下架表
        )
--,customer_product AS 
--    (SELECT 
--         customer_code
--        ,sap_code
--        ,status
--        ,REPLACE(REPLACE(SUBSTR(last_modify_time,1,13),'-',''),' ','') AS todayhs
--        ,last_modify_time
--        FROM wx
--        WHERE status <> '1'
--        AND rn = 1
--        AND REPLACE(REPLACE(SUBSTR(last_modify_time,1,13),'-',''),' ','') >
--            (SELECT MAX(todayhs) FROM alg_prd.ads_shop_material_takedown_di WHERE ds = MAX_PT('alg_prd.ads_shop_material_takedown_di') ) --这里需要填写新建的下架表
--    )
,xj AS (
    SELECT bm.pos_store_id
        ,cu.sap_code AS material_code
        ,cu.todayhs
        ,cu.last_modify_time
        ,cu.is_type
        ,cu.unit_code
        ,cu.unit_name
        ,cu.sku_code
        ,cu.customer_code
        FROM customer_product  AS cu
        JOIN bm
        ON cu.customer_code = bm.code
)
-----开货配置店物料
,tb AS (SELECT  x.pos_store_id,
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
------门店区域BOM
,md AS (SELECT a.store_code,a.store_name,NVL(b.city_id,1) AS city_id,1 AS cou
         FROM cmdm.dim_pub_store_basic_lite a
         LEFT JOIN udi.ods_supply_td_shop_df AS b
            ON a.store_name = b.store_name
           AND b.ds = MAX_PT('udi.ods_supply_td_shop_df')
         WHERE a.ds = MAX_PT('cmdm.dim_pub_store_basic_lite')
           AND a.store_type = '大陆')
,dish AS (SELECT 
            store_code,dish_code,MAX(dish_name) AS dish_name
        FROM 
            cmdm.dim_itm_dish 
        WHERE
            ds = MAX_PT ('cmdm.dim_itm_dish')
        AND is_sale = 'Y'
        AND is_delete = 'N'
        GROUP BY 
            store_code,dish_code
        )
------损耗率
,loss AS (SELECT dish_code,material_code,MAX(loss_rate),ROUND(1/(1 - MAX(loss_rate)/100),2) AS loss_rate
                FROM udi.ods_chain_pro_dish_loss_record_df
               WHERE ds = '${bizdate}'
                 AND loss_rate > 0
                GROUP BY dish_code,material_code)
,m_list AS (
    SELECT a.pos_store_id,materia_relate_id,MAX(bom_name) AS bom_name
        ,b.material_code,material_name
        ,WM_CONCAT(distinct ',',a.dish_code ||':'||a.dish_name) AS dish_list
        ,WM_CONCAT(distinct ',',b.material_code||':'||NVL(material_name,'-') ||':'||a.dish_code ||':'||NVL(a.dish_name,'-')||':损耗率:'||NVL(loss.loss_rate,'-')) AS loss_ratio
        ,NVL(c.flag,0) AS flag
    FROM (SELECT d_bom.pos_store_id,d_bom.store_code,d_bom.store_old_code,bom_relate_id,dish.dish_code,dish.dish_name 
          FROM alg_prd.dwd_bom_relate_view_df AS d_bom
          LEFT JOIN dish
              ON d_bom.dish_code = dish.dish_code
          AND (d_bom.store_code = dish.store_code OR d_bom.store_old_code = dish.store_code)
          WHERE d_bom.ds = MAX_PT('alg_prd.dwd_bom_relate_view_df')
          ) a 
          INNER JOIN 
              (SELECT 
                  bom_relate_id,materia_relate_id,material_code,material_name,standard_name,standard_relate_id
                  ,stock_usage,stock_unit,stock_unit_code,dish_unicode,bom_name
                  ,priority
                  -- ,ROW_NUMBER() OVER(PARTITION BY dish_unicode,materia_relate_id ORDER BY CAST (priority AS INT) DESC) rn1
              FROM 
                  udi.src_aidish_pro_bom_stock_consume_df AS b
                  LEFT JOIN(
                            SELECT  relate_id
                                    ,MAX(material_name) AS bom_name
                            FROM    udi.src_ipms_pro_bom_material_df --bom物料集
                            WHERE   ds = '${bizdate}'
                            AND     dr = 'N'
                            GROUP BY relate_id
                        ) a
                    ON a.relate_id = b.materia_relate_id
              WHERE 
                  ds = '${bizdate}' AND status = 'Y' AND dr ='N'
              ) b
          ON  a.bom_relate_id = b.bom_relate_id
          LEFT JOIN loss
                 ON loss.dish_code = a.dish_code
                AND loss.material_code = b.material_code
          LEFT JOIN 
              (SELECT 
                  bm.pos_store_id
                 ,cu.sap_code AS material_code 
                 ,1 AS flag
              FROM 
                  customer_product_old AS cu
                JOIN bm
                ON cu.customer_code = bm.code
              GROUP BY bm.pos_store_id
                 ,cu.sap_code
              ) c
          ON  a.pos_store_id = c.pos_store_id
          AND b.material_code = c.material_code
    --WHERE a.rn = 1
    --AND a.store_code = '114672'
    GROUP BY a.pos_store_id,materia_relate_id,b.material_code,material_name,c.flag
)
,ma_list AS (
    SELECT a.pos_store_id
          ,a.materia_relate_id
          ,a.bom_name
          ,a.material_code
          ,a.material_name
          ,a.dish_list
          ,a.loss_ratio
          ,a.flag
          ,IF(tb.material_code IS NOT NULL,'是','否') AS if_open
          ,IF(b.material_code IS NOT NULL,'是','否') AS if_replace_open
    FROM m_list AS a
    LEFT JOIN tb 
      ON a.pos_store_id = tb.pos_store_id
     AND a.material_code = tb.material_code
    LEFT JOIN 
        (SELECT
            material_code,MAX(material_group_id) AS material_replace_code
        FROM alg_prd.src_jxc_scm_material_group_relation_df
        WHERE ds = MAX_PT ('alg_prd.src_jxc_scm_material_group_relation_df')
        AND dr = 'N'
        GROUP BY material_code
        ) b  
    ON  a.material_code = b.material_code
    WHERE a.flag = 1
)
INSERT OVERWRITE TABLE alg_prd.ads_shop_material_takedown_di PARTITION (ds = '${todayhs}')
SELECT tb.pos_store_id
      ,tb.shop_name
      ,tb.material_code
      ,tb.material_name
      ,xj.last_modify_time
      ,xj.todayhs
      ,GETDATE()
      ,m_list.dish_list --菜品信息
      ,m_list.bom_name  --物料集名称
      ,m_list.materia_relate_id
      ,xj.is_type       --下架类型
      ,xj.unit_code     --单位编码
      ,xj.unit_name     --单位名称
      ,xj.sku_code      --sku编码
      ,WM_CONCAT(distinct ',',m_list.loss_ratio) AS loss_ratio
      ,ar.area
      ,ma_list.material_code AS re_material_code
      ,ma_list.material_name AS re_material_name  --替换物料
      ,ma_list.if_open        --替换物料是否配置可智能开货
      ,ma_list.if_replace_open--替换物料是否配置可替换物料
FROM tb
JOIN xj
  ON tb.pos_store_id = xj.pos_store_id
 AND tb.material_code = xj.material_code
LEFT JOIN m_list
  ON tb.pos_store_id = m_list.pos_store_id
 AND tb.material_code = m_list.material_code
LEFT JOIN ma_list
  ON ma_list.materia_relate_id = m_list.materia_relate_id 
 AND ma_list.pos_store_id = tb.pos_store_id
 AND ma_list.material_code <> tb.material_code
LEFT JOIN udi.ods_chain_scm_white_shop_list_receive_df AS ar
  ON tb.shop_name = ar.shop_name
 AND ar.ds = MAX_PT('udi.ods_chain_scm_white_shop_list_receive_df')
WHERE tb.shop_name IN 
            (SELECT shop_name
                FROM alg_prd.src_jxc_scm_open_goods_shop_material_df
                WHERE ds = MAX_PT('alg_prd.src_jxc_scm_open_goods_shop_material_df')
                AND deleted = 0 
                group by shop_name
            )
  --AND tb.pos_store_id = '40AB75B88123DEC4000163E06628F000'
GROUP BY tb.pos_store_id
      ,tb.shop_name
      ,tb.material_code
      ,tb.material_name
      ,xj.last_modify_time
      ,xj.todayhs 
      ,m_list.materia_relate_id
      ,m_list.dish_list --菜品信息
      ,m_list.bom_name  --物料集名称
      ,xj.is_type
      ,xj.unit_code
      ,xj.unit_name
      ,xj.sku_code
      ,ar.area
      ,ma_list.material_code
      ,ma_list.material_name  --替换物料
      ,ma_list.if_open        --是否配置可智能开货
      ,ma_list.if_replace_open
;