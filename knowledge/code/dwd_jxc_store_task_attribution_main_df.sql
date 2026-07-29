--@exclude_input=argo_2.dwd_jxc_scm_material_unit_base_df
--@exclude_input=udi.ods_supc_gyl_t_hi_order_item_hh_df
--@exclude_input=udi.ods_supc_gyl_t_hi_order_hh_df
--@exclude_input=argo_2.ads_beef_order_plan_di
--@exclude_input=udi.ods_chain_scm_white_shop_list_receive_df
--@exclude_input=argo_2.src_feishu_argo_mid_store_df
--odps sql 
--********************************************************************--
--创建时间:2026-07-08 22:13:54
--创建者:张文修-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


with 
attribution_org as (
    SELECT
        busi_date,
        store_code,
        pos_store_id,
        customer_code,
        store_name,
        task_name,
        task_receive_time,
        dish_id,
        dish_code,
        dish_unicode,
        dish_name,
        dish_type,
        inventory,
        task_sales_quantity,
        dish_money_total,
        task_money_total,
        task_sale_money,
        material_code,
        material_name,
        material_group_id_adj,
        safe_day,
        short_flag,
        is_cover,
        recommend_cnt_30,
        leading_time,
        open_goods,
        recommend_date,
        sale_start_dt,
        sale_end_dt,
        day_diff,
        order_date,
        est_receive_dt,
        recommendnum,
        recommend_yy,
        recommend_zt,
        forecast_after_tomorrow,
        org_order_qty,
        real_order_qty,
        is_order_cancel,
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
        rn,
        ds
    FROM argo_2_dev.dwd_jxc_store_task_attribution_preprocess_df
    where ds = '${bizdate}'
)

-- 鲜切肉临时逻辑
, beef_recommend as (
    select biz_date, pos_store_id, '1000538' as material_code, total_corr_cap_kg, ds as rec_ds
    from argo_2.ads_beef_order_plan_di
    WHERE ds = TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -1, 'dd'),'yyyymmdd')
    and biz_date = '${bizdate}'
)

,earliest_date AS (  --- 订单表只保存最近30天数据，取最早数据日期用于调整历史取数分区
    SELECT MIN(ds) AS min_ds
    FROM udi.ods_supc_gyl_t_hi_order_item_hh_df
)

--- 订货日 
, real_order_head AS (
    SELECT  a.order_code
            ,a.customer_code
            ,TO_CHAR(a.create_time,'yyyymmdd') AS order_date
            ,a.ds
            ,a.delivery_date
            ,a.order_status 
            ,case when a.order_status = 'cancel' then 1 else 0 end as order_cancel
    FROM    udi.ods_supc_gyl_t_hi_order_hh_df a
    WHERE   a.ds BETWEEN GREATEST(TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -2, 'dd'), 'yyyymmdd'), (SELECT min_ds FROM earliest_date))
            AND GREATEST(TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -1, 'dd'), 'yyyymmdd'), (SELECT min_ds FROM earliest_date))
    AND     a.hh = '23'
    AND     a.order_status IN ('finish','process','cancel')
    AND     TO_CHAR(a.create_time, 'yyyymmdd') = TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -1, 'dd'), 'yyyymmdd') 
    AND     REPLACE(SUBSTR(a.delivery_date, 1, 10), '-', '') = '${bizdate}' 
)

,real_order_item AS (
    SELECT  b.order_code
            ,b.sap_product_code
            ,b.line_no
            ,b.gaia_product_code
            ,b.order_num AS org_order_num
            ,NVL(b.real_ship_num,b.order_num) AS real_ship_num
            ,b.unit_no
            ,b.ds
            ,b.item_status
            ,case when b.item_status = 'cancel' then 1 else 0 end as item_cancel
    FROM    udi.ods_supc_gyl_t_hi_order_item_hh_df b
    WHERE   b.ds BETWEEN GREATEST(TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -2, 'dd'), 'yyyymmdd'), (SELECT min_ds FROM earliest_date))
            AND GREATEST(TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -1, 'dd'), 'yyyymmdd'), (SELECT min_ds FROM earliest_date))
    AND     b.hh = '23'
    AND     b.item_status IN ('ready','delivery','init','receipt')
    AND     b.sap_product_code = 1000538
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
)

