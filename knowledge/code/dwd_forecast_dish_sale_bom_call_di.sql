--odps sql 
--********************************************************************--
--创建时间:2024-01-09 13:40:53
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
------门店区域BOM
md AS (SELECT a.store_code,a.store_name,NVL(b.city_id,1) AS city_id,1 AS cou
         FROM cmdm.dim_pub_store_basic_lite a
         LEFT JOIN udi.ods_supply_td_shop_df AS b
            ON a.store_name = b.store_name
           AND b.ds = MAX_PT('udi.ods_supply_td_shop_df')
         WHERE a.ds = MAX_PT('cmdm.dim_pub_store_basic_lite')
           AND a.store_type = '大陆')
------损耗率
,loss AS (SELECT dish_code,material_code,MAX(loss_rate),ROUND(1 - MAX(loss_rate)/100,2) AS loss_rate
                FROM udi.ods_chain_pro_dish_loss_record_df
               WHERE ds = '${bizdate}'
                 AND loss_rate > 0
                GROUP BY dish_code,material_code)

------优先级
, priority AS (
    SELECT store_code,material_code,dish_unicode,materia_relate_id 
        FROM alg_prd.dwd_material_relate_priority_df
    WHERE ds = MAX_PT ("alg_prd.dwd_material_relate_priority_df")
    AND rn = 1
)
------全品类菜品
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
                    where ds = MAX_PT('alg_prd.dwd_bom_relate_view_df')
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
    WHERE rn1 = 1)
,cp AS (
     SELECT store_code            --门店编码
           ,REPLACE(dish_unicode,'pg_','') AS dish_unicode
           ,MAX(dish_name) AS dish_name
           ,adb_time
           ,dish_code
           ,dish_type_children_code
           ,MAX(dish_type_children_name) AS dish_type_children_name
           ,SUM(forecast_qty) AS forecast_qty
           ,version
           ,ds
       FROM alg_prd.ads_forecast_dish_sale_evaluation_di AS a
       WHERE ds = '${today_2}'
       AND model = 'final'
       --AND dish_type_children_code NOT IN ('1401','9990001111','50')
       GROUP BY store_code,REPLACE(dish_unicode,'pg_',''),dish_code,adb_time,version,ds,dish_type_children_code
)
,fgd AS (
    SELECT  store_code                --门店编码
           ,dish_unicode
           ,MAX(dish_name) AS dish_name
           ,material_code       --物料编码
           ,MAX(material_name) AS material_name     --物料名称
           ,material_base_unit_code               --库存名称
           ,adb_time AS biz_date                  --销售日
           ,CAST (
                   SUM(IF(NVL(forecast_qty,0.01)>=0,NVL(forecast_qty,0.01),0.01) * NVL(stock_usage,0)) * IF(NVL(MAX(unit_denominator),0)=0,0,NVL(MAX(unit_molecule),0)/MAX(unit_denominator))AS FLOAT) AS forecast_qty --预测量
            FROM (SELECT 
                        a.store_code
                        ,a.dish_unicode
                        ,a.dish_name
                        ,tb2.material_code,tb2.material_name,c.material_base_unit_code,a.adb_time
                        ,ROUND(forecast_qty / NVL(loss.loss_rate,1),2) AS forecast_qty
                        ,tb2.stock_usage,c.unit_denominator,c.unit_molecule,a.version
                    FROM
                    (
                        SELECT store_code            --门店编码
                              ,dish_unicode
                              ,dish_name
                              ,adb_time
                              ,dish_code
                              ,forecast_qty
                              ,version
                              ,ds
                          FROM cp
                    ) AS a
                    LEFT JOIN tb_fgd AS tb2 
                    ON a.dish_unicode = tb2.dish_unicode
                    AND (a.store_code = tb2.store_code OR a.store_code = tb2.store_old_code)
                    LEFT JOIN loss
                    ON loss.dish_code = a.dish_code
                    AND loss.material_code = tb2.material_code
                    JOIN alg_prd.dwd_jxc_scm_stock_material_unit_df AS c --基本单位
                    ON tb2.material_code = c.material_code
                    AND tb2.stock_unit_code = c.material_unit_code
                    AND c.ds = max_pt('alg_prd.dwd_jxc_scm_stock_material_unit_df') 
                    AND CAST (IF(NVL(forecast_qty,0)>=0,NVL(forecast_qty,0),0) * NVL(tb2.stock_usage,0) AS FLOAT) >= 0
                    JOIN 
                        priority e 
                    ON  tb2.material_code = e.material_code AND a.store_code = e.store_code
                    AND REPLACE(a.dish_unicode,'pg_','') = e.dish_unicode AND tb2.materia_relate_id = e.materia_relate_id
)
            GROUP BY store_code,dish_unicode,material_code,material_base_unit_code,adb_time)
