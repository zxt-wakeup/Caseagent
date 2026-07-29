--odps sql 
--********************************************************************--
--创建时间:2026-04-23 09:58:25
--创建者:骆云鹏-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--

-- CREATE TABLE IF NOT EXISTS ads_auto_beef_dish_part_rule_di (
--     store_code                    STRING    COMMENT '门店编码',
--     store_name                    STRING    COMMENT '门店名称',
--     pos_store_id                  STRING    COMMENT 'POS门店ID',
--     customer_code                 STRING    COMMENT '供应链客户编码',
--     city_id                       STRING    COMMENT '城市编码',
--     clear_hour                    STRING    COMMENT '沽清时间/小时',

--     order_mode                    STRING    COMMENT '订货模式：combination组合物料模式，independent独立物料模式',

--     combination_material_code     STRING    COMMENT '组合物料编码，当前为1000538；独立模式为空',
--     combination_material_alias    STRING    COMMENT '组合物料名称，当前为鲜牛肉；独立模式为空',
--     combination_base_unit         STRING    COMMENT '组合物料基本单位，当前为kg；独立模式为空',

--     material_code                 STRING    COMMENT '内部计算明细物料编码',
--     material_name                 STRING    COMMENT 'BOM物料名称，缺失时使用物料别名',
--     material_alias                STRING    COMMENT '内部维护的物料标准名称',

--     part_group                    STRING    COMMENT '部位分组：main主部位，other其他部位',
--     part_code                     STRING    COMMENT '部位名称：嫩肉、吊龙、肥胼、雪花、花趾、匙肉、匙柄、胸口',

--     ratio                         DOUBLE    COMMENT '当前明细物料在组合物料中的配比；非组合明细或其他部位为空',
--     ratio_sum                     DOUBLE    COMMENT '组合物料配比总和，当前2:1:1对应4；独立模式为空',

--     output_material_code          STRING    COMMENT 'Stage2最终推荐物料编码',
--     output_material_alias         STRING    COMMENT 'Stage2最终推荐物料名称',

--     status_code                   BIGINT    COMMENT '推荐状态码：0为组合物料或普通单物料，1为组合拆分后的主部位物料',
--     is_final_output               BIGINT    COMMENT '是否作为最终物料直接输出：1是，0否',
--     is_internal_calc              BIGINT    COMMENT '是否参与内部预测及策略计算：1是，0否',

--     dish_code                     STRING    COMMENT '菜品编码',
--     dish_unicode                  STRING    COMMENT '菜品统一编码',
--     dish_name                     STRING    COMMENT '菜品名称',

--     serving_weight_kg             DOUBLE    COMMENT '每份菜品消耗当前物料的重量，单位kg',
--     loss_rate                     DOUBLE    COMMENT '加工损耗率',
--     standard_relate_id            STRING    COMMENT '规格编码',

--     rule_version                  STRING    COMMENT '规则版本',
--     etl_time                      DATETIME  COMMENT '数据写入时间'
-- )
-- PARTITIONED BY (ds STRING)
-- STORED AS ALIORC
-- TBLPROPERTIES (
--     'columnar.nested.type'='true',
--     'comment'='鲜切牛肉门店菜品部位克重规则表'
-- );



INSERT OVERWRITE TABLE argo_2.ads_auto_beef_dish_part_rule_di PARTITION (ds = '${bizdate}')

