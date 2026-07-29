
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
        CAST(NVL(a.max_qty, a.max_30_in) AS DOUBLE) AS max_qty_strategy,

        -- P0 原始字段：历史实际下单 / 出库行为,recommend_list 上游注释为“最近四天实际下单”，若内部确认是推荐结果则不要入模
        a.recommend_list,
        a.sale_out_list,
        a.order_count,
        a.order_details,
        a.order_real_json,
        a.order_real_rate,
        a.order_date_real_order,
        CAST(a.open_num_today AS DOUBLE) AS open_num_today,

        -- P0 原始字段：销售能力 / 峰谷销量
        CAST(a.avg_hight_dailysales AS DOUBLE) AS avg_hight_dailysales,
        CAST(a.avg_low_dailysales AS DOUBLE) AS avg_low_dailysales,
        CAST(a.high_hist_sales AS DOUBLE) AS high_hist_sales,
        CAST(a.low_hist_sales AS DOUBLE) AS low_hist_sales,
        CAST(a.max_sales AS DOUBLE) AS max_sales,
        a.max_30_in,
        CAST(a.out_sale AS DOUBLE) AS out_sale,
        a.material_sale,

        -- P0 原始字段：库存可信度 / 供给状态,库存不准时，优先用于可信度、分桶、异常标识
        CAST(a.is_inventory_trust AS INT) AS is_inventory_trust,
        CAST(a.inventory_y AS DOUBLE) AS inventory_y,
        CAST(a.sales_inventory AS DOUBLE) AS sales_inventory,
        CAST(a.stock_days AS BIGINT) AS stock_days,
        CAST(a.inventory AS DOUBLE) AS inventory_raw,
        CAST(a.residue AS DOUBLE) AS residue,
        CAST(a.receive AS DOUBLE) AS receive,
        a.trans_inventory,

        -- P1 原始字段：物料状态 / 短保属性 / 规格单位
        CAST(a.is_short_article AS INT) AS is_short_article_raw,
        a.fruit_order_type,
        a.new_material_flag,
        a.new_material_json,
        a.dish_status,
        a.supplier,
        CAST(a.cutoff_flag AS INT) AS cutoff_flag,
        a.shelf_life,
        a.spec,
        a.bom,
        a.spec_order_unit,
        a.open_quantity,
        a.base_unit_code,
        a.unit_no,
        CAST(a.moq AS DOUBLE) AS moq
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

        -- P0 原始字段：历史实际下单 / 出库行为
        s.recommend_list,
        s.sale_out_list,
        s.order_count,
        s.order_details,
        s.order_real_json,
        s.order_real_rate,
        s.order_date_real_order,
        s.open_num_today,

        -- P0 原始字段：销售能力 / 峰谷销量
        s.avg_hight_dailysales,
        s.avg_low_dailysales,
        s.high_hist_sales,
        s.low_hist_sales,
        s.max_sales,
        s.max_30_in,
        s.out_sale,
        s.material_sale,

        -- P0 原始字段：库存可信度 / 供给状态
        s.is_inventory_trust,
        s.inventory_y,
        s.sales_inventory,
        s.stock_days,
        s.inventory_raw,
        s.residue,
        s.receive,
        s.trans_inventory,

        -- P1 原始字段：物料状态 / 短保属性 / 规格单位
        s.is_short_article_raw,
        s.fruit_order_type,
        s.new_material_flag,
        s.new_material_json,
        s.dish_status,
        s.supplier,
        s.cutoff_flag,
        s.shelf_life,
        s.spec,
        s.bom,
        s.spec_order_unit,
        s.open_quantity,
        s.base_unit_code,
        s.unit_no,
        s.moq,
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

        -- P0 原始字段：历史实际下单 / 出库行为
        recommend_list,
        sale_out_list,
        order_count,
        order_details,
        order_real_json,
        order_real_rate,
        order_date_real_order,
        open_num_today,

        -- P0 原始字段：销售能力 / 峰谷销量
        avg_hight_dailysales,
        avg_low_dailysales,
        high_hist_sales,
        low_hist_sales,
        max_sales,
        max_30_in,
        out_sale,
        material_sale,

        -- P0 原始字段：库存可信度 / 供给状态
        is_inventory_trust,
        inventory_y,
        sales_inventory,
        stock_days,
        inventory_raw,
        residue,
        receive,
        trans_inventory,

        -- P1 原始字段：物料状态 / 短保属性 / 规格单位
        is_short_article_raw,
        fruit_order_type,
        new_material_flag,
        new_material_json,
        dish_status,
        supplier,
        cutoff_flag,
        shelf_life,
        spec,
        bom,
        spec_order_unit,
        open_quantity,
        base_unit_code,
        unit_no,
        moq,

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
        max_qty,

        -- P0 原始字段：历史实际下单 / 出库行为
        recommend_list,
        sale_out_list,
        order_count,
        order_details,
        order_real_json,
        order_real_rate,
        order_date_real_order,
        open_num_today,

        -- P0 原始字段：销售能力 / 峰谷销量
        avg_hight_dailysales,
        avg_low_dailysales,
        high_hist_sales,
        low_hist_sales,
        max_sales,
        max_30_in,
        out_sale,
        material_sale,

        -- P0 原始字段：库存可信度 / 供给状态
        is_inventory_trust,
        inventory_y,
        sales_inventory,
        stock_days,
        inventory_raw,
        residue,
        receive,
        trans_inventory,

        -- P1 原始字段：物料状态 / 短保属性 / 规格单位
        is_short_article_raw,
        fruit_order_type,
        new_material_flag,
        new_material_json,
        dish_status,
        supplier,
        cutoff_flag,
        shelf_life,
        spec,
        bom,
        spec_order_unit,
        open_quantity,
        base_unit_code,
        unit_no,
        moq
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
),

feature_order_parse AS (
    SELECT
        m.*,

        -- 预测 calc_date 当天时，只解析 calc_date 前 1~4 天，避免使用当天或未来实际下单/出库
        TO_CHAR(DATEADD(TO_DATE(m.calc_date, 'yyyymmdd'), -1, 'dd'), 'yyyymmdd') AS order_key_d1,
        TO_CHAR(DATEADD(TO_DATE(m.calc_date, 'yyyymmdd'), -2, 'dd'), 'yyyymmdd') AS order_key_d2,
        TO_CHAR(DATEADD(TO_DATE(m.calc_date, 'yyyymmdd'), -3, 'dd'), 'yyyymmdd') AS order_key_d3,
        TO_CHAR(DATEADD(TO_DATE(m.calc_date, 'yyyymmdd'), -4, 'dd'), 'yyyymmdd') AS order_key_d4,

        -- recommend_list 解析：兼容 {"20260504":5} / {20260504=5} / 20260504:5 / 20260504=5
        CAST(
            REGEXP_EXTRACT(
                NVL(m.recommend_list, ''),
                CONCAT('"?', TO_CHAR(DATEADD(TO_DATE(m.calc_date, 'yyyymmdd'), -1, 'dd'), 'yyyymmdd'), '"?\\s*[:=]\\s*"?(-?[0-9]+\\.?[0-9]*)'),
                1
            ) AS DOUBLE
        ) AS order_d1,

        CAST(
            REGEXP_EXTRACT(
                NVL(m.recommend_list, ''),
                CONCAT('"?', TO_CHAR(DATEADD(TO_DATE(m.calc_date, 'yyyymmdd'), -2, 'dd'), 'yyyymmdd'), '"?\\s*[:=]\\s*"?(-?[0-9]+\\.?[0-9]*)'),
                1
            ) AS DOUBLE
        ) AS order_d2,

        CAST(
            REGEXP_EXTRACT(
                NVL(m.recommend_list, ''),
                CONCAT('"?', TO_CHAR(DATEADD(TO_DATE(m.calc_date, 'yyyymmdd'), -3, 'dd'), 'yyyymmdd'), '"?\\s*[:=]\\s*"?(-?[0-9]+\\.?[0-9]*)'),
                1
            ) AS DOUBLE
        ) AS order_d3,

        CAST(
            REGEXP_EXTRACT(
                NVL(m.recommend_list, ''),
                CONCAT('"?', TO_CHAR(DATEADD(TO_DATE(m.calc_date, 'yyyymmdd'), -4, 'dd'), 'yyyymmdd'), '"?\\s*[:=]\\s*"?(-?[0-9]+\\.?[0-9]*)'),
                1
            ) AS DOUBLE
        ) AS order_d4,

        -- sale_out_list 解析：兼容 {"20260504":0.3} / {20260504=0.3}
        CAST(
            REGEXP_EXTRACT(
                NVL(m.sale_out_list, ''),
                CONCAT('"?', TO_CHAR(DATEADD(TO_DATE(m.calc_date, 'yyyymmdd'), -1, 'dd'), 'yyyymmdd'), '"?\\s*[:=]\\s*"?(-?[0-9]+\\.?[0-9]*)'),
                1
            ) AS DOUBLE
        ) AS saleout_d1,

        CAST(
            REGEXP_EXTRACT(
                NVL(m.sale_out_list, ''),
                CONCAT('"?', TO_CHAR(DATEADD(TO_DATE(m.calc_date, 'yyyymmdd'), -2, 'dd'), 'yyyymmdd'), '"?\\s*[:=]\\s*"?(-?[0-9]+\\.?[0-9]*)'),
                1
            ) AS DOUBLE
        ) AS saleout_d2,

        CAST(
            REGEXP_EXTRACT(
                NVL(m.sale_out_list, ''),
                CONCAT('"?', TO_CHAR(DATEADD(TO_DATE(m.calc_date, 'yyyymmdd'), -3, 'dd'), 'yyyymmdd'), '"?\\s*[:=]\\s*"?(-?[0-9]+\\.?[0-9]*)'),
                1
            ) AS DOUBLE
        ) AS saleout_d3,

        CAST(
            REGEXP_EXTRACT(
                NVL(m.sale_out_list, ''),
                CONCAT('"?', TO_CHAR(DATEADD(TO_DATE(m.calc_date, 'yyyymmdd'), -4, 'dd'), 'yyyymmdd'), '"?\\s*[:=]\\s*"?(-?[0-9]+\\.?[0-9]*)'),
                1
            ) AS DOUBLE
        ) AS saleout_d4

    FROM main_dedup m
),

feature_unit_parse AS (
    SELECT
        m.*,

        -- 近期开货单位编码，样例格式通常为 {"1":"Z07"}
        GET_JSON_OBJECT(m.unit_no, '$.1') AS order_unit_code,

        -- 从 bom 中按 order_unit_code 提取换算分子/分母
        CAST(
            REGEXP_EXTRACT(
                NVL(m.bom, ''),
                CONCAT(
                    '"',
                    GET_JSON_OBJECT(m.unit_no, '$.1'),
                    '"\\s*:\\s*\\{[^\\}]*"unit_denominator"\\s*:\\s*"?(-?[0-9]+\\.?[0-9]*)'
                ),
                1
            ) AS DOUBLE
        ) AS order_unit_denominator,

        CAST(
            REGEXP_EXTRACT(
                NVL(m.bom, ''),
                CONCAT(
                    '"',
                    GET_JSON_OBJECT(m.unit_no, '$.1'),
                    '"\\s*:\\s*\\{[^\\}]*"unit_molecule"\\s*:\\s*"?(-?[0-9]+\\.?[0-9]*)'
                ),
                1
            ) AS DOUBLE
        ) AS order_unit_molecule,

        -- material_sale 解析
        CAST(GET_JSON_OBJECT(m.material_sale, '$.material_sale.avg_sale_7') AS DOUBLE) AS material_sale_avg_7_raw,
        CAST(GET_JSON_OBJECT(m.material_sale, '$.material_sale.avg_sale_14') AS DOUBLE) AS material_sale_avg_14_raw,

        -- 下单偏好解析
        CAST(GET_JSON_OBJECT(m.order_date_real_order, '$.工作日') AS DOUBLE) AS order_prefer_qty_workday_raw,
        CAST(GET_JSON_OBJECT(m.order_date_real_order, '$.非工作日') AS DOUBLE) AS order_prefer_qty_nonworkday_raw,
        CAST(GET_JSON_OBJECT(m.order_real_rate, '$.工作日') AS DOUBLE) AS order_real_rate_workday_raw,
        CAST(GET_JSON_OBJECT(m.order_real_rate, '$.非工作日') AS DOUBLE) AS order_real_rate_nonworkday_raw

    FROM feature_order_parse m
),

