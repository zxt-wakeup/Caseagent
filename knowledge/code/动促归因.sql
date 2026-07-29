

-- CREATE TABLE IF NOT EXISTS argo_2_dev.wenxiuzhang_task_reason (
--     -- badcase (动促日-动促门店-物料)
--     busi_date                       STRING   COMMENT '动促日期',
--     customer_code                   STRING   COMMENT '客户编码',
--     pos_store_id                    STRING   COMMENT 'POS门店ID',
--     store_code                      STRING   COMMENT '门店编码',
--     store_name                      STRING   COMMENT '门店名称',
--     standard_name                   STRING   COMMENT '菜品标准名称',
--     dish_code                       STRING   COMMENT '菜品编码',
--     dish_unicode                    STRING   COMMENT '菜品唯一码',
--     material_code                   STRING   COMMENT '物料编码',
--     material_group_id               STRING   COMMENT '替换物料集',
--     material_group_id_adj           STRING   COMMENT '物料集ID(无替换集时用物料编码兜底)',
--     task_sales_quantity             DOUBLE   COMMENT '动促销售数量',
--     task_sale_money                 DOUBLE   COMMENT '动促销售金额',
--     -- begin_stock (期初库存-物料级)
--     surplus_available_stock         DOUBLE   COMMENT '期初可用库存(基本单位)',
--     begin_available_stock           DOUBLE   COMMENT '期初可用库存+应签未签',
--     deal_receive_order_nums         DOUBLE   COMMENT '应签未签订单量',
--     last_stock_change_time          STRING   COMMENT '最近库存变动时间',
--     material_unit_code              STRING   COMMENT '物料单位编码',
--     material_unit_name              STRING   COMMENT '物料单位名称',
--     -- begin_stock_group (期初库存-物料集)
--     surplus_available_stock_group   DOUBLE   COMMENT '物料集期初可用库存',
--     begin_available_stock_group     DOUBLE   COMMENT '物料集期初可用库存+应签未签',
--     deal_receive_order_nums_group   DOUBLE   COMMENT '物料集应签未签订单量',
--     last_stock_change_time_max      STRING   COMMENT '物料集最近库存变动时间',
--     -- stock_change_30 (30天库存变动-物料级)
--     reduce_sale_amount_30           DOUBLE   COMMENT '近30天销售出库量',
--     reduce_sale_avg_30              DOUBLE   COMMENT '近30天日均销售出库量',
--     add_order_amount_30             DOUBLE   COMMENT '近30天订货入库量',
--     add_order_avg_30                DOUBLE   COMMENT '近30天日均订货入库量',
--     -- stock_change_7 (7天库存变动-物料级)
--     reduce_sale_amount_7            DOUBLE   COMMENT '近7天销售出库量',
--     reduce_sale_avg_7               DOUBLE   COMMENT '近7天日均销售出库量',
--     add_order_amount_7              DOUBLE   COMMENT '近7天订货入库量',
--     add_order_avg_7                 DOUBLE   COMMENT '近7天日均订货入库量',
--     -- stock_change_30_group (30天库存变动-物料集)
--     reduce_sale_amount_30_group     DOUBLE   COMMENT '物料集近30天销售出库量',
--     reduce_sale_avg_30_group        DOUBLE   COMMENT '物料集近30天日均销售出库量',
--     add_order_amount_30_group       DOUBLE   COMMENT '物料集近30天订货入库量',
--     add_order_avg_30_group          DOUBLE   COMMENT '物料集近30天日均订货入库量',
--     -- stock_change_7_group (7天库存变动-物料集)
--     reduce_sale_amount_7_group      DOUBLE   COMMENT '物料集近7天销售出库量',
--     reduce_sale_avg_7_group         DOUBLE   COMMENT '物料集近7天日均销售出库量',
--     add_order_amount_7_group        DOUBLE   COMMENT '物料集近7天订货入库量',
--     add_order_avg_7_group           DOUBLE   COMMENT '物料集近7天日均订货入库量',
--     -- order (订货)
--     order_code                      STRING   COMMENT '最近订单编号',
--     recent_order_date               STRING   COMMENT '最近订单快照日期',
--     delivery_date                   STRING   COMMENT '最近订单到货日期',
--     real_ship_num                   DOUBLE   COMMENT '最近订单到货数量',
--     order_unit_no                   STRING   COMMENT '最近订单单位',
--     order_cnt_30                    BIGINT   COMMENT '近30天订货次数',
--     order_num_30                    DOUBLE   COMMENT '近30天订货总量',
--     order_cnt_7                     BIGINT   COMMENT '近7天订货次数',
--     order_num_7                     DOUBLE   COMMENT '近7天订货总量',
--     order_cnt_30_group              BIGINT   COMMENT '物料集近30天订货次数',
--     order_num_30_group              DOUBLE   COMMENT '物料集近30天订货总量',
--     order_cnt_7_group               BIGINT   COMMENT '物料集近7天订货次数',
--     order_num_7_group               DOUBLE   COMMENT '物料集近7天订货总量',
--     -- recommend (推荐)
--     recommend_cnt_7                 BIGINT   COMMENT '近7天推荐次数',
--     recommend_num_7                 DOUBLE   COMMENT '近7天推荐总量',
--     recommend_cnt_7_group           BIGINT   COMMENT '物料集近7天推荐次数',
--     recommend_num_7_group           DOUBLE   COMMENT '物料集近7天推荐总量',
--     recommend_cnt_30                BIGINT   COMMENT '近30天推荐次数',
--     recommend_num_30                DOUBLE   COMMENT '近30天推荐总量',
--     recommend_cnt_30_group          BIGINT   COMMENT '物料集近30天推荐次数',
--     recommend_num_30_group          DOUBLE   COMMENT '物料集近30天推荐总量',
--     -- last_order_recommend (上次开货+推荐)
--     last_order_recommend_date       STRING   COMMENT '上次开货对应的推荐日期',
--     last_order_recommendnum         DOUBLE   COMMENT '上次开货对应的推荐量',
--     last_order_forecast             DOUBLE   COMMENT '上次开货对应的预测量',
--     last_order_sale_start_dt        STRING   COMMENT '上次开货对应的开货日期',
--     last_order_day_diff             STRING   COMMENT '上次开货对应的订货间隔天数',
--     -- latest_recommend_order (最近一次推荐)
--     recommend_date                  STRING   COMMENT '最近推荐日期',
--     recommendnum                    DOUBLE   COMMENT '最近推荐量',
--     forecast                        DOUBLE   COMMENT '最近预测量',
--     sale_start_dt                   STRING   COMMENT '最近推荐对应开货日期',
--     day_diff                        STRING   COMMENT '最近推荐对应订货间隔天数',
--     -- dish_base (菜品基础信息)
--     dish_name                       STRING   COMMENT '菜品名称',
--     dish_type_parent_name           STRING   COMMENT '菜品父类名称',
--     dish_type_children_name         STRING   COMMENT '菜品子类名称',
--     is_dish_sale                    BIGINT   COMMENT '菜品基础表是否在售(1=在售,0=下架)',
--     is_abc                          STRING   COMMENT '菜品ABC分级',
--     task_cnt_30                     BIGINT   COMMENT '近30天动促次数',
--     -- material_information (物料基础信息)
--     material_name                   STRING   COMMENT '物料名称',
--     category_name                   STRING   COMMENT '物料小类名称',
--     parent_category_name            STRING   COMMENT '物料大类名称',
--     category_id                     STRING   COMMENT '物料小类ID',
--     parent_category_id              STRING   COMMENT '物料大类ID',
--     storage_mode_label              STRING   COMMENT '存储方式',
--     wastage_material_flag           BIGINT   COMMENT '是否消耗品',
--     -- safe_day (保质期)
--     safe_day                        DOUBLE   COMMENT '安全库存天数',
--     short_flag                      BIGINT   COMMENT '是否短保',
--     shelf_life                      DOUBLE   COMMENT '保质期',
--     -- shop_material_cover_base (门店物料覆盖)
--     is_cover                        BIGINT   COMMENT '门店是否覆盖该物料',
--     -- 归因计算字段
--     stock_turnover_days             DOUBLE   COMMENT '库存周转天数(期初库存/日均销量)',
--     excess_days                     DOUBLE   COMMENT '超量天数(周转天数-安全库存天数)',
--     order_gap_7                     DOUBLE   COMMENT '7天开货差(7天开货量-7天销量)',
--     promo_reason                    STRING   COMMENT '动促归因原因',
--     severity_level                  STRING   COMMENT '超订严重程度'
-- )
-- PARTITIONED BY (ds STRING COMMENT '业务日期分区')
-- ;

