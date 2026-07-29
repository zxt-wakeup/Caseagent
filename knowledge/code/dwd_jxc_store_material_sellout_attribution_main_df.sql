--@exclude_output=argo_2.dwd_jxc_store_material_sellout_attribution_main_df
--@exclude_input=argo_2.src_feishu_argo_mid_store_df
--odps sql 
--********************************************************************--
--创建时间:2026-06-15 13:05:04
--创建者:张文修-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容

--********************************************************************--

-- 物料缺货归因主逻辑
-- 输出 CTE：
-- 1. attribution_group：一级归因底表
-- 2. reason_agg_level1：一级归因结果
-- 3. reason_res：二级归因底表
-- 4. reason_agg_level2：二级归因结果


set odps.sql.type.system.odps2 = true;

-- CREATE TABLE IF NOT EXISTS argo_2_dev.dwd_jxc_store_material_sellout_attribution_main_df (
--     adb_time                         STRING COMMENT '归因日期',
--     store_code                       STRING COMMENT '门店编码',
--     pos_store_id                     STRING COMMENT 'POS门店ID',
--     customer_code                    STRING COMMENT '客户编码',
--     store_name                       STRING COMMENT '门店名称',
--     area                             STRING COMMENT '大区',
--     prov_name                        STRING COMMENT '省份名称',
--     city_name                        STRING COMMENT '城市名称',
--     buss_status_descr                STRING COMMENT '门店营业状态',
--     mid_store_flag                   BIGINT COMMENT '中台门店标识',
--     dish_code                        STRING COMMENT '菜品编码',
--     dish_name                        STRING COMMENT '菜品名称',
--     dish_type_name1                  STRING COMMENT '菜品一级类型',
--     dish_type_name2                  STRING COMMENT '菜品二级类型',
--     create_time                      STRING COMMENT '沽清创建时间',
--     cancle_time                      STRING COMMENT '沽清取消时间',
--     task_start_dt                    STRING COMMENT '任务开始日期',
--     dish_on_status                   STRING COMMENT '菜品上架状态',
--     dish_off_status                  STRING COMMENT '菜品下架状态',
--     material_code                    STRING COMMENT '物料编码',
--     material_name                    STRING COMMENT '物料名称',
--     material_group_id                STRING COMMENT '替换物料组ID',
--     material_group_id_adj            STRING COMMENT '归因聚合物料组ID，无替换组时取物料编码',
--     parent_category_name             STRING COMMENT '物料父类目名称',
--     category_name                    STRING COMMENT '物料类目名称',
--     storage_mode_label               STRING COMMENT '存储方式标签',
--     is_sa                            STRING COMMENT '是否SA',
--     open_goods                       BIGINT COMMENT '门店物料开货配置标识',
--     order_date                       STRING COMMENT '订货日期',
--     recommend_date                   STRING COMMENT '推荐日期',
--     est_receive_dt                   STRING COMMENT '预计到货日期',
--     start_dt                         STRING COMMENT 'BP销量统计开始日',
--     end_dt                           STRING COMMENT 'BP销量统计结束日',
--     day_diff                         STRING COMMENT 'BP销量统计周期',
--     leading_time                     BIGINT COMMENT '到货周期',
--     forecast_after_tomorrow          DOUBLE COMMENT '后日预测',
--     bp_forecast                      DOUBLE COMMENT 'BP窗口预测销量',
--     replace_recommendnum             DOUBLE COMMENT '替换物料组推荐开货量合计',
--     org_order_qty                    DOUBLE COMMENT '原始下单量-基础单位',
--     real_order_qty                   DOUBLE COMMENT '实际发货量-基础单位',
--     received_qty_until_bizdate       DOUBLE COMMENT '截至业务日签收量-基础单位',
--     accept                           BIGINT COMMENT '是否采纳推荐量',
--     replace_recommend_cnt            BIGINT COMMENT '替换物料组推荐物料数',
--     begin_available_stock_group      DOUBLE COMMENT '物料组期初库存',
--     sales_amount_group               DOUBLE COMMENT '物料组单日实际销量',
--     bp_sales_group                   DOUBLE COMMENT '物料组BP窗口实际销量',
--     sellout_group                    BIGINT COMMENT '物料组是否缺货',
--     begin_available_stock            DOUBLE COMMENT '期初库存',
--     sales_amount                     DOUBLE COMMENT '单日实际销量',
--     bp_sales                         DOUBLE COMMENT 'BP窗口实际销量',
--     bp_sales_save                    DOUBLE COMMENT '历史存表BP窗口实际销量',
--     sellout                          BIGINT COMMENT '物料是否缺货',
--     target_inventory                 DOUBLE COMMENT '目标库存',
--     calc_beginning_inventory         DOUBLE COMMENT '算法预测期初库存',
--     recommendnum                     DOUBLE COMMENT '算法推荐开货量',
--     recommendnum_base_unit           DOUBLE COMMENT '推荐开货量-基础单位',
--     spec_num                         DOUBLE COMMENT '规格数量-基础单位',
--     adjust_num                       DOUBLE COMMENT '修正订货数-基础单位',
--     hood_sign                        STRING COMMENT '兜底标识',
--     reason_level_1                   STRING COMMENT '菜品沽清一级原因',
--     reason_level_2                   STRING COMMENT '菜品沽清二级原因',
--     reason                           STRING COMMENT '一级缺货归因',
--     sub_reason                       STRING COMMENT '二级缺货归因',
--     order_issue_flag                 BIGINT COMMENT '是否进入物料缺货归因',
--     case_cnt                         BIGINT COMMENT '归因样本总数'
-- )
-- COMMENT '门店物料缺货归因主表'
-- PARTITIONED BY (
--     ds STRING COMMENT '业务日期yyyymmdd'
-- );