,real_order_dedup AS (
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

, unit_base as (
    SELECT  material_base_unit_code
        ,material_unit_code
        ,material_code
        ,unit_denominator
        ,unit_molecule
FROM    argo_2.dwd_jxc_scm_material_unit_base_df
WHERE   ds = '${bizdate}'
)

,real_order_receive AS (
    SELECT  a.customer_code
            ,a.sap_product_code
            ,a.order_date
            ,a.delivery_date 
            ,CAST(SUM(NVL(a.org_order_num * c.unit_molecule / c.unit_denominator,0)) AS DOUBLE) AS org_order_qty
            ,CAST(SUM(NVL(a.real_ship_num * c.unit_molecule / c.unit_denominator,0)) AS DOUBLE) AS real_order_qty
            -- ,CAST(SUM(NVL(a.receive_num * c.unit_molecule / c.unit_denominator,0)) AS DOUBLE) AS received_qty_until_bizdate
            -- ,max(is_order_cancel) as is_order_cancel
    FROM    real_order_dedup a
    INNER JOIN unit_base c
    ON      a.sap_product_code = c.material_code
    AND     a.unit_no = c.material_unit_code
    GROUP BY a.customer_code
             ,a.sap_product_code
             ,a.order_date
             ,a.delivery_date
)


, attribution_base as (
    SELECT
        a.busi_date,
        a.store_code,
        a.pos_store_id,
        a.customer_code,
        a.store_name,
        a.task_name,
        a.task_receive_time,
        a.dish_id,
        a.dish_code,
        a.dish_unicode,
        a.dish_name,
        a.dish_type,
        a.inventory,
        a.task_sales_quantity,
        a.dish_money_total,
        a.task_money_total,
        a.task_sale_money,
        a.material_code,
        a.material_name,
        a.material_group_id_adj,
        a.safe_day,
        a.short_flag,
        a.is_cover,
        CASE
            WHEN b.total_corr_cap_kg IS NOT NULL THEN 30
            ELSE a.recommend_cnt_30
        END AS recommend_cnt_30,
        CASE
            WHEN b.total_corr_cap_kg IS NOT NULL THEN 1
            ELSE a.leading_time
        END AS leading_time,
        CASE
            WHEN b.total_corr_cap_kg IS NOT NULL THEN 1
            ELSE a.open_goods
        END AS open_goods,
        CASE
            WHEN b.total_corr_cap_kg IS NOT NULL THEN b.rec_ds
            ELSE a.recommend_date
        END AS recommend_date,
        CASE
            WHEN b.total_corr_cap_kg IS NOT NULL THEN a.busi_date
            ELSE a.sale_start_dt
        END AS sale_start_dt,
        CASE
            WHEN b.total_corr_cap_kg IS NOT NULL THEN TO_CHAR(DATEADD(TO_DATE(a.busi_date, 'yyyymmdd'), 1, 'dd'), 'yyyymmdd')
            ELSE a.sale_end_dt
        END AS sale_end_dt,
        CASE
            WHEN b.total_corr_cap_kg IS NOT NULL THEN 1
            ELSE a.day_diff
        END AS day_diff,
        CASE
            WHEN c.order_date IS NOT NULL THEN c.order_date
            ELSE a.order_date
        END AS order_date,
        CASE
            WHEN b.total_corr_cap_kg IS NOT NULL THEN a.busi_date
            ELSE a.est_receive_dt
        END AS est_receive_dt,
        CASE
            WHEN b.total_corr_cap_kg IS NOT NULL THEN b.total_corr_cap_kg
            ELSE a.recommendnum
        END AS recommendnum,
        CASE
            WHEN c.order_date IS NOT NULL THEN c.org_order_qty
            ELSE a.recommend_yy
        END AS recommend_yy,
        a.recommend_zt,
        a.forecast_after_tomorrow,
        CASE
            WHEN c.order_date IS NOT NULL THEN c.org_order_qty
            ELSE a.org_order_qty
        END AS org_order_qty,
        CASE
            WHEN c.order_date IS NOT NULL THEN c.real_order_qty
            ELSE a.real_order_qty
        END AS real_order_qty,
        a.is_order_cancel,
        a.begin_available_stock,
        a.begin_available_stock_group,
        a.sales_amount,
        a.sales_amount_group,
        a.bp_sales,
        a.bp_sales_save,
        a.bp_sales_group,
        CASE
            WHEN b.total_corr_cap_kg IS NOT NULL THEN b.total_corr_cap_kg
            ELSE a.bp_forecast
        END AS bp_forecast,
        a.replace_recommendnum,
        a.replace_recommend_cnt,
        a.order_unit_code,
        a.target_inventory,
        a.calc_beginning_inventory,
        a.spec_num,
        a.adjust_num,
        a.spec_from_log,
        a.hood_from_log,
        a.hood_sign,
        a.recommendunitcode,
        a.unit_denominator,
        a.unit_molecule,
        CASE
            WHEN b.total_corr_cap_kg IS NOT NULL THEN 0
            ELSE a.is_status
        END AS is_status,
        CASE
            WHEN b.total_corr_cap_kg IS NOT NULL THEN 1
            ELSE a.rn
        END AS rn    
    FROM attribution_org a 
    LEFT JOIN beef_recommend b 
    ON a.pos_store_id = b.pos_store_id
    AND a.material_code = b.material_code
    LEFT JOIN real_order_receive c 
    ON a.customer_code = c.customer_code
    AND a.material_code = c.sap_product_code
)

,attribution_res as (
    SELECT
        *,
        greatest(
            coalesce(recommendnum, 0),
            coalesce(recommend_yy, 0),
            coalesce(recommend_zt, 0),
            coalesce(real_order_qty, 0)
        ) as max_num,
        CASE
            WHEN recommend_cnt_30 = 0 OR is_cover = 0 OR is_cover is null
                THEN '非智能开货'
            WHEN recommend_date IS NULL OR real_order_qty = 0 OR real_order_qty IS NULL
                THEN '未开货'
            WHEN recommendnum > 0 AND recommendnum = greatest(
                coalesce(recommendnum, 0), coalesce(recommend_yy, 0),
                coalesce(recommend_zt, 0), coalesce(real_order_qty, 0)
            )
                THEN '算法推荐偏高'
            WHEN recommend_yy > 0 AND recommend_yy = greatest(
                coalesce(recommendnum, 0), coalesce(recommend_yy, 0),
                coalesce(recommend_zt, 0), coalesce(real_order_qty, 0)
            )
                THEN '运营推荐偏高'
            WHEN recommend_zt > 0 AND recommend_zt = greatest(
                coalesce(recommendnum, 0), coalesce(recommend_yy, 0),
                coalesce(recommend_zt, 0), coalesce(real_order_qty, 0)
            )
                THEN '中台推荐偏高'
            WHEN real_order_qty > 0 AND real_order_qty = greatest(
                coalesce(recommendnum, 0), coalesce(recommend_yy, 0),
                coalesce(recommend_zt, 0), coalesce(real_order_qty, 0)
            )
                THEN '门店多开'
            ELSE '其他'
        END as reason
    FROM attribution_base
)

, attribution_res_filter as (
    SELECT
        busi_date,
        store_code,
        pos_store_id,
        customer_code,
        store_name,
        task_name,
        task_receive_time,
        dish_id,
        dish_code,
        dish_unicode,
        dish_name,
        dish_type,
        inventory,
        task_sales_quantity,
        dish_money_total,
        task_money_total,
        task_sale_money,
        material_code,
        material_name,
        material_group_id_adj,
        safe_day,
        short_flag,
        is_cover,
        recommend_cnt_30,
        leading_time,
        open_goods,
        recommend_date,
        sale_start_dt,
        sale_end_dt,
        day_diff,
        order_date,
        est_receive_dt,
        recommendnum,
        recommend_yy,
        recommend_zt,
        forecast_after_tomorrow,
        org_order_qty,
        real_order_qty,
        is_order_cancel,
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
        rn,
        max_num,
        reason
    FROM (
        SELECT
            *,
            ROW_NUMBER() OVER (
                PARTITION BY busi_date, pos_store_id, dish_code, dish_unicode, material_code, material_group_id_adj
                ORDER BY recommend_cnt_30 DESC,
                         CASE WHEN recommend_date IS NOT NULL THEN 0 ELSE 1 END,
                         rn ASC
            ) as row_num
        FROM attribution_res
    ) t
    WHERE row_num = 1
),
attribution_res_final as (
    SELECT
        busi_date,
        store_code,
        pos_store_id,
        customer_code,
        store_name,
        task_name,
        task_receive_time,
        dish_id,
        dish_code,
        dish_unicode,
        dish_name,
        CASE
            WHEN reason <> '算法推荐偏高' THEN reason
            WHEN hood_sign = 'true' AND adjust_num > spec_num  THEN '兜底问题'
            WHEN bp_forecast > bp_sales_group THEN '预测偏高'
            WHEN (begin_available_stock_group > calc_beginning_inventory AND calc_beginning_inventory > 0)
                 OR (begin_available_stock_group > calc_beginning_inventory AND begin_available_stock_group > 0)
                THEN '预估期初库存偏低'
            ELSE '其他(安全库存/规格/运筹)'
         END AS dish_type,        
         inventory,
        task_sales_quantity,
        dish_money_total,
        task_money_total,
        task_sale_money,
        material_code,
        material_name,
        material_group_id_adj,
        CAST(safe_day AS BIGINT) as safe_day,
        short_flag,
        is_cover,
        recommend_cnt_30,
        leading_time,
        open_goods,
        recommend_date,
        sale_start_dt,
        sale_end_dt,
        CAST(day_diff AS BIGINT) as day_diff,
        order_date,
        est_receive_dt,
        recommendnum,
        recommend_yy,
        recommend_zt,
        forecast_after_tomorrow,
        org_order_qty,
        real_order_qty,
        is_order_cancel,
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
        CAST(is_status AS BIGINT) as is_status,
        rn,
        max_num,
        reason
    FROM (
        SELECT
            *,
            ROW_NUMBER() OVER (
                PARTITION BY busi_date, pos_store_id, dish_code, dish_unicode, material_group_id_adj
                ORDER BY recommend_cnt_30 DESC,
                         CASE WHEN recommend_date IS NOT NULL THEN 0 ELSE 1 END,
                         rn ASC
            ) as row_num
        FROM attribution_res_filter
    ) t
    WHERE row_num = 1
)

-- 基本信息（与沽清归因保持一致）
,mid_store AS (
    SELECT
        distinct store_name,
        1 AS mid_store_flag
    FROM argo_2.src_feishu_argo_mid_store_df
    WHERE ds = max_pt('argo_2.src_feishu_argo_mid_store_df')
      AND flag = '是'
      AND REPLACE(take_date, '-', '') <= '${bizdate}'
)

,store_area AS (
    SELECT distinct shop_id, area 
    FROM udi.ods_chain_scm_white_shop_list_receive_df
    WHERE ds = '${bizdate}'
)



,combine_result as (
    SELECT
        a.*
        ,b.mid_store_flag
        ,c.area
    FROM attribution_res_final a
    LEFT JOIN mid_store b
    ON a.store_name = b.store_name
    LEFT JOIN store_area c
    ON a.pos_store_id = c.shop_id
)

INSERT OVERWRITE TABLE argo_2.dwd_jxc_store_task_attribution_main_df PARTITION (ds = '${bizdate}')
SELECT * FROM combine_result;
-- select * from argo_2_dev.dwd_jxc_store_task_attribution_postprocess_2_df   where ds = '${bizdate}' 
-- CREATE TABLE IF NOT EXISTS argo_2_dev.dwd_jxc_store_task_attribution_main_df (
--     busi_date                    STRING  COMMENT '业务日期',
--     store_code                   STRING  COMMENT '门店编码',
--     pos_store_id                 STRING  COMMENT 'POS门店ID',
--     customer_code                STRING  COMMENT '客户编码',
--     store_name                   STRING  COMMENT '门店名称',
--     task_name                    STRING  COMMENT '任务名称',
--     task_receive_time            STRING  COMMENT '任务接收时间',
--     dish_id                      STRING  COMMENT '菜品ID',
--     dish_code                    STRING  COMMENT '菜品编码',
--     dish_unicode                 STRING  COMMENT '菜品统一码',
--     dish_name                    STRING  COMMENT '菜品名称',
--     dish_type                    STRING  COMMENT '菜品类型',
--     inventory                    DOUBLE  COMMENT '库存',
--     task_sales_quantity          DOUBLE  COMMENT '任务销量',
--     dish_money_total             DOUBLE  COMMENT '菜品金额合计',
--     task_money_total             DOUBLE  COMMENT '任务金额合计',
--     task_sale_money              DOUBLE  COMMENT '任务销售金额',
--     material_code                STRING  COMMENT '物料编码',
--     material_name                STRING  COMMENT '物料名称',
--     material_group_id_adj        STRING  COMMENT '物料组ID',
--     safe_day                     BIGINT  COMMENT '安全天数',
--     short_flag                   STRING  COMMENT '短保标识',
--     is_cover                     BIGINT  COMMENT '是否覆盖',
--     recommend_cnt_30             BIGINT  COMMENT '近30天推荐次数',
--     leading_time                 BIGINT  COMMENT '提前期',
--     open_goods                   DOUBLE  COMMENT '开货量',
--     recommend_date               STRING  COMMENT '推荐日期',
--     sale_start_dt                STRING  COMMENT '销售开始日期',
--     sale_end_dt                  STRING  COMMENT '销售结束日期',
--     day_diff                     BIGINT  COMMENT '天数差',
--     order_date                   STRING  COMMENT '订货日期',
--     est_receive_dt               STRING  COMMENT '预计收货日期',
--     recommendnum                 DOUBLE  COMMENT '算法推荐数',
--     recommend_yy                 DOUBLE  COMMENT '运营推荐数',
--     recommend_zt                 DOUBLE  COMMENT '中台推荐数',
--     forecast_after_tomorrow      DOUBLE  COMMENT '后天预测',
--     org_order_qty                DOUBLE  COMMENT '原始订货量',
--     real_order_qty               DOUBLE  COMMENT '实际订货量',
--     is_order_cancel              BIGINT  COMMENT '是否取消订货',
--     begin_available_stock        DOUBLE  COMMENT '期初可用库存',
--     begin_available_stock_group  DOUBLE  COMMENT '期初可用库存(组)',
--     sales_amount                 DOUBLE  COMMENT '销量',
--     sales_amount_group           DOUBLE  COMMENT '销量(组)',
--     bp_sales                     DOUBLE  COMMENT 'BP销量',
--     bp_sales_save                DOUBLE  COMMENT 'BP销量(留存)',
--     bp_sales_group               DOUBLE  COMMENT 'BP销量(组)',
--     bp_forecast                  DOUBLE  COMMENT 'BP预测',
--     replace_recommendnum         DOUBLE  COMMENT '替代推荐数',
--     replace_recommend_cnt        DOUBLE  COMMENT '替代推荐次数',
--     order_unit_code              STRING  COMMENT '订货单位编码',
--     target_inventory             DOUBLE  COMMENT '目标库存',
--     calc_beginning_inventory     DOUBLE  COMMENT '计算期初库存',
--     spec_num                     DOUBLE  COMMENT '规格数',
--     adjust_num                   DOUBLE  COMMENT '调整数',
--     spec_from_log                STRING  COMMENT '规格来源日志',
--     hood_from_log                STRING  COMMENT '罩来源日志',
--     hood_sign                    STRING  COMMENT '罩标识',
--     recommendunitcode            STRING  COMMENT '推荐单位编码',
--     unit_denominator             DOUBLE  COMMENT '单位分母',
--     unit_molecule                DOUBLE  COMMENT '单位分子',
--     is_status                    BIGINT  COMMENT '状态',
--     rn                           BIGINT  COMMENT '行号',
--     max_num                      DOUBLE  COMMENT '最大推荐/订货数',
--     reason                       STRING  COMMENT '归因原因',
--     mid_store_flag               BIGINT  COMMENT '中部门店标识',
--     area                         STRING  COMMENT '区域'
-- )
-- PARTITIONED BY (ds STRING COMMENT '分区日期')
-- ;
;
