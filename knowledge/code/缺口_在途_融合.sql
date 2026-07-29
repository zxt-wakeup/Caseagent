--odps sql
--********************************************************************--
-- 对比 shop_order_base 过滤前后 store_data_base 受影响字段变化
-- 新版（有过滤）: argo_2_dev.dwd_jxc_store_data_base_df  ds = '20260629'
-- 旧版（无过滤）: argo_2.dwd_jxc_store_data_base_df      ds = '20260629'
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH
old_ver AS (
    SELECT  *
    FROM    argo_2.dwd_jxc_store_data_base_df
    WHERE   ds = '20260629'
)
,new_ver AS (
    SELECT  *
    FROM    argo_2_dev.dwd_jxc_store_data_base_df
    WHERE   ds = '20260629'
)
,store_compare AS (
    SELECT
        COALESCE(o.pos_store_id, n.pos_store_id) AS pos_store_id
        ,COALESCE(o.store_code, n.store_code) AS store_code
        ,COALESCE(o.store_name, n.store_name) AS store_name
        ,COALESCE(o.mid_store_flag, n.mid_store_flag) AS mid_store_flag
        ,COALESCE(o.store_status_name, n.store_status_name) AS store_status_name

        -- 库存
        ,o.begin_available_stock           AS old_begin_available_stock
        ,n.begin_available_stock           AS new_begin_available_stock
        ,n.begin_available_stock - o.begin_available_stock AS diff_begin_available_stock

        ,o.begin_available_stock_money   AS old_begin_available_stock_money
        ,n.begin_available_stock_money   AS new_begin_available_stock_money
        ,n.begin_available_stock_money - o.begin_available_stock_money AS diff_begin_available_stock_money

        ,o.sales_amount                  AS old_sales_amount
        ,n.sales_amount                  AS new_sales_amount
        ,n.sales_amount - o.sales_amount AS diff_sales_amount

        ,o.sales_money                   AS old_sales_money
        ,n.sales_money                   AS new_sales_money
        ,n.sales_money - o.sales_money AS diff_sales_money

        -- 物料缺货
        ,o.material_group_sellout_numerator   AS old_material_group_sellout_numerator
        ,n.material_group_sellout_numerator   AS new_material_group_sellout_numerator
        ,n.material_group_sellout_numerator - o.material_group_sellout_numerator AS diff_material_group_sellout_numerator

        ,o.material_group_sellout_denominator AS old_material_group_sellout_denominator
        ,n.material_group_sellout_denominator AS new_material_group_sellout_denominator
        ,n.material_group_sellout_denominator - o.material_group_sellout_denominator AS diff_material_group_sellout_denominator

        ,o.material_sellout_rate         AS old_material_sellout_rate
        ,n.material_sellout_rate         AS new_material_sellout_rate
        ,n.material_sellout_rate - o.material_sellout_rate AS diff_material_sellout_rate

        -- 智能开货覆盖
        ,o.cover_numerator               AS old_cover_numerator
        ,n.cover_numerator               AS new_cover_numerator
        ,n.cover_numerator - o.cover_numerator AS diff_cover_numerator

        ,o.cover_denominator             AS old_cover_denominator
        ,n.cover_denominator             AS new_cover_denominator
        ,n.cover_denominator - o.cover_denominator AS diff_cover_denominator

        ,o.cover_rate                    AS old_cover_rate
        ,n.cover_rate                    AS new_cover_rate
        ,n.cover_rate - o.cover_rate AS diff_cover_rate

        -- 衍生比率
        ,o.turnover                      AS old_turnover
        ,n.turnover                      AS new_turnover
        ,n.turnover - o.turnover AS diff_turnover

        ,o.turnover_money                AS old_turnover_money
        ,n.turnover_money                AS new_turnover_money
        ,n.turnover_money - o.turnover_money AS diff_turnover_money

        ,o.return_rate                   AS old_return_rate
        ,n.return_rate                   AS new_return_rate
        ,n.return_rate - o.return_rate AS diff_return_rate

        ,o.task_sale_rate                AS old_task_sale_rate
        ,n.task_sale_rate                AS new_task_sale_rate
        ,n.task_sale_rate - o.task_sale_rate AS diff_task_sale_rate

        -- 自动化率（分母受 cover_denominator 影响）
        ,o.automation_denominator        AS old_automation_denominator
        ,n.automation_denominator        AS new_automation_denominator
        ,n.automation_denominator - o.automation_denominator AS diff_automation_denominator

        ,o.automation_rate               AS old_automation_rate
        ,n.automation_rate               AS new_automation_rate
        ,n.automation_rate - o.automation_rate AS diff_automation_rate

        ,CASE
            WHEN o.pos_store_id IS NULL THEN '仅新版'
            WHEN n.pos_store_id IS NULL THEN '仅旧版'
            ELSE '两版均有'
         END AS store_match_flag
    FROM    old_ver o
    FULL OUTER JOIN new_ver n
    ON      o.pos_store_id = n.pos_store_id
)

