--@exclude_input=udi.src_supc_gyl_t_hi_return_order_item_hi
--@exclude_input=argo_2.dwd_jxc_scm_material_unit_base_df
--@exclude_input=udi.ods_pos_rep_dish_sale_shop_df
--@exclude_input=edw_prd.dwt_trd_dish_sale_task_shop_di
--@exclude_input=uds.ads_pub_store_basic_df
--@exclude_input=argo_2.src_feishu_argo_mid_store_df
--@exclude_input=argo_2.ads_algo_gyl_base_organization_day_df
--odps sql 
--********************************************************************--
--创建时间:2026-06-08 19:13:43
--创建者:张文修-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH 
-- 1. 门店
store_org_raw AS (
    SELECT DISTINCT
        customer_code,
        pos_store_id,
        store_code,
        store_name,
        prov_name,
        city_name
    FROM argo_2.ads_algo_gyl_base_organization_day_df
    WHERE ds = CONCAT('${bizdate}', '11')
      AND customer_code IS NOT NULL
      AND pos_store_id IS NOT NULL
      AND store_code IS NOT NULL
)

,mid_store AS (
    SELECT
        distinct store_name,
        REPLACE(take_date, '-', '') AS take_date
    FROM argo_2.src_feishu_argo_mid_store_df
    WHERE 
        ds = max_pt('argo_2.src_feishu_argo_mid_store_df')
      AND flag = '是'
      AND REPLACE(take_date, '-', '') <= '${bizdate}'
)

, store_status as (
    select pos_store_id, max(store_status_name) as store_status_name 
    from uds.ads_pub_store_basic_df
    where ds = '${bizdate}'
    group by pos_store_id
)

,store_base AS (
    SELECT
        a.customer_code,
        a.pos_store_id,
        a.store_code,
        a.store_name,
        a.prov_name,
        a.city_name,
        CASE WHEN b.take_date IS NULL THEN 0 ELSE 1 END AS mid_store_flag,
        ss.store_status_name
    FROM store_org_raw a
    LEFT JOIN mid_store b
        ON a.store_name = b.store_name
    LEFT JOIN store_status ss 
        on a.pos_store_id = ss.pos_store_id 
)


--- 2.借货费用
,borrow_inventory AS (
    SELECT
        sb.pos_store_id,
        SUM(b.borrow_amount) AS borrow_amount,
        SUM(b.borrow_material_amount) AS borrow_money
    FROM argo_2_dev.src_feishu_store_material_borrow_df b
    INNER JOIN store_base sb 
        ON b.store_name = sb.store_name
    WHERE b.ds = MAX_PT('argo_2_dev.src_feishu_store_material_borrow_df')
      AND b.problem_type = '借货'
      AND REPLACE(SUBSTR(b.create_time, 1, 10), '-', '') = '${bizdate}'
      AND b.material_code IS NOT NULL
    GROUP BY
        sb.pos_store_id
)

-- 3. 过期费用
,overdue_loss AS (
    SELECT
        sb.pos_store_id,
        SUM(ol.material_qty) AS expire_amount,
        SUM(ol.expire_material_amount) AS expire_money
    FROM argo_2_dev.src_feishu_store_material_expire_df ol
    INNER JOIN store_base sb 
        ON ol.store_name = sb.store_name
    WHERE ol.ds = MAX_PT('argo_2_dev.src_feishu_store_material_expire_df')
      AND ol.problem_type = '过期'
      AND REPLACE(SUBSTR(ol.create_time, 1, 10), '-', '') = '${bizdate}'
      AND ol.material_code IS NOT NULL
    GROUP BY
        sb.pos_store_id
)

--- 4.动促额
,dish_sale_task_raw as (
    select busi_date
            ,store_code
            ,dish_id
            ,standard_name
            ,dish_code
            ,dish_unicode
            ,dish_price
            ,task_id
            ,task_price 
            ,sale_quantity as task_sales_quantity
            , nvl((dish_price - task_price) * sale_quantity,0) as task_sale_money
            ,type
    from edw_prd.dwt_trd_dish_sale_task_shop_di
    where ds = '${bizdate}'
    and busi_date = '${bizdate}'
    and dr = 'N'
    and sale_quantity > 0 
)

,dish_sale_task as (
    select 
            store_code
            , round(sum(nvl(task_sales_quantity,0)),4) as task_sales_quantity
            , round(sum(nvl(task_sale_money,0)),4) as task_sale_money
    from dish_sale_task_raw
    group by store_code
)

