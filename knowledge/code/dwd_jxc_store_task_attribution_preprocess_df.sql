--@exclude_input=alg_prd.ads_material_recommend_num_di
--@exclude_input=argo_2.dwd_material_recommend_num_di
--@exclude_input=argo_2.dwd_material_relate_priority_df
--@exclude_input=argo_2.dwd_jxc_scm_store_material_order_freq_hf
--@exclude_input=argo_2.dwd_seal_stock_check_trans_df
--@exclude_input=argo_2.dwd_seal_stock_extract_check_df_transfer
--@exclude_input=cmdm.dim_itm_dish
--@exclude_input=argo_2.ads_material_recommend_num_di
--@exclude_input=udi.src_jxc_pos_pro_dish_list_detail_hi
--@exclude_input=argo_2.ads_check_strategy_log_di
--@exclude_input=argo_2_dev.dwd_jxc_store_dish_material_sellout_data_base_df
--@exclude_input=udi.ods_chain_scm_material_change_record_df
--@exclude_input=argo_2.dwd_jxc_scm_material_unit_base_df
--@exclude_input=udi.ods_chain_scm_receive_bill_detail_used_inventory_hf
--@exclude_input=udi.ods_supc_gyl_t_hi_order_item_hh_df
--@exclude_input=udi.ods_supc_gyl_t_hi_order_hh_df
--@exclude_input=argo_2.dwd_jxc_store_material_base_df
--@exclude_input=argo_2.ads_algo_material_recommend_check_df
--@exclude_input=argo_2.src_jxc_scm_material_group_relation_df
--@exclude_input=argo_2.dwd_jxc_material_grading_df
--@exclude_input=udi.src_chain_mara_df
--@exclude_input=argo_2.dwd_dish_status_df
--@exclude_input=argo_2.ads_algo_gyl_base_organization_day_df
--odps sql 
--********************************************************************--
--创建时间:2026-07-08 20:52:47
--创建者:张文修-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

set odps.sql.type.system.odps2 = true;


SET odps.sql.mapper.split.size=64;
set odps.stage.reducer.num=999;
set odps.service.mode=off;

set odps.stage.mapper.mem=4096;
set odps.stage.reducer.mem=4096;
set odps.stage.joiner.mem=4096;

SET odps.sql.performance.tuning=true;
SET odps.sql.adaptive.join.enabled=true;
SET odps.sql.skew.join=true;
SET odps.sql.reshuffle.dynamicpt=true;
SET odps.sql.skew.join.optimization=true;


-- DROP TABLE argo_2_dev.dwd_jxc_store_task_attribution_preprocess_df;
-- CREATE TABLE IF NOT EXISTS argo_2_dev.dwd_jxc_store_task_attribution_preprocess_df (
--     busi_date STRING COMMENT '动促业务日期',
--     store_code STRING COMMENT '门店编码',
--     pos_store_id STRING COMMENT 'POS门店ID',
--     customer_code STRING COMMENT '客户编码',
--     store_name STRING COMMENT '门店名称',
--     task_name STRING COMMENT '动促任务名称',
--     task_receive_time STRING COMMENT '动促任务领取时间',
--     dish_id STRING COMMENT '菜品ID',
--     dish_code STRING COMMENT '菜品编码',
--     dish_unicode STRING COMMENT '菜品规格编码',
--     dish_name STRING COMMENT '菜品名称',
--     dish_type STRING COMMENT '菜品类型',
--     inventory DOUBLE COMMENT '库存',
--     task_sales_quantity DOUBLE COMMENT '动促销量',
--     dish_money_total DOUBLE COMMENT '菜品原价销售金额',
--     task_money_total DOUBLE COMMENT '动促销售金额',
--     task_sale_money DOUBLE COMMENT '动促优惠金额',
--     material_code STRING COMMENT '物料编码',
--     material_name STRING COMMENT '物料名称',
--     material_group_id_adj STRING COMMENT '替换物料组编码',
--     safe_day DOUBLE COMMENT '保质期天数',
--     short_flag BIGINT COMMENT '是否短保品',
--     is_cover BIGINT COMMENT '是否智能开货覆盖',
--     recommend_cnt_30 BIGINT COMMENT '近30天推荐开货天数',
--     leading_time BIGINT COMMENT '到货周期',
--     open_goods BIGINT COMMENT '是否可开货',
--     recommend_date STRING COMMENT '推荐日期',
--     sale_start_dt STRING COMMENT '销售周期开始日期',
--     sale_end_dt STRING COMMENT '销售周期结束日期',
--     day_diff STRING COMMENT '订货周期',
--     order_date STRING COMMENT '订货日期',
--     est_receive_dt STRING COMMENT '预计或实际到货日期',
--     recommendnum DOUBLE COMMENT '算法推荐量',
--     recommend_yy DOUBLE COMMENT '运营推荐量',
--     recommend_zt DOUBLE COMMENT '中台推荐量',
--     forecast_after_tomorrow DOUBLE COMMENT '后日预测量',
--     org_order_qty DOUBLE COMMENT '原始订货量',
--     real_order_qty DOUBLE COMMENT '实际发货量',
--     is_order_cancel BIGINT COMMENT '订单是否取消',
--     begin_available_stock DOUBLE COMMENT '期初可用库存',
--     begin_available_stock_group DOUBLE COMMENT '替换物料组期初可用库存',
--     sales_amount DOUBLE COMMENT '销售出库量',
--     sales_amount_group DOUBLE COMMENT '替换物料组销售出库量',
--     bp_sales DOUBLE COMMENT 'BP周期销售量',
--     bp_sales_save DOUBLE COMMENT '历史底表BP周期销售量',
--     bp_sales_group DOUBLE COMMENT '历史底表替换组BP周期销售量',
--     bp_forecast DOUBLE COMMENT 'BP周期预测量',
--     replace_recommendnum DOUBLE COMMENT '替换物料组推荐量',
--     replace_recommend_cnt BIGINT COMMENT '替换物料组推荐次数',
--     order_unit_code STRING COMMENT '订货单位编码',
--     target_inventory DOUBLE COMMENT '目标库存',
--     calc_beginning_inventory DOUBLE COMMENT '算法计算期初库存',
--     spec_num DOUBLE COMMENT '规格换算后订货量',
--     adjust_num DOUBLE COMMENT '兜底修正订货量',
--     spec_from_log DOUBLE COMMENT '日志规格订货量',
--     hood_from_log DOUBLE COMMENT '日志平滑订货量',
--     hood_sign STRING COMMENT '平滑标识',
--     recommendunitcode STRING COMMENT '推荐单位编码',
--     unit_denominator DOUBLE COMMENT '单位换算分母',
--     unit_molecule DOUBLE COMMENT '单位换算分子',
--     is_status STRING COMMENT '算法状态',
--     rn BIGINT COMMENT '开货优先级'
-- )
-- COMMENT '门店动促短保物料归因预处理表'
-- PARTITIONED BY (
--     ds STRING COMMENT '业务日期yyyymmdd'
-- );

