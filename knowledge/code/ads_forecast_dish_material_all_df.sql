--odps sql 
--********************************************************************--
--创建时间:2025-09-17 15:45:50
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

------损耗率
loss AS (SELECT dish_code,material_code,MAX(loss_rate),ROUND(1 - MAX(loss_rate)/100,2) AS loss_rate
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
                        SELECT pos_store_id,store_code,store_old_code,dish_code,bom_relate_id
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
                -- AND a.rn = 1
                -- AND b.rn = 1
                )
    WHERE rn1 = 1)
INSERT OVERWRITE TABLE alg_prd.ads_forecast_dish_material_all_df PARTITION (ds = '${todayhh}')
    SELECT  store_code                --门店编码
                ,dish_code
                ,dish_unicode
                ,material_code       --物料编码
                ,MAX(material_name) AS material_name     --物料名称
            FROM (SELECT 
                        a.store_code,tb2.material_code,tb2.material_name,a.dish_code,a.dish_unicode
                    FROM
                    ( SELECT store_code,dish_unicode,dish_code
                    FROM cmdm.dim_itm_dish  AS a
                    WHERE ds = '${bizdate}'
                      AND is_sale = 'Y'
                      AND is_delete = 'N'
                    GROUP BY store_code,dish_unicode,dish_code) AS a
            LEFT JOIN tb_fgd AS tb2 
             ON a.dish_unicode = tb2.dish_unicode
            AND (a.store_code = tb2.store_code OR a.store_code = tb2.store_old_code)
            LEFT JOIN loss
             ON loss.dish_code = a.dish_code
            AND loss.material_code = tb2.material_code
            --JOIN udi.ods_supply_scm_material_unit_conversion_view_df AS c --基本单位
            JOIN alg_prd.dwd_jxc_scm_stock_material_unit_df AS c --基本单位
            ON tb2.material_code = c.material_code
            AND tb2.stock_unit_code = c.material_unit_code
            AND c.ds = max_pt('alg_prd.dwd_jxc_scm_stock_material_unit_df') 
) 
GROUP BY store_code                --门店编码
        ,dish_code
        ,dish_unicode
        ,material_code
;