feature_enrich AS (
    SELECT
        m.*,

		-- 仅解析 recommend_list / sale_out_list 的近4天日期数值；其他 json 暂不深度解析	
		CASE
			WHEN m.recommend_list IS NULL
			  OR TRIM(CAST(m.recommend_list AS STRING)) IN ('', '{}', '[]', '\\N', 'null', 'NULL')
			THEN 1 ELSE 0
		END AS recommend_list_missing_flag,

		CASE
			WHEN m.sale_out_list IS NULL
			  OR TRIM(CAST(m.sale_out_list AS STRING)) IN ('', '{}', '[]', '\\N', 'null', 'NULL')
			THEN 1 ELSE 0
		END AS sale_out_list_missing_flag,

		CASE
			WHEN (
				m.order_details IS NULL
				OR TRIM(CAST(m.order_details AS STRING)) IN ('', '{}', '[]', '\\N', 'null', 'NULL')
			)
			AND (
				m.order_real_json IS NULL
				OR TRIM(CAST(m.order_real_json AS STRING)) IN ('', '{}', '[]', '\\N', 'null', 'NULL')
			)
			AND (
				m.order_real_rate IS NULL
				OR TRIM(CAST(m.order_real_rate AS STRING)) IN ('', '{}', '[]', '\\N', 'null', 'NULL')
			)
			THEN 1 ELSE 0
		END AS order_habit_missing_flag,

		CASE
			WHEN m.material_sale IS NULL
			  OR TRIM(CAST(m.material_sale AS STRING)) IN ('', '{}', '[]', '\\N', 'null', 'NULL')
			THEN 1 ELSE 0
		END AS material_sale_missing_flag,

		CASE
			WHEN (
				m.spec IS NULL
				OR TRIM(CAST(m.spec AS STRING)) IN ('', '{}', '[]', '\\N', 'null', 'NULL')
			)
			AND (
				m.bom IS NULL
				OR TRIM(CAST(m.bom AS STRING)) IN ('', '{}', '[]', '\\N', 'null', 'NULL')
			)
			THEN 1 ELSE 0
		END AS spec_bom_missing_flag,
		
        -- 近4天实际下单衍生,只使用 calc_date 前 1~4 天，避免当天/未来实际值泄漏
        (
            NVL(m.order_d1, 0)
          + NVL(m.order_d2, 0)
          + NVL(m.order_d3, 0)
          + NVL(m.order_d4, 0)
        ) / 4.0 AS recent_order_mean_4d,

        GREATEST(
            NVL(m.order_d1, 0),
            NVL(m.order_d2, 0),
            NVL(m.order_d3, 0),
            NVL(m.order_d4, 0)
        ) AS recent_order_max_4d,

        SQRT(
            GREATEST(
                (
                    POW(NVL(m.order_d1, 0), 2)
                  + POW(NVL(m.order_d2, 0), 2)
                  + POW(NVL(m.order_d3, 0), 2)
                  + POW(NVL(m.order_d4, 0), 2)
                ) / 4.0
                - POW(
                    (
                        NVL(m.order_d1, 0)
                      + NVL(m.order_d2, 0)
                      + NVL(m.order_d3, 0)
                      + NVL(m.order_d4, 0)
                    ) / 4.0,
                    2
                ),
                0
            )
        ) AS recent_order_std_4d,

        IF(NVL(m.order_d1, 0) > 0, 1, 0)
          + IF(NVL(m.order_d2, 0) > 0, 1, 0)
          + IF(NVL(m.order_d3, 0) > 0, 1, 0)
          + IF(NVL(m.order_d4, 0) > 0, 1, 0)
            AS recent_order_nonzero_days_4d,

		NVL(m.order_d1, 0) AS recent_order_last1,

		CASE
			WHEN NVL(m.order_d1, 0) > 0 THEN NVL(m.order_d1, 0)
			WHEN NVL(m.order_d2, 0) > 0 THEN NVL(m.order_d2, 0)
			WHEN NVL(m.order_d3, 0) > 0 THEN NVL(m.order_d3, 0)
			WHEN NVL(m.order_d4, 0) > 0 THEN NVL(m.order_d4, 0)
			ELSE 0
		END AS recent_order_last_nonzero,

        -- 近4天实际出库衍生
        (
            NVL(m.saleout_d1, 0)
          + NVL(m.saleout_d2, 0)
          + NVL(m.saleout_d3, 0)
          + NVL(m.saleout_d4, 0)
        ) / 4.0 AS recent_saleout_mean_4d,

        GREATEST(
            NVL(m.saleout_d1, 0),
            NVL(m.saleout_d2, 0),
            NVL(m.saleout_d3, 0),
            NVL(m.saleout_d4, 0)
        ) AS recent_saleout_max_4d,

        IF(NVL(m.saleout_d1, 0) > 0, 1, 0)
          + IF(NVL(m.saleout_d2, 0) > 0, 1, 0)
          + IF(NVL(m.saleout_d3, 0) > 0, 1, 0)
          + IF(NVL(m.saleout_d4, 0) > 0, 1, 0)
            AS recent_saleout_nonzero_days_4d,

        -- 下单 - 出库关系
		(
			NVL(m.order_d1, 0) + NVL(m.order_d2, 0) + NVL(m.order_d3, 0) + NVL(m.order_d4, 0)
		)
		-
		(
			NVL(m.saleout_d1, 0) + NVL(m.saleout_d2, 0) + NVL(m.saleout_d3, 0) + NVL(m.saleout_d4, 0)
		) AS order_saleout_gap_4d,

		CASE
			WHEN (
				NVL(m.order_d1, 0) + NVL(m.order_d2, 0) + NVL(m.order_d3, 0) + NVL(m.order_d4, 0)
			) > 0
			THEN LEAST(
				GREATEST(
					(
						NVL(m.saleout_d1, 0) + NVL(m.saleout_d2, 0) + NVL(m.saleout_d3, 0) + NVL(m.saleout_d4, 0)
					) / (
						NVL(m.order_d1, 0) + NVL(m.order_d2, 0) + NVL(m.order_d3, 0) + NVL(m.order_d4, 0)
					),
					0
				),
				3
			)
			ELSE NULL
		END AS order_saleout_ratio_4d_clip,

		CASE
			WHEN (
				NVL(m.order_d1, 0) + NVL(m.order_d2, 0) + NVL(m.order_d3, 0) + NVL(m.order_d4, 0)
			) > 0
			 AND (
				NVL(m.saleout_d1, 0) + NVL(m.saleout_d2, 0) + NVL(m.saleout_d3, 0) + NVL(m.saleout_d4, 0)
			 ) / (
				NVL(m.order_d1, 0) + NVL(m.order_d2, 0) + NVL(m.order_d3, 0) + NVL(m.order_d4, 0)
			 ) > 1
			THEN 1 ELSE 0
		END AS order_saleout_ratio_gt1_flag,

		CASE
			WHEN WEEKDAY(TO_DATE(m.calc_date, 'yyyymmdd')) IN (5, 6)
			THEN m.order_prefer_qty_nonworkday_raw
			ELSE m.order_prefer_qty_workday_raw
		END AS order_prefer_qty_today_type,

		CASE
			WHEN WEEKDAY(TO_DATE(m.calc_date, 'yyyymmdd')) IN (5, 6)
			THEN m.order_real_rate_nonworkday_raw
			ELSE m.order_real_rate_workday_raw
		END AS order_real_rate_today_type,

		m.material_sale_avg_7_raw AS material_sale_avg_7,
		m.material_sale_avg_14_raw AS material_sale_avg_14,

		CASE
			WHEN NVL(m.material_sale_avg_14_raw, 0) > 0
			THEN NVL(m.material_sale_avg_7_raw, 0) / NVL(m.material_sale_avg_14_raw, 0)
			ELSE NULL
		END AS material_sale_7_to_14_ratio,

		CASE
			WHEN NVL(m.order_unit_denominator, 0) > 0
			THEN NVL(m.order_unit_molecule, 0) / NVL(m.order_unit_denominator, 0)
			ELSE NULL
		END AS order_unit_weight_num,

		CASE
			WHEN NVL(m.sell_num_avg_today, 0) > 0
			 AND NVL(m.order_unit_denominator, 0) > 0
			THEN (NVL(m.order_unit_molecule, 0) / NVL(m.order_unit_denominator, 0)) / NVL(m.sell_num_avg_today, 0)
			ELSE NULL
		END AS order_unit_to_avg_today,

        -- 销售能力衍生
        NVL(m.avg_hight_dailysales, 0) - NVL(m.avg_low_dailysales, 0) AS high_low_sales_gap,

        CASE
            WHEN NVL(m.avg_low_dailysales, 0) > 0
            THEN NVL(m.avg_hight_dailysales, 0) / NVL(m.avg_low_dailysales, 0)
            ELSE NULL
        END AS high_low_sales_ratio,

        CASE
            WHEN NVL(m.avg_hight_dailysales, 0) > 0
            THEN (
                NVL(m.order_d1, 0)
              + NVL(m.order_d2, 0)
              + NVL(m.order_d3, 0)
              + NVL(m.order_d4, 0)
            ) / 4.0 / NVL(m.avg_hight_dailysales, 0)
            ELSE NULL
        END AS order_to_high_sales_ratio_4d,

        CASE
            WHEN NVL(m.avg_low_dailysales, 0) > 0
            THEN (
                NVL(m.order_d1, 0)
              + NVL(m.order_d2, 0)
              + NVL(m.order_d3, 0)
              + NVL(m.order_d4, 0)
            ) / 4.0 / NVL(m.avg_low_dailysales, 0)
            ELSE NULL
        END AS order_to_low_sales_ratio_4d,

        CASE
            WHEN NVL(m.avg_low_dailysales, 0) > 0
            THEN NVL(m.max_sales, 0) / NVL(m.avg_low_dailysales, 0)
            ELSE NULL
        END AS max_sales_to_low_sales,

        CASE
            WHEN NVL(m.avg_hight_dailysales, 0) > 0
            THEN NVL(m.max_sales, 0) / NVL(m.avg_hight_dailysales, 0)
            ELSE NULL
        END AS max_sales_to_high_sales,

        CASE
            WHEN NVL(m.avg_hight_dailysales, 0) > 0
            THEN NVL(m.out_sale, 0) / NVL(m.avg_hight_dailysales, 0)
            ELSE NULL
        END AS out_sale_to_high_sales,

        CASE
            WHEN NVL(m.avg_low_dailysales, 0) > 0
            THEN NVL(m.out_sale, 0) / NVL(m.avg_low_dailysales, 0)
            ELSE NULL
        END AS out_sale_to_low_sales,

        CASE
            WHEN NVL(m.max_qty, 0) > 0
            THEN NVL(m.open_num_today, 0) / NVL(m.max_qty, 0)
            ELSE NULL
        END AS open_num_to_max_qty,

        -- 库存可信度 / 库存异常
        NVL(m.is_inventory_trust, 0) AS inventory_trust_flag,

        CASE
            WHEN NVL(m.inventory_y, 0) > 0 THEN 1
            ELSE 0
        END AS recent_check_flag,

        CASE
            WHEN m.sales_inventory IS NULL THEN 1
            ELSE 0
        END AS sales_inventory_missing_flag,

        CASE
            WHEN m.real_inventory IS NULL
              OR m.inventory_raw IS NULL
              OR m.sales_inventory IS NULL
            THEN 1
            ELSE 0
        END AS inventory_any_missing_flag,

		CASE
			WHEN NVL(m.sales_inventory, 0) = 0 AND NVL(m.real_inventory, 0) > 0 THEN 1
			ELSE 0
		END AS sales_inventory_zero_real_positive_flag,

		CASE
			WHEN m.real_inventory IS NULL OR m.sales_inventory IS NULL THEN 0
			WHEN m.real_inventory < 0 OR m.sales_inventory < 0 THEN 1
			WHEN NVL(m.sales_inventory, 0) > 0
			 AND GREATEST(ABS(NVL(m.real_inventory, 0)), ABS(NVL(m.sales_inventory, 0))) > 0
			 AND ABS(NVL(m.real_inventory, 0) - NVL(m.sales_inventory, 0))
				 / GREATEST(ABS(NVL(m.real_inventory, 0)), ABS(NVL(m.sales_inventory, 0))) > 0.5
			THEN 1
			ELSE 0
		END AS inventory_conflict_ratio_flag,

		CASE
			WHEN NVL(m.is_inventory_trust, 0) = 0
			  OR m.real_inventory IS NULL
			  OR m.real_inventory < 0
			  OR NVL(m.sales_inventory, 0) = 0 AND NVL(m.real_inventory, 0) > 0
			THEN 1
			ELSE 0
		END AS inventory_untrusted_flag,

        -- 供给压力衍生
        NVL(m.real_inventory, 0)
          + NVL(m.onthewaynum, 0)
          + NVL(m.receive, 0) AS supply_total_v2,

        CASE
            WHEN NVL(m.sell_num_avg_today, 0) > 0
            THEN (
                NVL(m.real_inventory, 0)
              + NVL(m.onthewaynum, 0)
              + NVL(m.receive, 0)
            ) / NVL(m.sell_num_avg_today, 0)
            ELSE NULL
        END AS supply_to_avg_today,

        CASE
            WHEN NVL(m.sell_num_avg_today, 0) > 0
            THEN NVL(m.onthewaynum, 0) / NVL(m.sell_num_avg_today, 0)
            ELSE NULL
        END AS ontheway_to_avg_today,

        CASE
            WHEN NVL(m.sell_num_avg_today, 0) > 0
            THEN NVL(m.receive, 0) / NVL(m.sell_num_avg_today, 0)
            ELSE NULL
        END AS receive_to_avg_today,

        CASE
            WHEN NVL(m.real_inventory, 0) > 0
            THEN NVL(m.onthewaynum, 0) / NVL(m.real_inventory, 0)
            ELSE NULL
        END AS ontheway_to_inventory,

        -- 物料状态 / 短保属性
        CASE
            WHEN NVL(CAST(m.new_material_flag AS STRING), '') IN ('1', 'Y', 'y', 'true', 'TRUE', '是') THEN 1
            WHEN NVL(CAST(m.new_material_flag AS STRING), '') IN ('0', 'N', 'n', 'false', 'FALSE', '否', 'X') THEN 0
            ELSE NULL
        END AS new_material_flag_num,

        NVL(m.is_short_article_raw, m.is_short_sku) AS is_short_article_final,

        -- 规格 / 单位 / MOQ
        CASE
            WHEN NVL(m.sell_num_avg_today, 0) > 0
            THEN NVL(m.moq, 0) / NVL(m.sell_num_avg_today, 0)
            ELSE NULL
        END AS moq_to_avg_today,

        CASE
            WHEN NVL(m.avg_low_dailysales, 0) > 0
            THEN NVL(m.moq, 0) / NVL(m.avg_low_dailysales, 0)
            ELSE NULL
        END AS moq_to_low_sales,

        CASE
            WHEN NVL(m.avg_hight_dailysales, 0) > 0
            THEN NVL(m.moq, 0) / NVL(m.avg_hight_dailysales, 0)
            ELSE NULL
        END AS moq_to_high_sales

    FROM feature_unit_parse m
)