WITH org_mapping AS (
    SELECT
        CAST(store_code AS STRING) AS store_code,
        CAST(store_old_code AS STRING) AS store_old_code,
        CAST(pos_store_id AS STRING) AS pos_store_id,
        TRIM(store_name) AS store_name,
        customer_code,
        CAST(NVL(city_code, 1) AS STRING) AS city_id
    FROM argo_2.ads_algo_gyl_base_organization_day_df
    WHERE ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
      AND pos_store_id IS NOT NULL
      AND store_code IS NOT NULL
),
beef_replaceable_material_map AS (
    -- 仅用于组合物料替换组归并及优先级，不再用于限定物料范围。
    SELECT
        '1000538' AS actual_material_code,
        '1000538' AS replace_group_code,
        '鲜牛肉' AS standard_material_alias,
        1 AS replace_priority

    UNION ALL

    SELECT
        '1013438' AS actual_material_code,
        '1000538' AS replace_group_code,
        '鲜牛肉' AS standard_material_alias,
        2 AS replace_priority
),
fresh_meat_config_base AS (
    -- 新后端结构：每条有效配置仅代表一个门店待推荐物料，
    -- 物料对象位于 $.combinationMaterial，不再是旧版 $.combinationMaterials 数组。
    -- clear_time为门店级配置，格式HH:mm；这里只保留解析后的小时。
    SELECT DISTINCT
        CAST(shop_id AS STRING) AS pos_store_id,
        CAST(combo_material_code AS STRING) AS row_material_code,
        TRIM(combo_material_name) AS row_material_name,
        CAST(combo_unit_code AS STRING) AS row_base_unit,
        TRIM(alias) AS row_material_alias,
        TRIM(combination_material_json) AS combination_material_json,
        CASE
            WHEN clear_time IS NULL
              OR TRIM(clear_time) = ''
            THEN CAST(NULL AS BIGINT)
            WHEN TRIM(clear_time) RLIKE '^([01][0-9]|2[0-3]):[0-5][0-9]$'
            THEN CAST(SUBSTR(TRIM(clear_time), 1, 2) AS BIGINT)
            ELSE CAST(NULL AS BIGINT)
        END AS clear_hour
    FROM argo_2.scm_fresh_meat_config
    WHERE ds = MAX_PT('argo_2.scm_fresh_meat_config')
      AND status = 1
      AND shop_id IS NOT NULL
      AND combination_material_json IS NOT NULL
      AND TRIM(combination_material_json) NOT IN ('', '{}', '[]', 'null', 'NULL')
),
store_clear_hour_config AS (
    -- clear_hour关联到门店；同一门店多条物料配置只保留一个门店级小时。
    SELECT
        pos_store_id,
        MAX(clear_hour) AS clear_hour
    FROM fresh_meat_config_base
    GROUP BY pos_store_id
),
config_material_object_json AS (
    -- 直接读取单个 combinationMaterial 对象。
    -- 保留单独一层CTE，便于过滤无效JSON，也避免后续重复调用GET_JSON_OBJECT。
    SELECT
        pos_store_id,
        row_material_code,
        row_material_name,
        row_base_unit,
        row_material_alias,
        combination_material_json,
        GET_JSON_OBJECT(
            combination_material_json,
            '$.combinationMaterial'
        ) AS material_json
    FROM fresh_meat_config_base
    WHERE GET_JSON_OBJECT(
              combination_material_json,
              '$.combinationMaterial'
          ) IS NOT NULL
      AND TRIM(GET_JSON_OBJECT(
              combination_material_json,
              '$.combinationMaterial'
          )) NOT IN ('', '{}', '[]', 'null', 'NULL')
),
config_material_base AS (
    SELECT
        pos_store_id,
        combination_material_json,
        material_json,
        COALESCE(
            GET_JSON_OBJECT(material_json, '$.materialCode'),
            row_material_code
        ) AS config_material_code,
        COALESCE(
            GET_JSON_OBJECT(material_json, '$.materialAlias'),
            GET_JSON_OBJECT(material_json, '$.materialName'),
            row_material_alias,
            row_material_name,
            row_material_code,
            GET_JSON_OBJECT(material_json, '$.materialCode')
        ) AS config_material_alias,
        COALESCE(
            GET_JSON_OBJECT(material_json, '$.baseMaterialUnit'),
            GET_JSON_OBJECT(material_json, '$.materialBaseUnit'),
            GET_JSON_OBJECT(material_json, '$.baseUnit'),
            row_base_unit,
            'kg'
        ) AS config_base_unit,
        GET_JSON_OBJECT(material_json, '$.detailMaterials') AS detail_materials_json
    FROM config_material_object_json
),
config_material_classified AS (
    SELECT
        pos_store_id,
        combination_material_json,
        material_json,
        config_material_code,
        config_material_alias,
        config_base_unit,
        detail_materials_json,
        CASE
            WHEN detail_materials_json IS NOT NULL
             AND TRIM(detail_materials_json) NOT IN ('', '[]', 'null', 'NULL')
            THEN 'combination'
            ELSE 'independent'
        END AS material_config_type
    FROM config_material_base
    WHERE config_material_code IS NOT NULL
),
combination_json_normalized AS (
    SELECT
        b.pos_store_id,
        b.config_material_code AS combination_material_code,
        COALESCE(
            r.replace_group_code,
            b.config_material_code
        ) AS combination_material_group_code,
        COALESCE(
            b.config_material_alias,
            r.standard_material_alias,
            b.config_material_code
        ) AS combination_material_alias,
        COALESCE(b.config_base_unit, 'kg') AS combination_base_unit,
        COALESCE(r.replace_priority, 9) AS replace_priority,
        b.detail_materials_json
    FROM config_material_classified b
    LEFT JOIN beef_replaceable_material_map r
      ON b.config_material_code = r.actual_material_code
    WHERE b.material_config_type = 'combination'
),
combination_detail_split AS (
    -- detailMaterials内部对象为普通一层对象，可按“},{”拆分。
    SELECT
        b.pos_store_id,
        b.combination_material_code,
        b.combination_material_group_code,
        b.combination_material_alias,
        b.combination_base_unit,
        b.replace_priority,
        CONCAT(
            '{',
            REGEXP_REPLACE(
                REGEXP_REPLACE(detail_item, '^\{', ''),
                '\}$',
                ''
            ),
            '}'
        ) AS detail_material_json
    FROM combination_json_normalized b
    LATERAL VIEW EXPLODE(
        SPLIT(
            REGEXP_REPLACE(
                SUBSTR(
                    b.detail_materials_json,
                    2,
                    LENGTH(b.detail_materials_json) - 2
                ),
                '\}[[:space:]]*,[[:space:]]*\{',
                '}#DETAIL_SPLIT#{'
            ),
            '#DETAIL_SPLIT#'
        )
    ) detail_rows AS detail_item
    WHERE b.detail_materials_json IS NOT NULL
      AND TRIM(b.detail_materials_json) NOT IN ('', '[]', 'null', 'NULL')
),
beef_combination_config_raw AS (
    SELECT
        b.pos_store_id,
        b.combination_material_code,
        b.combination_material_group_code,
        b.combination_material_alias,
        b.combination_base_unit,
        b.replace_priority,
        GET_JSON_OBJECT(b.detail_material_json, '$.materialCode') AS detail_material_code,
        COALESCE(
            GET_JSON_OBJECT(b.detail_material_json, '$.materialAlias'),
            GET_JSON_OBJECT(b.detail_material_json, '$.materialName'),
            GET_JSON_OBJECT(b.detail_material_json, '$.materialCode')
        ) AS detail_material_alias,
        COALESCE(
            GET_JSON_OBJECT(b.detail_material_json, '$.baseMaterialUnit'),
            GET_JSON_OBJECT(b.detail_material_json, '$.materialBaseUnit'),
            GET_JSON_OBJECT(b.detail_material_json, '$.baseUnit'),
            'kg'
        ) AS detail_base_unit,
        CAST(GET_JSON_OBJECT(b.detail_material_json, '$.ratio') AS DOUBLE) AS ratio
    FROM combination_detail_split b
),
beef_combination_config AS (
    SELECT DISTINCT
        pos_store_id,
        combination_material_code,
        combination_material_group_code,
        combination_material_alias,
        combination_base_unit,
        replace_priority,
        detail_material_code,
        COALESCE(detail_material_alias, detail_material_code) AS detail_material_alias,
        detail_base_unit,
        ratio
    FROM beef_combination_config_raw
    WHERE combination_material_code IS NOT NULL
      AND detail_material_code IS NOT NULL
      AND ratio IS NOT NULL
      AND ratio >= 0
),
dynamic_main_material_map AS (
    -- 动态识别主部位：只要物料在任意有效组合配置的detailMaterials中出现，
    -- 就认为它属于主部位。独立配置时自动输出status_code=1。
    SELECT
        detail_material_code AS material_code,
        MAX(
            COALESCE(
                detail_material_alias,
                detail_material_code
            )
        ) AS material_alias
    FROM beef_combination_config
    WHERE detail_material_code IS NOT NULL
      AND NVL(ratio, 0) > 0
    GROUP BY detail_material_code
),
independent_material_config AS (
    -- detailMaterials为空的父物料本身就是最终独立推荐物料。
    SELECT DISTINCT
        pos_store_id,
        config_material_code AS material_code,
        config_material_alias AS material_alias,
        config_base_unit AS material_base_unit
    FROM config_material_classified
    WHERE material_config_type = 'independent'
      AND config_material_code IS NOT NULL
),

