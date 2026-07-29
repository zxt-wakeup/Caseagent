-- CREATE TABLE IF NOT EXISTS argo_2_dev.wenxiu_sellout_attribution_case (
--     adb_time                            STRING COMMENT '沽清日期',
--     store_code                          STRING COMMENT '门店编码',
--     pos_store_id                        STRING COMMENT 'POS门店ID',
--     buss_status_descr                   STRING COMMENT '营业状态',
--     dish_code                           STRING COMMENT '菜品编码',
--     dish_name                           STRING COMMENT '菜品名称',
--     is_dish_sale                        BIGINT COMMENT '是否在售菜品',
--     dish_sellout_numerator              DOUBLE COMMENT '菜品沽清分子',
--     material_group_sellout_numerator    DOUBLE COMMENT '物料组缺货分子',
--     create_time                         STRING COMMENT '创建时间',
--     cancle_time                         STRING COMMENT '取消时间',
--     material_code                       STRING COMMENT '物料编码',
--     material_name                       STRING COMMENT '物料名称',
--     material_group_id                   STRING COMMENT '物料组ID',
--     material_sellout_numerator          DOUBLE COMMENT '物料缺货分子',
--     replace_sellout_numerator           DOUBLE COMMENT '替换物料组缺货分子',
--     sellout_dish                        STRING COMMENT '缺货菜品',
--     material_replace_code_hc_adb_time   STRING COMMENT '沽清日物料集编码',
--     beginning_inventory_hc_adb_time     DOUBLE COMMENT '期初库存_沽清日期',
--     recommendnum_hc_adb_time            DOUBLE COMMENT '推荐数量_沽清日期',
--     sell_num_low_hc_adb_time            DOUBLE COMMENT '低峰销售数量_沽清日期',
--     sell_num_hight_hc_adb_time          DOUBLE COMMENT '高峰销售数量_沽清日期',
--     sell_num_avg_today_hc_adb_time      DOUBLE COMMENT '参考销量_沽清日期',
--     change_amount_hc_adb_time           DOUBLE COMMENT '盘亏数量_沽清日期',
--     real_inventory_hc_adb_time          DOUBLE COMMENT '实时库存_沽清日期',
--     real_order_order_date               DOUBLE COMMENT '开货量_最近开货日',
--     date_str                            STRING COMMENT '最近开货日',
--     qty_adb_time                        DOUBLE COMMENT '实际销量_沽清日期',
--     recommendnum_order_date             DOUBLE COMMENT '推荐数量_最近开货日',
--     dish_list                           STRING COMMENT '物料对应其他菜品列表',
--     dish_cnt                            BIGINT COMMENT '物料对应其他菜品数量',
--     qty_final_date_adb_time             DOUBLE COMMENT '实际可用日到沽清日实际销量',
--     onthewaynum_adb_time                DOUBLE COMMENT '在途库存_沽清日期',
--     onthewaynum_date_str_adb_time       DOUBLE COMMENT '在途库存_最近开货日到沽清日',
--     reason_level_1                      STRING COMMENT '沽清一级原因',
--     reason_level_2                      STRING COMMENT '沽清二级原因',
--     order_date_recommend_byyy           DOUBLE COMMENT '订货日运营推荐量',
--     other_json_col                      STRING COMMENT '其他JSON字段',
--     real_inventory_hc_adb_time_add_1    DOUBLE COMMENT '实时库存_沽清日期加1',
--     real_ship_num                       DOUBLE COMMENT '交货日为沽清日且次日11点前收货数量',
--     qty_adb_time_add_1                  DOUBLE COMMENT '实际销量_沽清日期加1',
--     full_reason                         STRING COMMENT '完整归因原因',
--     order_issue_flag                    BIGINT COMMENT '是否进入物料缺货归因'
-- )
-- COMMENT '菜品映射到物料沽清案例'
-- PARTITIONED BY (
--     ds STRING COMMENT '业务日期'
-- )
-- LIFECYCLE 60;


WITH 

