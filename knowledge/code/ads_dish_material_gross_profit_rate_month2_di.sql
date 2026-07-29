--odps sql 
--********************************************************************--
--创建时间:2023-09-25 11:20:13
--创建者:李越-数据组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE TABLE alg_prd.ads_dish_material_gross_profit_rate_mi PARTITION (ms='${ms}')


SELECT 
-- store_code,
ms,
dish_code,dish_name,material_code,
1-ROUND(actual_material_cost_price/single_sale_price_consumption, 4) as fact_profit_rate,
1-ROUND(theroy_material_cost_price/single_sale_price_consumption, 4) as theroy_profit_rate,
single_sale_price, --总销售额
single_sale_price_consumption, --税后销售额
actual_material_cost_price, -- 实际成本
theroy_material_cost_price, -- 理论成本
total_reduce_sale_num_today, --实际出库
material_cost_price, --"mbew成本单价"
sale_price, --"单天销售"
sale_quantity --"单天销量"
,actual_gross_profit_caiwu
,theore_gross_profit_caiwu
,price
,dish_price,
pay_quantity_conv,
after_tax_income,
theore_cost,
actual_cost,
cost_price,
theore_consumption_weight,
actual_consumption_weight,
product_weight,
material_loss_rate,
material_foaming_rate,
consumption_rate
FROM 
(
SELECT 
-- store_code,
ms,
dish_code,
dish_name,material_code
,actual_gross_profit_caiwu,theore_gross_profit_caiwu,
theore_cost,actual_cost,cost_price,theore_consumption_weight,actual_consumption_weight,
product_weight,dish_price,pay_quantity_conv,after_tax_income,price,
sale_price,sale_quantity,total_reduce_sale_num_today,consumption_rate,
material_loss_rate,material_foaming_rate,total_material_cost_price,material_cost_price,
ROUND(NVL(total_reduce_sale_num_today * material_cost_price/sale_quantity/(1-material_loss_rate), material_cost_price * product_weight/1000/(1-material_loss_rate)/material_foaming_rate), 4) as actual_material_cost_price,
ROUND(material_cost_price * product_weight/1000/ (1-material_loss_rate)/material_foaming_rate, 4) as theroy_material_cost_price,
ROUND(sale_price/sale_quantity, 4) as single_sale_price,
ROUND(sale_price/sale_quantity, 4) * (1-consumption_rate/100) as single_sale_price_consumption
FROM 
(
SELECT 
SUBSTR (busi_date,1,6) as ms,
a.dish_code,dish_name,material_code
,theore_cost,actual_cost,cost_price,theore_consumption_weight,actual_consumption_weight,price
dish_price,pay_quantity_conv,after_tax_income,consumption_rate,price,
product_weight,material_foaming_rate,material_loss_rate
,actual_gross_profit_caiwu,theore_gross_profit_caiwu
,sum(total_reduce_sale_num_today) as total_reduce_sale_num_today,
sum(total_reduce_sale_num_today*material_cost_price) as total_material_cost_price,
avg(material_cost_price) as material_cost_price,
sum(sale_price) as sale_price,
sum(sale_quantity) as sale_quantity
FROM 
alg_prd.ads_dish_material_gross_profit_rate3_di a
WHERE 
SUBSTR (ds,1,6) ='${ms}'
GROUP BY 
SUBSTR (busi_date,1,6),
a.dish_code,dish_name,material_code
,theore_cost,actual_cost,cost_price,theore_consumption_weight,actual_consumption_weight,
product_weight,material_foaming_rate,material_loss_rate,price
,actual_gross_profit_caiwu,theore_gross_profit_caiwu
,dish_price,pay_quantity_conv,after_tax_income,consumption_rate
) a
)
;