-- 1. 短保动促底表
WITH store_org_raw AS (
    SELECT DISTINCT
        customer_code,
        pos_store_id,
        store_code
        -- prov_name,
        -- city_name
    FROM argo_2.ads_algo_gyl_base_organization_day_df
    WHERE ds = CONCAT('${bizdate}', '11')
      AND customer_code IS NOT NULL
      AND pos_store_id IS NOT NULL
      AND store_code IS NOT NULL
    UNION ALL 
    SELECT DISTINCT
        customer_code,
        pos_store_id,
        store_old_code as store_code
        -- prov_name,
        -- city_name
    FROM argo_2.ads_algo_gyl_base_organization_day_df
    WHERE ds = CONCAT('${bizdate}', '11')
      AND customer_code IS NOT NULL
      AND pos_store_id IS NOT NULL
      AND store_old_code IS NOT NULL    
)


-- 菜品转物料
,dish_status AS (
    select distinct 
            dish_unicode
            , a.pos_store_id 
            , material_code
            , a.store_code 
            , b.customer_code
    from    argo_2.dwd_dish_status_df a
    left join store_org_raw b 
    on        a.pos_store_id = b.pos_store_id 
    WHERE     ds = MAX_PT('argo_2.dwd_dish_status_df')
    AND       dish_unicode <> '0000000000'
    AND       is_sale = 'Y' and is_delete='N'
)

-- 近30天的动促
,dish_sale_task_raw as (
    select busi_date
            ,store_code
            ,store_name
            ,dish_id
            ,dish_name
            ,standard_name
            ,dish_code
            ,dish_unicode
            ,dish_price
            ,dish_type
            ,task_id
            ,task_price 
            ,task_receive_time
            ,task_name
            ,inventory
            ,sale_quantity as task_sales_quantity
            ,nvl(sale_quantity * dish_price,0) as dish_money_total
            ,nvl(sale_quantity * task_price,0) as task_money_total
            , nvl((dish_price - task_price) * sale_quantity,0) as task_sale_money
            -- ,ori_sale_money
            -- ,real_dish_quantity
            -- ,complete_quantity
            -- ,adjust_reason
            ,type
            ,ds
    from edw_prd.dwt_trd_dish_sale_task_shop_di
    where ds = '${bizdate}'
    and busi_date = ds
    and dr = 'N'
    and sale_quantity > 0 
    and store_code is not null  -- 没有store_code需要确认一下什么原因？
    and task_price is not null
)

,dish_sale_task as (
    select busi_date
            ,store_code
            ,store_name
            ,dish_id
            ,max(dish_name) as dish_name
            ,dish_code
            ,dish_unicode
            ,max(dish_type) as dish_type
            ,min(task_receive_time) as task_receive_time -- 动促最早开始时间
            ,max(task_name) as task_name
            ,max(inventory) as inventory
            ,sum(task_sales_quantity) as task_sales_quantity
            ,sum(dish_money_total) as dish_money_total
            ,sum(task_money_total) as task_money_total
            ,sum(task_sale_money) as task_sale_money
    from dish_sale_task_raw
    group by busi_date
            ,store_code
            ,store_name
            ,dish_id
            ,dish_code
            ,dish_unicode
)

-- 短保品
,safe_day_info AS (
    SELECT  material_code
            ,safe_day
            ,short_flag
    FROM    (
                SELECT
                    CAST(CAST(matnr AS BIGINT) AS STRING) AS material_code,
                    MIN(mhdhb) AS safe_day,
                    MAX(CASE WHEN mhdhb <= 5 AND mhdhb > 0 THEN 1 ELSE 0 END) AS short_flag
                FROM udi.src_chain_mara_df
                WHERE ds = MAX_PT('udi.src_chain_mara_df')
                  AND lvorm <> 'X'
                GROUP BY CAST(CAST(matnr AS BIGINT) AS STRING)
            ) t
    WHERE   short_flag = 1
)

,material_information AS (
    SELECT  material_code
            ,material_name
    FROM    (
                SELECT  material_code
                        ,material_name
                        ,ROW_NUMBER() OVER (
                            PARTITION BY material_code
                            ORDER BY material_name
                        ) AS rn
                FROM    argo_2.dwd_jxc_material_grading_df
                WHERE   ds = '${bizdate}'
            ) t
    WHERE   rn = 1
)

-- 门店-物料可替换集缺货
,replace_material AS (
    SELECT
        material_code,
        material_group_id,
        nvl(material_group_id, material_code) as material_group_id_adj, -- 无可替换集，用自身代替
        max(conversion_scale) as conversion_scale
    FROM argo_2.src_jxc_scm_material_group_relation_df
    WHERE ds = CONCAT('${bizdate}', '11')
      AND dr = 'N'
    GROUP BY material_code, material_group_id, NVL(material_group_id, material_code)
)


,badcase AS (
    SELECT
        a.*,
        c.pos_store_id,
        b.customer_code,
        b.material_code,
        d.material_name,
        e.material_group_id_adj,
        f.safe_day,
        f.short_flag
    FROM dish_sale_task a
    LEFT JOIN store_org_raw c
    ON      a.store_code = c.store_code
    LEFT JOIN dish_status b
    ON b.pos_store_id = c.pos_store_id
    AND a.dish_unicode = b.dish_unicode
    LEFT JOIN safe_day_info f -- 只保留短保品
    ON b.material_code = f.material_code
    LEFT JOIN material_information d
    ON b.material_code = d.material_code
    LEFT JOIN replace_material e 
    ON b.material_code = e.material_code
)