-- 1) 门店粒度明细：仅看有变化的门店
SELECT  *
FROM    store_compare
WHERE   ABS(NVL(diff_begin_available_stock, 0)) > 0
    OR  ABS(NVL(diff_begin_available_stock_money, 0)) > 0
    OR  ABS(NVL(diff_sales_amount, 0)) > 0
    OR  ABS(NVL(diff_sales_money, 0)) > 0
    OR  ABS(NVL(diff_material_group_sellout_numerator, 0)) > 0
    OR  ABS(NVL(diff_material_group_sellout_denominator, 0)) > 0
    OR  ABS(NVL(diff_material_sellout_rate, 0)) > 0.0001
    OR  ABS(NVL(diff_cover_numerator, 0)) > 0
    OR  ABS(NVL(diff_cover_denominator, 0)) > 0
    OR  ABS(NVL(diff_cover_rate, 0)) > 0.0001
    OR  ABS(NVL(diff_turnover, 0)) > 0.0001
    OR  ABS(NVL(diff_turnover_money, 0)) > 0.0001
    OR  ABS(NVL(diff_return_rate, 0)) > 0.0001
    OR  ABS(NVL(diff_task_sale_rate, 0)) > 0.0001
    OR  ABS(NVL(diff_automation_denominator, 0)) > 0
    OR  ABS(NVL(diff_automation_rate, 0)) > 0.0001
    OR  store_match_flag <> '两版均有'
ORDER BY ABS(NVL(diff_begin_available_stock_money, 0)) DESC
;

