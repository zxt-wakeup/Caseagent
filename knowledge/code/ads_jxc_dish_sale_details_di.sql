--odps sql 
--********************************************************************--
--创建时间:2023-03-17 11:27:03
--创建者:孙文润 
--所属主题：(算法域)
--功能说明：（ 菜品销量时间表 ）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


INSERT OVERWRITE TABLE alg_prd.ads_jxc_dish_sale_details_di PARTITION (ds)
    SELECT 
        pos.store_code      --门店编码
        ,item.dish_unicode  --菜品短编码
        ,item.dish_code  --菜品编码
        ,item.dish_name     --菜品名称
        ,item.dish_type_children_code --菜品小类编码
        ,item.dish_type_children_name --菜品小类名称
        ,pos.open_time      --菜品开台时间
        ,pos.time_slot      --菜品销售小时
        ,nvl(ord.saleQuantity,0)-nvl(ord.retreatQuantity,0)-nvl(ord.freeQuantity,0)-nvl(ord.giftQuantity,0)  AS real_qty   --销售数量
        ,item.standard_code    --规格编码',
	    ,item.standard_name    --规格名称',
        ,pos.ds --销售日期
    FROM edw_prd.dwd_trd_pos_bill_di pos 
    left join(
        SELECT 
            dish_connect_stan_id
            , pos_id
            ,dish_full_name
            , SUM(quantity) 											AS saleQuantity
            , SUM(if(dish_abnormal_status = 'retreat', quantity, 0)) 	AS retreatQuantity
            , SUM(if(dish_abnormal_status = 'freeCharge', quantity, 0)) AS freeQuantity
            , SUM(if(dish_abnormal_status = 'gift', quantity, 0)) 		AS giftQuantity 
        FROM edw_prd.dwd_trd_order_di 
        where ds = '${bizdate}'
        and (is_combo_detail IS NULL OR is_combo_detail = 'N')
	    AND dish_type IN ('1', '3', '4')
        group by 
            dish_connect_stan_id
            ,pos_id
            ,dish_full_name
        ) ord
    ON pos.pos_id = ord.pos_id
    LEFT JOIN(
     SELECT distinct 
        store_code,dish_code,dish_name,dish_unicode,mdm_dish_id,ds,dish_type_children_code,dish_type_children_name,standard_con[0] as standard_code,standard_con[1] as standard_name,pos_store_id,store_name
    FROM (
        SELECT 
            store_code,dish_code,dish_name,dish_unicode,mdm_dish_id,ds,dish_type_children_code,dish_type_children_name,split(standard_con,'--') as standard_con,pos_store_id,store_name
        FROM (
            SELECT 
                store_code
                ,dish_code
                ,dish_name
                ,dish_unicode
                ,max(concat(standard_code,'--',standard_name)) as standard_con
                ,pos_store_id
                ,store_name
                ,mdm_dish_id
                ,ds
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
            FROM cmdm.dim_itm_dish a 
            WHERE ds = '${bizdate}'
            AND is_sale = 'Y'
            AND is_delete = 'N'
            GROUP BY 
                store_code
                ,dish_code
                ,dish_name
                ,dish_unicode
                ,pos_store_id
                ,store_name
                ,dish_type_children_name
                ,dish_type_children_code
                ,mdm_dish_id
                ,ds
            )a 
        )b 
    ) item 
    ON ord.dish_connect_stan_id = item.mdm_dish_id
    AND pos.store_code = item.store_code
    AND pos.ds = item.ds

    WHERE pos.ds = '${bizdate}'
    and pos.pay_status = '2'
    and saleQuantity != 0
    AND nvl(ord.saleQuantity,0)-nvl(ord.retreatQuantity,0)-nvl(ord.freeQuantity,0)-nvl(ord.giftQuantity,0) > 0
    -- AND pos.store_code='100644'
    ;