-- 1. 菜品沽清归因底表
dish_sellout_reason_base AS (
    SELECT
        adb_time
        , store_code
        , buss_status_descr
        , dish_code
        , dish_name
        , create_time
        , cancle_time 
        , material_code
        , material_name
        , material_replace_code_hc_adb_time
        , beginning_inventory_hc_adb_time
        , recommendnum_hc_adb_time
        , sell_num_low_hc_adb_time
        , sell_num_hight_hc_adb_time
        , sell_num_avg_today_hc_adb_time
        , change_amount_hc_adb_time
        , real_inventory_hc_adb_time
        , real_order_order_date
        , date_str
        , qty_adb_time
        , recommendnum_order_date
        , dish_list
        , dish_cnt 
        , qty_final_date_adb_time
        , onthewaynum_adb_time_add_1 as onthewaynum_adb_time
        , onthewaynum_date_str_adb_time
        , reason_level_1
        , reason_level_2
        , order_date_recommend_byyy
        , other_json_col
        , real_inventory_hc_adb_time_add_1
        , real_ship_num
        , qty_adb_time_add_1
        ,concat(reason_level_1,'-', nvl(reason_level_2, reason_level_1)) AS full_reason
    FROM alg_prd.ads_alg_jxc_sellout_sealstock_attribution_di
    WHERE ds = '${bizdate}'
    and adb_time = '${bizdate}'
)

--- 去重
, dish_sellout_reason_dedup AS (
    SELECT *
    FROM (
        SELECT
            *
            , ROW_NUMBER() OVER (
                PARTITION BY 
                    adb_time
                    , store_code
                    , dish_code
                    , material_code
                    , create_time
                    , reason_level_2
                ORDER BY cancle_time DESC   
            ) AS rn
        FROM dish_sellout_reason_base
    ) t
    WHERE rn = 1
)

-- select count(*) from 
-- (select * from dish_sellout_reason_dedup t1 
-- where reason_level_2 = '备菜计划不足'
-- AND (t1.real_order_order_date > t1.qty_adb_time and t1.real_order_order_date > t1.sell_num_avg_today_hc_adb_time) 
--         OR  
--     ((t1.real_inventory_hc_adb_time+nvl(t1.onthewaynum_date_str_adb_time,0))>t1.qty_adb_time
--             AND (t1.real_inventory_hc_adb_time +nvl(t1.onthewaynum_date_str_adb_time,0))>t1.sell_num_avg_today_hc_adb_time)
-- )

-- select * from dish_sellout_reason_dedup t1 
-- where reason_level_2 = '备菜计划不足'
-- and (t1.real_order_order_date > t1.qty_adb_time and t1.real_order_order_date > t1.sell_num_avg_today_hc_adb_time) 
--         OR  
--     ((t1.real_inventory_hc_adb_time+nvl(t1.onthewaynum_date_str_adb_time,0))>t1.qty_adb_time
--             AND (t1.real_inventory_hc_adb_time +nvl(t1.onthewaynum_date_str_adb_time,0))>t1.sell_num_avg_today_hc_adb_time) 



-- 2. 数据大盘信息
-- 菜品物料缺货底表
, store_dish_material_sellout_info as (
    select pos_store_id 
        , store_code
        , dish_code
        , max(is_dish_sale) as is_dish_sale
        , max(dish_sellout_numerator) as dish_sellout_numerator
        , max(material_sellout_numerator) as material_group_sellout_numerator
        , biz_date 
    from argo_2_dev.dwd_jxc_store_dish_data_base_df  
    where ds = '${bizdate}'
    group by store_code
        , pos_store_id
        , dish_code
        , biz_date
)


-- 物料信息、菜品信息
,store_material_dashboard as (
    select store_code
        , material_code
        , material_group_id
        , sellout_dish
        , sellout_numerator as material_sellout_numerator
        , replace_sellout_numerator
        , ds 
    from argo_2.dwd_jxc_store_material_data_base_df
    where ds ='${bizdate}'
)


, dish_sellout_reason_info as (
    select a.*, 
        b.pos_store_id,
        b.is_dish_sale,
        b.dish_sellout_numerator,
        b.material_group_sellout_numerator,
        c.material_group_id,
        c.sellout_dish,
        c.material_sellout_numerator,
        c.replace_sellout_numerator
from dish_sellout_reason_dedup a 
left join store_dish_material_sellout_info b 
    on a.store_code = b.store_code
    and a.dish_code = b.dish_code 
    and a.adb_time = b.biz_date 
left join store_material_dashboard c
    on a.store_code = c.store_code
    and a.material_code = c.material_code 
    and a.adb_time = c.ds 
)

-- 3. 打标签（是否进入物料缺货归因）

