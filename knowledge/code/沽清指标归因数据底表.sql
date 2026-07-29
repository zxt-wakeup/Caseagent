--odps sql 
--********************************************************************--
--创建时间:2026-05-19 11:06:18
--创建者:张文修-宋振组 
--所属主题：(例如：人事域)
--功能说明：门店物料库存归因明细
--加工逻辑：参数：${bizdate} 业务日 yyyymmdd；${todayhh} 库存快照分区（通常为当日小时，如 yyyymmddhh）
-- 前置任务：指标归因/dwd_jxc_order_base.sql（每日产出 argo_2_dev.dwd_jxc_order_store_material_price_df）
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


-- CREATE TABLE IF NOT EXISTS argo_2_dev.dwd_jxc_store_material_sell_out_attribute_base_df (
--     material_code STRING COMMENT '物料编码',
--     material_name STRING COMMENT '物料名称',
--     sku_code STRING COMMENT 'SKU编码',
--     material_group_id STRING COMMENT '替换物料集',
--     replace_material_names STRING COMMENT '替换物料名称集合',
--     replace_materials STRING COMMENT '替换物料编码集合',
--     parent_category_name STRING COMMENT '一级名称',
--     category_name STRING COMMENT '二级名称',
--     wastage_material_flag BIGINT COMMENT '消耗品标识',
--     storage_mode_label STRING COMMENT '温层',
--     material_base_unit_name STRING COMMENT '物料基础单位名称',
--     material_unit_name STRING COMMENT '单位名称',
--     area STRING COMMENT '大仓',
--     customer_code STRING COMMENT '客户编码',
--     pos_store_id STRING COMMENT 'POS门店ID',
--     store_code STRING COMMENT '门店编码',
--     store_name STRING COMMENT '门店名称',
--     bp_days BIGINT COMMENT '订货周期',
--     leading_time BIGINT COMMENT '到货周期',
--     sales_amount DOUBLE COMMENT '销售出库数量',
--     sales_money DOUBLE COMMENT '销售出库金额',
--     begin_available_stock DOUBLE COMMENT '期初可用库存',
    -- begin_available_stock_money DOUBLE COMMENT '期初可用库存金额',
    -- receive_amount DOUBLE COMMENT '到货数量',
    -- receive_money DOUBLE COMMENT '到货金额',
    -- return_amount DOUBLE COMMENT '退货数量',
    -- return_money DOUBLE COMMENT '退货金额',
    -- sellout_numerator BIGINT COMMENT '缺货分子',
    -- sellout_denominator BIGINT COMMENT '缺货分母',
    -- sellout_rate BIGINT COMMENT '缺货率',
    -- sellout_dish STRING COMMENT '缺货菜品',
    -- sellout_hours STRING COMMENT '缺货小时',
    -- replace_sellout_numerator BIGINT COMMENT '替换物料缺货分子',
    -- replace_sellout_denominator BIGINT COMMENT '替换物料缺货分母',
    -- replace_sellout_rate BIGINT COMMENT '替换物料缺货率',
    -- turnover STRING COMMENT '周转天数',
    -- actual_delivery_qty DOUBLE COMMENT '实际到货数量',
    -- plan_delivery_qty DOUBLE COMMENT '计划到货数量',
    -- cover_numerator BIGINT COMMENT '物料覆盖分子',
    -- cover_denominator BIGINT COMMENT '物料覆盖分母',
    -- cover_rate BIGINT COMMENT '物料覆盖率',
    -- algo_acceptance_numerator BIGINT COMMENT '推荐开货采纳分子',
    -- algo_acceptance_denominator BIGINT COMMENT '推荐开货采纳分母',
    -- algo_acceptance_rate BIGINT COMMENT '推荐开货采纳率',
    -- automation_numerator BIGINT COMMENT '自动化率分子',
    -- automation_denominator BIGINT COMMENT '自动化率分母',
    -- automation_rate BIGINT COMMENT '自动化率',
--     forecast_t1 DOUBLE COMMENT 'T-1预测量',
--     t1_forecast_bias DOUBLE COMMENT 'T-1预测偏差',
--     forecast_t2 DOUBLE COMMENT 'T-2预测量',
--     t2_forecast_bias DOUBLE COMMENT 'T-2预测偏差',
--     order_date_recommend_base_unit DOUBLE COMMENT 'T-2算法开货量-基础单位',
--     order_date_recommend_unit DOUBLE COMMENT 'T-2算法开货量-订货单位',
--     order_date_real_order_base_unit DOUBLE COMMENT 'T-2实际开货量-基础单位',
--     order_date_real_order_unit DOUBLE COMMENT 'T-2实际开货量-订货单位',
--     last_order_date STRING COMMENT '上次订货日期',
--     adjust_price DOUBLE COMMENT '订货成本价-订货单位',
--     unit_price DOUBLE COMMENT '订货成本价-基础单位',
--     material_unit_molecule DOUBLE COMMENT '单位换算分子',
--     material_unit_denominator DOUBLE COMMENT '单位换算分母'
-- )
-- COMMENT '门店物料基础数据底表'
-- PARTITIONED BY (
--     ds STRING COMMENT '业务日期yyyymmdd'
-- );


