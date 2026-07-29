--odps sql 
--********************************************************************--
--创建时间:2026-03-27 15:14:20
--创建者:骆云鹏-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
SET odps.sql.type.system.odps2 = true;

WITH store_base AS (
    -- ads_algo_gyl_base_organization_day_df是全量表
    SELECT DISTINCT
        pos_store_id AS shop_id,
        store_code,
        customer_code,
        city_name,
        store_name
    FROM argo_2.ads_algo_gyl_base_organization_day_df
    WHERE ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
      AND nation_name IN ('中国大陆', '中国')
      AND store_name NOT IN ('嗨捞火锅北京一店', '嗨捞火锅北京二店')
),

store_map AS (
    SELECT DISTINCT
        shop_id,
        customer_code
    FROM store_base
),

date_information AS (
    SELECT
        calc_date,
        MAX(is_weekend) AS is_weekend,
        MAX(is_holiday) AS is_holiday,
        MAX(is_date_attribute) AS is_date_attribute
    FROM (
        SELECT
            TO_CHAR(use_date, 'yyyymmdd') AS calc_date,
            IF(week_day IN ('星期六', '星期日'), 1, 0) AS is_weekend,
            IF(NVL(festival_holiday, '') != '', 1, 0) AS is_holiday,
            IF(date_attribute IN ('1'), 1, 0) AS is_date_attribute
        FROM argo_2.ads_alg_ieos_marketing_calendar_df
        WHERE ds >= '${start_date}'
          AND ds <= '${end_date}'
          AND TO_CHAR(use_date, 'yyyymmdd') >= '${start_date}'
          AND TO_CHAR(use_date, 'yyyymmdd') <= '${end_date}'
    ) t
    GROUP BY calc_date
),

customer_product_base AS (
    SELECT
        customer_code,
        sap_code
    FROM argo_2.ods_sealstock_gyl_t_customer_product_rel_hf
    WHERE ds = MAX_PT('argo_2.ods_sealstock_gyl_t_customer_product_rel_hf')
      AND ((status = 1 AND tag != 2) OR (status = 0 AND business_type = 'ZS'))
    GROUP BY customer_code, sap_code
),

material_category_base AS (
    SELECT
        material_code,
        category_name,
        parent_category_name,
        category_id,
        parent_category_id
    FROM argo_2.src_jxc_scm_material_category_rel_df
    WHERE ds = MAX_PT('argo_2.src_jxc_scm_material_category_rel_df')
),

ads_enrich_base AS (
    SELECT
        CASE
            WHEN NVL(a.orderdate, '') <> '' THEN SUBSTR(a.orderdate, 1, 8)
            ELSE '${end_date}'
        END AS calc_date,
        a.store_code,
        a.shopid AS shop_id,
        a.material_code,
        CAST(a.version AS STRING) AS sort_version,
        IF(cp.sap_code IS NOT NULL, '是', '否') AS is_open_gyl
    FROM argo_2.ads_material_recommend_num_di a
    LEFT JOIN store_base sb
        ON a.shopid = sb.shop_id
    LEFT JOIN customer_product_base cp
        ON sb.customer_code = cp.customer_code
       AND a.material_code = cp.sap_code
    WHERE a.ds = 'result'
),

