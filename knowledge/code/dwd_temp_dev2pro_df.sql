--@exclude_input=argo_2.dwd_seal_stock_check_trans_df
--@exclude_input=argo_2.dwd_seal_stock_extract_check_df_transfer
--@exclude_input=argo_2_dev.dwd_jxc_store_material_sellout_attribution_preprocess_df
--@exclude_input=argo_2.dwd_material_relate_priority_df
--@exclude_input=udi.src_jxc_pos_pro_dish_list_detail_hi
--@exclude_input=argo_2.ads_algo_material_recommend_check_df
--@exclude_input=argo_2.dwd_jxc_scm_store_material_order_freq_hf
--@exclude_input=cmdm.dim_itm_dish
--@exclude_input=argo_2.dwd_jxc_scm_material_unit_base_df
--@exclude_input=udi.src_supc_gyl_t_hi_return_order_item_hi
--@exclude_input=argo_2.dwd_jxc_store_material_agg_data_base_df
--@exclude_input=argo_2_dev.src_feishu_store_material_borrow_df
--@exclude_input=argo_2.src_scm_material_configuration_item_df
--@exclude_input=argo_2.dwd_jxc_material_grading_df
--@exclude_input=argo_2.src_jxc_scm_material_group_relation_df
--@exclude_input=argo_2_dev.src_feishu_store_material_expire_df
--@exclude_input=argo_2.ads_algo_gyl_base_organization_day_df
--@exclude_input=argo_2_dev.dwd_jxc_store_material_agg_data_base_df
--@exclude_output=argo_2.dwd_jxc_store_material_agg_data_base_df
--odps sql  
--********************************************************************--
--创建时间:2026-06-03 16:08:31
--创建者:张文修-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

-- 添加运营、中台推荐量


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



-- -- 回刷preprocess新字段
-- WITH
-- table0 AS (
--     SELECT  *
--     FROM    argo_2_dev.dwd_jxc_store_material_sellout_attribution_preprocess_df
--     WHERE   ds = '${bizdate}'
-- )

-- ,badcase_key AS (
--     SELECT  DISTINCT
--             pos_store_id
--             ,customer_code
--             ,material_code
--     FROM    table0
-- )

-- --- 最近算法推荐开货
-- ,recommend_order AS (
--     SELECT  DISTINCT
--             SUBSTR(a.ds,1,8) AS ds
--             ,a.store_code
--             ,a.shop_id
--             ,a.material_code
--             ,a.recommendnum
--             ,a.forecast
--             ,a.forecast_after_tomorrow
--             ,NVL(a.leading_time,1) AS leading_time
--             ,TO_CHAR(DATEADD(TO_DATE(SUBSTR(a.ds,1,8),'yyyymmdd'), CAST(NVL(a.leading_time,1) AS INT) + 1, 'dd'), 'yyyymmdd') AS sale_start_dt
--             ,TO_CHAR(DATEADD(TO_DATE(SUBSTR(a.ds,1,8),'yyyymmdd'), CAST(NVL(a.leading_time,1) AS INT) + CAST(NVL(a.day_diff,1) AS INT), 'dd'), 'yyyymmdd') AS sale_end_dt
--             ,a.surplus_available_stock
--             ,a.theory_stock
--             ,a.trans_inventory_today
--             ,a.trans_inventory_all_real
--             ,a.open_num_low
--             ,a.open_num_high
--             ,IF(a.is_distribute = '是', 1, 0) AS is_distribute_flag
--             ,IF(a.is_open_gyl = '是', 1, 0) AS open_gyl_flag
--             ,IF(a.wastage = '是', 1, 0) AS wastage_material_flag
--             ,NVL(a.day_diff, '1') AS day_diff
--             ,IF(NVL(a.day_diff, '1') = '1', 1, 0) AS daily_material_flag
--             ,status AS is_status
--             ,1 AS is_recommend
--     FROM    argo_2.ads_algo_material_recommend_check_df a
--     INNER JOIN badcase_key bk
--     ON      a.shop_id = bk.pos_store_id
--     AND     a.material_code = bk.material_code
--     WHERE   SUBSTR(a.ds,1,8) >= TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-11,'dd'),'yyyymmdd')
--     AND     SUBSTR(a.ds,1,8) <= '${bizdate}'
--     AND     SUBSTR(a.ds,9,2) = 11
--     AND     a.is_order_day = '是'
-- )

-- ,latest_recommend_order AS (
--     SELECT  ds AS recommend_date
--             ,store_code
--             ,shop_id
--             ,material_code
--             ,recommendnum
--             ,forecast
--             ,forecast_after_tomorrow
--             ,leading_time
--             ,sale_start_dt
--             ,sale_end_dt
--             ,day_diff
--             ,is_recommend
--             ,is_status
--     FROM    (
--                 SELECT  a.*
--                         ,ROW_NUMBER() OVER (
--                             PARTITION BY shop_id, material_code
--                             ORDER BY ds DESC
--                         ) AS rn
--                 FROM    recommend_order a
--                 WHERE   sale_start_dt <= '${bizdate}'
--                 AND     sale_end_dt >= '${bizdate}'
--             ) t
--     WHERE   rn = 1
-- )

