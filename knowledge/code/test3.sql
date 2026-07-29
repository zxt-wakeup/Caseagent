WITH dish_status AS (
    SELECT distinct material_code, pos_store_id
    from argo_2.dwd_dish_status_df 
    WHERE   ds = '${bizdate}'
    and is_sale = 'Y'
    and is_delete = 'N'
)

--- 过滤条件2:门店bizdate最近30日有订货
,earliest_date AS (
    SELECT TO_CHAR(DATEADD(TO_DATE(MIN(ds), 'yyyymmdd'),1,'dd'),'yyyymmdd') AS min_ds 
    FROM udi.ods_supc_gyl_t_hi_order_item_hh_df
)

,shop_order_base_raw AS (
    SELECT b.customer_code,
        b.create_time,
        a.sap_product_code
    FROM (SELECT order_code,
            sap_product_code,
            max(create_time) as create_time
        FROM udi.ods_supc_gyl_t_hi_order_item_hh_df
        WHERE ds = (SELECT GREATEST('${today}', min_ds) FROM earliest_date)
          AND hh = 9
          AND item_status <> 'cancel'
        GROUP BY order_code, sap_product_code
    ) a
    INNER JOIN (SELECT order_code,
            customer_code,
            create_time,
            delivery_date
        FROM udi.ods_supc_gyl_t_hi_order_hh_df
        WHERE ds = (SELECT GREATEST('${today}', min_ds) FROM earliest_date)
          AND hh = 9
          AND order_status <> 'cancel'
          AND create_time <= delivery_date
    ) b
        ON a.order_code = b.order_code
)

,store_base AS (
    SELECT DISTINCT customer_code,pos_store_id
    FROM argo_2.ads_algo_gyl_base_organization_day_df
    WHERE ds = CONCAT('${bizdate}', '11')
      AND customer_code IS NOT NULL
      AND pos_store_id IS NOT NULL
)

-- 近30天所有开货物料集
,all_open_material AS (
    SELECT
        b.pos_store_id,
        a.sap_product_code AS material_code
    FROM shop_order_base_raw a
    LEFT JOIN store_base b
    ON a.customer_code = b.customer_code
    WHERE REPLACE(SUBSTR(a.create_time, 1, 10), '-', '') between TO_CHAR(DATEADD(TO_DATE('${today}', 'yyyymmdd'), -30, 'dd'), 'yyyymmdd') and '${bizdate}'
    GROUP BY b.customer_code, b.pos_store_id, a.sap_product_code
)

-- 在聚合前，基于门店可售卖商品、近30天有订货条件，再次过滤条目（兜底）
,focus_result AS (
    SELECT  db.*
    -- from argo_2_dev.dwd_jxc_store_material_data_base_df db  --- 历史回刷数据用测试表
    from argo_2.dwd_jxc_store_material_data_base_df db  --- 实时计算用生产表
    inner join dish_status ds 
    on db.pos_store_id = ds.pos_store_id 
    and db.material_code = ds.material_code 
    inner join all_open_material sob
    on      sob.pos_store_id = db.pos_store_id
    and     sob.material_code = db.material_code
    where   db.ds = '${bizdate}'   
)


-- 门店物料库存底表
,store_material_stock_base_raw AS (
    SELECT pos_store_id,
        material_code,
        MAX(is_dish_sale) AS is_dish_sale,  --- 物料是否用在任何一在售菜品
        MAX(material_group_id) AS material_group_id,
        NVL(MAX(material_group_id), material_code) AS material_group_id_adj, --- 无替换集的用material_code填充，用于后续聚合

        CASE WHEN MAX(surplus_available_stock) < 0 THEN 0 ELSE MAX(surplus_available_stock) END AS surplus_available_stock, -- 负库存默认为0
        CASE WHEN MAX(deal_receive_order_nums) < 0 THEN 0 ELSE MAX(deal_receive_order_nums) END AS deal_receive_order_nums,
        CASE WHEN MAX(begin_available_stock) < 0 THEN 0 ELSE MAX(begin_available_stock) END AS begin_available_stock, -- 负库存默认为0
        CASE WHEN MAX(sales_amount) < 0 THEN 0 ELSE MAX(sales_amount) END AS sales_amount,
        CASE WHEN MAX(end_available_stock) < 0 THEN 0 ELSE MAX(end_available_stock) END AS end_available_stock, -- 负库存默认为0

        MIN(material_group_sellout) AS material_group_sellout

    FROM argo_2_dev.dwd_jxc_store_dish_material_sellout_data_base_df
    WHERE ds = '${bizdate}'
      AND NOT (material_code IN (4064474,4065828,3729159) AND surplus_available_stock < -4000000)
      AND NOT (material_code IN (4064474,4065828,3729159) AND sales_amount > 4000000)
      AND   is_dish_sale = 1    -- 只统计在售菜品对应的bom物料
    GROUP BY pos_store_id, material_code
)