strategy_input_base AS (
    SELECT
        CASE
            WHEN NVL(a.busi_date, '') <> '' THEN SUBSTR(a.busi_date, 1, 8)
            ELSE SUBSTR(a.ds, 1, 8)
        END AS calc_date,
        a.ds AS strategy_ds,
        a.store_code,
        a.pos_store_id AS shop_id,
        a.city_name,
        a.parent_category_name,
        a.parent_category_id,
        a.category_id,
        a.material_code,
        CAST(NVL(a.proportion, 0) AS DOUBLE) AS spec_proportion,
        COALESCE(a.material_base_unit_code, a.base_unit_code) AS material_base_unit_code,
        a.material_base_unit_name,
        CAST(NVL(a.stock_days, 1) AS INT) AS leading_time_strategy,
        CAST(NVL(a.day_diff, 1) AS INT) AS day_diff_strategy,
        CAST(NVL(a.day_nums, 0) AS BIGINT) AS sales_days_strategy,
        a.inventory_level AS inventory_level_strategy,
        CASE
            WHEN NVL(CAST(a.is_deal_busi_day AS STRING), '0') IN ('1', 'true', 'True', '是') THEN '是'
            ELSE '否'
        END AS is_order_day_strategy,
        CASE
            WHEN NVL(CAST(a.is_short_article AS STRING), '0') IN ('1', 'true', 'True', '是') THEN 1
            ELSE 0
        END AS is_short_sku_strategy,
        CAST(a.work_time AS STRING) AS is_thaw_time_strategy,
        IF(
            WEEKDAY(TO_DATE(CASE WHEN NVL(a.busi_date, '') <> '' THEN SUBSTR(a.busi_date, 1, 8) ELSE SUBSTR(a.ds, 1, 8) END, 'yyyymmdd')) < 4,
            NVL(a.avg_low_dailysales, 0),
            NVL(a.avg_hight_dailysales, 0)
        ) + IF(
            WEEKDAY(DATEADD(TO_DATE(CASE WHEN NVL(a.busi_date, '') <> '' THEN SUBSTR(a.busi_date, 1, 8) ELSE SUBSTR(a.ds, 1, 8) END, 'yyyymmdd'), 1, 'dd')) < 4,
            NVL(a.avg_low_dailysales, 0),
            NVL(a.avg_hight_dailysales, 0)
        ) AS sell_num_strategy,
        IF(
            WEEKDAY(TO_DATE(CASE WHEN NVL(a.busi_date, '') <> '' THEN SUBSTR(a.busi_date, 1, 8) ELSE SUBSTR(a.ds, 1, 8) END, 'yyyymmdd')) < 4,
            NVL(a.avg_low_dailysales, 0),
            NVL(a.avg_hight_dailysales, 0)
        ) AS sell_num_avg_today_strategy,
        IF(
            WEEKDAY(DATEADD(TO_DATE(CASE WHEN NVL(a.busi_date, '') <> '' THEN SUBSTR(a.busi_date, 1, 8) ELSE SUBSTR(a.ds, 1, 8) END, 'yyyymmdd'), 1, 'dd')) < 4,
            NVL(a.avg_low_dailysales, 0),
            NVL(a.avg_hight_dailysales, 0)
        ) AS sell_num_avg_tomorrow_strategy,
        IF(
            WEEKDAY(DATEADD(TO_DATE(CASE WHEN NVL(a.busi_date, '') <> '' THEN SUBSTR(a.busi_date, 1, 8) ELSE SUBSTR(a.ds, 1, 8) END, 'yyyymmdd'), 2, 'dd')) < 4,
            NVL(a.avg_low_dailysales, 0),
            NVL(a.avg_hight_dailysales, 0)
        ) AS sell_num_avg_after_tomorrow_strategy,
        IF(
            WEEKDAY(DATEADD(TO_DATE(CASE WHEN NVL(a.busi_date, '') <> '' THEN SUBSTR(a.busi_date, 1, 8) ELSE SUBSTR(a.ds, 1, 8) END, 'yyyymmdd'), -1, 'dd')) < 4,
            NVL(a.avg_low_dailysales, 0),
            NVL(a.avg_hight_dailysales, 0)
        ) AS sell_num_avg_yesterday_strategy,
        CAST(NVL(a.real_inventory, 0) AS DOUBLE) AS real_inventory_strategy,
        CAST(NVL(a.min_target_inventory, 0) AS DOUBLE) AS min_target_inventory,
        CAST(NVL(a.max_target_inventory, 0) AS DOUBLE) AS max_target_inventory,
        CAST(NVL(a.onthewaynum, 0) AS DOUBLE) AS onthewaynum_strategy,
        CAST(NVL(a.safe_day, 0) AS INT) AS safe_day_strategy,
        CAST(NVL(a.max_qty, a.max_30_in) AS DOUBLE) AS max_qty_strategy
    FROM argo_2.dwd_strategy_inputdata_merge_hf a
    WHERE a.ds >= '${start_date}00'
      AND a.ds <= '${end_date}23'
      AND CASE
            WHEN NVL(a.busi_date, '') <> '' THEN SUBSTR(a.busi_date, 1, 8)
            ELSE SUBSTR(a.ds, 1, 8)
          END >= '${start_date}'
      AND CASE
            WHEN NVL(a.busi_date, '') <> '' THEN SUBSTR(a.busi_date, 1, 8)
            ELSE SUBSTR(a.ds, 1, 8)
          END <= '${end_date}'
),