-- -- 菜品销量
-- ,dish_list_detail_hi AS (
--     SELECT
--         a.shop_id,
--         b.dish_code,
--         SUM(a.quantity) AS total_quantity,
--         MAX(a.order_ds) AS max_order_hs
--     FROM (
--         SELECT
--             shop_id,
--             quantity,
--             TO_CHAR(
--                 FROM_UNIXTIME(CAST(order_time / 1000 AS BIGINT)),
--                 'yyyymmdd'
--             ) AS order_ds,
--             CASE
--                 WHEN dish_type IN (1, 3)
--                     THEN CONCAT(TRIM(dish_standard_id), '-', TRIM(dish_id), '-', TRIM(shop_id))
--                 WHEN dish_type = 4
--                     THEN CONCAT(TRIM(dish_id), '-', TRIM(shop_id))
--                 ELSE ''
--             END AS stand_id
--         FROM udi.src_jxc_pos_pro_dish_list_detail_hi
--         WHERE hs >= CONCAT(
--             TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'), -7, 'dd'),'yyyymmdd'),
--             '08'
--         )
--     ) a
--     INNER JOIN (
--         SELECT
--             mdm_dish_id,
--             dish_code
--         FROM cmdm.dim_itm_dish
--         WHERE ds = MAX_PT('cmdm.dim_itm_dish')
--           AND dish_unicode IS NOT NULL
--     ) b
--     ON a.stand_id = b.mdm_dish_id
--     GROUP BY
--         a.shop_id,
--         b.dish_code
-- )

-- ,dish_has_sale AS (
--     SELECT
--         a.pos_store_id,
--         a.dish_code,
--         MAX(CASE WHEN b.dish_code IS NOT NULL THEN 1 ELSE 0 END) AS has_sale,
--         MAX(b.max_order_hs) AS max_order_hs
--     FROM (
--         SELECT DISTINCT
--             pos_store_id,
--             dish_code
--         FROM table0
--     ) a
--     LEFT JOIN dish_list_detail_hi b
--       ON a.pos_store_id = b.shop_id
--      AND a.dish_code = b.dish_code
--     GROUP BY
--         a.pos_store_id,
--         a.dish_code
-- )

-- -- 优先级
-- ,material_priority AS (
--     SELECT  pos_store_id
--             ,dish_code
--             ,material_code
--             ,MIN(rn) AS rn
--     FROM    argo_2.dwd_material_relate_priority_df
--     WHERE   ds = '${bizdate}'
--     GROUP BY pos_store_id, dish_code, material_code
-- )

-- ,table1 AS (
--     SELECT  * EXCEPT(ds, is_status, has_sale, rn)
--     FROM    table0
-- )

-- ,table2 AS (
--     SELECT  t1.*
--             ,d.is_status
--             ,NVL(l.has_sale, 0) AS has_sale
--             ,CAST(m.rn AS BIGINT) AS rn
--     FROM    table1 t1
--     LEFT JOIN latest_recommend_order d
--     ON      t1.pos_store_id = d.shop_id
--     AND     t1.material_code = d.material_code
--     LEFT JOIN dish_has_sale l
--     ON      t1.pos_store_id = l.pos_store_id
--     AND     t1.dish_code = l.dish_code
--     LEFT JOIN material_priority m
--     ON      t1.pos_store_id = m.pos_store_id
--     AND     t1.dish_code = m.dish_code
--     AND     t1.material_code = m.material_code
-- )

-- -- INSERT OVERWRITE TABLE argo_2_dev.dwd_jxc_store_material_sellout_attribution_preprocess_df PARTITION(ds='${bizdate}')
-- SELECT  * 
-- FROM    table2
-- ;




-- -- 回刷菜品智能开货分子
-- --odps sql
-- -- 回刷 argo_2_dev.dwd_jxc_store_dish_material_sellout_data_base_df
-- -- 仅补充 is_cover、wastage_material_flag 两个字段，不重算其他指标

-- WITH original_base AS (
--     SELECT  customer_code
--             ,pos_store_id
--             ,store_code
--             ,store_name
--             ,dish_name
--             ,dish_code
--             ,dish_unicode
--             ,is_dish_sale
--             ,dish_sellout_cnt
--             ,sellout_dish_name
--             ,sellout_hours
--             ,material_code
--             ,material_name
--             ,surplus_available_stock
--             ,deal_receive_order_nums
--             ,begin_available_stock
--             ,sales_amount
--             ,end_available_stock
--             ,material_sellout
--             ,last_stock_change_time
--             ,material_group_id
--             ,material_group_surplus_available_stock
--             ,material_group_deal_receive_order_nums
--             ,material_group_begin_available_stock
--             ,material_group_sales_amount
--             ,material_group_end_available_stock
--             ,material_group_sellout
--             ,material_group_sellout_cnt
--             ,material_group_material_cnt
--     FROM    argo_2_dev.dwd_jxc_store_dish_material_sellout_data_base_df
--     WHERE   ds = '${bizdate}'
-- )

-- ,shop_material_cover AS (
--     SELECT  DISTINCT
--             pos_store_id
--             ,material_code
--             ,1 AS is_cover
--     FROM    argo_2.dwd_jxc_scm_store_material_order_freq_hf
--     WHERE   ds = CONCAT('${bizdate}', '11')
-- )

