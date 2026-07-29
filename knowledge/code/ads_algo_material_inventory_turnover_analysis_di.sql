--@exclude_input=alg_prd.turnover_info
--@exclude_input=udi.src_chain_scm_material_category_rel_df
--@exclude_input=alg_prd.ads_algo_material_category_turnover_di
--@exclude_input=alg_prd.total_reduce_sale_info
--@exclude_input=alg_prd.interval
--@exclude_input=alg_prd.date_info
--@exclude_input=alg_prd.inventory_count
--@exclude_input=alg_prd.order_info
--@exclude_input=alg_prd.scm_collect_info
--@exclude_input=alg_prd.forecast_info
--@exclude_input=alg_prd.reduce_sale_info
--@exclude_input=alg_prd.store_info
--@exclude_input=alg_prd.recommend_info
--@exclude_input=alg_prd.result
--@exclude_input=alg_prd.material_category
--@exclude_input=udi.ods_supc_gyl_t_hi_order_hh_df
--@exclude_input=udi.ods_supc_gyl_t_base_organization_hh_df
--@exclude_input=udi.ods_supc_gyl_t_hi_order_item_hh_df
--@exclude_input=udi.ods_chain_scm_material_change_record_df
--@exclude_input=alg_prd.ads_forecast_dish_sale_data_fusion_di
--@exclude_input=alg_prd.ads_material_recommend_num_di
--@exclude_input=cmdm.dim_date_ya
--odps sql 
--********************************************************************--
--创建时间:2023-08-25 18:28:37
--创建者:李越-数据组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--odps sql 
--********************************************************************--
--创建时间:2023-08-23 10:45:51
--创建者:李越-数据组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
SET odps.sql.hive.compatible=true;

with turnover_info as (
    SELECT shop_id,material_code, ds
    FROM 
    alg_prd.ads_algo_material_category_turnover_di
    WHERE 
    ds='${today}'
    and parent_category_name in ("酒水","冷冻","果蔬","保鲜","常温","成品菜","火锅底料")
    -- and shop_id='4010F6F09A77ACE2000163E06628F014'
),

material_category AS (
    SELECT 
        material_code,category_name,parent_category_name,category_id,parent_category_id
    FROM 
        udi.src_chain_scm_material_category_rel_df
    WHERE ds = MAX_PT ('udi.src_chain_scm_material_category_rel_df')
    AND parent_category_name NOT IN ('杂货','测试菜单分类1')
),

store_info as (
 select 
 store_code,
 store_name,
 store_type, --大陆非大陆
 country_name,
 province_name,
 city_name,
 pos_store_id,
 sap_store_id,
 area_level, -- 城市级别
 store_status_code, --营业状态编码
 store_close_date， --闭店日期
 real_tabs_num, --实际桌数
 ds
 from 
 cmdm.dim_pub_store_basic
 where
 ds = '${today}' 
 and store_status_code in (0)
),

date_info as (
 select
 TO_CHAR(date_time,'yyyymmdd') as ds,
 is_first_half_year,
 quarter_of_year,
 is_weekend,
 is_holiday,
 holiday_type
 from
 cmdm.dim_date_ya
 WHERE 
 TO_CHAR(date_time,'yyyymmdd')='${today}' 
),