WITH
store_org AS (
    SELECT  DISTINCT
            customer_code
            ,pos_store_id
            ,store_code
    FROM    argo_2.ads_algo_gyl_base_organization_day_df
    WHERE   ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
    AND     customer_code IS NOT NULL
    AND     pos_store_id IS NOT NULL
    AND     store_code IS NOT NULL
)

,shop_material_cover_base as (
select a.customer_code
        ,b.material_code
        ,1 as is_cover
from store_org a
inner join (
    select distinct pos_store_id, material_code from argo_2.dwd_jxc_scm_store_material_order_freq_hf
    where ds = MAX_PT('argo_2.dwd_jxc_scm_store_material_order_freq_hf')
) b 
on a.pos_store_id = b.pos_store_id )

,store_area AS (
    SELECT  DISTINCT
            a.customer_code
            ,a.area
            ,b.pos_store_id
    FROM    udi.ods_chain_scm_white_shop_list_receive_df a
    INNER JOIN store_org b
    ON      a.customer_code = b.customer_code
    AND     a.shop_id = b.pos_store_id
    WHERE   a.ds = MAX_PT('udi.ods_chain_scm_white_shop_list_receive_df')
)


-- 1. 读取近30天日维度订单轻表，重算近30天最新门店价和区域均价
,order_daily_base AS (
    SELECT  customer_code
            ,store_code
            ,store_name
            ,pos_store_id
            ,city_code
            ,city_name
            ,material_code
            ,price
            ,create_time
            ,ds
    FROM    argo_2_dev.dwd_jxc_order_store_material_price_df
    WHERE   ds >= TO_CHAR(DATEADD(TO_DATE('${today}', 'yyyymmdd'), -30, 'dd'), 'yyyymmdd')
    AND     ds <= TO_CHAR(DATEADD(TO_DATE('${today}', 'yyyymmdd'), -1, 'dd'), 'yyyymmdd')
    AND     store_code IS NOT NULL
    AND     material_code IS NOT NULL
)
,stock_material_base AS (
    SELECT  DISTINCT
            store_code
            ,pos_store_id
            ,customer_code
            ,material_code
    FROM    order_daily_base
)
,store_material_dim AS (
    SELECT  customer_code
            ,MAX(store_name) AS store_name
            ,material_code
            ,MAX(city_code) AS city_code
            ,MAX(city_name) AS city_name
    FROM    order_daily_base
    GROUP BY customer_code
             ,material_code
)
,store_latest_price AS (
    SELECT  customer_code
            ,material_code
            ,city_code
            ,price AS store_price
            ,create_time
    FROM    (
                SELECT  customer_code
                        ,material_code
                        ,city_code
                        ,price
                        ,create_time
                        ,ds
                        ,ROW_NUMBER() OVER (
                            PARTITION BY customer_code, material_code
                            ORDER BY create_time DESC
                                    ,ds DESC
                        ) AS rn
                FROM    order_daily_base
                WHERE   price IS NOT NULL
            ) t
    WHERE   rn = 1
)
,mat_price AS (
    SELECT  material_code
            ,city_code
            ,AVG(store_price) AS material_price
    FROM    store_latest_price
    WHERE   city_code IS NOT NULL
    GROUP BY material_code
             ,city_code
)
,order_base AS (
    SELECT  sm.customer_code
            ,sm.material_code
            ,sm.store_name
            ,sm.city_code
            ,sm.city_name
            ,sp.store_price
            ,mp.material_price
            ,NVL(sp.store_price, mp.material_price) AS adjust_price
    FROM    store_material_dim sm
    LEFT JOIN store_latest_price sp
    ON      sm.customer_code = sp.customer_code
    AND     sm.material_code = sp.material_code
    LEFT JOIN mat_price mp
    ON      sm.material_code = mp.material_code
    AND     sm.city_code = mp.city_code
)