WITH attribution_base AS (
    SELECT  adb_time
            ,store_code
            ,pos_store_id
            ,customer_code
            ,store_name

            ,dish_code
            ,dish_name
            ,create_time
            ,cancle_time
            ,material_code
            ,material_name
            ,material_group_id
            ,reason_level_1
            ,reason_level_2
            ,leading_time
            ,open_goods
            ,recommendnum
            ,recommendnum AS recommendnum_base_unit
            ,recommend_yy
            ,recommend_zt

            ,forecast_after_tomorrow
            ,sale_start_dt as start_dt
            ,sale_end_dt as end_dt
            ,day_diff
            ,CASE WHEN is_status in (0,3) THEN 0 ELSE is_status END AS is_status -- 0,3优先排序

            ,recommend_date
            ,order_date
            ,est_receive_dt
            ,real_order_qty
            ,org_order_qty
            ,received_qty_until_bizdate
            ,bp_forecast
            ,begin_available_stock
            ,begin_available_stock_group
            ,sales_amount
            ,sales_amount_group
            ,bp_sales
            ,bp_sales_save
            ,bp_sales_group
            ,replace_recommendnum
            ,replace_recommend_cnt
            ,CASE
                WHEN NVL(begin_available_stock_group, 0) - NVL(sales_amount_group, 0) <= 0
                AND (
                    reason_level_2 IN ('门店减量', '门店漏开', '其他', '', '正向销售波动', '售完下架', '备菜计划不足')
                    OR reason_level_2 IS NULL
                )
                THEN 1
                ELSE 0
            END AS order_issue_flag
            ,spec_num
            ,adjust_num
            ,target_inventory
            ,hood_sign
            ,order_unit_code
            ,unit_denominator
            ,unit_molecule
            ,calc_beginning_inventory 
            , material_group_sellout_numerator -- 菜品共有多少个缺货物料组
            , material_sellout_numerator -- 物料是否缺货
            , replace_sellout_numerator -- 物料组是否缺货
            , has_sale
            , rn
    FROM    argo_2_dev.dwd_jxc_store_material_sellout_attribution_preprocess_df
    WHERE   ds = '${bizdate}'
    AND     adb_time = '${bizdate}'
)
,attribution_preprocess AS (
    SELECT  *
            ,COUNT(*) OVER () AS case_cnt
            ,CASE WHEN begin_available_stock - sales_amount <= 0.1 THEN 1 ELSE 0 END AS sellout
            ,CASE WHEN NVL(begin_available_stock_group - sales_amount_group, 0) <= 0.1 THEN 1 ELSE 0 END AS sellout_group
            ,CASE WHEN NVL(real_order_qty, 0) = replace_recommendnum THEN 1 ELSE 0 END AS accept
            ,NVL(material_group_id, material_code) AS material_group_id_adj
            ,NVL(recommendnum, 0) AS recommendnum_fill
            ,NVL(recommend_yy, 0) AS recommend_yy_fill
            ,NVL(recommend_zt, 0) AS recommend_zt_fill
            ,CASE WHEN forecast_after_tomorrow IS NULL OR forecast_after_tomorrow = '' THEN 0 ELSE CAST(forecast_after_tomorrow AS DOUBLE) END AS forecast_after_tomorrow_fill
            ,NVL(begin_available_stock, 0) AS begin_available_stock_fill
            ,NVL(begin_available_stock_group, 0) AS begin_available_stock_group_fill
            ,NVL(bp_sales, 0) AS bp_sales_fill
            ,NVL(real_order_qty, 0) AS real_order_qty_fill
            ,NVL(org_order_qty, 0) AS org_order_qty_fill
            ,NVL(bp_sales_save, 0) AS bp_sales_save_fill
            ,ROUND(NVL(sales_amount, 0), 3) AS sales_amount_fill
            ,ROUND(NVL(sales_amount_group, 0), 3) AS sales_amount_group_fill
            ,ROUND(NVL(bp_sales_group, 0), 3) AS bp_sales_group_fill
    FROM    attribution_base
)
-- 优先选择可替换集中有订货的物料
,attribution_order AS (
    SELECT  *
            ,ROW_NUMBER() OVER (
                PARTITION BY store_code
                             ,pos_store_id
                             ,customer_code
                             ,store_name
                             ,dish_code
                             ,material_group_id_adj
                ORDER BY CASE WHEN recommend_date IS NULL THEN 1 ELSE 0 END
                         ,recommend_date DESC
            ) AS rn_group
    FROM    attribution_preprocess
)

