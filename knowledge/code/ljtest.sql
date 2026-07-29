
with begin_inventory as (
--15天前8点的期初库存

    select shop_id as pos_store_id,material_code,available_stock as begin_inventory
    from (
        select shop_id,material_code,
            round((surplus_available_stock - nvl(seal_order_lock_inventory, 0) -nvl(refund_lock_inventory, 0)),3) as available_stock,
            row_number() over(partition by shop_id,material_code order by create_time desc) rn
        from udi.ods_chain_scm_material_change_record_df
        where ds = max_pt('udi.ods_chain_scm_material_change_record_df')
            and create_time< TO_DATE(concat(${today-15},'08'), 'yyyymmddhh')
    )
    where rn = 1
),
end_inventory as (
--昨天8点的期末库存
    select shop_id as pos_store_id,material_code,available_stock as end_inventory
    from (
        select shop_id,material_code,
            round((surplus_available_stock - nvl(seal_order_lock_inventory, 0) -nvl(refund_lock_inventory, 0)),3) as available_stock,
            row_number() over(partition by shop_id,material_code order by create_time desc) rn
        from udi.ods_chain_scm_material_change_record_df
        where ds = max_pt('udi.ods_chain_scm_material_change_record_df')
            and create_time< TO_DATE(concat(${today-1},'08'), 'yyyymmddhh')
    )
    where rn = 1
),
bom_view as (
    select a.pos_store_id,a.dish_unicode,a.material_code,a.stock_usage,a.use_rate,b.unit_molecule,b.unit_denominator
    from (
        select pos_store_id,dish_unicode,material_code,stock_unit_code,min(stock_usage) stock_usage,min(loss_rate) use_rate
        from argo_2.dwd_jxc_bom_base_data_df
        where ds = max_pt('argo_2.dwd_jxc_bom_base_data_df')
        group by pos_store_id,dish_unicode,material_code,stock_unit_code
    ) a
    left join (
        select material_code,material_unit_code,unit_molecule,unit_denominator
        from argo_2.dwd_jxc_scm_material_unit_base_df
        where ds = max_pt('argo_2.dwd_jxc_scm_material_unit_base_df')
    ) b
    on a.material_code = b.material_code
        and a.stock_unit_code = b.material_unit_code
),
material_change_base AS (
    SELECT a.shop_id,
       a.material_code,
        a.material_unit,
        a.material_unit_code,
        change_type,
        a.dish_info,
        NVL(SUBSTRING_INDEX(SUBSTRING_INDEX(a.dish_info, '-(', -1),',', 1),'xxxx') dish_code,
        REGEXP_EXTRACT(a.dish_info,'.*?\\((\\d+),(\\d+)\\).*',2) AS dish_unicode,
        a.dish_num,
        change_time,
        IF(a.dish_info NOT LIKE '%口味%',IF(NVL(CAST (a.dish_num / NVL(use_rate,1) * NVL(stock_usage,0) * IF(NVL(unit_denominator,0)=0,0,NVL(unit_molecule,0)/unit_denominator)AS FLOAT),0)<=0 
        ,ABS(change_amount)
        ,CAST (a.dish_num / NVL(use_rate,1) * NVL(stock_usage,0) * IF(NVL(unit_denominator,0)=0,0,NVL(unit_molecule,0)/unit_denominator)AS FLOAT))
        ,ABS(change_amount)
        ) AS change_amount
        ,a.dish_num / NVL(use_rate,1) * NVL(stock_usage,0) * IF(NVL(unit_denominator,0)=0,0,NVL(unit_molecule,0)/unit_denominator) AS xkj
        ,NVL(unit_molecule,0) AS "分子"
        ,unit_denominator AS "分母"
        ,NVL(use_rate,1) AS "损耗"
        ,NVL(stock_usage,0) AS "扣减"
        ,change_amount AS original_change_amount
        ,new_amount    
    FROM udi.ods_chain_scm_material_change_record_df AS a
    LEFT JOIN bom_view
    ON a.shop_id = bom_view.pos_store_id
    AND a.material_code = bom_view.material_code
    AND REGEXP_EXTRACT(a.dish_info,'.*?\\((\\d+),(\\d+)\\).*',2) = bom_view.dish_unicode
    WHERE a.ds = MAX_PT("udi.ods_chain_scm_material_change_record_df")
        AND a.change_time >= TO_DATE('${today-15}', 'yyyymmdd')
        AND NOT EXISTS (
            SELECT 1
            FROM (
                SELECT pos_store_id,
                    dish_code,
                    SUM(IF(is_sale = 'Y' AND is_delete = 'N', 1, 0)) AS dish_status
                FROM cmdm.dim_itm_dish
                WHERE ds = MAX_PT("cmdm.dim_itm_dish")
                GROUP BY pos_store_id, dish_code
                union 
                select shop_id as pos_store_id,dish_code,
                    sum(if(eff_status=1 and state=1,1,0)) as dish_status
                from argo_2.ads_yc_store_dish_df
                where ds = max_pt('argo_2.ads_yc_store_dish_df')
                group by shop_id,dish_code
            ) d
            WHERE dish_status = 0
                AND a.shop_id = d.pos_store_id
                AND NVL(SUBSTRING_INDEX(SUBSTRING_INDEX(a.dish_info, '-(', -1),',',1),'xxxx') = d.dish_code
        )
),
inventory_change as (
--每天的库存变化
    SELECT a.shop_id,
        a.material_code,
        change_type,
        a.dish_code,
        a.dish_unicode,
        IF(CAST(SUBSTR(change_time, 12, 2) AS BIGINT) >= 8,
            TO_CHAR(change_time, 'yyyymmdd'),
            TO_CHAR(DATEADD(change_time, -1, 'dd'), 'yyyymmdd')
        ) AS busi_date,
        ROUND(SUM(NVL(change_amount, 0)), 2) AS change_amount,
        ROUND(SUM(NVL(original_change_amount, 0)), 2) as original_change_amount,
        ROUND(SUM(NVL(new_amount, 0)), 2) AS new_amount         
    FROM material_change_base a
    INNER JOIN argo_2.ads_algo_gyl_base_organization_day_df b
    ON b.pos_store_id = a.shop_id
    where b.ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
    GROUP BY a.shop_id,
        a.material_code,
        change_type,
        a.dish_code,
        a.dish_unicode,
        IF(CAST(SUBSTR(change_time, 12, 2) AS BIGINT) >= 8,
            TO_CHAR(change_time, 'yyyymmdd'),
            TO_CHAR(DATEADD(change_time, -1, 'dd'), 'yyyymmdd'))
),
all_sale as (
--历史14天总销售量
    select shop_id,material_code,sum(change_amount) as sale_num
    from inventory_change
    where busi_date >= '${today-15}' and busi_date < '${today-1}' and change_type = 'REDUCE_SALE'
    group by shop_id,material_code
),
all_order as (
--历史14天总订货量
    select shop_id,material_code,sum(original_change_amount) as order_num
    from inventory_change
    where busi_date >= '${today-15}' and busi_date < '${today-1}' and change_type = 'ADD_ORDER_GOODS'
    group by shop_id,material_code
),
all_other_out as (
    select shop_id,material_code,sum(original_change_amount) as other_out_num
    from inventory_change
    where busi_date >= '${today-15}' and busi_date < '${today-1}' 
        and change_type in ('REDUCE_ALLOCATE','REDUCE_GOODS_REFUND','RETURN_OCCUPIED','REDUCE_ALLOCATE_CHARGE_AGAINST','SCM_BORROW_REPAY_ORDER_0_LOSS','SCM_BORROW_REPAY_ORDER_1_LOSS','SCM_SHUHAI_TRANSFER_GOODS_AGAINST_IN','SCM_SHUHAI_TRANSFER_GOODS_OUT','SCM_SHUHAI_TRANSFER_AGAINST_OUT','SCM_SHUHAI_TRANSFER_OUT')
    group by shop_id,material_code
),
all_other_in as (
    select shop_id,material_code,sum(original_change_amount) as other_order_num
    from inventory_change
    where busi_date >= '${today-15}' and busi_date < '${today-1}' 
        and change_type in ('ADD_ALLOCATE','ADD_ORDER_GOODS_CHARGE_AGAINST','ADD_ALLOCATE_CHARGE_AGAINST','ADD_ORDER_GOODS_COMPENSATE','SCM_BORROW_REPAY_ORDER_0_PROFIT','SCM_BORROW_REPAY_ORDER_1_PROFIT','RETURN_RELEASE','SCM_SHUHAI_TRANSFER_GOODS_IN','SCM_SHUHAI_TRANSFER_GOODS_AGAINST_OUT','SCM_SHUHAI_TRANSFER_AGAINST_IN','SCM_SHUHAI_TRANSFER_IN')
    group by shop_id,material_code
),
real_sale as (
    select t.pos_store_id,t.store_name,t.material_code,t.material_name,a.begin_inventory,b.end_inventory,c.order_num,d.other_order_num,e.other_out_num,
        if(nvl(begin_inventory,0) < 0,0,nvl(begin_inventory,0))+if(nvl(order_num,0)<0,0,nvl(order_num,0))+nvl(other_order_num,0)-nvl(end_inventory,0)-nvl(other_out_num,0) as sale_num
    from (
        select pos_store_id,store_name,material_code,material_name
        from argo_2.dwd_jxc_store_material_base_df a
        where ds = max_pt('argo_2.dwd_jxc_store_material_base_df')
        and not exists(
            SELECT 1
            FROM argo_2.dwd_small_start_inventory_df AS t
            WHERE t.ds = '${today}'
            AND a.pos_store_id = t.shop_id
            AND a.material_code = t.material_code
        )
    ) t
    left join begin_inventory a
    on t.pos_store_id = a.pos_store_id
    and t.material_code = a.material_code
    left join end_inventory b
    on a.pos_store_id = b.pos_store_id
    and a.material_code = b.material_code
    left join all_order c
    on a.pos_store_id = c.shop_id
    and a.material_code = c.material_code
    left join  all_other_in d
    on a.pos_store_id = d.shop_id
    and a.material_code = d.material_code
    left join all_other_out e
    on a.pos_store_id = e.shop_id
    and a.material_code = e.material_code
),
sale_proportion as (
    select a.pos_store_id,a.store_name,a.material_code,a.material_name,a.sale_num/b.sale_num as sale_proportion
    from real_sale a
    left join all_sale b
    on a.pos_store_id = b.shop_id
    and a.material_code = b.material_code
),
ck_sale as (
    select shopid,material_code,
        GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.hood.calc_date_sale_log.calc_date_1_sale') calc_date_1_sale,
        GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.hood.calc_date_sale_log.calc_date_2_sale') calc_date_2_sale,
        GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.hood.calc_date_sale_log.calc_date_3_sale') calc_date_3_sale,
        GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.hood.calc_date_sale_log.calc_date_4_sale') calc_date_4_sale,
        GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.hood.calc_date_sale_log.calc_date_5_sale') calc_date_5_sale,
        GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.hood.calc_date_sale_log.calc_date_6_sale') calc_date_6_sale,
        GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.hood.calc_date_sale_log.calc_date_7_sale') calc_date_7_sale
    from argo_2.ads_material_recommend_num_di
    where ds = 'result'
),
check as (
    --昨日核查表里的低峰参考销量，高峰参考销量，还有个最近订货日距开货日天数，最近开货日交货数量，再拉一个近半个月的订货总量
    select shop_id,material_code,sell_num_low,sell_num_hight,recent_open_days,recent_ship_num
    from argo_2.dwd_algo_material_recommend_check_df
    where ds = '2026041411'
)
-- ck_order as (
    insert overwrite table argo_2_dev.lj_test_future_order partition(ds = '20260415')
    select b.pos_store_id,b.store_name,b.material_code,b.material_name,sale_proportion,
        calc_date_1_sale * nvl(b.sale_proportion,1) as calc_date_1_sale,
        calc_date_2_sale * nvl(b.sale_proportion,1) as calc_date_2_sale,
        calc_date_3_sale * nvl(b.sale_proportion,1) as calc_date_3_sale,
        calc_date_4_sale * nvl(b.sale_proportion,1) as calc_date_4_sale,
        calc_date_5_sale * nvl(b.sale_proportion,1) as calc_date_5_sale,
        calc_date_6_sale * nvl(b.sale_proportion,1) as calc_date_6_sale,
        calc_date_7_sale * nvl(b.sale_proportion,1) as calc_date_7_sale,
        calc_date_1_sale,calc_date_2_sale,calc_date_3_sale,calc_date_4_sale,calc_date_5_sale,calc_date_6_sale,calc_date_7_sale,
        t_one_refer_order,t1_one_refer_order,
            t2_one_refer_order,t3_one_refer_order,t4_one_refer_order,t5_one_refer_order,t6_one_refer_order,
        sell_num_low,sell_num_hight,recent_open_days,recent_ship_num,e.order_num
    from sale_proportion b
    left join ck_sale a
    on a.shopid = b.pos_store_id
    and a.material_code = b.material_code
    left join (
        select pos_store_id,material_code,t_one_refer_order,t1_one_refer_order,
            t2_one_refer_order,t3_one_refer_order,t4_one_refer_order,t5_one_refer_order,t6_one_refer_order
        from argo_2.ads_algo_future_refer_order_df
        where ds = '2026041414'
    ) c
    on b.pos_store_id = c.pos_store_id
    and b.material_code = c.material_code

    left join check d
    on b.pos_store_id = d.shop_id
    and b.material_code = d.material_code
    left join all_order e
    on b.pos_store_id = e.shop_id
    and b.material_code = e.material_code
)

