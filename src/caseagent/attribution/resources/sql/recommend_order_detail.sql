WITH algo AS (
    SELECT /*+ MATERIALIZE */
           SUBSTR(ds, 1, 8) AS recommendation_date,
           *
    FROM argo_2.ads_algo_material_recommend_check_df
    WHERE ds IN (
              '${comparison_order_date}11',
              '${order_date}11'
          )
      AND (${store_filter})
      AND material_code = '${material_code}'
),

/* 本次查询涉及的算法数据ID */
algo_data_id AS (
    SELECT DISTINCT
           recommendation_date,
           data_id
    FROM algo
    WHERE data_id IS NOT NULL
),

/* 本次查询涉及的门店编码 */
target_store AS (
    SELECT DISTINCT
           store_code
    FROM algo
    WHERE store_code IS NOT NULL
),

/* 中台门店编码与供应链客户编码映射 */
store_customer AS (
    SELECT DISTINCT
           store.store_code,
           org.customer_code
    FROM target_store store
    JOIN argo_2.ads_algo_gyl_base_organization_day_df org
      ON store.store_code = org.store_code
    WHERE org.ds = MAX_PT(
              'argo_2.ads_algo_gyl_base_organization_day_df'
          )
      AND org.customer_code IS NOT NULL
),

/* 运营和中台核查明细 */
checked_raw AS (
    SELECT
        ext.recommendation_date,
        ext.normalized_data_id,
        header.business_version,
        ext.checked_recommend,
        ext.recommendunit,
        ext.is_modify,
        ext.modify_method
    FROM (
        SELECT
            SUBSTR(ds, 1, 8) AS recommendation_date,
            CASE
                WHEN data_id LIKE '中台_%'
                    THEN REPLACE(data_id, '中台_', '')
                ELSE data_id
            END AS normalized_data_id,
            check_id,
            CAST(recommendnum1 AS DOUBLE)
                AS checked_recommend,
            recommendunit,
            is_modify,
            modify_method
        FROM argo_2.src_ieos_order_recommend_check_material_ext_df
        WHERE ds IN (
                  '${comparison_order_date}23',
                  '${order_date}23'
              )
          AND check_status = 2
          AND status IN (0, 3)
          AND data_id IS NOT NULL
    ) ext
    JOIN algo_data_id algo_id
      ON ext.recommendation_date = algo_id.recommendation_date
     AND ext.normalized_data_id = algo_id.data_id
    JOIN (
        SELECT
            SUBSTR(ds, 1, 8) AS recommendation_date,
            id,
            business_version
        FROM argo_2.src_ieos_order_recommend_check_df
        WHERE ds IN (
                  '${comparison_order_date}23',
                  '${order_date}23'
              )
          AND business_version IN (1, 2)
          AND id IS NOT NULL
    ) header
      ON ext.recommendation_date = header.recommendation_date
     AND ext.check_id = header.id
),

/* 将运营和中台核查结果聚合到算法数据ID粒度 */
checked_pivot AS (
    SELECT
        recommendation_date,
        normalized_data_id,
        MAX(
            CASE
                WHEN business_version = 2
                    THEN business_version
            END
        ) AS operation_business_version,
        MAX(
            CASE
                WHEN business_version = 2
                    THEN checked_recommend
            END
        ) AS operation_recommend_order_unit,
        MAX(
            CASE
                WHEN business_version = 2
                    THEN recommendunit
            END
        ) AS operation_recommend_unit,
        MAX(
            CASE
                WHEN business_version = 2
                    THEN is_modify
            END
        ) AS operation_is_modify,
        MAX(
            CASE
                WHEN business_version = 2
                    THEN modify_method
            END
        ) AS operation_modify_method,
        MAX(
            CASE
                WHEN business_version = 1
                    THEN business_version
            END
        ) AS mid_platform_business_version,
        MAX(
            CASE
                WHEN business_version = 1
                    THEN checked_recommend
            END
        ) AS mid_platform_recommend_order_unit,
        MAX(
            CASE
                WHEN business_version = 1
                    THEN recommendunit
            END
        ) AS mid_platform_recommend_unit,
        MAX(
            CASE
                WHEN business_version = 1
                    THEN is_modify
            END
        ) AS mid_platform_is_modify,
        MAX(
            CASE
                WHEN business_version = 1
                    THEN modify_method
            END
        ) AS mid_platform_modify_method
    FROM checked_raw
    GROUP BY recommendation_date, normalized_data_id
),