-- 一级归因聚合底表
-- 按照可替换物料集汇总
,attribution_group_agg AS (
    SELECT  MAX(adb_time) AS adb_time
            ,store_code
            ,pos_store_id
            ,customer_code
            ,store_name
            ,dish_code
            ,material_group_id_adj
            ,MAX(CASE WHEN rn_group = 1 THEN dish_name END) AS dish_name
            ,MAX(open_goods) AS open_goods
            ,MAX(order_issue_flag) AS order_issue_flag -- 物料组有缺货的则缺货问题
            ,MAX(order_date) AS order_date
            ,MAX(CASE WHEN rn_group = 1 THEN recommend_date END) AS recommend_date
            ,MAX(CASE WHEN rn_group = 1 THEN est_receive_dt END) AS est_receive_dt
            ,MAX(CASE WHEN rn_group = 1 THEN start_dt END) AS start_dt
            ,MAX(CASE WHEN rn_group = 1 THEN end_dt END) AS end_dt
            ,MAX(CASE WHEN rn_group = 1 THEN day_diff END) AS day_diff
            ,MAX(CASE WHEN rn_group = 1 THEN material_code END) AS material_code
            ,SUM(NVL(bp_forecast, 0)) AS bp_forecast
            ,MAX(replace_recommendnum) AS replace_recommendnum
            ,MAX(replace_recommend_cnt) AS replace_recommend_cnt
            ,MAX(CASE WHEN rn_group = 1 THEN accept END) AS accept
            ,SUM(NVL(received_qty_until_bizdate, 0)) AS received_qty_until_bizdate
            ,MAX(begin_available_stock_group_fill) AS begin_available_stock_group
            ,MAX(sales_amount_group_fill) AS sales_amount_group
            ,MAX(bp_sales_group_fill) AS bp_sales_group
            ,MAX(sellout_group) AS sellout_group
            ,SUM(forecast_after_tomorrow_fill) AS forecast_after_tomorrow
            ,SUM(real_order_qty_fill) AS real_order_qty
            ,SUM(recommendnum_fill) AS recommendnum
            ,SUM(recommend_yy_fill) AS recommend_yy
            ,SUM(recommend_zt_fill) AS recommend_zt
            ,SUM(org_order_qty_fill) AS org_order_qty
            ,SUM(begin_available_stock_fill) AS begin_available_stock
            ,MAX(sales_amount_fill) AS sales_amount
            ,SUM(bp_sales_fill) AS bp_sales
            ,SUM(bp_sales_save_fill) AS bp_sales_save
            ,MAX(case_cnt) AS case_cnt
            ,MAX(CASE WHEN rn_group = 1 THEN reason_level_1 END) AS reason_level_1
            ,MAX(CASE WHEN rn_group = 1 THEN reason_level_2 END) AS reason_level_2
            -- ,MAX(CASE WHEN rn_group = 1 THEN bp END) AS bp
            ,min(sellout) AS sellout -- 物料组是否缺货
            ,MIN(is_status) as is_status -- 找到状态码为0的
            ,max(has_sale) as has_sale 
            ,min(rn) as rn 
    FROM    attribution_order
    GROUP BY store_code
             ,pos_store_id
             ,customer_code
             ,store_name
             ,dish_code
             ,material_group_id_adj
)

