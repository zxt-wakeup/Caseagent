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

/* 本次查询涉及的算法数据 ID */
algo_data_id AS (
    SELECT recommendation_date,
           data_id
    FROM algo
    WHERE data_id IS NOT NULL
    GROUP BY recommendation_date,
             data_id
),

/* 门店和客户编码映射 */
store_customer AS (
    SELECT a.store_code,
           o.customer_code
    FROM (
        SELECT store_code
        FROM algo
        WHERE store_code IS NOT NULL
        GROUP BY store_code
    ) a
    JOIN (
        SELECT store_code,
               customer_code
        FROM argo_2.ads_algo_gyl_base_organization_day_df
        WHERE ds = MAX_PT(
            'argo_2.ads_algo_gyl_base_organization_day_df'
        )
          AND store_code IS NOT NULL
          AND customer_code IS NOT NULL
    ) o
      ON a.store_code = o.store_code
    GROUP BY a.store_code,
             o.customer_code
),

/* 先限定核查表分区，再进行关联 */
checked_raw AS (
    SELECT SUBSTR(e.ds, 1, 8) AS recommendation_date,
           CASE
               WHEN e.data_id LIKE '中台_%'
                   THEN REPLACE(e.data_id, '中台_', '')
               ELSE e.data_id
           END AS normalized_data_id,
           h.business_version,
           CAST(e.recommendnum1 AS DOUBLE) AS checked_recommend,
           e.recommendunit,
           e.is_modify,
           e.modify_method
    FROM (
        SELECT ds,
               data_id,
               check_id,
               recommendnum1,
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
    ) e
    JOIN (
        SELECT SUBSTR(ds, 1, 8) AS recommendation_date,
               id,
               business_version
        FROM argo_2.src_ieos_order_recommend_check_df
        WHERE ds IN (
                  '${comparison_order_date}23',
                  '${order_date}23'
              )
          AND id IS NOT NULL
    ) h
      ON SUBSTR(e.ds, 1, 8) = h.recommendation_date
     AND e.check_id = h.id
),

/* 只保留本次算法结果涉及的核查数据 */
checked_filtered AS (
    SELECT c.recommendation_date,
           c.normalized_data_id,
           c.business_version,
           c.checked_recommend,
           c.recommendunit,
           c.is_modify,
           c.modify_method
    FROM checked_raw c
    JOIN algo_data_id a
      ON c.recommendation_date = a.recommendation_date
     AND c.normalized_data_id = a.data_id
),

/* 在连接算法明细前，先将核查数据聚合到一行 */
checked_pivot AS (
    SELECT recommendation_date,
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
    FROM checked_filtered
    GROUP BY recommendation_date,
             normalized_data_id
),

/* 先裁剪订单头表的 ds、hh 分区 */
order_header AS (
    SELECT TO_CHAR(create_time, 'yyyymmdd') AS order_date,
           order_code,
           customer_code
    FROM udi.ods_supc_gyl_t_hi_order_hh_df
    WHERE ds = MAX_PT(
        'udi.ods_supc_gyl_t_hi_order_hh_df'
    )
      AND hh = (
          SELECT MAX(hh)
          FROM udi.ods_supc_gyl_t_hi_order_hh_df
          WHERE ds = MAX_PT(
              'udi.ods_supc_gyl_t_hi_order_hh_df'
          )
      )
      AND TO_CHAR(create_time, 'yyyymmdd') IN (
              '${comparison_order_date}',
              '${order_date}'
          )
      AND order_status IN ('finish', 'process')
      AND order_code IS NOT NULL
      AND customer_code IS NOT NULL
),

/* 先裁剪订单明细表分区、物料和状态 */
order_item AS (
    SELECT order_code,
           sap_product_code AS material_code,
           unit_no,
           unit_name,
           CAST(order_num AS DOUBLE) AS order_num,
           CAST(NVL(real_ship_num, 0) AS DOUBLE) AS real_ship_num,
           CAST(NVL(receipt_num, 0) AS DOUBLE) AS receipt_num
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
      AND item_status IN ('ready', 'delivery', 'init', 'receipt')
      AND order_code IS NOT NULL
),

/* 订单聚合到门店、客户、物料和单位粒度 */
actual_order AS (
    SELECT h.order_date,
           sc.store_code,
           sc.customer_code,
           i.material_code,
           i.unit_no,
           i.unit_name,
           COUNT(DISTINCT h.order_code) AS order_count,
           SUM(i.order_num) AS actual_order_order_unit,
           SUM(i.real_ship_num) AS real_ship_order_unit,
           SUM(i.receipt_num) AS receipt_order_unit
    FROM store_customer sc
    JOIN order_header h
      ON sc.customer_code = h.customer_code
    JOIN order_item i
      ON h.order_code = i.order_code
    GROUP BY h.order_date,
             sc.store_code,
             sc.customer_code,
             i.material_code,
             i.unit_no,
             i.unit_name
)

SELECT
       /* 完整保留算法表的所有字段 */
       a.*,

       /* 核查字段 */
       c.normalized_data_id AS checked_normalized_data_id,

       c.operation_business_version,
       c.operation_recommend_order_unit,
       c.operation_recommend_unit,
       c.operation_is_modify,
       c.operation_modify_method,

       CASE
           WHEN c.operation_recommend_unit = a.recommendunit
               THEN c.operation_recommend_order_unit
                    * a.spec_proportion
       END AS operation_recommend_base_unit,

       c.mid_platform_business_version,
       c.mid_platform_recommend_order_unit,
       c.mid_platform_recommend_unit,
       c.mid_platform_is_modify,
       c.mid_platform_modify_method,

       CASE
           WHEN c.mid_platform_recommend_unit = a.recommendunit
               THEN c.mid_platform_recommend_order_unit
                    * a.spec_proportion
       END AS mid_platform_recommend_base_unit,

       /* 实际订单字段 */
       o.customer_code AS actual_order_customer_code,
       o.unit_no AS actual_order_unit_no,
       o.unit_name AS actual_order_unit,
       o.actual_order_order_unit,

       CASE
           WHEN o.unit_name = a.recommendunit
               THEN o.actual_order_order_unit
                    * a.spec_proportion
       END AS actual_order_base_unit,

       o.order_count,
       o.real_ship_order_unit,
       o.receipt_order_unit
FROM algo a
LEFT JOIN checked_pivot c
  ON a.recommendation_date = c.recommendation_date
 AND a.data_id = c.normalized_data_id
LEFT JOIN actual_order o
  ON a.recommendation_date = o.order_date
 AND a.store_code = o.store_code
 AND a.material_code = o.material_code
ORDER BY a.recommendation_date DESC
LIMIT 20;
