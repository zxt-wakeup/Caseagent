--odps sql 
--********************************************************************--
--创建时间:2023-12-06 15:28:07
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
md AS (SELECT a.pos_store_id,a.store_code,a.store_name,NVL(b.city_id,1) AS city_id,1 AS cou
         FROM cmdm.dim_pub_store_basic_lite a
         LEFT JOIN udi.ods_supply_td_shop_df AS b
            ON a.store_name = b.store_name
           AND b.ds = MAX_PT('udi.ods_supply_td_shop_df')
         WHERE a.ds = MAX_PT('cmdm.dim_pub_store_basic_lite')
           AND a.store_type = '大陆')
,customer_product AS 
    (SELECT 
        customer_code,sap_code 
        FROM alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf 
        WHERE ds = MAX_PT ('alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf') 
        AND ((status = 1 AND tag!=2)OR (status = 0 AND business_type = 'ZS'))
    GROUP BY 
        customer_code,sap_code
    )
,bm AS (
SELECT  store_code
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
    AND channel_code IN ('SFWM','POS')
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
    AND channel_code IN ('SFWM','POS')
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
    AND channel_code IN ('SFWM','POS')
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
                GROUP BY dish_code,material_code)

------优先级
, priority AS (
    SELECT store_code,material_code,dish_unicode,materia_relate_id 
        FROM alg_prd.dwd_material_relate_priority_df
    WHERE ds = MAX_PT ("alg_prd.dwd_material_relate_priority_df")
    AND rn = 1
)
------非锅底类菜品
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
            ,tb2.stock_usage,c.unit_denominator,c.unit_molecule,a.version,a.ds
        FROM (SELECT store_code            --门店编码
                    ,dish_unicode
                    ,adb_time
                    ,dish_code
                    ,SUM(qty) AS forecast_qty
                    ,version
                    ,ds
                FROM alg_prd.dwd_takeaway_forecast_model_di AS a  ---外卖预测量
                WHERE ds = '${bizdate}'
                AND adb_time > '${bizdate}'
                AND adb_time <= '${bizdate_8}'
                AND EXISTS(SELECT 1 
                          FROM alg_prd.ods_takeaway_forecast_dish_di AS b
                          WHERE b.ds > '${bizdate_7}'
                            AND a.store_code = b.store_code 
                            AND a.dish_unicode = b.dish_unicode
                          )
                GROUP BY store_code            --门店编码
                        ,dish_unicode
                        ,adb_time
                        ,dish_code
                        ,version
                        ,ds) AS a
            LEFT JOIN tb_fgd AS tb2 
             ON a.dish_unicode = tb2.dish_unicode
            AND a.store_code = tb2.store_code
            LEFT JOIN loss
             ON loss.dish_code = a.dish_code
            AND loss.material_code = tb2.material_code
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
INSERT OVERWRITE TABLE alg_prd.dwd_forecast_dish_sale_data_di PARTITION (ds = '${bizdate}',type = 'tak')
SELECT fgd.store_code         --门店编码
      ,fgd.material_code     --物料编码
      ,fgd.material_name     --物料名称
      ,fgd.material_base_unit_code --库存名称
      ,fgd.biz_date        --销售日
      --,forecast_qty    --预测量
      ,CAST(NVL(fgd.forecast_qty,0) AS float) AS forecast_qty
      ,fgd.forecast_version --版本
      ,fgd.source           --来源
      ,fgd.calc_date        --计算日
      ,GETDATE() AS etl_time
      ,1000 AS flag
        FROM fgd
JOIN bm
  ON bm.store_code = fgd.store_code
JOIN customer_product AS cu --限制为只取可开货物料
  ON cu.customer_code = bm.code
 AND cu.sap_code = fgd.material_code
--WHERE fgd.store_code = '110825'
-- AND fgd.material_code = '4000439'
;