-- 一级归因底表
,attribution_group AS (
    SELECT  adb_time
            ,store_code
            ,pos_store_id
            ,customer_code
            ,store_name
            ,dish_code
            ,material_group_id_adj
            ,dish_name
            ,open_goods
            ,order_issue_flag
            ,order_date
            ,recommend_date
            ,est_receive_dt
            ,start_dt
            ,end_dt
            ,day_diff
            ,material_code
            ,bp_forecast
            ,replace_recommendnum
            ,replace_recommend_cnt
            ,accept
            ,received_qty_until_bizdate
            ,begin_available_stock_group
            ,sales_amount_group
            ,bp_sales_group
            ,sellout_group
            ,forecast_after_tomorrow
            ,real_order_qty
            ,recommendnum
            ,recommend_yy
            ,recommend_zt 
            ,org_order_qty
            ,begin_available_stock
            ,sales_amount
            ,bp_sales
            ,bp_sales_save
            ,case_cnt
            ,reason_level_1
            ,reason_level_2
            ,sellout
            ,is_status
            ,has_sale
            ,rn
            ,CASE
                WHEN sellout_group = 0 THEN '不缺货'
                WHEN open_goods = 0 THEN '非智能开货'
                WHEN replace_recommend_cnt > 0
                     AND recommend_date IS NULL
                     AND rn>1
                    THEN '未开货(可替换物料)'
                WHEN recommend_date IS NULL
                    THEN '未开货(其他)'
                WHEN received_qty_until_bizdate < real_order_qty
                    AND real_order_qty + begin_available_stock_group - sales_amount > 0 -- 到货足以覆盖消耗
                    THEN '物流问题'
                WHEN real_order_qty >= recommendnum
                    THEN '算法推荐偏低'
                WHEN recommend_yy < recommendnum
                    THEN '策略运营调低'
                WHEN recommend_zt < recommendnum
                    THEN '中台调低'
                WHEN real_order_qty < recommendnum
                    THEN '门店少开'
                ELSE '其他'
             END AS reason
    FROM    attribution_group_agg
)

-- -- 一级归因结果聚合
-- ,reason_agg_level1 AS (
--     SELECT  reason AS `一级缺货归因`
--             ,COUNT(*) AS `案例数量`
--             ,ROUND(CAST(COUNT(*) AS DOUBLE) / NULLIF(CAST(MAX(case_cnt) AS DOUBLE), 0), 3) AS `归因占比`
--     FROM    attribution_group
--     GROUP BY reason
-- )

,calculation_break_ordered AS (
    SELECT  *
            ,ROW_NUMBER() OVER (
                PARTITION BY pos_store_id
                             ,material_group_id_adj
                ORDER BY CASE WHEN recommend_date IS NULL THEN 1 ELSE 0 END
                         ,recommend_date DESC
            ) AS rn_hood
    FROM    attribution_preprocess
)