-- ,wastage_material AS (
--     SELECT  DISTINCT
--             material_code
--             ,1 AS wastage_material_flag
--     FROM    argo_2.src_scm_material_configuration_item_df
--     WHERE   ds = CONCAT('${bizdate}', '11')
--     AND     dr = 'N'
--     AND     config_type = 'LABEL'
--     AND     config_value = 'WASTAGE'
-- )

-- ,result_table AS (
--     SELECT  ob.customer_code
--             ,ob.pos_store_id
--             ,ob.store_code
--             ,ob.store_name
--             ,ob.dish_name
--             ,ob.dish_code
--             ,ob.dish_unicode
--             ,ob.is_dish_sale
--             ,ob.dish_sellout_cnt
--             ,ob.sellout_dish_name
--             ,ob.sellout_hours
--             ,ob.material_code
--             ,ob.material_name
--             ,ob.surplus_available_stock
--             ,ob.deal_receive_order_nums
--             ,ob.begin_available_stock
--             ,ob.sales_amount
--             ,ob.end_available_stock
--             ,ob.material_sellout
--             ,ob.last_stock_change_time
--             ,ob.material_group_id
--             ,ob.material_group_surplus_available_stock
--             ,ob.material_group_deal_receive_order_nums
--             ,ob.material_group_begin_available_stock
--             ,ob.material_group_sales_amount
--             ,ob.material_group_end_available_stock
--             ,ob.material_group_sellout
--             ,ob.material_group_sellout_cnt
--             ,ob.material_group_material_cnt
--             ,NVL(smc.is_cover, 0) AS is_cover
--             ,NVL(wm.wastage_material_flag, 0) AS wastage_material_flag
--     FROM    original_base ob
--     LEFT JOIN shop_material_cover smc
--     ON      ob.pos_store_id = smc.pos_store_id
--     AND     ob.material_code = smc.material_code
--     LEFT JOIN wastage_material wm
--     ON      ob.material_code = wm.material_code
-- )



-- ,result_table_dedup AS (
--     SELECT  customer_code
--             ,pos_store_id
--             ,store_code
--             ,store_name
--             ,dish_name
--             ,dish_code
--             ,dish_unicode
--             ,is_dish_sale
--             ,dish_sellout_cnt
--             ,sellout_dish_name
--             ,sellout_hours
--             ,material_code
--             ,material_name
--             ,surplus_available_stock
--             ,deal_receive_order_nums
--             ,begin_available_stock
--             ,sales_amount
--             ,end_available_stock
--             ,material_sellout
--             ,last_stock_change_time
--             ,material_group_id
--             ,material_group_surplus_available_stock
--             ,material_group_deal_receive_order_nums
--             ,material_group_begin_available_stock
--             ,material_group_sales_amount
--             ,material_group_end_available_stock
--             ,material_group_sellout
--             ,material_group_sellout_cnt
--             ,material_group_material_cnt
--             ,is_cover
--             ,wastage_material_flag
--     FROM    (
--                 SELECT  a.*
--                         ,ROW_NUMBER() OVER (
--                             PARTITION BY pos_store_id
--                                          ,dish_unicode
--                                          ,material_code
--                             ORDER BY NVL(is_dish_sale, 0) DESC
--                                     ,NVL(dish_sellout_cnt, 0) DESC
--                                     ,NVL(material_sellout, 0) DESC
--                                     ,last_stock_change_time DESC
--                                     ,dish_code
--                         ) AS rn
--                 FROM    result_table a
--             ) t
--     WHERE   rn = 1
-- )

-- INSERT OVERWRITE TABLE argo_2_dev.dwd_jxc_store_dish_material_sellout_data_base_df PARTITION(ds='${bizdate}')
-- SELECT  customer_code
--         ,pos_store_id
--         ,store_code
--         ,store_name
--         ,dish_name
--         ,dish_code
--         ,dish_unicode
--         ,is_dish_sale
--         ,dish_sellout_cnt
--         ,sellout_dish_name
--         ,sellout_hours
--         ,material_code
--         ,material_name
--         ,surplus_available_stock
--         ,deal_receive_order_nums
--         ,begin_available_stock
--         ,sales_amount
--         ,end_available_stock
--         ,material_sellout
--         ,last_stock_change_time
--         ,material_group_id
--         ,material_group_surplus_available_stock
--         ,material_group_deal_receive_order_nums
--         ,material_group_begin_available_stock
--         ,material_group_sales_amount
--         ,material_group_end_available_stock
--         ,material_group_sellout
--         ,material_group_sellout_cnt
--         ,material_group_material_cnt
--         ,is_cover
--         ,wastage_material_flag
-- FROM    result_table_dedup
-- ;


-- -- 回刷门店在售菜品分母分子
-- with 
-- st AS (    
--     SELECT a.ds,a.store_name,a.dish_code,MAX(a.dish_name) AS dish_name
--         ,MAX(a.dish_type_parent_name) AS dish_type_parent_name
--         ,MAX(a.dish_type_children_name) AS dish_type_children_name
--     FROM cmdm.dim_itm_dish AS a
--     WHERE ds ='${bizdate}'
--     AND is_sale = 'Y'
--     AND is_delete = 'N'
--     GROUP BY a.ds,a.store_name,a.dish_code
-- )