recommend_info as (
 select
 orderdate,
 store_code,
 material_code,
 material_name,
 GET_JSON_OBJECT(calc_log,'$.tgt_inv.fc_list') AS forecast
 ,GET_JSON_OBJECT(calc_log,'$.tgt_inv.divides') AS divides -- abc品
 ,GET_JSON_OBJECT(calc_log,'$.fc_inv.trans_inventory_all') AS trans_inventory_all -- 在途库存
 ,NVL(GET_JSON_OBJECT(calc_log, CONCAT("$.fc_inv.trans_inventory.", '${today}', ".unsigned_inventory")),0) AS trans_inventory_today -- 今日在途
 ,NVL(GET_JSON_OBJECT(calc_log, CONCAT("$.fc_inv.trans_inventory.", '${today+1}', ".unsigned_inventory")),0) AS trans_inventory_tomorrow -- 今日已开
 ,GET_JSON_OBJECT(calc_log,'$.fc_inv.real_calc_sell') AS real_calc_sell -- 今日实际出库
 ,GET_JSON_OBJECT(calc_log,'$.receive') AS receive -- 今日领用
 ,GET_JSON_OBJECT(calc_log,'$.real_inventory') AS real_inventory, -- 真实库存
 recommendnum, --策略开货推荐数
 recommendunit, --开货单位
 recommendunitcode, --开货单位code
 sourcecode, -- 蜀海物料单位标识
 unitdenominator, --分母
 unitmolecule, -- 分子
 business_type, --直送非直送
 status -- 开货状态
 from
 alg_prd.ads_material_recommend_num_di
 WHERE 
 ds='${today}'
 and SUBSTR(currentdate,12,19)>="14:00:00"
 and SUBSTR(currentdate,12,19)<="15:00:00"
),

interval AS ( --8点库存
    SELECT 
        shop_id,material_code,material_name,available_stock,material_unit
    FROM 
        alg_prd.dws_stock_goods_inventory_snapshot_day_df
    WHERE 
        ds = '${today}'
    AND surplus_available_stock > 0
),

dish_status as ( -- 物料在售状态
    select 
    DISTINCT store_code,material_code, '1' as is_sale
    FROM 
    (
    select
    store_code,
    material_code,
    dish_unicode,
    is_sale,
    is_delete
    from
    alg_prd.dwd_dish_status_df
    where
    ds = MAX_PT('alg_prd.dwd_dish_status_df')
    and is_sale="Y" and is_delete="N"
    )
),

inventory_count AS ( --盘点
    SELECT
    t1.shop_id,
    t1.inventory_date,
    t1.material_code,
    sorting_inventory, --盘点数
    sum(change_amount) as change_amount --盘差
    FROM
    (
        SELECT 
        shop_id,inventory_date,material_code,sorting_inventory
        FROM 
        (SELECT 
            shop_id,SUBSTR(REPLACE(inventory_date,'-',''),1,8) AS inventory_date,sorting_inventory,material_code
            ,ROW_NUMBER() OVER (PARTITION BY SUBSTR(REPLACE(inventory_date,'-',''),1,8),shop_id,material_code ORDER BY inventory_date DESC) rn 
        FROM 
            udi.ods_chain_scm_inventory_count_details_df
        WHERE 
            ds = max_pt('udi.ods_chain_scm_inventory_count_details_df')
            AND inventory_date 
            BETWEEN CONCAT(TO_CHAR(TO_DATE('${today}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00') 
            AND CONCAT(TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),1,'dd'),'yyyy-mm-dd'),' ','08:00:00')
        )
        WHERE rn = 1   
    ) t1
    JOIN 
    (
        SELECT 
            shop_id,SUBSTR(REPLACE(inventory_date,'-',''),1,8) AS inventory_date,material_code,change_amount
        FROM 
            udi.ods_chain_scm_inventory_count_details_df
        WHERE 
            ds = max_pt('udi.ods_chain_scm_inventory_count_details_df')
            AND inventory_date 
            BETWEEN CONCAT(TO_CHAR(TO_DATE('${today}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00') 
            AND CONCAT(TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),1,'dd'),'yyyy-mm-dd'),' ','08:00:00')
    
    ) t2
    ON  t1.shop_id=t2.shop_id and t1.inventory_date=t2.inventory_date and t1.material_code=t2.material_code
    group by t1.shop_id,t1.inventory_date,t1.material_code,t1.sorting_inventory 
),