sample_filtered AS (
    SELECT
        s.calc_date,
        s.store_code,
        s.shop_id,
        COALESCE(s.city_name, sb.city_name) AS city_name,
        COALESCE(s.parent_category_name, mc.parent_category_name) AS parent_category_name,
        COALESCE(s.parent_category_id, mc.parent_category_id) AS parent_category_id,
        COALESCE(s.category_id, mc.category_id) AS category_id,
        s.material_code,
        NVL(s.spec_proportion, 0) AS spec_proportion,
        s.material_base_unit_code,
        s.material_base_unit_name,
        NVL(s.leading_time_strategy, 1) AS leading_time,
        NVL(s.day_diff_strategy, 1) AS day_diff,
        NVL(s.sales_days_strategy, 0) AS sales_days,
        NVL(s.inventory_level_strategy, 0) AS inventory_level,
        COALESCE(s.is_order_day_strategy, '否') AS is_order_day,
        NVL(s.is_short_sku_strategy, 0) AS is_short_sku,
        s.is_thaw_time_strategy AS is_thaw_time,
        NVL(s.sell_num_strategy, 0) AS sell_num,
        NVL(s.sell_num_avg_today_strategy, 0) AS sell_num_avg_today,
        NVL(s.sell_num_avg_tomorrow_strategy, 0) AS sell_num_avg_tomorrow,
        NVL(s.sell_num_avg_after_tomorrow_strategy, 0) AS sell_num_avg_after_tomorrow,
        NVL(s.sell_num_avg_yesterday_strategy, 0) AS sell_num_avg_yesterday,
        NVL(s.real_inventory_strategy, 0) AS real_inventory,
        NVL(s.min_target_inventory, 0) AS min_target_inventory,
        NVL(s.max_target_inventory, 0) AS max_target_inventory,
        NVL(s.onthewaynum_strategy, 0) AS onthewaynum,
        NVL(s.safe_day_strategy, 0) AS safe_day,
        s.max_qty_strategy AS max_qty,
        COALESCE(s.strategy_ds, a.sort_version) AS version,
        COALESCE(a.is_open_gyl, IF(cp.sap_code IS NOT NULL, '是', '否')) AS is_open_gyl
    FROM strategy_input_base s
    LEFT JOIN ads_enrich_base a
        ON s.calc_date = a.calc_date
       AND s.shop_id = a.shop_id
       AND s.store_code = a.store_code
       AND s.material_code = a.material_code
    LEFT JOIN store_base sb
        ON s.shop_id = sb.shop_id
    LEFT JOIN material_category_base mc
        ON s.material_code = mc.material_code
    LEFT JOIN customer_product_base cp
        ON sb.customer_code = cp.customer_code
       AND s.material_code = cp.sap_code
),

main_data AS (
    SELECT
        -- 样本主键
        calc_date,
        store_code,
        shop_id,
        city_name,

        -- 商品维度
        parent_category_id,
        category_id,
        material_code,
        spec_proportion,
        material_base_unit_code,
        material_base_unit_name,
	
        -- 时效/日期基础	
        leading_time,   -- 备货时间
        day_diff,  -- 非日配备货天数
        sales_days,

        -- 状态/场景
        inventory_level,
        is_order_day,
        is_short_sku,
        is_thaw_time,

        -- 历史需求
        sell_num,
        sell_num_avg_today,
        sell_num_avg_tomorrow,
        sell_num_avg_after_tomorrow,
        sell_num_avg_yesterday,

        -- 库存 / 在途
        real_inventory,
        min_target_inventory,
        max_target_inventory,
        onthewaynum,

        -- 约束
        safe_day,
        max_qty,
        -- 版本号
        version
    FROM sample_filtered
    WHERE parent_category_name IN ('果蔬', '保鲜')
      AND NVL(is_open_gyl, '否') = '是'  -- 选是
      -- 主源改为 strategy 表后，时间窗口按 busi_date 映射出的 calc_date 过滤
      AND calc_date >= '${start_date}'
      AND calc_date <= '${end_date}'
),

main_dedup AS (
    SELECT
        calc_date,
        store_code,
        shop_id,
        city_name,
        parent_category_id,
        category_id,
        material_code,
        spec_proportion,
        material_base_unit_code,
        material_base_unit_name,
        leading_time,
        day_diff,
        sales_days,
        inventory_level,
        is_order_day,
        is_short_sku,
        is_thaw_time,
        sell_num,
        sell_num_avg_today,
        sell_num_avg_tomorrow,
        sell_num_avg_after_tomorrow,
        sell_num_avg_yesterday,
        real_inventory,
        min_target_inventory,
        max_target_inventory,
        onthewaynum,
        safe_day,
        max_qty
    FROM (
        SELECT
            t.*,
            ROW_NUMBER() OVER (
                PARTITION BY t.calc_date, t.shop_id, t.material_code, t.store_code
                ORDER BY t.version DESC
            ) AS rn
        FROM main_data t
    ) x
    WHERE x.rn = 1
),

