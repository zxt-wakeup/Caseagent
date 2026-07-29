-- -- -- ODPS SQL
-- -- -- 不区分中台/非中台门店，按门店统计物料集覆盖情况。
-- -- -- material_group_is_cover_numerator：智能开货替换物料集数（table22 口径）
-- -- -- material_group_is_cover_denominator：全部开货替换物料集数（table111 口径）

-- -- SET odps.sql.type.system.odps2 = true;

-- -- WITH material_group_relation AS (
-- --     SELECT
-- --         a.material_group_id AS material_replace_code,
-- --         a.material_code,
-- --         a.material_name
-- --     FROM alg_prd.src_jxc_scm_material_group_relation_df a
-- --     LEFT JOIN (
-- --         SELECT *
-- --         FROM alg_prd.src_jxc_scm_material_group_df
-- --         WHERE ds = MAX_PT('alg_prd.src_jxc_scm_material_group_df')
-- --           AND dr = 'N'
-- --     ) b
-- --         ON a.material_group_id = b.id
-- --     WHERE a.ds = MAX_PT('alg_prd.src_jxc_scm_material_group_relation_df')
-- --       AND a.dr = 'N'
-- -- )

-- -- -- 最近30天智能开货物料集,空值回退为物料编码。
-- -- ,open_material AS (
-- --     SELECT
-- --         store_name,
-- --         NVL(material_replace_code, material_code) AS material_replace_code
-- --     FROM argo_2.ads_algo_material_recommend_check_df
-- --     WHERE ds >= CONCAT(
-- --         TO_CHAR(DATEADD(TO_DATE('${today}', 'yyyymmdd'), -30, 'dd'), 'yyyymmdd'),
-- --         '11'
-- --     )
-- --     GROUP BY
-- --         store_name,
-- --         NVL(material_replace_code, material_code)
-- -- )

-- -- ,order_item AS (
-- --     SELECT
-- --         b.customer_code,
-- --         b.create_time,
-- --         a.sap_product_code
-- --     FROM (
-- --         SELECT order_code,
-- --             sap_product_code,
-- --             max(create_time) as create_time
-- --         FROM udi.ods_supc_gyl_t_hi_order_item_hh_df
-- --         WHERE ds = '${today}'
-- --           AND hh = 9
-- --           AND item_status <> 'cancel'
-- --         GROUP BY
-- --             order_code,
-- --             sap_product_code
-- --     ) a
-- --     INNER JOIN (
-- --         SELECT order_code,
-- --             customer_code,
-- --             create_time,
-- --             delivery_date
-- --         FROM udi.ods_supc_gyl_t_hi_order_hh_df
-- --         WHERE ds = '${today}'
-- --           AND hh = 9
-- --           AND order_status <> 'cancel'
-- --           AND create_time <= delivery_date
-- --     ) b
-- --         ON a.order_code = b.order_code
-- -- )

-- -- ,store AS (
-- --     SELECT
-- --         store_name,
-- --         pos_store_id,
-- --         customer_code
-- --     FROM argo_2.ads_algo_gyl_base_organization_day_df
-- --     WHERE ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
-- -- )

-- -- -- 近30天所有开货物料集
-- -- ,all_open_material AS (
-- --     SELECT
-- --         b.store_name,
-- --         b.pos_store_id,
-- --         a.sap_product_code AS material_code
-- --     FROM order_item a
-- --     LEFT JOIN store b
-- --         ON a.customer_code = b.customer_code
-- --     WHERE REPLACE(REPLACE(SUBSTR(a.create_time, 1, 10), '-', ''), ' ', '') >= TO_CHAR(DATEADD(TO_DATE('${today}', 'yyyymmdd'), -30, 'dd'), 'yyyymmdd')
-- --       AND b.store_name IN (
-- --           SELECT DISTINCT store_name
-- --           FROM argo_2.ads_algo_material_recommend_check_df
-- --           WHERE ds > CONCAT(TO_CHAR(DATEADD(TO_DATE('${today}', 'yyyymmdd'), -30, 'dd'), 'yyyymmdd'),'11'))
-- --     GROUP BY b.store_name,
-- --         b.pos_store_id,
-- --         a.sap_product_code
-- -- )

-- -- ,all_open_material_with_group AS (
-- --     SELECT
-- --         a.store_name,
-- --         a.pos_store_id,
-- --         a.material_code,
-- --         NVL(b.material_replace_code, a.material_code) AS material_replace_code
-- --     FROM all_open_material a
-- --     LEFT JOIN material_group_relation b
-- --         ON a.material_code = b.material_code
-- -- )

-- -- ,cover_base AS (
-- --     SELECT
-- --         a.store_name,
-- --         a.pos_store_id,
-- --         a.material_code,
-- --         a.material_replace_code,
-- --         CASE WHEN b.material_replace_code IS NOT NULL THEN 1 ELSE 0 END AS material_group_is_cover_numerator,
-- --         1 as material_group_is_cover_denominator
-- --     FROM all_open_material_with_group a
-- --     LEFT JOIN open_material b
-- --         ON a.store_name = b.store_name
-- --        AND a.material_replace_code = b.material_replace_code
-- -- )

