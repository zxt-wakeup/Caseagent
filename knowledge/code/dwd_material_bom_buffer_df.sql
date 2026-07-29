--odps sql 
--********************************************************************--
--创建时间:2024-07-15 17:37:48
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


WITH  md AS (SELECT a.store_code,a.store_name,NVL(b.city_id,1) AS city_id,1 AS cou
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
    AND a.ds = '${bizdate}' 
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
    AND a.ds = '${bizdate}'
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
    AND a.ds = '${bizdate}'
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
)  ------BOM
,tb_fgd AS (SELECT store_code,dish_code,material_code,material_name,standard_name,stock_usage
                ,stock_unit_code,stock_unit --物料单位
                ,dish_unicode,standard_relate_id,materia_relate_id,priority
            FROM (SELECT a.store_code,a.dish_code,b.material_code,b.material_name,b.standard_name,b.stock_usage
                    ,b.stock_unit_code,b.stock_unit --物料单位
                    ,b.dish_unicode,b.standard_relate_id  ,materia_relate_id,priority
                    ,ROW_NUMBER() OVER(PARTITION BY a.store_code,dish_unicode,b.material_code ORDER BY CAST (b.stock_usage AS INT) DESC) rn1
                FROM 
                    (SELECT 
                        store_code,bom_relate_id,dish_code
                        ,ROW_NUMBER() OVER(PARTITION BY store_code,dish_code ORDER BY rn DESC) rn 
                    FROM 
                        d_bom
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
                AND a.rn = 1
                -- AND b.rn = 1
                )
    WHERE rn1 = 1)
,tb_dish AS (-----------------菜品分类与菜品拟合
            SELECT a.cur_day,weight,b.store_code,b.dish_unicode,2 AS flog
            FROM alg_prd.ods_forecast_store_manual_df AS a 
            JOIN ( SELECT a.store_code,a.dish_code,a.dish_unicode,fl.category_id
                        FROM cmdm.dim_itm_dish AS a
                        JOIN (SELECT store_code,dish_code,category_id
                                    FROM alg_prd.dwd_dish_basck_classify_df
                                    WHERE ds = MAX_PT('alg_prd.dwd_dish_basck_classify_df')
                                ) AS fl
                        ON a.store_code = fl.store_code
                        AND a.dish_code = fl.dish_code
                  WHERE ds = '${bizdate}'
                          --AND dish_code = '90001328'
                          AND is_delete = 'N' 
                          AND is_sale = 'Y'
                  GROUP BY a.store_code,a.dish_code,a.dish_unicode,fl.category_id
            ) AS b
            ON a.store_code = b.store_code
            AND a.code = b.category_id
            WHERE a.ds = '${bizdate}'
              AND a.type = 'dish_type'
            UNION ALL
            SELECT a.cur_day,weight,b.store_code,b.dish_unicode,1 AS flog
            FROM alg_prd.ods_forecast_store_manual_df AS a 
            JOIN ( SELECT a.store_code,a.dish_code,a.dish_unicode,fl.category_id
                        FROM cmdm.dim_itm_dish AS a
                        JOIN (SELECT store_code,dish_code,category_id
                                    FROM alg_prd.dwd_dish_basck_classify_df
                                    WHERE ds = MAX_PT('alg_prd.dwd_dish_basck_classify_df')
                                ) AS fl
                        ON a.store_code = fl.store_code
                        AND a.dish_code = fl.dish_code
                   WHERE ds = '${bizdate}'
                           --AND dish_code = '90001328'
                           AND is_delete = 'N' 
                           AND is_sale = 'Y'
                   GROUP BY a.store_code,a.dish_code,a.dish_unicode,fl.category_id
            ) AS b
            ON a.store_code = b.store_code
            AND a.code = b.dish_code 
            WHERE a.ds = '${bizdate}'
            AND a.type = 'dish'
) 
,tb1_dish AS (
        SELECT cur_day
            ,weight
            ,store_code
            ,dish_unicode
            ,flog
            ,row_number() OVER (PARTITION BY store_code,cur_day,dish_unicode ORDER BY flog ASC) AS rn
        FROM tb_dish
        WHERE cur_day >= '${bizdate}'
)
,tb2_dish AS (
    SELECT store_code
      ,dish_unicode
      ,cur_day
      ,weight
    FROM tb1_dish
    WHERE rn = 1
)
,tb_mt AS (
        SELECT a.store_code
            ,b.material_code
            ,a.cur_day
            ,a.weight
            ,2 AS flog
        FROM (SELECT store_code
                    ,cur_day
                    ,weight
                    ,code AS parent_category_id
                    ,'1' AS flog
                FROM alg_prd.ods_forecast_store_manual_df 
                WHERE ds = '${bizdate}'
                AND type = 'material_type') AS a
        JOIN (SELECT parent_category_id
                    ,material_code
                    ,'1' AS flog
            FROM alg_prd.ads_jxc_material_grading_df 
            WHERE ds = MAX_PT('alg_prd.ads_jxc_material_grading_df ')
            ) AS b
        ON a.flog = b.flog
        AND a.parent_category_id = b.parent_category_id
        UNION ALL 
        SELECT a.store_code
            ,b.material_code
            ,a.cur_day
            ,a.weight
            ,1 AS flog
        FROM (SELECT store_code
                    ,cur_day
                    ,weight
                    ,code AS material_code
                    ,'1' AS flog
                FROM alg_prd.ods_forecast_store_manual_df
                WHERE ds = '${bizdate}'
                AND type = 'material') AS a
        JOIN (SELECT parent_category_id
                    ,material_code
                    ,'1' AS flog
            FROM alg_prd.ads_jxc_material_grading_df 
            WHERE ds = MAX_PT('alg_prd.ads_jxc_material_grading_df ')
            ) AS b
        ON a.flog = b.flog
        AND a.material_code = b.material_code
)
-------------物料分类与物料拟合
,tb1_mt AS (
        SELECT cur_day
            ,weight
            ,store_code
            ,material_code
            ,flog
            ,row_number() OVER (PARTITION BY store_code,cur_day,material_code ORDER BY flog ASC) AS rn
        FROM tb_mt
        WHERE cur_day >= '${bizdate}'
)
,tb2_mt AS (
    SELECT store_code
      ,material_code
      ,cur_day
      ,weight
    FROM tb1_mt
    WHERE rn = 1
)
INSERT OVERWRITE TABLE  alg_prd.dwd_dishnew_bom_material_df PARTITION (ds='${bizdate}')
SELECT
  tb_fgd.store_code,
  tb_fgd.material_code,
  MAX(tb_fgd.material_name) AS material_name,
  NULL AS is_type,
  '1' AS if_buffer
FROM tb_fgd
WHERE (
    ----------1.门店属于buffer
    tb_fgd.store_code IN (SELECT b.store_code
                          FROM alg_prd.ods_forecast_table_manual_df AS b
                          WHERE b.ds = '${bizdate}'
                            AND b.cur_day >= '${today_1}'
                            AND b.is_er >= 'Y'
                            )
    OR  
    ----------2.门店菜品属于buffer
    EXISTS(SELECT 1 
            FROM tb2_dish
           WHERE tb_fgd.store_code = tb2_dish.store_code
             AND tb_fgd.dish_unicode = tb2_dish.dish_unicode)
    OR  
    ----------2.门店物料属于buffer
    EXISTS(SELECT 1 
            FROM tb2_mt
           WHERE tb_fgd.store_code = tb2_mt.store_code
             AND tb_fgd.dish_unicode = tb2_mt.material_code
    )
)
GROUP BY tb_fgd.store_code,tb_fgd.material_code
;