-- 2. 替换物料组（关系表最新分区）
,material_group_base AS (
    SELECT DISTINCT
        material_code,
        material_name,
        material_group_id
    FROM argo_2.src_jxc_scm_material_group_relation_df
    WHERE ds = MAX_PT('argo_2.src_jxc_scm_material_group_relation_df')
    AND dr = 'N'
)
,replace_material AS (
    SELECT  a.material_code
            ,a.material_group_id
            ,CASE
                WHEN MAX(b.material_code) IS NULL THEN a.material_name
                ELSE CONCAT_WS(',', COLLECT_LIST(b.material_name))
            END AS replace_material_names
            ,CASE
                WHEN MAX(b.material_code) IS NULL THEN a.material_code
                ELSE CONCAT_WS(',', COLLECT_LIST(b.material_code))
            END AS replace_materials
    FROM    material_group_base a
    LEFT JOIN material_group_base b
    ON      a.material_group_id = b.material_group_id
    AND     a.material_code <> b.material_code
    AND     a.material_group_id IS NOT NULL
    GROUP BY a.material_code
             ,a.material_group_id
             ,a.material_name
)

-- 3. 期初库存（快照分区 todayhh，store_code 非空；店料去重取 change_time 最新一条）
,begin_stock AS (
    SELECT  material_code
            ,surplus_available_stock
            ,available_stock AS begin_available_stock
            ,change_time AS last_stock_change_time
            ,material_unit_code
            ,material_unit_name
            ,pos_store_id
            ,material_name
    FROM    (
                SELECT  material_code
                        ,surplus_available_stock
                        ,available_stock
                        ,change_time
                        ,material_unit_code
                        ,material_unit_name
                        ,pos_store_id
                        ,material_name
                        ,ROW_NUMBER() OVER (
                            PARTITION BY pos_store_id, material_code
                            ORDER BY change_time DESC
                        ) AS rn
                FROM    argo_2.dwd_stock_goods_inventory_snapshot_di
                WHERE   ds = CONCAT('${today}', '08')
                AND     pos_store_id IS NOT NULL
            ) t
    WHERE   rn = 1
)

-- 4. 昨日库存变更汇总（变更表分区 = today-1）
,stock_change_raw AS (
    SELECT  shop_id
            ,shop_code
            ,material_code
            ,material_unit_code
            ,change_amount
            ,change_type
    FROM    (
                SELECT  t.*
                        ,ROW_NUMBER() OVER (
                            PARTITION BY id
                            ORDER BY etl_time DESC
                                    ,update_time DESC
                                    ,create_time DESC
                        ) AS rn
                FROM    udi.src_chain_scm_material_change_record_hi t
                WHERE   ds IN (
                            TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -1, 'dd'), 'yyyymmdd')
                            ,'${bizdate}'
                            ,'${today}'
                        )
                AND     change_time >= DATEADD(DATEADD(TO_DATE('${today}', 'yyyymmdd'), -1, 'dd'), 8, 'hh')
                AND     change_time < DATEADD(TO_DATE('${today}', 'yyyymmdd'), 8, 'hh')
                AND     change_type in ('REDUCE_SALE', 'ADD_ORDER_GOODS', 'REDUCE_GOODS_REFUND')
            ) t
    WHERE   rn = 1
)

,stock_change AS (
    SELECT  a.shop_id
            ,a.shop_code
            ,a.material_code
            ,a.change_amount * c.unit_molecule / c.unit_denominator AS change_amount
            ,a.change_type
            -- ,b.store_code
    FROM    stock_change_raw a
    -- INNER JOIN store_org b
    -- ON      a.shop_id = b.pos_store_id
    LEFT JOIN 
        (SELECT 
            material_base_unit_code,material_unit_code ,material_code,unit_denominator ,unit_molecule 
        FROM 
            argo_2.dwd_jxc_scm_material_unit_base_df
        WHERE ds = MAX_PT('argo_2.dwd_jxc_scm_material_unit_base_df')
        ) c 
    ON a.material_code = c.material_code 
    AND a.material_unit_code = c.material_unit_code
)

