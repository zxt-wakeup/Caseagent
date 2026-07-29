WITH badcase_key AS (
    SELECT DISTINCT
        customer_code,
        pos_store_id,
        material_code,
        NVL(material_group_id, material_code) AS material_group_id_adj
    FROM argo_2_dev.dwd_jxc_store_material_sellout_attribution_preprocess_df
    WHERE ds = '${bizdate}'
)

-- 算法推荐基础数据，统一读取一次
,recommend_order_base AS (
    SELECT  DISTINCT
            SUBSTR(a.ds,1,8) AS ds
            ,a.store_code
            ,a.shop_id
            ,a.material_code
            ,b.material_group_id_adj -- 没有可替换物料，用material_code填充
            ,a.recommendnum
            ,a.forecast
            ,a.forecast_after_tomorrow
            ,NVL(a.leading_time,1) AS leading_time
            ,TO_CHAR(DATEADD(TO_DATE(SUBSTR(a.ds,1,8),'yyyymmdd'), CAST(NVL(a.leading_time,1) AS INT) + 1, 'dd'), 'yyyymmdd') AS sale_start_dt
            ,TO_CHAR(DATEADD(TO_DATE(SUBSTR(a.ds,1,8),'yyyymmdd'), CAST(NVL(a.leading_time,1) AS INT) + CAST(NVL(a.day_diff,1) AS INT), 'dd'), 'yyyymmdd') AS sale_end_dt
            ,a.surplus_available_stock
            ,a.theory_stock
            ,a.trans_inventory_today
            ,a.trans_inventory_all_real
            ,a.open_num_low
            ,a.open_num_high
            ,IF(a.is_distribute = '是', 1, 0) AS is_distribute_flag
            ,IF(a.is_open_gyl = '是', 1, 0) AS open_gyl_flag
            ,IF(a.wastage = '是', 1, 0) AS wastage_material_flag
            ,NVL(a.day_diff, '1') AS day_diff
            ,IF(NVL(a.day_diff, '1') = '1', 1, 0) AS daily_material_flag
            ,a.status AS is_status
            ,1 as is_recommend
            ,a.data_id
            ,a.spec_proportion
	    FROM    argo_2.ads_algo_material_recommend_check_df a  -- 从2025-11-20有数
    INNER JOIN badcase_key b
    ON      a.shop_id = b.pos_store_id
    AND     a.material_code = b.material_code
    WHERE   SUBSTR(a.ds,1,8) >= TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-30,'dd'),'yyyymmdd')
    AND     SUBSTR(a.ds,1,8) <= '${bizdate}'
    AND     SUBSTR(a.ds,9,2) = '11'
    AND     a.is_order_day = '是'
)

--- 最近算法推荐开货
,recommend_order AS (
    SELECT  a.*
    FROM    recommend_order_base a
    INNER JOIN badcase_key bk
    ON      a.shop_id = bk.pos_store_id
    AND     a.material_code = bk.material_code
    WHERE   a.ds >= TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-11,'dd'),'yyyymmdd')
    AND     a.ds <= '${bizdate}'
)

,latest_recommend_order AS (
    SELECT  ds AS recommend_date
            ,store_code
            ,shop_id
            ,material_code
            ,material_group_id_adj
            ,recommendnum
            ,forecast
            ,forecast_after_tomorrow
            ,leading_time
            ,sale_start_dt
            ,sale_end_dt
            ,day_diff
            ,is_recommend
            ,is_status
            ,data_id
            ,spec_proportion
    FROM    (
                SELECT  a.*
                        ,ROW_NUMBER() OVER (
                            PARTITION BY shop_id, material_code
                            ORDER BY ds DESC
                        ) AS rn
                FROM    recommend_order a
                WHERE   sale_start_dt <= '${bizdate}' --- 开货对应本次bp
                AND     sale_end_dt >= '${bizdate}' --- 开货对应本次bp
            ) t
    WHERE   rn = 1
)

-- 6. 运营/中台推荐量
--最近一次推荐对应的运营推荐量
,recommend_yy AS 
    (SELECT  
            b.shop_id
            ,b.material_code
            ,b.material_group_id_adj
            ,SUBSTR(a.ds,1,8) recommend_date
            -- ,CAST(NVL(leading_time,1) AS INT) AS leading_time
            ,SUM(NVL(a.recommend,0) * b.spec_proportion) AS recommend_yy
    FROM    
        (
        SELECT 
            data_id,
            bussiness_type,
            source_code,
            status,
            version,
            IF(check_status = 2,'已核查','未核查') AS check_status,
            recommend,
            recommend_unit,
            deliver_date,
            ds,
            type 
        FROM argo_2.dwd_seal_stock_extract_check_df_transfer   -- 因为筛选了版本，所以这个表里面只有运营11点版本的推荐量
        WHERE SUBSTR(ds,1,8) >= TO_CHAR(TO_DATE(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-7,'dd')),'yyyymmdd')  
        AND ( SUBSTR(ds,9,2) = '17' OR SUBSTR(ds,9,2) = '10')
        AND check_status = '2'
        AND type IN ('experiment02','experiment01','cutorder','vegetable') AND status IN ('0','3')
    ) a 
    LEFT JOIN latest_recommend_order b  
    ON  a.data_id = b.data_id 
    GROUP BY  
            b.shop_id
            ,b.material_code
            ,b.material_group_id_adj
            ,SUBSTR(a.ds,1,8) 
            -- ,leading_time
    )

