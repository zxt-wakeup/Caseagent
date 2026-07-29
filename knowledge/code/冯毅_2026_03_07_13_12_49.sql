WITH numerator_base AS (
    WITH table2 AS (
        SELECT
            a.id,
            a.material_group_id AS material_replace_code,
            a.material_id,
            b.group_code,
            b.group_name,
            a.sap_unit_name,
            a.sap_unit_code,
            a.material_code,
            a.material_name,
            a.ds
        FROM alg_prd.src_jxc_scm_material_group_relation_df a
        LEFT JOIN (
            SELECT *
            FROM alg_prd.src_jxc_scm_material_group_df
            WHERE ds = MAX_PT('alg_prd.src_jxc_scm_material_group_df')
              AND dr = 'N'
        ) b
            ON a.material_group_id = b.id
        WHERE a.ds = MAX_PT('alg_prd.src_jxc_scm_material_group_relation_df')
          AND a.dr = 'N'
    )
    SELECT
        store_name,
        material_code,
        material_name,
        material_replace_code,
        group_name
    FROM (
        SELECT
            store_name,
            a.material_name,
            parent_category_name,
            a.material_code,
            NVL(a.material_replace_code, a.material_code) AS material_replace_code,
            b.group_name
        FROM argo_2.ads_algo_material_recommend_check_df a
        LEFT JOIN table2 b
            ON a.material_replace_code = b.material_replace_code
        WHERE 
            SUBSTR(a.ds,1,8)>='${start_dt}' and SUBSTR(a.ds,1,8)<='${end_dt}' and SUBSTR(a.ds,9,10)=11
          AND a.store_name IN (
              '北京新四十三店','北京六十一店','深圳十五店','深圳二十六店',
              '深圳十九店','深圳六十二店','深圳三十六店','深圳三十八店','深圳五店'
          )
    ) t
    GROUP BY
        store_name,
        material_code,
        material_name,
        material_replace_code,
        group_name
),

denominator_base AS (
    WITH order_item AS (
        SELECT
            t.order_code,
            t.customer_code,
            t.delivery_date,
            t.create_time,
            t.unit_no,
            t.unit_name,
            t.last_modifier_time,
            t.sap_product_code,
            product_name,
            SUM(t.total_real_ship_num) AS total_real_ship_num_sum
        FROM (
            SELECT
                b.order_code,
                b.customer_code,
                b.delivery_date,
                b.create_time,
                a.unit_no,
                a.unit_name,
                a.last_modifier_time,
                a.sap_product_code,
                a.product_name,
                a.real_ship_num AS total_real_ship_num
            FROM (
                SELECT
                    order_code,
                    sap_product_code,
                    SUM(NVL(real_ship_num, order_num)) AS real_ship_num,
                    unit_no,
                    unit_name,
                    last_modifier_time,
                    product_name
                FROM udi.ods_supc_gyl_t_hi_order_item_hh_df
                WHERE 
                    ds =MAX_PT('udi.ods_supc_gyl_t_hi_order_item_hh_df')
                  AND hh = 12
                  AND item_status <> 'cancel'
                GROUP BY
                    order_code,
                    sap_product_code,
                    unit_no,
                    unit_name,
                    last_modifier_time,
                    product_name
            ) a
            INNER JOIN (
                SELECT
                    order_code,
                    customer_code,
                    delivery_date,
                    create_time
                FROM udi.ods_supc_gyl_t_hi_order_hh_df
                WHERE ds = MAX_PT('udi.ods_supc_gyl_t_hi_order_hh_df')
                  AND hh = 12
                  AND order_status <> 'cancel'
                  AND create_time <= delivery_date
            ) b
                ON a.order_code = b.order_code
        ) t
        GROUP BY
            t.order_code,
            t.customer_code,
            t.delivery_date,
            t.create_time,
            t.unit_no,
            t.unit_name,
            t.last_modifier_time,
            t.sap_product_code,
            product_name
    ),
    store AS (
        SELECT
            store_code,
            store_name,
            pos_store_id,
            sap_store_id,
            customer_code
        FROM argo_2.ads_algo_gyl_base_organization_day_df
        WHERE ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
    ),
    table1 AS (
        SELECT
            store_name,
            material_code,
            product_name,
            COUNT(1) AS num
        FROM (
            SELECT
                a.customer_code,
                a.sap_product_code AS material_code,
                product_name,
                pos_store_id,
                store_name,
                REPLACE(REPLACE(SUBSTR(create_time, 1, 10), '-', ''), ' ', '') AS create_dt
            FROM order_item a
            LEFT JOIN store b
                ON a.customer_code = b.customer_code
            WHERE REPLACE(REPLACE(SUBSTR(create_time,1,10),'-',''),' ','') >20260204
            AND 
                store_name IN (
                  '北京新四十三店','北京六十一店','深圳十五店','深圳二十六店',
                  '深圳十九店','深圳六十二店','深圳三十六店','深圳三十八店','深圳五店'
              )
        ) x
        GROUP BY
            store_name,
            material_code,
            product_name
    ),
    table2 AS (
        SELECT
            a.id,
            a.material_group_id AS material_replace_code,
            a.material_id,
            b.group_code,
            b.group_name,
            a.sap_unit_name,
            a.sap_unit_code,
            a.material_code,
            a.material_name,
            a.ds
        FROM alg_prd.src_jxc_scm_material_group_relation_df a
        LEFT JOIN (
            SELECT *
            FROM alg_prd.src_jxc_scm_material_group_df
            WHERE ds = MAX_PT('alg_prd.src_jxc_scm_material_group_df')
              AND dr = 'N'
        ) b
            ON a.material_group_id = b.id
        WHERE a.ds = MAX_PT('alg_prd.src_jxc_scm_material_group_relation_df')
          AND a.dr = 'N'
    )
    SELECT
        store_name,
        a.material_code,
        NVL(material_replace_code, a.material_code) AS material_replace_code,
        product_name,
        group_name,
        num
    FROM table1 a
    LEFT JOIN table2 b
        ON a.material_code = b.material_code
)

SELECT
    (SELECT COUNT(1) FROM numerator_base) AS 智能开货物料数,
    (SELECT COUNT(1) FROM denominator_base) AS 可开货物料数,
    round(CASE
        WHEN (SELECT COUNT(1) FROM denominator_base) = 0 THEN NULL
        ELSE 1.0 * (SELECT COUNT(1) FROM numerator_base) / (SELECT COUNT(1) FROM denominator_base)
    END,2)  AS 物料覆盖率;