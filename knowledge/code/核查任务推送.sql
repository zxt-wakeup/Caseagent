 SELECT 
store_name,
NVL(shop_id,'-'),
category_name,
a.material_code,
material_name,
NVL(business_type,'-'),
NVL(IF(source_code='','-',source_code),'-'),
NVL(status,'-'),
NVL(version,'-'),
a.status IN (0,3),
 a.divides = 'A',
 (surplus_available_stock + trans_inventory_today + recommendnum) < (sell_num_hight * 5),
 surplus_available_stock,
 trans_inventory_today,
 recommendnum,
 sell_num_hight,
CASE 
    WHEN a.status = 1 THEN '异常（入参异常）'
    WHEN a.status = 2 THEN '正常（符合预期的错误）'
    WHEN a.status IN (0,3) AND a.divides = 'A' AND ((surplus_available_stock + trans_inventory_today) > (sell_num_hight * 6) or (surplus_available_stock + trans_inventory_today) < (sell_num_hight * 6) AND (surplus_available_stock + trans_inventory_today) > (max_qty * 3)) THEN '异常（库存充足不需要订货）'
    WHEN a.status IN (0,3) AND a.divides IN ('B','C') AND ((surplus_available_stock + trans_inventory_today) > (sell_num_hight * 5) or (surplus_available_stock + trans_inventory_today) < (sell_num_hight * 5) AND (surplus_available_stock + trans_inventory_today) > (max_qty * 3)) THEN '异常（库存充足不需要订货）'
    WHEN a.status IN (0,3) AND a.divides = 'A' AND (surplus_available_stock + trans_inventory_today + recommendnum) < (sell_num_hight * 5) THEN '异常（库存不足）'
    WHEN a.status IN (0,3) AND a.divides IN ('B','C') AND (surplus_available_stock + trans_inventory_today + recommendnum) < (sell_num_hight * 4) THEN '异常（库存不足）'
    WHEN a.status IN (0,3) AND a.divides = 'A' AND (surplus_available_stock + trans_inventory_today ) > (sell_num_hight * 4) AND recommendnum > 0 AND (surplus_available_stock + trans_inventory_today + recommendnum) > (sell_num_hight * 5) THEN '异常（推荐异常高需拦截）'
    WHEN a.status IN (0,3) AND a.divides IN ('B','C') AND (surplus_available_stock + trans_inventory_today ) > (sell_num_hight * 3) AND recommendnum > 0 AND (surplus_available_stock + trans_inventory_today + recommendnum) > (sell_num_hight * 5) THEN '异常（推荐异常高需拦截）'
    WHEN a.status IN (0,3) AND (surplus_available_stock + trans_inventory_today + recommendnum) < (max_qty * 3) THEN '正常（加量评估）'
    WHEN a.status IN (0,3) AND (surplus_available_stock) < (sell_num_hight) THEN '异常（今日缺货预警）'
    WHEN a.status IN (0,3) AND (surplus_available_stock + trans_inventory_today) < (sell_num_hight * 2) THEN '异常（明日缺货预警）'
    WHEN a.status IN (0,3) AND real_calc_sell > sell_num_hight THEN '异常（今日出库量过大）'
    ELSE '正常'
END ,
'未核查',
NVL(recommendnum_1,'-'),
IF(recommendunit = '','-',recommendunit),
NVL(recommendnum,'-'),
NVL(material_base_unit_name,'-'),

NVL(surplus_available_stock,'0'),
NVL(change_amount,'0'),

NVL(real_calc_sell,'0'),
NVL(receive,'0'),
NVL(real_inventory,'0'),
NVL(trans_inventory_all_real,'0'),
NVL(trans_inventory_today,'0'),

NVL(trans_inventory_all,'0'),
NVL(ROUND(sell_num_low,2),'0'),
NVL(ROUND(sell_num_hight,2),'0'),
NVL(max_qty,'-') AS max_30_sales,

NVL(divides,'-'),
NVL(safe_day,'0'),
NVL(forecast,'-'),
NVL(ROUND(reduce_last1, 2),'0')
FROM 
alg_prd.ads_algo_material_recommend_check_df AS a
WHERE 
ds = '20230731'
AND a.store_name IN ('西安十店')
and material_name="青岛9度（500ML*12瓶/件）"
AND parent_category_name IN ('酒水')
ORDER BY 
NVL(recommendnum,'-') DESC;


SELECT 
    *
FROM 
    alg_prd.ads_material_recommend_num_di 
WHERE
    ds = '20230731'    
    AND shopname IN ('西安十店')
    and material_name="青岛9度（500ML*12瓶/件）"


select a.store_name,a.material_name,a.recommendnum,b.recommendnum
FROM 
alg_prd.ads_algo_material_recommend_check_df AS a
JOIN 
alg_prd.ads_material_recommend_num_di as b
on a.ds=b.ds and a.store_name=b.shopname and a.material_name=b.material_name
WHERE 
a.ds = '20230731'
-- AND a.store_name IN ('西安十店')
-- and a.material_name="青岛9度（500ML*12瓶/件）"
and a.recommendnum!=b.recommendnum