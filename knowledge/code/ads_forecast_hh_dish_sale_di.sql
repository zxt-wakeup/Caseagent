--odps sql 
--********************************************************************--
--创建时间:2023-03-17 14:56:11
--创建者:孙文润 
--所属主题：(算法域)
--功能说明：（分24小时预测菜品销量）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;



INSERT OVERWRITE TABLE alg_prd.ads_forecast_hh_dish_sale_di PARTITION (ds)
SELECT pred.store_code       --门店编码
	  ,pred.pos_store_id     --pos门店id
	  ,pred.store_name       --门店名称
	  ,pred.dish_unicode     --菜品唯一编码',
      ,item.dish_type_children_code --菜品小类编码
      ,item.dish_type_children_name --菜品小类名称
	  ,pred.dish_code        --菜品编码',
	  ,pred.dish_name        --菜品名称',
	  ,pred.standard_code    --规格编码',
	  ,pred.standard_name    --规格名称',
	  ,pred.time_slot        --分24小时',
	  ,pred.forecast_date    --预测日期',
	  ,pred.real_qty         --实际销量',
	  ,pred.forecast_qty     --预测销量',
	  ,pred.version          --版本号',
	  ,pred.source           --来源',
	  ,pred.model_name       --模型名称',
      ,GETDATE() AS etl_time --数据插入时间
      ,ds
FROM alg_prd.dws_forecast_hh_dish_sale_di AS pred
LEFT JOIN(
    SELECT 
        DISTINCT 
        store_code
        ,dish_unicode
        ,dish_code
        ,dish_name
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
    FROM cmdm.dim_itm_dish
    WHERE ds = '${bizdate}'
    AND is_delete = 'N' 
    AND is_sale = 'Y'
    ) item 
ON pred.store_code = item.store_code
AND pred.dish_unicode = item.dish_unicode
WHERE ds >= '${bizdate}'
  --AND pred.store_name LIKE '%上海%'
;