-- 下钻
,calculation_break_group AS ( 
    SELECT  pos_store_id
            ,material_group_id_adj
            ,MAX(CASE WHEN rn_hood = 1 THEN recommend_date END) AS recommend_date
            ,SUBSTR(MAX(CASE WHEN rn_hood = 1 THEN material_name END), 1, 6) AS material_name
            ,MAX(CASE WHEN rn_hood = 1 THEN material_group_id END) AS material_group_id
            ,SUM(recommendnum_fill) AS recommendnum
            ,SUM(NVL(recommendnum_base_unit, 0)) AS recommendnum_base_unit
            ,SUM(NVL(spec_num, 0)) AS spec_num
            ,SUM(NVL(adjust_num, 0)) AS adjust_num
            ,SUM(NVL(target_inventory, 0)) AS target_inventory
            ,MAX(CASE WHEN rn_hood = 1 THEN hood_sign END) AS hood_sign
            ,MAX(CASE WHEN rn_hood = 1 THEN leading_time END) AS leading_time
            ,MAX(CASE WHEN rn_hood = 1 THEN est_receive_dt END) AS est_receive_dt
            ,SUM(begin_available_stock_group_fill) AS begin_available_stock_group
            ,SUM(begin_available_stock_fill) AS begin_available_stock
            ,SUM(NVL(calc_beginning_inventory, 0)) AS calc_beginning_inventory
            ,SUM(NVL(received_qty_until_bizdate, 0)) AS received_qty_until_bizdate
    FROM    calculation_break_ordered
    GROUP BY pos_store_id
             ,material_group_id_adj
)

,sub_reason_group AS (
    SELECT  adb_time
            ,store_code
            ,pos_store_id
            ,customer_code
            ,store_name
            ,dish_code
            ,material_group_id_adj
            ,dish_name
            ,open_goods
            ,order_issue_flag
            ,order_date
            ,is_status
            ,has_sale
            ,rn
            ,recommend_date
            ,est_receive_dt
            ,start_dt
            ,end_dt
            ,day_diff
            ,material_code
            ,bp_forecast
            ,replace_recommendnum
            ,replace_recommend_cnt
            ,accept
            ,received_qty_until_bizdate
            ,begin_available_stock_group
            ,sales_amount_group
            ,bp_sales_group
            ,sellout_group
            ,forecast_after_tomorrow
            ,real_order_qty
            ,recommendnum
            ,recommend_yy
            ,recommend_zt 
            ,org_order_qty
            ,begin_available_stock
            ,sales_amount
            ,bp_sales
            ,bp_sales_save
            ,case_cnt
            ,reason_level_1
            ,reason_level_2
            ,sellout
            ,reason
    FROM    attribution_group
)

-- 二级归因底表
,reason_res AS (
    SELECT  a.adb_time
            ,a.store_code
            ,a.pos_store_id
            ,a.customer_code
            ,a.store_name
            ,a.dish_code
            ,a.material_group_id_adj
            ,a.dish_name
            ,a.open_goods
            ,a.order_issue_flag
            ,a.order_date
            ,a.is_status
            ,a.has_sale
            ,a.rn
            ,a.recommend_date
            ,a.est_receive_dt
            ,a.start_dt
            ,a.end_dt
            ,a.day_diff
            ,a.material_code
            ,a.bp_forecast
            ,a.replace_recommendnum
            ,a.replace_recommend_cnt
            ,a.accept
            ,a.received_qty_until_bizdate
            ,a.sales_amount_group
            ,a.bp_sales_group
            ,a.sellout_group
            ,a.forecast_after_tomorrow
            ,a.real_order_qty
            ,a.recommendnum
            ,a.recommend_yy 
            ,a.recommend_zt 
            ,a.org_order_qty
            ,a.begin_available_stock
            ,a.bp_sales
            ,a.bp_sales_save
            ,a.case_cnt
            ,a.reason_level_1
            ,a.reason_level_2
            ,a.sales_amount
            ,a.sellout
            ,a.reason
            ,b.material_name
            ,b.material_group_id
            ,b.recommendnum_base_unit
            ,b.spec_num
            ,b.adjust_num
            ,b.target_inventory
            ,b.hood_sign
            ,b.leading_time
            ,b.calc_beginning_inventory
            ,b.begin_available_stock_group
            ,CASE
                WHEN a.reason <> '算法推荐偏低' THEN a.reason
                WHEN b.hood_sign = 'true'
                     AND b.adjust_num <= b.spec_num
                    THEN '兜底问题'
                WHEN a.bp_forecast <= a.sales_amount
                    THEN '预测偏低'
                WHEN (
                        b.begin_available_stock_group < b.calc_beginning_inventory
                        AND b.calc_beginning_inventory > 0
                     )
                     OR (
                        b.begin_available_stock_group < b.calc_beginning_inventory
                        AND b.begin_available_stock_group > 0
                     )
                    THEN '预估期初库存偏高'
                ELSE '其他(安全库存/规格/运筹)'
             END AS sub_reason
    FROM    sub_reason_group a
    LEFT JOIN calculation_break_group b
    ON      a.pos_store_id = b.pos_store_id
    AND     a.material_group_id_adj = b.material_group_id_adj
    AND     (
                a.recommend_date = b.recommend_date
                OR (a.recommend_date IS NULL AND b.recommend_date IS NULL)
            )
)