-- -- -- 同一替换物料集可能包含多个物料，先按门店、替换物料集去重。
-- -- ,store_material_group_cover AS (
-- --     SELECT
-- --         pos_store_id,
-- --         material_replace_code,
-- --         MAX(material_group_is_cover_numerator) AS is_smart_open_material_group
-- --     FROM cover_base
-- --     WHERE pos_store_id IS NOT NULL
-- --     GROUP BY
-- --         pos_store_id,
-- --         material_replace_code
-- -- )

-- -- ,store_cover AS (
-- --     SELECT
-- --         pos_store_id,
-- --         SUM(is_smart_open_material_group) AS cover_numerator,
-- --         COUNT(1) AS cover_denominator
-- --     FROM store_material_group_cover
-- --     GROUP BY pos_store_id
-- -- )

-- -- SELECT
-- --     pos_store_id,
-- --     material_group_is_cover_numerator,
-- --     material_group_is_cover_denominator,
-- --     material_group_is_cover_numerator/material_group_is_cover_denominator as rate 
-- -- FROM store_cover



-- -- select *, 1 as new_res from argo_2_dev.dwd_jxc_store_data_base_df where ds='${bizdate}'
-- -- and pos_store_id = '4C46DD61DFA7D4D8000163E32A49202A'
-- -- union all 
-- -- select *, 0 as new_res from argo_2.dwd_jxc_store_data_base_df where ds='${bizdate}'
-- -- and pos_store_id = '4C46DD61DFA7D4D8000163E32A49202A'
-- -- order by new_res


--     -- SELECT  min(create_time)
--     --         ,max(create_time)
--     --         ,count(1) as cnt 
--     -- FROM    uds.ads_itm_sell_out_increase_di
--     -- WHERE   ds = '${bizdate}'
--     -- AND      TO_CHAR(create_time, 'yyyymmdd') = '${bizdate}'



-- -- with store_material_stock_base_raw AS (
-- --     SELECT
-- --         pos_store_id,
-- --         material_code,
-- --         MAX(is_dish_sale) AS is_dish_sale,  --- 物料是否用在任何一在售菜品
-- --         MAX(material_group_id) AS material_group_id,
-- --         NVL(MAX(material_group_id), material_code) AS material_group_id_adj, --- 无替换集的用material_code填充，用于后续聚合

-- --         -- CASE WHEN MAX(surplus_available_stock) < 0 THEN 0 ELSE MAX(surplus_available_stock) END AS surplus_available_stock, -- 负库存默认为0
-- --         -- CASE WHEN MAX(deal_receive_order_nums) < 0 THEN 0 ELSE MAX(deal_receive_order_nums) END AS deal_receive_order_nums,
-- --         MAX(begin_available_stock) as begin_available_stock_org,
-- --         MAX(sales_amount) as sales_amount_org,
-- --         CASE WHEN MAX(begin_available_stock) < 0 THEN 0 ELSE MAX(begin_available_stock) END AS begin_available_stock, -- 负库存默认为0
-- --         CASE WHEN MAX(sales_amount) < 0 THEN 0 ELSE MAX(sales_amount) END AS sales_amount,
-- --         -- CASE WHEN MAX(end_available_stock) < 0 THEN 0 ELSE MAX(end_available_stock) END AS end_available_stock, -- 负库存默认为0

-- --         MIN(material_group_sellout) AS material_group_sellout

-- --     FROM argo_2_dev.dwd_jxc_store_dish_material_sellout_data_base_df
-- --     WHERE ds = '${bizdate}'
-- --       AND NOT (material_code IN (4064474,4065828,3729159) AND surplus_available_stock < -4000000)
-- --       AND NOT (material_code IN (4064474,4065828,3729159) AND sales_amount > 4000000)
-- --     and   is_dish_sale = 1    -- 只统计在售菜品对应的bom物料

-- --     GROUP BY
-- --         pos_store_id,
-- --         material_code
-- -- )

-- -- select pos_store_id
-- --         , sum(begin_available_stock_org) as begin_available_stock_org
-- --         , sum(sales_amount_org) as sales_amount_org
-- --         , sum(begin_available_stock) as begin_available_stock 
-- --         , sum(sales_amount) as sales_amount
-- --         , sum(sales_amount_org) - sum(sales_amount) as diff 
-- -- from store_material_stock_base_raw
-- -- group by pos_store_id



-- select sum(nvl(pay_money,0)) , mid_store_flag, 1 as new_res
-- from argo_2_dev.dwd_jxc_store_data_base_df 
-- where ds='${bizdate}'
-- GROUP BY mid_store_flag
-- -- and pos_store_id = '4C46DD61DFA7D4D8000163E32A49202A'
-- union all 
-- select sum(nvl(pay_money,0)), mid_store_flag, 0 as new_res
-- from argo_2.dwd_jxc_store_data_base_df 
-- where ds='${bizdate}' 
-- GROUP BY mid_store_flag
-- -- and pos_store_id = '4C46DD61DFA7D4D8000163E32A49202A'
-- -- order by new_res