forecast_info as (
    select
    store_code, material_code, fc_list
    from
    alg_prd.ads_forecast_dish_sale_data_fusion_di
    where
    ds='${today}'
),

sell AS(
    SELECT 
    shop_id,material_code,avg_hight_dailysales,avg_low_dailysales
    FROM 
        alg_prd.ads_algo_material_avg_dailysales_df 
    WHERE 
    ds = '${today}'
),

order_info as (
    SELECT 
    sap_code,
    b.order_code,
    short_name,
    sap_product_code,
    b.unit_no,
    item_status,
    unit_molecule,
    real_ship_num,
    (real_ship_num*unit_molecule)/unit_denominator as real_ship_num_with_spec,
    order_date,
    TO_CHAR(d.receive_time,'yyyymmdd') as receive_time
    FROM 
    (
        SELECT  
            order_code      -- 订单编码
            ,customer_code  -- 顾客编码
            ,delivery_date  -- 交货日期
        FROM udi.ods_supc_gyl_t_hi_order_hh_df 
        WHERE ds=MAX_PT ('udi.ods_supc_gyl_t_hi_order_hh_df')
        AND CAST(hh as INT)= (SELECT MAX(CAST (hh as INT )) 
        FROM udi.ods_supc_gyl_t_hi_order_hh_df 
        WHERE ds=MAX_PT ('udi.ods_supc_gyl_t_hi_order_hh_df'))
        -- AND order_status in ('finish','process')
        ) a 
    INNER JOIN 
    (
        SELECT  
            order_code          -- 订单编码
            ,sap_product_code   -- 物料编码
            ,item_status        -- 物料状态
            ,nvl(real_ship_num,order_num) as real_ship_num  -- 实收数量
            ,unit_no            -- 物料开货单位编码
            ,TO_CHAR(create_time,'yyyymmdd') as order_date
        FROM  udi.ods_supc_gyl_t_hi_order_item_hh_df 
        WHERE  ds= MAX_PT ('udi.ods_supc_gyl_t_hi_order_item_hh_df ')
        AND CAST(hh as INT)= (SELECT MAX(CAST (hh as INT )) 
        FROM udi.ods_supc_gyl_t_hi_order_item_hh_df 
        WHERE ds=MAX_PT ('udi.ods_supc_gyl_t_hi_order_item_hh_df'))
        AND TO_CHAR(create_time,'yyyymmdd') = '${today}'
        -- AND item_status IN ('ready','delivery','init')  -- 备货中、配送中、待处理
        ) b 
    ON a.order_code = b.order_code
    INNER JOIN (
        SELECT  
            code            -- 顾客编码
            ,sap_code       -- sap门店编码
            ,short_name     -- 门店简称
            ,level          -- 门店级别
        FROM  udi.ods_supc_gyl_t_base_organization_hh_df 
        WHERE  ds=MAX_PT ('udi.ods_supc_gyl_t_base_organization_hh_df')
        AND CAST(hh as INT)= (SELECT MAX(CAST (hh as INT )) 
        FROM udi.ods_supc_gyl_t_base_organization_hh_df 
        WHERE ds=MAX_PT ('udi.ods_supc_gyl_t_base_organization_hh_df'))
        ) c 
    ON a.customer_code = c.code
    JOIN (
        SELECT open_bill_id,material_id,material_name,open_bill_date,receive_time
        FROM 
        udi.src_chain_scm_receive_bill_detail_df
        WHERE 
        ds=MAX_PT ('udi.src_chain_scm_receive_bill_detail_df')
    ) d
    ON b.order_code=d.open_bill_id and b.sap_product_code=d.material_id
    LEFT JOIN 
        (SELECT 
            material_unit_code AS material_unit,material_code AS material,unit_denominator ,unit_molecule 
        FROM 
            alg_prd.dwd_jxc_scm_stock_material_unit_df
        WHERE ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
        ) e
    ON b.sap_product_code = e.material AND b.unit_no = e.material_unit
),

