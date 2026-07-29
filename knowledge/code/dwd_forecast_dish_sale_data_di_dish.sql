--@exclude_input=udi.ods_ikms_dish_standard_rel_df
--@exclude_input=udi.ods_ikms_dish_material_rel_df
--@exclude_input=udi.ods_supply_td_shop_df
--@exclude_input=cmdm.dim_pub_store_basic_lite
--@exclude_input=alg_prd.ads_forecast_dish_sale_evaluation_di
--@exclude_input=alg_prd.dws_forecast_dish_sale_result_di
--odps sql 
--********************************************************************--
--创建时间:2023-06-30 16:11:35
--创建者:孙文润 
--所属主题：(进销存)
--功能说明：（菜品_非锅底 转换分支）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;



WITH 
------门店区域BOM
md AS (SELECT a.store_code,a.pos_store_id,a.store_name,NVL(b.city_id,1) AS city_id,1 AS cou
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
    ON a.area_code = md.pos_store_id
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
)
------损耗率
,loss AS (SELECT dish_code,material_code,MAX(loss_rate),ROUND(1 - MAX(loss_rate)/100,2) AS loss_rate
                FROM udi.ods_chain_pro_dish_loss_record_df
               WHERE ds = MAX_PT('udi.ods_chain_pro_dish_loss_record_df')
                 AND loss_rate > 0
                 AND dr = 'N'
                GROUP BY dish_code,material_code)

------优先级
, priority AS (
    SELECT store_code,material_code,dish_unicode,materia_relate_id 
        FROM alg_prd.dwd_material_relate_priority_df
    WHERE ds = MAX_PT ("alg_prd.dwd_material_relate_priority_df")
    AND rn = 1
)
,table2 as (SELECT
  id,
  relate_id,
  bom_relate_id,
  material_name,
  material_code,
  updated_name,
  updated_time,
  updated_code,
  dr,
  change_status,
  channel_code,
  taste_relate_id,
  bom_material_type,
  deduct_id,
  ds
 FROM udi.src_pos_pro_bom_material_df
 WHERE ds = '${bizdate}' 
 and dr = 'Y'
)

------非锅底类菜品
,tb_fgd AS (
    SELECT store_code,dish_code,material_code,material_name,standard_name,stock_usage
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
                        udi.src_aidish_pro_bom_stock_consume_df a
                    WHERE 
                        ds = '${bizdate}' AND status = 'Y' AND dr ='N'
                        and not EXISTS  (
                        select 1 from table2
                        where a.materia_relate_id = table2.relate_id
                        )
                    ) b
                ON  a.bom_relate_id = b.bom_relate_id
                AND a.rn = 1
                -- AND b.rn = 1
                )
    WHERE rn1 = 1
    )