-- ,sellout_denominator as (
--     SELECT a.store_name,COUNT(DISTINCT a.dish_code) AS dish_cnt
--     FROM st AS a
--     group by store_name
-- )

-- -- select * from sellout_denominator
-- -- where store_name like '%东莞一店%'

-- ,store_org as (
--     SELECT
--     prov_name,
--     city_name,
--     pos_store_id,
--     customer_code,
--     store_code,
--     store_name,
--     mid_store_flag,
--     store_status_name,
--     pay_quantity,
--     pay_money,
--     gross_profit_money,
--     task_sale_money,
--     borrow_money,
--     borrow_cnt,
--     expire_money,
--     return_money,
--     begin_available_stock,
--     begin_available_stock_money,
--     sales_amount,
--     sales_money,
--     dish_sellout_numerator,
--     dish_sellout_denominator,
--     dish_sellout_rate,
--     material_group_sellout_numerator,
--     material_group_sellout_denominator,
--     material_sellout_rate,
--     turnover,
--     turnover_money,
--     return_rate,
--     task_sale_rate,
--     cover_numerator,
--     cover_denominator,
--     cover_rate,
--     acceptance_numerator,
--     acceptance_denominator,
--     acceptance_rate,
--     automation_numerator,
--     automation_denominator,
--     automation_rate,
--     forecast_denominator,
--     t1_forecast_numerator,
--     t1_forecast_acc,
--     t2_forecast_numerator,
--     t2_forecast_acc,
--     inventory_deviation_numerator,
--     inventory_deviation_denominator,
--     inventory_acc_rate,
--     low_zql_numerator,
--     low_zql_denominator,
--     low_zql_rate,
--     plan_delivery_qty,
--     actual_delivery_qty,
--     delivery_fulfillment_rate,
--     biz_date,
--     expire_amount
--     FROM argo_2.dwd_jxc_store_data_base_df
--     WHERE ds = '${bizdate}' 
-- )


-- ,store_adj as (
--     SELECT
--     prov_name,
--     city_name,
--     pos_store_id,
--     customer_code,
--     store_code,
--     a.store_name,
--     mid_store_flag,
--     store_status_name,
--     pay_quantity,
--     pay_money,
--     gross_profit_money,
--     task_sale_money,
--     borrow_money,
--     borrow_cnt,
--     expire_money,
--     return_money,
--     begin_available_stock,
--     begin_available_stock_money,
--     sales_amount,
--     sales_money,
--     dish_sellout_numerator,
--     nvl(b.dish_cnt, a.dish_sellout_denominator) as dish_sellout_denominator,
--     dish_sellout_rate,
--     material_group_sellout_numerator,
--     material_group_sellout_denominator,
--     material_sellout_rate,
--     turnover,
--     turnover_money,
--     return_rate,
--     task_sale_rate,
--     cover_numerator,
--     cover_denominator,
--     cover_rate,
--     acceptance_numerator,
--     acceptance_denominator,
--     acceptance_rate,
--     automation_numerator,
--     automation_denominator,
--     automation_rate,
--     forecast_denominator,
--     t1_forecast_numerator,
--     t1_forecast_acc,
--     t2_forecast_numerator,
--     t2_forecast_acc,
--     inventory_deviation_numerator,
--     inventory_deviation_denominator,
--     inventory_acc_rate,
--     low_zql_numerator,
--     low_zql_denominator,
--     low_zql_rate,
--     plan_delivery_qty,
--     actual_delivery_qty,
--     delivery_fulfillment_rate,
--     biz_date,
--     expire_amount
--     FROM store_org a 
--     left join sellout_denominator b 
--     on a.store_name = b.store_name
-- )

-- INSERT OVERWRITE TABLE argo_2.dwd_jxc_store_data_base_df PARTITION(ds='${bizdate}')
-- select * from store_adj;


-- select * from argo_2.dwd_jxc_store_data_base_df where ds='${bizdate}'
-- and store_name like '%东莞一店%'

-- -- ##################################
-- -- 回刷门店自动化率数据
-- with store_data_org as (
--     SELECT
--     prov_name,
--     city_name,
--     pos_store_id,
--     customer_code,
--     store_code,
--     store_name,
--     mid_store_flag,
--     store_status_name,
--     pay_quantity,
--     pay_money,
--     gross_profit_money,
--     task_sale_money,
--     borrow_money,
--     borrow_cnt,
--     expire_money,
--     return_money,
--     begin_available_stock,
--     begin_available_stock_money,
--     sales_amount,
--     sales_money,
--     dish_sellout_numerator,
--     dish_sellout_denominator,
--     dish_sellout_rate,
--     material_group_sellout_numerator,
--     material_group_sellout_denominator,
--     material_sellout_rate,
--     turnover,
--     turnover_money,
--     return_rate,
--     task_sale_rate,
--     cover_numerator,
--     cover_denominator,
--     cover_rate,
--     acceptance_numerator,
--     acceptance_denominator,
--     acceptance_rate,
--     -- automation_numerator,
--     -- automation_denominator,
--     -- automation_rate,
--     forecast_denominator,
--     t1_forecast_numerator,
--     t1_forecast_acc,
--     t2_forecast_numerator,
--     t2_forecast_acc,
--     inventory_deviation_numerator,
--     inventory_deviation_denominator,
--     inventory_acc_rate,
--     low_zql_numerator,
--     low_zql_denominator,
--     low_zql_rate,
--     plan_delivery_qty,
--     actual_delivery_qty,
--     delivery_fulfillment_rate,
--     biz_date,
--     expire_amount
--     FROM argo_2.dwd_jxc_store_data_base_df
--     WHERE ds = '${bizdate}' 
-- )