,reduce_sale AS (
    SELECT  shop_id
            ,material_code
            ,-1 * SUM(change_amount) AS sales_amount
    FROM    stock_change
    WHERE   change_type = 'REDUCE_SALE'
    GROUP BY shop_id
             ,material_code
) 
,add_order_goods AS (
    SELECT  shop_id
            ,material_code
            ,SUM(change_amount) AS receive_amount
    FROM    stock_change
    WHERE   change_type = 'ADD_ORDER_GOODS'
    GROUP BY shop_id
             ,material_code
)
,reduce_goods_refund AS (
    SELECT  shop_id
            ,material_code
            ,SUM(change_amount) AS return_amount
    FROM    stock_change
    WHERE   change_type = 'REDUCE_GOODS_REFUND'
    GROUP BY shop_id
             ,material_code
)


-- 5. 菜品售罄（售罄表分区 = today-1）
,sellout_store_dish AS (
    SELECT  data_time
            ,store_code
            ,store_name
            ,dish_name
            ,dish_code
            ,create_time
            ,cancle_time
    FROM    uds.ads_itm_sell_out_increase_di
    WHERE   ds = '${bizdate}'
    AND     TO_CHAR(create_time, 'yyyymmdd') = '${bizdate}'
    AND     buss_status_descr = '营业'
)
,dish_base AS (
    SELECT  DISTINCT
            dish_code
            ,dish_unicode
    FROM    cmdm.dim_itm_dish
    WHERE   ds = MAX_PT('cmdm.dim_itm_dish')
    AND     dish_unicode IS NOT NULL
)
,sellout_dish_classify AS (
    SELECT  s.data_time
            ,s.store_code
            ,s.store_name
            ,s.dish_name
            ,s.dish_code
            ,s.create_time
            ,s.cancle_time
            ,so.pos_store_id
            ,REPLACE(NVL(d.dish_unicode, ''), 'pg_', '') AS dish_unicode
    FROM    sellout_store_dish s
    LEFT JOIN store_org so
    ON      s.store_code = so.store_code
    LEFT JOIN dish_base d
    ON      s.dish_code = d.dish_code
)
,dish_status AS (
    select store_code, material_code, dish_unicode, pos_store_id 
    from argo_2.dwd_dish_status_df 
    where ds = MAX_PT('argo_2.dwd_dish_status_df')
    and is_sale = 'Y'
    and is_delete = 'N'
)
,sell_out_dish_material as (
select  a.data_time
        ,a.pos_store_id
        ,a.store_code
        ,a.dish_code
        ,a.dish_unicode
        ,a.dish_name
        ,b.material_code
        ,a.create_time
        ,a.cancle_time
        ,CAST(HOUR(a.create_time) AS BIGINT) AS sellout_hour
from sellout_dish_classify a 
LEFT JOIN dish_status b 
ON  a.pos_store_id = b.pos_store_id
AND a.dish_unicode = b.dish_unicode 
)
,dish_sellout AS (
    SELECT  pos_store_id
            ,material_code
            ,CONCAT_WS(',', COLLECT_LIST(dish_unicode)) AS sellout_dish
            ,CONCAT_WS(',', COLLECT_LIST(dish_name)) AS sellout_dish_name
            ,CONCAT_WS(',', COLLECT_LIST(sellout_hour_str)) AS sellout_hours
    FROM    (
            SELECT DISTINCT
                    pos_store_id
                    ,material_code
                    ,dish_unicode
                    ,dish_name
                    ,CAST(sellout_hour AS STRING) AS sellout_hour_str
            FROM    sell_out_dish_material
            WHERE   material_code IS NOT NULL
            AND     dish_unicode IS NOT NULL
            AND     pos_store_id IS NOT NULL 
            ) t
    GROUP BY pos_store_id
             ,material_code
)
,replace_material_sellout_base as (
    SELECT  a.material_code,
            a.pos_store_id,
            a.begin_available_stock,
            b.dishh_sellout,
            c.material_group_id,
            CASE WHEN a.begin_available_stock > 0 THEN 0 ELSE 1 END AS material_sellout
    FROM begin_stock a
    LEFT JOIN (
            SELECT pos_store_id, material_code, 1 AS dishh_sellout
            FROM dish_sellout
    ) b
        ON a.pos_store_id = b.pos_store_id
    AND a.material_code = b.material_code
    INNER JOIN (
        SELECT material_code, material_group_id
        FROM replace_material
    ) c
        ON a.material_code = c.material_code
)

