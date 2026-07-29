--odps sql 
--********************************************************************--
--创建时间:2023-09-22 11:05:34
--创建者:李越-数据组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


INSERT OVERWRITE TABLE alg_prd.ads_dish_material_gross_profit_rate2_di PARTITION (ds='${bizdate}')



SELECT 
busi_date,store_code,store_name,dish_type_children_code,dish_type_children_name,
dish_code,dish_name,material_code,
single_sale_price,
single_sale_price_consumption,
ROUND(actual_material_cost_price,4) as actual_material_cost_price, 
ROUND(theroy_material_cost_price,4) as theroy_material_cost_price, 
1-ROUND(actual_material_cost_price/single_sale_price_consumption, 4) as fact_profit_rate,
1-ROUND(theroy_material_cost_price/single_sale_price_consumption, 4) as theroy_profit_rate,
theore_gross_profit_caiwu,
actual_gross_profit_caiwu,
theore_cost,theore_cost,dish_price
FROM 
(
SELECT 
busi_date,a.store_code,a.store_name,dish_type_children_code,dish_type_children_name,
a.dish_code,c.dish_name,material_code, 
NVL(consumption_rate,100) as consumption_rate,
NVL(material_loss_rate,1) as material_loss_rate,
NVL(material_foaming_rate,1) as material_foaming_rate,
NVL(theore_gross_profit,-1) as theore_gross_profit_caiwu,
NVL(actual_gross_profit,-1) as actual_gross_profit_caiwu,
product_weight,
ROUND(sale_price/sale_quantity, 4) as single_sale_price,
ROUND(sale_price/sale_quantity, 4) * (1-consumption_rate/100) as single_sale_price_consumption,
ROUND(NVL(total_reduce_sale_num_today * material_cost_price/sale_quantity/(1-material_loss_rate), material_cost_price * product_weight/1000/(1-material_loss_rate)/material_foaming_rate), 4) as actual_material_cost_price,
ROUND(material_cost_price * product_weight/1000/ (1-material_loss_rate)/material_foaming_rate, 4) as theroy_material_cost_price
FROM 
(
    SELECT 
    busi_date,store_code,store_name,dish_type_children_code,dish_type_children_name,
    dish_code,material_code,new_stock_usage,
    material_cost_price,total_reduce_sale_num_today, 
    sum(sale_quantity*spec) as sale_quantity, sum(sale_price) as sale_price
    FROM 
    (
        SELECT 
        CASE
            WHEN rate=0.33 THEN 0.5
            WHEN rate=0.67 THEN 1
            ELSE 1
        END as spec,
        CASE
            WHEN rate=0.33 THEN 2*stock_usage
            ELSE stock_usage
        END as new_stock_usage,
        a.*
        FROM 
        alg_prd.ads_dish_material_gross_profit_di a
        WHERE 
        ds='${bizdate}'
        -- and store_code in ('113956')
        -- and store_name in ("北京五十九店")
        and store_name LIKE "%北京%"
        -- and dish_unicode in ("30270","20027","86617","30600","20014")
        and dish_code in ("03010027","09010232","09060100","70002045","03010013","10020071")
    )
    GROUP by busi_date,store_code,store_name,dish_type_children_code,dish_type_children_name,
    dish_code,material_code,new_stock_usage,
    material_cost_price,total_reduce_sale_num_today
) a
LEFT JOIN 
(
    SELECT 
    store_code,dish_code,consumption_rate,MAX(dish_name) AS dish_name
    FROM 
    cmdm.dim_itm_dish
    WHERE ds=MAX_PT ('cmdm.dim_itm_dish')
    -- and store_code in ('113956')
    -- and dish_code in ("03010027","09010232","09060100","70002045","03010013")
    GROUP BY store_code, dish_code,consumption_rate
) c
on a.store_code=c.store_code and a.dish_code=c.dish_code
LEFT JOIN 
(
    SELECT DISTINCT 
    store_name,dish_code,theore_gross_profit,actual_gross_profit,
    material_loss_rate,material_foaming_rate,product_weight, 
    theore_cost,actual_cost,dish_price,cost_price,theore_consumption_weight,
    pay_quantity_conv,after_tax_income,actual_consumption_weight
    FROM 
    udi.manual_caiwu_store_dish_gross_profit_mi
    WHERE 
    ms=MAX_PT('udi.manual_caiwu_store_dish_gross_profit_mi')
    -- and dish_code in ("09060100","09010232","09060100","70002045","03010013")
    -- and store_name in ('北京新四店')
) d
on a.store_name=d.store_name and a.dish_code=d.dish_code
)
;