-- create table argo_2_dev.lj_test_future_order(
--     pos_store_id string ,
--     store_name string,
--     material_code string,
--     material_name string,
--     sale_proportion string,
--     calc_date_1_sale string,
--     calc_date_2_sale string,
--     calc_date_3_sale string,
--     calc_date_4_sale string,
--     calc_date_5_sale string,
--     calc_date_6_sale string,
--     calc_date_7_sale string,
--     y_calc_date_1_sale string,
--     y_calc_date_2_sale string,
--     y_calc_date_3_sale string,
--     y_calc_date_4_sale string,
--     y_calc_date_5_sale string,
--     y_calc_date_6_sale string,
--     y_calc_date_7_sale string,
--     t_one_refer_order string,
--     t1_one_refer_order STRING ,
--     t2_one_refer_order STRING ,
--     t3_one_refer_order STRING,
--     t4_one_refer_order STRING,
--     t5_one_refer_order STRING,
--     t6_one_refer_order STRING,
--     sell_num_low STRING,
--     sell_num_hight STRING,
--     recent_open_days STRING,
--     recent_ship_num STRING,
--     order_num STRING
-- ) PARTITIONED BY (ds STRING);

select *
from argo_2_dev.lj_test_future_order
where ds =max_pt('argo_2_dev.lj_test_future_order')
limit 1000