,dish_sellout_reason_divide AS (
    SELECT
        adb_time
        , store_code
        , pos_store_id
        , buss_status_descr
        , dish_code
        , dish_name
        , is_dish_sale
        , dish_sellout_numerator
        , material_group_sellout_numerator
        , create_time
        , cancle_time 
        , material_code
        , material_name
        , material_group_id
        , material_sellout_numerator
        , replace_sellout_numerator
        , sellout_dish
        , material_replace_code_hc_adb_time
        , beginning_inventory_hc_adb_time
        , recommendnum_hc_adb_time
        , sell_num_low_hc_adb_time
        , sell_num_hight_hc_adb_time
        , sell_num_avg_today_hc_adb_time
        , change_amount_hc_adb_time
        , real_inventory_hc_adb_time
        , real_order_order_date
        , date_str
        , qty_adb_time
        , recommendnum_order_date
        , dish_list
        , dish_cnt 
        , qty_final_date_adb_time
        , onthewaynum_adb_time
        , onthewaynum_date_str_adb_time
        , reason_level_1
        , reason_level_2
        , order_date_recommend_byyy
        , other_json_col
        , real_inventory_hc_adb_time_add_1
        , real_ship_num
        , qty_adb_time_add_1
        , full_reason
        , CASE
            WHEN reason_level_2 IN ('门店减量', '门店漏开', '其他', '', '正向销售波动', '售完下架')
                 OR reason_level_2 IS NULL
            THEN 2
            WHEN reason_level_2 = '备菜计划不足'
                 AND (
                     (real_inventory_hc_adb_time_add_1 - NVL(real_ship_num, 0) > 0 AND qty_adb_time_add_1 > 0)
                     OR (
                         real_inventory_hc_adb_time_add_1 <= 0 
                         AND NVL(onthewaynum_adb_time, 0) = 0 
                         AND qty_adb_time_add_1 > 0
                     )
                 )
            THEN 3
            ELSE 1
          END AS division
    FROM dish_sellout_reason_info t
)

,dish_sellout_reason_classify AS (
    SELECT
        adb_time
        , store_code
        , pos_store_id
        , buss_status_descr
        , dish_code
        , dish_name
        , is_dish_sale
        , dish_sellout_numerator
        , material_group_sellout_numerator
        , create_time
        , cancle_time 
        , material_code
        , material_name
        , material_group_id
        , material_sellout_numerator
        , replace_sellout_numerator
        , sellout_dish
        , material_replace_code_hc_adb_time
        , beginning_inventory_hc_adb_time
        , recommendnum_hc_adb_time
        , sell_num_low_hc_adb_time
        , sell_num_hight_hc_adb_time
        , sell_num_avg_today_hc_adb_time
        , change_amount_hc_adb_time
        , real_inventory_hc_adb_time
        , real_order_order_date
        , date_str
        , qty_adb_time
        , recommendnum_order_date
        , dish_list
        , dish_cnt 
        , qty_final_date_adb_time
        , onthewaynum_adb_time
        , onthewaynum_date_str_adb_time
        , reason_level_1
        , reason_level_2
        , order_date_recommend_byyy
        , other_json_col
        , real_inventory_hc_adb_time_add_1
        , real_ship_num
        , qty_adb_time_add_1
        , full_reason
        , CASE
            WHEN division>1 and material_group_sellout_numerator>0
            THEN 1
            ELSE 0
          END AS order_issue_flag
    FROM dish_sellout_reason_divide t
)


INSERT OVERWRITE TABLE argo_2_dev.wenxiu_sellout_attribution_case PARTITION(ds='${bizdate}')
SELECT * from dish_sellout_reason_classify
;

-- -- #############################################

with dish_sellout_reason_classify as (
    select * from argo_2_dev.wenxiu_sellout_attribution_case
    where ds = '${bizdate}'
)

--- 统计full_reason 
, reason_statistics as (
    select adb_time
        , full_reason
        , count(1) as cnt 
    from dish_sellout_reason_classify
    GROUP BY  adb_time
        , full_reason
)

select * from reason_statistics

-- 在菜品组维度 统计沽清菜品数 
, dish_statistics as (
    select adb_time
        , pos_store_id
        , dish_code
        , create_time
        , max(order_issue_flag) as order_issue_flag
    from dish_sellout_reason_classify
    GROUP BY  adb_time
        , pos_store_id
        , dish_code
        , create_time
)

SELECT count(1), sum(order_issue_flag)
FROM dish_statistics;

-- -- - 在物料组维度 统计沽清菜品-物料组 
-- , dish_sellout_reason_classify_adj as (
--         select adb_time
--         , pos_store_id
--         , dish_code
--         , create_time
--         , material_group_id
--         , nvl(material_group_id, material_code) as material_group_id_adj 
--         , material_code
--         , material_group_sellout_numerator
--         , order_issue_flag
--     from dish_sellout_reason_classify
--     where order_issue_flag = 1   --- 与智能开货有关的物料
-- )