combination_ratio_summary AS (
    SELECT
        pos_store_id,
        combination_material_code,
        combination_material_group_code,
        MAX(combination_material_alias) AS combination_material_alias,
        MAX(combination_base_unit) AS combination_base_unit,
        MIN(replace_priority) AS replace_priority,
        SUM(
            CASE
                WHEN NVL(ratio, 0) > 0 THEN ratio
                ELSE 0
            END
        ) AS ratio_sum,
        COUNT(
            DISTINCT CASE
                WHEN NVL(ratio, 0) > 0 THEN detail_material_code
                ELSE NULL
            END
        ) AS positive_ratio_material_cnt
    FROM beef_combination_config
    GROUP BY
        pos_store_id,
        combination_material_code,
        combination_material_group_code
),
combination_ratio_ranked AS (
    -- 同一门店只选择一套有效组合配置。
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY pos_store_id
            ORDER BY
                replace_priority ASC,
                CASE
                    WHEN combination_material_code = '1000538' THEN 1
                    WHEN combination_material_code = '1013438' THEN 2
                    ELSE 9
                END ASC,
                combination_material_code ASC
        ) AS combination_rn
    FROM combination_ratio_summary
    WHERE NVL(positive_ratio_material_cnt, 0) >= 1
      AND NVL(ratio_sum, 0) > 0
),