-- -- 二级归因结果聚合
-- ,reason_agg_level2 AS (
--     SELECT  reason AS `一级缺货归因`
--             ,sub_reason AS `二级缺货归因`
--             ,COUNT(*) AS `案例数量`
--             ,ROUND(CAST(COUNT(*) AS DOUBLE) / NULLIF(CAST(MAX(case_cnt) AS DOUBLE), 0), 3) AS `归因占比`
--     FROM    reason_res
--     GROUP BY reason
--              ,sub_reason
-- )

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

, basic_information as (
    SELECT
        adb_time

        , store_code
        , prov_name
        , city_name
        , buss_status_descr

        , dish_code
        , dish_type_name1
        , dish_type_name2
        , create_time
        , cancle_time 
        , task_start_dt
        , dish_on_status
        , dish_off_status

        , material_code
        , parent_category_name
        , category_name
        , storage_mode_label
        , is_sa

    FROM alg_prd.ads_alg_jxc_sellout_sealstock_attribution_di a
    WHERE a.ds = '${bizdate}'
    and a.adb_time = '${bizdate}'
)

-- 最终输出结果
,combine_result as (
    SELECT  
        a.adb_time

        ,a.store_code
        ,a.pos_store_id
        ,a.customer_code
        ,a.store_name
        ,d.area
        ,b.prov_name
        ,b.city_name
        ,b.buss_status_descr
        , NVL(c.mid_store_flag, 0) as mid_store_flag

        ,a.dish_code
        ,a.dish_name
        , b.dish_type_name1
        , b.dish_type_name2
        ,b.create_time
        ,b.cancle_time 
        , b.task_start_dt
        , b.dish_on_status
        , b.dish_off_status

        ,a.material_code
        ,a.material_name
        ,a.material_group_id 
        ,a.material_group_id_adj
        , b.parent_category_name
        , b.category_name
        , b.storage_mode_label
        , b.is_sa

        ,a.open_goods
        ,a.order_date
        ,a.recommend_date
        ,a.est_receive_dt
        ,a.start_dt
        ,a.end_dt
        ,a.day_diff
        ,a.leading_time

        ,a.forecast_after_tomorrow
        ,a.bp_forecast
        ,a.replace_recommendnum --可替换集的总推荐开货量
        ,a.org_order_qty --可替换集的总开货量
        ,a.real_order_qty --可替换集的总实际开货量
        ,a.received_qty_until_bizdate
        ,a.accept

        ,a.replace_recommend_cnt
        ,a.begin_available_stock_group
        ,a.sales_amount_group
        ,a.bp_sales_group
        ,a.sellout_group

        ,a.begin_available_stock
        ,a.sales_amount
        ,a.bp_sales
        ,a.bp_sales_save
        ,a.sellout

        ,a.target_inventory
        ,a.calc_beginning_inventory
        ,a.recommendnum --可替换集的总推荐开货量
        ,a.recommendnum_base_unit
        ,a.spec_num
        ,a.adjust_num
        ,a.hood_sign

        ,CASE
            WHEN a.order_issue_flag = 1 AND a.sellout_group = 1
                THEN '物料缺货'
            ELSE a.reason_level_1
         END AS reason_level_1
        ,CASE
            WHEN a.order_issue_flag = 1 AND a.sellout_group = 1
                THEN a.sub_reason
            ELSE a.reason_level_2
         END AS reason_level_2
        ,a.reason
        ,a.sub_reason
        ,a.order_issue_flag

        ,a.case_cnt
        ,a.is_status
        ,a.has_sale
        ,a.rn 
        ,CASE 
        WHEN forecast_after_tomorrow = 0 AND is_status in (1,2) AND (has_sale=0 OR NVL(rn, 2)>1) THEN 1  -- 无历史销量、可替换物料
        WHEN forecast_after_tomorrow = 0 and NVL(rn, 2)>1 and reason = '未开货(可替换物料)' THEN 1 -- 非开货物料
        ELSE 0 END AS status_issue

        ,a.recommend_yy
        ,a.recommend_zt 

FROM    reason_res a 
left join  basic_information b 
on a.adb_time = b.adb_time
and a.store_code = b.store_code 
and a.dish_code = b.dish_code 
and a.material_code = b.material_code
LEFT JOIN mid_store c 
ON a.store_name = c.store_name 
LEFT JOIN store_area d 
ON a.pos_store_id = d.shop_id 
)

