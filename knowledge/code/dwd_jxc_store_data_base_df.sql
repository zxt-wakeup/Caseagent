--@exclude_input=uds.ads_itm_sell_out_increase_di
--@exclude_input=udi.ods_supc_gyl_t_hi_order_item_hh_df
--@exclude_input=udi.ods_supc_gyl_t_hi_order_hh_df
--@exclude_input=udi.src_supc_gyl_t_hi_return_order_item_hi
--@exclude_input=alg_prd.src_jxc_scm_material_group_relation_df
--@exclude_input=alg_prd.src_jxc_scm_material_group_df
--@exclude_input=cmdm.dim_pub_store_basic_status
--@exclude_input=udi.src_chain_scm_inventory_count_details_hh
--@exclude_input=argo_2_dev.dwd_jxc_store_dish_material_sellout_data_base_df
--@exclude_input=argo_2.ads_algo_material_recommend_check_df
--@exclude_input=argo_2.dwd_dish_level_ABC_df
--@exclude_input=cmdm.dim_itm_dish
--@exclude_input=argo_2.dwd_dish_status_df
--@exclude_input=udi.ods_chain_scm_white_shop_list_receive_df
--@exclude_input=argo_2.src_feishu_argo_mid_store_df
--@exclude_input=argo_2.ads_algo_gyl_base_organization_day_df
--odps sql 
--********************************************************************--
--创建时间:2026-06-04 10:35:40
--创建者:张文修-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
set odps.sql.select.output.showcolumntype=true;

WITH 
--- 门店菜品数据大盘底表
store_dish_base as (
    select 
        customer_code
        , store_code
        , pos_store_id
        , store_name
        , prov_name
        , city_name
        , mid_store_flag

        , dish_code
        , dish_unicode
        , standard_name 
        , is_dish_sale
        , pay_quantity
        , pay_money
        , gross_profit_money
        , task_sale_money 
        , dish_sellout_numerator
        , dish_sellout_denominator
        , sale_quantity
        , forecast_t1
        , forecast_t2

    from argo_2_dev.dwd_jxc_store_dish_data_base_df
    where ds = '${bizdate}'
)

,store_base as (
    select customer_code
            , store_code
            , pos_store_id
            , max(store_name) as store_name
            , max(prov_name) as prov_name
            , max(city_name) as city_name
            , max(mid_store_flag) as mid_store_flag
    from store_dish_base
    where customer_code is not null
        and store_code is not NULL 
        and pos_store_id is not null
        and store_name is not null 
    group by customer_code
            , store_code
            , pos_store_id
)

--- 门店物料数据大盘底表
,store_material_base as (
    select pos_store_id
            , material_code 
            , unit_price
            -- , begin_available_stock 
            -- , begin_available_stock_money
            ,CASE WHEN begin_available_stock < 0 THEN 0 ELSE begin_available_stock END AS begin_available_stock -- 负库存默认为0
            ,CASE WHEN begin_available_stock_money < 0 THEN 0 ELSE begin_available_stock_money END AS begin_available_stock_money -- 负库存默认为0           
            , plan_delivery_qty
            , actual_delivery_qty
    from argo_2.dwd_jxc_store_material_data_base_df
    where ds = '${bizdate}'
    AND NOT (material_code in (4064474,4065828,3729159) AND begin_available_stock < -4000000) -- 6月15后脏数据过滤
)


-- 门店物料库存底表
,store_material_stock_base_raw AS (
    SELECT pos_store_id,
        material_code,
        MAX(is_dish_sale) AS is_dish_sale,  --- 物料是否用在任何一在售菜品
        MAX(material_group_id) AS material_group_id,
        NVL(MAX(material_group_id), material_code) AS material_group_id_adj, --- 无替换集的用material_code填充，用于后续聚合

        CASE WHEN MAX(surplus_available_stock) < 0 THEN 0 ELSE MAX(surplus_available_stock) END AS surplus_available_stock, -- 负库存默认为0
        CASE WHEN MAX(deal_receive_order_nums) < 0 THEN 0 ELSE MAX(deal_receive_order_nums) END AS deal_receive_order_nums,
        CASE WHEN MAX(begin_available_stock) < 0 THEN 0 ELSE MAX(begin_available_stock) END AS begin_available_stock, -- 负库存默认为0
        CASE WHEN MAX(sales_amount) < 0 THEN 0 ELSE MAX(sales_amount) END AS sales_amount,
        CASE WHEN MAX(end_available_stock) < 0 THEN 0 ELSE MAX(end_available_stock) END AS end_available_stock, -- 负库存默认为0

        MIN(material_group_sellout) AS material_group_sellout

    FROM argo_2_dev.dwd_jxc_store_dish_material_sellout_data_base_df
    WHERE ds = '${bizdate}'
      AND NOT (material_code IN (4064474,4065828,3729159) AND surplus_available_stock < -4000000)
      AND NOT (material_code IN (4064474,4065828,3729159) AND sales_amount > 4000000)
      AND   is_dish_sale = 1    -- 只统计在售菜品对应的bom物料
    GROUP BY pos_store_id, material_code
)

