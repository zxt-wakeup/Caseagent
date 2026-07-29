--@exclude_input=alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf
--@exclude_input=udi.ods_supc_gyl_t_base_organization_hh_df
--@exclude_input=cmdm.dim_pub_store_basic
--@exclude_input=alg_prd.src_seal_stock_scm_inventory_12_df
--@exclude_input=alg_prd.dwd_jxc_scm_stock_material_unit_df
--@exclude_input=alg_prd.ads_pot_dish_month_ratio_di
--@exclude_input=alg_prd.ads_forecast_dish_sale_evaluation_di
--@exclude_input=alg_prd.dws_forecast_dish_sale_result_di
--odps sql 
--********************************************************************--
--创建时间:2023-05-22 10:18:18
--创建者:孙文润 
--所属主题：(自动开货)
--功能说明：（锅底物料转换_非口味）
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
               WHERE ds = '${bizdate}'
                 AND loss_rate > 0
                 AND dr = 'N'
                GROUP BY dish_code,material_code)
----锅底类
----非口味
,tb2 AS (
SELECT store_code,materia_relate_id,taste_relate_id,bom_relate_id,dish_code,material_code,standard_name,stock_usage
    ,stock_unit_code,stock_unit --物料单位
    ,dish_unicode,standard_relate_id,deduct_id
FROM (SELECT a.store_code,a.bom_relate_id,a.dish_code
           ,a.taste_relate_id,a.bom_material_type,a.deduct_id,a.relate_id
           ,b.materia_relate_id,b.material_code,b.standard_name,b.standard_relate_id
            ,b.stock_usage,b.stock_unit,b.stock_unit_code,b.dish_unicode
        ,ROW_NUMBER() OVER(PARTITION BY a.store_code,dish_unicode,b.material_code,b.materia_relate_id ORDER BY CAST (b.stock_usage AS INT) DESC) rn1

    FROM(SELECT a.store_code,a.bom_relate_id,a.dish_code
               ,taste_relate_id,bom_material_type,deduct_id,relate_id
        FROM(SELECT 
                        store_code,bom_relate_id,dish_code
                        ,ROW_NUMBER() OVER(PARTITION BY store_code,dish_code ORDER BY rn DESC) rn 
                    FROM 
                        d_bom
            ) a 
        JOIN (SELECT bom_relate_id,taste_relate_id,bom_material_type,deduct_id
                    ,relate_id ---用于和库存消耗表关联
             FROM udi.src_ipms_pro_bom_material_df 
             WHERE dr = 'N'
               AND ds = '${bizdate}'
               AND bom_material_type = '1' --只看无口味BOM的
             ) wl 
          ON a.bom_relate_id = wl.bom_relate_id
        WHERE a.rn = 1
        ) AS a
    INNER JOIN 
        (SELECT 
            bom_relate_id,materia_relate_id,material_code,standard_name,standard_relate_id
            ,stock_usage,stock_unit,stock_unit_code,dish_unicode
            ,priority
            --,DENSE_RANK() OVER(PARTITION BY dish_unicode,materia_relate_id ORDER BY CAST (priority AS INT) DESC) rn1
        FROM 
            udi.src_aidish_pro_bom_stock_consume_df 
        WHERE 
            ds = '${bizdate}' AND status = 'Y' AND dr ='N'
          --AND bom_relate_id = 'C315576168000000800000000016E000'
        ) b
    ON  a.relate_id = b.materia_relate_id
    --AND b.rn1 = 1
    --ON a.bom_relate_id = b.bom_relate_id
    --WHERE dish_unicode = '13105'
    )
    WHERE rn1 = 1)
