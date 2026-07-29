--odps sql 
--********************************************************************--
--创建时间:2026-01-15 17:21:44
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;



INSERT OVERWRITE TABLE alg_prd.ods_jxc_gyl_t_customer_product_rel_hf_list PARTITION (ds = '${todayhh}')
SELECT 
    id,
    corp_code,
    customer_code,
    source_code,
    sku_code,
    spu_code,
    storage_type,
    storage_code,
    is_default,
    min_quantity,
    creator,
    create_time,
    last_modifier,
    last_modify_time,
    status,
    category_third_id,
    sku_name,
    sku_type,
    sap_code,
    unit_name,
    unit_code,
    sku_specs,
    sku_name_py_full,
    sku_name_py_short,
    business_type,
    tag,
    tenant_code,
    instance_code,
    supply_tenant_code,
    supply_instance_code,
    etl_time,
        limit_quantity_day,
        limit_quantity_end_date
FROM alg_prd.ods_jxc_gyl_t_customer_product_rel_hf
WHERE ds = MAX_PT('alg_prd.ods_jxc_gyl_t_customer_product_rel_hf')
  AND status = '1'
;
 
WITH bm AS (
        SELECT  pos_store_id
                ,store_code
                ,store_name
                ,code
        FROM    argo_2.ads_algo_gyl_base_organization_day_df a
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
        WHERE   ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
)
,md AS (SELECT a.store_code,a.store_name,NVL(b.city_id,1) AS city_id,1 AS cou
         FROM argo_2.ads_algo_gyl_base_organization_day_df a
         LEFT JOIN udi.ods_supply_td_shop_df AS b
            ON a.store_name = b.store_name
           AND b.ds = MAX_PT('udi.ods_supply_td_shop_df')
         WHERE a.ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
           --AND a.store_type = '大陆'
           )
----限制智能开货门店
,tb AS (SELECT  x.pos_store_id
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
                    x.pos_store_id 
)
,st_1 AS 
(
    SELECT  store_code
            ,store_name
            ,pos_store_id AS shop_id
            ,sap_store_id
            ,code AS customer_code
            ,ds
            ,'X' AS link_flag
    FROM    argo_2.ads_algo_gyl_base_organization_day_df a
    LEFT JOIN   (
                    SELECT  code
                            ,sap_code
                    FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                    WHERE   ds = '${today}'
                    AND     hh = (
                                SELECT  MAX(CAST(hh AS INT))
                                FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                                WHERE   ds = '${today}'
                            ) 
                ) b
    ON      a.sap_store_id = sap_code
    WHERE   ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
) --近三日开货门店
,open AS 
(
    SELECT b.sap_product_code
          ,SUBSTR(WM_CONCAT(DISTINCT ',',a.order_owner_short_name),1,100) AS order_owner_short_name
    FROM    (
            SELECT  order_code
                    ,customer_code
                    ,create_time
                    ,order_owner_short_name
                    ,TO_CHAR(create_time,'yyyymmdd') AS order_data
                    ,order_status
            FROM    udi.ods_supc_gyl_t_hi_order_hh_df
            WHERE   ds = '${today}'
            AND     hh = (
                        SELECT  MAX(CAST(hh AS INT))
                        FROM    udi.ods_supc_gyl_t_hi_order_hh_df
                        WHERE   ds = '${today}'
                    ) 
            AND     order_status <> 'cancel'
            AND REPLACE(SUBSTR(create_time,1,10),'-','') >= '${bizdate_2}'
            ) a
    INNER JOIN  (
                SELECT  order_code
                        ,sap_product_code
                        ,product_name
                        ,gaia_product_code
                        ,cancel_person
                        ,cancel_reason -- ,nvl(real_ship_num,order_num) as real_ship_num,unit_no          
                FROM    udi.ods_supc_gyl_t_hi_order_item_hh_df
                WHERE   ds = '${today}'
                AND     hh = (
                            SELECT  MAX(CAST(hh AS INT))
                            FROM    udi.ods_supc_gyl_t_hi_order_item_hh_df
                            WHERE   ds = '${today}'
                        ) 
                AND     item_status <> 'cancel' --取消订单
                ) b
    ON      a.order_code = b.order_code 
    JOIN st_1
      ON a.customer_code = st_1.customer_code
    JOIN tb
      ON tb.pos_store_id = st_1.shop_id
    GROUP BY b.sap_product_code
)
------非锅底类菜品
,tb_fgd AS (
        SELECT material_code,dish_code
            FROM (SELECT a.store_code,a.dish_code,b.material_code,b.material_name,b.standard_name,b.stock_usage
                    ,b.stock_unit_code,b.stock_unit --物料单位
                    ,b.dish_unicode,b.standard_relate_id  ,materia_relate_id,priority
                    ,ROW_NUMBER() OVER(PARTITION BY a.store_code,dish_unicode,b.material_code ORDER BY CAST (b.stock_usage AS INT) DESC) rn1
                FROM 
                    (SELECT pos_store_id,
                        store_code,
                        bom_relate_id,
                        dish_code
                    FROM argo_2.dwd_bom_relate_view_df
                    where ds = MAX_PT('argo_2.dwd_bom_relate_view_df')
                    ) a 
                INNER JOIN 
                    (SELECT 
                        bom_relate_id,materia_relate_id,material_code,material_name,standard_name,standard_relate_id
                        ,stock_usage,stock_unit,stock_unit_code,dish_unicode
                        ,priority
                        -- ,ROW_NUMBER() OVER(PARTITION BY dish_unicode,materia_relate_id ORDER BY CAST (priority AS INT) DESC) rn1
                    FROM 
                        udi.src_aidish_pro_bom_stock_consume_df 
                    WHERE 
                        ds = '${bizdate}' AND status = 'Y' AND dr ='N'
                    ) b
                ON  a.bom_relate_id = b.bom_relate_id
                -- AND b.rn = 1
                )
    WHERE rn1 = 1
    GROUP BY material_code,dish_code)