INSERT OVERWRITE TABLE argo_2_dev.ads_algo_short_shelf_items_order_df_v1 PARTITION (ds='${todayhh}')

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

    -- 精简原始字段
    m.open_num_today,
    m.avg_hight_dailysales,
    m.avg_low_dailysales,
    m.high_hist_sales,
    m.low_hist_sales,
    m.max_sales,
    m.out_sale,
    m.is_inventory_trust,
    m.inventory_y,
    m.sales_inventory,
    m.inventory_raw,
    m.residue,
    m.receive,
    m.is_short_article_raw,
    m.fruit_order_type,
    m.cutoff_flag,
    m.spec_order_unit,
    m.base_unit_code,
    m.unit_no,
    m.moq,

    -- 缺失标识
    m.recommend_list_missing_flag,
    m.sale_out_list_missing_flag,
    m.order_habit_missing_flag,
    m.material_sale_missing_flag,
    m.spec_bom_missing_flag,

    -- 近4天下单/出库
    m.recent_order_mean_4d,
    m.recent_order_max_4d,
    m.recent_order_std_4d,
    m.recent_order_nonzero_days_4d,
    m.recent_order_last1,
    m.recent_order_last_nonzero,
    m.recent_saleout_mean_4d,
    m.recent_saleout_max_4d,
    m.recent_saleout_nonzero_days_4d,
    m.order_saleout_gap_4d,
    m.order_saleout_ratio_4d_clip,
    m.order_saleout_ratio_gt1_flag,

    -- 订单习惯 / 物料销售
    m.order_prefer_qty_today_type,
    m.order_real_rate_today_type,
    m.material_sale_avg_7,
    m.material_sale_avg_14,
    m.material_sale_7_to_14_ratio,

    -- 销售能力
    m.high_low_sales_gap,
    m.high_low_sales_ratio,
    m.max_sales_to_low_sales,
    m.max_sales_to_high_sales,
    m.out_sale_to_high_sales,
    m.out_sale_to_low_sales,
    m.open_num_to_max_qty,
    m.order_to_high_sales_ratio_4d,
    m.order_to_low_sales_ratio_4d,

    -- 库存可信度 / 供给压力
    m.inventory_trust_flag,
    m.recent_check_flag,
    m.sales_inventory_missing_flag,
    m.inventory_any_missing_flag,
    m.sales_inventory_zero_real_positive_flag,
    m.inventory_conflict_ratio_flag,
    m.inventory_untrusted_flag,
    m.supply_total_v2,
    m.supply_to_avg_today,
    m.ontheway_to_avg_today,
    m.receive_to_avg_today,
    m.ontheway_to_inventory,

    -- 物料状态 / 规格单位
    m.new_material_flag_num,
    m.is_short_article_final,
    m.order_unit_code,
    m.order_unit_weight_num,
    m.order_unit_to_avg_today,
    m.moq_to_avg_today,
    m.moq_to_low_sales,
    m.moq_to_high_sales,

    -- label
    NVL(o.calc_date_real_order_label, 0) AS calc_date_real_order_label,
    m.material_base_unit_code,
    m.material_base_unit_name

FROM feature_enrich m
LEFT JOIN store_map s
    ON m.shop_id = s.shop_id
LEFT JOIN real_order_label o
    ON m.calc_date = o.order_data
   AND s.customer_code = o.customer_code
   AND m.material_code = o.material_code
LEFT JOIN date_information d
    ON m.calc_date = d.calc_date
;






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

