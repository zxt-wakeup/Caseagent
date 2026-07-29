WITH result AS 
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
    WHERE   ds = '2025051311' --ds = '${todayhh}'
    AND     opendate_inventory_num > 0
    AND     real_stock IS NOT NULL
)
,ratio AS 
(
    SELECT  pos_store_id
            ,material_code
            ,material_name
            ,ro_opendate_inventory_num
            ,available_stock --,material_unit
            ,ABS((ro_opendate_inventory_num - real_stock) / real_stock) AS ratio
    FROM    result
    WHERE   available_stock IS NOT NULL --and final_inventory_num>0
)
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
--  select count(*)
--  from ratio 
--  where ratio<0.1;


;