/* 目标门店订货日的有效订单头 */
order_header AS (
    SELECT
        TO_CHAR(header.create_time, 'yyyymmdd') AS order_date,
        mapping.store_code,
        mapping.customer_code,
        header.order_code
    FROM udi.ods_supc_gyl_t_hi_order_hh_df header
    JOIN store_customer mapping
      ON header.customer_code = mapping.customer_code
    WHERE header.ds = MAX_PT(
              'udi.ods_supc_gyl_t_hi_order_hh_df'
          )
      AND header.hh = (
          SELECT MAX(hh)
          FROM udi.ods_supc_gyl_t_hi_order_hh_df
          WHERE ds = MAX_PT(
                    'udi.ods_supc_gyl_t_hi_order_hh_df'
                )
      )
      AND TO_CHAR(header.create_time, 'yyyymmdd') IN (
              '${comparison_order_date}',
              '${order_date}'
          )
      AND header.order_status IN ('finish', 'process')
      AND header.order_code IS NOT NULL
),

/* 目标物料的有效订单明细 */
order_item AS (
    SELECT
        order_code,
        sap_product_code AS material_code,
        unit_no,
        unit_name,
        CAST(order_num AS DOUBLE)
            AS order_num,
        CAST(NVL(real_ship_num, 0) AS DOUBLE)
            AS real_ship_num,
        CAST(NVL(receipt_num, 0) AS DOUBLE)
            AS receipt_num
    FROM udi.ods_supc_gyl_t_hi_order_item_hh_df
    WHERE ds = MAX_PT(
              'udi.ods_supc_gyl_t_hi_order_item_hh_df'
          )
      AND hh = (
          SELECT MAX(hh)
          FROM udi.ods_supc_gyl_t_hi_order_item_hh_df
          WHERE ds = MAX_PT(
                    'udi.ods_supc_gyl_t_hi_order_item_hh_df'
                )
      )
      AND sap_product_code = '${material_code}'
      AND item_status IN (
          'ready',
          'delivery',
          'init',
          'receipt'
      )
      AND order_code IS NOT NULL
),

/*
 * 实际订单聚合到算法data_id粒度。
 * 仅汇总订单单位与算法推荐单位一致的数据。
 */
actual_order AS (
    SELECT
        algo.recommendation_date,
        algo.data_id,
        MAX(header.customer_code)
            AS customer_code,
        MAX(
            CASE
                WHEN item.unit_name = algo.recommendunit
                    THEN item.unit_no
            END
        ) AS unit_no,
        algo.recommendunit
            AS unit_name,
        COUNT(
            DISTINCT CASE
                WHEN item.unit_name = algo.recommendunit
                    THEN header.order_code
            END
        ) AS order_count,
        SUM(
            CASE
                WHEN item.unit_name = algo.recommendunit
                    THEN item.order_num
            END
        ) AS actual_order_order_unit,
        SUM(
            CASE
                WHEN item.unit_name = algo.recommendunit
                    THEN item.real_ship_num
            END
        ) AS real_ship_order_unit,
        SUM(
            CASE
                WHEN item.unit_name = algo.recommendunit
                    THEN item.receipt_num
            END
        ) AS receipt_order_unit,
        SUM(
            CASE
                WHEN item.unit_name = algo.recommendunit
                    THEN item.order_num
            END
        ) * algo.spec_proportion
            AS actual_order_base_unit
    FROM algo
    JOIN order_header header
      ON algo.recommendation_date = header.order_date
     AND algo.store_code = header.store_code
    JOIN order_item item
      ON header.order_code = item.order_code
     AND algo.material_code = item.material_code
    GROUP BY
        algo.recommendation_date,
        algo.data_id,
        algo.recommendunit,
        algo.spec_proportion
)

SELECT
    algo.*,
    checked.normalized_data_id
        AS checked_normalized_data_id,
    checked.operation_business_version,
    checked.operation_recommend_order_unit,
    checked.operation_recommend_unit,
    checked.operation_is_modify,
    checked.operation_modify_method,
    CASE
        WHEN checked.operation_recommend_unit = algo.recommendunit
            THEN checked.operation_recommend_order_unit
                 * algo.spec_proportion
    END AS operation_recommend_base_unit,
    checked.mid_platform_business_version,
    checked.mid_platform_recommend_order_unit,
    checked.mid_platform_recommend_unit,
    checked.mid_platform_is_modify,
    checked.mid_platform_modify_method,
    CASE
        WHEN checked.mid_platform_recommend_unit = algo.recommendunit
            THEN checked.mid_platform_recommend_order_unit
                 * algo.spec_proportion
    END AS mid_platform_recommend_base_unit,
    actual.customer_code
        AS actual_order_customer_code,
    actual.unit_no
        AS actual_order_unit_no,
    actual.unit_name
        AS actual_order_unit,
    actual.actual_order_order_unit,
    actual.actual_order_base_unit,
    actual.order_count,
    actual.real_ship_order_unit,
    actual.receipt_order_unit
FROM algo
LEFT JOIN checked_pivot checked
  ON algo.recommendation_date = checked.recommendation_date
 AND algo.data_id = checked.normalized_data_id
LEFT JOIN actual_order actual
  ON algo.recommendation_date = actual.recommendation_date
 AND algo.data_id = actual.data_id
ORDER BY algo.recommendation_date DESC
LIMIT 20;