--- 5.销售额、菜品毛利(考虑半份菜)
,profit_base AS (
    SELECT
        store_name,
        dish_code,
        dish_name,
        standard_name,
        sale_quantity,
        -- actual_sale_price_ti,
        -- actual_sale_price,
        actual_cost_price AS unit_cost
        -- actual_dish_cost,
        -- actual_gross_profit_rate
    FROM uds.ads_itm_dish_rate_detail_di
    WHERE ds BETWEEN '20260101' AND  '${bizdate}'
      AND actual_gross_profit_rate IS NOT NULL
      AND actual_dish_cost <> 0
      AND actual_cost_price > 0
      AND actual_cost_price < 240
)


,profit_std AS (
    -- 门店 + 菜品 + 规格成本
    SELECT
        store_name,
        dish_code,
        standard_name,
        AVG(unit_cost) AS unit_cost
    FROM profit_base
    GROUP BY
        store_name,
        dish_code,
        standard_name
)

,profit_dish AS (
    -- 门店 + 菜品成本兜底
    SELECT
        store_name,
        dish_code,
        AVG(unit_cost) AS unit_cost
    FROM profit_base
    GROUP BY
        store_name,
        dish_code
)

,sale_detail AS (
    SELECT
        REPLACE(SUBSTR(busi_date, 1, 13), '-', '') AS biz_date,
        shop_id,
        b.store_code,
        shop_name,
        dish_code,
        dish_unicode,
        max(dish_name) as dish_name,
        standard_name,
        SUM(NVL(pay_quantity, 0)) AS pay_quantity,
        SUM(NVL(pay_money, 0))    AS pay_money
    FROM udi.ods_pos_rep_dish_sale_shop_df a 
    LEFT JOIN store_org_raw b 
    on a.shop_id = b.pos_store_id 
    WHERE ds = '${bizdate}'
      AND REPLACE(SUBSTR(busi_date, 1, 13), '-', '') = '${bizdate}'
      AND pay_money > 0
    GROUP BY
        busi_date,
        shop_id,
        b.store_code,
        shop_name,
        dish_code,
        dish_unicode,
        standard_name
)


,sale_with_cost AS (
    SELECT
        s.biz_date,
        s.shop_id,
        -- s.shop_name,
        s.dish_code,
        s.dish_unicode,
        s.dish_name,
        s.standard_name,
        s.pay_quantity,
        s.pay_money,

        CASE
            WHEN ps.unit_cost IS NOT NULL THEN ps.unit_cost
            WHEN ps.unit_cost IS NULL AND pd.unit_cost IS NOT NULL THEN pd.unit_cost / 2
            ELSE NULL
        END AS unit_cost,

        s.pay_quantity * CASE
            WHEN ps.unit_cost IS NOT NULL THEN ps.unit_cost
            WHEN ps.unit_cost IS NULL AND pd.unit_cost IS NOT NULL THEN pd.unit_cost / 2
            ELSE 0
        END AS total_cost,

        s.pay_money - s.pay_quantity * CASE
            WHEN ps.unit_cost IS NOT NULL THEN ps.unit_cost
            WHEN ps.unit_cost IS NULL AND pd.unit_cost IS NOT NULL THEN pd.unit_cost / 2
            ELSE 0
        END AS gross_profit_money
    FROM sale_detail s
    LEFT JOIN profit_std ps
        ON s.shop_name = ps.store_name
       AND s.dish_code = ps.dish_code
       AND s.standard_name = ps.standard_name
    LEFT JOIN profit_dish pd
        ON s.shop_name = pd.store_name
       AND s.dish_code = pd.dish_code
)

,store_sale_profit AS (
    SELECT
        biz_date,
        shop_id,
        sum(nvl(pay_quantity,0)) as pay_quantity,
        sum(nvl(pay_money,0)) as pay_money,
        sum(nvl(total_cost,0)) as total_cost,
        sum(nvl(gross_profit_money,0)) as gross_profit_money
    from sale_with_cost
    group by biz_date,
            shop_id
)

-- 6.退货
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
    FROM (
        SELECT *,
            ROW_NUMBER() OVER (PARTITION BY id, apply_code, customer_code, sap_product_code
                ORDER BY hs DESC,last_modifier_time DESC) AS rn
        FROM return_raw
    ) t
    WHERE rn = 1
)


,unit_base AS (
    SELECT distinct material_code
        , material_unit_code
        , material_base_unit_code
        , material_base_unit_name
        , unit_molecule
        , unit_denominator 
    FROM argo_2.dwd_jxc_scm_material_unit_base_df
    WHERE ds = '${bizdate}'
)