,badcase_key AS (
	    SELECT  DISTINCT
	            customer_code
	            ,pos_store_id
	            ,material_code
	            ,material_group_id_adj
	    FROM    badcase
	    WHERE   material_code IS NOT NULL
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

,recommendnum_30_material AS (
		    SELECT  shop_id
		            ,material_code
		            ,sum(recommendnum) AS recommendnum_30
		            ,count(distinct ds) AS recommend_cnt_30
		    FROM    recommend_order_base
			    GROUP BY shop_id, material_code
)

-- ,badcase AS (
--     SELECT  a.*
--             ,NVL(b.is_cover, 0) AS is_cover
--             ,NVL(c.recommend_cnt_30, 0) AS recommend_cnt_30
--             ,CASE
--                 WHEN NVL(b.is_cover, 0) = 0
--                     OR NVL(c.recommend_cnt_30, 0) = 0
--                 THEN 1
--                 ELSE 0
--              END AS not_open
--     FROM    task_material_base a
--     LEFT JOIN shop_material_cover_base b
--     ON      a.store_code = b.store_code
--     AND     a.material_code = b.material_code
--     LEFT JOIN recommendnum_30_material c
--     ON      a.pos_store_id = c.shop_id
--     AND     a.material_code = c.material_code
-- )

-- ,badcase AS (
--     SELECT  * 
--     FROM   task_material
--     WHERE   short_flag = 1  )


-- ,badcase_key AS (
--     SELECT  DISTINCT
--             pos_store_id
--             ,customer_code
--             ,material_code
--     FROM    badcase 
-- )


-- 2. 匹配信息
--- 门店物料开货配置
,open_goods_shop_material AS (
    SELECT  DISTINCT
            a.pos_store_id
            ,a.material_code
            ,1 AS open_goods
            ,SUBSTR(a.ds,1,8) AS config_date
    FROM    argo_2.dwd_jxc_store_material_base_df a
    INNER JOIN badcase_key bk
    ON      a.pos_store_id = bk.pos_store_id
    AND     a.material_code = bk.material_code
    WHERE   a.ds = CONCAT('${bizdate}', '11')
)

,earliest_date AS (
    SELECT MIN(ds) AS min_ds
    FROM udi.ods_supc_gyl_t_hi_order_item_hh_df
)

,real_order_head AS (
    SELECT
        a.order_code,
        a.customer_code,
        TO_CHAR(a.create_time,'yyyymmdd') AS order_date,
        a.ds,
        a.delivery_date,
        a.order_status,
        CASE WHEN a.order_status = 'cancel' THEN 1 ELSE 0 END AS order_cancel
    FROM udi.ods_supc_gyl_t_hi_order_hh_df a
    INNER JOIN (
        SELECT DISTINCT customer_code
        FROM badcase_key
    ) bk
    ON a.customer_code = bk.customer_code
    WHERE a.ds BETWEEN GREATEST(TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -7, 'dd'), 'yyyymmdd'),
            (SELECT min_ds FROM earliest_date))
          AND GREATEST('${bizdate}', (SELECT min_ds FROM earliest_date))
      AND a.hh = '23'
      AND a.order_status IN ('finish','process','cancel')
      AND TO_CHAR(a.create_time, 'yyyymmdd') < '${bizdate}'
      AND TO_CHAR(a.create_time,'yyyymmdd') >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -30, 'dd'), 'yyyymmdd')
      AND REPLACE(SUBSTR(a.delivery_date, 1, 10), '-', '') BETWEEN TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -30, 'dd'), 'yyyymmdd') AND '${bizdate}'
)

,real_order_item AS (
    SELECT
        b.order_code,
        b.sap_product_code,
        b.line_no,
        b.gaia_product_code,
        b.order_num AS org_order_num,
        NVL(b.real_ship_num,b.order_num) AS real_ship_num,
        b.unit_no,
        b.ds,
        b.item_status,
        CASE WHEN b.item_status = 'cancel' THEN 1 ELSE 0 END AS item_cancel
    FROM udi.ods_supc_gyl_t_hi_order_item_hh_df b
    INNER JOIN (
        SELECT DISTINCT material_code
        FROM badcase_key
    ) bk
    ON b.sap_product_code = bk.material_code
    WHERE b.ds BETWEEN GREATEST(
            TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -7, 'dd'), 'yyyymmdd'),
            (SELECT min_ds FROM earliest_date)
          )
          AND GREATEST('${bizdate}', (SELECT min_ds FROM earliest_date))
      AND b.hh = '23'
      AND b.item_status IN ('ready','delivery','init','receipt','cancel')
)

,real_order_raw AS (
    SELECT  a.customer_code
            ,b.sap_product_code
            ,b.line_no
            ,b.gaia_product_code
            ,a.order_date
            ,a.ds
            ,b.org_order_num
            ,case when a.order_cancel + b.item_cancel >0 then 0 else b.real_ship_num end as real_ship_num
            ,b.unit_no
            ,a.order_code
            ,a.delivery_date
            ,case when a.order_cancel + b.item_cancel >0 then 1 else 0 end as is_order_cancel    
    FROM    real_order_head a
    INNER JOIN real_order_item b
    ON      a.order_code = b.order_code
    AND     a.ds = b.ds
    INNER JOIN badcase_key bk
    ON      a.customer_code = bk.customer_code
    AND     b.sap_product_code = bk.material_code
)

,real_order_raw_dedup AS (
    SELECT  customer_code
            ,sap_product_code
            ,line_no
            ,gaia_product_code
            ,order_date
            ,ds
            ,org_order_num
            ,real_ship_num
            ,is_order_cancel
            ,unit_no
            ,order_code
            ,delivery_date
    FROM    (
                SELECT  a.*
                        ,ROW_NUMBER() OVER (
                            PARTITION BY order_code, sap_product_code, line_no, gaia_product_code
                            ORDER BY ds DESC, is_order_cancel DESC 
                        ) AS rn
                FROM    real_order_raw a
            ) t
    WHERE   rn = 1
)

,last_order_range AS (
    SELECT  MIN(order_date) AS min_order_dt
            ,MAX(order_date) AS max_order_dt
    FROM    real_order_raw_dedup
)

-- ,receive_range AS (
--     SELECT  GREATEST(
--                 min_order_dt,
--                 TO_CHAR(DATEADD(TO_DATE('${today}', 'yyyymmdd'), -3, 'dd'), 'yyyymmdd')
--             ) AS min_receive_ds
--             ,GREATEST(
--                 max_order_dt,
--                 TO_CHAR(DATEADD(TO_DATE('${today}', 'yyyymmdd'), -3, 'dd'), 'yyyymmdd')
--             ) AS max_receive_ds
--             ,min_order_dt
--     FROM    last_order_range
-- )

-- ,receive_key AS (
--     SELECT  DISTINCT
--             order_code
--             ,sap_product_code
--             ,gaia_product_code
--             ,NVL(line_no, '') AS line_no_key
--     FROM    real_order_raw_dedup
-- )