set odps.sql.type.system.odps2 = true;


INSERT OVERWRITE TABLE argo_2_dev.wenxiuzhang_task_reason PARTITION (ds = '${bizdate}')
WITH
task_base as (
        SELECT
            busi_date,
            customer_code,
            pos_store_id,
            store_code,
            store_name,
            standard_name,
            dish_code,
            dish_unicode,
            material_code,
            material_group_id,
            material_group_id_adj,
            task_sales_quantity,
            task_sale_money,
            surplus_available_stock,
            begin_available_stock,
            deal_receive_order_nums,
            last_stock_change_time,
            material_unit_code,
            material_unit_name,
            surplus_available_stock_group,
            begin_available_stock_group,
            deal_receive_order_nums_group,
            last_stock_change_time_max,
            reduce_sale_amount_30,
            reduce_sale_avg_30,
            add_order_amount_30,
            add_order_avg_30,
            reduce_sale_amount_7,
            reduce_sale_avg_7,
            add_order_amount_7,
            add_order_avg_7,
            reduce_sale_amount_30_group,
            reduce_sale_avg_30_group,
            add_order_amount_30_group,
            add_order_avg_30_group,
            reduce_sale_amount_7_group,
            reduce_sale_avg_7_group,
            add_order_amount_7_group,
            add_order_avg_7_group,
            order_code,
            recent_order_date,
            delivery_date,
            real_ship_num,
            order_unit_no,
            order_cnt_30,
            order_num_30,
            order_cnt_7,
            order_num_7,
            order_cnt_30_group,
            order_num_30_group,
            order_cnt_7_group,
            order_num_7_group,
            recommend_cnt_7,
            recommend_num_7,
            recommend_cnt_7_group,
            recommend_num_7_group,
            recommend_cnt_30,
            recommend_num_30,
            recommend_cnt_30_group,
            recommend_num_30_group,
            last_order_recommend_date,
            last_order_recommendnum,
            last_order_forecast,
            last_order_sale_start_dt,
            last_order_day_diff,
            recommend_date,
            recommendnum,
            forecast,
            sale_start_dt,
            day_diff,
            dish_name,
            dish_type_parent_name,
            dish_type_children_name,
            is_dish_sale,
            is_abc,
            task_cnt_30,
            material_name,
            category_name,
            parent_category_name,
            category_id,
            parent_category_id,
            storage_mode_label,
            wastage_material_flag,
            safe_day,
            short_flag,
            shelf_life,
            is_cover
            -- 核心指标
            ,begin_available_stock_group / NULLIF(reduce_sale_avg_30_group, 0) AS stock_turnover_days
            ,begin_available_stock_group / NULLIF(reduce_sale_avg_30_group, 0) - safe_day AS excess_days
            ,order_num_7_group - reduce_sale_amount_7 AS order_gap_7
        from argo_2_dev.wenxiuzhang
        where ds = MAX_PT('argo_2_dev.wenxiuzhang')
)

