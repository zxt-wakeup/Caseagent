--odps sql 
--********************************************************************--
--创建时间:2025-05-23 15:57:24
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
with 
   open_num as (
       SELECT 
            shop_id,material_code,
            set_low_goods_arrived, --低峰日均开货
            set_tall_goods_arrived --高峰日均开货
        FROM alg_prd.dws_chain_scm_material_wlj_dwl_df a 
        WHERE ds = '${today-1}'
    )

,sell1_new AS --节假日修正高低峰的日均销量
    (SELECT 
        shop_id,material_code,
        avg_hight_dailysales, --高峰日均销量
        avg_low_dailysales --低峰日均销量
    FROM 
        alg_prd.ads_algo_material_avg_dailysales_fix_df 
    WHERE 
        ds = '${today-1}'
    )

,open_store as (
    SELECT
  pos_store_id,
  shop_name,
  material_code,
  material_name,
  category_id,
  category_name,
  parent_category_id,
  parent_category_name,
  material_base_unit_code,
  material_base_unit_name,
  stock_days,
  work_time,
  ds
 FROM alg_prd.ads_openstore_material_df
 WHERE ds = '${todayhh}'
)

,table1 as (
    select 
    a.pos_store_id,
    a.shop_name,
    a.material_code,
    a.material_name,
    nvl(b.set_low_goods_arrived,0) as set_low_goods_arrived,
    nvl(b.set_tall_goods_arrived,0) as set_tall_goods_arrived,
    nvl(c.avg_hight_dailysales,0) as avg_hight_dailysales,
    nvl(c.avg_low_dailysales,0) as avg_low_dailysales
from open_store a
left join open_num b
on a.pos_store_id = b.shop_id
and a.material_code = b.material_code
left join sell1_new c
on a.pos_store_id = c.shop_id
and a.material_code = c.material_code
GROUP BY a.pos_store_id,
    a.shop_name,
    a.material_code,
    a.material_name,
    nvl(b.set_low_goods_arrived,0),
    nvl(b.set_tall_goods_arrived,0),
    nvl(c.avg_hight_dailysales,0),
    nvl(c.avg_low_dailysales,0)
)

-- 主查询，计算比率
,ratio1 as (
    SELECT 
    a.pos_store_id,
    a.material_code,
    -- 计算（低峰日均开货量*4 + 高峰日均开货量*3）/（低峰日均销*4 + 高峰日均销*3） - 1
    abs(nvl(((a.set_low_goods_arrived * 4 + a.set_tall_goods_arrived * 3) / 
     (a.avg_low_dailysales * 4 + a.avg_hight_dailysales * 3) - 1),0)) AS ratio
FROM table1 a
)
-- select count(*) from ratio1;
,need as 
(
    select pos_store_id,material_code
from ratio1 
where ratio > 0.15
GROUP BY pos_store_id,material_code
)

,theory AS 
(
    SELECT  pos_store_id
            ,shop_name
            ,material_code
            ,material_name
            ,inventory_date
            ,set_low_goods_arrived
            ,set_tall_goods_arrived
            ,one_low_goods_arrived
            ,one_tall_goods_arrived
            ,avg_low_dailysales
            ,avg_hight_dailysales
            ,total_real_order
            ,change_amount
            ,available_stock
            ,real_stock
            ,final_date
            ,opendate_inventory_num
            ,finaldate_inventory_num
            ,ro_opendate_inventory_num
            ,ro_finaldate_inventory_num
            ,calculation_type
            ,today
            ,ds
    FROM    alg_prd.ads_algo_theory_stock_df
    WHERE   --ds = '2025051211' 
            ds = '${todayhh}'
    AND     opendate_inventory_num > 0
    AND     real_stock IS NOT NULL
)
,real_inv AS 
(
    SELECT  shop_id
            ,material_code
            ,material_name
            ,available_stock
            ,material_unit
            ,change_time
            ,ds
    FROM    alg_prd.dws_stock_goods_inventory_snapshot_hh_df
    WHERE   ds = '${today}08'
    
)
,table2 as (
    select a.pos_store_id,
        a.material_code,
        b.real_stock,
        b.ro_opendate_inventory_num,
        c.available_stock
from need a
left join theory b
on a.pos_store_id = b.pos_store_id
and a.material_code = b.material_code
left join real_inv c
on a.pos_store_id = c.shop_id
and a.material_code = c.material_code
)

,ratio AS 
(
    SELECT  pos_store_id
            ,material_code
            --,material_name
            ,ro_opendate_inventory_num
            ,available_stock --,material_unit
            ,ABS((ro_opendate_inventory_num - real_stock) / real_stock) AS ratio
    FROM    table2
    WHERE   real_stock IS NOT NULL --and final_inventory_num>0
)
--SELECT COUNT(*) from ratio;
,stats AS 
(
    SELECT  SUM(CASE    WHEN ratio < 0.05 THEN 1 ELSE 0 END) AS count_less_05pct
            ,SUM(CASE    WHEN ratio < 0.1 THEN 1 ELSE 0 END) AS count_less_10pct
            ,SUM(CASE    WHEN ratio < 0.15 THEN 1 ELSE 0 END) AS count_less_15pct
            ,SUM(CASE    WHEN ratio < 0.2 THEN 1 ELSE 0 END) AS count_less_20pct
            ,SUM(CASE    WHEN ratio < 0.3 THEN 1 ELSE 0 END) AS count_less_30pct
            ,SUM(CASE    WHEN ratio < 0.5 THEN 1 ELSE 0 END) AS count_less_50pct
            ,SUM(CASE    WHEN ratio < 0.8 THEN 1 ELSE 0 END) AS count_less_80pct
            ,SUM(CASE    WHEN ratio < 1 THEN 1 ELSE 0 END) AS count_less_100pct
            ,COUNT(*) AS total
    FROM    ratio
)
SELECT  count_less_05pct
        ,count_less_10pct
        ,count_less_15pct
        ,count_less_20pct
        ,count_less_30pct
        ,count_less_50pct
        ,count_less_80pct
        ,count_less_100pct
        ,total
        ,ROUND(count_less_05pct / total,4) AS pct_less_05pct
        ,ROUND(count_less_10pct / total,4) AS pct_less_10pct
        ,ROUND(count_less_15pct / total,4) AS pct_less_15pct
        ,ROUND(count_less_20pct / total,4) AS pct_less_20pct
        ,ROUND(count_less_30pct / total,4) AS pct_less_30pct
        ,ROUND(count_less_50pct / total,4) AS pct_less_50pct
        ,ROUND(count_less_80pct / total,4) AS pct_less_80pct
        ,ROUND(count_less_100pct / total,4) AS pct_less_100pct
FROM    stats
;

-- select count(*) from table2
-- where available_stock is not null --and ro_opendate_inventory_num is not null
;