-- -- 收货单明细表：用于判断订单项是否已签收
-- ,receive_detail AS (
--     SELECT  r.open_bill_id
--             ,r.receiving_status
--             ,r.receive_time
--             ,r.material_id
--             ,r.line_no
--             ,r.open_bill_status
--             ,r.sku_id
--             ,r.consignment_order_item_status
--             ,r.submit_receive_time
--             ,r.ds
--             ,r.receive_num
--     FROM    udi.ods_chain_scm_receive_bill_detail_used_inventory_hf r
--     INNER JOIN receive_key k
--     ON      r.open_bill_id = k.order_code
--     AND     r.material_id = k.sap_product_code
--     AND     r.sku_id = k.gaia_product_code
--     AND     (NVL(r.line_no, '') = k.line_no_key OR NVL(r.line_no, '') = '')
--     WHERE   r.ds >= (SELECT min_receive_ds FROM receive_range)
--     AND     r.ds <= (SELECT max_receive_ds FROM receive_range)
--     AND     r.hh = 23
--     AND     ((REPLACE(SUBSTR(r.receive_time, 1, 10), '-', '') >= (SELECT min_order_dt FROM receive_range)
--                 AND REPLACE(SUBSTR(r.receive_time, 1, 10), '-', '') <= '${bizdate}')
--             OR r.receive_time IS NULL)
--     AND     ((NVL(r.open_bill_status, '') NOT IN ('cancel', 'reject')
--             AND NVL(r.consignment_order_item_status, '') NOT IN ('CANCEL'))
--             OR r.open_bill_id IS NULL)
-- )

-- ,receive_detail_dedup AS (
--     SELECT  open_bill_id
--             ,receiving_status
--             ,receive_time
--             ,material_id
--             ,line_no
--             ,open_bill_status
--             ,sku_id
--             ,consignment_order_item_status
--             ,submit_receive_time
--             ,ds
--             ,receive_num
--     FROM    (
--                 SELECT  a.*
--                         ,ROW_NUMBER() OVER (
--                             PARTITION BY open_bill_id, material_id, sku_id, NVL(line_no, '')
--                             ORDER BY ds DESC
--                                     ,submit_receive_time DESC
--                                     ,receive_time DESC
--                         ) AS rn
--                 FROM    receive_detail a
--             ) t
--     WHERE   rn = 1
-- )

, unit_base as (
    SELECT  material_base_unit_code
        ,material_unit_code
        ,material_code
        ,unit_denominator
        ,unit_molecule
FROM    argo_2.dwd_jxc_scm_material_unit_base_df
WHERE   ds = '${bizdate}'
)

,real_order_receive_raw AS (
    SELECT  a.customer_code
            ,a.sap_product_code
            ,a.order_code
            ,a.line_no
            ,a.gaia_product_code
            ,a.order_date
            ,a.org_order_num
            ,a.real_ship_num
            ,a.is_order_cancel
            -- ,b.receive_num
            -- ,b.receiving_status
            -- ,b.receive_time
            -- ,b.open_bill_status
            -- ,b.consignment_order_item_status
            -- ,b.submit_receive_time
            ,a.unit_no
            ,REPLACE(SUBSTR(a.delivery_date, 1, 10), '-', '') AS delivery_date
            -- ,REPLACE(SUBSTR(b.receive_time, 1, 10), '-', '') AS receive_date
            -- ,NVL(REPLACE(SUBSTR(a.delivery_date, 1, 10), '-', ''), REPLACE(SUBSTR(b.receive_time, 1, 10), '-', '')) AS est_receive_dt
    FROM    real_order_raw_dedup a
    -- LEFT JOIN receive_detail_dedup b
    -- ON      a.order_code = b.open_bill_id
    -- AND     a.sap_product_code = b.material_id
    -- AND     a.gaia_product_code = b.sku_id
    -- AND     (b.line_no = a.line_no OR b.line_no IS NULL OR b.line_no = '' OR b.line_no = '\\N')
)

,real_order_receive AS (
    SELECT  a.customer_code
            ,a.sap_product_code
            ,a.line_no
            ,a.gaia_product_code
            ,a.order_date
            -- ,a.est_receive_dt
            ,a.delivery_date 
            ,CAST(SUM(NVL(a.org_order_num * c.unit_molecule / c.unit_denominator,0)) AS DOUBLE) AS org_order_qty
            ,CAST(SUM(NVL(a.real_ship_num * c.unit_molecule / c.unit_denominator,0)) AS DOUBLE) AS real_order_qty
            -- ,CAST(SUM(NVL(a.receive_num * c.unit_molecule / c.unit_denominator,0)) AS DOUBLE) AS received_qty_until_bizdate
            ,max(is_order_cancel) as is_order_cancel
    FROM    real_order_receive_raw a
    INNER JOIN unit_base c
    ON      a.sap_product_code = c.material_code
    AND     a.unit_no = c.material_unit_code
    GROUP BY a.customer_code
             ,a.sap_product_code
             ,a.line_no
             ,a.gaia_product_code
             ,a.order_date
             ,a.delivery_date
)