-- 2) 全量汇总对比
-- SELECT
--     COUNT(DISTINCT pos_store_id) AS store_cnt
--     ,SUM(CASE WHEN ABS(NVL(diff_begin_available_stock, 0)) > 0 THEN 1 ELSE 0 END) AS changed_begin_stock_store_cnt
--     ,SUM(CASE WHEN ABS(NVL(diff_material_sellout_rate, 0)) > 0.0001 THEN 1 ELSE 0 END) AS changed_material_sellout_rate_store_cnt
--     ,SUM(CASE WHEN ABS(NVL(diff_cover_rate, 0)) > 0.0001 THEN 1 ELSE 0 END) AS changed_cover_rate_store_cnt
--     ,SUM(old_begin_available_stock) AS old_begin_available_stock_sum
--     ,SUM(new_begin_available_stock) AS new_begin_available_stock_sum
--     ,SUM(diff_begin_available_stock) AS diff_begin_available_stock_sum
--     ,SUM(old_begin_available_stock_money) AS old_begin_available_stock_money_sum
--     ,SUM(new_begin_available_stock_money) AS new_begin_available_stock_money_sum
--     ,SUM(diff_begin_available_stock_money) AS diff_begin_available_stock_money_sum
--     ,SUM(old_sales_amount) AS old_sales_amount_sum
--     ,SUM(new_sales_amount) AS new_sales_amount_sum
--     ,SUM(diff_sales_amount) AS diff_sales_amount_sum
--     ,SUM(old_sales_money) AS old_sales_money_sum
--     ,SUM(new_sales_money) AS new_sales_money_sum
--     ,SUM(diff_sales_money) AS diff_sales_money_sum
--     ,SUM(old_material_group_sellout_numerator) AS old_material_group_sellout_numerator_sum
--     ,SUM(new_material_group_sellout_numerator) AS new_material_group_sellout_numerator_sum
--     ,SUM(diff_material_group_sellout_numerator) AS diff_material_group_sellout_numerator_sum
--     ,SUM(old_material_group_sellout_denominator) AS old_material_group_sellout_denominator_sum
--     ,SUM(new_material_group_sellout_denominator) AS new_material_group_sellout_denominator_sum
--     ,SUM(diff_material_group_sellout_denominator) AS diff_material_group_sellout_denominator_sum
--     ,CASE WHEN SUM(old_material_group_sellout_denominator) = 0 THEN 0
--           ELSE SUM(old_material_group_sellout_numerator) / SUM(old_material_group_sellout_denominator)
--      END AS old_material_sellout_rate_total
--     ,CASE WHEN SUM(new_material_group_sellout_denominator) = 0 THEN 0
--           ELSE SUM(new_material_group_sellout_numerator) / SUM(new_material_group_sellout_denominator)
--      END AS new_material_sellout_rate_total
--     ,SUM(old_cover_numerator) AS old_cover_numerator_sum
--     ,SUM(new_cover_numerator) AS new_cover_numerator_sum
--     ,SUM(diff_cover_numerator) AS diff_cover_numerator_sum
--     ,SUM(old_cover_denominator) AS old_cover_denominator_sum
--     ,SUM(new_cover_denominator) AS new_cover_denominator_sum
--     ,SUM(diff_cover_denominator) AS diff_cover_denominator_sum
--     ,CASE WHEN SUM(old_cover_denominator) = 0 THEN 0
--           ELSE SUM(old_cover_numerator) / SUM(old_cover_denominator)
--      END AS old_cover_rate_total
--     ,CASE WHEN SUM(new_cover_denominator) = 0 THEN 0
--           ELSE SUM(new_cover_numerator) / SUM(new_cover_denominator)
--      END AS new_cover_rate_total
--     ,CASE WHEN SUM(old_sales_amount) = 0 THEN 0
--           ELSE SUM(old_begin_available_stock) / SUM(old_sales_amount)
--      END AS old_turnover_total
--     ,CASE WHEN SUM(new_sales_amount) = 0 THEN 0
--           ELSE SUM(new_begin_available_stock) / SUM(new_sales_amount)
--      END AS new_turnover_total
--     ,CASE WHEN SUM(old_sales_money) = 0 THEN 0
--           ELSE SUM(old_begin_available_stock_money) / SUM(old_sales_money)
--      END AS old_turnover_money_total
--     ,CASE WHEN SUM(new_sales_money) = 0 THEN 0
--           ELSE SUM(new_begin_available_stock_money) / SUM(new_sales_money)
--      END AS new_turnover_money_total
-- FROM    store_compare
-- ;

-- -- 3) 抽查单店
-- SELECT * FROM store_compare
-- WHERE store_name LIKE '%烟台二店%'
-- ;




-- --odps sql
-- --********************************************************************--
-- -- 对比两表 20260629 分区门店-物料交集的库存字段
-- -- all_index: inventory, surplus_available_stock
-- -- material_data_base: begin_available_stock
-- --********************************************************************--
-- set odps.sql.type.system.odps2 = true;