-- 头表去重：一个 order_code 保留一条（取窗口内最新 ds）
order_h_dedup AS (
    SELECT
        order_code,
        customer_code,
        TO_CHAR(create_time, 'yyyymmdd') AS order_data
    FROM (
        SELECT
            order_code,
            customer_code,
            create_time,
            ds,
            ROW_NUMBER() OVER (
                PARTITION BY order_code
                ORDER BY ds DESC
            ) AS rn
        FROM udi.ods_supc_gyl_t_hi_order_hh_df
        WHERE ds >= '${start_date}'
          AND ds <= '${end_date}'
          AND hh = '23'
          AND order_status IN ('finish', 'process')
    ) t
    WHERE t.rn = 1
),

-- 明细去重：同一订单同一商品同一单位保留一条（取窗口内最新 ds）
order_i_dedup AS (
    SELECT
        order_code,
        sap_product_code,
        NVL(real_ship_num, order_num) AS actual_order_num,
        unit_no
    FROM (
        SELECT
            order_code,
            sap_product_code,
            real_ship_num,
            order_num,
            unit_no,
            ds,
            ROW_NUMBER() OVER (
                PARTITION BY order_code, sap_product_code, unit_no
                ORDER BY ds DESC
            ) AS rn
        FROM udi.ods_supc_gyl_t_hi_order_item_hh_df
        WHERE ds >= '${start_date}'
          AND ds <= '${end_date}'
          AND hh = '23'
          AND item_status IN ('ready', 'delivery', 'init', 'receipt')
    ) t
    WHERE t.rn = 1
),

-- 单位换算去重（防止维表重复）
unit_conv_dedup AS (
    SELECT
        ds,
        material_code,
        material_unit_code,
        MAX(unit_molecule) AS unit_molecule,
        MAX(unit_denominator) AS unit_denominator
    FROM edw_prd.dws_itm_scm_material_unit_conversion_df
    WHERE ds >= '${start_date}'
      AND ds <= '${end_date}'
    GROUP BY
        ds, material_code, material_unit_code
),

real_order_label AS (
    SELECT
        h.customer_code,
        i.sap_product_code AS material_code,
        h.order_data,
        CAST(
            SUM(
                NVL(i.actual_order_num * c.unit_molecule / c.unit_denominator, 0)
            ) AS DOUBLE
        ) AS calc_date_real_order_label
    FROM order_h_dedup h
    INNER JOIN order_i_dedup i
        ON h.order_code = i.order_code
    INNER JOIN unit_conv_dedup c
        ON h.order_data = c.ds
       AND i.sap_product_code = c.material_code
       AND i.unit_no = c.material_unit_code
    GROUP BY
        h.customer_code,
        i.sap_product_code,
        h.order_data
)

INSERT OVERWRITE TABLE argo_2.ads_algo_short_shelf_items_order_df PARTITION (ds='${todayhh}')

SELECT
    -- 主键
    m.calc_date,
    m.store_code,
    m.shop_id,
    m.material_code,

    -- 门店
    m.city_name,

    -- 商品
    m.parent_category_id,
    m.category_id,
    m.spec_proportion,

    -- 日期信息
    NVL(d.is_weekend, 0) AS is_weekend,
    NVL(d.is_holiday, 0) AS is_holiday,
    NVL(d.is_date_attribute, 0) AS is_date_attribute,

    -- 时效/日期
    m.leading_time,
    m.day_diff,
    m.sales_days,

    -- 状态/场景
    m.inventory_level,
    m.is_order_day,
    m.is_short_sku,
    m.is_thaw_time,

    -- 历史需求
    m.sell_num,
    m.sell_num_avg_today,
    m.sell_num_avg_tomorrow,
    m.sell_num_avg_after_tomorrow,
    m.sell_num_avg_yesterday,

    -- 库存 / 在途
    m.real_inventory,
    m.min_target_inventory,
    m.max_target_inventory,
    m.onthewaynum,
    NVL(m.real_inventory, 0) - NVL(m.min_target_inventory, 0) AS inventory_gap_to_min_target,
    
    -- 库存可售天数类衍生
    CASE
        WHEN NVL(m.sell_num_avg_today, 0) > 0
        THEN NVL(m.real_inventory, 0) / NVL(m.sell_num_avg_today, 0)
        ELSE NULL
    END AS inventory_days_by_avg_today,

    -- 约束
    m.safe_day,
    m.max_qty,

    -- label
    NVL(o.calc_date_real_order_label, 0) AS calc_date_real_order_label,
    m.material_base_unit_code,
    m.material_base_unit_name

FROM main_dedup m
LEFT JOIN store_map s
    ON m.shop_id = s.shop_id
LEFT JOIN real_order_label o
    ON m.calc_date = o.order_data
   AND s.customer_code = o.customer_code
   AND m.material_code = o.material_code
LEFT JOIN date_information d
    ON m.calc_date = d.calc_date
;