,replace_material_sellout as (
    SELECT * FROM (
        SELECT pos_store_id, 
        material_code, 
        material_group_id, 
        min(material_sellout) as material_sellout, 
        CASE WHEN min(material_sellout)=0 THEN 0 ELSE 1 END as material_group_sellout
        FROM replace_material_sellout_base
        group by pos_store_id, 
                material_code, 
                material_group_id
    )
)

-- 6. 基础信息（基础信息表分区 = today）
,basics AS (
    SELECT  a.customer_code
            ,a.material_code
            ,MAX(a.store_name) AS store_name
            -- ,MAX(a.parent_category_name) AS parent_category_name
            -- ,MAX(a.category_name) AS category_name
            -- ,MAX(a.wastage_material_flag) AS wastage_material_flag
            -- ,MAX(a.storage_mode_label) AS storage_mode_label
            -- ,MAX(a.material_base_unit_name) AS material_base_unit_name
            ,NVL(MAX(r.leading_time), 1) AS leading_time
            ,NVL(MAX(r.bp_days), 1) AS bp_days
            ,MAX(a.algo_acceptance) AS algo_acceptance

    FROM    argo_2.dwd_algo_seal_stock_all_index_df a
    LEFT JOIN (
                SELECT  shop_id
                        ,material_code
                        ,MAX(CAST(NVL(leading_time, 1) AS INT)) AS leading_time
                        ,MAX(CAST(NVL(day_diff, 1) AS INT)) AS bp_days
                FROM    argo_2.dwd_algo_material_recommend_check_df
                WHERE   SUBSTR(ds,1,8) >= TO_CHAR(DATEADD(TO_DATE('${today}', 'yyyymmdd'), -7, 'dd'), 'yyyymmdd')
                AND     SUBSTR(ds,9,2) = 11
                GROUP BY shop_id
                         ,material_code
            ) r
    ON      a.shop_id = r.shop_id
    AND     a.material_code = r.material_code
    WHERE   a.ds = '${today}'
    GROUP BY a.customer_code
             ,a.material_code 
)
,sku_base as (
    SELECT  customer_code
            ,sap_code
            ,CONCAT_WS(',', COLLECT_SET(source_code)) AS sku_code
    FROM    argo_2.ods_sealstock_gyl_t_customer_product_rel_hf
    WHERE   ds = MAX_PT('argo_2.ods_sealstock_gyl_t_customer_product_rel_hf')
    AND     (
                (status = 1 AND tag != 2)
                OR (status = 0 AND business_type = 'ZS')
            )
    GROUP BY customer_code
             ,sap_code
)
,material_information AS (
    SELECT  a.material_code
            ,a.category_name
            ,a.parent_category_name
            ,a.category_id
            ,a.parent_category_id
            ,a.storage_mode_label
            ,b.material_base_unit_code
            ,b.material_base_unit_name
            ,NVL(c.wastage_material_flag, 0) AS wastage_material_flag
    FROM    (
                SELECT  material_code
                        ,material_name
                        ,category_name
                        ,parent_category_name
                        ,category_id
                        ,parent_category_id
                        ,storage_mode_label
                        ,ROW_NUMBER() OVER (
                            PARTITION BY material_code
                            ORDER BY material_name
                        ) AS rn
                FROM    argo_2.dwd_jxc_material_grading_df
                WHERE   ds = MAX_PT('argo_2.dwd_jxc_material_grading_df')
            ) a
    LEFT JOIN (
                SELECT  material_code
                        ,MAX(material_base_unit_code) AS material_base_unit_code
                        ,MAX(material_base_unit_name) AS material_base_unit_name
                FROM    argo_2.dwd_jxc_scm_material_unit_base_df
                WHERE   ds = MAX_PT('argo_2.dwd_jxc_scm_material_unit_base_df')
                GROUP BY material_code
            ) b
    ON      a.material_code = b.material_code
    LEFT JOIN (
                SELECT  DISTINCT
                        material_code
                        ,1 AS wastage_material_flag
                FROM    argo_2.src_scm_material_configuration_item_df
                WHERE   ds = MAX_PT('argo_2.src_scm_material_configuration_item_df')
                AND     dr = 'N'
                AND     config_type = 'LABEL'
                AND     config_value = 'WASTAGE'
            ) c
    ON      a.material_code = c.material_code
    WHERE   a.rn = 1
)