-- ,store_data_adj as (
--     SELECT
--         prov_name,
--         city_name,
--         pos_store_id,
--         customer_code,
--         store_code,
--         store_name,
--         mid_store_flag,
--         store_status_name,
--         pay_quantity,
--         pay_money,
--         gross_profit_money,
--         task_sale_money,
--         borrow_money,
--         borrow_cnt,
--         expire_money,
--         return_money,
--         begin_available_stock,
--         begin_available_stock_money,
--         sales_amount,
--         sales_money,
--         dish_sellout_numerator,
--         dish_sellout_denominator,
--         dish_sellout_rate,
--         material_group_sellout_numerator,
--         material_group_sellout_denominator,
--         material_sellout_rate,
--         turnover,
--         turnover_money,
--         return_rate,
--         task_sale_rate,
--         cover_numerator,
--         cover_denominator,
--         cover_rate,
--         acceptance_numerator,
--         acceptance_denominator,
--         acceptance_rate
--         ,acceptance_numerator as automation_numerator
--         ,cover_denominator as automation_denominator
--         ,CASE WHEN NVL(cover_denominator,0) = 0 THEN 0
--             ELSE NVL(acceptance_numerator,0) / cover_denominator
--             END AS automation_rate  -- 自动化率   
--         ,forecast_denominator,
--         t1_forecast_numerator,
--         t1_forecast_acc,
--         t2_forecast_numerator,
--         t2_forecast_acc,
--         inventory_deviation_numerator,
--         inventory_deviation_denominator,
--         inventory_acc_rate,
--         low_zql_numerator,
--         low_zql_denominator,
--         low_zql_rate,
--         plan_delivery_qty,
--         actual_delivery_qty,
--         delivery_fulfillment_rate,
--         biz_date,
--         expire_amount
--     FROM store_data_org
-- )

-- INSERT OVERWRITE TABLE argo_2.dwd_jxc_store_data_base_df PARTITION(ds='${bizdate}')
-- select * from store_data_adj;

-- select * from argo_2.dwd_jxc_store_data_base_df
-- where ds = '${bizdate}' 

-- -- #################
-- -- 回刷退货数据
-- WITH 
-- material_group_base AS (
--     SELECT DISTINCT
--         material_code,
--         -- material_name,
--         material_group_id
--     FROM argo_2.src_jxc_scm_material_group_relation_df
--     WHERE ds = CONCAT('${bizdate}', '11')
--     AND dr = 'N'
-- )

-- ,material_grading as  (
--     SELECT  distinct material_code
--             ,material_name
--             ,category_name
--             ,parent_category_name
--             ,storage_mode_label
--     FROM    argo_2.dwd_jxc_material_grading_df
--     WHERE   ds = '${bizdate}'
-- ) 

-- ,wastage_base as (
--     SELECT  DISTINCT
--             material_code
--             ,1 AS wastage_material_flag
--     FROM    argo_2.src_scm_material_configuration_item_df
--     WHERE ds = CONCAT('${bizdate}', '11')
--     AND     dr = 'N'
--     AND     config_type = 'LABEL'
--     AND     config_value = 'WASTAGE'
-- )

-- ,return_raw AS (
--     SELECT
--         id,
--         product_name,
--         return_status,
--         apply_code,
--         return_num,
--         customer_code,
--         create_time,
--         last_modifier_time,
--         unit_name,
--         sap_product_code,
--         unit_code,
--         price,
--         hs
--     FROM udi.src_supc_gyl_t_hi_return_order_item_hi
--     WHERE hs >= CONCAT('${bizdate}', '08')
--       AND hs <= CONCAT('${today}', '08')
-- )

-- ,return_dedup AS (
--     SELECT
--         id,
--         return_status,
--         apply_code,
--         return_num,
--         customer_code,
--         create_time,
--         last_modifier_time,
--         unit_name,
--         sap_product_code,
--         unit_code,
--         price,
--         hs
--     FROM (
--         SELECT *,
--             ROW_NUMBER() OVER (PARTITION BY id, apply_code, customer_code, sap_product_code
--                 ORDER BY hs DESC,last_modifier_time DESC) AS rn
--         FROM return_raw
--     ) t
--     WHERE rn = 1
-- )


-- ,unit_base AS (
--     SELECT distinct material_code
--         , material_unit_code
--         , material_base_unit_code
--         , material_base_unit_name
--         , unit_molecule
--         , unit_denominator 
--     FROM argo_2.dwd_jxc_scm_material_unit_base_df
--     WHERE ds = '${bizdate}'
-- )

-- ,store_material_return_raw as (
--     select  rd.return_num,
--             nvl(rd.return_num,0) * nvl(ub.unit_molecule,1)/nvl(ub.unit_denominator,1) as return_num_base_unit,
--             customer_code,
--             unit_name,
--             sap_product_code,
--             unit_code,
--             price,
--             return_status
--     from return_dedup rd 
--     left join unit_base ub 
--     on rd.sap_product_code = ub.material_code
--     AND rd.unit_code = ub.material_unit_code
-- )