,tb_fgd_new AS (
    SELECT tb_fgd.material_code,WM_CONCAT(',',tb_fgd.dish_code||NVL(dish.dish_name,'')) AS dish_list
    FROM tb_fgd
    LEFT JOIN (SELECT dish_code,MAX(dish_name) AS dish_name
               FROM (
                   SELECT dish_code,MAX(dish_name) AS dish_name
                    FROM cmdm.dim_itm_dish 
                    WHERE ds = MAX_PT('cmdm.dim_itm_dish')
                    GROUP BY dish_code
                    UNION 
                    SELECT dish_code,MAX(dish_name) AS dish_name
                    FROM argo_2.ads_yc_store_dish_df
                    WHERE ds = MAX_PT('argo_2.ads_yc_store_dish_df')
                    GROUP BY dish_code
                )
              GROUP BY dish_code
              ) AS dish
          ON tb_fgd.dish_code = dish.dish_code
    GROUP BY tb_fgd.material_code
)
,customer_product_old AS (
        SELECT customer_code
              ,sap_code
              ,last_modify_time
              ,status
        FROM alg_prd.ods_jxc_gyl_t_customer_product_rel_hf_list AS a
        WHERE ds = (SELECT MAX(ds) AS ds
                    FROM alg_prd.ods_jxc_gyl_t_customer_product_rel_hf_list
                    WHERE ds <MAX_PT('alg_prd.ods_jxc_gyl_t_customer_product_rel_hf_list'))
          AND status = '1'
        )
,customer_product AS (
    SELECT customer_code
              ,sap_code
              ,sku_name
              ,last_modify_time
              ,status
        FROM alg_prd.ods_jxc_gyl_t_customer_product_rel_hf_list AS a
        WHERE ds = MAX_PT('alg_prd.ods_jxc_gyl_t_customer_product_rel_hf_list')
          AND status = '1'
          AND NOT EXISTS(
                SELECT 1
                FROM customer_product_old AS b
                WHERE a.customer_code = b.customer_code
                  AND a.sap_code = b.sap_code
          )
        )
,tb_dish AS (SELECT REPLACE(REPLACE(REPLACE(REPLACE(txzt_text,'[',''),'\'',''),']',''),' ','') AS txzt_text
              FROM alg_prd.src_feishu_mat_list_di 
             WHERE ds = MAX_PT('alg_prd.src_feishu_mat_list_di'))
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
INSERT OVERWRITE TABLE alg_prd.ads_shop_material_list_di PARTITION (ds = '${todayhh}')
    SELECT bm.pos_store_id
          ,bm.store_name
          ,cu.sap_code AS material_code
          ,cu.sku_name AS material_name
          ,cu.last_modify_time  --最后修改时间
          ,tb_fgd_new.dish_list
          ,yc.brand_name --新增品牌名称
          ,IF(znmat.material_code IS NOT NULL,'是','否') AS if_open --是否智能物料
          ,IF(EXISTS(SELECT 1 
                FROM alg_prd.src_scm_material_configuration_item_df AS xlt
                WHERE xlt.ds = MAX_PT('alg_prd.src_scm_material_configuration_item_df')
                AND cu.sap_code = xlt.material_code
                AND xlt.dr = 'N' and xlt.config_type = 'LABEL'
                AND xlt.config_value = 'WASTAGE'
                ),'消耗品','') AS if_consume --物料标签
          ,NVL(t.parent_category_name,'请配置主数据') AS parent_category_name   --一级分类
          ,NVL(t.category_name,'请配置主数据') AS category_name  --二级分类
          ,open.order_owner_short_name  --开货门店
          ,IF( bm.pos_store_id IN (SELECT pos_store_id FROM tb),'是','否') AS if_znkh
        FROM customer_product  AS cu
        JOIN bm
          ON cu.customer_code = bm.code
        LEFT JOIN udi.src_supply_td_shop_hf AS yc
          ON yc.pt = MAX_PT('udi.src_supply_td_shop_hf')
         AND yc.shop_id = bm.pos_store_id
        LEFT JOIN tb_fgd_new
            ON cu.sap_code = tb_fgd_new.material_code
        LEFT JOIN znmat --智能物料菜品（是&否）
          ON cu.sap_code = znmat.material_code
        LEFT JOIN (
            SELECT material_code
                  ,MAX(category_name) AS category_name
                  ,MAX(parent_category_name) AS parent_category_name
            FROM udi.ods_chain_scm_material_category_rel_df
            WHERE ds = MAX_PT('udi.ods_chain_scm_material_category_rel_df')
            GROUP BY material_code
        ) AS t
          ON cu.sap_code = t.material_code
        LEFT JOIN open
          ON cu.sap_code = open.sap_product_code
        WHERE NOT EXISTS(SELECT 1
                       FROM tb_dish
                       WHERE split_part(tb_dish.txzt_text,',',1) = cu.sap_code
                        )
;