,res AS (
    SELECT  *
            -- 最终归因标签
            ,CASE
            -- 第一层：有没有多订
            WHEN excess_days <= 0 OR excess_days IS NULL
                THEN '冲销量/其他'

            -- 第二层+第三层：为什么 + 谁导致的
            -- 订货过多
            WHEN add_order_amount_7 - reduce_sale_amount_7 > 0
                 AND recommend_num_30 >= order_num_30
                THEN '清库存-订货过多-算法推荐偏高'
            WHEN add_order_amount_7 - reduce_sale_amount_7 > 0
                 AND recommend_num_30 < order_num_30
                THEN '清库存-订货过多-下游手动调高'

            -- 需求不足（C品）
            WHEN is_abc = 'C'
                 AND recommend_num_30 >= order_num_30
                THEN '清库存-需求不足-算法推荐偏高'
            WHEN is_abc = 'C'
                 AND recommend_num_30 < order_num_30
                THEN '清库存-需求不足-下游手动调高'

            -- 偶发积压（其他）
            WHEN recommend_num_30 >= order_num_30
                THEN '清库存-偶发积压-算法推荐偏高'
            ELSE '清库存-偶发积压-下游手动调高'
        END AS promo_reason

        -- 严重程度
        ,CASE
            WHEN excess_days <= 0 OR excess_days IS NULL
                THEN '-'
            WHEN stock_turnover_days > shelf_life
                THEN '紧急-超保质期'
            WHEN short_flag = 1 AND excess_days > 7
                THEN '严重-短保超量'
            WHEN task_cnt_30 > 10
                THEN '慢性-促销无效'
            WHEN short_flag = 1 AND excess_days > 3
                THEN '明显-短保超量'
            WHEN excess_days > 14
                THEN '明显-长保超量'
            WHEN excess_days > 3
                THEN '轻微'
            ELSE '轻微'
        END AS severity_level

    FROM    task_base
)

SELECT * FROM    res
;