-- ,store_material_return_sum as (
--     select 
--         customer_code
--         , sap_product_code
--         ,sum(nvl(return_num,0)) as return_num
--         ,sum(nvl(return_num_base_unit,0)) as return_num_base_unit
--         ,avg(price) as return_price
--         ,sum(nvl(return_num*price,0)) as return_money
--     from store_material_return_raw
--     where return_status <> 'cancel'
--     group by customer_code, sap_product_code
-- )

-- ,store_material_return_base as (
--     select 
--         customer_code
--         ,sap_product_code
--         ,mgb.material_group_id 
--         ,mg.parent_category_name
--         ,mg.storage_mode_label
--         ,nvl(wb.wastage_material_flag,0) as wastage_material_flag
--         ,return_num
--         ,return_num_base_unit
--         ,return_price
--         ,return_money
--     from store_material_return_sum smrs 
--     left join material_group_base mgb 
--         on smrs.sap_product_code = mgb.material_code
--     left join material_grading mg 
--         on smrs.sap_product_code = mg.material_code
--     left join wastage_base wb 
--         on smrs.sap_product_code = wb.material_code
-- )

-- ,store_return as (
--     select 
--         customer_code
--         ,parent_category_name
--         ,storage_mode_label
--         ,wastage_material_flag
--         ,round(sum(nvl(return_num_base_unit,0)),4) as return_amount
--         ,round(sum(nvl(return_money,0)),4) as return_money
--     from store_material_return_base smrb
--     group by customer_code
--             , parent_category_name
--             , storage_mode_label
--             , wastage_material_flag
-- )

-- --- 融合
-- ,res_ori as (
--     select * 
--     FROM argo_2.dwd_jxc_store_material_agg_data_base_df
--     WHERE   ds='${bizdate}'
-- )

-- ,res_adj as (
--     SELECT      
--         ro.customer_code,
--         ro.pos_store_id AS pos_store_id,
--         store_code,
--         store_name,
--         prov_name,
--         city_name,
--         area,
--         mid_store_flag,
--         ro.parent_category_name AS parent_category_name,
--         ro.storage_mode_label AS storage_mode_label,
--         ro.wastage_material_flag AS wastage_material_flag,
--         material_cnt,
--         sales_amount,
--         sales_money,
--         begin_available_stock,
--         begin_available_stock_money,
--         receive_amount,
--         receive_money,
--         CAST(nvl(sr.return_amount,0) AS DOUBLE) as return_amount,
--         CAST(nvl(sr.return_money,0) AS DOUBLE) as return_money,
--         expire_amount,
--         expire_money,
--         borrow_amount,
--         borrow_money,
--         sellout_numerator,
--         sellout_denominator,
--         sellout_rate,
--         turnover,
--         actual_delivery_qty,
--         plan_delivery_qty,
--         cover_numerator,
--         cover_denominator,
--         cover_rate,
--         algo_acceptance_numerator,
--         algo_acceptance_denominator,
--         algo_acceptance_rate,
--         automation_numerator,
--         automation_denominator,
--         automation_rate,
--         forecast_t1,
--         t1_forecast_bias,
--         forecast_t2,
--         t2_forecast_bias,
--         order_date_recommend_base_unit,
--         order_date_recommend_unit,
--         order_date_real_order_base_unit,
--         order_date_real_order_unit,
--         biz_date 
--     FROM res_ori ro
--     left join store_return sr  
--     on      ro.customer_code = sr.customer_code
--     and     ro.parent_category_name = sr.parent_category_name
--     and     ro.storage_mode_label = sr.storage_mode_label
--     and     ro.wastage_material_flag = sr.wastage_material_flag
-- )


-- INSERT overwrite TABLE argo_2.dwd_jxc_store_material_agg_data_base_df partition(ds='${bizdate}')  
-- SELECT
--     customer_code,
--     pos_store_id,
--     store_code,
--     store_name,
--     prov_name,
--     city_name,
--     area,
--     mid_store_flag,
--     parent_category_name,
--     storage_mode_label,
--     wastage_material_flag,
--     material_cnt,
--     sales_amount,
--     sales_money,
--     begin_available_stock,
--     begin_available_stock_money,
--     receive_amount,
--     receive_money,
--     return_amount,
--     return_money,
--     expire_amount,
--     expire_money,
--     borrow_amount,
--     borrow_money,
--     sellout_numerator,
--     sellout_denominator,
--     sellout_rate,
--     turnover,
--     actual_delivery_qty,
--     plan_delivery_qty,
--     cover_numerator,
--     cover_denominator,
--     cover_rate,
--     algo_acceptance_numerator,
--     algo_acceptance_denominator,
--     algo_acceptance_rate,
--     automation_numerator,
--     automation_denominator,
--     automation_rate,
--     forecast_t1,
--     t1_forecast_bias,
--     forecast_t2,
--     t2_forecast_bias,
--     order_date_recommend_base_unit,
--     order_date_recommend_unit,
--     order_date_real_order_base_unit,
--     order_date_real_order_unit,
--     biz_date
--  FROM res_adj 
--  ;