-- 7. 推荐量（推荐量表分区 = today-1）
,recommend_order_base as (
    SELECT  customer_code
            ,material_code
            ,order_data AS order_date
            ,order_date_recommend
            ,order_date_real_order
    FROM    (
                SELECT  customer_code
                        ,material_code
                        ,order_data
                        ,order_date_recommend
                        ,order_date_real_order
                        ,ROW_NUMBER() OVER (
                            PARTITION BY customer_code, material_code
                            ORDER BY order_data DESC
                                    ,order_date_recommend DESC
                                    ,order_date_real_order DESC
                        ) AS rn
                FROM    argo_2.dwd_algo_seal_stock_all_index_df
                WHERE   ds = '${bizdate}'
            ) t
    WHERE   rn = 1
)

-- 8. 计划到货（开货量表分区 = today-1，取 T-1 23:00 前的订单）
,ship_order_base AS (
    SELECT  a.customer_code
            ,b.sap_product_code AS material_code
            ,MAX(a.order_data) AS order_data
            ,MAX(c.unit_molecule) AS material_unit_molecule
            ,MAX(c.unit_denominator) AS material_unit_denominator
            ,CAST(SUM(NVL(b.real_ship_num * c.unit_molecule / c.unit_denominator, 0)) AS DOUBLE) AS real_order
    FROM    (
                SELECT  order_code
                        ,customer_code
                        ,TO_CHAR(create_time, 'yyyymmdd') AS order_data
                FROM    udi.ods_supc_gyl_t_hi_order_hh_df
                WHERE   ds = '${bizdate}'
                AND     hh = '23'
                AND     order_status IN ('finish', 'process')
                AND     TO_CHAR(delivery_date, 'yyyymmdd') = '${bizdate}'
            ) a
    INNER JOIN (
                SELECT  order_code
                        ,sap_product_code
                        ,NVL(real_ship_num, order_num) AS real_ship_num
                        ,unit_no
                FROM    udi.ods_supc_gyl_t_hi_order_item_hh_df
                WHERE   ds = '${bizdate}'
                AND     hh = '23'
                AND     item_status IN ('ready', 'delivery', 'init', 'receipt')
            ) b
    ON      a.order_code = b.order_code
    INNER JOIN argo_2.dwd_jxc_scm_material_unit_base_df c
    ON      b.sap_product_code = c.material_code
    AND     b.unit_no = c.material_unit_code
    AND     c.ds = MAX_PT('argo_2.dwd_jxc_scm_material_unit_base_df')
    -- INNER JOIN store_org so
    -- ON      a.customer_code = so.customer_code
    GROUP BY a.customer_code
             ,b.sap_product_code
)
-- 9. 预测（预测量表分区 = today）
,forecast_t1 as (
    select
        shop_id,
        material_code,
        forecast_today as forecast_t1
    from argo_2.dwd_algo_material_recommend_check_df
    where ds = concat(
        '${bizdate}',
        '11'
    )
),
forecast_t2 as (
    select
        shop_id,
        material_code,
        forecast_today as forecast_t2
    from argo_2.dwd_algo_material_recommend_check_df
    where ds = concat(
        to_char(dateadd(to_date('${today}', 'yyyymmdd'), -2, 'dd'), 'yyyymmdd'),
        '11'
    )
),
forecast_base as (
    select
        nvl(a.shop_id, b.shop_id) as shop_id,
        nvl(a.material_code, b.material_code) as material_code,
        a.forecast_t1,
        b.forecast_t2
    from forecast_t1 a
    full outer join forecast_t2 b
        on a.shop_id = b.shop_id
       and a.material_code = b.material_code
)