reduce_sale_info as (
    SELECT 
    shop_id,material_code
    ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
    AS busi_date
    ,ABS(ROUND(SUM(NVL(change_amount,0)),2)) AS sale_quantity1
    ,ABS(CAST(SUM((change_amount * unit_molecule) / unit_denominator) AS DOUBLE)) as reduce_sale_num_today 
    FROM udi.ods_chain_scm_material_change_record_df a 
    LEFT JOIN 
    (SELECT 
        material_unit_code AS material_unit,material_code AS material,unit_denominator ,unit_molecule 
    FROM 
        alg_prd.dwd_jxc_scm_stock_material_unit_df
    WHERE ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
    ) b 
    ON a.material_code = b.material AND a.material_unit_code = b.material_unit
    WHERE ds = MAX_PT ('udi.ods_chain_scm_material_change_record_df')
    AND change_type = 'REDUCE_SALE'
    AND change_time 
    BETWEEN CONCAT(TO_CHAR(TO_DATE('${today}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00') 
    AND CONCAT(TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),1,'dd'),'yyyy-mm-dd'),' ','08:00:00')
    GROUP BY shop_id,material_code
    ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
),

scm_collect_info as (
    SELECT 
        shop_id,material_code
        ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
        AS busi_date
        ,ABS(CAST(SUM((change_amount * unit_molecule) / unit_denominator) AS DOUBLE)) as scm_collect_num_today 
    FROM udi.ods_chain_scm_material_change_record_df a 
    LEFT JOIN 
        (SELECT 
            material_unit_code AS material_unit,material_code AS material,unit_denominator ,unit_molecule 
        FROM 
            alg_prd.dwd_jxc_scm_stock_material_unit_df
        WHERE ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
        ) b 
    ON a.material_code = b.material AND a.material_unit_code = b.material_unit
    WHERE ds = MAX_PT ('udi.ods_chain_scm_material_change_record_df')
    AND change_type in ("SCM_COLLECT_TYPE_NEW_01","SCM_COLLECT_TYPE_NEW_02","SCM_COLLECT_TYPE_NEW_03","SCM_COLLECT_TYPE_NEW_04","SCM_COLLECT_TYPE_NEW_05","SCM_COLLECT_TYPE_NEW_06","SCM_COLLECT_TYPE_NEW_07")
    AND change_time 
    BETWEEN CONCAT(TO_CHAR(TO_DATE('${today}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00') 
    AND CONCAT(TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),1,'dd'),'yyyy-mm-dd'),' ','08:00:00')
    GROUP BY shop_id,material_code
    ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
),

total_reduce_sale_info as (
    SELECT 
        shop_id,material_code
        ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
        AS busi_date
        ,ABS(CAST(SUM((change_amount * unit_molecule) / unit_denominator) AS DOUBLE)) as total_reduce_sale_num_today 
    FROM udi.ods_chain_scm_material_change_record_df a 
    LEFT JOIN 
        (SELECT 
            material_unit_code AS material_unit,material_code AS material,unit_denominator ,unit_molecule 
        FROM 
            alg_prd.dwd_jxc_scm_stock_material_unit_df
        WHERE ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
        ) b 
    ON a.material_code = b.material AND a.material_unit_code = b.material_unit
    WHERE ds = MAX_PT ('udi.ods_chain_scm_material_change_record_df')
    AND change_type LIKE "%REDUCE%"
    AND change_time 
    BETWEEN CONCAT(TO_CHAR(TO_DATE('${today}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00') 
    AND CONCAT(TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),1,'dd'),'yyyy-mm-dd'),' ','08:00:00')
    GROUP BY shop_id,material_code
    ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
),

