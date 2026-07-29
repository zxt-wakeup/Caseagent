--odps sql 
--********************************************************************--
--创建时间:2023-06-20 15:40:30
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;



SELECT a.store_code,b.store_name,a.dish_unicode,a.dish_name,count(1)
FROM alg_prd.ads_forecast_dish_sale_evaluation_all_di_zdkh a
LEFT JOIN cmdm.dim_pub_store_basic_lite AS b  
       ON a.store_code = b.store_code
      AND b.ds = MAX_PT('cmdm.dim_pub_store_basic_lite')
WHERE b.store_name IN ('西安十一店','西安四十七店','西安三十八店')
AND a.ds > 20230619
AND a.dish_type_children_name IN ('锅底类')
group by a.store_code,b.store_name,a.dish_unicode,a.dish_name
;


src_forecast_dish_manual_df
dws_forecast_dish_sale_result_di
ads_forecast_dish_sale_evaluation_di_final
ads_forecast_dish_sale_data_di



SELECT bom_relate_id,taste_relate_id,bom_material_type,deduct_id,material_name
                    ,relate_id ---用于和库存消耗表关联
             FROM udi.src_ipms_pro_bom_material_df 
             WHERE dr = 'N'
               AND ds = '${bizdate}'
               AND bom_material_type = '2' --只看有口味BOM的
               AND taste_relate_id = 'C3155783E8000000800000000016E000'


SELECT a.bom_relate_id,a.dish_code
               ,taste_relate_id,bom_material_type,deduct_id,material_name,relate_id
        FROM(SELECT 
                bom_relate_id,dish_code
                ,ROW_NUMBER() OVER(PARTITION BY dish_code ORDER BY area_type ASC) rn 
            FROM 
                udi.src_aidish_pro_bom_area_df --BOM区域
            WHERE
                ds = '${bizdate}' AND change_status = "1" AND dr ='N' 
                --AND dish_code = '01060061'
            ) a 
        JOIN (SELECT bom_relate_id,taste_relate_id,bom_material_type,deduct_id,material_name
                    ,relate_id ---用于和库存消耗表关联
             FROM udi.src_ipms_pro_bom_material_df 
             WHERE dr = 'N'
               AND ds = '${bizdate}'
               AND bom_material_type = '2' --只看有口味BOM的
             ) wl 
          ON a.bom_relate_id = wl.bom_relate_id
        WHERE a.rn = 1
        WHERE taste_relate_id = 'C3155783E8000000800000000016E000'


SELECT *
FROM udi.src_aidish_pro_bom_area_df
WHERE ds = 20230619
  AND dish_code = '01060061'