-- , group_statistics as (
--     select adb_time
--         , pos_store_id
--         -- , dish_code
--         -- , create_time
--         , max(material_group_id) as material_group_id
--         , material_group_id_adj
--         , count(distinct material_code) as material_cnt
--         , min(material_group_sellout_numerator) as material_group_sellout_numerator
--         , max(order_issue_flag) as order_issue_flag
--     from dish_sellout_reason_classify_adj
--     GROUP BY  adb_time
--         , pos_store_id
--         -- , dish_code
--         -- , create_time
--         , material_group_id_adj
-- )

-- SELECT count(1), sum(order_issue_flag)
-- FROM group_statistics;

-- -- select count(1)
-- -- from dish_sellout_reason_classify
-- -- GROUP BY  adb_time
-- --     , pos_store_id
-- --     , dish_code 
-- --     , create_time 
-- -- #############################################


-- -- with dish_sellout_reason_classify as (
-- --     select * from argo_2_dev.wenxiu_sellout_attribution_case
-- --     where ds = '${bizdate}'
-- -- )

-- -- ,cnt as (
-- --     select reason_level_1, count(1) as cnt
-- --     from dish_sellout_reason_classify
-- --     where order_issue_flag <> 1
-- --         group by reason_level_1
-- -- )

-- -- select * from cnt 

-- -- -- -- 物料缺货相关问题
-- -- -- ,dish_sellout_having_order_issue_1 AS (
-- -- --     select * 
-- -- --     from dish_sellout_reason_base
-- -- --     where reason_level_2 in ('门店减量','门店漏开','其他','','正向销售波动','售完下架')
-- -- --     or reason_level_2 is null
-- -- -- )

-- -- -- -- 备货计划排除
-- -- -- ,dish_sellout_having_order_issue_2 AS (
-- -- --     select * 
-- -- --     from dish_sellout_reason_base
-- -- --     where reason_level_2 ='备菜计划不足'
-- -- --     and ((real_inventory_hc_adb_time_add_1-nvl(real_ship_num,0) >0 and qty_adb_time_add_1>0)
-- -- --         or (real_inventory_hc_adb_time_add_1<=0 and nvl(onthewaynum_adb_time,0)=0 and qty_adb_time_add_1>0))
-- -- -- )

-- -- -- ,dish_sellout_having_order_issue AS (
-- -- --     select * from dish_sellout_having_order_issue_1
-- -- --     union all 
-- -- --     select * from dish_sellout_having_order_issue_2
-- -- -- )





-- -- -- , combine_table as (
-- -- --     select a.* , 
-- -- --         b.pos_store_id,
-- -- --         b.is_dish_sale,
-- -- --         b.dish_sellout_numerator,
-- -- --         b.material_group_sellout_numerator,
-- -- --         c.sellout_dish,
-- -- --         c.material_sellout_numerator,
-- -- --         c.replace_sellout_numerator
-- -- -- from dish_sellout_having_order_issue a 
-- -- -- left join store_dish_material_sellout_info b 
-- -- --     on a.store_code = b.store_code
-- -- --     and a.dish_code = b.dish_code 
-- -- --     and a.adb_time = b.biz_date 
-- -- -- left join store_material_dashboard c
-- -- --     on a.store_code = c.store_code
-- -- --     and a.material_code = c.material_code 
-- -- --     and a.adb_time = c.ds 
-- -- -- )


-- -- -- INSERT OVERWRITE TABLE argo_2_dev.wenxiu_case PARTITION(ds='${bizdate}')
-- -- -- SELECT * 
-- -- -- FROM dish_sellout_reason_classify;


-- -- -- 物料缺货率

-- -- select sum(material_group_sellout_numerator) as material_group_sellout_numerator
-- --         ,sum(material_group_sellout_denominator) as material_group_sellout_denominator,
-- --         sum(material_group_sellout_numerator)/sum(material_group_sellout_denominator) as material_rt 
-- --         ,sum(dish_sellout_numerator) as dish_sellout_numerator
-- --         , sum(dish_sellout_denominator) as dish_sellout_denominator
-- --         , sum(dish_sellout_numerator)/sum(dish_sellout_denominator)  as dis_rt
-- -- from argo_2.dwd_jxc_store_data_base_df 
-- -- where ds = '${bizdate}'



-- -- select distinct dish_code, store_code 
-- -- FROM argo_2_dev.wenxiu_sellout_attribute_base
-- -- WHERE ds = 20260606
-- -- AND adb_time = 20260606