-- WITH
-- all_index AS (
--     SELECT
--         shop_id,
--         store_code,
--         store_name,
--         material_code,
--         material_name,
--         inventory,
--         surplus_available_stock
--     FROM argo_2.dwd_algo_seal_stock_all_index_df
--     WHERE ds = '20260629'
-- )
-- ,material_base AS (
--     SELECT
--         pos_store_id,
--         store_code,
--         store_name,
--         material_code,
--         material_name,
--         begin_available_stock
--     FROM argo_2.dwd_jxc_store_material_data_base_df
--     WHERE ds = '20260629'
-- )
-- ,compare_detail AS (
--     SELECT
--         a.shop_id AS pos_store_id,
--         COALESCE(a.store_code, b.store_code) AS store_code,
--         COALESCE(a.store_name, b.store_name) AS store_name,
--         a.material_code,
--         COALESCE(a.material_name, b.material_name) AS material_name,

--         a.inventory AS all_index_inventory,
--         a.surplus_available_stock AS all_index_surplus_available_stock,
--         b.begin_available_stock AS material_base_begin_available_stock,

--         abs(b.begin_available_stock - a.inventory) AS diff_begin_vs_inventory,
--         abs(b.begin_available_stock - a.surplus_available_stock) AS diff_begin_vs_surplus,
--         abs(a.inventory - a.surplus_available_stock) AS diff_inventory_vs_surplus,

--         CASE
--             WHEN ABS(NVL(b.begin_available_stock, 0) - NVL(a.inventory, 0)) < 0.0001
--              AND ABS(NVL(b.begin_available_stock, 0) - NVL(a.surplus_available_stock, 0)) < 0.0001
--             THEN 1 ELSE 0
--         END AS is_all_match
--     FROM all_index a
--     INNER JOIN material_base b
--     ON  a.shop_id = b.pos_store_id
--     AND a.material_code = b.material_code
-- )

-- -- -- 1) 门店-物料明细：有差异的记录
-- -- SELECT
-- --     pos_store_id,
-- --     store_code,
-- --     store_name,
-- --     material_code,
-- --     material_name,
-- --     all_index_inventory,
-- --     all_index_surplus_available_stock,
-- --     material_base_begin_available_stock,
-- --     diff_begin_vs_inventory,
-- --     diff_begin_vs_surplus,
-- --     diff_inventory_vs_surplus
-- -- FROM compare_detail
-- -- WHERE is_all_match = 0
-- -- ORDER BY ABS(NVL(diff_begin_vs_inventory, 0)) DESC
-- --         ,ABS(NVL(diff_begin_vs_surplus, 0)) DESC
-- --         ,store_code
-- --         ,material_code
-- -- ;

-- -- 2) 汇总对比
-- SELECT
--     COUNT(1) AS intersect_cnt,
--     SUM(CASE WHEN is_all_match = 1 THEN 1 ELSE 0 END) AS all_match_cnt,
--     SUM(CASE WHEN ABS(NVL(diff_begin_vs_inventory, 0)) >= 0.0001 THEN 1 ELSE 0 END) AS diff_begin_vs_inventory_cnt,
--     SUM(CASE WHEN ABS(NVL(diff_begin_vs_surplus, 0)) >= 0.0001 THEN 1 ELSE 0 END) AS diff_begin_vs_surplus_cnt,
--     SUM(all_index_inventory) AS sum_all_index_inventory,
--     SUM(all_index_surplus_available_stock) AS sum_all_index_surplus_available_stock,
--     SUM(material_base_begin_available_stock) AS sum_material_base_begin_available_stock,
--     SUM(diff_begin_vs_inventory) AS sum_diff_begin_vs_inventory,
--     SUM(diff_begin_vs_surplus) AS sum_diff_begin_vs_surplus
-- FROM compare_detail
-- ;

-- -- 3) 抽查单店
-- -- SELECT * FROM compare_detail
-- -- WHERE store_name LIKE '%烟台二店%'
-- -- ORDER BY material_code
-- -- ;