-- 合并：以 stock_material_base 为驱动粒度（店×料一行）
,combine_result AS (
    SELECT  ${bizdate} AS ds
            ,smb.material_code
            ,bk.material_name
            ,sku.sku_code

            ,rm.material_group_id
            ,NVL(rm.replace_material_names, bk.material_name) AS replace_material_names
            ,NVL(rm.replace_materials, smb.material_code) AS replace_materials
            ,mi.parent_category_name
            ,mi.category_name
            ,mi.wastage_material_flag
            ,mi.storage_mode_label

            ,mi.material_base_unit_name
            ,bk.material_unit_code
            ,bk.material_unit_name

            ,sa.area
            ,smb.store_code
            ,smb.customer_code
            ,smb.pos_store_id
            ,NVL(bsc.store_name, ob.store_name) AS store_name
            ,NVL(bsc.bp_days, 1) AS bp_days
            ,NVL(bsc.leading_time, 1) AS leading_time

            ,NVL(rs.sales_amount, 0) AS sales_amount
            ,NVL(rs.sales_amount * ob.adjust_price * sob.material_unit_denominator / sob.material_unit_molecule,0) AS sales_money
            ,bk.begin_available_stock
            ,NVL(bk.begin_available_stock * ob.adjust_price * sob.material_unit_denominator / sob.material_unit_molecule,0) AS begin_available_stock_money
            ,NVL(og.receive_amount, 0) AS receive_amount
            ,NVL(og.receive_amount * ob.adjust_price * sob.material_unit_denominator / sob.material_unit_molecule,0) AS receive_money
            ,NVL(rf.return_amount, 0) AS return_amount
            ,NVL(rf.return_amount * ob.adjust_price * sob.material_unit_denominator / sob.material_unit_molecule,0) AS return_money

            ,CASE WHEN bk.begin_available_stock <= 0 THEN 1 ELSE 0 END AS sellout_numerator
            ,CASE WHEN ds.sellout_dish IS NOT NULL THEN ds.sellout_dish_name ELSE 'none' END AS sellout_dish
            ,CASE WHEN ds.sellout_dish IS NOT NULL THEN ds.sellout_hours ELSE 'none' END AS sellout_hours
            ,CASE WHEN rms.material_group_sellout = 1 THEN 1 ELSE 0 END AS replace_sellout_numerator

            ,CASE
                WHEN bk.begin_available_stock <= 0 THEN '0'
                WHEN rs.sales_amount IS NULL THEN 'inf'
                ELSE CAST(ROUND(bk.begin_available_stock / (rs.sales_amount),2) AS STRING)
            END AS turnover

            ,NVL(og.receive_amount, 0) AS actual_delivery_qty
            ,NVL(sob.real_order, 0) AS plan_delivery_qty

            ,NVL(smcb.is_cover, 0) as cover_numerator
            ,NVL(smcb.is_cover, 0) as cover_rate

            ,NVL(bsc.algo_acceptance, 0) as algo_acceptance_numerator
            ,NVL(bsc.algo_acceptance, 0) as algo_acceptance_rate

            ,NVL(bsc.algo_acceptance, 0)*NVL(smcb.is_cover, 0) as automation_numerator
            ,NVL(bsc.algo_acceptance, 0)*NVL(smcb.is_cover, 0) as automation_rate

            ,fb.forecast_t1
            ,abs(fb.forecast_t1 - rs.sales_amount)/rs.sales_amount as t1_forecast_bias
            ,fb.forecast_t2
            ,abs(fb.forecast_t2 - rs.sales_amount)/rs.sales_amount as t2_forecast_bias

            ,NVL(rob.order_date_recommend, 0) AS order_date_recommend_base_unit
            ,NVL(rob.order_date_real_order, 0) AS order_date_real_order_base_unit

            ,NVL(rob.order_date_recommend * sob.material_unit_denominator / sob.material_unit_molecule,0) AS order_date_recommend_unit
            ,NVL(rob.order_date_real_order * sob.material_unit_denominator / sob.material_unit_molecule,0) AS order_date_real_order_unit

            ,bk.surplus_available_stock
            ,bk.last_stock_change_time

            ,rob.order_date AS last_order_date
            ,ob.store_price
            ,ROUND(ob.material_price, 2) AS material_price
            ,ob.adjust_price
            ,ROUND(ob.adjust_price * sob.material_unit_denominator / sob.material_unit_molecule,2) AS unit_price 
            ,sob.material_unit_molecule
            ,sob.material_unit_denominator

    FROM    stock_material_base smb
    INNER JOIN order_base ob
    ON      smb.customer_code = ob.customer_code
    AND     smb.material_code = ob.material_code
    INNER JOIN begin_stock bk
    ON      smb.pos_store_id = bk.pos_store_id
    AND     smb.material_code = bk.material_code
    LEFT JOIN replace_material rm
    ON      smb.material_code = rm.material_code
    LEFT JOIN reduce_sale rs
    ON      smb.pos_store_id = rs.shop_id
    AND     smb.material_code = rs.material_code
    LEFT JOIN add_order_goods og
    ON      smb.pos_store_id = og.shop_id
    AND     smb.material_code = og.material_code
    LEFT JOIN reduce_goods_refund rf
    ON      smb.pos_store_id = rf.shop_id
    AND     smb.material_code = rf.material_code
    LEFT JOIN dish_sellout ds
    ON      smb.pos_store_id = ds.pos_store_id
    AND     smb.material_code = ds.material_code
    LEFT JOIN replace_material_sellout rms
    ON      smb.pos_store_id = rms.pos_store_id
    AND     smb.material_code = rms.material_code
    LEFT JOIN basics bsc
    ON      smb.customer_code = bsc.customer_code
    AND     smb.material_code = bsc.material_code
    LEFT JOIN recommend_order_base rob
    ON      smb.customer_code = rob.customer_code
    AND     smb.material_code = rob.material_code
    LEFT JOIN ship_order_base sob
    ON      smb.customer_code = sob.customer_code
    AND     smb.material_code = sob.material_code
    LEFT JOIN shop_material_cover_base smcb
    ON      smb.customer_code = smcb.customer_code
    AND     smb.material_code = smcb.material_code
    LEFT JOIN store_area sa
    ON      smb.customer_code = sa.customer_code
    AND     smb.pos_store_id = sa.pos_store_id
    LEFT JOIN sku_base sku
    ON      smb.customer_code = sku.customer_code
    AND     smb.material_code = sku.sap_code
    LEFT JOIN forecast_base fb
    ON      smb.pos_store_id = fb.shop_id
    AND     smb.material_code = fb.material_code
    LEFT JOIN material_information mi 
    ON      smb.material_code = mi.material_code
)   