, priority AS (
    SELECT store_code,material_code,dish_unicode,materia_relate_id 
        FROM alg_prd.dwd_material_relate_priority_df
    WHERE ds = MAX_PT ("alg_prd.dwd_material_relate_priority_df")
    AND rn = 1
)
,gd_wkw AS (
SELECT store_code         --门店编码
      --,a.dish_unicode
      ,material_code     --物料编码
      ,material_base_unit_code        --库存名称
      ,adb_time AS biz_date        --销售日
      --,forecast_qty
      --,tb.stock_usage
      ,CAST (SUM(IF(NVL(forecast_qty,0.01)>=0,NVL(forecast_qty,0.01),0.01) * NVL(stock_usage,0)) * IF(NVL(MAX(unit_denominator),0)=0,0,NVL(MAX(unit_molecule),0)/MAX(unit_denominator)) AS FLOAT) AS forecast_qty --预测量
      ,version AS forecast_version --版本
      --,MAX(practice_all) AS practice_all
      ,'final'  AS source           --来源
      ,ds      AS calc_date        --计算日
      ,GETDATE() AS etl_time         --数据时间
FROM 
    (
SELECT 
    a.store_code,tb2.material_code,c.material_base_unit_code,a.adb_time
    ,ROUND(forecast_qty / NVL(loss.loss_rate,1),2) AS forecast_qty
    ,tb2.stock_usage,c.unit_denominator,c.unit_molecule,a.version,j.ds
    --,ROW_NUMBER() OVER (PARTITION BY a.store_code,a.dish_unicode,tb2.materia_relate_id,a.adb_time ORDER BY IF(e.grounding_time IS NULL,0,1) DESC ,NVL(e.surplus_available_stock,0) DESC) rn 
FROM
( SELECT a.store_code
          ,a.dish_unicode
          ,a.dish_code
          ,a.adb_time
          ,a.forecast_qty * NVL(gd.dl_ro,1) AS forecast_qty
          --,a.forecast_qty
          --,gd.id
          --,gd.practice_all
          ,a.version
          ,a.ds        
    FROM (SELECT a.store_code         --门店编码
                ,REPLACE(a.dish_unicode,'pg_','') AS dish_unicode
                ,a.dish_code
                ,a.adb_time
                --,SUM(a.forecast_qty) AS forecast_qty
                ,SUM(IF(REPLACE(dish_unicode,'pg_','') = '86562',a.forecast_qty*1.2,a.forecast_qty)) AS forecast_qty
                ,MAX(a.version) AS version
                ,a.ds
            FROM alg_prd.ads_forecast_dish_sale_evaluation_di AS a
            WHERE a.ds > '${bizdate}'
            AND a.ds <= '${bizdate_8}'
            AND a.model = 'final'
            --AND a.dish_unicode = '13105'
            --AND a.store_code = '100644'
            AND (a.dish_type_children_code = '19999' --限制锅底类
                    OR
                     replace(dish_unicode,'pg_','') in (select dish_unicode from alg_prd.ads_forecast_dish_sale_evaluation_di 
                                                              WHERE ds > '${bizdate}'
                                                                AND ds <= '${bizdate_8}'
                                                                AND model = 'final'
                                                                AND dish_type_children_code = '19999'
                                                                GROUP BY 
                                                                dish_unicode
                                                            ))
            GROUP BY a.store_code,REPLACE(a.dish_unicode,'pg_',''),a.dish_code,a.adb_time,a.ds
            ) AS a   
        --LEFT JOIN alg_prd.ads_pot_dish_month_ratio_di AS gd --锅底口味销量表
        --       ON a.store_code = gd.store_code
        --      AND a.dish_unicode = gd.dish_unicode
        --      AND gd.practice_all = '00' --无口味锅底 +有口味但使用原有物料
        --      AND gd.ds = MAX_PT('alg_prd.ads_pot_dish_month_ratio_di')     
        ---------------------------------------------------------------------------
        LEFT JOIN (SELECT store_code
                         ,dish_unicode
                         ,IF(SUM(dl_ro)>=1,1,SUM(dl_ro))*0.9 AS dl_ro
                    FROM alg_prd.ads_pot_dish_month_ratio_di AS gd --锅底口味销量表
                    WHERE gd.ds = MAX_PT('alg_prd.ads_pot_dish_month_ratio_di')
                    AND (gd.practice_all = '00' --无口味锅底
                        OR (id IN (SELECT taste_relate_id -- +有口味但使用原有物料
                                FROM udi.src_ipms_pro_bom_material_df --BOM物料集表
                                WHERE dr = 'N'
                                AND ds = '${bizdate}'
                                AND bom_material_type = '2' --只看有口味BOM的
                                AND deduct_id IN ('2')
                                )
                            AND id NOT IN (SELECT taste_relate_id -- +有口味但使用原有物料
                                FROM udi.src_ipms_pro_bom_material_df --BOM物料集表
                                WHERE dr = 'N'
                                AND ds = '${bizdate}'
                                AND bom_material_type = '2' --只看有口味BOM的
                                AND deduct_id IN ('1') --剔除掉更换物料的口味集
                                )
                            --AND store_code NOT IN ('100668','101737')
                            --AND store_code NOT IN ( SELECT store_code
                            --                        FROM cmdm.dim_pub_store_basic
                            --                        WHERE ds = MAX_PT('cmdm.dim_pub_store_basic')
                            --                        AND store_name IN ('北京十三店','北京十四店','北京十九店','北京二十一店','北京二十四店','北京三十店','北京三十九店'
                            --                                            ,'北京四十七店','北京四十八店','北京六十九店','北京七十三店','北京七十七店','北京七十八店'
                            --                                            ,'北京八十一店','北京八十六店','北京八十八店','北京九十店','北京九十一店','北京九十四店'
                            --                                            ,'北京九十八店','北京一百零五店','上海五十六店','上海六十三店','上海六十七店','上海八十三店'
                            --                                            ,'上海八十九店','上海九十一店','无锡二店','杭州二十八店','广州四十六店','广州六十七店'
                            --                                            ,'深圳四十店','深圳四十六店','深圳六十六店','汕头四店','南京二十六店','天津六店','重庆一店'
                            --                                            ,'重庆二店','重庆三店','重庆四店','重庆六店','重庆九店','重庆十店','重庆十一店','重庆十九店'
                            --                                            ,'重庆二十一店','重庆二十二店','重庆二十三店','重庆二十四店','重庆二十五店','重庆二十六店'
                            --                                            ,'重庆三十二店','成都二十八店','扬州十店','常州五店','西安七店','西安九店','西安十八店'
                            --                                            ,'西安四十四店','西安五十二店','太原四店','黄冈一店')
                            --                    )
                            )
                            )
                    --AND store_code = '100983'
                    GROUP BY store_code,dish_unicode
                    ) AS gd
             ON a.store_code = gd.store_code
            AND a.dish_unicode = gd.dish_unicode
        ---------------------------------------------------------------------------
        ) AS a
LEFT JOIN tb2 
    ON a.dish_unicode = tb2.dish_unicode
    AND a.store_code = tb2.store_code
--AND a.id = tb2.taste_relate_id 
LEFT JOIN loss
 ON loss.dish_code = a.dish_code
AND loss.material_code = tb2.material_code
JOIN (SELECT forecast_date,ds
            FROM (SELECT forecast_date,ds,ROW_NUMBER() OVER(PARTITION BY forecast_date ORDER BY ds DESC) rn1
                FROM alg_prd.dws_forecast_dish_sale_result_di
                WHERE ds = MAX_PT ('alg_prd.dws_forecast_dish_sale_result_di')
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
--WHERE a.store_code = '120441'
AND CAST (IF(NVL(forecast_qty,0)>=0,NVL(forecast_qty,0),0) * NVL(tb2.stock_usage,0) AS FLOAT) >= 0
JOIN 
    priority e 
ON  tb2.material_code = e.material_code AND a.store_code = e.store_code
AND REPLACE(a.dish_unicode,'pg_','') = e.dish_unicode AND tb2.materia_relate_id = e.materia_relate_id
)
GROUP BY store_code,material_code,material_base_unit_code,adb_time,version,ds
)
,mat_n AS (
SELECT material_code,MAX(material_name) AS material_name
FROM uds.ads_supply_scm_material_unit_conversion_view_df
WHERE ds = MAX_PT('uds.ads_supply_scm_material_unit_conversion_view_df')
GROUP BY material_code
)
INSERT OVERWRITE TABLE alg_prd.dwd_forecast_dish_sale_data_di PARTITION (ds = '${bizdate}',type = 'pot')
SELECT store_code          
      ,gd_wkw.material_code     
      ,material_name     
      ,material_base_unit_code        
      ,biz_date        
      ,CAST(CASE WHEN biz_date = '20240308' THEN NVL(forecast_qty*1.1,0)
          ELSE NVL(forecast_qty,0) END
          AS FLOAT)  AS forecast_qty
      ,forecast_version 
      --,practice_all
      ,source           
      ,calc_date   
      ,GETDATE() AS etl_time
      ,10 AS flag     
  FROM gd_wkw --锅底 非口味
  LEFT JOIN mat_n ON gd_wkw.material_code = mat_n.material_code
--WHERE store_code = '105329'
;