-- 30天有订货的物料
,earliest_date AS (
    SELECT TO_CHAR(DATEADD(TO_DATE(MIN(ds), 'yyyymmdd'),1,'dd'),'yyyymmdd') AS min_ds 
    FROM udi.ods_supc_gyl_t_hi_order_item_hh_df
)

,shop_order_base AS (
    SELECT b.customer_code,
        b.create_time,
        a.sap_product_code
    FROM (SELECT order_code,
            sap_product_code,
            max(create_time) as create_time
        FROM udi.ods_supc_gyl_t_hi_order_item_hh_df
        WHERE ds = (SELECT GREATEST('${today}', min_ds) FROM earliest_date)
          AND hh = 9
          AND item_status <> 'cancel'
        GROUP BY order_code, sap_product_code
    ) a
    INNER JOIN (SELECT order_code,
            customer_code,
            create_time,
            delivery_date
        FROM udi.ods_supc_gyl_t_hi_order_hh_df
        WHERE ds = (SELECT GREATEST('${today}', min_ds) FROM earliest_date)
          AND hh = 9
          AND order_status <> 'cancel'
          AND create_time <= delivery_date
    ) b
        ON a.order_code = b.order_code
)

-- 近30天所有开货物料集
,all_open_material AS (
    SELECT
        -- b.store_name,
        b.pos_store_id,
        a.sap_product_code AS material_code
    FROM shop_order_base a
    LEFT JOIN store_base b
        ON a.customer_code = b.customer_code
    WHERE REPLACE(SUBSTR(a.create_time, 1, 10), '-', '') between TO_CHAR(DATEADD(TO_DATE('${today}', 'yyyymmdd'), -30, 'dd'), 'yyyymmdd') and '${bizdate}'
    GROUP BY b.store_name, b.pos_store_id, a.sap_product_code
)

,store_material_stock_base AS (
    SELECT
        a.pos_store_id,
        a.material_code,
        is_dish_sale,  --- 物料是否用在任何一在售菜品
        material_group_id,
        material_group_id_adj, --- 无替换集的用material_code填充，用于后续聚合
        surplus_available_stock,
        deal_receive_order_nums,
        begin_available_stock,
        sales_amount,
        end_available_stock,
        material_group_sellout
    FROM store_material_stock_base_raw a 
    INNER JOIN all_open_material b 
    ON      a.pos_store_id = b.pos_store_id
    AND     a.material_code = b.material_code
)

--- 1.销售量、销售额、毛利聚合到门店维度
, store_sale as (
    select 
            pos_store_id
            , sum(pay_quantity) as pay_quantity
            , sum(pay_money) as pay_money
            , sum(gross_profit_money) as gross_profit_money
            , sum(task_sale_money) as task_sale_money
    from (
            select  pos_store_id
                    , store_name
                    , dish_code
                    , dish_unicode
                    , standard_name 
                    , max(pay_quantity) as pay_quantity
                    , max(pay_money) as pay_money
                    , max(gross_profit_money) as gross_profit_money
                    , max(task_sale_money) as task_sale_money
            from store_dish_base
            group by pos_store_id
                    , store_name
                    , dish_code
                    , dish_unicode
                    , standard_name     ----在standard_name维度去重
            )
    group by pos_store_id
)

