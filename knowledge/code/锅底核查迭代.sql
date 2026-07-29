--odps sql 
--********************************************************************--
--创建时间:2023-08-17 16:57:50
--创建者:李越-数据组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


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
    WHEN a.status IN (0,3) AND (real_inventory+trans_inventory_today+recommendnum-sell_num) / sell_date_sell_num<1 and recommendnum=0 THEN '异常（有消耗未出数）'
    WHEN a.status IN (0,3) AND reduce_last1<yesterday_sell_num/3 THEN '异常（昨日销量异常少）'
    WHEN a.status IN (0,3) AND recommendnum>(2*order_date_sell_num+4) and recommendnum>0 THEN '异常（今日出库量过大）'
    WHEN a.status IN (0,3) AND (trans_inventory_all-trans_inventory_today) > 0 and change_amount!=0 THEN '异常（未收货预警）'
    WHEN a.status IN (0,3) AND (real_inventory+trans_inventory_today+recommendnum-sell_num)/sell_date_sell_num<1.5 THEN '异常（库存不足）'
    WHEN a.status IN (0,3) AND (real_inventory+trans_inventory_today) < sell_num THEN '异常（明日库存不足）'
    WHEN a.status IN (0,3) AND real_inventory<order_date_sell_num THEN '异常（今日库存不足）'
    WHEN a.status IN (0,3) AND real_calc_sell>order_date_sell_num * sell_rate THEN '异常（今日出库过大）'
    WHEN a.status IN (0,3) AND (real_inventory+trans_inventory_today+recommendnum-sell_num) > (2 * sell_date_sell_num+2) AND  recommendnum>0 THEN '异常（库存过多）'
    WHEN a.status IN (0,3) AND a.material_code IN ("4034560","1500065","4026545","4034561","4027691","4034005","4027693") AND real_inventory>30 THEN '异常（盘点异常）'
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

    NVL(trans_inventory_all,'0'),
    NVL(ROUND(sell_num_low,2),'0'),
    NVL(ROUND(sell_num_hight,2),'0'),
    NVL(max_qty,'-') AS max_30_sales,

    NVL(divides,'-'),
    NVL(safe_day,'0'),
    NVL(forecast,'-'),
    NVL(reduce_last1,'0')
FROM 
    (
    SELECT tmp.*,
        if (hour(current_timestamp()) < 19, 0.3, 0.8) as sell_rate,
        if (WEEKDAY(TO_DATE(tmp.ds,'yyyymmdd'))<4,sell_num_low,sell_num_hight) as order_date_sell_num,
        if (WEEKDAY(CAST(DATE_ADD(TO_DATE(tmp.ds,'yyyymmdd'),-1) as DATETIME )) < 4,sell_num_low,sell_num_hight) as yesterday_sell_num,
        if (WEEKDAY(CAST(DATE_ADD(TO_DATE(tmp.ds,'yyyymmdd'),2) as DATETIME )) < 4,sell_num_low,sell_num_hight) as sell_date_sell_num
    FROM 
        alg_prd.ads_algo_material_recommend_check_df tmp
    WHERE 
        tmp.ds = '20230817'
    AND tmp.store_name IN ('西安十一店','西安四十七店','西安三十八店','北京三店','北京十一店','北京十七店','北京十九店','北京三十五店','北京九十三店','北京四十三店','北京五十店','北京五十一店','北京五十五店')
    AND tmp.parent_category_name IN ('火锅底料')
    ) AS a 
ORDER BY 
    NVL(recommendnum,'-') DESC;



