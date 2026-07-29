--odps sql 
--********************************************************************--
--创建时间:2023-09-20 14:13:39
--创建者:李越-数据组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


INSERT OVERWRITE TABLE alg_prd.ads_dish_material_gross_profit_rate_di PARTITION (ds='${bizdate}')

SELECT 
busi_date, store_code, store_name, dish_type_children_code, dish_type_children_name,
dish_code, dish_name,dish_unicode,material_code,
single_sale_price,
single_sale_price_consumption,
ROUND(fact_cost_price,4) as fact_cost_price, 
ROUND(theroy_cost_price,4) as theroy_cost_price, 
1-ROUND(fact_cost_price/single_sale_price_consumption, 4) as fact_profit_rate,
1-ROUND(theroy_cost_price/single_sale_price_consumption, 4) as theroy_profit_rate,
theore_gross_profit_caiwu,actual_gross_profit_caiwu
FROM 
(
SELECT
a.busi_date, a.store_code, a.store_name, a.dish_type_children_code, a.dish_type_children_name,
a.dish_code, a.dish_name, a.dish_unicode,a.material_code,
consumption_rate,material_loss_rate,
theore_gross_profit as theore_gross_profit_caiwu,actual_gross_profit as actual_gross_profit_caiwu,
ROUND(sale_price/sale_quantity, 4) * (1-consumption_rate/100) as single_sale_price_consumption,
sale_quantity,sale_price,
sim_sale_quantity,total_sale_quantity,
ROUND(sale_price/sale_quantity, 4) as single_sale_price,
ROUND(material_cost_price*stock_usage/(1-material_loss_rate),4) as theroy_cost_price,
ROUND(ROUND(sim_sale_quantity/total_sale_quantity,4)*total_reduce_sale_num_today/(1-material_loss_rate)*material_cost_price/sale_quantity,4) as fact_cost_price
FROM 
(   SELECT 
    -- busi_date, store_code, store_name, dish_code, dish_name, stock_usage
    -- ,sale_price,sale_quantity,material_cost_price,total_reduce_sale_num_today
    *, rate*sale_quantity as sim_sale_quantity
    FROM 
    alg_prd.ads_dish_material_gross_profit_di 
    WHERE 
    ds='${bizdate}'
    -- and dish_code in ('09010311', '10020071', '10020075', '09010232', '09010009')
    -- and store_code in ("100632","100644","100656","100668","100680","100692","100704","100811","100971","100983","100995","101007","101019","101031","101055","101079","101127","101139","101153","101165","101177","101189","101201","101225","102244","102836","103014","105224","105309","105329","105406","105512","105607","106147","106218","106465","106534","106664","106767","106785","106853","107189","107272","107377","107515","107753","107858","107987","108056","108128","108138","108309","108467","108630","108679","108786","108944","109151","109429","109485","109623","109785","109805","110409","110766","110955","112232","112298","112539","112638","113096","113268","113559","113668","113956","113966","114440","114891","115126","115704","115816","116072","116597","117049","117679","117846","118215","118235","119118","119302","119319","119486","119561","120163","120441","120521","120601","121222","121313")
    -- and dish_code='09010311'
) a
left JOIN 
(
    SELECT 
    busi_date, store_code, store_name, dish_code,
    sum(rate*sale_quantity) as total_sale_quantity
    FROM 
    alg_prd.ads_dish_material_gross_profit_di
    WHERE 
    ds='${bizdate}'
    GROUP BY 
    busi_date, store_code, store_name, dish_code
) b
on a.busi_date=b.busi_date and a.store_code=b.store_code
and a.store_name=b.store_name and a.dish_code=b.dish_code
LEFT JOIN 
(
    SELECT 
    DISTINCT  store_code,dish_unicode,consumption_rate
    FROM 
    cmdm.dim_itm_dish
    WHERE ds=MAX_PT ('cmdm.dim_itm_dish')
) c
on a.store_code=c.store_code and a.dish_unicode=c.dish_unicode
LEFT JOIN 
(
    SELECT DISTINCT 
    store_name,dish_code,theore_gross_profit,actual_gross_profit,
    material_loss_rate,material_foaming_rate
    FROM 
    udi.manual_caiwu_store_dish_gross_profit_mi
    WHERE 
    ms=MAX_PT('udi.manual_caiwu_store_dish_gross_profit_mi')
) d
on a.store_name=d.store_name and a.dish_code=d.dish_code
)
;