--- 最近一次开货
,last_order AS (
    SELECT  customer_code
            ,sap_product_code
            ,order_date
            ,MAX(REPLACE(SUBSTR(a.delivery_date, 1, 10), '-', '')) AS est_receive_dt
            ,SUM(real_order_qty) AS real_order_qty
            ,SUM(org_order_qty) AS org_order_qty
            -- ,SUM(received_qty_until_bizdate) AS received_qty_until_bizdate
            ,max(is_order_cancel) as is_order_cancel
    -- FROM    real_order_receive
    FROM    real_order_receive a 
    WHERE   REPLACE(SUBSTR(a.delivery_date, 1, 10), '-', '') <= '${bizdate}'
    GROUP BY customer_code
             ,sap_product_code
             ,order_date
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
-- 替换物料组
,replace_recommend AS (
    SELECT  
            -- lco.recommend_date,
            lco.shop_id
            ,c.material_group_id
            ,SUM(NVL(lco.recommendnum,0)) AS replace_recommendnum
            ,sum(NVL(lco.is_recommend,0)) AS replace_recommend_cnt
    FROM    latest_recommend_order lco
    INNER JOIN replace_material c
    ON      lco.material_code = c.material_code
    GROUP BY 
            -- lco.recommend_date,
             lco.shop_id
             ,c.material_group_id
)

--- 预测
,forecast AS (
    SELECT  recommend_date
            ,shop_id
            ,material_code
            ,SUM(CAST(NVL(SPLIT(forecast_item, ':')[1], '0') AS DOUBLE)) AS bp_forecast
    FROM    (
                SELECT  recommend_date
                        ,shop_id
                        ,material_code
                        ,sale_start_dt
                        ,sale_end_dt
                        ,forecast_item
                FROM    latest_recommend_order
                LATERAL VIEW explode(SPLIT(NVL(forecast, ''), ',')) exploded_table AS forecast_item
            ) t
    WHERE   SPLIT(forecast_item, ':')[0] >= sale_start_dt
    AND     SPLIT(forecast_item, ':')[0] <= sale_end_dt
    GROUP BY recommend_date
             ,shop_id
             ,material_code
)

--- bp库存变更汇总（bizdate前最早售卖日窗口）
,recommend_sale_range AS (
    SELECT  MIN(sale_start_dt) AS min_sale_start_dt
            ,MAX(sale_end_dt) AS max_sale_end_dt
    FROM    latest_recommend_order
)

,stock_change_raw AS (
    SELECT  shop_id
            ,material_code
            ,change_amount
            ,change_type
            ,material_unit_code
            ,change_time
    FROM    (
                SELECT  a.shop_id
                        ,a.material_code
                        ,a.change_amount
                        ,a.change_type
                        ,a.material_unit_code
                        ,a.change_time
                        ,ROW_NUMBER() OVER (
                            PARTITION BY a.id
                            ORDER BY a.etl_time DESC
                                    ,a.update_time DESC
                                    ,a.create_time DESC
                        ) AS rn
                FROM    udi.ods_chain_scm_material_change_record_df a
                INNER JOIN badcase_key bk
                ON      a.shop_id = bk.pos_store_id
                AND     a.material_code = bk.material_code
                WHERE   a.ds <= GREATEST((SELECT max_sale_end_dt FROM recommend_sale_range),TO_CHAR(DATEADD(TO_DATE('${today}', 'yyyymmdd'), -7, 'dd'), 'yyyymmdd'))
                AND     a.ds >= (SELECT min_sale_start_dt FROM recommend_sale_range)
                AND     a.change_type IN ('REDUCE_SALE', 'ADD_ORDER_GOODS')
                AND     REPLACE(SUBSTR(a.change_time, 1, 10), '-', '') >= (SELECT min_sale_start_dt FROM recommend_sale_range)
                AND     REPLACE(SUBSTR(a.change_time, 1, 10), '-', '') <= (SELECT max_sale_end_dt FROM recommend_sale_range)
            ) t
    WHERE   rn = 1
)

,stock_change AS (
    SELECT  a.shop_id
            ,a.material_code
            ,a.change_amount * c.unit_molecule / c.unit_denominator AS change_amount
            ,a.change_type
            ,a.change_time
    FROM    stock_change_raw a
    LEFT JOIN unit_base c
    ON      a.material_code = c.material_code
    AND     a.material_unit_code = c.material_unit_code
)

,daily_sales_base AS (
    SELECT  shop_id
            ,material_code
            ,bday
            ,-1 * SUM(change_amount) AS sales_amount
    FROM    (
                SELECT  shop_id
                        ,material_code
                        ,CASE
                            WHEN CAST(SUBSTR(change_time, 12, 2) AS BIGINT) < 8
                                THEN TO_CHAR(DATEADD(TO_DATE(SUBSTR(change_time, 1, 10), 'yyyy-mm-dd'), -1, 'dd'), 'yyyymmdd')
                            ELSE REPLACE(SUBSTR(change_time, 1, 10), '-', '')
                        END AS bday
                        ,change_amount
                FROM    stock_change
                WHERE   change_type = 'REDUCE_SALE'
            ) t
    GROUP BY shop_id
             ,material_code
             ,bday
)

,bp_sales AS (
    SELECT  a.shop_id
            ,a.material_code
            ,a.sale_start_dt AS start_dt
            ,a.sale_end_dt AS end_dt
            ,a.day_diff
            ,NVL(SUM(b.sales_amount), 0) AS bp_sales
            ,a.recommend_date
    FROM    latest_recommend_order a
    LEFT JOIN daily_sales_base b
    ON      a.shop_id = b.shop_id
    AND     a.material_code = b.material_code
    AND     b.bday >= a.sale_start_dt
    AND     b.bday <= a.sale_end_dt
    GROUP BY a.shop_id
             ,a.material_code
             ,a.sale_start_dt
             ,a.sale_end_dt
             ,a.day_diff
             ,a.recommend_date
)

--- 历史底表：销售补值和期初库存共用，避免重复扫描
,history_base AS (
    SELECT  a.pos_store_id
            ,a.material_code
            ,a.ds
            ,a.sales_amount
            ,a.material_group_sales_amount
            ,a.material_group_begin_available_stock
            ,a.begin_available_stock
    FROM    argo_2_dev.dwd_jxc_store_dish_material_sellout_data_base_df a
    INNER JOIN badcase_key bk
    ON      a.pos_store_id = bk.pos_store_id
    AND     a.material_code = bk.material_code
    WHERE   a.ds >= (SELECT min_sale_start_dt FROM recommend_sale_range)
    AND     a.ds <= GREATEST(
                        (SELECT max_sale_end_dt FROM recommend_sale_range)
                        ,TO_CHAR(DATEADD(TO_DATE('${today}', 'yyyymmdd'), -1, 'dd'), 'yyyymmdd')
                        ,'${bizdate}'
                    )
)

--- 没有数据使用历史存表补值
, daily_sales_base_save as (
    select pos_store_id
        , material_code
        , ds as bday 
        , max(sales_amount) as sales_amount
        , max(material_group_sales_amount) as sales_amount_group
    from history_base
    where ds <= GREATEST(
                    (SELECT max_sale_end_dt FROM recommend_sale_range)
                    ,TO_CHAR(DATEADD(TO_DATE('${today}', 'yyyymmdd'), -1, 'dd'), 'yyyymmdd')
                )
    group by pos_store_id, material_code, ds 
)

, bp_sale_save AS (
    SELECT  a.shop_id
            ,a.material_code
            ,a.sale_start_dt AS start_dt
            ,a.sale_end_dt AS end_dt
            ,NVL(sum(b.sales_amount), 0) AS bp_sales_save
            ,NVL(sum(b.sales_amount_group), 0) AS bp_sales_group
            ,a.recommend_date
    FROM    latest_recommend_order a
    LEFT JOIN daily_sales_base_save b
    ON      a.shop_id = b.pos_store_id
    AND     a.material_code = b.material_code
    AND     b.bday >= a.sale_start_dt
    AND     b.bday <= a.sale_end_dt
    GROUP BY a.shop_id
             ,a.material_code
             ,a.sale_start_dt
             ,a.sale_end_dt
             ,a.recommend_date
)

-- 单日销量
,daily_sales_sum AS (
    SELECT  pos_store_id
            ,material_code
            ,bday
            ,SUM(nvl(sales_amount,0)) as sales_amount
            ,SUM(nvl(sales_amount_group,0)) as sales_amount_group
    FROM    daily_sales_base_save
    GROUP BY pos_store_id
             ,material_code
             ,bday
)

-- 期初库存
, begin_stock as (
    select pos_store_id
        , material_code
        , max(material_group_begin_available_stock) as begin_available_stock_group
        , max(begin_available_stock) as begin_available_stock
    from history_base
    where ds = '${bizdate}'
    group by pos_store_id, material_code
)
-- 目标库存、兜底订货量
-- ,log_raw AS (
--     SELECT  store_code
--             ,material_code
--             ,material_name
--             ,SUBSTR(ds, 1, 8) as ds 
--             ,REPLACE(log_content, 'NaN', 0) AS log_json
--             ,NVL(order_unit_code, '') AS order_unit_code  -- 推荐规格，同 calc_log $.rslt_spec.order_unit_code
--             ,CAST(NVL(target_inventory, '0') AS DOUBLE) AS target_inventory
--     FROM    argo_2.ads_check_strategy_log_di
--     WHERE   SUBSTR(ds, 1, 8) between TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-11,'dd'),'yyyymmdd') and '${bizdate}'
--     AND     SUBSTR(ds, 9, 2) = '11'   -- 11 点批次
-- )