-- 中台修改后的推荐量
,recommend_by_zt_ori AS 
    (
        SELECT 
            yy.data_id,
            COALESCE(zt.recommend, yy.recommend) AS recommend,
            yy.recommend_unit,
            yy.ds
        FROM(
            SELECT 
                data_id,
                recommendnum1 AS recommend,
                recommendunit AS recommend_unit,
                ds
            FROM argo_2.dwd_seal_stock_check_trans_df   -- 包含中台和运营的推荐
            WHERE SUBSTR(ds,1,8) >= TO_CHAR(TO_DATE(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-7,'dd')),'yyyymmdd') 
                AND SUBSTR(ds,9,2) = '23'
                AND check_status = '2'
                AND status IN ('0','3')
                AND business_version = 2   -- 运营核查数据
        ) yy
        LEFT JOIN (
            SELECT 
                REPLACE(data_id, '中台_', '') AS data_id,
                recommendnum1 AS recommend,
                recommendunit AS recommend_unit,
                ds
            FROM argo_2.dwd_seal_stock_check_trans_df   -- 包含中台和运营的推荐
            WHERE SUBSTR(ds,1,8) >= TO_CHAR(TO_DATE(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-7,'dd')),'yyyymmdd') 
                AND SUBSTR(ds,9,2) = '23'
                AND check_status = '2'
                AND status IN ('0','3')
                AND business_version = 1    -- 中台核查数据
        ) zt
        ON yy.data_id = zt.data_id
)

-- 中台修改后的推荐量
,recommend_zt AS 
    (SELECT  
        b.shop_id
        ,b.material_code
        ,b.material_group_id_adj
        ,SUBSTR(a.ds,1,8) recommend_date
        -- ,CAST(NVL(leading_time,1) AS INT) AS leading_time
        ,SUM(NVL(a.recommend,0) * b.spec_proportion) AS recommend_zt
    FROM recommend_by_zt_ori a
    LEFT JOIN latest_recommend_order b  
    ON a.data_id = b.data_id 
    GROUP BY  
        b.shop_id
        ,b.material_code
        ,b.material_group_id_adj
        ,SUBSTR(a.ds,1,8) 
        -- ,leading_time
    )

,combine_result as (
    SELECT
        adb_time,
        store_code,
        a.pos_store_id,
        customer_code,
        store_name,

        dish_code,
        dish_name,
        is_dish_sale,
        dish_sellout_numerator,
        create_time,
        cancle_time,
        reason_level_1,
        reason_level_2,
        order_issue_flag,

        a.material_code,
        material_name,
        material_group_id,
        material_group_sellout_numerator,
        sellout_dish,
        material_sellout_numerator,
        replace_sellout_numerator,
        leading_time,
        open_goods,
        a.recommend_date,
        sale_start_dt,
        sale_end_dt,
        day_diff,
        order_date,
        est_receive_dt,
        recommendnum,
        forecast_after_tomorrow,
        org_order_qty,
        real_order_qty,
        is_order_cancel,
        received_qty_until_bizdate,
        begin_available_stock,
        begin_available_stock_group,
        sales_amount,
        sales_amount_group,
        bp_sales,
        bp_sales_save,
        bp_sales_group,
        bp_forecast,
        replace_recommendnum,
        replace_recommend_cnt,
        order_unit_code,
        target_inventory,
        calc_beginning_inventory,
        spec_num,
        adjust_num,
        spec_from_log,
        hood_from_log,
        hood_sign,
        recommendunitcode,
        unit_denominator,
        unit_molecule,
        is_status,
        has_sale,
        rn,
        
        b.recommend_yy, -- 运营推荐量
        CAST(NVL(c.recommend_zt, 0) AS DOUBLE) AS recommend_zt -- 中台推荐量

    FROM argo_2_dev.dwd_jxc_store_material_sellout_attribution_preprocess_df a 
    left join recommend_yy b 
    ON      a.pos_store_id = b.shop_id
    AND     a.material_code = b.material_code
    left join recommend_zt c 
    ON      a.pos_store_id = c.shop_id
    AND     a.material_code = c.material_code
    WHERE a.ds = '${bizdate}' 
)

-- INSERT overwrite TABLE argo_2_dev.dwd_jxc_store_material_sellout_attribution_preprocess_df PARTITION(ds='${bizdate}')
SELECT  *
FROM    combine_result
;