--- 2.借货费用
,borrow_inventory AS (
    SELECT
        sb.pos_store_id,
        SUM(CASE WHEN b.borrow_material_amount>0 THEN 1 ELSE 0 END) as borrow_cnt,
        SUM(nvl(b.borrow_amount,0)) AS borrow_amount,
        SUM(nvl(b.borrow_material_amount,0)) AS borrow_money
    FROM argo_2_dev.src_feishu_store_material_borrow_df b
    INNER JOIN (SELECT DISTINCT pos_store_id,store_name
                FROM argo_2.ads_algo_gyl_base_organization_day_df
                where ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')) sb 
        ON b.store_name = sb.store_name    
    WHERE SUBSTR(b.ds,1,8) = GREATEST('${today}',20260602) -- 最早20260602有数
      AND b.problem_type = '借货'
      AND REPLACE(SUBSTR(b.create_time, 1, 10), '-', '') = '${bizdate}'
      AND b.material_code IS NOT NULL
    GROUP BY
        sb.pos_store_id
)

-- 3.过期费用
,store_expire AS (
    SELECT
        sb.pos_store_id,
        SUM(nvl(ol.material_qty,0)) AS expire_amount,
        SUM(nvl(ol.expire_material_amount,0)) AS expire_money
    FROM argo_2_dev.src_feishu_store_material_expire_df ol
    INNER JOIN  (SELECT DISTINCT pos_store_id,store_name
                FROM argo_2.ads_algo_gyl_base_organization_day_df
                where ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')) sb 
        ON ol.store_name = sb.store_name
    WHERE SUBSTR(ol.ds,1,8) = GREATEST('${today}',20260603) -- 最早20260603有数
      AND ol.problem_type = '过期'
      AND REPLACE(SUBSTR(ol.create_time, 1, 10), '-', '') = '${bizdate}'
      AND ol.material_code IS NOT NULL
    GROUP BY
        sb.pos_store_id
)

-- 4.退货金额
,return_raw AS (
    SELECT
        id,
        product_name,
        return_status,
        apply_code,
        return_num,
        customer_code,
        create_time,
        last_modifier_time,
        unit_name,
        sap_product_code,
        unit_code,
        price,
        hs
    FROM udi.src_supc_gyl_t_hi_return_order_item_hi
    WHERE hs >= CONCAT('${bizdate}', '08')
      AND hs <= CONCAT('${today}', '08')
)

,return_dedup AS (
    SELECT
        id,
        return_status,
        apply_code,
        return_num,
        customer_code,
        create_time,
        last_modifier_time,
        unit_name,
        sap_product_code,
        unit_code,
        price,
        hs
    FROM (SELECT *,
            ROW_NUMBER() OVER (PARTITION BY id, apply_code, customer_code, sap_product_code
                ORDER BY hs DESC,last_modifier_time DESC) AS rn
        FROM return_raw) t
    WHERE rn = 1
)

,store_return as (
    select 
        customer_code
        ,avg(price) as return_price
        ,sum(nvl(return_num*price,0)) as return_money
    from return_dedup
    where return_status <> 'cancel'
    group by customer_code
)

-- 5.开门库存
,store_material_stock as (
    select 
        smsb.pos_store_id
        , smsb.material_code 

        , smb.unit_price

        , smsb.surplus_available_stock
        , round(smsb.surplus_available_stock * smb.unit_price,4) as surplus_available_stock_money
        , round(smsb.deal_receive_order_nums, 4) as deal_receive_order_nums
        , round(smsb.deal_receive_order_nums * smb.unit_price,4) as deal_receive_order_money
        , round(nvl(smsb.begin_available_stock, smb.begin_available_stock),4) as begin_available_stock  --- 开门库存
        , round(nvl(smsb.begin_available_stock * smb.unit_price, smb.begin_available_stock_money),4) as begin_available_stock_money
        , round(smsb.sales_amount,4) as sales_amount
        , round(smsb.sales_amount * smb.unit_price, 4) as sales_money
        , round(smsb.end_available_stock,4) as end_available_stock
        , round(smsb.end_available_stock * smb.unit_price,4) as end_available_money

    from store_material_stock_base smsb 
    left join store_material_base smb 
        on smsb.pos_store_id = smb.pos_store_id 
        and smsb.material_code = smb.material_code 
)

,store_stock as (
    select 
        pos_store_id
        , sum(nvl(surplus_available_stock, 0)) as surplus_available_stock
        , sum(nvl(surplus_available_stock_money, 0)) as surplus_available_stock_money
        , sum(nvl(deal_receive_order_nums, 0)) as deal_receive_order_nums
        , sum(nvl(deal_receive_order_money, 0)) as deal_receive_order_money
        , sum(nvl(begin_available_stock, 0)) as begin_available_stock
        , sum(nvl(begin_available_stock_money, 0)) as begin_available_stock_money
        , sum(nvl(sales_amount, 0)) as sales_amount
        , sum(nvl(sales_money, 0)) as sales_money
        , sum(nvl(end_available_stock, 0)) as end_available_stock
        , sum(nvl(end_available_money, 0)) as end_available_money
    from store_material_stock
    group by pos_store_id
)


-- 6. 菜品沽清
,store_dish_sellout_raw as (
    select 
        pos_store_id
        , dish_code
        , max(dish_sellout_numerator) as dish_sellout_numerator
        , max(dish_sellout_denominator) as dish_sellout_denominator
    from store_dish_base
    where is_dish_sale = 1
    GROUP BY
        pos_store_id,
        dish_code
)
,store_dish_sellout as (
    select 
        pos_store_id
        , sum(dish_sellout_numerator) as dish_sellout_numerator
        , sum(dish_sellout_denominator) as dish_sellout_denominator
    from store_dish_sellout_raw
    group by pos_store_id
)

-- 7. 物料缺货率 (替换物料集维度)
,store_material_group_sellout AS (
    SELECT
        pos_store_id,
        material_group_id_adj,
        max(material_group_sellout) AS material_group_sellout_numerator,
        1 as material_group_sellout_denominator
    FROM store_material_stock_base
    WHERE is_dish_sale = 1    --- 只统计在售菜品对应的可替换物料集
    GROUP BY pos_store_id,
            material_group_id_adj
)
,store_material_sellout AS (
    SELECT
        pos_store_id,
        SUM(nvl(material_group_sellout_numerator,0)) AS material_group_sellout_numerator,
        SUM(nvl(material_group_sellout_denominator,0)) as material_group_sellout_denominator
    FROM store_material_group_sellout
    GROUP BY pos_store_id
)

-- 8. 智能开货物料 (替换物料集维度)
,material_group_relation AS (
    SELECT a.material_group_id AS material_replace_code,
        a.material_code,
        a.material_name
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

-- 最近30天智能开货物料集,空值回退为物料编码。
,open_material AS (
    SELECT shop_id, NVL(material_replace_code, material_code) AS material_replace_code
    FROM argo_2.ads_algo_material_recommend_check_df
    WHERE  SUBSTR(ds, 1, 8) BETWEEN TO_CHAR(DATEADD(TO_DATE('${today}', 'yyyymmdd'), -30, 'dd'),'yyyymmdd') AND '${bizdate}'
      AND SUBSTR(ds, 9, 2) = '11'
    GROUP BY shop_id, NVL(material_replace_code, material_code)
)

,all_open_material_with_group AS (
    SELECT
        -- a.store_name,
        a.pos_store_id,
        a.material_code,
        NVL(b.material_replace_code, a.material_code) AS material_replace_code
    FROM all_open_material a
    LEFT JOIN material_group_relation b
        ON a.material_code = b.material_code
)

,cover_base AS (
    SELECT
        -- a.store_name,
        a.pos_store_id,
        a.material_code,
        a.material_replace_code,
        CASE WHEN b.material_replace_code IS NOT NULL THEN 1 ELSE 0 END AS material_group_is_cover_numerator,
        1 as material_group_is_cover_denominator
    FROM all_open_material_with_group a
    LEFT JOIN open_material b
        ON a.pos_store_id = b.shop_id
       AND a.material_replace_code = b.material_replace_code
)

-- 同一替换物料集可能包含多个物料，先按门店、替换物料集去重。
,store_material_group_cover AS (
    SELECT pos_store_id,
        material_replace_code,
        MAX(material_group_is_cover_numerator) AS is_cover_material_group
    FROM cover_base
    WHERE pos_store_id IS NOT NULL
    GROUP BY pos_store_id, material_replace_code
)

,shop_material_cover AS (
    SELECT pos_store_id,
        SUM(is_cover_material_group) AS cover_numerator,
        COUNT(1) AS cover_denominator
    FROM store_material_group_cover
    GROUP BY pos_store_id
)
-- ,store_material_recommend as (
--     select shop_id ,material_code, 1 as is_recommend
--     from argo_2.ads_algo_material_recommend_check_df 
--     where ds >= concat(to_char(dateadd(to_date('${bizdate}', 'yyyymmdd'), -30, 'dd'), 'yyyymmdd'),'11') -- 过去30天有智能开货的物料
--         and ds < CONCAT('${bizdate}', '11')
-- )

-- ,shop_material_cover_base as (
--     select a.pos_store_id
--             ,a.material_code
--             ,a.material_group_id_adj
--             ,a.is_dish_sale
--             ,CASE WHEN b.is_recommend = 1 THEN 1 ELSE 0 END as is_cover
--     from store_material_stock_base a
--     left join  store_material_recommend b 
--         on a.pos_store_id = b.shop_id 
--         and a.material_code = b.material_code
-- )

-- ,shop_material_group_cover as (
--     select pos_store_id
--             ,material_group_id_adj
--             ,max(nvl(is_cover,0)) as material_group_is_cover_numerator
--             ,1 as material_group_is_cover_denominator
--     from shop_material_cover_base
--     where is_dish_sale = 1 --- 只统计在售门店对应物料所在物料组
--     group by pos_store_id
--             ,material_group_id_adj
-- )

-- ,shop_material_cover as (
--     select pos_store_id
--             ,sum(material_group_is_cover_numerator) as cover_numerator
--             ,sum(material_group_is_cover_denominator) as cover_denominator
--     from shop_material_group_cover
--     group by pos_store_id
-- )

-- 9. 采纳率
,recommend_order_base as (
    SELECT  shop_id as pos_store_id 
            ,material_code
            ,order_data AS order_date
            ,algo_acceptance
    FROM    (
                SELECT  shop_id
                        ,material_code
                        ,order_data
                        ,algo_acceptance
                        ,ROW_NUMBER() OVER (
                            PARTITION BY customer_code, material_code
                            ORDER BY order_data DESC
                                    ,order_date_recommend DESC
                                    ,order_date_real_order DESC
                        ) AS rn
                FROM    argo_2.dwd_algo_seal_stock_all_index_df
                WHERE   ds >= concat(to_char(dateadd(to_date('${bizdate}', 'yyyymmdd'), -30, 'dd'), 'yyyymmdd'),'11')
                AND     ds <= '${bizdate}'
                AND     is_recommend = 1  --- 只统计配置自动开货的货物
            ) t
    WHERE   rn = 1
)

,store_acceptance AS (
    select pos_store_id
            ,sum(nvl(algo_acceptance,0)) as acceptance_numerator
            ,count(*) as acceptance_denominator
    from recommend_order_base
    group by pos_store_id
)

-- 11. 预测 
,store_dish_forcast AS (
    SELECT
        pos_store_id,
        dish_unicode,
        MAX(sale_quantity) AS sale_quantity,
        MAX(forecast_t1) AS forecast_t1,
        MAX(forecast_t2) AS forecast_t2
    FROM store_dish_base
    WHERE is_dish_sale = 1
      AND (
            forecast_t1 IS NOT NULL
         OR forecast_t2 IS NOT NULL
      )
    GROUP BY
        pos_store_id,
        dish_unicode
)

,store_forecast AS (
    select pos_store_id
            ,sum(nvl(sale_quantity,0)) as forecast_denominator

            ,sum(nvl((ABS(sale_quantity - NVL(forecast_t1, 0))),0)) as t1_forecast_numerator
            ,1 - sum(nvl((ABS(sale_quantity - NVL(forecast_t1, 0))),0))/sum(nvl(sale_quantity,0)) as t1_forecast_acc

            ,sum(nvl((ABS(sale_quantity - NVL(forecast_t2, 0))),0)) as t2_forecast_numerator
            ,1 - sum(nvl((ABS(sale_quantity - NVL(forecast_t2, 0))),0))/sum(nvl(sale_quantity,0)) as t2_forecast_acc    
    from    store_dish_forcast
    group by  pos_store_id
)

-- 12. 盘点 
-- ,inventory_task AS (
--     select t1.task_code, t1.shop_name 
--     from argo_2.scm_stock_task_shop_new t1
--     where pt = concat('${today}','11')
--     and dr = 'N'
-- )

,inventory_count_detail AS (
    select 
        shop_id
        ,material_code
        , inventory_date AS inventory_time
        ,TO_CHAR(inventory_date, 'yyyymmdd') as inventory_date
        ,available_stock
        ,change_amount 
        ,abs(change_amount) AS change_amount_abs
        ,available_stock + change_amount AS end_available_stock --- 盘点后可用库存
        ,if((1-abs(change_amount)/if(available_stock = 0,0.1,available_stock)) <= 0 
            or (1-abs(change_amount)/if(available_stock = 0,0.1,available_stock)) > 1, 0,
            (1-abs(change_amount)/if(available_stock = 0,0.1,available_stock))) AS zql --- 准确率
        ,1 AS inventory_count_cnt 
    from udi.src_chain_scm_inventory_count_details_hh t1  --- 每个分区含过去9天的盘点信息
    where ds = concat('${today}','11') 
    and TO_CHAR(inventory_date, 'yyyymmdd') = '${bizdate}' --- 业务日的盘点条目
    -- and if(DATE_FORMAT(inventory_date,'hh') >= '21',to_char(date_add(inventory_date,1),'yyyymmdd'),DATE_FORMAT(inventory_date,'yyyymmdd')) >= to_char(date_add('${today}',-8),'yyyymmdd') 
)

,inventory_count AS (
    select a.pos_store_id
            ,sum(nvl(b.change_amount_abs,0)) AS inventory_deviation_numerator
            ,sum(abs(nvl(b.available_stock,0))) AS inventory_deviation_denominator
            ,sum(CASE WHEN zql<=0.7 and change_amount_abs>=5 THEN 1 ELSE 0 END) as low_zql_numerator  --- 极端low_zql_cnt
            ,sum(nvl(inventory_count_cnt,0)) AS low_zql_denominator
    from store_material_base a 
    left join inventory_count_detail b
        on a.pos_store_id = b.shop_id
        and a.material_code = b.material_code 
    group by a.pos_store_id
)

-- 13. 到货
,store_delivery AS (
    select pos_store_id
            , sum(nvl(plan_delivery_qty,0)) AS plan_delivery_qty
            , sum(nvl(actual_delivery_qty,0)) AS actual_delivery_qty
    from store_material_base
    group by pos_store_id
)

-- 14.门店状态
,store_open_status AS (
    select store_code, max(store_status_name) AS store_status_name
    from cmdm.dim_pub_store_basic_status
    where ds = '${bizdate}'
    group by store_code
)

--- 汇总结果
,combine_result as (
    select 
        sb.prov_name
        ,sb.city_name
        ,sb.pos_store_id 
        ,sb.customer_code
        ,sb.store_code 
        ,sb.store_name 
        ,sb.mid_store_flag -- 是否中台开货门店
        ,sos.store_status_name  -- 门店营业状态
        
        ,nvl(ss.pay_quantity,0) as pay_quantity   -- 销售量
        ,nvl(ss.pay_money,0)   as pay_money   -- 销售额
        ,nvl(ss.gross_profit_money,0) as gross_profit_money -- 毛利
        ,nvl(ss.task_sale_money,0) as task_sale_money -- 动促优惠额

        ,nvl(bi.borrow_money,0) as borrow_money -- 借货金额
        ,nvl(bi.borrow_cnt,0) as borrow_cnt --借货次数

        ,nvl(se.expire_money,0) as expire_money -- 过期金额
        ,CAST(nvl(sr.return_money,0) AS DOUBLE) as return_money -- 退货金额

        ,nvl(ssk.begin_available_stock,0)  as begin_available_stock -- 开门库存（含应签未签）
        ,nvl(ssk.begin_available_stock_money,0) as begin_available_stock_money -- 开门库存金额
        ,nvl(ssk.sales_amount,0) as sales_amount -- 销售出库量
        ,nvl(ssk.sales_money,0) as sales_money -- 销售出库金额

        ,nvl(sds.dish_sellout_numerator,0) as dish_sellout_numerator -- 菜品沽清分子
        ,sds.dish_sellout_denominator -- 菜品沽清分母
        ,CASE WHEN NVL(sds.dish_sellout_denominator,0) = 0 THEN 0
            ELSE NVL(sds.dish_sellout_numerator,0) / sds.dish_sellout_denominator
            END AS dish_sellout_rate  -- 沽清率
        
        ,sms.material_group_sellout_numerator -- 物料缺货分子
        ,sms.material_group_sellout_denominator -- 物料缺货分母
        ,CASE WHEN NVL(sms.material_group_sellout_denominator,0) = 0 THEN 0
            ELSE NVL(sms.material_group_sellout_numerator,0) / sms.material_group_sellout_denominator
            END AS material_sellout_rate  -- 缺货率
        
        ,CASE WHEN NVL(ssk.sales_amount,0) = 0 THEN 0
            ELSE NVL(ssk.begin_available_stock,0) / ssk.sales_amount
            END AS turnover  -- 周转（开门库存量/销售量）
        ,CASE WHEN NVL(ssk.sales_money,0) = 0 THEN 0
            ELSE NVL(ssk.begin_available_stock_money,0) / ssk.sales_money
            END AS turnover_money  -- 周转（开门库存金额/销售金额）
        
        ,CASE WHEN NVL(ssk.sales_money,0) = 0 THEN 0
            ELSE CAST(NVL(sr.return_money,0) AS DOUBLE) / ssk.sales_money
            END AS return_rate  -- 退货率

        ,CASE WHEN NVL(ssk.sales_money,0) = 0 THEN 0
            ELSE NVL(ss.task_sale_money,0) / ssk.sales_money
            END AS task_sale_rate  -- 动促优惠率

        ,smc.cover_numerator
        ,smc.cover_denominator
        ,CASE WHEN NVL(smc.cover_denominator,0) = 0 THEN 0
            ELSE NVL(smc.cover_numerator,0) / smc.cover_denominator
            END AS cover_rate  -- 智能开货物料覆盖率

        ,sa.acceptance_numerator
        ,sa.acceptance_denominator
        ,CASE WHEN NVL(sa.acceptance_denominator,0) = 0 THEN 0
            ELSE NVL(sa.acceptance_numerator,0) / sa.acceptance_denominator
            END AS acceptance_rate  -- 智能开货采纳率

        ,sa.acceptance_numerator as automation_numerator
        ,smc.cover_denominator as automation_denominator
        ,CASE WHEN NVL(smc.cover_denominator,0) = 0 THEN 0
            ELSE NVL(sa.acceptance_numerator,0) / (smc.cover_denominator)
            END AS automation_rate  -- 自动化率   

        ,sf.forecast_denominator
        ,sf.t1_forecast_numerator
        ,sf.t1_forecast_acc
        ,sf.t2_forecast_numerator
        ,sf.t2_forecast_acc

        ,CAST(ic.inventory_deviation_numerator AS DOUBLE) as inventory_deviation_numerator
        ,CAST(ic.inventory_deviation_denominator AS DOUBLE) as inventory_deviation_denominator
        ,CASE
            WHEN NVL(ic.inventory_deviation_denominator, 0) = 0 THEN 0
            WHEN 1 - NVL(ic.inventory_deviation_numerator, 0) / ic.inventory_deviation_denominator < 0 THEN 0
            ELSE CAST(1 - NVL(ic.inventory_deviation_numerator, 0) / ic.inventory_deviation_denominator AS DOUBLE)
        END AS inventory_acc_rate  -- 盘点准确率           
        ,ic.low_zql_numerator
        ,ic.low_zql_denominator
        ,CASE WHEN NVL(ic.low_zql_denominator,0) = 0 THEN 0
            ELSE NVL(ic.low_zql_numerator,0) / ic.low_zql_denominator
            END AS low_zql_rate  -- 盘点低准确率占比   
        
        ,sd.plan_delivery_qty
        ,sd.actual_delivery_qty
        ,CASE WHEN NVL(sd.plan_delivery_qty,0) = 0 THEN 0
            ELSE NVL(sd.actual_delivery_qty,0) / sd.plan_delivery_qty
            END AS delivery_fulfillment_rate  -- 到货满足率          
        
        , '${bizdate}' as biz_date    

        ,nvl(se.expire_amount,0) as expire_amount -- 过期物料数量

    from store_base sb 
    left join store_sale ss 
        on sb.pos_store_id = ss.pos_store_id
    left join borrow_inventory bi 
        on sb.pos_store_id = bi.pos_store_id
    left join store_expire se 
        on sb.pos_store_id = se.pos_store_id
    left join store_return sr 
        on sb.customer_code = sr.customer_code
    left join store_stock ssk 
        on sb.pos_store_id = ssk.pos_store_id
    left join store_dish_sellout sds 
        on sb.pos_store_id = sds.pos_store_id
    left join store_material_sellout sms 
        on sb.pos_store_id = sms.pos_store_id
    left join shop_material_cover smc 
        on sb.pos_store_id = smc.pos_store_id
    left join store_acceptance sa
        on sb.pos_store_id = sa.pos_store_id
    left join store_forecast sf 
        on sb.pos_store_id = sf.pos_store_id
    left join inventory_count ic
        on sb.pos_store_id = ic.pos_store_id
    left join store_delivery sd 
        on sb.pos_store_id = sd.pos_store_id
    left join store_open_status sos 
        on sb.store_code = sos.store_code
    -- left join sellout_store_dish ssd 
    --     on sb.store_code = ssd.store_code
)

INSERT OVERWRITE TABLE argo_2.dwd_jxc_store_data_base_df PARTITION(ds='${bizdate}')
select * from combine_result;
;

-- with 
-- table1 as (
-- select store_name, store_code, dish_sellout_numerator, dish_sellout_denominator, dish_sellout_rate
-- from argo_2_dev.dwd_jxc_store_data_base_df
-- where ds = '${bizdate}'
-- )

-- , table2 as (
-- select store_name, store_code, dish_sellout_numerator, dish_sellout_denominator, dish_sellout_rate
-- from argo_2.dwd_jxc_store_data_base_df
-- where ds = '${bizdate}'
-- )

-- select a.store_name, a.store_code, a.dish_sellout_numerator, a.dish_sellout_denominator, a.dish_sellout_rate, 
-- b.dish_sellout_numerator as dish_sellout_numerator_new, b.dish_sellout_denominator as dish_sellout_denominator_new, b.dish_sellout_rate as dish_sellout_rate_new
-- , case when a.dish_sellout_numerator <> b.dish_sellout_numerator then 1 else 0 end as diff 
-- from table2 a 
-- left join table1 b 
-- on a.store_name = b.store_name 
-- where a.dish_sellout_numerator <> b.dish_sellout_numerator


-- ;
-- CREATE TABLE IF NOT EXISTS dwd_jxc_store_data_base_df(
-- 	prov_name STRING COMMENT '省份',
-- 	 city_name STRING COMMENT '城市',
-- 	 pos_store_id STRING COMMENT 'POS门店ID',
-- 	 customer_code STRING COMMENT '客户编码',
-- 	 store_code STRING COMMENT '门店编码',
-- 	 store_name STRING COMMENT '门店名称',
-- 	 mid_store_flag BIGINT COMMENT '是否中台开货门店',
-- 	 store_status_name STRING COMMENT '门店营业状态',
-- 	 pay_quantity DOUBLE COMMENT '销售量',
-- 	 pay_money DOUBLE COMMENT '销售额',
-- 	 gross_profit_money DOUBLE COMMENT '毛利',
-- 	 task_sale_money DOUBLE COMMENT '动促优惠额',
-- 	 borrow_money DOUBLE COMMENT '借货金额',
-- 	 borrow_cnt BIGINT COMMENT '借货次数',
-- 	 expire_money DOUBLE COMMENT '过期金额',
-- 	 return_money DOUBLE COMMENT '退货金额',
-- 	 begin_available_stock DOUBLE COMMENT '开门库存',
-- 	 begin_available_stock_money DOUBLE COMMENT '开门库存金额',
-- 	 sales_amount DOUBLE COMMENT '销售出库量',
-- 	 sales_money DOUBLE COMMENT '销售出库金额',
-- 	 dish_sellout_numerator DOUBLE COMMENT '菜品沽清分子',
-- 	 dish_sellout_denominator DOUBLE COMMENT '菜品沽清分母',
-- 	 dish_sellout_rate DOUBLE COMMENT '菜品沽清率',
-- 	 material_group_sellout_numerator DOUBLE COMMENT '物料缺货分子',
-- 	 material_group_sellout_denominator DOUBLE COMMENT '物料缺货分母',
-- 	 material_sellout_rate DOUBLE COMMENT '物料缺货率',
-- 	 turnover DOUBLE COMMENT '周转-开门库存量/销售量',
-- 	 turnover_money DOUBLE COMMENT '周转-开门库存金额/销售金额',
-- 	 return_rate DOUBLE COMMENT '退货率',
-- 	 task_sale_rate DOUBLE COMMENT '动促优惠率',
-- 	 cover_numerator DOUBLE COMMENT '智能开货物料覆盖分子',
-- 	 cover_denominator DOUBLE COMMENT '智能开货物料覆盖分母',
-- 	 cover_rate DOUBLE COMMENT '智能开货物料覆盖率',
-- 	 acceptance_numerator DOUBLE COMMENT '智能开货采纳分子',
-- 	 acceptance_denominator DOUBLE COMMENT '智能开货采纳分母',
-- 	 acceptance_rate DOUBLE COMMENT '智能开货采纳率',
-- 	 automation_numerator DOUBLE COMMENT '自动化率分子',
-- 	 automation_denominator DOUBLE COMMENT '自动化率分母',
-- 	 automation_rate DOUBLE COMMENT '自动化率',
-- 	 forecast_denominator DOUBLE COMMENT '预测分母',
-- 	 t1_forecast_numerator DOUBLE COMMENT 'T1预测偏差分子',
-- 	 t1_forecast_acc DOUBLE COMMENT 'T1预测准确率',
-- 	 t2_forecast_numerator DOUBLE COMMENT 'T2预测偏差分子',
-- 	 t2_forecast_acc DOUBLE COMMENT 'T2预测准确率',
-- 	 inventory_deviation_numerator DOUBLE COMMENT '盘点偏差分子',
-- 	 inventory_deviation_denominator DOUBLE COMMENT '盘点偏差分母',
-- 	 inventory_acc_rate DOUBLE COMMENT '盘点准确率',
-- 	 low_zql_numerator DOUBLE COMMENT '盘点低准确率分子',
-- 	 low_zql_denominator DOUBLE COMMENT '盘点低准确率分母',
-- 	 low_zql_rate DOUBLE COMMENT '盘点低准确率占比',
-- 	 plan_delivery_qty DOUBLE COMMENT '计划到货量',
-- 	 actual_delivery_qty DOUBLE COMMENT '实际到货量',
-- 	 delivery_fulfillment_rate DOUBLE COMMENT '到货满足率',
-- 	 biz_date STRING COMMENT '业务日期',
-- 	 expire_amount DOUBLE COMMENT '过期物料数量'
-- ) 
-- PARTITIONED BY (ds STRING COMMENT '分区日期') STORED AS aliorc 
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='门店经营数据大盘底表');


-- select ds, sum(mid_store_flag) as mid, sum(pay_money) as pay_money, sum(task_sale_money) as task_sale_money
--         ,sum(begin_available_stock) as begin_available_stock, sum(sales_amount) as sales_amount
--         , avg(material_sellout_rate) as material_sellout_rate, avg(dish_sellout_rate) as dish_sellout_rate
--         , sum(return_money) as return_money,  sum(expire_money) as expire_money, avg(cover_rate) as cover_rate
--         , avg(acceptance_rate) as acceptance_rate, avg(t1_forecast_acc) as t1_forecast_acc
--         , avg(inventory_acc_rate) as inventory_acc_rate, avg(delivery_fulfillment_rate) as delivery_fulfillment_rate
-- from argo_2.dwd_jxc_store_data_base_df
-- where ds >='${bizdate}'
-- and store_status_name = '营业'
-- group by ds 

-- select * from argo_2_dev.dwd_jxc_store_dish_material_sellout_data_base_df
-- where ds >='${bizdate}'
-- and surplus_available_stock is not null 
-- -- and store_status_name = '营业'
-- and store_name like '%佛山一店%'
-- order by material_group_surplus_available_stock asc  




-- select * from argo_2.dwd_jxc_store_data_base_df 
-- where ds >='${bizdate}'
-- -- and store_status_name = '营业'
-- and store_name like '%佛山一店%'
-- order by begin_available_stock desc 



-- select ds, sum(nvl(begin_available_stock,0)) as begin_available_stock , sum(nvl(begin_available_stock_money,0)) as begin_available_stock_money 
-- from argo_2.dwd_jxc_store_data_base_df   
-- where ds >='${bizdate}'
-- -- and store_status_name = '营业'
-- -- and store_name like '佛山一店%'
-- group by ds
-- order by ds 
-- ;


-- select ds, store_code,store_name, begin_available_stock, begin_available_stock_money, sales_amount, sales_money
-- from argo_2.dwd_jxc_store_data_base_df 
-- where ds >='${bizdate}'
-- -- and store_status_name = '营业'
-- and store_name like '佛山一店%'
-- and begin_available_stock is not null 
-- order by ds asc  
-- ;

-- select ds, store_code,store_name
-- -- , material_code
-- , sum(begin_available_stock) as begin_available_stock
-- , sum(begin_available_stock_money) as begin_available_stock_money
-- , sum(sales_amount) as sales_amount
-- , sum(sales_money) as sales_money
-- , sum(unit_price) as unit_price
-- , count(1) as cnt 
-- FROM argo_2.dwd_jxc_store_material_data_base_df 
-- WHERE ds >= '${bizdate}'
-- and store_name like '佛山一店%'
-- and begin_available_stock is not null 
-- and begin_available_stock>0
-- group by ds, store_code,store_name
-- , material_code
-- and material_code in (4064474,4065828,3729159)
-- order by material_code, ds 
-- AND NOT (material_code in (4064474,4065828,3729159) AND surplus_available_stock < -4000000) -- 6月15后脏数据过滤
-- AND NOT (material_code in (4064474,4065828,3729159) AND sales_amount > 4000000) -- 6月15后脏数据过滤