,store_material_stock_base AS (
    SELECT
        a.pos_store_id,
        a.material_code,
        is_dish_sale,  --- 物料是否用在任何一在售菜品
        material_group_id,
        material_group_id_adj, --- 无替换集的用material_code填充，用于后续聚合
        surplus_available_stock,
        deal_receive_order_nums,
        begin_available_stock,
        sales_amount,
        end_available_stock,
        material_group_sellout
    FROM store_material_stock_base_raw a 
    INNER JOIN all_open_material b 
    ON      a.pos_store_id = b.pos_store_id
    AND     a.material_code = b.material_code
)

-- 比较store_material_stock_base、focus_result中的pos_store_id，material_code最合，pos_store_id = '4C46DD61DFA7D4D8000163E32A49202A'
,stock_key AS (
    SELECT DISTINCT
        pos_store_id,
        material_code
    FROM store_material_stock_base
    WHERE pos_store_id = '4C46DD61DFA7D4D8000163E32A49202A'
)

,focus_key AS (
    SELECT DISTINCT
        pos_store_id,
        material_code
    FROM focus_result
    WHERE pos_store_id = '4C46DD61DFA7D4D8000163E32A49202A'
)

,compare_res AS (
    -- store_material_stock_base 有、focus_result 没有的组合
    SELECT
        'store_material_stock_base_not_in_focus_result' AS diff_type,
        a.pos_store_id,
        a.material_code
    FROM stock_key a
    LEFT JOIN focus_key b
        ON a.pos_store_id = b.pos_store_id
       AND a.material_code = b.material_code
    WHERE b.material_code IS NULL

    UNION ALL

    -- focus_result 有、store_material_stock_base 没有的组合
    SELECT
        'focus_result_not_in_store_material_stock_base' AS diff_type,
        a.pos_store_id,
        a.material_code
    FROM focus_key a
    LEFT JOIN stock_key b
        ON a.pos_store_id = b.pos_store_id
       AND a.material_code = b.material_code
    WHERE b.material_code IS NULL
)

,dish_info AS (
    SELECT  pos_store_id
            ,dish_code
            ,dish_unicode  
            ,max(dish_name) as dish_name      
    FROM    cmdm.dim_itm_dish
    WHERE   ds = '${bizdate}'
    AND     dish_unicode IS NOT NULL
    AND     dish_code IS NOT NULL
    group by   pos_store_id
            ,dish_code
            ,dish_unicode  
)

SELECT
    diff_type,
    a.pos_store_id,
    a.material_code,
    b.dish_unicode,
    c.dish_name,
    c.dish_code
FROM compare_res a 
left join (
    SELECT distinct material_code, pos_store_id, dish_unicode
    from argo_2.dwd_dish_status_df 
    WHERE   ds = '${bizdate}'
    and is_sale = 'Y'
    and is_delete = 'N'
) b 
on a.material_code = b.material_code
and a.pos_store_id = b.pos_store_id
left join dish_info c
on b.dish_unicode = c.dish_unicode
and a.pos_store_id = c.pos_store_id
ORDER BY diff_type, material_code;


-- select * from shop_order_base_raw 
-- where customer_code = '0N50001879' 
-- and sap_product_code = 1001046


-- select * from argo_2.dwd_jxc_store_material_data_base_df 
-- where ds = '${bizdate}'
-- and customer_code = '0N50001879' 
-- and material_code = 1001046


-- SELECT distinct material_code, pos_store_id, dish_unicode
-- from argo_2.dwd_dish_status_df 
-- WHERE   ds = '${bizdate}'
-- and is_sale = 'Y'
-- and is_delete = 'N'
-- and pos_store_id = '4C46DD61DFA7D4D8000163E32A49202A'
-- and material_code = 1001046


    -- SELECT  pos_store_id
    --         ,dish_code
    --         ,dish_unicode  
    --         ,max(dish_name) as dish_name      
    -- FROM    cmdm.dim_itm_dish
    -- WHERE   ds = '${bizdate}'
    -- -- AND     dish_unicode IS NOT NULL
    -- -- AND     dish_code IS NOT NULL
    -- and     dish_unicode = 1020363
    -- group by   pos_store_id
    --         ,dish_code
    --         ,dish_unicode  

