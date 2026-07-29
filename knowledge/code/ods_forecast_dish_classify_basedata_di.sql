--odps sql 
--********************************************************************--
--创建时间:2022-08-14 12:56:56
--创建者:孙文润 
--所属主题：(例如：算法域)
--功能说明：菜品分类每日销量基础数据
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


--WITH pg AS (
--    SELECT 
--        a.dish_connect_stan_id,                           	--菜品主键
--        a.saleQuantity-a.retreatQuantity-a.freeQuantity-a.giftQuantity 					AS pay_quantity,   --实收数量
--        replace(a.busi_date,'-','') 	AS ds
--    from
--    (
--        SELECT dish_connect_stan_id
--            , SUM(quantity) 											AS saleQuantity
--            , SUM(if(dish_abnormal_status = 'retreat', quantity, 0)) 	AS retreatQuantity
--            , SUM(if(dish_abnormal_status = 'freeCharge', quantity, 0)) AS freeQuantity
--            , SUM(if(dish_abnormal_status = 'gift', quantity, 0)) 		AS giftQuantity 
--            , busi_date
--            ,ds
--            ,store_code
--            , COALESCE(actual_price,dish_price) 						AS dish_price
--            , dish_full_name
--        FROM edw_prd.dwd_trd_order_di 
--        where ds = '${bizdate}' 
--            and is_combo_detail = 'Y' --只取套餐明细数据
--            AND dish_type IN ('1', '3', '4') 
--            AND pos_id IN(
--                SELECT pos_id FROM edw_prd.dwd_trd_pos_bill_di WHERE ds = '${bizdate}' and pay_status='2'
--            )
--        GROUP BY dish_connect_stan_id,ds,store_code,busi_date,COALESCE(actual_price,dish_price),dish_full_name
--    ) a
--)
INSERT OVERWRITE TABLE alg_prd.ods_forecast_dish_classify_basedata_di PARTITION (ds = '${bizdate}')
SELECT 
    a.store_code
    ,case when dish_type_children_name in ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒') then '4567'
          when dish_type_children_name in ('拼锅类','单锅类','小锅类','四宫格类') then '19999' 
          when dish_type_children_name = '饮料' then '1301' 
               else dish_type_children_code END AS dish_type_children_code
    ,SUM(NVL(b.sale_quantity,0)) AS sale_quantity
FROM 
    (SELECT
        store_code,dish_type_children_code,mdm_dish_id,ds,dish_type_parent_name,dish_type_children_name
    FROM cmdm.dim_itm_dish
    WHERE is_delete = 'N' 
      AND is_sale = 'Y'
      AND dish_type IN ('1','2')
      AND ds = '${bizdate}'
        --0914增加酒水大类
        --AND (dish_type_children_name 
        --    IN ('丸滑类','豆面制品','牛羊肉类','叶菜类','经典火锅菜','水产及其制品','根茎与菌类','特色菜类','小吃类','主食类')
        --OR dish_type_children_code IN ('4567') )

        

		AND (dish_type_children_name in ("牛羊肉类","主食类","豆面制品","水产及其制品","经典火锅菜","丸滑类","根茎与菌类","小吃类","特色菜类","叶菜类")
		OR dish_type_children_name in ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒','拼锅类','单锅类','小锅类','四宫格类','饮料'))


    ) a 
LEFT JOIN 
    (SELECT
        dish_connect_stan_id
        ,CAST(SUM(pay_quantity) AS BIGINT ) sale_quantity
        ,ds
    FROM (SELECT dish_connect_stan_id,NVL(pay_quantity,0) + NVL(free_quantity,0) + NVL(gift_quantity,0) AS pay_quantity,ds 
                FROM edw_prd.dws_trd_dish_sale_shop_di
               WHERE ds = '${bizdate}' 
               --UNION ALL
               --SELECT dish_connect_stan_id,pay_quantity,ds 
               -- FROM pg
               --WHERE ds = '${bizdate}' 
               )
    GROUP BY dish_connect_stan_id,ds   
    ) b
ON a.ds = b.ds 
AND a.mdm_dish_id = b.dish_connect_stan_id
GROUP BY 
    a.store_code
    ,case 
        when dish_type_children_name in ('预调酒','酒水','白酒','黄酒','红酒','啤酒','现打酒水','鸡尾酒','果酒','白葡萄酒') then '4567' 
        when dish_type_children_name in ('拼锅类','单锅类','小锅类','四宫格类') then '19999' 
        when dish_type_children_name = '饮料' then '1301' 
    else dish_type_children_code end
    ,a.ds
;