combination_ratio_one AS (
    SELECT
        pos_store_id,
        combination_material_code,
        combination_material_group_code,
        combination_material_alias,
        combination_base_unit,
        ratio_sum,
        positive_ratio_material_cnt
    FROM combination_ratio_ranked
    WHERE combination_rn = 1
),

selected_combination_detail AS (
    -- 仅保留门店最终选中的组合配置明细。
    SELECT
        c.pos_store_id,
        c.combination_material_code,
        c.combination_material_group_code,
        c.combination_material_alias,
        c.combination_base_unit,
        c.detail_material_code,
        c.detail_material_alias,
        c.detail_base_unit,
        c.ratio,
        s.ratio_sum
    FROM beef_combination_config c
    JOIN combination_ratio_one s
      ON c.pos_store_id = s.pos_store_id
     AND c.combination_material_code = s.combination_material_code
    WHERE NVL(c.ratio, 0) > 0
),

target_store_org AS (
    -- 配置表中出现的有效门店作为Stage1处理范围。
    SELECT DISTINCT
        o.store_code,
        o.store_old_code,
        o.pos_store_id,
        o.store_name,
        o.customer_code,
        o.city_id
    FROM org_mapping o
    JOIN (
        SELECT DISTINCT pos_store_id
        FROM config_material_classified
    ) c
      ON o.pos_store_id = c.pos_store_id
),