ultra_short_material_scope AS (
    -- 超短保标签物料范围：用于补充当前果蔬/保鲜未覆盖到的物料
    SELECT DISTINCT
        a.pos_store_id AS shop_id,
        a.material_code
    FROM argo_2.dwd_jxc_store_material_base_df a
    INNER JOIN argo_2.src_scm_material_configuration_item_df b
        ON a.material_code = b.material_code
    WHERE a.ds = MAX_PT('argo_2.dwd_jxc_store_material_base_df')
      AND b.ds = MAX_PT('argo_2.src_scm_material_configuration_item_df')
      AND b.config_type = 'LABEL'
      AND b.config_value = 'SHORT_SHELF'
      AND b.dr = 'N'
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
        CAST(NVL(a.max_qty, a.max_30_in) AS DOUBLE) AS max_qty_strategy,

        -- P0 原始字段：历史实际下单 / 出库行为,recommend_list 上游注释为“最近四天实际下单”，若内部确认是推荐结果则不要入模
        a.recommend_list,
        a.sale_out_list,
        a.order_count,
        a.order_details,
        a.order_real_json,
        a.order_real_rate,
        a.order_date_real_order,
        CAST(a.open_num_today AS DOUBLE) AS open_num_today,

        -- P0 原始字段：销售能力 / 峰谷销量
        CAST(a.avg_hight_dailysales AS DOUBLE) AS avg_hight_dailysales,
        CAST(a.avg_low_dailysales AS DOUBLE) AS avg_low_dailysales,
        CAST(a.high_hist_sales AS DOUBLE) AS high_hist_sales,
        CAST(a.low_hist_sales AS DOUBLE) AS low_hist_sales,
        CAST(a.max_sales AS DOUBLE) AS max_sales,
        a.max_30_in,
        CAST(a.out_sale AS DOUBLE) AS out_sale,
        a.material_sale,

        -- P0 原始字段：库存可信度 / 供给状态,库存不准时，优先用于可信度、分桶、异常标识
        CAST(a.is_inventory_trust AS INT) AS is_inventory_trust,
        CAST(a.inventory_y AS DOUBLE) AS inventory_y,
        CAST(a.sales_inventory AS DOUBLE) AS sales_inventory,
        CAST(a.stock_days AS BIGINT) AS stock_days,
        CAST(a.inventory AS DOUBLE) AS inventory_raw,
        CAST(a.residue AS DOUBLE) AS residue,
        CAST(a.receive AS DOUBLE) AS receive,
        a.trans_inventory,

        -- P1 原始字段：物料状态 / 短保属性 / 规格单位
        CAST(a.is_short_article AS INT) AS is_short_article_raw,
        a.fruit_order_type,
        a.new_material_flag,
        a.new_material_json,
        a.dish_status,
        a.supplier,
        CAST(a.cutoff_flag AS INT) AS cutoff_flag,
        a.shelf_life,
        a.spec,
        a.bom,
        a.spec_order_unit,
        a.open_quantity,
        a.base_unit_code,
        a.unit_no,
        CAST(a.moq AS DOUBLE) AS moq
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

        -- P0 原始字段：历史实际下单 / 出库行为
        s.recommend_list,
        s.sale_out_list,
        s.order_count,
        s.order_details,
        s.order_real_json,
        s.order_real_rate,
        s.order_date_real_order,
        s.open_num_today,

        -- P0 原始字段：销售能力 / 峰谷销量
        s.avg_hight_dailysales,
        s.avg_low_dailysales,
        s.high_hist_sales,
        s.low_hist_sales,
        s.max_sales,
        s.max_30_in,
        s.out_sale,
        s.material_sale,

        -- P0 原始字段：库存可信度 / 供给状态
        s.is_inventory_trust,
        s.inventory_y,
        s.sales_inventory,
        s.stock_days,
        s.inventory_raw,
        s.residue,
        s.receive,
        s.trans_inventory,

        -- P1 原始字段：物料状态 / 短保属性 / 规格单位
        s.is_short_article_raw,
        s.fruit_order_type,
        s.new_material_flag,
        s.new_material_json,
        s.dish_status,
        s.supplier,
        s.cutoff_flag,
        s.shelf_life,
        s.spec,
        s.bom,
        s.spec_order_unit,
        s.open_quantity,
        s.base_unit_code,
        s.unit_no,
        s.moq,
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

sample_with_scope AS (
    -- 原短保范围 + 超短保标签范围。
    -- material_scope_type 仅用于中间诊断，不写入目标表，避免改动下游表结构。
    SELECT
        s.*,
        CASE
            WHEN s.parent_category_name IN ('果蔬', '保鲜') THEN 1
            ELSE 0
        END AS is_current_short_scope,

        CASE
            WHEN u.material_code IS NOT NULL THEN 1
            ELSE 0
        END AS is_ultra_short_scope,

        CASE
            WHEN s.parent_category_name IN ('果蔬', '保鲜')
             AND u.material_code IS NOT NULL
            THEN 'overlap'
            WHEN s.parent_category_name IN ('果蔬', '保鲜')
            THEN 'current_only'
            WHEN u.material_code IS NOT NULL
            THEN 'ultra_short_supplement'
            ELSE 'out_of_scope'
        END AS material_scope_type
    FROM sample_filtered s
    LEFT JOIN ultra_short_material_scope u
        ON s.shop_id = u.shop_id
       AND s.material_code = u.material_code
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
        CASE
            WHEN is_ultra_short_scope = 1 THEN 1
            ELSE is_short_sku
        END AS is_short_sku,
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

        -- P0 原始字段：历史实际下单 / 出库行为
        recommend_list,
        sale_out_list,
        order_count,
        order_details,
        order_real_json,
        order_real_rate,
        order_date_real_order,
        open_num_today,

        -- P0 原始字段：销售能力 / 峰谷销量
        avg_hight_dailysales,
        avg_low_dailysales,
        high_hist_sales,
        low_hist_sales,
        max_sales,
        max_30_in,
        out_sale,
        material_sale,

        -- P0 原始字段：库存可信度 / 供给状态
        is_inventory_trust,
        inventory_y,
        sales_inventory,
        stock_days,
        inventory_raw,
        residue,
        receive,
        trans_inventory,

        -- P1 原始字段：物料状态 / 短保属性 / 规格单位
        CASE
            WHEN is_ultra_short_scope = 1 THEN 1
            ELSE is_short_article_raw
        END AS is_short_article_raw,
        fruit_order_type,
        new_material_flag,
        new_material_json,
        dish_status,
        supplier,
        cutoff_flag,
        shelf_life,
        spec,
        bom,
        spec_order_unit,
        open_quantity,
        base_unit_code,
        unit_no,
        moq,

        -- 版本号
        version
    FROM sample_with_scope
    WHERE (is_current_short_scope = 1 OR is_ultra_short_scope = 1)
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
        max_qty,

        -- P0 原始字段：历史实际下单 / 出库行为
        recommend_list,
        sale_out_list,
        order_count,
        order_details,
        order_real_json,
        order_real_rate,
        order_date_real_order,
        open_num_today,

        -- P0 原始字段：销售能力 / 峰谷销量
        avg_hight_dailysales,
        avg_low_dailysales,
        high_hist_sales,
        low_hist_sales,
        max_sales,
        max_30_in,
        out_sale,
        material_sale,

        -- P0 原始字段：库存可信度 / 供给状态
        is_inventory_trust,
        inventory_y,
        sales_inventory,
        stock_days,
        inventory_raw,
        residue,
        receive,
        trans_inventory,

        -- P1 原始字段：物料状态 / 短保属性 / 规格单位
        is_short_article_raw,
        fruit_order_type,
        new_material_flag,
        new_material_json,
        dish_status,
        supplier,
        cutoff_flag,
        shelf_life,
        spec,
        bom,
        spec_order_unit,
        open_quantity,
        base_unit_code,
        unit_no,
        moq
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
),

feature_order_parse AS (
    SELECT
        m.*,

        -- 预测 calc_date 当天时，只解析 calc_date 前 1~4 天，避免使用当天或未来实际下单/出库
        TO_CHAR(DATEADD(TO_DATE(m.calc_date, 'yyyymmdd'), -1, 'dd'), 'yyyymmdd') AS order_key_d1,
        TO_CHAR(DATEADD(TO_DATE(m.calc_date, 'yyyymmdd'), -2, 'dd'), 'yyyymmdd') AS order_key_d2,
        TO_CHAR(DATEADD(TO_DATE(m.calc_date, 'yyyymmdd'), -3, 'dd'), 'yyyymmdd') AS order_key_d3,
        TO_CHAR(DATEADD(TO_DATE(m.calc_date, 'yyyymmdd'), -4, 'dd'), 'yyyymmdd') AS order_key_d4,

        -- recommend_list 解析：兼容 {"20260504":5} / {20260504=5} / 20260504:5 / 20260504=5
        CAST(
            REGEXP_EXTRACT(
                NVL(m.recommend_list, ''),
                CONCAT('"?', TO_CHAR(DATEADD(TO_DATE(m.calc_date, 'yyyymmdd'), -1, 'dd'), 'yyyymmdd'), '"?\\s*[:=]\\s*"?(-?[0-9]+\\.?[0-9]*)'),
                1
            ) AS DOUBLE
        ) AS order_d1,

        CAST(
            REGEXP_EXTRACT(
                NVL(m.recommend_list, ''),
                CONCAT('"?', TO_CHAR(DATEADD(TO_DATE(m.calc_date, 'yyyymmdd'), -2, 'dd'), 'yyyymmdd'), '"?\\s*[:=]\\s*"?(-?[0-9]+\\.?[0-9]*)'),
                1
            ) AS DOUBLE
        ) AS order_d2,

        CAST(
            REGEXP_EXTRACT(
                NVL(m.recommend_list, ''),
                CONCAT('"?', TO_CHAR(DATEADD(TO_DATE(m.calc_date, 'yyyymmdd'), -3, 'dd'), 'yyyymmdd'), '"?\\s*[:=]\\s*"?(-?[0-9]+\\.?[0-9]*)'),
                1
            ) AS DOUBLE
        ) AS order_d3,

        CAST(
            REGEXP_EXTRACT(
                NVL(m.recommend_list, ''),
                CONCAT('"?', TO_CHAR(DATEADD(TO_DATE(m.calc_date, 'yyyymmdd'), -4, 'dd'), 'yyyymmdd'), '"?\\s*[:=]\\s*"?(-?[0-9]+\\.?[0-9]*)'),
                1
            ) AS DOUBLE
        ) AS order_d4,

        -- sale_out_list 解析：兼容 {"20260504":0.3} / {20260504=0.3}
        CAST(
            REGEXP_EXTRACT(
                NVL(m.sale_out_list, ''),
                CONCAT('"?', TO_CHAR(DATEADD(TO_DATE(m.calc_date, 'yyyymmdd'), -1, 'dd'), 'yyyymmdd'), '"?\\s*[:=]\\s*"?(-?[0-9]+\\.?[0-9]*)'),
                1
            ) AS DOUBLE
        ) AS saleout_d1,

        CAST(
            REGEXP_EXTRACT(
                NVL(m.sale_out_list, ''),
                CONCAT('"?', TO_CHAR(DATEADD(TO_DATE(m.calc_date, 'yyyymmdd'), -2, 'dd'), 'yyyymmdd'), '"?\\s*[:=]\\s*"?(-?[0-9]+\\.?[0-9]*)'),
                1
            ) AS DOUBLE
        ) AS saleout_d2,

        CAST(
            REGEXP_EXTRACT(
                NVL(m.sale_out_list, ''),
                CONCAT('"?', TO_CHAR(DATEADD(TO_DATE(m.calc_date, 'yyyymmdd'), -3, 'dd'), 'yyyymmdd'), '"?\\s*[:=]\\s*"?(-?[0-9]+\\.?[0-9]*)'),
                1
            ) AS DOUBLE
        ) AS saleout_d3,

        CAST(
            REGEXP_EXTRACT(
                NVL(m.sale_out_list, ''),
                CONCAT('"?', TO_CHAR(DATEADD(TO_DATE(m.calc_date, 'yyyymmdd'), -4, 'dd'), 'yyyymmdd'), '"?\\s*[:=]\\s*"?(-?[0-9]+\\.?[0-9]*)'),
                1
            ) AS DOUBLE
        ) AS saleout_d4

    FROM main_dedup m
),

feature_unit_parse AS (
    SELECT
        m.*,

        -- 近期开货单位编码，样例格式通常为 {"1":"Z07"}
        GET_JSON_OBJECT(m.unit_no, '$.1') AS order_unit_code,

        -- 从 bom 中按 order_unit_code 提取换算分子/分母
        CAST(
            REGEXP_EXTRACT(
                NVL(m.bom, ''),
                CONCAT(
                    '"',
                    GET_JSON_OBJECT(m.unit_no, '$.1'),
                    '"\\s*:\\s*\\{[^\\}]*"unit_denominator"\\s*:\\s*"?(-?[0-9]+\\.?[0-9]*)'
                ),
                1
            ) AS DOUBLE
        ) AS order_unit_denominator,

        CAST(
            REGEXP_EXTRACT(
                NVL(m.bom, ''),
                CONCAT(
                    '"',
                    GET_JSON_OBJECT(m.unit_no, '$.1'),
                    '"\\s*:\\s*\\{[^\\}]*"unit_molecule"\\s*:\\s*"?(-?[0-9]+\\.?[0-9]*)'
                ),
                1
            ) AS DOUBLE
        ) AS order_unit_molecule,

        -- material_sale 解析
        CAST(GET_JSON_OBJECT(m.material_sale, '$.material_sale.avg_sale_7') AS DOUBLE) AS material_sale_avg_7_raw,
        CAST(GET_JSON_OBJECT(m.material_sale, '$.material_sale.avg_sale_14') AS DOUBLE) AS material_sale_avg_14_raw,

        -- 下单偏好解析
        CAST(GET_JSON_OBJECT(m.order_date_real_order, '$.工作日') AS DOUBLE) AS order_prefer_qty_workday_raw,
        CAST(GET_JSON_OBJECT(m.order_date_real_order, '$.非工作日') AS DOUBLE) AS order_prefer_qty_nonworkday_raw,
        CAST(GET_JSON_OBJECT(m.order_real_rate, '$.工作日') AS DOUBLE) AS order_real_rate_workday_raw,
        CAST(GET_JSON_OBJECT(m.order_real_rate, '$.非工作日') AS DOUBLE) AS order_real_rate_nonworkday_raw

    FROM feature_order_parse m
),

feature_enrich AS (
    SELECT
        m.*,

		-- 仅解析 recommend_list / sale_out_list 的近4天日期数值；其他 json 暂不深度解析	
		CASE
			WHEN m.recommend_list IS NULL
			  OR TRIM(CAST(m.recommend_list AS STRING)) IN ('', '{}', '[]', '\\N', 'null', 'NULL')
			THEN 1 ELSE 0
		END AS recommend_list_missing_flag,

		CASE
			WHEN m.sale_out_list IS NULL
			  OR TRIM(CAST(m.sale_out_list AS STRING)) IN ('', '{}', '[]', '\\N', 'null', 'NULL')
			THEN 1 ELSE 0
		END AS sale_out_list_missing_flag,

		CASE
			WHEN (
				m.order_details IS NULL
				OR TRIM(CAST(m.order_details AS STRING)) IN ('', '{}', '[]', '\\N', 'null', 'NULL')
			)
			AND (
				m.order_real_json IS NULL
				OR TRIM(CAST(m.order_real_json AS STRING)) IN ('', '{}', '[]', '\\N', 'null', 'NULL')
			)
			AND (
				m.order_real_rate IS NULL
				OR TRIM(CAST(m.order_real_rate AS STRING)) IN ('', '{}', '[]', '\\N', 'null', 'NULL')
			)
			THEN 1 ELSE 0
		END AS order_habit_missing_flag,

		CASE
			WHEN m.material_sale IS NULL
			  OR TRIM(CAST(m.material_sale AS STRING)) IN ('', '{}', '[]', '\\N', 'null', 'NULL')
			THEN 1 ELSE 0
		END AS material_sale_missing_flag,

		CASE
			WHEN (
				m.spec IS NULL
				OR TRIM(CAST(m.spec AS STRING)) IN ('', '{}', '[]', '\\N', 'null', 'NULL')
			)
			AND (
				m.bom IS NULL
				OR TRIM(CAST(m.bom AS STRING)) IN ('', '{}', '[]', '\\N', 'null', 'NULL')
			)
			THEN 1 ELSE 0
		END AS spec_bom_missing_flag,
		
        -- 近4天实际下单衍生,只使用 calc_date 前 1~4 天，避免当天/未来实际值泄漏
        (
            NVL(m.order_d1, 0)
          + NVL(m.order_d2, 0)
          + NVL(m.order_d3, 0)
          + NVL(m.order_d4, 0)
        ) / 4.0 AS recent_order_mean_4d,

        GREATEST(
            NVL(m.order_d1, 0),
            NVL(m.order_d2, 0),
            NVL(m.order_d3, 0),
            NVL(m.order_d4, 0)
        ) AS recent_order_max_4d,

        SQRT(
            GREATEST(
                (
                    POW(NVL(m.order_d1, 0), 2)
                  + POW(NVL(m.order_d2, 0), 2)
                  + POW(NVL(m.order_d3, 0), 2)
                  + POW(NVL(m.order_d4, 0), 2)
                ) / 4.0
                - POW(
                    (
                        NVL(m.order_d1, 0)
                      + NVL(m.order_d2, 0)
                      + NVL(m.order_d3, 0)
                      + NVL(m.order_d4, 0)
                    ) / 4.0,
                    2
                ),
                0
            )
        ) AS recent_order_std_4d,

        IF(NVL(m.order_d1, 0) > 0, 1, 0)
          + IF(NVL(m.order_d2, 0) > 0, 1, 0)
          + IF(NVL(m.order_d3, 0) > 0, 1, 0)
          + IF(NVL(m.order_d4, 0) > 0, 1, 0)
            AS recent_order_nonzero_days_4d,

		NVL(m.order_d1, 0) AS recent_order_last1,

		CASE
			WHEN NVL(m.order_d1, 0) > 0 THEN NVL(m.order_d1, 0)
			WHEN NVL(m.order_d2, 0) > 0 THEN NVL(m.order_d2, 0)
			WHEN NVL(m.order_d3, 0) > 0 THEN NVL(m.order_d3, 0)
			WHEN NVL(m.order_d4, 0) > 0 THEN NVL(m.order_d4, 0)
			ELSE 0
		END AS recent_order_last_nonzero,

        -- 近4天实际出库衍生
        (
            NVL(m.saleout_d1, 0)
          + NVL(m.saleout_d2, 0)
          + NVL(m.saleout_d3, 0)
          + NVL(m.saleout_d4, 0)
        ) / 4.0 AS recent_saleout_mean_4d,

        GREATEST(
            NVL(m.saleout_d1, 0),
            NVL(m.saleout_d2, 0),
            NVL(m.saleout_d3, 0),
            NVL(m.saleout_d4, 0)
        ) AS recent_saleout_max_4d,

        IF(NVL(m.saleout_d1, 0) > 0, 1, 0)
          + IF(NVL(m.saleout_d2, 0) > 0, 1, 0)
          + IF(NVL(m.saleout_d3, 0) > 0, 1, 0)
          + IF(NVL(m.saleout_d4, 0) > 0, 1, 0)
            AS recent_saleout_nonzero_days_4d,

        -- 下单 - 出库关系
		(
			NVL(m.order_d1, 0) + NVL(m.order_d2, 0) + NVL(m.order_d3, 0) + NVL(m.order_d4, 0)
		)
		-
		(
			NVL(m.saleout_d1, 0) + NVL(m.saleout_d2, 0) + NVL(m.saleout_d3, 0) + NVL(m.saleout_d4, 0)
		) AS order_saleout_gap_4d,

		CASE
			WHEN (
				NVL(m.order_d1, 0) + NVL(m.order_d2, 0) + NVL(m.order_d3, 0) + NVL(m.order_d4, 0)
			) > 0
			THEN LEAST(
				GREATEST(
					(
						NVL(m.saleout_d1, 0) + NVL(m.saleout_d2, 0) + NVL(m.saleout_d3, 0) + NVL(m.saleout_d4, 0)
					) / (
						NVL(m.order_d1, 0) + NVL(m.order_d2, 0) + NVL(m.order_d3, 0) + NVL(m.order_d4, 0)
					),
					0
				),
				3
			)
			ELSE NULL
		END AS order_saleout_ratio_4d_clip,

		CASE
			WHEN (
				NVL(m.order_d1, 0) + NVL(m.order_d2, 0) + NVL(m.order_d3, 0) + NVL(m.order_d4, 0)
			) > 0
			 AND (
				NVL(m.saleout_d1, 0) + NVL(m.saleout_d2, 0) + NVL(m.saleout_d3, 0) + NVL(m.saleout_d4, 0)
			 ) / (
				NVL(m.order_d1, 0) + NVL(m.order_d2, 0) + NVL(m.order_d3, 0) + NVL(m.order_d4, 0)
			 ) > 1
			THEN 1 ELSE 0
		END AS order_saleout_ratio_gt1_flag,

		CASE
			WHEN WEEKDAY(TO_DATE(m.calc_date, 'yyyymmdd')) IN (5, 6)
			THEN m.order_prefer_qty_nonworkday_raw
			ELSE m.order_prefer_qty_workday_raw
		END AS order_prefer_qty_today_type,

		CASE
			WHEN WEEKDAY(TO_DATE(m.calc_date, 'yyyymmdd')) IN (5, 6)
			THEN m.order_real_rate_nonworkday_raw
			ELSE m.order_real_rate_workday_raw
		END AS order_real_rate_today_type,

		m.material_sale_avg_7_raw AS material_sale_avg_7,
		m.material_sale_avg_14_raw AS material_sale_avg_14,

		CASE
			WHEN NVL(m.material_sale_avg_14_raw, 0) > 0
			THEN NVL(m.material_sale_avg_7_raw, 0) / NVL(m.material_sale_avg_14_raw, 0)
			ELSE NULL
		END AS material_sale_7_to_14_ratio,

		CASE
			WHEN NVL(m.order_unit_denominator, 0) > 0
			THEN NVL(m.order_unit_molecule, 0) / NVL(m.order_unit_denominator, 0)
			ELSE NULL
		END AS order_unit_weight_num,

		CASE
			WHEN NVL(m.sell_num_avg_today, 0) > 0
			 AND NVL(m.order_unit_denominator, 0) > 0
			THEN (NVL(m.order_unit_molecule, 0) / NVL(m.order_unit_denominator, 0)) / NVL(m.sell_num_avg_today, 0)
			ELSE NULL
		END AS order_unit_to_avg_today,

        -- 销售能力衍生
        NVL(m.avg_hight_dailysales, 0) - NVL(m.avg_low_dailysales, 0) AS high_low_sales_gap,

        CASE
            WHEN NVL(m.avg_low_dailysales, 0) > 0
            THEN NVL(m.avg_hight_dailysales, 0) / NVL(m.avg_low_dailysales, 0)
            ELSE NULL
        END AS high_low_sales_ratio,

        CASE
            WHEN NVL(m.avg_hight_dailysales, 0) > 0
            THEN (
                NVL(m.order_d1, 0)
              + NVL(m.order_d2, 0)
              + NVL(m.order_d3, 0)
              + NVL(m.order_d4, 0)
            ) / 4.0 / NVL(m.avg_hight_dailysales, 0)
            ELSE NULL
        END AS order_to_high_sales_ratio_4d,

        CASE
            WHEN NVL(m.avg_low_dailysales, 0) > 0
            THEN (
                NVL(m.order_d1, 0)
              + NVL(m.order_d2, 0)
              + NVL(m.order_d3, 0)
              + NVL(m.order_d4, 0)
            ) / 4.0 / NVL(m.avg_low_dailysales, 0)
            ELSE NULL
        END AS order_to_low_sales_ratio_4d,

        CASE
            WHEN NVL(m.avg_low_dailysales, 0) > 0
            THEN NVL(m.max_sales, 0) / NVL(m.avg_low_dailysales, 0)
            ELSE NULL
        END AS max_sales_to_low_sales,

        CASE
            WHEN NVL(m.avg_hight_dailysales, 0) > 0
            THEN NVL(m.max_sales, 0) / NVL(m.avg_hight_dailysales, 0)
            ELSE NULL
        END AS max_sales_to_high_sales,

        CASE
            WHEN NVL(m.avg_hight_dailysales, 0) > 0
            THEN NVL(m.out_sale, 0) / NVL(m.avg_hight_dailysales, 0)
            ELSE NULL
        END AS out_sale_to_high_sales,

        CASE
            WHEN NVL(m.avg_low_dailysales, 0) > 0
            THEN NVL(m.out_sale, 0) / NVL(m.avg_low_dailysales, 0)
            ELSE NULL
        END AS out_sale_to_low_sales,

        CASE
            WHEN NVL(m.max_qty, 0) > 0
            THEN NVL(m.open_num_today, 0) / NVL(m.max_qty, 0)
            ELSE NULL
        END AS open_num_to_max_qty,

        -- 库存可信度 / 库存异常
        NVL(m.is_inventory_trust, 0) AS inventory_trust_flag,

        CASE
            WHEN NVL(m.inventory_y, 0) > 0 THEN 1
            ELSE 0
        END AS recent_check_flag,

        CASE
            WHEN m.sales_inventory IS NULL THEN 1
            ELSE 0
        END AS sales_inventory_missing_flag,

        CASE
            WHEN m.real_inventory IS NULL
              OR m.inventory_raw IS NULL
              OR m.sales_inventory IS NULL
            THEN 1
            ELSE 0
        END AS inventory_any_missing_flag,

		CASE
			WHEN NVL(m.sales_inventory, 0) = 0 AND NVL(m.real_inventory, 0) > 0 THEN 1
			ELSE 0
		END AS sales_inventory_zero_real_positive_flag,

		CASE
			WHEN m.real_inventory IS NULL OR m.sales_inventory IS NULL THEN 0
			WHEN m.real_inventory < 0 OR m.sales_inventory < 0 THEN 1
			WHEN NVL(m.sales_inventory, 0) > 0
			 AND GREATEST(ABS(NVL(m.real_inventory, 0)), ABS(NVL(m.sales_inventory, 0))) > 0
			 AND ABS(NVL(m.real_inventory, 0) - NVL(m.sales_inventory, 0))
				 / GREATEST(ABS(NVL(m.real_inventory, 0)), ABS(NVL(m.sales_inventory, 0))) > 0.5
			THEN 1
			ELSE 0
		END AS inventory_conflict_ratio_flag,

		CASE
			WHEN NVL(m.is_inventory_trust, 0) = 0
			  OR m.real_inventory IS NULL
			  OR m.real_inventory < 0
			  OR NVL(m.sales_inventory, 0) = 0 AND NVL(m.real_inventory, 0) > 0
			THEN 1
			ELSE 0
		END AS inventory_untrusted_flag,

        -- 供给压力衍生
        NVL(m.real_inventory, 0)
          + NVL(m.onthewaynum, 0)
          + NVL(m.receive, 0) AS supply_total_v2,

        CASE
            WHEN NVL(m.sell_num_avg_today, 0) > 0
            THEN (
                NVL(m.real_inventory, 0)
              + NVL(m.onthewaynum, 0)
              + NVL(m.receive, 0)
            ) / NVL(m.sell_num_avg_today, 0)
            ELSE NULL
        END AS supply_to_avg_today,

        CASE
            WHEN NVL(m.sell_num_avg_today, 0) > 0
            THEN NVL(m.onthewaynum, 0) / NVL(m.sell_num_avg_today, 0)
            ELSE NULL
        END AS ontheway_to_avg_today,

        CASE
            WHEN NVL(m.sell_num_avg_today, 0) > 0
            THEN NVL(m.receive, 0) / NVL(m.sell_num_avg_today, 0)
            ELSE NULL
        END AS receive_to_avg_today,

        CASE
            WHEN NVL(m.real_inventory, 0) > 0
            THEN NVL(m.onthewaynum, 0) / NVL(m.real_inventory, 0)
            ELSE NULL
        END AS ontheway_to_inventory,

        -- 物料状态 / 短保属性
        CASE
            WHEN NVL(CAST(m.new_material_flag AS STRING), '') IN ('1', 'Y', 'y', 'true', 'TRUE', '是') THEN 1
            WHEN NVL(CAST(m.new_material_flag AS STRING), '') IN ('0', 'N', 'n', 'false', 'FALSE', '否', 'X') THEN 0
            ELSE NULL
        END AS new_material_flag_num,

        NVL(m.is_short_article_raw, m.is_short_sku) AS is_short_article_final,

        -- 规格 / 单位 / MOQ
        CASE
            WHEN NVL(m.sell_num_avg_today, 0) > 0
            THEN NVL(m.moq, 0) / NVL(m.sell_num_avg_today, 0)
            ELSE NULL
        END AS moq_to_avg_today,

        CASE
            WHEN NVL(m.avg_low_dailysales, 0) > 0
            THEN NVL(m.moq, 0) / NVL(m.avg_low_dailysales, 0)
            ELSE NULL
        END AS moq_to_low_sales,

        CASE
            WHEN NVL(m.avg_hight_dailysales, 0) > 0
            THEN NVL(m.moq, 0) / NVL(m.avg_hight_dailysales, 0)
            ELSE NULL
        END AS moq_to_high_sales

    FROM feature_unit_parse m
)

INSERT OVERWRITE TABLE argo_2_dev.ads_algo_short_shelf_items_order_df_v1 PARTITION (ds='${todayhh}')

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

    -- 精简原始字段
    m.open_num_today,
    m.avg_hight_dailysales,
    m.avg_low_dailysales,
    m.high_hist_sales,
    m.low_hist_sales,
    m.max_sales,
    m.out_sale,
    m.is_inventory_trust,
    m.inventory_y,
    m.sales_inventory,
    m.inventory_raw,
    m.residue,
    m.receive,
    m.is_short_article_raw,
    m.fruit_order_type,
    m.cutoff_flag,
    m.spec_order_unit,
    m.base_unit_code,
    m.unit_no,
    m.moq,

    -- 缺失标识
    m.recommend_list_missing_flag,
    m.sale_out_list_missing_flag,
    m.order_habit_missing_flag,
    m.material_sale_missing_flag,
    m.spec_bom_missing_flag,

    -- 近4天下单/出库
    m.recent_order_mean_4d,
    m.recent_order_max_4d,
    m.recent_order_std_4d,
    m.recent_order_nonzero_days_4d,
    m.recent_order_last1,
    m.recent_order_last_nonzero,
    m.recent_saleout_mean_4d,
    m.recent_saleout_max_4d,
    m.recent_saleout_nonzero_days_4d,
    m.order_saleout_gap_4d,
    m.order_saleout_ratio_4d_clip,
    m.order_saleout_ratio_gt1_flag,

    -- 订单习惯 / 物料销售
    m.order_prefer_qty_today_type,
    m.order_real_rate_today_type,
    m.material_sale_avg_7,
    m.material_sale_avg_14,
    m.material_sale_7_to_14_ratio,

    -- 销售能力
    m.high_low_sales_gap,
    m.high_low_sales_ratio,
    m.max_sales_to_low_sales,
    m.max_sales_to_high_sales,
    m.out_sale_to_high_sales,
    m.out_sale_to_low_sales,
    m.open_num_to_max_qty,
    m.order_to_high_sales_ratio_4d,
    m.order_to_low_sales_ratio_4d,

    -- 库存可信度 / 供给压力
    m.inventory_trust_flag,
    m.recent_check_flag,
    m.sales_inventory_missing_flag,
    m.inventory_any_missing_flag,
    m.sales_inventory_zero_real_positive_flag,
    m.inventory_conflict_ratio_flag,
    m.inventory_untrusted_flag,
    m.supply_total_v2,
    m.supply_to_avg_today,
    m.ontheway_to_avg_today,
    m.receive_to_avg_today,
    m.ontheway_to_inventory,

    -- 物料状态 / 规格单位
    m.new_material_flag_num,
    m.is_short_article_final,
    m.order_unit_code,
    m.order_unit_weight_num,
    m.order_unit_to_avg_today,
    m.moq_to_avg_today,
    m.moq_to_low_sales,
    m.moq_to_high_sales,

    -- label
    NVL(o.calc_date_real_order_label, 0) AS calc_date_real_order_label,
    m.material_base_unit_code,
    m.material_base_unit_name

FROM feature_enrich m
LEFT JOIN store_map s
    ON m.shop_id = s.shop_id
LEFT JOIN real_order_label o
    ON m.calc_date = o.order_data
   AND s.customer_code = o.customer_code
   AND m.material_code = o.material_code
LEFT JOIN date_information d
    ON m.calc_date = d.calc_date
;



SET odps.sql.type.system.odps2 = true;

WITH store_base AS (
    -- ads_algo_gyl_base_organization_day_df是全量表
    -- 补充 store_old_code，用于活动表等外部门店编码映射；后续统一落到唯一 shop_id。
    SELECT DISTINCT
        pos_store_id AS shop_id,
        store_code,
        store_old_code,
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

ultra_short_material_scope AS (
    -- 超短保标签物料范围：用于补充当前果蔬/保鲜未覆盖到的物料
    SELECT DISTINCT
        a.pos_store_id AS shop_id,
        a.material_code
    FROM argo_2.dwd_jxc_store_material_base_df a
    INNER JOIN argo_2.src_scm_material_configuration_item_df b
        ON a.material_code = b.material_code
    WHERE a.ds = MAX_PT('argo_2.dwd_jxc_store_material_base_df')
      AND b.ds = MAX_PT('argo_2.src_scm_material_configuration_item_df')
      AND b.config_type = 'LABEL'
      AND b.config_value = 'SHORT_SHELF'
      AND b.dr = 'N'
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
        CAST(NVL(a.max_qty, a.max_30_in) AS DOUBLE) AS max_qty_strategy,

        -- P0 原始字段：历史实际下单 / 出库行为,recommend_list 上游注释为“最近四天实际下单”，若内部确认是推荐结果则不要入模
        a.recommend_list,
        a.sale_out_list,
        a.order_count,
        a.order_details,
        a.order_real_json,
        a.order_real_rate,
        a.order_date_real_order,
        CAST(a.open_num_today AS DOUBLE) AS open_num_today,

        -- P0 原始字段：销售能力 / 峰谷销量
        CAST(a.avg_hight_dailysales AS DOUBLE) AS avg_hight_dailysales,
        CAST(a.avg_low_dailysales AS DOUBLE) AS avg_low_dailysales,
        CAST(a.high_hist_sales AS DOUBLE) AS high_hist_sales,
        CAST(a.low_hist_sales AS DOUBLE) AS low_hist_sales,
        CAST(a.max_sales AS DOUBLE) AS max_sales,
        a.max_30_in,
        CAST(a.out_sale AS DOUBLE) AS out_sale,
        a.material_sale,

        -- P0 原始字段：库存可信度 / 供给状态,库存不准时，优先用于可信度、分桶、异常标识
        CAST(a.is_inventory_trust AS INT) AS is_inventory_trust,
        CAST(a.inventory_y AS DOUBLE) AS inventory_y,
        CAST(a.sales_inventory AS DOUBLE) AS sales_inventory,
        CAST(a.stock_days AS BIGINT) AS stock_days,
        CAST(a.inventory AS DOUBLE) AS inventory_raw,
        CAST(a.residue AS DOUBLE) AS residue,
        CAST(a.receive AS DOUBLE) AS receive,
        a.trans_inventory,

        -- P1 原始字段：物料状态 / 短保属性 / 规格单位
        CAST(a.is_short_article AS INT) AS is_short_article_raw,
        a.fruit_order_type,
        a.new_material_flag,
        a.new_material_json,
        a.dish_status,
        a.supplier,
        CAST(a.cutoff_flag AS INT) AS cutoff_flag,
        a.shelf_life,
        a.spec,
        a.bom,
        a.spec_order_unit,
        a.open_quantity,
        a.base_unit_code,
        a.unit_no,
        CAST(a.moq AS DOUBLE) AS moq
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

        -- P0 原始字段：历史实际下单 / 出库行为
        s.recommend_list,
        s.sale_out_list,
        s.order_count,
        s.order_details,
        s.order_real_json,
        s.order_real_rate,
        s.order_date_real_order,
        s.open_num_today,

        -- P0 原始字段：销售能力 / 峰谷销量
        s.avg_hight_dailysales,
        s.avg_low_dailysales,
        s.high_hist_sales,
        s.low_hist_sales,
        s.max_sales,
        s.max_30_in,
        s.out_sale,
        s.material_sale,

        -- P0 原始字段：库存可信度 / 供给状态
        s.is_inventory_trust,
        s.inventory_y,
        s.sales_inventory,
        s.stock_days,
        s.inventory_raw,
        s.residue,
        s.receive,
        s.trans_inventory,

        -- P1 原始字段：物料状态 / 短保属性 / 规格单位
        s.is_short_article_raw,
        s.fruit_order_type,
        s.new_material_flag,
        s.new_material_json,
        s.dish_status,
        s.supplier,
        s.cutoff_flag,
        s.shelf_life,
        s.spec,
        s.bom,
        s.spec_order_unit,
        s.open_quantity,
        s.base_unit_code,
        s.unit_no,
        s.moq,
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

sample_with_scope AS (
    -- 原短保范围 + 超短保标签范围。
    -- material_scope_type 仅用于中间诊断，不写入目标表，避免改动下游表结构。
    SELECT
        s.*,
        CASE
            WHEN s.parent_category_name IN ('果蔬', '保鲜') THEN 1
            ELSE 0
        END AS is_current_short_scope,

        CASE
            WHEN u.material_code IS NOT NULL THEN 1
            ELSE 0
        END AS is_ultra_short_scope,

        CASE
            WHEN s.parent_category_name IN ('果蔬', '保鲜')
             AND u.material_code IS NOT NULL
            THEN 'overlap'
            WHEN s.parent_category_name IN ('果蔬', '保鲜')
            THEN 'current_only'
            WHEN u.material_code IS NOT NULL
            THEN 'ultra_short_supplement'
            ELSE 'out_of_scope'
        END AS material_scope_type
    FROM sample_filtered s
    LEFT JOIN ultra_short_material_scope u
        ON s.shop_id = u.shop_id
       AND s.material_code = u.material_code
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
        CASE
            WHEN is_ultra_short_scope = 1 THEN 1
            ELSE is_short_sku
        END AS is_short_sku,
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

        -- P0 原始字段：历史实际下单 / 出库行为
        recommend_list,
        sale_out_list,
        order_count,
        order_details,
        order_real_json,
        order_real_rate,
        order_date_real_order,
        open_num_today,

        -- P0 原始字段：销售能力 / 峰谷销量
        avg_hight_dailysales,
        avg_low_dailysales,
        high_hist_sales,
        low_hist_sales,
        max_sales,
        max_30_in,
        out_sale,
        material_sale,

        -- P0 原始字段：库存可信度 / 供给状态
        is_inventory_trust,
        inventory_y,
        sales_inventory,
        stock_days,
        inventory_raw,
        residue,
        receive,
        trans_inventory,

        -- P1 原始字段：物料状态 / 短保属性 / 规格单位
        CASE
            WHEN is_ultra_short_scope = 1 THEN 1
            ELSE is_short_article_raw
        END AS is_short_article_raw,
        fruit_order_type,
        new_material_flag,
        new_material_json,
        dish_status,
        supplier,
        cutoff_flag,
        shelf_life,
        spec,
        bom,
        spec_order_unit,
        open_quantity,
        base_unit_code,
        unit_no,
        moq,

        -- 版本号
        version
    FROM sample_with_scope
    WHERE (is_current_short_scope = 1 OR is_ultra_short_scope = 1)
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
        max_qty,

        -- P0 原始字段：历史实际下单 / 出库行为
        recommend_list,
        sale_out_list,
        order_count,
        order_details,
        order_real_json,
        order_real_rate,
        order_date_real_order,
        open_num_today,

        -- P0 原始字段：销售能力 / 峰谷销量
        avg_hight_dailysales,
        avg_low_dailysales,
        high_hist_sales,
        low_hist_sales,
        max_sales,
        max_30_in,
        out_sale,
        material_sale,

        -- P0 原始字段：库存可信度 / 供给状态
        is_inventory_trust,
        inventory_y,
        sales_inventory,
        stock_days,
        inventory_raw,
        residue,
        receive,
        trans_inventory,

        -- P1 原始字段：物料状态 / 短保属性 / 规格单位
        is_short_article_raw,
        fruit_order_type,
        new_material_flag,
        new_material_json,
        dish_status,
        supplier,
        cutoff_flag,
        shelf_life,
        spec,
        bom,
        spec_order_unit,
        open_quantity,
        base_unit_code,
        unit_no,
        moq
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
),

feature_order_parse AS (
    SELECT
        m.*,

        -- 预测 calc_date 当天时，只解析 calc_date 前 1~4 天，避免使用当天或未来实际下单/出库
        TO_CHAR(DATEADD(TO_DATE(m.calc_date, 'yyyymmdd'), -1, 'dd'), 'yyyymmdd') AS order_key_d1,
        TO_CHAR(DATEADD(TO_DATE(m.calc_date, 'yyyymmdd'), -2, 'dd'), 'yyyymmdd') AS order_key_d2,
        TO_CHAR(DATEADD(TO_DATE(m.calc_date, 'yyyymmdd'), -3, 'dd'), 'yyyymmdd') AS order_key_d3,
        TO_CHAR(DATEADD(TO_DATE(m.calc_date, 'yyyymmdd'), -4, 'dd'), 'yyyymmdd') AS order_key_d4,

        -- recommend_list 解析：兼容 {"20260504":5} / {20260504=5} / 20260504:5 / 20260504=5
        CAST(
            REGEXP_EXTRACT(
                NVL(m.recommend_list, ''),
                CONCAT('"?', TO_CHAR(DATEADD(TO_DATE(m.calc_date, 'yyyymmdd'), -1, 'dd'), 'yyyymmdd'), '"?\\s*[:=]\\s*"?(-?[0-9]+\\.?[0-9]*)'),
                1
            ) AS DOUBLE
        ) AS order_d1,

        CAST(
            REGEXP_EXTRACT(
                NVL(m.recommend_list, ''),
                CONCAT('"?', TO_CHAR(DATEADD(TO_DATE(m.calc_date, 'yyyymmdd'), -2, 'dd'), 'yyyymmdd'), '"?\\s*[:=]\\s*"?(-?[0-9]+\\.?[0-9]*)'),
                1
            ) AS DOUBLE
        ) AS order_d2,

        CAST(
            REGEXP_EXTRACT(
                NVL(m.recommend_list, ''),
                CONCAT('"?', TO_CHAR(DATEADD(TO_DATE(m.calc_date, 'yyyymmdd'), -3, 'dd'), 'yyyymmdd'), '"?\\s*[:=]\\s*"?(-?[0-9]+\\.?[0-9]*)'),
                1
            ) AS DOUBLE
        ) AS order_d3,

        CAST(
            REGEXP_EXTRACT(
                NVL(m.recommend_list, ''),
                CONCAT('"?', TO_CHAR(DATEADD(TO_DATE(m.calc_date, 'yyyymmdd'), -4, 'dd'), 'yyyymmdd'), '"?\\s*[:=]\\s*"?(-?[0-9]+\\.?[0-9]*)'),
                1
            ) AS DOUBLE
        ) AS order_d4,

        -- sale_out_list 解析：兼容 {"20260504":0.3} / {20260504=0.3}
        CAST(
            REGEXP_EXTRACT(
                NVL(m.sale_out_list, ''),
                CONCAT('"?', TO_CHAR(DATEADD(TO_DATE(m.calc_date, 'yyyymmdd'), -1, 'dd'), 'yyyymmdd'), '"?\\s*[:=]\\s*"?(-?[0-9]+\\.?[0-9]*)'),
                1
            ) AS DOUBLE
        ) AS saleout_d1,

        CAST(
            REGEXP_EXTRACT(
                NVL(m.sale_out_list, ''),
                CONCAT('"?', TO_CHAR(DATEADD(TO_DATE(m.calc_date, 'yyyymmdd'), -2, 'dd'), 'yyyymmdd'), '"?\\s*[:=]\\s*"?(-?[0-9]+\\.?[0-9]*)'),
                1
            ) AS DOUBLE
        ) AS saleout_d2,

        CAST(
            REGEXP_EXTRACT(
                NVL(m.sale_out_list, ''),
                CONCAT('"?', TO_CHAR(DATEADD(TO_DATE(m.calc_date, 'yyyymmdd'), -3, 'dd'), 'yyyymmdd'), '"?\\s*[:=]\\s*"?(-?[0-9]+\\.?[0-9]*)'),
                1
            ) AS DOUBLE
        ) AS saleout_d3,

        CAST(
            REGEXP_EXTRACT(
                NVL(m.sale_out_list, ''),
                CONCAT('"?', TO_CHAR(DATEADD(TO_DATE(m.calc_date, 'yyyymmdd'), -4, 'dd'), 'yyyymmdd'), '"?\\s*[:=]\\s*"?(-?[0-9]+\\.?[0-9]*)'),
                1
            ) AS DOUBLE
        ) AS saleout_d4

    FROM main_dedup m
),

feature_unit_parse AS (
    SELECT
        m.*,

        -- 近期开货单位编码，样例格式通常为 {"1":"Z07"}
        GET_JSON_OBJECT(m.unit_no, '$.1') AS order_unit_code,

        -- 从 bom 中按 order_unit_code 提取换算分子/分母
        CAST(
            REGEXP_EXTRACT(
                NVL(m.bom, ''),
                CONCAT(
                    '"',
                    GET_JSON_OBJECT(m.unit_no, '$.1'),
                    '"\\s*:\\s*\\{[^\\}]*"unit_denominator"\\s*:\\s*"?(-?[0-9]+\\.?[0-9]*)'
                ),
                1
            ) AS DOUBLE
        ) AS order_unit_denominator,

        CAST(
            REGEXP_EXTRACT(
                NVL(m.bom, ''),
                CONCAT(
                    '"',
                    GET_JSON_OBJECT(m.unit_no, '$.1'),
                    '"\\s*:\\s*\\{[^\\}]*"unit_molecule"\\s*:\\s*"?(-?[0-9]+\\.?[0-9]*)'
                ),
                1
            ) AS DOUBLE
        ) AS order_unit_molecule,

        -- material_sale 解析
        CAST(GET_JSON_OBJECT(m.material_sale, '$.material_sale.avg_sale_7') AS DOUBLE) AS material_sale_avg_7_raw,
        CAST(GET_JSON_OBJECT(m.material_sale, '$.material_sale.avg_sale_14') AS DOUBLE) AS material_sale_avg_14_raw,

        -- 下单偏好解析
        CAST(GET_JSON_OBJECT(m.order_date_real_order, '$.工作日') AS DOUBLE) AS order_prefer_qty_workday_raw,
        CAST(GET_JSON_OBJECT(m.order_date_real_order, '$.非工作日') AS DOUBLE) AS order_prefer_qty_nonworkday_raw,
        CAST(GET_JSON_OBJECT(m.order_real_rate, '$.工作日') AS DOUBLE) AS order_real_rate_workday_raw,
        CAST(GET_JSON_OBJECT(m.order_real_rate, '$.非工作日') AS DOUBLE) AS order_real_rate_nonworkday_raw

    FROM feature_order_parse m
),

feature_enrich AS (
    SELECT
        m.*,

		-- 仅解析 recommend_list / sale_out_list 的近4天日期数值；其他 json 暂不深度解析	
		CASE
			WHEN m.recommend_list IS NULL
			  OR TRIM(CAST(m.recommend_list AS STRING)) IN ('', '{}', '[]', '\\N', 'null', 'NULL')
			THEN 1 ELSE 0
		END AS recommend_list_missing_flag,

		CASE
			WHEN m.sale_out_list IS NULL
			  OR TRIM(CAST(m.sale_out_list AS STRING)) IN ('', '{}', '[]', '\\N', 'null', 'NULL')
			THEN 1 ELSE 0
		END AS sale_out_list_missing_flag,

		CASE
			WHEN (
				m.order_details IS NULL
				OR TRIM(CAST(m.order_details AS STRING)) IN ('', '{}', '[]', '\\N', 'null', 'NULL')
			)
			AND (
				m.order_real_json IS NULL
				OR TRIM(CAST(m.order_real_json AS STRING)) IN ('', '{}', '[]', '\\N', 'null', 'NULL')
			)
			AND (
				m.order_real_rate IS NULL
				OR TRIM(CAST(m.order_real_rate AS STRING)) IN ('', '{}', '[]', '\\N', 'null', 'NULL')
			)
			THEN 1 ELSE 0
		END AS order_habit_missing_flag,

		CASE
			WHEN m.material_sale IS NULL
			  OR TRIM(CAST(m.material_sale AS STRING)) IN ('', '{}', '[]', '\\N', 'null', 'NULL')
			THEN 1 ELSE 0
		END AS material_sale_missing_flag,

		CASE
			WHEN (
				m.spec IS NULL
				OR TRIM(CAST(m.spec AS STRING)) IN ('', '{}', '[]', '\\N', 'null', 'NULL')
			)
			AND (
				m.bom IS NULL
				OR TRIM(CAST(m.bom AS STRING)) IN ('', '{}', '[]', '\\N', 'null', 'NULL')
			)
			THEN 1 ELSE 0
		END AS spec_bom_missing_flag,
		
        -- 近4天实际下单衍生,只使用 calc_date 前 1~4 天，避免当天/未来实际值泄漏
        (
            NVL(m.order_d1, 0)
          + NVL(m.order_d2, 0)
          + NVL(m.order_d3, 0)
          + NVL(m.order_d4, 0)
        ) / 4.0 AS recent_order_mean_4d,

        GREATEST(
            NVL(m.order_d1, 0),
            NVL(m.order_d2, 0),
            NVL(m.order_d3, 0),
            NVL(m.order_d4, 0)
        ) AS recent_order_max_4d,

        SQRT(
            GREATEST(
                (
                    POW(NVL(m.order_d1, 0), 2)
                  + POW(NVL(m.order_d2, 0), 2)
                  + POW(NVL(m.order_d3, 0), 2)
                  + POW(NVL(m.order_d4, 0), 2)
                ) / 4.0
                - POW(
                    (
                        NVL(m.order_d1, 0)
                      + NVL(m.order_d2, 0)
                      + NVL(m.order_d3, 0)
                      + NVL(m.order_d4, 0)
                    ) / 4.0,
                    2
                ),
                0
            )
        ) AS recent_order_std_4d,

        IF(NVL(m.order_d1, 0) > 0, 1, 0)
          + IF(NVL(m.order_d2, 0) > 0, 1, 0)
          + IF(NVL(m.order_d3, 0) > 0, 1, 0)
          + IF(NVL(m.order_d4, 0) > 0, 1, 0)
            AS recent_order_nonzero_days_4d,

		NVL(m.order_d1, 0) AS recent_order_last1,

		CASE
			WHEN NVL(m.order_d1, 0) > 0 THEN NVL(m.order_d1, 0)
			WHEN NVL(m.order_d2, 0) > 0 THEN NVL(m.order_d2, 0)
			WHEN NVL(m.order_d3, 0) > 0 THEN NVL(m.order_d3, 0)
			WHEN NVL(m.order_d4, 0) > 0 THEN NVL(m.order_d4, 0)
			ELSE 0
		END AS recent_order_last_nonzero,

        -- 近4天实际出库衍生
        (
            NVL(m.saleout_d1, 0)
          + NVL(m.saleout_d2, 0)
          + NVL(m.saleout_d3, 0)
          + NVL(m.saleout_d4, 0)
        ) / 4.0 AS recent_saleout_mean_4d,

        GREATEST(
            NVL(m.saleout_d1, 0),
            NVL(m.saleout_d2, 0),
            NVL(m.saleout_d3, 0),
            NVL(m.saleout_d4, 0)
        ) AS recent_saleout_max_4d,

        IF(NVL(m.saleout_d1, 0) > 0, 1, 0)
          + IF(NVL(m.saleout_d2, 0) > 0, 1, 0)
          + IF(NVL(m.saleout_d3, 0) > 0, 1, 0)
          + IF(NVL(m.saleout_d4, 0) > 0, 1, 0)
            AS recent_saleout_nonzero_days_4d,

        -- 下单 - 出库关系
		(
			NVL(m.order_d1, 0) + NVL(m.order_d2, 0) + NVL(m.order_d3, 0) + NVL(m.order_d4, 0)
		)
		-
		(
			NVL(m.saleout_d1, 0) + NVL(m.saleout_d2, 0) + NVL(m.saleout_d3, 0) + NVL(m.saleout_d4, 0)
		) AS order_saleout_gap_4d,

		CASE
			WHEN (
				NVL(m.order_d1, 0) + NVL(m.order_d2, 0) + NVL(m.order_d3, 0) + NVL(m.order_d4, 0)
			) > 0
			THEN LEAST(
				GREATEST(
					(
						NVL(m.saleout_d1, 0) + NVL(m.saleout_d2, 0) + NVL(m.saleout_d3, 0) + NVL(m.saleout_d4, 0)
					) / (
						NVL(m.order_d1, 0) + NVL(m.order_d2, 0) + NVL(m.order_d3, 0) + NVL(m.order_d4, 0)
					),
					0
				),
				3
			)
			ELSE NULL
		END AS order_saleout_ratio_4d_clip,

		CASE
			WHEN (
				NVL(m.order_d1, 0) + NVL(m.order_d2, 0) + NVL(m.order_d3, 0) + NVL(m.order_d4, 0)
			) > 0
			 AND (
				NVL(m.saleout_d1, 0) + NVL(m.saleout_d2, 0) + NVL(m.saleout_d3, 0) + NVL(m.saleout_d4, 0)
			 ) / (
				NVL(m.order_d1, 0) + NVL(m.order_d2, 0) + NVL(m.order_d3, 0) + NVL(m.order_d4, 0)
			 ) > 1
			THEN 1 ELSE 0
		END AS order_saleout_ratio_gt1_flag,

		CASE
			WHEN WEEKDAY(TO_DATE(m.calc_date, 'yyyymmdd')) IN (5, 6)
			THEN m.order_prefer_qty_nonworkday_raw
			ELSE m.order_prefer_qty_workday_raw
		END AS order_prefer_qty_today_type,

		CASE
			WHEN WEEKDAY(TO_DATE(m.calc_date, 'yyyymmdd')) IN (5, 6)
			THEN m.order_real_rate_nonworkday_raw
			ELSE m.order_real_rate_workday_raw
		END AS order_real_rate_today_type,

		m.material_sale_avg_7_raw AS material_sale_avg_7,
		m.material_sale_avg_14_raw AS material_sale_avg_14,

		CASE
			WHEN NVL(m.material_sale_avg_14_raw, 0) > 0
			THEN NVL(m.material_sale_avg_7_raw, 0) / NVL(m.material_sale_avg_14_raw, 0)
			ELSE NULL
		END AS material_sale_7_to_14_ratio,

		CASE
			WHEN NVL(m.order_unit_denominator, 0) > 0
			THEN NVL(m.order_unit_molecule, 0) / NVL(m.order_unit_denominator, 0)
			ELSE NULL
		END AS order_unit_weight_num,

		CASE
			WHEN NVL(m.sell_num_avg_today, 0) > 0
			 AND NVL(m.order_unit_denominator, 0) > 0
			THEN (NVL(m.order_unit_molecule, 0) / NVL(m.order_unit_denominator, 0)) / NVL(m.sell_num_avg_today, 0)
			ELSE NULL
		END AS order_unit_to_avg_today,

        -- 销售能力衍生
        NVL(m.avg_hight_dailysales, 0) - NVL(m.avg_low_dailysales, 0) AS high_low_sales_gap,

        CASE
            WHEN NVL(m.avg_low_dailysales, 0) > 0
            THEN NVL(m.avg_hight_dailysales, 0) / NVL(m.avg_low_dailysales, 0)
            ELSE NULL
        END AS high_low_sales_ratio,

        CASE
            WHEN NVL(m.avg_hight_dailysales, 0) > 0
            THEN (
                NVL(m.order_d1, 0)
              + NVL(m.order_d2, 0)
              + NVL(m.order_d3, 0)
              + NVL(m.order_d4, 0)
            ) / 4.0 / NVL(m.avg_hight_dailysales, 0)
            ELSE NULL
        END AS order_to_high_sales_ratio_4d,

        CASE
            WHEN NVL(m.avg_low_dailysales, 0) > 0
            THEN (
                NVL(m.order_d1, 0)
              + NVL(m.order_d2, 0)
              + NVL(m.order_d3, 0)
              + NVL(m.order_d4, 0)
            ) / 4.0 / NVL(m.avg_low_dailysales, 0)
            ELSE NULL
        END AS order_to_low_sales_ratio_4d,

        CASE
            WHEN NVL(m.avg_low_dailysales, 0) > 0
            THEN NVL(m.max_sales, 0) / NVL(m.avg_low_dailysales, 0)
            ELSE NULL
        END AS max_sales_to_low_sales,

        CASE
            WHEN NVL(m.avg_hight_dailysales, 0) > 0
            THEN NVL(m.max_sales, 0) / NVL(m.avg_hight_dailysales, 0)
            ELSE NULL
        END AS max_sales_to_high_sales,

        CASE
            WHEN NVL(m.avg_hight_dailysales, 0) > 0
            THEN NVL(m.out_sale, 0) / NVL(m.avg_hight_dailysales, 0)
            ELSE NULL
        END AS out_sale_to_high_sales,

        CASE
            WHEN NVL(m.avg_low_dailysales, 0) > 0
            THEN NVL(m.out_sale, 0) / NVL(m.avg_low_dailysales, 0)
            ELSE NULL
        END AS out_sale_to_low_sales,

        CASE
            WHEN NVL(m.max_qty, 0) > 0
            THEN NVL(m.open_num_today, 0) / NVL(m.max_qty, 0)
            ELSE NULL
        END AS open_num_to_max_qty,

        -- 库存可信度 / 库存异常
        NVL(m.is_inventory_trust, 0) AS inventory_trust_flag,

        CASE
            WHEN NVL(m.inventory_y, 0) > 0 THEN 1
            ELSE 0
        END AS recent_check_flag,

        CASE
            WHEN m.sales_inventory IS NULL THEN 1
            ELSE 0
        END AS sales_inventory_missing_flag,

        CASE
            WHEN m.real_inventory IS NULL
              OR m.inventory_raw IS NULL
              OR m.sales_inventory IS NULL
            THEN 1
            ELSE 0
        END AS inventory_any_missing_flag,

		CASE
			WHEN NVL(m.sales_inventory, 0) = 0 AND NVL(m.real_inventory, 0) > 0 THEN 1
			ELSE 0
		END AS sales_inventory_zero_real_positive_flag,

		CASE
			WHEN m.real_inventory IS NULL OR m.sales_inventory IS NULL THEN 0
			WHEN m.real_inventory < 0 OR m.sales_inventory < 0 THEN 1
			WHEN NVL(m.sales_inventory, 0) > 0
			 AND GREATEST(ABS(NVL(m.real_inventory, 0)), ABS(NVL(m.sales_inventory, 0))) > 0
			 AND ABS(NVL(m.real_inventory, 0) - NVL(m.sales_inventory, 0))
				 / GREATEST(ABS(NVL(m.real_inventory, 0)), ABS(NVL(m.sales_inventory, 0))) > 0.5
			THEN 1
			ELSE 0
		END AS inventory_conflict_ratio_flag,

		CASE
			WHEN NVL(m.is_inventory_trust, 0) = 0
			  OR m.real_inventory IS NULL
			  OR m.real_inventory < 0
			  OR NVL(m.sales_inventory, 0) = 0 AND NVL(m.real_inventory, 0) > 0
			THEN 1
			ELSE 0
		END AS inventory_untrusted_flag,

        -- 供给压力衍生
        NVL(m.real_inventory, 0)
          + NVL(m.onthewaynum, 0)
          + NVL(m.receive, 0) AS supply_total_v2,

        CASE
            WHEN NVL(m.sell_num_avg_today, 0) > 0
            THEN (
                NVL(m.real_inventory, 0)
              + NVL(m.onthewaynum, 0)
              + NVL(m.receive, 0)
            ) / NVL(m.sell_num_avg_today, 0)
            ELSE NULL
        END AS supply_to_avg_today,

        CASE
            WHEN NVL(m.sell_num_avg_today, 0) > 0
            THEN NVL(m.onthewaynum, 0) / NVL(m.sell_num_avg_today, 0)
            ELSE NULL
        END AS ontheway_to_avg_today,

        CASE
            WHEN NVL(m.sell_num_avg_today, 0) > 0
            THEN NVL(m.receive, 0) / NVL(m.sell_num_avg_today, 0)
            ELSE NULL
        END AS receive_to_avg_today,

        CASE
            WHEN NVL(m.real_inventory, 0) > 0
            THEN NVL(m.onthewaynum, 0) / NVL(m.real_inventory, 0)
            ELSE NULL
        END AS ontheway_to_inventory,

        -- 物料状态 / 短保属性
        CASE
            WHEN NVL(CAST(m.new_material_flag AS STRING), '') IN ('1', 'Y', 'y', 'true', 'TRUE', '是') THEN 1
            WHEN NVL(CAST(m.new_material_flag AS STRING), '') IN ('0', 'N', 'n', 'false', 'FALSE', '否', 'X') THEN 0
            ELSE NULL
        END AS new_material_flag_num,

        NVL(m.is_short_article_raw, m.is_short_sku) AS is_short_article_final,

        -- 规格 / 单位 / MOQ
        CASE
            WHEN NVL(m.sell_num_avg_today, 0) > 0
            THEN NVL(m.moq, 0) / NVL(m.sell_num_avg_today, 0)
            ELSE NULL
        END AS moq_to_avg_today,

        CASE
            WHEN NVL(m.avg_low_dailysales, 0) > 0
            THEN NVL(m.moq, 0) / NVL(m.avg_low_dailysales, 0)
            ELSE NULL
        END AS moq_to_low_sales,

        CASE
            WHEN NVL(m.avg_hight_dailysales, 0) > 0
            THEN NVL(m.moq, 0) / NVL(m.avg_hight_dailysales, 0)
            ELSE NULL
        END AS moq_to_high_sales

    FROM feature_unit_parse m
),

-- 周边活动原始明细：按标准门店编码映射法补充唯一 pos_store_id/shop_id，并限制 10km 内活动
-- event_ds 建议调度传入，如 event_ds=20260601；如果活动表为全量分区，也可以改成 MAX_PT。
event_raw_base AS (
    SELECT
        NVL(m1.shop_id, m2.shop_id) AS shop_id,
        COALESCE(e.store_code, '__UNKNOWN__') AS store_code,
        COALESCE(e.store_name, m1.store_name, m2.store_name) AS store_name,
        e.platform_id,
        e.platform_name,
        e.title,
        e.event_id,
        e.event_type,
        e.show_time,
        CAST(e.venue_capa AS DOUBLE) AS venue_capa,
        CAST(e.ticket_num AS DOUBLE) AS ticket_num,
        e.extra,
        e.venue_name,
        e.venue_addr,
        e.venue_province,
        e.venue_city,
        e.poi_id,
        e.actors,
        e.show_status,
        CAST(e.distance_km AS DOUBLE) AS distance_km,
        e.ds
    FROM alg_prd.ods_algo_intelligence_characteristics_df e
    LEFT JOIN store_base m1
        ON e.store_code = m1.store_code
    LEFT JOIN store_base m2
        ON e.store_code = m2.store_old_code
    WHERE e.ds = MAX_PT('alg_prd.ods_algo_intelligence_characteristics_df')
      AND e.store_code IS NOT NULL
      AND e.event_id IS NOT NULL
      AND NVL(m1.shop_id, m2.shop_id) IS NOT NULL
      AND CAST(e.distance_km AS DOUBLE) <= 10
),

-- 活动时间解析：兼容 2026-05-09~2026-05-10 和 2026.09.21-09.23 两类格式
event_time_parse_raw AS (
    SELECT
        e.*,

        REGEXP_EXTRACT(e.show_time, '([0-9]{4})[-.]([0-9]{2})[-.]([0-9]{2})', 1) AS start_year,
        REGEXP_EXTRACT(e.show_time, '([0-9]{4})[-.]([0-9]{2})[-.]([0-9]{2})', 2) AS start_month,
        REGEXP_EXTRACT(e.show_time, '([0-9]{4})[-.]([0-9]{2})[-.]([0-9]{2})', 3) AS start_day,

        -- 兼容 2026-05-09~2026-05-10
        REGEXP_EXTRACT(e.show_time, '~([0-9]{4})[-.]([0-9]{2})[-.]([0-9]{2})', 1) AS end_full_year,
        REGEXP_EXTRACT(e.show_time, '~([0-9]{4})[-.]([0-9]{2})[-.]([0-9]{2})', 2) AS end_full_month,
        REGEXP_EXTRACT(e.show_time, '~([0-9]{4})[-.]([0-9]{2})[-.]([0-9]{2})', 3) AS end_full_day,

        -- 兼容 2026.09.21-09.23
        REGEXP_EXTRACT(e.show_time, '^[0-9]{4}[.][0-9]{2}[.][0-9]{2}-([0-9]{2})[.]([0-9]{2})', 1) AS end_short_month,
        REGEXP_EXTRACT(e.show_time, '^[0-9]{4}[.][0-9]{2}[.][0-9]{2}-([0-9]{2})[.]([0-9]{2})', 2) AS end_short_day
    FROM event_raw_base e
),

event_base_category AS (
    SELECT
        e.*,

        CONCAT(e.start_year, e.start_month, e.start_day) AS event_start_date,

        CASE
            WHEN NVL(e.end_full_year, '') <> ''
            THEN CONCAT(e.end_full_year, e.end_full_month, e.end_full_day)

            WHEN NVL(e.end_short_month, '') <> ''
            THEN CONCAT(e.start_year, e.end_short_month, e.end_short_day)

            ELSE CONCAT(e.start_year, e.start_month, e.start_day)
        END AS event_end_date,

        CASE
            WHEN e.event_type IN (
                '体育', '体育赛事', '田径体育赛事', '中国马拉松',
                '体育赛事-苏超', '电竞赛事'
            )
            THEN 'sports'

            WHEN e.event_type IN (
                '聚展网展会', '中国会展网', '展览', '休闲展览'
            )
            THEN 'expo'

            WHEN e.event_type IN (
                '演唱会', '音乐会', '音乐节', 'Livehouse'
            )
            THEN 'concert'

            WHEN e.event_type IN (
                '脱口秀', '相声曲艺', '相声', '二人转'
            )
            THEN 'comedy'

            WHEN e.event_type IN (
                '话剧音乐剧', '话剧', '音乐剧', '戏曲艺术',
                '沉浸式演出', '沉浸剧场'
            )
            THEN 'theatre'

            WHEN e.event_type IN (
                '儿童亲子', '亲子演出', '马戏', '杂技'
            )
            THEN 'family'

            WHEN e.event_type IN (
                '舞蹈舞剧', '舞蹈芭蕾'
            )
            THEN 'dance'

            WHEN e.event_type = '本地生活'
            THEN 'local_life'

            WHEN e.event_type = '演出'
            THEN 'performance'

            ELSE 'other'
        END AS event_category,

        CONCAT(
            CAST(e.platform_id AS STRING),
            '_',
            CAST(e.event_id AS STRING),
            '_',
            NVL(e.poi_id, '')
        ) AS event_unique_key,

        CASE
            WHEN NVL(e.ticket_num, -1) > 0 THEN e.ticket_num
            WHEN NVL(e.venue_capa, -1) > 0 THEN e.venue_capa
            ELSE 0
        END AS real_event_scale_num

    FROM event_time_parse_raw e
    WHERE NVL(e.start_year, '') <> ''
),

event_base AS (
    SELECT
        e.*,

        CASE
            WHEN NVL(e.real_event_scale_num, 0) > 0 THEN e.real_event_scale_num

            -- 票量/容量缺失时，按活动类型给默认强度，避免“有活动但强度为0”
            WHEN e.event_category = 'concert' THEN 5000
            WHEN e.event_category = 'sports' THEN 3000
            WHEN e.event_category = 'expo' THEN 2000
            WHEN e.event_category = 'theatre' THEN 800
            WHEN e.event_category = 'dance' THEN 600
            WHEN e.event_category = 'comedy' THEN 500
            WHEN e.event_category = 'family' THEN 500
            WHEN e.event_category = 'performance' THEN 500
            WHEN e.event_category = 'local_life' THEN 300
            ELSE 300
        END AS event_scale_num

    FROM event_base_category e
),

event_predict_base AS (
    SELECT DISTINCT
        shop_id,
        store_code,
        calc_date AS predict_date
    FROM main_dedup
),

event_join_detail AS (
    SELECT
        p.shop_id,
        p.store_code,
        p.predict_date,

        e.event_unique_key,
        e.event_type,
        e.title,
        e.distance_km,
        e.ticket_num,
        e.venue_capa,
        e.real_event_scale_num,
        e.event_scale_num,
        e.event_start_date,
        e.event_end_date,
        e.event_category,

        CASE
            WHEN e.event_start_date IS NOT NULL
             AND e.event_end_date IS NOT NULL
             AND p.predict_date >= e.event_start_date
             AND p.predict_date <= e.event_end_date
            THEN 1 ELSE 0
        END AS is_event_active_on_predict_date,

        CASE
            WHEN e.event_start_date IS NOT NULL
             AND e.event_start_date >= p.predict_date
            THEN DATEDIFF(
                    TO_DATE(e.event_start_date, 'yyyymmdd'),
                    TO_DATE(p.predict_date, 'yyyymmdd'),
                    'dd'
                 )
            ELSE NULL
        END AS days_to_event_start_one,

        CASE
            WHEN e.event_end_date IS NOT NULL
             AND e.event_end_date <= p.predict_date
            THEN DATEDIFF(
                    TO_DATE(p.predict_date, 'yyyymmdd'),
                    TO_DATE(e.event_end_date, 'yyyymmdd'),
                    'dd'
                 )
            ELSE NULL
        END AS days_since_event_end_one

    FROM event_predict_base p
    LEFT JOIN event_base e
        ON p.shop_id = e.shop_id
       AND p.store_code = e.store_code
       AND e.distance_km <= 10
),

event_feature_by_shop_date AS (
    SELECT
        shop_id,
        predict_date,

        -- 距离圈层内，预测日当天正在发生的活动数
        COUNT(DISTINCT CASE
            WHEN is_event_active_on_predict_date = 1
             AND distance_km <= 1
            THEN event_unique_key
        END) AS event_count_1km,

        COUNT(DISTINCT CASE
            WHEN is_event_active_on_predict_date = 1
             AND distance_km <= 3
            THEN event_unique_key
        END) AS event_count_3km,

        COUNT(DISTINCT CASE
            WHEN is_event_active_on_predict_date = 1
             AND distance_km <= 5
            THEN event_unique_key
        END) AS event_count_5km,

        COUNT(DISTINCT CASE
            WHEN is_event_active_on_predict_date = 1
             AND distance_km <= 10
            THEN event_unique_key
        END) AS event_count_10km,

        -- 10km 内分类型活动数
        COUNT(DISTINCT CASE
            WHEN is_event_active_on_predict_date = 1
             AND distance_km <= 10
             AND event_category = 'sports'
            THEN event_unique_key
        END) AS sports_event_count,

        COUNT(DISTINCT CASE
            WHEN is_event_active_on_predict_date = 1
             AND distance_km <= 10
             AND event_category = 'expo'
            THEN event_unique_key
        END) AS expo_event_count,

        COUNT(DISTINCT CASE
            WHEN is_event_active_on_predict_date = 1
             AND distance_km <= 10
             AND event_category = 'concert'
            THEN event_unique_key
        END) AS concert_event_count,

        COUNT(DISTINCT CASE
            WHEN is_event_active_on_predict_date = 1
             AND distance_km <= 10
             AND event_category = 'comedy'
            THEN event_unique_key
        END) AS comedy_event_count,

        COUNT(DISTINCT CASE
            WHEN is_event_active_on_predict_date = 1
             AND distance_km <= 10
             AND event_category = 'theatre'
            THEN event_unique_key
        END) AS theatre_event_count,

        COUNT(DISTINCT CASE
            WHEN is_event_active_on_predict_date = 1
             AND distance_km <= 10
             AND event_category = 'family'
            THEN event_unique_key
        END) AS family_event_count,

        COUNT(DISTINCT CASE
            WHEN is_event_active_on_predict_date = 1
             AND distance_km <= 10
             AND event_category = 'dance'
            THEN event_unique_key
        END) AS dance_event_count,

        COUNT(DISTINCT CASE
            WHEN is_event_active_on_predict_date = 1
             AND distance_km <= 10
             AND event_category = 'performance'
            THEN event_unique_key
        END) AS performance_event_count,

        COUNT(DISTINCT CASE
            WHEN is_event_active_on_predict_date = 1
             AND distance_km <= 10
             AND event_category = 'local_life'
            THEN event_unique_key
        END) AS local_life_event_count,

        COUNT(DISTINCT CASE
            WHEN is_event_active_on_predict_date = 1
             AND distance_km <= 10
             AND event_category = 'other'
            THEN event_unique_key
        END) AS other_event_count,

        -- 当天活动中，附近最大票量；ticket_num 无效时用 venue_capa
        MAX(CASE
            WHEN is_event_active_on_predict_date = 1
             AND distance_km <= 10
            THEN event_scale_num
        END) AS max_ticket_num_nearby,

        -- 按距离衰减的真实票量/容量加权和：只使用真实 ticket_num / venue_capa，不使用默认强度兜底
        SUM(CASE
            WHEN is_event_active_on_predict_date = 1
             AND distance_km <= 10
             AND NVL(real_event_scale_num, 0) > 0
            THEN real_event_scale_num / (1 + NVL(distance_km, 10))
            ELSE 0
        END) AS sum_ticket_num_weighted_by_distance,

        -- 距离最近的当天活动
        MIN(CASE
            WHEN is_event_active_on_predict_date = 1
             AND distance_km <= 10
            THEN distance_km
        END) AS min_distance_to_event,

        -- 是否活动日
        MAX(CASE
            WHEN is_event_active_on_predict_date = 1
             AND distance_km <= 10
            THEN 1 ELSE 0
        END) AS is_event_day,

        -- 最近一个未来/当天活动距离开始还有几天
        MIN(days_to_event_start_one) AS days_to_event_start,

        -- 最近一个已结束活动距离结束过去几天
        MIN(days_since_event_end_one) AS days_since_event_end,

        -- 活动强度原始值：真实 ticket_num / venue_capa 优先，缺失时按活动类型默认强度兜底，再按距离衰减
        SUM(CASE
            WHEN is_event_active_on_predict_date = 1
             AND distance_km <= 10
            THEN event_scale_num / (1 + NVL(distance_km, 10))
            ELSE 0
        END) AS event_intensity_score_raw,

        -- 活动强度压缩值：推荐入模，降低大活动长尾影响
        LOG(1 + SUM(CASE
            WHEN is_event_active_on_predict_date = 1
             AND distance_km <= 10
            THEN event_scale_num / (1 + NVL(distance_km, 10))
            ELSE 0
        END)) AS event_intensity_score

    FROM event_join_detail
    GROUP BY
        shop_id,
        predict_date
)

INSERT OVERWRITE TABLE argo_2_dev.ads_algo_short_shelf_items_order_df_secondly PARTITION (ds='${todayhh}')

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

    -- 周边活动特征：shop_id + predict_date(calc_date) 粒度
    NVL(ef.event_count_1km, 0) AS event_count_1km,
    NVL(ef.event_count_3km, 0) AS event_count_3km,
    NVL(ef.event_count_5km, 0) AS event_count_5km,
    NVL(ef.event_count_10km, 0) AS event_count_10km,
    NVL(ef.sports_event_count, 0) AS sports_event_count,
    NVL(ef.expo_event_count, 0) AS expo_event_count,
    NVL(ef.concert_event_count, 0) AS concert_event_count,
    NVL(ef.comedy_event_count, 0) AS comedy_event_count,
    NVL(ef.theatre_event_count, 0) AS theatre_event_count,
    NVL(ef.family_event_count, 0) AS family_event_count,
    NVL(ef.dance_event_count, 0) AS dance_event_count,
    NVL(ef.performance_event_count, 0) AS performance_event_count,
    NVL(ef.local_life_event_count, 0) AS local_life_event_count,
    NVL(ef.other_event_count, 0) AS other_event_count,
    NVL(ef.max_ticket_num_nearby, 0) AS max_ticket_num_nearby,
    NVL(ef.sum_ticket_num_weighted_by_distance, 0) AS sum_ticket_num_weighted_by_distance,
    ef.min_distance_to_event,
    NVL(ef.is_event_day, 0) AS is_event_day,
    ef.days_to_event_start,
    ef.days_since_event_end,
    NVL(ef.event_intensity_score_raw, 0) AS event_intensity_score_raw,
    NVL(ef.event_intensity_score, 0) AS event_intensity_score,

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

    -- 精简原始字段
    m.open_num_today,
    m.avg_hight_dailysales,
    m.avg_low_dailysales,
    m.high_hist_sales,
    m.low_hist_sales,
    m.max_sales,
    m.out_sale,
    m.is_inventory_trust,
    m.inventory_y,
    m.sales_inventory,
    m.inventory_raw,
    m.residue,
    m.receive,
    m.is_short_article_raw,
    m.fruit_order_type,
    m.cutoff_flag,
    m.spec_order_unit,
    m.base_unit_code,
    m.unit_no,
    m.moq,

    -- 缺失标识
    m.recommend_list_missing_flag,
    m.sale_out_list_missing_flag,
    m.order_habit_missing_flag,
    m.material_sale_missing_flag,
    m.spec_bom_missing_flag,

    -- 近4天下单/出库
    m.recent_order_mean_4d,
    m.recent_order_max_4d,
    m.recent_order_std_4d,
    m.recent_order_nonzero_days_4d,
    m.recent_order_last1,
    m.recent_order_last_nonzero,
    m.recent_saleout_mean_4d,
    m.recent_saleout_max_4d,
    m.recent_saleout_nonzero_days_4d,
    m.order_saleout_gap_4d,
    m.order_saleout_ratio_4d_clip,
    m.order_saleout_ratio_gt1_flag,

    -- 订单习惯 / 物料销售
    m.order_prefer_qty_today_type,
    m.order_real_rate_today_type,
    m.material_sale_avg_7,
    m.material_sale_avg_14,
    m.material_sale_7_to_14_ratio,

    -- 销售能力
    m.high_low_sales_gap,
    m.high_low_sales_ratio,
    m.max_sales_to_low_sales,
    m.max_sales_to_high_sales,
    m.out_sale_to_high_sales,
    m.out_sale_to_low_sales,
    m.open_num_to_max_qty,
    m.order_to_high_sales_ratio_4d,
    m.order_to_low_sales_ratio_4d,

    -- 库存可信度 / 供给压力
    m.inventory_trust_flag,
    m.recent_check_flag,
    m.sales_inventory_missing_flag,
    m.inventory_any_missing_flag,
    m.sales_inventory_zero_real_positive_flag,
    m.inventory_conflict_ratio_flag,
    m.inventory_untrusted_flag,
    m.supply_total_v2,
    m.supply_to_avg_today,
    m.ontheway_to_avg_today,
    m.receive_to_avg_today,
    m.ontheway_to_inventory,

    -- 物料状态 / 规格单位
    m.new_material_flag_num,
    m.is_short_article_final,
    m.order_unit_code,
    m.order_unit_weight_num,
    m.order_unit_to_avg_today,
    m.moq_to_avg_today,
    m.moq_to_low_sales,
    m.moq_to_high_sales,

    -- label
    NVL(o.calc_date_real_order_label, 0) AS calc_date_real_order_label,
    m.material_base_unit_code,
    m.material_base_unit_name

FROM feature_enrich m
LEFT JOIN store_map s
    ON m.shop_id = s.shop_id
LEFT JOIN real_order_label o
    ON m.calc_date = o.order_data
   AND s.customer_code = o.customer_code
   AND m.material_code = o.material_code
LEFT JOIN date_information d
    ON m.calc_date = d.calc_date
LEFT JOIN event_feature_by_shop_date ef
    ON m.shop_id = ef.shop_id
   AND m.calc_date = ef.predict_date
;