INSERT overwrite TABLE argo_2_dev.dwd_jxc_store_material_sell_out_attribute_base_df partition(ds='${bizdate}')
SELECT  material_code
        ,material_name
        ,sku_code
        ,material_group_id
        ,replace_material_names
        ,replace_materials

        ,parent_category_name
        ,category_name
        ,wastage_material_flag
        ,storage_mode_label
        
        ,material_base_unit_name
        ,material_unit_name

        ,area
        ,customer_code
        ,pos_store_id
        ,store_code
        ,store_name
        ,bp_days
        ,leading_time

        ,sales_amount
        ,sales_money

        ,begin_available_stock
        ,begin_available_stock_money
        ,receive_amount
        ,receive_money
        ,return_amount
        ,return_money

        ,sellout_numerator
        ,1 AS sellout_denominator
        ,sellout_numerator as sellout_rate
        ,sellout_dish
        ,sellout_hours
        ,replace_sellout_numerator
        ,1 AS replace_sellout_denominator
        ,replace_sellout_numerator as replace_sellout_rate

        ,turnover

        ,actual_delivery_qty
        ,plan_delivery_qty

        ,cover_numerator
        ,1 AS cover_denominator
        ,cover_rate
        
        ,algo_acceptance_numerator
        ,1 AS algo_acceptance_denominator
        ,algo_acceptance_rate

        ,automation_numerator
        ,1 AS automation_denominator
        ,automation_rate

        ,forecast_t1
        ,t1_forecast_bias
        ,forecast_t2
        ,t2_forecast_bias

        ,order_date_recommend_base_unit
        ,order_date_recommend_unit
        ,order_date_real_order_base_unit
        ,order_date_real_order_unit

        ,last_order_date
        ,adjust_price
        ,unit_price
        ,material_unit_molecule
        ,material_unit_denominator
FROM    combine_result
;