,bom_not AS (SELECT split_part(txzt_text,',',1)   AS dish_name
                  ,split_part(txzt_text,',',2,2) AS dish_code
             FROM(SELECT REPLACE(REPLACE(REPLACE(REPLACE(txzt_text,'[',''),'\'',''),']',''),' ','') AS txzt_text
                            FROM alg_prd.src_feishu_dish_bom_not_df 
                            WHERE ds = '${bizdate}'))
,not_bom AS (SELECT store_code,store_old_code,dish_code
             FROM (
                    SELECT 
                        store_code,store_old_code,bom_relate_id,dish_code
                    FROM alg_prd.dwd_bom_relate_view_df
                    where ds = MAX_PT('alg_prd.dwd_bom_relate_view_df')
                    )
            )
,yy_bom AS (SELECT store_code,store_old_code,dish_code,material_code,material_name,standard_name,stock_usage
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
                    where ds = MAX_PT('alg_prd.dwd_bom_relate_view_df')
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
                        ds = '${bizdate}' AND status = 'N' 
                    ) b
                ON  a.bom_relate_id = b.bom_relate_id
                -- AND a.rn = 1
                -- AND b.rn = 1
                )
    WHERE rn1 = 1)
INSERT OVERWRITE TABLE alg_prd.dwd_forecast_dish_sale_bom_call_di PARTITION (ds = '${bizdate}')
SELECT cp.store_code            --门店编码
      ,st.store_name      
      ,dish_type_children_code
      ,dish_type_children_name
      ,cp.dish_unicode
      ,cp.dish_name
      ,cp.adb_time
      ,cp.dish_code
      ,cp.forecast_qty
      ,CASE WHEN NOT EXISTS(SELECT 1 FROM not_bom
                            WHERE (cp.store_code = not_bom.store_code OR cp.store_code = not_bom.store_old_code)
                              AND cp.dish_code = not_bom.dish_code
                            ) THEN '未维护BOM'
            WHEN EXISTS(SELECT 1 FROM yy_bom
                            WHERE (cp.store_code = yy_bom.store_code OR cp.store_code = yy_bom.store_old_code)
                              AND cp.dish_code = yy_bom.dish_code
                            ) THEN '规格不适配'
            ELSE '不可开货' END AS if_type
 FROM cp --限定在有预测的菜品
 JOIN cmdm.dim_pub_store_basic AS st
   ON cp.store_code = st.store_code
  AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
  AND st.store_type = '大陆'
WHERE NOT EXISTS(SELECT 1
                   FROM fgd
                  WHERE fgd.store_code = cp.store_code
                    AND fgd.dish_unicode = cp.dish_unicode
                )
  AND dish_name NOT LIKE '%人餐%'
  AND dish_name NOT LIKE '%套餐%'
  AND dish_name NOT LIKE '%使用%'
  AND dish_name NOT LIKE '%自选%'
  AND dish_name NOT LIKE '%小料%'
  AND dish_name NOT LIKE '%服务%'
  AND NVL(forecast_qty,0) > 0.01
  AND NOT EXISTS(SELECT 1
                   FROM bom_not
                  WHERE bom_not.dish_code = cp.dish_code
                )
  AND EXISTS(SELECT 1
            FROM alg_prd.src_scm_white_list_common_configuration_shop_df AS a 
            WHERE a.ds = MAX_PT ('alg_prd.src_scm_white_list_common_configuration_shop_df')
                AND a.config_id = 10062
                AND a.dr = 'N'
                AND a.shop_id = st.pos_store_id
)
  --AND  cp.store_code = '100644'
;