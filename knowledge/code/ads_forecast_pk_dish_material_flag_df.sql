--odps sql 
--********************************************************************--
--创建时间:2025-03-28 16:11:15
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
md AS (SELECT a.store_code,a.pos_store_id,a.store_name,NVL(b.city_id,1) AS city_id,1 AS cou
         FROM cmdm.dim_pub_store_basic_lite a
         LEFT JOIN udi.ods_supply_td_shop_df AS b
            ON a.store_name = b.store_name
           AND b.ds = MAX_PT('udi.ods_supply_td_shop_df')
         WHERE a.ds = MAX_PT('cmdm.dim_pub_store_basic_lite')
           AND a.store_type = '大陆')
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
    --AND rn = 1
)
------非锅底类菜品
,tb_fgd AS (SELECT store_code,store_old_code,dish_code,material_code,material_name,standard_name,stock_usage
                ,stock_unit_code,stock_unit --物料单位
                ,dish_unicode,standard_relate_id,materia_relate_id,priority
            FROM (SELECT a.store_code,a.store_old_code,a.dish_code,b.material_code,b.material_name,b.standard_name,b.stock_usage
                    ,b.stock_unit_code,b.stock_unit --物料单位
                    ,b.dish_unicode,b.standard_relate_id  ,materia_relate_id,priority
                    ,ROW_NUMBER() OVER(PARTITION BY a.store_code,dish_unicode,b.material_code ORDER BY CAST (b.stock_usage AS INT) DESC) rn1
                FROM 
                    (
                    SELECT 
                        store_code,store_old_code,bom_relate_id,dish_code 
                    FROM alg_prd.dwd_bom_relate_view_df
                    WHERE ds = MAX_PT('alg_prd.dwd_bom_relate_view_df')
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
                --AND a.rn = 1
                -- AND b.rn = 1
                )
    WHERE rn1 = 1)
INSERT OVERWRITE TABLE alg_prd.ads_forecast_pk_dish_material_flag_df PARTITION (ds = '${todayhh}')
    SELECT  store_code                --门店编码
                ,dish_code
                ,dish_unicode
                ,material_code       --物料编码
                ,MAX(material_name) AS material_name     --物料名称
            FROM (SELECT 
                        a.store_code,tb2.material_code,tb2.material_name,a.dish_code,a.dish_unicode
                    FROM
                    ( SELECT a.store_code            --门店编码
                        ,REPLACE(a.dish_unicode,'pg_','') AS dish_unicode
                        ,adb_time
                        ,dish_code
                        ,SUM(IF(REPLACE(a.dish_unicode,'pg_','') IN ('41069','41070') AND forecast_qty < NVL(bc.real_qty,0),NVL(bc.real_qty,0)*0.7,forecast_qty)) AS forecast_qty
                        --,SUM(forecast_qty) AS forecast_qty
                        ,version
                        ,ds
                    FROM alg_prd.ads_forecast_dish_sale_evaluation_di AS a
                    LEFT JOIN (SELECT store_code,dish_unicode,real_qty
                                FROM alg_prd.ads_forecast_dish_sale_evaluation_di AS a
                                                    WHERE ds = '${bizdate}'
                                                    AND model = 'final'
                                AND dish_unicode IN ('41069','41070')) AS bc 
                           ON a.store_code = bc.store_code
                          AND a.dish_unicode = bc.dish_unicode
                    WHERE ds > '${bizdate}'
                    AND ds <= '${bizdate_8}'
                    AND model = 'final' and a.dish_unicode like "%pg%"
                    GROUP BY a.store_code,REPLACE(a.dish_unicode,'pg_',''),dish_code,adb_time,version,ds) AS a
            LEFT JOIN tb_fgd AS tb2 
             ON a.dish_unicode = tb2.dish_unicode
            AND (a.store_code = tb2.store_code OR a.store_code = tb2.store_old_code)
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
GROUP BY store_code                --门店编码
        ,dish_code
        ,dish_unicode
        ,material_code
;