,store_material_return_raw as (
    select  rd.return_num,
            nvl(rd.return_num,0) * nvl(ub.unit_molecule,1)/nvl(ub.unit_denominator,1) as return_num_base_unit,
            customer_code,
            unit_name,
            sap_product_code,
            unit_code,
            price,
            return_status
    from return_dedup rd 
    left join unit_base ub 
    on rd.sap_product_code = ub.material_code
    AND rd.unit_code = ub.material_unit_code
)


,store_material_return_sum as (
    select 
        customer_code
        , sap_product_code
        ,sum(nvl(return_num,0)) as return_num
        ,sum(nvl(return_num_base_unit,0)) as return_num_base_unit
        ,avg(price) as return_price
        ,sum(nvl(return_num*price,0)) as return_money
    from store_material_return_raw
    where return_status <> 'cancel'
    group by customer_code, sap_product_code
)

,store_return as (
    select 
        customer_code
        ,round(sum(nvl(return_num_base_unit,0)),4) as return_amount
        ,round(sum(nvl(return_money,0)),4) as return_money
    from store_material_return_sum smrb
    group by customer_code
)


,result AS (
    select 
        sb.customer_code,
        sb.pos_store_id,
        sb.store_code,
        sb.store_name,
        sb.prov_name,
        sb.city_name,
        sb.mid_store_flag, 
        sb.store_status_name,

        nvl(ssp.pay_quantity,0) as pay_quantity,
        nvl(ssp.pay_money,0) as pay_money,
        nvl(ssp.total_cost,0) as total_cost,
        nvl(ssp.gross_profit_money,0) as gross_profit_money,

        CAST(nvl(dst.task_sales_quantity,0) AS DOUBLE) as task_sales_quantity,
        CAST(nvl(dst.task_sale_money,0) AS DOUBLE) as task_sale_money,

        nvl(bi.borrow_amount,0) as borrow_amount,
        nvl(bi.borrow_money,0) as borrow_money,
        nvl(ol.expire_amount,0) as expire_amount,
        nvl(ol.expire_money,0) as expire_money,

        CAST(nvl(sr.return_amount,0) AS DOUBLE) as return_amount,
        CAST(nvl(sr.return_money,0) AS DOUBLE) as return_money

    from store_base sb
    left join store_sale_profit ssp 
        on sb.pos_store_id = ssp.shop_id
    left join overdue_loss ol 
        on sb.pos_store_id = ol.pos_store_id
    left join borrow_inventory bi 
        on sb.pos_store_id = bi.pos_store_id
    left join dish_sale_task dst 
        on sb.store_code = dst.store_code
    left join store_return sr 
        on sb.customer_code = sr.customer_code
)

INSERT OVERWRITE TABLE argo_2_dev.temporary_store_borrow_expire_task_sale_df PARTITION(ds='${bizdate}')
SELECT * FROM result;


-- CREATE TABLE IF NOT EXISTS argo_2_dev.temporary_store_borrow_expire_task_sale_df (
--     customer_code        STRING  COMMENT '客户编码',
--     pos_store_id         STRING  COMMENT 'POS门店ID',
--     store_code           STRING  COMMENT '门店编码',
--     store_name           STRING  COMMENT '门店名称',
--     prov_name            STRING  COMMENT '省份',
--     city_name            STRING  COMMENT '城市',
--     mid_store_flag       BIGINT  COMMENT '中台门店标识',
--     store_status_name    STRING  COMMENT '门店状态',
--     pay_quantity         DOUBLE  COMMENT '支付销量',
--     pay_money            DOUBLE  COMMENT '支付金额',
--     total_cost           DOUBLE  COMMENT '总成本',
--     gross_profit_money   DOUBLE  COMMENT '毛利金额',
--     task_sales_quantity  DOUBLE  COMMENT '动促销量',
--     task_sale_money      DOUBLE  COMMENT '动促优惠金额',
--     borrow_amount        DOUBLE  COMMENT '借货数量',
--     borrow_money         DOUBLE  COMMENT '借货金额',
--     expire_amount        DOUBLE  COMMENT '过期数量',
--     expire_money         DOUBLE  COMMENT '过期金额'
-- )
-- COMMENT '门店借货过期动促销售临时汇总表'
-- PARTITIONED BY (
--     ds STRING COMMENT '业务日期yyyymmdd'
-- );

-- select ds, sum(pay_money) as pay,  sum(gross_profit_money) as profit, sum(task_sale_money) as tasksale, sum(borrow_money) as borrow, sum(expire_money) as expire,sum(return_money) as return, sum(mid_store_flag) as midstore
-- from argo_2_dev.temporary_store_borrow_expire_task_sale_df
-- where ds in ('20260305','20260408','20260315','20260415','20260501','20260601') 
-- and pos_store_id = 'C78781F89C0000009000000000140002'
-- group by ds