-- select biz_date, sum(sellout_numerator)/sum(sellout_denominator) as rate, sum(return_money) as mon, count(*) as cnt 
-- from argo_2.dwd_jxc_store_material_agg_data_base_df
-- where ds >= '${bizdate}'
-- group by biz_date
-- order by biz_date

-- select * from argo_2.dwd_jxc_store_material_agg_data_base_df
-- where ds >= '${bizdate}'
-- and return_money>0 

-- ,store_return_not_in_res_ori AS (
--     SELECT
--         sr.customer_code,
--         sr.parent_category_name,
--         sr.storage_mode_label,
--         sr.wastage_material_flag,
--         sr.return_amount,
--         sr.return_money,
--         ro.store_name
--     FROM store_return sr
--     LEFT JOIN res_ori ro
--         ON sr.customer_code = ro.customer_code
--        AND sr.parent_category_name = ro.parent_category_name
--        AND sr.storage_mode_label = ro.storage_mode_label
--        AND sr.wastage_material_flag = ro.wastage_material_flag
--     WHERE ro.store_name IS NULL
-- )

-- select * from store_return_not_in_res_ori



-- select 'res_adj' as tb, count(distinct customer_code) as store, sum(return_amount) as num, sum(return_money) as return_mon from res_adj
-- where return_amount>0
-- union all 
-- select 'store_return' as tb, count(distinct customer_code) as store, sum(return_amount) as num, sum(return_money) as return_mon from store_return
-- where return_amount>0
-- union all 
-- select 'return_dedup' as tb, count(distinct customer_code) as store, sum(return_num) as num, 0 as return_mon from return_dedup


-- ################################ 
-- 回补过期、借货金额数量

-- WITH 
-- store_org_raw AS (
--     SELECT DISTINCT
--         -- customer_code,
--         pos_store_id,
--         -- store_code,
--         store_name
--         -- prov_name,
--         -- city_name
--     FROM argo_2.ads_algo_gyl_base_organization_day_df
--     -- WHERE ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
--     WHERE ds = CONCAT('${bizdate}', '11')
--       AND customer_code IS NOT NULL
--       AND pos_store_id IS NOT NULL
--       AND store_code IS NOT NULL
-- )


-- ,material_group_base AS (
--     SELECT DISTINCT
--         material_code,
--         -- material_name,
--         material_group_id
--     FROM argo_2.src_jxc_scm_material_group_relation_df
--     WHERE ds = CONCAT('${bizdate}', '11')
--     AND dr = 'N'
-- )

-- ,material_grading as  (
--     SELECT  distinct material_code
--             ,material_name
--             ,category_name
--             ,parent_category_name
--             ,storage_mode_label
--     FROM    argo_2.dwd_jxc_material_grading_df
--     WHERE   ds = '${bizdate}'
-- ) 

-- ,wastage_base as (
--     SELECT  DISTINCT
--             material_code
--             ,1 AS wastage_material_flag
--     FROM    argo_2.src_scm_material_configuration_item_df
--     WHERE ds = CONCAT('${bizdate}', '11')
--     AND     dr = 'N'
--     AND     config_type = 'LABEL'
--     AND     config_value = 'WASTAGE'
-- )

-- ---- 过期
-- ,overdue_loss_raw as (
--     select * FROM argo_2_dev.src_feishu_store_material_expire_df ol
--     WHERE ol.ds = MAX_PT('argo_2_dev.src_feishu_store_material_expire_df')
--         AND ol.problem_type = '过期'
--         AND REPLACE(SUBSTR(ol.create_time, 1, 10), '-', '') = '${bizdate}'
--         AND ol.material_code IS NOT NULL  
-- )

-- ,overdue_loss AS (
--     SELECT  sor.pos_store_id
--             , ol.material_code
--             , mgb.material_group_id
--             , ol.material_qty
--             , ol.expire_material_amount
--             , mb.parent_category_name
--             , mb.storage_mode_label
--             , nvl(wb.wastage_material_flag, 0) as wastage_material_flag
--     FROM overdue_loss_raw ol
--     LEFT JOIN store_org_raw sor
--     ON sor.store_name = ol.store_name
--     LEFT JOIN material_group_base mgb 
--     ON mgb.material_code = ol.material_code
--     LEFT JOIN material_grading mb 
--     on mb.material_code =  ol.material_code
--     LEFT JOIN wastage_base wb 
--     on wb.material_code = ol.material_code
-- )

-- ,overdue_loss_group AS (
--     SELECT  pos_store_id
--             , sum(nvl(material_qty,0)) as expire_qty
--             , sum(nvl(expire_material_amount,0)) as expire_mon
--             , parent_category_name
--             , storage_mode_label
--             , wastage_material_flag
--     FROM    overdue_loss ol
--     GROUP BY pos_store_id
--             ,parent_category_name
--             ,storage_mode_label
--             ,wastage_material_flag
-- )

-- --- 借货
-- ,borrow_inventory_raw as (
--     select * FROM argo_2_dev.src_feishu_store_material_borrow_df br
--     WHERE br.ds = MAX_PT('argo_2_dev.src_feishu_store_material_borrow_df')
--         AND br.problem_type = '借货'
--         AND REPLACE(SUBSTR(br.create_time, 1, 10), '-', '') = '${bizdate}'
--         AND br.material_code IS NOT NULL  
-- )