-- -- dwd_algo_material_recommend_check_df：REPLACE + CONCAT 拼路径 + 两层 GET_JSON_OBJECT
-- ,log_parse AS (
--     SELECT  store_code
--             ,material_code
--             ,material_name
--             ,ds as recommend_dt
--             ,order_unit_code
--             ,target_inventory
--             ,NVL(GET_JSON_OBJECT(GET_JSON_OBJECT(log_json, CONCAT("$.", "规格模块")),CONCAT("$.", "规格数量"))
--                 ,NVL(GET_JSON_OBJECT(log_json, CONCAT("$.", "规格模块", ".", "规格数量")),0)) AS spec_num
--             ,NVL(GET_JSON_OBJECT(GET_JSON_OBJECT(log_json, CONCAT("$.", "兜底模块")),CONCAT("$.", "修正订货数"))
--                 ,NVL(GET_JSON_OBJECT(log_json, CONCAT("$.", "兜底模块", ".", "修正订货数")),0)) AS adjust_num
--     FROM    log_raw
-- )

-- 2. 4月4日前，读ads_check_strategy_log_di -- 只有最近100天数据
-- 2026/4/4 前无 ads_material_recommend_num_di / ads_check_strategy_log_di 时使用
-- 仿 ads_check_strategy_log_di 拼接 log_content，数据源仅核查表 + t3/t4/t5

,log_parse AS (
    SELECT
        t1.store_code,
        t1.material_code,
        t1.material_name,
        SUBSTR(t1.ds, 1, 8) AS recommend_dt,
        NVL(GET_JSON_OBJECT(REPLACE(t1.calc_log, 'NaN', '0'), '$.rslt_spec.order_unit_code'), '') AS order_unit_code,
        CAST(NVL(GET_JSON_OBJECT(REPLACE(t1.calc_log, 'NaN', '0'), '$.deduct.target_inventory'), '0') AS DOUBLE) AS target_inventory,
        CAST(NVL(GET_JSON_OBJECT(REPLACE(t1.calc_log, 'NaN', '0'), '$.rslt_spec.order_result_with_spec'), '0') AS DOUBLE) AS spec_num,
        CAST(NVL(GET_JSON_OBJECT(REPLACE(t1.calc_log, 'NaN', '0'), '$.hood.new_recommend_num'), '0') AS DOUBLE) AS adjust_num
    FROM argo_2.dwd_material_recommend_num_di t1
    WHERE '${bizdate}' > '20260203'
      AND SUBSTR(t1.ds, 1, 8) BETWEEN TO_CHAR(
            DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -11, 'dd'),
            'yyyymmdd'
          )
          AND '${bizdate}'
      AND SUBSTR(t1.ds, 9, 2) = '11'

    UNION ALL

    SELECT
        t1.store_code,
        t1.material_code,
        t1.material_name,
        SUBSTR(t1.ds, 1, 8) AS recommend_dt,
        NVL(GET_JSON_OBJECT(REPLACE(t1.calc_log, 'NaN', '0'), '$.rslt_spec.order_unit_code'), '') AS order_unit_code,
        CAST(NVL(GET_JSON_OBJECT(REPLACE(t1.calc_log, 'NaN', '0'), '$.deduct.target_inventory'), '0') AS DOUBLE) AS target_inventory,
        CAST(NVL(GET_JSON_OBJECT(REPLACE(t1.calc_log, 'NaN', '0'), '$.rslt_spec.order_result_with_spec'), '0') AS DOUBLE) AS spec_num,
        CAST(NVL(GET_JSON_OBJECT(REPLACE(t1.calc_log, 'NaN', '0'), '$.hood.new_recommend_num'), '0') AS DOUBLE) AS adjust_num
    FROM alg_prd.ads_material_recommend_num_di t1
    WHERE '${bizdate}' <= '20260203' -- 20260203前新空间无数据，使用alg_prd空间表
      AND SUBSTR(t1.ds, 1, 8) BETWEEN TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -11, 'dd'),'yyyymmdd') AND '${bizdate}'
)

