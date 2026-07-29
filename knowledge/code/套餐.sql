--odps sql 
--********************************************************************--
--创建时间:2023-02-02 15:39:31
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

SELECT *
FROM cmdm.dim_itm_dish
WHERE ds = 20230201
AND dish_type = '4'
AND store_code = '120441'
;

SELECT *
FROM uds.ads_itm_mainland_dish_combo_detail_mi
WHERE ms = 202302
;

SELECT *
FROM edw_prd.dws_trd_dish_sale_shop_di
WHERE ds = 20230201
AND store_code = '120441'
;




	SELECT dish_connect_stan_id,ds,store_code
        , busi_date
		, dish_full_name
        , COALESCE(actual_price,dish_price) 						AS dish_price
		, max(dish_name) 											AS dish_name
		, max(dish_type) 											AS dish_type
		, SUM(quantity) 											AS saleQuantity
		, SUM(if(dish_abnormal_status = 'retreat', quantity, 0)) 	AS retreatQuantity
		, SUM(if(dish_abnormal_status = 'freeCharge', quantity, 0)) AS freeQuantity
		, SUM(if(dish_abnormal_status = 'gift', quantity, 0)) 		AS giftQuantity 
		, SUM(if(dish_abnormal_status = 'couponing', quantity, 0)) 	AS couponQuantity
		, SUM(COALESCE(service_charge_money, 0)) 					AS serviceChargeMoney
		, SUM(COALESCE(ignore_money, 0)) 							AS ignoreMoney
		, SUM(COALESCE(dish_discount_money, 0)) 					AS dishDiscountMoney
		, SUM(COALESCE(gift_card_money, 0)) 						AS giftCardMoney
		, SUM(COALESCE(avg_bill_discount_money, 0)) 				AS avgMoney
		, COUNT(DISTINCT pos_id)									AS order_quantity  -- 订单量
	FROM edw_prd.dwd_trd_order_di 
    where substr(ds,1,6)=substr('${bizdate}',1,6)
	    and is_combo_detail = 'Y' --只取套餐明细数据
	    AND dish_type IN ('1', '3', '4') --
		AND pos_id IN(
			SELECT pos_id FROM edw_prd.dwd_trd_pos_bill_di WHERE substr(ds,1,6)=substr('${bizdate}',1,6) and pay_status='2'
		)
	GROUP BY dish_connect_stan_id,ds,store_code,busi_date,COALESCE(actual_price,dish_price),dish_full_name


SELECT *
FROM edw_prd.dwd_trd_order_di 
    where substr(ds,1,6)=substr('${bizdate}',1,6)
	    and is_combo_detail = 'Y' --只取套餐明细数据
	    AND dish_type IN ('1', '3', '4') --
AND store_code = '120441'
;


-------获取套餐明细数据 
select 
    a.dish_connect_stan_id,                           	--菜品主键
	a.saleQuantity-a.retreatQuantity-a.freeQuantity-a.giftQuantity 					AS pay_quantity,   --实收数量
    replace(a.busi_date,'-','') 	AS ds
from
(
	SELECT dish_connect_stan_id
		, SUM(quantity) 											AS saleQuantity
		, SUM(if(dish_abnormal_status = 'retreat', quantity, 0)) 	AS retreatQuantity
		, SUM(if(dish_abnormal_status = 'freeCharge', quantity, 0)) AS freeQuantity
		, SUM(if(dish_abnormal_status = 'gift', quantity, 0)) 		AS giftQuantity 
        , busi_date
        ,ds
        ,store_code
        , COALESCE(actual_price,dish_price) 						AS dish_price
		, dish_full_name
	FROM edw_prd.dwd_trd_order_di 
    where ds = '${bizdate}' 
	    and is_combo_detail = 'Y' --只取套餐明细数据
	    AND dish_type IN ('1', '3', '4') 
		AND pos_id IN(
			SELECT pos_id FROM edw_prd.dwd_trd_pos_bill_di WHERE ds = '${bizdate}' and pay_status='2'
		)
	GROUP BY dish_connect_stan_id,ds,store_code,busi_date,COALESCE(actual_price,dish_price),dish_full_name
) a
;


--从订单表 edw_prd.dwd_trd_pos_bill_di 里返回2023年1月份所有 曾经连续7天及以上 订单数在500桌以上 的门店store_code
SELECT 
FROM edw_prd.dwd_trd_pos_bill_di
WHERE ds = 


SELECT 
        store_code
        ,busi_date
        ,ds
        ,SUM(nvl(person_cou,0)) as person_cou
    FROM edw_prd.dwd_trd_pos_bill_di  
    WHERE ds = '${bizdate}'
    and pay_status = '2'
    GROUP BY 
        store_code
        ,busi_date
        ,ds
;

SELECT store_code
FROM (SELECT store_code
            ,row_number() OVER (PARTITION BY store_code, t_op ORDER BY busi_date) AS y_500
        FROM (SELECT store_code
                    ,busi_date
                    ,date_sub(TO_DATE(busi_date,'yyyy-mm-dd hh:mi:ss'),rank() over(partition by store_code order by busi_date)) AS t_op
                FROM ( SELECT store_code
                            ,busi_date
                            ,SUM(busi_table_cou) AS qty
                            FROM edw_prd.dwd_trd_pos_bill_di 
                            WHERE SUBSTR(ds,1,6) = '202301'
                            AND pay_status=2
                        GROUP BY store_code,busi_date
                    ) AS t_pos
                WHERE qty > 500
        )
)
WHERE y_500 >= 7
GROUP BY store_code
;
