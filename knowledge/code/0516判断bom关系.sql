--odps sql 
--********************************************************************--
--创建时间:2023-05-16 10:19:40
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

-----------------------------------------------------------------------------
--先查区域表 pro_bom_area 取出 bom_relate_id 
--再查物料集表 pro_bom_material  bom_material_type 1普通物料集 2代表口味物料集
--
--pro_bom_material.deduct_id 口味类型 1,更换物料扣减,2.新增物料扣减 3.原有物料扣减
--全是2，新增物料扣减 扣所有的新增和 1普通物料集
--
--新增所有的都要扣
--如果有更换或者原有物料扣减 ，普通就舍弃，
--如果更换和原有都存在，那就只取更换的第一口味的所有更换类型
--如果没有更换，只有原有，那就只取原有的第一口味的所有更换类型
--
--
--
--
--pro_bom_material.relate_id =pro_bom_stock_consume.materia_relate_id
--
--
--
--
--pro_bom_stock_consume
-----------------------------------------------------------------------------

--点餐下单表
SELECT * FROM edw_prd.dwd_trd_order_di 
WHERE ds = 20230515
  --AND dish_unicode = '86562'
  AND dish_code = '70002027'
  AND store_code = '103473'
;

---真香锅
---BOM区域
SELECT *
FROM udi.src_aidish_pro_bom_area_df
WHERE ds = '${bizdate}' 
  AND change_status = "1" 
    AND material_code = '3005053'
  AND dr ='N'
  AND bom_relate_id = '5BB23EA8B9A64B91000163E2CDED3000'
;

----bom物料集
SELECT * 
FROM udi.src_ipms_pro_bom_material_df WHERE ds = 20230515
--AND taste_relate_id is not null 
AND bom_relate_id = '5BB23EA8B9A64B91000163E2CDED3000'
;

SELECT * FROM udi.src_ipms_pro_bom_material_df WHERE ds = 20230517
AND taste_relate_id is not null

----库存消耗
SELECT *
FROM udi.src_aidish_pro_bom_stock_consume_df 
WHERE ds = 20230515 
  AND status = 'Y' 
  AND dr ='N'
  AND dish_unicode = '86562'
  --AND materia_relate_id = '5BF4227A95E429ED000163E2C3110000'
  --AND bom_relate_id = '5BB140B873BC754D000163E2C3110000'
;

----口味类型
SELECT * FROM udi.ods_pos_pro_taste_name_df WHERE ds = 20230515;

----私人定制锅底
SELECT * FROM cmdm.dim_item_pot_dish WHERE ds = 20230515;

----物料预测
SELECT *
FROM alg_prd.ads_forecast_dish_sale_data_di
WHERE ds = 20230515
  AND material_code = '3005052'
  AND store_code = '103473'
;

WITH tb AS (
SELECT materia_relate_id,taste_relate_id,bom_relate_id,dish_code,material_code,material_name,standard_name,stock_usage
    ,stock_unit_code,stock_unit --物料单位
    ,dish_unicode,standard_relate_id
FROM (SELECT a.bom_relate_id,a.dish_code
           ,a.taste_relate_id,a.bom_material_type,a.deduct_id,a.material_name,a.relate_id
           ,b.materia_relate_id,b.material_code,b.standard_name,b.standard_relate_id
            ,b.stock_usage,b.stock_unit,b.stock_unit_code,b.dish_unicode
        ,ROW_NUMBER() OVER(PARTITION BY dish_unicode,b.material_code ORDER BY CAST (b.stock_usage AS INT) DESC) rn1

    FROM(SELECT a.bom_relate_id,a.dish_code
               ,taste_relate_id,bom_material_type,deduct_id,material_name,relate_id
        FROM(SELECT 
                bom_relate_id,dish_code
                ,ROW_NUMBER() OVER(PARTITION BY dish_code ORDER BY area_type DESC) rn 
            FROM 
                udi.src_aidish_pro_bom_area_df --BOM区域
            WHERE
                ds = '${bizdate}' AND change_status = "1" AND dr ='N' 
                AND dish_code = '01060061'
            ) a 
        JOIN (SELECT bom_relate_id,taste_relate_id,bom_material_type,deduct_id,material_name
                    ,relate_id ---用于和库存消耗表关联
             FROM udi.src_ipms_pro_bom_material_df 
             WHERE dr = 'N'
               AND ds = '${bizdate}'
             ) wl 
          ON a.bom_relate_id = wl.bom_relate_id
        WHERE a.rn = 1
        ) AS a
    INNER JOIN 
        (SELECT 
            bom_relate_id,materia_relate_id,material_code,material_name,standard_name,standard_relate_id
            ,stock_usage,stock_unit,stock_unit_code,dish_unicode
        FROM 
            udi.src_aidish_pro_bom_stock_consume_df 
        WHERE 
            ds = '${bizdate}' AND status = 'Y' AND dr ='N'
          --AND bom_relate_id = 'C315576168000000800000000016E000'
        ) b
    ON  a.relate_id = b.materia_relate_id
    --ON a.bom_relate_id = b.bom_relate_id
    WHERE dish_unicode = '13105')
    WHERE rn1 = 1)
SELECT *
FROM tb  
JOIN edw_prd.dws_itm_scm_material_unit_conversion_df AS c --基本单位
 ON tb.material_code = c.material_code
AND tb.stock_unit_code = c.material_unit_code
AND c.ds = max_pt('edw_prd.dws_itm_scm_material_unit_conversion_df')
;


SELECT *
        FROM uds.ads_pub_store_basic_df
        WHERE ds = 20230518
          AND store_type = '大陆'
        ;