-- 平滑前订货量、兜底
,hook_details AS (
    SELECT  a.store_code
            ,a.material_code
            -- ,a.version
            ,a.recommendnum AS recommendnum_unit
            ,a.recommendunitcode
            ,CAST(GET_JSON_OBJECT(REPLACE(a.calc_log, 'NaN', '0'), '$.rslt_spec.order_result_with_spec') AS DOUBLE) AS spec_from_log
            ,CAST(GET_JSON_OBJECT(REPLACE(a.calc_log, 'NaN', '0'), '$.hood.new_recommend_num') AS DOUBLE) AS hood_from_log
            ,LOWER(GET_JSON_OBJECT(REPLACE(a.calc_log, 'NaN', '0'), '$.hood.hood_sign')) AS hood_sign
            ,CAST(GET_JSON_OBJECT(REPLACE(a.calc_log, 'NaN', '0'), '$.fc_inv.beginning_inventory') AS DOUBLE) AS calc_beginning_inventory
            ,ds 
    FROM    argo_2.ads_material_recommend_num_di a
    WHERE   ds between TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-11,'dd'),'yyyymmdd') and '${bizdate}'
    AND     SUBSTR(a.version, 1, 8) BETWEEN TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-11,'dd'),'yyyymmdd')  AND '${bizdate}'
    AND     SUBSTR(a.version, 9, 2) = '11'
)

,algo_order AS (
    SELECT  lp.store_code
            ,lp.material_code
            ,lp.material_name
            ,lp.recommend_dt
            ,lp.order_unit_code
            ,h.calc_beginning_inventory
            ,lp.target_inventory
            ,CAST(lp.spec_num AS DOUBLE) * CAST(c.unit_molecule AS DOUBLE) / NULLIF(CAST(c.unit_denominator AS DOUBLE), 0) AS spec_num
            ,CAST(lp.adjust_num AS DOUBLE) * CAST(c.unit_molecule AS DOUBLE) / NULLIF(CAST(c.unit_denominator AS DOUBLE), 0) AS adjust_num
            ,h.spec_from_log
            ,h.hood_from_log
            ,h.hood_sign
            ,h.recommendunitcode
            ,c.unit_denominator
            ,c.unit_molecule
    FROM    latest_recommend_order d 
    LEFT JOIN log_parse lp 
    ON      lp.store_code = d.store_code
    AND     lp.material_code = d.material_code
    AND     lp.recommend_dt = d.recommend_date
    LEFT JOIN hook_details h
    ON      lp.store_code = h.store_code
    AND     lp.material_code = h.material_code
    AND     lp.recommend_dt = h.ds 
    LEFT JOIN unit_base c
    ON      lp.material_code = c.material_code
    AND     COALESCE(lp.order_unit_code, h.recommendunitcode, '') = c.material_unit_code
)

-- ,badcase_dish_key AS (
--     SELECT  DISTINCT
--             pos_store_id
--             ,dish_code
--     FROM    badcase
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
--             AND dish_unicode IS NOT NULL
--         ) b
--         ON a.stand_id = b.mdm_dish_id
--     INNER JOIN badcase_dish_key k
--     ON a.shop_id = k.pos_store_id
--     AND b.dish_code = k.dish_code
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
-- 	    FROM badcase_dish_key a
--     LEFT JOIN dish_list_detail_hi b
--       ON a.pos_store_id = b.shop_id
--      AND a.dish_code = b.dish_code
--     GROUP BY
--         a.pos_store_id,
--         a.dish_code
-- )

-- 优先级
, material_priority as (
    SELECT pos_store_id, dish_code, material_code, min(rn) as rn
    FROM argo_2.dwd_material_relate_priority_df
    WHERE ds = '${bizdate}'
    group by pos_store_id, dish_code, material_code
)

-- 6. 运营/中台推荐量
--最近一次推荐对应的运营推荐量
,recommend_yy AS 
    (SELECT  
            b.shop_id
            ,b.material_code
            ,b.material_group_id_adj
            ,SUBSTR(a.ds,1,8) recommend_date
            ,CAST(NVL(leading_time,1) AS INT) AS leading_time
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
            -- primary_cause,
            -- secondary_cause,
            -- is_sell_out,
            -- notes,
            -- check_result,
            -- sheet_token,
            -- sheet_id,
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
            ,leading_time
    )

-- -- 7日推荐量
-- ,recommend_by_yy_7 AS (
--     SELECT  shop_id
--             ,material_group_id_adj
--             ,SUM(base_recommend) AS recommend_by_yy_7_group
--     FROM    recommend_by_yy
--     WHERE   recommend_date >= TO_CHAR(TO_DATE(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-7,'dd')),'yyyymmdd')
--     GROUP BY shop_id, material_group_id_adj
-- )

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
        ,CAST(NVL(leading_time,1) AS INT) AS leading_time
        ,SUM(NVL(a.recommend,0) * b.spec_proportion) AS recommend_zt
    FROM recommend_by_zt_ori a
    LEFT JOIN latest_recommend_order b  
    ON a.data_id = b.data_id 
    GROUP BY  
        b.shop_id
        ,b.material_code
        ,b.material_group_id_adj
        ,SUBSTR(a.ds,1,8) 
        ,leading_time
    )

-- -- 中台7日推荐量
-- , recommend_by_zt_7 AS (
--     SELECT  shop_id
--             ,material_group_id_adj
--             ,SUM(base_recommend) AS recommend_by_zt_7_group
--     FROM    recommend_by_zt
--     WHERE   recommend_date >= TO_CHAR(TO_DATE(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-7,'dd')),'yyyymmdd')
--     GROUP BY shop_id, material_group_id_adj
-- )

-- 智能开货覆盖
,shop_material_cover_base as (
    select distinct pos_store_id, material_code,1 as is_cover
    from argo_2.dwd_jxc_scm_store_material_order_freq_hf
    where ds = CONCAT('${bizdate}', '11')
) 