-- select sum(nvl(pay_money,0)) , sum(mid_store_flag) as mid_store_flag, 1 as new_res
-- from argo_2_dev.dwd_jxc_store_data_base_df 
-- where ds='${bizdate}'
-- GROUP BY mid_store_flag
-- -- and pos_store_id = '4C46DD61DFA7D4D8000163E32A49202A'
-- union all 
-- select sum(nvl(pay_money,0)), sum(mid_store_flag) as mid_store_flag, 0 as new_res
-- from argo_2.dwd_jxc_store_data_base_df 
-- where ds='${bizdate}' 
-- GROUP BY mid_store_flag
-- -- and pos_store_id = '4C46DD61DFA7D4D8000163E32A49202A'
-- -- order by new_res




-- with shop_order_base AS (
--     SELECT b.customer_code,
--         b.create_time,
--         a.sap_product_code,
--         a.create_date
--     FROM (SELECT order_code,
--             sap_product_code,
--             max(create_time) as create_time,
--             max(REPLACE(SUBSTR(create_time, 1, 10), '-', '')) AS create_date
--         FROM udi.ods_supc_gyl_t_hi_order_item_hh_df
--         WHERE ds = '${today}'
--           AND hh = 9
--           AND item_status <> 'cancel'
--         GROUP BY order_code, sap_product_code
--     ) a
--     INNER JOIN (SELECT order_code,
--             customer_code,
--             create_time,
--             delivery_date
--         FROM udi.ods_supc_gyl_t_hi_order_hh_df
--         WHERE ds = '${today}'
--           AND hh = 9
--           AND order_status <> 'cancel'
--           AND create_time <= delivery_date
--     ) b
--         ON a.order_code = b.order_code
-- )

-- -- select create_date, count(1) as cnt from shop_order_base group by create_date




WITH dish_detail_raw as (
    SELECT *
    FROM (
        SELECT
            pos_store_id,
            mid_store_flag,
            city_name,
            dish_code,
            dish_unicode,
            standard_name,
            pay_quantity,
            pay_money,
            task_sales_quantity,
            task_sale_money,
            ROW_NUMBER() OVER (
                PARTITION BY
                    pos_store_id,
                    dish_code,
                    dish_unicode,
                    standard_name
                ORDER BY dish_type_parent_name
            ) AS rn
        FROM argo_2_dev.dwd_jxc_store_dish_data_base_df
        WHERE ds = '${bizdate}'
        AND is_dish_sale = 1
    ) t
    WHERE rn = 1
)

,dish_detail AS (
    SELECT 
        pos_store_id
        ,MAX(mid_store_flag) AS mid_store_flag
        ,MAX(city_name) AS city_name
        ,dish_code
        ,dish_unicode
        ,SUM(pay_quantity) AS pay_quantity
        ,SUM(pay_money) AS pay_money
        ,SUM(task_sales_quantity) AS task_sales_quantity
        ,SUM(task_sale_money) AS task_sale_money
    FROM dish_detail_raw
    GROUP BY
        pos_store_id
        ,dish_code
        ,dish_unicode
)

,dish_material_detail AS (
    SELECT
        -- 门店信息
        a.customer_code
        ,a.pos_store_id
        ,a.store_code
        ,a.store_name
        ,b.mid_store_flag
        ,b.city_name

        -- 菜品信息
        ,a.dish_name
        ,a.dish_code
        ,a.dish_unicode
        ,a.is_dish_sale

        ,b.pay_quantity
        ,b.pay_money

        -- 菜品沽清信息
        ,a.sellout_dish_name
        ,a.sellout_hours

        -- 菜品动促信息
        ,b.task_sales_quantity
        ,b.task_sale_money

        -- 物料信息
        ,a.material_code
        ,a.material_name
        ,a.is_cover
        ,a.wastage_material_flag

        -- 物料进销存数据
        ,a.begin_available_stock
        ,a.sales_amount
        ,a.end_available_stock
        ,a.material_sellout
        ,a.last_stock_change_time

        -- 物料组进销存数据
        ,a.material_group_id
        ,a.material_group_surplus_available_stock
        ,a.material_group_deal_receive_order_nums
        ,a.material_group_begin_available_stock
        ,a.material_group_sales_amount
        ,a.material_group_end_available_stock
        ,a.material_group_sellout
        ,a.material_group_sellout_cnt
        ,a.material_group_material_cnt

        ,a.ds
    FROM argo_2_dev.dwd_jxc_store_dish_material_sellout_data_base_df a
    LEFT JOIN dish_detail b
        ON a.pos_store_id = b.pos_store_id
       AND a.dish_code = b.dish_code
       AND a.dish_unicode = b.dish_unicode
    WHERE a.ds = '${bizdate}'
      AND a.is_dish_sale = 1
)

select * from dish_material_detail