result as (
SELECT 
-- b.pos_store_id,
b.store_code,
b.store_name,
b.store_type,
-- b.country_name,
-- b.province_name,
-- b.city_name,
-- b.area_level, --城市级别
-- b.store_status_code, --门店状态
-- b.real_tabs_num, --实际桌数
d.parent_category_name,
-- d.parent_category_id,
d.category_name,
-- d.category_id,
a.material_code,
a.material_name,
a.recommendunit,
-- a.recommendunit,
-- a.recommendunitcode,
-- a.divides, -- abc类

NVL(e.fc_list, '[]') as fc_list, -- 预测list
NVL(a.recommendnum, 0) as recommendnum, -- 推荐开货数

NVL(i.real_ship_num, 0) as real_ship_num, -- 实际收货数量
NVL(i.real_ship_num_with_spec, 0) as real_ship_num_with_spec, -- 实际收货数量
i.receive_time as receive_time,

-- a.sale_quantity, -- 当日销售出库
NVL(f2.sale_quantity1, 0) as sale_quantity,
NVL(h.available_stock, 0) as available_stock, -- 当日8点库存水平

-- d.trans_inventory_all, -- 在途库存
-- d.real_inventory, -- 真实库存
-- d.status, -- 开货状态

NVL(ROUND(f.total_reduce_sale_num_today,2),0) as total_reduce_sale_num_today , -- 总出库
NVL(ROUND(f2.reduce_sale_num_today,2),0) as reduce_sale_num_today, -- 销售出库
NVL(ROUND(f3.scm_collect_num_today,2),0) as scm_collect_num_today, --领用出库

NVL(g.sorting_inventory,-1) as sorting_inventory, -- 盘点数
NVL(g.change_amount,-1) as change_amount, -- 盘差

-- h.avg_hight_dailysales, -- 高峰销量
-- h.avg_low_dailysales, -- 低峰销量

-- c.is_first_half_year,
-- c.quarter_of_year,
-- c.holiday_type,
-- c.is_holiday,
c.is_weekend,
a.orderdate as order_date
FROM 
turnover_info tur
LEFT JOIN 
store_info b
on tur.shop_id=b.pos_store_id
LEFT JOIN 
date_info c
on tur.ds=c.ds
LEFT JOIN 
recommend_info a
on a.material_code=tur.material_code
and a.store_code=b.store_code
LEFT JOIN 
material_category d
on a.material_code=d.material_code
LEFT JOIN 
forecast_info e
on a.store_code=e.store_code and a.material_code=e.material_code
LEFT JOIN 
total_reduce_sale_info f
on b.pos_store_id=f.shop_id and a.material_code=f.material_code and a.orderdate=f.busi_date
LEFT JOIN 
reduce_sale_info f2
on b.pos_store_id=f2.shop_id and a.material_code=f2.material_code and a.orderdate=f2.busi_date
LEFT JOIN 
scm_collect_info f3
on b.pos_store_id=f3.shop_id and a.material_code=f3.material_code and a.orderdate=f3.busi_date
LEFT JOIN 
inventory_count g
on b.pos_store_id=g.shop_id and a.material_code=g.material_code and a.orderdate=g.inventory_date
LEFT JOIN 
interval h
on b.pos_store_id=h.shop_id and a.material_code=h.material_code
LEFT JOIN 
order_info i
on b.sap_store_id=i.sap_code and a.material_code=i.sap_product_code and a.orderdate=i.order_date
)


INSERT INTO TABLE alg_prd.ads_algo_material_inventory_turnover_analysis_di
PARTITION (ds='${today}')
SELECT 
    store_code
    , store_name
    , store_type
    , parent_category_name
    , category_name
    , material_code
    , material_name
    , recommendunit
    , fc_list
    , recommendnum
    , real_ship_num
    , real_ship_num_with_spec
    , sale_quantity
    , total_reduce_sale_num_today
    , reduce_sale_num_today
    , scm_collect_num_today
    , available_stock
    , change_amount
    , sorting_inventory
    , is_weekend
    , receive_time
    , order_date
    FROM 
    result 
;