,fgd AS (
    SELECT  store_code                --门店编码
                --,a.dish_unicode
                ,material_code       --物料编码
                ,MAX(material_name) AS material_name     --物料名称
                ,material_base_unit_code               --库存名称
                ,adb_time AS biz_date                  --销售日
                --,forecast_qty
                --,tb.stock_usage
                ,CAST (
                        SUM(IF(NVL(forecast_qty,0.01)>=0,NVL(forecast_qty,0.01),0.01) * NVL(stock_usage,0)) * IF(NVL(MAX(unit_denominator),0)=0,0,NVL(MAX(unit_molecule),0)/MAX(unit_denominator))AS FLOAT) AS forecast_qty --预测量
                ,version AS forecast_version --版本
                ,'final'  AS source            --来源
                ,ds      AS calc_date        --计算日
                ,GETDATE() AS etl_time         --数据时间
            FROM (SELECT 
    a.store_code,tb2.material_code,tb2.material_name,c.material_base_unit_code,a.adb_time
    ,ROUND(forecast_qty / NVL(loss.loss_rate,1),2) AS forecast_qty
    ,tb2.stock_usage,c.unit_denominator,c.unit_molecule,a.version,j.ds
FROM
( SELECT a.store_code            --门店编码
                        ,REPLACE(a.dish_unicode,'pg_','') AS dish_unicode
                        ,adb_time
                        ,dish_code
                        ,SUM(IF(a.dish_type_children_code = '4567',forecast_qty*1.03,forecast_qty)) AS forecast_qty
                        --,SUM(forecast_qty) AS forecast_qty
                        ,version
                        ,ds
                    FROM alg_prd.ads_forecast_dish_sale_evaluation_di AS a 
                    WHERE ds > '${bizdate}'
                    AND ds <= '${bizdate_8}'
                    AND model = 'final'
                    AND a.dish_unicode NOT IN ('1007115')
                    AND dish_type_children_code <> '19999'
                    AND replace(a.dish_unicode,'pg_','') not in (select dish_unicode from alg_prd.ads_forecast_dish_sale_evaluation_di WHERE ds > '${bizdate}'
                                                                AND ds <= '${bizdate_8}'
                                                                AND model = 'final'
                                                                AND dish_type_children_code = '19999'
                                                                GROUP BY 
                                                                dish_unicode
                                                            )
                    AND NOT EXISTS(SELECT 1 --排除掉虎皮凤爪 选择口味的店
                                    FROM alg_prd.ads_pot_dish_month_ratio_di AS kw
                                    WHERE kw.ds = '${bizdate}'
                                      AND kw.dish_unicode = '1002416'
                                      AND kw.dish_unicode = a.dish_unicode
                                      AND kw.store_code = a.store_code
                        )
                    GROUP BY a.store_code,REPLACE(a.dish_unicode,'pg_',''),dish_code,adb_time,version,ds) AS a
            LEFT JOIN tb_fgd AS tb2 
             ON a.dish_unicode = tb2.dish_unicode
            AND a.store_code = tb2.store_code
            LEFT JOIN loss
             ON loss.dish_code = a.dish_code
            AND loss.material_code = tb2.material_code
            JOIN (SELECT forecast_date,ds
                        FROM (SELECT forecast_date,ds,ROW_NUMBER() OVER(PARTITION BY forecast_date ORDER BY ds DESC) rn1
                            FROM alg_prd.dws_forecast_dish_sale_result_di
                            WHERE ds = MAX_PT('alg_prd.dws_forecast_dish_sale_result_di')
                            AND forecast_date > '${bizdate}'
                            AND forecast_date <= '${bizdate_8}'
                            group by forecast_date,ds)
                        WHERE rn1 = 1) AS j
            ON j.forecast_date = a.ds
            --JOIN udi.ods_supply_scm_material_unit_conversion_view_df AS c --基本单位
            JOIN alg_prd.dwd_jxc_scm_stock_material_unit_df AS c --基本单位
            ON tb2.material_code = c.material_code
            AND tb2.stock_unit_code = c.material_unit_code
            AND c.ds = max_pt('alg_prd.dwd_jxc_scm_stock_material_unit_df') 
            --WHERE a.store_code in ('101299','109581','101275','108350')
            --AND tb.stock_unit is null
            --AND a.dish_type_children_code IN ('4567','19999') --目前只看酒水和锅底
            --AND a.dish_type_children_code IN ('4567','1301') --目前只看酒水和饮料
            --WHERE a.store_code = '100644'
            AND CAST (IF(NVL(forecast_qty,0)>=0,NVL(forecast_qty,0),0) * NVL(tb2.stock_usage,0) AS FLOAT) >= 0
            JOIN 
    priority e 
ON  tb2.material_code = e.material_code AND a.store_code = e.store_code
AND REPLACE(a.dish_unicode,'pg_','') = e.dish_unicode AND tb2.materia_relate_id = e.materia_relate_id
)
            GROUP BY store_code,material_code,material_base_unit_code,adb_time,version,ds)
--,sd AS (
--SELECT store_code         --门店编码
--            --,material_code     --物料编码
--            ,CASE WHEN material_code = '4026798' AND store_code = '111745' THEN '4028081'
--                  ELSE material_code END AS material_code
--            ,material_name     --物料名称
--            ,material_base_unit_code --库存名称
--            ,biz_date        --销售日
--            ,forecast_qty    --预测量
--            ,forecast_version --版本
--            ,source           --来源
--            ,calc_date        --计算日
--            ,GETDATE() AS etl_time
--            ,100 AS flag
--        FROM fgd
--WHERE ( material_code = '4026798' AND store_code = '111745'        
--        )
--)
INSERT OVERWRITE TABLE alg_prd.dwd_forecast_dish_sale_data_di PARTITION (ds = '${bizdate}',type = 'dish')
SELECT fgd.store_code         --门店编码
      ,fgd.material_code     --物料编码
      ,fgd.material_name     --物料名称
      ,fgd.material_base_unit_code --库存名称
      ,fgd.biz_date        --销售日
      --,forecast_qty    --预测量
      --,CAST(CASE WHEN fgd.material_code = '4028081' AND fgd.store_code = '111745'  THEN NVL(sd.forecast_qty,0.01)
                 -- WHEN fgd.material_code IN ('4001672','4001081','4042687','4029156','4029209','4000351') THEN NVL(fgd.forecast_qty,0)
                 -- WHEN fgd.biz_date <= '20240101' 
                 --  AND fgd.material_code IN (SELECT material_code
                 --                            FROM udi.ods_chain_scm_material_category_rel_df
                 --                            WHERE ds = MAX_PT('udi.ods_chain_scm_material_category_rel_df')
                 --                            AND parent_category_name IN ('常温','保鲜','冷冻')) THEN NVL(fgd.forecast_qty,0)*1.1
                 -- WHEN fgd.biz_date <= '20240101' 
                 --  AND  fgd.material_code IN (SELECT material_code
                 --                            FROM udi.ods_chain_scm_material_category_rel_df
                 --                            WHERE ds = MAX_PT('udi.ods_chain_scm_material_category_rel_df')
                 --                            AND parent_category_name IN ('酒水')) THEN NVL(fgd.forecast_qty,0)*1.15
                 -- WHEN fgd.biz_date <= '20240101' 
                 --  AND  fgd.material_code IN (SELECT material_code
                 --                            FROM udi.ods_chain_scm_material_category_rel_df
                 --                            WHERE ds = MAX_PT('udi.ods_chain_scm_material_category_rel_df')
                 --                            AND parent_category_name IN ('果蔬')) THEN NVL(fgd.forecast_qty,0)*1.05
        --    ELSE NVL(fgd.forecast_qty,0)
        --END AS float) AS forecast_qty
      ,CAST(
          CASE WHEN fgd.material_code = '4001081'
                AND fgd.store_code IN (SELECT store_code 
                                         FROM cmdm.dim_pub_store_basic 
                                        WHERE ds = MAX_PT('cmdm.dim_pub_store_basic')
                                          AND store_name LIKE '%北京%'
                                        )
          THEN NVL(fgd.forecast_qty*1.3,0)
          WHEN fgd.material_code = '4700060'
          THEN NVL(fgd.forecast_qty*1.2,0)
          ELSE NVL(fgd.forecast_qty,0)
          END
           AS float) AS forecast_qty
      ,fgd.forecast_version --版本
      ,fgd.source           --来源
      ,fgd.calc_date        --计算日
      ,GETDATE() AS etl_time
      ,100 AS flag
        FROM fgd