-- 菜品维度，筛选没有状态问题的
,filter_result_final AS (
    SELECT *
    FROM (
        SELECT
            a.*,
            COUNT(DISTINCT material_group_id_adj) OVER (
                PARTITION BY
                    store_code,
                    pos_store_id,
                    customer_code,
                    dish_code
            ) AS material_group_cnt
        FROM combine_result a
    ) t
    WHERE material_group_cnt = 1
       OR (
           material_group_cnt > 1
           AND status_issue = 0
       )
)

-- 存全表
INSERT OVERWRITE TABLE argo_2.dwd_jxc_store_material_sellout_attribution_main_df PARTITION(ds='${bizdate}')
SELECT  adb_time
        ,store_code
        ,pos_store_id
        ,customer_code
        ,store_name
        ,area
        ,prov_name
        ,city_name
        ,buss_status_descr
        ,mid_store_flag
        ,dish_code
        ,dish_name
        ,dish_type_name1
        ,dish_type_name2
        ,create_time
        ,cancle_time
        ,task_start_dt
        ,dish_on_status
        ,dish_off_status
        ,material_code
        ,material_name
        ,material_group_id
        ,material_group_id_adj
        ,parent_category_name
        ,category_name
        ,storage_mode_label
        ,is_sa
        ,open_goods
        ,order_date
        ,recommend_date
        ,est_receive_dt
        ,start_dt
        ,end_dt
        ,day_diff
        ,leading_time
        ,forecast_after_tomorrow
        ,bp_forecast
        ,replace_recommendnum
        ,org_order_qty
        ,real_order_qty
        ,received_qty_until_bizdate
        ,accept
        ,replace_recommend_cnt
        ,begin_available_stock_group
        ,sales_amount_group
        ,bp_sales_group
        ,sellout_group
        ,begin_available_stock
        ,sales_amount
        ,bp_sales
        ,bp_sales_save
        ,sellout
        ,target_inventory
        ,calc_beginning_inventory
        ,recommendnum
        ,recommendnum_base_unit
        ,spec_num
        ,adjust_num
        ,hood_sign
        ,reason_level_1
        ,reason_level_2
        ,reason
        ,sub_reason
        ,order_issue_flag
        ,case_cnt
        ,is_status
        ,has_sale
        ,rn
        -- ,status_issue
        ,recommend_yy
        ,recommend_zt
        
FROM    filter_result_final 



-- with table1 as (
--     SELECT  store_code
--             ,material_code
--             ,dish_code
--             -- ,a.dish_unicode 
--     FROM    alg_prd.dwd_dish_status_df a
--     LEFT JOIN   (
--                     SELECT  dish_unicode
--                             ,dish_code
--                     FROM    cmdm.dim_itm_dish
--                     WHERE   ds = '20260702'
--                     GROUP BY dish_unicode
--                                 ,dish_code
--                 ) b
--     ON      a.dish_unicode = b.dish_unicode
--     WHERE   ds = '20260702'
--         and is_delete='N'
--     GROUP BY store_code
--                 ,material_code
--                 ,dish_code
-- )

-- select * from table1 where dish_code = 90005593
-- and store_code = 111344

    
-- select * from argo_2_dev.dwd_jxc_store_material_sellout_attribution_main_df where ds='${bizdate}'