-------------------------------
-- 4.输出：沽清菜品数、非开货问题沽清菜品数、开货问题沽清菜品数、对应智能开货物料数、推荐订货量、实际订货量、发货量、收货量、销售出库、期初库存
,combine_result AS (
    SELECT  a.busi_date
            ,a.store_code
            ,a.pos_store_id
            ,a.customer_code
            ,a.store_name

            ,a.task_name
            ,a.task_receive_time
            ,a.dish_id
            ,a.dish_code
            ,a.dish_unicode
            ,a.dish_name
            -- ,a.standard_name
            ,a.dish_type
            -- ,CAST(a.dish_price AS DOUBLE) as dish_price
            -- ,CAST(a.task_price AS DOUBLE) as task_price
            ,a.inventory
            ,CAST(a.task_sales_quantity AS DOUBLE) as task_sales_quantity
            ,CAST(a.dish_money_total AS DOUBLE) as dish_money_total
            ,CAST(a.task_money_total AS DOUBLE) as task_money_total
            ,CAST(a.task_sale_money AS DOUBLE) as task_sale_money

            ,a.material_code
            ,NVL(a.material_name, k.material_name) AS material_name
            ,a.material_group_id_adj
            ,a.safe_day
            ,a.short_flag
            ,NVL(p.is_cover, 0) AS is_cover
            ,NVL(q.recommend_cnt_30, 0) AS recommend_cnt_30
            
            ,CAST(NVL(d.leading_time, 1) AS BIGINT) AS leading_time
            ,b.open_goods
            ,d.recommend_date
            ,d.sale_start_dt
            ,d.sale_end_dt
            ,d.day_diff
            ,c.order_date
            ,c.est_receive_dt
            ,d.recommendnum
            ,n.recommend_yy
            ,CAST(NVL(o.recommend_zt, 0) AS DOUBLE) AS recommend_zt
            ,d.forecast_after_tomorrow
            ,c.org_order_qty
            ,c.real_order_qty
            ,c.is_order_cancel
            -- ,c.received_qty_until_bizdate
            ,h.begin_available_stock
            ,h.begin_available_stock_group
            ,j.sales_amount 
            ,j.sales_amount_group
            ,f.bp_sales
            ,i.bp_sales_save 
            ,i.bp_sales_group 
            ,e.bp_forecast
            ,NVL(g.replace_recommendnum,NVL(d.recommendnum,0)) AS replace_recommendnum
            ,NVL(g.replace_recommend_cnt,CASE WHEN d.recommend_date IS NOT NULL THEN 1 ELSE 0 END) AS replace_recommend_cnt
            ,k.order_unit_code
            ,k.target_inventory
            ,k.calc_beginning_inventory
            ,k.spec_num
            ,k.adjust_num
            ,k.spec_from_log
            ,k.hood_from_log
            ,k.hood_sign
            ,k.recommendunitcode 
            ,k.unit_denominator 
            ,k.unit_molecule
            ,d.is_status
            -- ,NVL(l.has_sale,0) AS has_sale
            ,CAST(m.rn AS BIGINT) AS rn
    FROM    badcase a
    LEFT JOIN open_goods_shop_material b
    ON      a.pos_store_id = b.pos_store_id
    AND     a.material_code = b.material_code
    LEFT JOIN latest_recommend_order d
    ON      a.pos_store_id = d.shop_id
    AND     a.material_code = d.material_code
    LEFT JOIN last_order c
    ON      a.customer_code = c.customer_code
    AND     a.material_code = c.sap_product_code
    AND     d.recommend_date = c.order_date
    LEFT JOIN forecast e
    ON      d.recommend_date = e.recommend_date
    AND     d.shop_id = e.shop_id
    AND     d.material_code = e.material_code
    LEFT JOIN bp_sales f
    ON      d.shop_id = f.shop_id
    AND     d.material_code = f.material_code
    AND     d.sale_start_dt = f.start_dt
    AND     d.sale_end_dt = f.end_dt
    LEFT JOIN bp_sale_save i 
    ON      d.shop_id = i.shop_id 
    AND     d.material_code = i.material_code
    AND     d.sale_start_dt = i.start_dt
    AND     d.sale_end_dt = i.end_dt   
    LEFT JOIN replace_recommend g
    ON      a.pos_store_id = g.shop_id
    AND     a.material_group_id_adj = g.material_group_id
    -- AND     d.recommend_date = g.recommend_date
    LEFT JOIN begin_stock h 
    ON      a.pos_store_id = h.pos_store_id
    AND     a.material_code = h.material_code
    LEFT JOIN daily_sales_sum j 
    ON      a.pos_store_id = j.pos_store_id
    AND     a.material_code = j.material_code
    AND     a.busi_date = j.bday 
    LEFT JOIN algo_order k
    ON      d.store_code = k.store_code
    AND     d.material_code = k.material_code
    AND     d.recommend_date = k.recommend_dt  
    -- LEFT JOIN dish_has_sale l 
    -- ON      a.pos_store_id = l.pos_store_id
    -- AND     a.dish_code = l.dish_code
    LEFT JOIN material_priority m 
    ON      a.pos_store_id = m.pos_store_id
    AND     a.dish_code = m.dish_code   
    AND     a.material_code = m.material_code
    LEFT JOIN recommend_yy n
    ON      a.pos_store_id = n.shop_id
    AND     a.material_code = n.material_code
    AND    d.material_group_id_adj = n.material_group_id_adj
    LeFT JOIN recommend_zt o
    ON      a.pos_store_id = o.shop_id
    AND     a.material_code = o.material_code
    AND    d.material_group_id_adj = o.material_group_id_adj
    LEFT JOIN shop_material_cover_base p
    ON      a.pos_store_id = p.pos_store_id
    AND     a.material_code = p.material_code
    LEFT JOIN recommendnum_30_material q
    ON      a.pos_store_id = q.shop_id
    AND     a.material_code = q.material_code
)

INSERT OVERWRITE TABLE argo_2_dev.dwd_jxc_store_task_attribution_preprocess_df PARTITION (ds = '${bizdate}')
SELECT  busi_date
        -- ,task_ds
        ,store_code
        ,pos_store_id
        ,customer_code
        ,store_name
        ,task_name
        ,task_receive_time
        ,dish_id
        ,dish_code
        ,dish_unicode
        ,dish_name
        -- ,standard_name
        ,dish_type
        -- ,dish_price
        -- ,task_price
        ,inventory
        ,task_sales_quantity
        ,dish_money_total
        ,task_money_total
        ,task_sale_money
        ,material_code
        ,material_name
        ,material_group_id_adj
        ,safe_day
        ,short_flag
        ,is_cover
        ,recommend_cnt_30
        ,leading_time
        ,open_goods
        ,recommend_date
        ,sale_start_dt
        ,sale_end_dt
        ,day_diff
        ,order_date
        ,est_receive_dt
        ,recommendnum
        ,recommend_yy
        ,recommend_zt
        ,forecast_after_tomorrow
        ,org_order_qty
        ,real_order_qty
        ,is_order_cancel
        -- ,received_qty_until_bizdate
        ,begin_available_stock
        ,begin_available_stock_group
        ,sales_amount
        ,sales_amount_group
        ,bp_sales
        ,bp_sales_save
        ,bp_sales_group
        ,bp_forecast
        ,replace_recommendnum
        ,replace_recommend_cnt
        ,order_unit_code
        ,target_inventory
        ,calc_beginning_inventory
        ,spec_num
        ,adjust_num
        ,spec_from_log
        ,hood_from_log
        ,hood_sign
        ,recommendunitcode
        ,unit_denominator
        ,unit_molecule
        ,is_status
        -- ,has_sale
        ,rn
FROM    combine_result