--LEFT JOIN sd
--       ON fgd.store_code = sd.store_code
--      AND fgd.material_code = sd.material_code
--      AND fgd.biz_date = sd.biz_date
--      AND fgd.source = sd.source
--      AND fgd.calc_date = sd.calc_date
--WHERE store_code = '106147'
;




WITH 
------门店区域BOM
md AS (SELECT a.store_code,a.pos_store_id,a.store_name,NVL(b.city_id,1) AS city_id,1 AS cou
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
    ON a.area_code = md.pos_store_id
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
)
------损耗率
,loss AS (SELECT dish_code,material_code,MAX(loss_rate),ROUND(1 - MAX(loss_rate)/100,2) AS loss_rate
                FROM udi.ods_chain_pro_dish_loss_record_df
               WHERE ds = MAX_PT('udi.ods_chain_pro_dish_loss_record_df')
                 AND loss_rate > 0
                 AND dr = 'N'
                GROUP BY dish_code,material_code)
------优先级
, priority AS (
    SELECT store_code,material_code,dish_unicode,materia_relate_id 
        FROM alg_prd.dwd_material_relate_priority_df
    WHERE ds = MAX_PT ("alg_prd.dwd_material_relate_priority_df")
    AND rn = 1
)
INSERT OVERWRITE TABLE alg_prd.tb_fgd PARTITION (ds = '${bizdatehh}')
SELECT store_code,dish_code,material_code,material_name,standard_name,stock_usage
                ,stock_unit_code,stock_unit --物料单位
                ,dish_unicode,standard_relate_id,materia_relate_id,priority,bom_relate_id
            FROM (SELECT a.store_code,a.dish_code,b.material_code,b.material_name,b.standard_name,b.stock_usage
                    ,b.stock_unit_code,b.stock_unit --物料单位
                    ,b.dish_unicode,b.standard_relate_id,a.bom_relate_id,materia_relate_id,priority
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
    WHERE rn1 = 1
;



INSERT OVERWRITE TABLE alg_prd.priority PARTITION (ds = '${bizdatehh}')
    SELECT store_code,material_code,dish_unicode,materia_relate_id 
        FROM alg_prd.dwd_material_relate_priority_df
    WHERE ds = MAX_PT ("alg_prd.dwd_material_relate_priority_df")
    AND rn = 1
;



 

INSERT OVERWRITE TABLE alg_prd.loss PARTITION (ds = '${bizdatehh}')
SELECT dish_code,material_code,ROUND(1 - MAX(loss_rate)/100,2) AS loss_rate
                FROM udi.ods_chain_pro_dish_loss_record_df
               WHERE ds = MAX_PT('udi.ods_chain_pro_dish_loss_record_df')
                 AND loss_rate > 0
                 AND dr = 'N'
                GROUP BY dish_code,material_code
 ;


WITH 
------门店区域BOM
md AS (SELECT a.store_code,a.pos_store_id,a.store_name,NVL(b.city_id,1) AS city_id,1 AS cou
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
    ON a.area_code = md.pos_store_id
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
INSERT OVERWRITE TABLE alg_prd.d_bom PARTITION (ds = '${bizdatehh}')
    SELECT store_code,bom_relate_id,dish_code,rn FROM st --门店
    UNION ALL
    SELECT store_code,bom_relate_id,dish_code,rn FROM ct
    UNION ALL
    SELECT store_code,bom_relate_id,dish_code,rn FROM cou
;