store_order_mode AS (
    -- 门店只要存在一套有效组合配置，就标记为combination；
    -- 该门店仍可同时存在多个独立物料配置。
    SELECT
        o.store_code,
        o.store_old_code,
        o.pos_store_id,
        o.store_name,
        o.customer_code,
        o.city_id,
        CASE
            WHEN c.pos_store_id IS NOT NULL THEN 'combination'
            ELSE 'independent'
        END AS order_mode,
        c.combination_material_code,
        c.combination_material_alias,
        c.combination_base_unit,
        c.ratio_sum,
        ch.clear_hour
    FROM target_store_org o
    LEFT JOIN combination_ratio_one c
      ON o.pos_store_id = c.pos_store_id
    LEFT JOIN store_clear_hour_config ch
      ON o.pos_store_id = ch.pos_store_id
),
store_target_material_scope AS (
    -- 一、组合物料明细：仅内部计算，最终汇总到JSON中的真实组合物料。
    SELECT
        m.store_code,
        m.store_old_code,
        m.pos_store_id,
        m.store_name,
        m.customer_code,
        m.city_id,
        m.clear_hour,
        m.order_mode,
        c.combination_material_code,
        c.combination_material_alias,
        c.combination_base_unit,
        c.detail_material_code AS material_code,
        c.detail_material_alias AS material_alias,
        'main' AS part_group,
        -- part_code使用稳定物料编码；material_alias仅用于展示，避免别名错字或改名影响Stage2逻辑。
        c.detail_material_code AS part_code,
        c.ratio,
        c.ratio_sum,
        c.combination_material_code AS output_material_code,
        c.combination_material_alias AS output_material_alias,
        CAST(0 AS BIGINT) AS status_code,
        CAST(0 AS BIGINT) AS is_final_output,
        CAST(1 AS BIGINT) AS is_internal_calc
    FROM store_order_mode m
    JOIN selected_combination_detail c
      ON m.pos_store_id = c.pos_store_id
    WHERE m.order_mode = 'combination'

    UNION ALL

    -- 二、detailMaterials为空的独立物料：直接作为最终推荐物料。
    -- 若该物料曾出现在任意组合配置的detailMaterials中，则动态识别为主部位并输出status_code=1；
    -- 否则识别为other并输出status_code=0。
    SELECT
        m.store_code,
        m.store_old_code,
        m.pos_store_id,
        m.store_name,
        m.customer_code,
        m.city_id,
        m.clear_hour,
        m.order_mode,
        m.combination_material_code,
        m.combination_material_alias,
        m.combination_base_unit,
        i.material_code,
        i.material_alias,
        CASE
            WHEN mm.material_code IS NOT NULL THEN 'main'
            ELSE 'other'
        END AS part_group,
        -- 独立物料同样使用真实物料编码作为part_code。
        i.material_code AS part_code,
        CAST(NULL AS DOUBLE) AS ratio,
        -- 独立物料不属于组合配比，不能继承门店所选组合物料的ratio_sum。
        CAST(NULL AS DOUBLE) AS ratio_sum,
        i.material_code AS output_material_code,
        i.material_alias AS output_material_alias,
        CASE
            WHEN mm.material_code IS NOT NULL THEN CAST(1 AS BIGINT)
            ELSE CAST(0 AS BIGINT)
        END AS status_code,
        CAST(1 AS BIGINT) AS is_final_output,
        CAST(1 AS BIGINT) AS is_internal_calc
    FROM store_order_mode m
    JOIN independent_material_config i
      ON m.pos_store_id = i.pos_store_id
    LEFT JOIN dynamic_main_material_map mm
      ON i.material_code = mm.material_code
),
store_target_material AS (
    SELECT DISTINCT
        store_code,
        store_old_code,
        pos_store_id,
        store_name,
        customer_code,
        city_id,
        clear_hour,
        order_mode,
        combination_material_code,
        combination_material_alias,
        combination_base_unit,
        material_code,
        material_alias,
        part_group,
        part_code,
        ratio,
        ratio_sum,
        output_material_code,
        output_material_alias,
        status_code,
        is_final_output,
        is_internal_calc
    FROM store_target_material_scope
),
jxc_bom_base AS (
    -- 已加工的门店-菜品-物料BOM关系。
    SELECT
        CAST(pos_store_id AS STRING) AS pos_store_id,
        CAST(store_code AS STRING) AS store_code,
        CAST(dish_code AS STRING) AS dish_code,
        CAST(material_code AS STRING) AS material_code,
        material_name,
        standard_name,
        CAST(stock_usage AS DOUBLE) AS stock_usage,
        stock_unit_code,
        stock_unit_name,
        CAST(dish_unicode AS STRING) AS dish_unicode,
        CAST(standard_relate_id AS STRING) AS standard_relate_id
    FROM argo_2.dwd_jxc_bom_base_data_df
    WHERE ds = MAX_PT('argo_2.dwd_jxc_bom_base_data_df')
      AND pos_store_id IS NOT NULL
      AND dish_code IS NOT NULL
      AND dish_unicode IS NOT NULL
      AND material_code IS NOT NULL
      AND CAST(stock_usage AS DOUBLE) > 0
),
beef_store_dish_status AS (
    -- 若dwd_jxc_bom_base_data_df后续已保证仅含有效在售菜品，可删除本CTE及后续JOIN。
    SELECT DISTINCT
        store_code,
        pos_store_id,
        dish_unicode
    FROM (
        SELECT
            CAST(store_code AS STRING) AS store_code,
            CAST(pos_store_id AS STRING) AS pos_store_id,
            CAST(dish_unicode AS STRING) AS dish_unicode,
            is_sale,
            is_delete,
            ROW_NUMBER() OVER (
                PARTITION BY
                    CAST(pos_store_id AS STRING),
                    CAST(dish_unicode AS STRING)
                ORDER BY ds DESC
            ) AS rn
        FROM argo_2.dwd_dish_status_df
        WHERE ds = MAX_PT('argo_2.dwd_dish_status_df')
          AND pos_store_id IS NOT NULL
          AND dish_unicode IS NOT NULL
    ) t
    WHERE rn = 1
      AND is_sale = 'Y'
      AND is_delete = 'N'
),
dish_dim_one AS (
    -- 相同dish_unicode视为同一个菜品，统一取一个dish_code和dish_name。
    SELECT
        CAST(dish_unicode AS STRING) AS dish_unicode,
        MAX(CAST(dish_code AS STRING)) AS dish_code,
        MAX(dish_name) AS dish_name
    FROM cmdm.dim_itm_dish
    WHERE ds = MAX_PT('cmdm.dim_itm_dish')
      AND dish_unicode IS NOT NULL
    GROUP BY CAST(dish_unicode AS STRING)
),
store_dish_material_scope AS (
    SELECT DISTINCT
        sm.store_code,
        sm.store_old_code,
        sm.pos_store_id,
        sm.store_name,
        sm.customer_code,
        sm.city_id,
        sm.clear_hour,
        sm.order_mode,
        sm.combination_material_code,
        sm.combination_material_alias,
        sm.combination_base_unit,
        sm.material_code,
        COALESCE(b.material_name, sm.material_alias) AS material_name,
        sm.material_alias,
        sm.part_group,
        sm.part_code,
        sm.ratio,
        sm.ratio_sum,
        sm.output_material_code,
        sm.output_material_alias,
        sm.status_code,
        sm.is_final_output,
        sm.is_internal_calc,
        COALESCE(d.dish_code, b.dish_code) AS dish_code,
        b.dish_unicode,
        COALESCE(d.dish_name, b.standard_name) AS dish_name,
        b.stock_usage,
        b.stock_unit_code,
        b.stock_unit_name,
        b.standard_relate_id
    FROM store_target_material sm
    JOIN jxc_bom_base b
      ON sm.pos_store_id = b.pos_store_id
     AND sm.material_code = b.material_code
    JOIN beef_store_dish_status s
      ON sm.pos_store_id = s.pos_store_id
     AND b.dish_unicode = s.dish_unicode
    LEFT JOIN dish_dim_one d
      ON b.dish_unicode = d.dish_unicode
),
store_dish_material_one AS (
    -- Stage1最终按门店、组合关系、物料、输出物料和dish_unicode收敛为唯一记录。
    -- 描述字段取MAX，避免菜品维表或BOM基础表存在多名称、多编码时重复计算。
    SELECT
        MAX(store_code) AS store_code,
        MAX(store_old_code) AS store_old_code,
        pos_store_id,
        MAX(store_name) AS store_name,
        MAX(customer_code) AS customer_code,
        MAX(city_id) AS city_id,
        MAX(clear_hour) AS clear_hour,
        MAX(order_mode) AS order_mode,
        combination_material_code,
        MAX(combination_material_alias) AS combination_material_alias,
        MAX(combination_base_unit) AS combination_base_unit,
        material_code,
        MAX(material_name) AS material_name,
        MAX(material_alias) AS material_alias,
        MAX(part_group) AS part_group,
        MAX(part_code) AS part_code,
        MAX(ratio) AS ratio,
        MAX(ratio_sum) AS ratio_sum,
        output_material_code,
        MAX(output_material_alias) AS output_material_alias,
        MAX(status_code) AS status_code,
        MAX(is_final_output) AS is_final_output,
        MAX(is_internal_calc) AS is_internal_calc,
        MAX(dish_code) AS dish_code,
        dish_unicode,
        MAX(dish_name) AS dish_name,
        MAX(stock_usage) AS stock_usage,
        MAX(stock_unit_code) AS stock_unit_code,
        MAX(stock_unit_name) AS stock_unit_name,
        MAX(standard_relate_id) AS standard_relate_id
    FROM store_dish_material_scope
    GROUP BY
        pos_store_id,
        combination_material_code,
        material_code,
        output_material_code,
        dish_unicode
),
beef_material_rule AS (
    SELECT
        store_code,
        store_old_code,
        pos_store_id,
        store_name,
        customer_code,
        city_id,
        clear_hour,
        order_mode,
        combination_material_code,
        combination_material_alias,
        combination_base_unit,
        material_code,
        material_name,
        material_alias,
        part_group,
        part_code,
        ratio,
        ratio_sum,
        output_material_code,
        output_material_alias,
        status_code,
        is_final_output,
        is_internal_calc,
        dish_code,
        dish_unicode,
        dish_name,
        CASE
            WHEN LOWER(NVL(stock_unit_code, '')) IN ('kg', 'kilogram')
              OR NVL(stock_unit_name, '') IN ('公斤', '千克')
            THEN stock_usage
            WHEN LOWER(NVL(stock_unit_code, '')) IN ('g', 'gram')
              OR NVL(stock_unit_name, '') = '克'
            THEN stock_usage / 1000.0
            WHEN stock_usage >= 10
            THEN stock_usage / 1000.0
            ELSE stock_usage
        END AS serving_weight_kg,
        --NVL(loss_rate, 0.05) AS loss_rate,
        CAST(0.05 AS DOUBLE) AS loss_rate,
        standard_relate_id,
        'v9_beef_dynamic_status_clear_hour' AS rule_version
    FROM store_dish_material_one
    WHERE stock_usage > 0
)

SELECT
    store_code,
    store_name,
    pos_store_id,
    customer_code,
    city_id,
    clear_hour,
    order_mode,
    combination_material_code,
    combination_material_alias,
    combination_base_unit,
    material_code,
    COALESCE(material_name, material_alias) AS material_name,
    material_alias,
    part_group,
    part_code,
    ratio,
    ratio_sum,
    output_material_code,
    output_material_alias,
    status_code,
    is_final_output,
    is_internal_calc,
    dish_code,
    dish_unicode,
    dish_name,
    serving_weight_kg,
    loss_rate,
    standard_relate_id,
    rule_version,
    GETDATE() AS etl_time
FROM beef_material_rule
;