--odps sql 
--********************************************************************--
--创建时间:2024-12-06 19:29:15
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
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
                WHERE   ds = MAX_PT('udi.ods_supc_gyl_t_base_organization_hh_df')
                AND     hh = (
                            SELECT  MAX(CAST(hh AS INT))
                            FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                            WHERE   ds = MAX_PT('udi.ods_supc_gyl_t_base_organization_hh_df')
                        ) 
            ) b
ON      a.sap_store_id = sap_code
WHERE   ds = MAX_PT('cmdm.dim_pub_store_basic')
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
,st AS (
    SELECT --门店
        md.store_code,md.store_name,bom_relate_id,dish_code
        ,3 AS rn --将门店级别设置为3
    FROM 
        udi.src_aidish_pro_bom_area_df AS a --bom区域
    JOIN md
    ON a.area_name = md.store_name
    WHERE a.area_type = 3 --在BOM区域表中查找出门店级别
    AND a.ds = MAX_PT('udi.src_aidish_pro_bom_area_df')
    AND a.change_status = "1" 
    --AND a.nation_code = 'CN'
    AND channel_code = 'POS'
    AND a.dr ='N')
,ct AS (SELECT --城市
        md.store_code,bom_relate_id,dish_code
        ,2 AS rn
    FROM 
        udi.src_aidish_pro_bom_area_df AS a
    JOIN md
    ON a.area_code = md.city_id
    WHERE a.area_type = 2
    AND a.ds = MAX_PT('udi.src_aidish_pro_bom_area_df')
    AND a.change_status = "1" 
    --AND a.nation_code = 'CN'
    AND channel_code = 'POS'
    AND a.dr ='N')
,cou AS (SELECT --全国
        md.store_code,bom_relate_id,dish_code
        ,1 AS rn 
    FROM 
        udi.src_aidish_pro_bom_area_df AS a
    JOIN md
    ON IF(a.area_code = '',1,1) = md.cou
    WHERE a.area_type = 1
    AND a.ds = MAX_PT('udi.src_aidish_pro_bom_area_df')
    AND a.change_status = "1" 
    --AND a.nation_code = 'CN'
    AND channel_code = 'POS'
    AND a.dr ='N')
,d_bom AS (
    SELECT store_code,bom_relate_id,dish_code,rn FROM st --门店
    UNION ALL
    SELECT store_code,bom_relate_id,dish_code,rn FROM ct
    UNION ALL
    SELECT store_code,bom_relate_id,dish_code,rn FROM cou
)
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
,m_list AS (
    SELECT st.pos_store_id,materia_relate_id,MAX(bom_name) AS bom_name
        ,b.material_code,material_name
        ,WM_CONCAT(distinct ',',a.dish_code ||':'||a.dish_name) AS dish_list
    FROM (SELECT d_bom.store_code,bom_relate_id,d_bom.dish_code,dish.dish_name
              ,ROW_NUMBER() OVER(PARTITION BY d_bom.store_code,d_bom.dish_code ORDER BY rn DESC) rn 
          FROM d_bom
          LEFT JOIN dish
              ON d_bom.dish_code = dish.dish_code
          AND d_bom.store_code = dish.store_code
          ) a 
          JOIN cmdm.dim_pub_store_basic AS st
          ON a.store_code = st.store_code
          AND st.ds = max_pt('cmdm.dim_pub_store_basic') 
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
                            WHERE   ds = MAX_PT('udi.src_ipms_pro_bom_material_df')
                            AND     dr = 'N'
                            GROUP BY relate_id
                        ) a
                    ON a.relate_id = b.materia_relate_id
              WHERE 
                  ds = MAX_PT('udi.src_aidish_pro_bom_stock_consume_df') AND status = 'Y' AND dr ='N'
              ) b
          ON  a.bom_relate_id = b.bom_relate_id
    WHERE a.rn = 1
    AND (NOT EXISTS(
            SELECT 1
            FROM alg_prd.dwd_dish_basck_classify_df AS b
            WHERE ds = MAX_PT('alg_prd.dwd_dish_basck_classify_df')
            AND category_id IN ('47','34','41','44','43','45','42')
            AND a.store_code = b.store_code
            AND a.dish_code = b.dish_code
            )
        OR a.dish_code IN ( SELECT split_part(txzt_text,',',2,2) AS dish_code 
                            FROM (
                                (SELECT REPLACE(REPLACE(REPLACE(REPLACE(txzt_text,'[',''),'\'',''),']',''),' ','') AS txzt_text
                                FROM alg_prd.src_forecast_special_dish_type_df 
                                WHERE ds = MAX_PT('alg_prd.src_forecast_special_dish_type_df') )
                            )
        )
    )
    --AND a.store_code = '114672'
    GROUP BY st.pos_store_id,materia_relate_id,b.material_code,material_name
) 
INSERT OVERWRITE TABLE alg_prd.ads_alg_materia_relate_di PARTITION (ds = '${todayhs}')
SELECT pos_store_id AS shopid
      ,materia_relate_id
      ,bom_name
      ,material_code
      ,material_name
      ,dish_list
FROM m_list
WHERE dish_list IS NOT NULL
;