-- ,borrow_inventory AS (
--     SELECT  sor.pos_store_id
--             , ol.material_code
--             , mgb.material_group_id
--             , ol.borrow_material_amount
--             , ol.borrow_amount 
--             , mb.parent_category_name
--             , mb.storage_mode_label
--             , nvl(wb.wastage_material_flag, 0) as wastage_material_flag
--     FROM borrow_inventory_raw ol
--     LEFT JOIN store_org_raw sor
--     ON sor.store_name = ol.store_name
--     LEFT JOIN material_group_base mgb 
--     ON mgb.material_code = ol.material_code
--     LEFT JOIN material_grading mb 
--     on mb.material_code =  ol.material_code
--     LEFT JOIN wastage_base wb 
--     on wb.material_code = ol.material_code
-- )


-- ,borrow_inventory_group AS (
--     SELECT  pos_store_id
--             , sum(nvl(borrow_amount,0)) as borrow_qty
--             , sum(nvl(borrow_material_amount,0)) as borrow_mon
--             , parent_category_name
--             , storage_mode_label
--             , wastage_material_flag
--     FROM    borrow_inventory ol
--     GROUP BY pos_store_id
--             ,parent_category_name
--             ,storage_mode_label
--             ,wastage_material_flag
-- )

-- --- 融合
-- ,res_ori as (
--     select * 
--     FROM argo_2.dwd_jxc_store_material_agg_data_base_df
--     WHERE   ds='${bizdate}'
-- )

-- ,res_adj as (
--     SELECT      
--         customer_code,
--         ro.pos_store_id AS pos_store_id,
--         store_code,
--         store_name,
--         prov_name,
--         city_name,
--         area,
--         mid_store_flag,
--         ro.parent_category_name AS parent_category_name,
--         ro.storage_mode_label AS storage_mode_label,
--         ro.wastage_material_flag AS wastage_material_flag,
--         material_cnt,
--         sales_amount,
--         sales_money,
--         begin_available_stock,
--         begin_available_stock_money,
--         receive_amount,
--         receive_money,
--         return_amount,
--         return_money,
--         nvl(olg.expire_qty,0) as expire_amount,
--         nvl(olg.expire_mon,0) as expire_money,
--         nvl(big.borrow_qty,0) as borrow_amount,
--         nvl(big.borrow_mon,0) as borrow_money,
--         sellout_numerator,
--         sellout_denominator,
--         sellout_rate,
--         turnover,
--         actual_delivery_qty,
--         plan_delivery_qty,
--         cover_numerator,
--         cover_denominator,
--         cover_rate,
--         algo_acceptance_numerator,
--         algo_acceptance_denominator,
--         algo_acceptance_rate,
--         automation_numerator,
--         automation_denominator,
--         automation_rate,
--         forecast_t1,
--         t1_forecast_bias,
--         forecast_t2,
--         t2_forecast_bias,
--         order_date_recommend_base_unit,
--         order_date_recommend_unit,
--         order_date_real_order_base_unit,
--         order_date_real_order_unit,
--         biz_date 
--     FROM res_ori ro
--     left join overdue_loss_group olg 
--     on      ro.pos_store_id = olg.pos_store_id
--     and     ro.parent_category_name = olg.parent_category_name
--     and     ro.storage_mode_label = olg.storage_mode_label
--     and     ro.wastage_material_flag = olg.wastage_material_flag
--     left join borrow_inventory_group big 
--     on      ro.pos_store_id = big.pos_store_id
--     and     ro.parent_category_name = big.parent_category_name
--     and     ro.storage_mode_label = big.storage_mode_label
--     and     ro.wastage_material_flag = big.wastage_material_flag
-- )


-- -- INSERT overwrite TABLE argo_2.dwd_jxc_store_material_agg_data_base_df partition(ds='${bizdate}')  
-- SELECT
--     customer_code,
--     pos_store_id,
--     store_code,
--     store_name,
--     prov_name,
--     city_name,
--     area,
--     mid_store_flag,
--     parent_category_name,
--     storage_mode_label,
--     wastage_material_flag,
--     material_cnt,
--     sales_amount,
--     sales_money,
--     begin_available_stock,
--     begin_available_stock_money,
--     receive_amount,
--     receive_money,
--     return_amount,
--     return_money,
--     expire_amount,
--     expire_money,
--     borrow_amount,
--     borrow_money,
--     sellout_numerator,
--     sellout_denominator,
--     sellout_rate,
--     turnover,
--     actual_delivery_qty,
--     plan_delivery_qty,
--     cover_numerator,
--     cover_denominator,
--     cover_rate,
--     algo_acceptance_numerator,
--     algo_acceptance_denominator,
--     algo_acceptance_rate,
--     automation_numerator,
--     automation_denominator,
--     automation_rate,
--     forecast_t1,
--     t1_forecast_bias,
--     forecast_t2,
--     t2_forecast_bias,
--     order_date_recommend_base_unit,
--     order_date_recommend_unit,
--     order_date_real_order_base_unit,
--     order_date_real_order_unit,
--     biz_date
--  FROM res_adj 
--  ;
