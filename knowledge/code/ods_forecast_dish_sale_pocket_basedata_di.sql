--odps sql 
--********************************************************************--
--创建时间:2023-02-01 09:41:47
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


INSERT OVERWRITE TABLE alg_prd.ods_forecast_dish_sale_pocket_basedata_di PARTITION (ds = '${bizdate}')
SELECT 
    a.store_code
    ,a.dish_unicode
    ,a.is_dish_code
    ,SUM(NVL(b.sale_quantity,0)) AS sale_quantity
    ,MAX(c.person_cou) AS person_cou
FROM 
    (SELECT
        store_code,mdm_dish_id
        ,NVL(dish_unicode,dish_code) AS dish_unicode
        ,IF(dish_unicode IS NULL,1,0) AS is_dish_code
        ,ds
    FROM cmdm.dim_itm_dish
    WHERE is_delete = 'N'
    AND is_sale = 'Y'
    AND store_code IS NOT NULL
    AND ds = '${bizdate}'
    ) a 
LEFT JOIN 
    (SELECT
        dish_connect_stan_id
        ,CAST(SUM(pay_quantity) + SUM(free_quantity) + SUM(gift_quantity) AS BIGINT ) sale_quantity
        ,ds
    FROM 
        edw_prd.dws_trd_dish_sale_shop_di
    WHERE 
        ds = '${bizdate}' 
    GROUP BY 
        dish_connect_stan_id,ds   
    ) b
ON a.ds = b.ds 
AND a.mdm_dish_id = b.dish_connect_stan_id
LEFT JOIN 
    (SELECT 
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
        ,ds) c 
ON a.ds = c.ds 
AND a.store_code = c.store_code
--WHERE a.store_code = '102365'
GROUP BY 
    a.store_code
    ,a.dish_unicode
    ,a.is_dish_code
    ,a.ds
;

-- WITH pg AS (
--     SELECT 
--         a.dish_connect_stan_id,                           	--菜品主键
--         a.saleQuantity-a.retreatQuantity 					AS pay_quantity,   --实收数量
--         replace(a.busi_date,'-','') 	AS ds
--     from
--     (
--         SELECT dish_connect_stan_id
--             , SUM(quantity) 											AS saleQuantity
--             , SUM(if(dish_abnormal_status = 'retreat', quantity, 0)) 	AS retreatQuantity
--             --, SUM(if(dish_abnormal_status = 'freeCharge', quantity, 0)) AS freeQuantity
--             --, SUM(if(dish_abnormal_status = 'gift', quantity, 0)) 		AS giftQuantity 
--             , busi_date
--             ,ds
--             ,store_code
--             , COALESCE(actual_price,dish_price) 						AS dish_price
--             , dish_full_name
--         FROM edw_prd.dwd_trd_order_di 
--         where ds = '${bizdate}' 
--             and is_combo_detail = 'Y' --只取套餐明细数据
--             AND dish_type IN ('1', '3', '4') 
--             AND pos_id IN(
--                 SELECT pos_id FROM edw_prd.dwd_trd_pos_bill_di WHERE ds = '${bizdate}' and pay_status='2'
--             )
--         GROUP BY dish_connect_stan_id,ds,store_code,busi_date,COALESCE(actual_price,dish_price),dish_full_name
--     ) a
-- )
-- INSERT INTO TABLE alg_prd.ods_forecast_dish_sale_pocket_basedata_di PARTITION (ds = '${bizdate}')
-- SELECT 
--     a.store_code
--     ,'pg_' || a.dish_unicode AS dish_unicode
--     ,a.is_dish_code
--     ,SUM(NVL(b.sale_quantity,0)) AS sale_quantity
--     ,MAX(c.person_cou) AS person_cou
-- FROM 
--     (SELECT
--         store_code,mdm_dish_id
--         ,NVL(dish_unicode,dish_code) AS dish_unicode
--         ,IF(dish_unicode IS NULL,1,0) AS is_dish_code
--         ,ds
--     FROM cmdm.dim_itm_dish
--     WHERE is_delete = 'N'
--     AND is_sale = 'Y'
--     AND store_code IS NOT NULL
--     AND ds = '${bizdate}'
--     ) a 
-- JOIN 
--     (SELECT
--         dish_connect_stan_id
--         ,CAST(SUM(pay_quantity) AS BIGINT ) sale_quantity
--         ,ds
--     FROM 
--         pg
--     WHERE 
--         ds = '${bizdate}' 
--     GROUP BY 
--         dish_connect_stan_id,ds   
--     ) b
-- ON a.ds = b.ds 
-- AND a.mdm_dish_id = b.dish_connect_stan_id
-- LEFT JOIN 
--     (SELECT 
--         store_code
--         ,busi_date
--         ,ds
--         ,SUM(nvl(person_cou,0)) as person_cou
--     FROM edw_prd.dwd_trd_pos_bill_di  
--     WHERE ds = '${bizdate}'
--     and pay_status = '2'
--     GROUP BY 
--         store_code
--         ,busi_date
--         ,ds) c 
-- ON a.ds = c.ds 
-- AND a.store_code = c.store_code
-- --WHERE a.store_code = '102365'
-- GROUP BY 
--     a.store_code
--     ,a.dish_unicode
--     ,a.is_dish_code
--     ,a.ds
-- ;
