--odps sql 
--********************************************************************--
--创建时间:2023-07-25 19:21:04
--创建者:李越-数据组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

-- select *
-- FROM 
-- alg_prd.ads_algo_material_recommend_check_df
-- WHERE 
-- ds='20230724'
-- limit 10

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
CASE 
    WHEN a.status = 1 THEN '异常（入参异常）'
    WHEN a.status = 2 THEN '正常（符合预期的错误）'
    WHEN a.status IN (0,3) AND a.divides = 'A' AND ((surplus_available_stock + trans_inventory_today) > (sell_num_hight * 6) or (surplus_available_stock + trans_inventory_today) < (sell_num_hight * 6) AND (surplus_available_stock + trans_inventory_all) > (max_qty * 3)) THEN '异常（库存充足不需要订货）'
    WHEN a.status IN (0,3) AND a.divides in ('B','C') AND ((surplus_available_stock + trans_inventory_today) > (sell_num_hight * 5) or (surplus_available_stock + trans_inventory_today) < (sell_num_hight * 5) AND (surplus_available_stock + trans_inventory_all) > (max_qty * 3)) THEN '异常（库存充足不需要订货）'
    WHEN a.status IN (0,3) AND a.divides = 'A' AND (surplus_available_stock + trans_inventory_today + recommendnum) < (sell_num_hight * 5) THEN '异常（库存不足）'
    WHEN a.status IN (0,3) AND a.divides in ('B','C') AND (surplus_available_stock + trans_inventory_today + recommendnum) < (sell_num_hight * 4) THEN '异常（库存不足）'
    WHEN a.status IN (0,3) AND a.divides = 'A' AND (surplus_available_stock + trans_inventory_today ) > (sell_num_hight * 4) AND recommendnum > 0 AND (surplus_available_stock + trans_inventory_today + recommendnum) > (sell_num_hight * 5) THEN '异常（推荐异常高需拦截）'
    WHEN a.status IN (0,3) AND a.divides in ('B','C') AND (surplus_available_stock + trans_inventory_today ) > (sell_num_hight * 3) AND recommendnum > 0 AND (surplus_available_stock + trans_inventory_today + recommendnum) > (sell_num_hight * 5) THEN '异常（推荐异常高需拦截）'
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
alg_prd_dev.ads_algo_material_recommend_check_df AS a
WHERE 
ds = '20230727'
AND a.store_name IN ('西安十一店','西安二十六店','西安二店','西安十五店','西安二十九店','西安三十三店','西安三十八店','西安四十二店','西安四十七店','西安五十八店','西安六店','西安九店','西安十店','西安十三店','西安十七店','西安十九店','西安二十店','西安二十二店','西安二十三店',
'西安二十七店','西安三十四店','西安三十六店','西安三十七店','西安四十六店','西安四十八店','西安五十三店','西安五十五店','西安六十店','西安六十四店','宝鸡一店','北京三店',
'北京十一店','北京十七店','北京十九店','北京三十五店','北京四十三店','北京五十店','北京五十一店','北京五十五店','北京九十三店')
AND parent_category_name IN ('酒水')
ORDER BY 
NVL(recommendnum,'-') DESC


select * from alg_prd_dev.ads_algo_material_recommend_check_df 
WHERE ds='20230727';

select * from alg_prd.ads_algo_material_recommend_check_token_di WHERE ds='20230725'

SELECT sheet_token
FROM (SELECT sheet_token
            ,row_number() OVER (PARTITION BY ds ORDER BY etl_time DESC) AS rn
        FROM alg_prd_dev.ads_algo_material_recommend_check_token_di
        WHERE ds = '20230727'
        AND type = '酒水'    
    )
WHERE rn = 1

select * from alg_prd_dev.src_feishu_material_recommend_check_di WHERE ds='20230727'

select * 
from alg_prd.src_feishu_material_recommend_check_di 
WHERE ds='2023072622'
and type='beverage'


select *
FROM alg_prd_dev.src_feishu_material_recommend_check_di 
WHERE ds = '2023072722'
AND type = 'beverage

SELECT shop_id,material_code,version,response_status
FROM alg_prd.dwd_feishu_material_recommend_check_df  
WHERE ds = '20230726'
AND type = 'beverage'
AND response_status = '200';



select *
FROM 
alg_prd.ods_feishu_material_recommend_check_di
WHERE hs='2023072718'

select *
FROM 
alg_prd_dev.src_feishu_material_recommend_check_di
WHERE ds='2023072722';

select *
FROM 
alg_prd_dev.ods_feishu_material_recommend_check_di
WHERE hs='2023072722';


select *
FROM 
alg_prd_dev.dwd_feishu_material_recommend_check_df
WHERE 
ds='20230727';

select *
FROM 
alg_prd.ads_algo_material_recommend_order_token_di
WHERE 
ds='20230727'