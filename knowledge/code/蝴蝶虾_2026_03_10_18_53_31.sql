--odps sql 
--********************************************************************--
--创建时间:2026-03-10 18:53:35
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


SELECT *
FROM argo_2.ads_material_recommend_num_di
where ds = 20260310
    AND shopname='北京四十五店' and material_code=4047590;


SELECT *
FROM argo_2.dwd_strategy_inputdata_merge_hf
where ds = 2026031011
    AND shop_name='北京四十五店' and material_code=4047590;

-- 1020049
SELECT *
FROM 
    alg_prd.dws_forecast_dish_sale_result_di
WHERE ds>=20260309 and store_code='107515' and dish_unicode='1020049';

SELECT *
FROM 
    alg_prd.ads_forecast_dish_sale_data_di
WHERE ds=20260309 and store_code='107515' and material_code=4047590

SELECT 
FROM argo_2.dim_jxc_bom_base_df 
WHERE ds=20260310 and store_name='北京四十五店' and material_code=4047590;


SELECT *
FROM alg_prd.ads_forecast_dish_sale_evaluation_di AS a 
                    WHERE ds > '${bizdate}'
                    AND ds <= '${bizdate_8}'
                    AND model = 'final' and store_code='107515' and dish_unicode='1020049'

SELECT 
*
FROM alg_prd.dwd_dish_basck_classify_df AS b
WHERE ds = MAX_PT('alg_prd.dwd_dish_basck_classify_df')
AND category_id IN ('47','34','41','44','43','45','42') and store_code='107515' and dish_code=90009501

---------------------
SELECT 
    DISTINCT 
    store_code
    ,dish_code
    ,dish_name
    ,NVL(dish_unicode,dish_code) AS dish_unicode --无菜品唯一编码时用菜品编码代替
    ,case 
        when dish_type_children_name in ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒') then '4567' 
        when dish_type_children_name in ('拼锅类','单锅类','小锅类','四宫格类') then '19999' 
        when dish_type_children_name = '饮料' then '1301' 
        else dish_type_children_code 
    end as dish_type_children_code
    ,case 
        when dish_type_children_name in ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒') then '酒水' 
        when dish_type_children_name in ('拼锅类','单锅类','小锅类','四宫格类') then '锅底类' 
        when dish_type_children_name = '饮料' then '饮料' 
        else dish_type_children_name 
    end as dish_type_children_name
FROM cmdm.dim_itm_dish AS a
WHERE ds = '${bizdate}'
AND is_delete = 'N' 
AND is_sale = 'Y' and store_code='107515' and dish_unicode='1020049'
AND (NOT EXISTS(
            SELECT 1
            FROM alg_prd.dwd_dish_basck_classify_df AS b
            WHERE ds = MAX_PT('alg_prd.dwd_dish_basck_classify_df')
            AND category_id IN ('47','34','41','44','43','45','42')
            AND a.store_code = b.store_code
            AND a.dish_code = b.dish_code
        )
    -- OR a.dish_code IN ( SELECT split_part(txzt_text,',',2,2) AS dish_code 
    --                     FROM (
    --                         (SELECT REPLACE(REPLACE(REPLACE(REPLACE(txzt_text,'[',''),'\'',''),']',''),' ','') AS txzt_text
    --                         FROM alg_prd.src_forecast_special_dish_type_df 
    --                         WHERE ds = MAX_PT('alg_prd.src_forecast_special_dish_type_df') )
    --                     )

    -- )
)
-- AND a.dish_code NOT IN ( SELECT split_part(txzt_text,',',2,2) AS dish_code 
--                         FROM (
--                             (SELECT REPLACE(REPLACE(REPLACE(REPLACE(txzt_text,'[',''),'\'',''),']',''),' ','') AS txzt_text
--                             FROM alg_prd.src_forecast_blacklist_dish_type_df 
--                             WHERE ds = MAX_PT('alg_prd.src_forecast_blacklist_dish_type_df') )
--                         )

--     )
    





















