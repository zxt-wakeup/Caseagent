--@exclude_input=argo_2.dwd_algo_strategy_final_date_df
--@exclude_input=argo_2.dwd_stock_goods_inventory_snapshot_di
--@exclude_input=alg_prd.ads_forecast_table_holiday_di
--@exclude_input=argo_2.ads_alg_ieos_marketing_calendar_df
--@exclude_input=udi.src_chain_scm_inventory_count_details_time11_df
--@exclude_input=argo_2.dwd_jxc_scm_material_unit_base_df
--@exclude_input=argo_2.src_jxc_scm_unit_df
--@exclude_input=udi.src_scm_material_unit_conversion_df
--@exclude_input=argo_2.src_jxc_scm_open_goods_shop_material_df
--@exclude_input=argo_2.src_jxc_scm_open_goods_shop_category_df
--@exclude_input=argo_2.src_jxc_scm_material_category_rel_df
--odps sql 
--********************************************************************--
--create time:2025-10-22 14:11:29
--********************************************************************--

-- create table if not EXISTS argo_2.dwd_algo_theory_stock_df(
--     pos_store_id STRING COMMENT '门店ID',
--     shop_name STRING COMMENT '门店名称',
--     material_code STRING COMMENT '物料编码',
--     material_name STRING COMMENT '物料名称',
--     inventory_date STRING COMMENT '盘点日期',
--     set_low_goods_arrived DOUBLE COMMENT '物料集低峰到货',
--     set_tall_goods_arrived DOUBLE COMMENT '物料集高峰到货',
--     one_low_goods_arrived DOUBLE COMMENT '单物料低峰到货',
--     one_tall_goods_arrived DOUBLE COMMENT '单物料高峰到货',
--     avg_low_dailysales DOUBLE COMMENT '低峰销量',
--     avg_hight_dailysales DOUBLE COMMENT '高峰销量',
--     total_real_order DOUBLE COMMENT '盘点日到开货日之间到货量之和',
--     change_amount DECIMAL(38,18) COMMENT '盘差',
--     available_stock DECIMAL(38,18) COMMENT '盘点日剩余可用库存',
--     real_stock DOUBLE COMMENT '计算日实时库存',
--     final_date STRING COMMENT '实际可用日期',
--     opendate_inventory_num DOUBLE COMMENT '计算日理论库存',
--     finaldate_inventory_num DOUBLE COMMENT '实际可用日理论库存',
--     ro_opendate_inventory_num DOUBLE COMMENT '考虑高峰系数的计算日理论库存',
--     ro_finaldate_inventory_num DOUBLE COMMENT '考虑高峰系数的实际可用日理论库存',
--     calculation_type STRING COMMENT '计算类型:0:盘点日库存作为期初计算;1:结果为负数，取倒数第二次的到货为对应日期初',
--     today STRING COMMENT '计算日'
-- )
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='开货日_实际可用日理论库存');


-- table1 运营配置的智能开货店物料+智能开货店分类*物料分类
with store AS (
    SELECT 
        store_code,store_name,pos_store_id,sap_store_id,customer_code,city_name,store_old_code
    FROM argo_2.ads_algo_gyl_base_organization_day_df
    where ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
),
table1 as (
    SELECT  x.pos_store_id
        ,max(store.store_name) as shop_name
        ,x.material_code
        ,z.material_name
        ,IF(category_id IS NULL,9999,category_id) AS category_id
        ,x.category_name
        ,x.parent_category_id
        ,x.parent_category_name
        ,z.material_base_unit_code
        ,max(w.unit_name) AS material_base_unit_name
        ,stock_days
        ,work_time
FROM    (
            SELECT  a.shop_id AS pos_store_id
                    ,a.shop_name
                    ,a.material_code
                    ,b.category_id
                    ,b.category_name
                    ,b.parent_category_id
                    ,b.parent_category_name
                    ,a.stock_days
                    ,a.work_time
            FROM    (
                        SELECT  pos_store_id shop_id
                                ,store_name as shop_name
                                ,material_code
                                ,stock_days
                                ,work_time
                        FROM    argo_2.dwd_jxc_store_material_base_df
                        WHERE   ds = MAX_PT('argo_2.dwd_jxc_store_material_base_df')
                    ) AS a
            LEFT JOIN   (
                            SELECT  material_code
                                    ,category_id
                                    ,category_name
                                    ,parent_category_id
                                    ,parent_category_name
                                    ,creator
                                    ,create_time
                                    ,last_modifier
                                    ,last_modify_time
                                    ,ds
                            FROM    argo_2.src_jxc_scm_material_category_rel_df
                            WHERE   ds = MAX_PT('argo_2.src_jxc_scm_material_category_rel_df')
                        ) AS b
            ON      a.material_code = b.material_code
            UNION
            SELECT  c.shop_id
                    ,c.shop_name
                    ,d.material_code
                    ,c.category_id
                    ,d.category_name
                    ,d.parent_category_id
                    ,d.parent_category_name
                    ,c.stock_days
                    ,c.work_time
            from ( 
            select shop_id,shop_name,category_id,stock_days,work_time,deleted,type
            FROM  argo_2.src_jxc_scm_open_goods_shop_category_df
            where --ds = '${today}10'
            ds = MAX_PT('argo_2.src_jxc_scm_open_goods_shop_category_df')
            ) as c
            INNER JOIN 
            (
                select material_code,category_id,category_name,parent_category_id,parent_category_name  
            from argo_2.src_jxc_scm_material_category_rel_df 
            where --ds = '${today}08'
            ds = MAX_PT('argo_2.src_jxc_scm_material_category_rel_df')
            ) as d
            ON      c.category_id = d.category_id
            WHERE   c.deleted = 0
            AND     c.type = 0
            AND     NOT 
                exists(
                        SELECT  1
                        FROM    argo_2.src_jxc_scm_open_goods_shop_material_df m
                        WHERE   --ds = '${today}10'
                        ds=MAX_PT('argo_2.src_jxc_scm_open_goods_shop_material_df')
                        and     c.shop_id = m.shop_id
                        AND     d.material_code = m.material_code
                        AND     m.deleted = 0
                    ) 
        ) X
left join store
on x.pos_store_id = store.pos_store_id
LEFT JOIN 
(
    select * from udi.src_scm_material_unit_conversion_df 
 where ds='${today-1}'
 --ds = MAX_PT('udi.src_scm_material_unit_conversion_df')
 ) as z 
-- seal_stock.scm_material_unit_conversion Z
ON      x.material_code = z.material_code
LEFT JOIN 
(
    select * from argo_2.src_jxc_scm_unit_df
where ds = MAX_PT('argo_2.src_jxc_scm_unit_df')
) as w
-- seal_stock.scm_unit w
ON      z.material_base_unit_code = w.unit_code
WHERE   
NOT EXISTS(
            SELECT  1
            FROM    argo_2.src_jxc_scm_open_goods_shop_material_df Y
            where   -- ds='${today}10'
            ds=MAX_PT('argo_2.src_jxc_scm_open_goods_shop_material_df')
            and     x.pos_store_id = y.shop_id
            AND     x.material_code = y.material_code
            AND     y.black_list_status = 1
            AND     y.deleted = 0
        ) 
GROUP BY x.pos_store_id
         --,x.shop_name
         ,x.material_code
         ,z.material_name
         ,category_id
         ,x.category_name
         ,x.parent_category_id
         ,x.parent_category_name
         ,z.material_base_unit_code
         --,w.unit_name
         ,stock_days
         ,work_time
),

company as(
    select a.sap_store_id,b.pos_store_id,b.store_code,b.customer_code,leading_time
    from (
        SELECT sap_code AS sap_store_id,nvl(arrival_period,0) as leading_time 
        FROM udi.src_gyl_t_base_organization_df 
        where ds=MAX_PT('udi.src_gyl_t_base_organization_df')
    ) a
    left join store b
    on a.sap_store_id = b.sap_store_id
),

kc_change as (
    select shop_id,material_code,busi_date,sum(change_amount) change_amount
    from argo_2.dws_chain_scm_material_record_df
    where ds = '${bizdate}'
    AND change_type IN ('REDUCE_ALLOCATE','ADD_ALLOCATE','ADD_ORDER_GOODS','REDUCE_GOODS_REFUND','REDUCE_SHOP_ABANDON_OUT','REDUCE_INGREDIENTS_ABANDON','RETURN_OCCUPIED','ADD_ORDER_GOODS_CHARGE_AGAINST',
        'REDUCE_ALLOCATE_CHARGE_AGAINST','ADD_ALLOCATE_CHARGE_AGAINST','ADD_ORDER_GOODS_COMPENSATE','SCM_COLLECT_TYPE_NEW_01','SCM_COLLECT_TYPE_NEW_02','SCM_COLLECT_TYPE_NEW_03','SCM_COLLECT_TYPE_NEW_04',
        'SCM_COLLECT_TYPE_NEW_05','SCM_COLLECT_TYPE_08_CHARGE_AGAINST','SCM_COLLECT_TYPE_09_CHARGE_AGAINST','SCM_COLLECT_TYPE_10_CHARGE_AGAINST','SCM_COLLECT_TYPE_11_CHARGE_AGAINST',
        'SCM_COLLECT_TYPE_12_CHARGE_AGAINST','SCM_BORROW_REPAY_ORDER_0_LOSS','SCM_BORROW_REPAY_ORDER_0_PROFIT','SCM_BORROW_REPAY_ORDER_1_LOSS','SCM_BORROW_REPAY_ORDER_1_PROFIT','RETURN_RELEASE',
        'SCM_COLLECT_TYPE_NEW_06','SCM_COLLECT_TYPE_NEW_07','SCM_COLLECT_TYPE_NEW_08','SCM_COLLECT_TYPE_14_CHARGE_AGAINST','SCM_COLLECT_TYPE_15_CHARGE_AGAINST','SCM_SHUHAI_TRANSFER_IN',
        'SCM_SHUHAI_TRANSFER_AGAINST_IN','SCM_SHUHAI_TRANSFER_GOODS_IN','SCM_SHUHAI_TRANSFER_GOODS_AGAINST_IN','SCM_SHUHAI_TRANSFER_OUT','SCM_SHUHAI_TRANSFER_AGAINST_OUT','SCM_SHUHAI_TRANSFER_GOODS_OUT',
        'SCM_SHUHAI_TRANSFER_GOODS_AGAINST_OUT','WRITE_OFF_ABANDONED')
    and is_type IN ('1','3')
    and busi_date > TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-40,'dd'),'yyyymmdd')
    group by shop_id,material_code,busi_date
),

--取内销订单表开货时间在最近一个月的店物料、开货数数据,数据关联单位表转基本单位
order_item AS (
    select order_code,t1.customer_code,create_time,unit_no,sap_product_code,total_real_ship_num_sum,
        DATEADD(delivery_date,leading_time,'day') as delivery_date
    from (
        SELECT 
            t.order_code,
            t.customer_code,
            t.delivery_date,
            t.create_time,
            t.unit_no,
            t.sap_product_code,
            SUM(t.total_real_ship_num) AS total_real_ship_num_sum
        FROM (
            SELECT 
                b.order_code,
                b.customer_code,
                b.delivery_date,
                b.create_time,
                a.unit_no,
                a.sap_product_code,
                a.real_ship_num AS total_real_ship_num
            FROM (
                SELECT 
                    order_code,
                    sap_product_code,
                    sum(NVL(real_ship_num, order_num)) AS real_ship_num, 
                    unit_no
                FROM 
                    udi.ods_supc_gyl_t_hi_order_item_hh_df
                WHERE 
                    ds = ${today}
                    AND hh = ${hour}
                    and item_status <> 'cancel'
                GROUP BY 
                    order_code,
                    sap_product_code,
                    unit_no
            ) a
            INNER JOIN (
                SELECT 
                    order_code,
                    customer_code,
                    delivery_date,
                    create_time
                FROM 
                    udi.ods_supc_gyl_t_hi_order_hh_df
                WHERE 
                    ds = ${today}
                    AND hh = ${hour}
                    and order_status <> 'cancel'
                    and create_time <= delivery_date
            ) b
            ON 
                a.order_code = b.order_code
            WHERE 
                REPLACE(SUBSTR(b.create_time, 1, 10), '-', '') > 
                TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-40,'dd'),'yyyymmdd')
        ) t
        GROUP BY 
            t.order_code,
            t.customer_code,
            t.delivery_date,
            t.create_time,
            t.unit_no,
            t.sap_product_code
    ) t1
    left join company t2
    on t1.customer_code = t2.customer_code
        
),
unit_data AS (
    SELECT  DISTINCT material_code -- 物料编码
            ,material_name -- 物料名称
            ,material_base_unit_code -- 物料基本单位
            ,material_base_unit_name AS unit_name -- 物料基本单位名称
            ,material_unit_code -- 物料开货单位编码
            ,unit_denominator -- 开货单位转基本单位分母
            ,unit_molecule -- 开货单位转基本单位分子
    FROM    argo_2.dwd_jxc_scm_material_unit_base_df 
    WHERE   ds = MAX_PT('argo_2.dwd_jxc_scm_material_unit_base_df')
),
real_order1 as(  -- 做单位处理
    SELECT  
            t1.order_code
            ,t1.customer_code
            ,REPLACE(SUBSTR(t1.delivery_date, 1, 10), '-', '') as delivery_date
            ,REPLACE(SUBSTR(t1.create_time, 1, 10), '-', '') as create_time
            ,t1.unit_no
            ,t2.unit_name
            ,t1.sap_product_code as material_code
            --,t1.total_real_ship_num_sum
            ,cast(nvl(t2.unit_molecule/t2.unit_denominator,0)AS DOUBLE) as standard_quantity --转基本单位的理论规格
            ,cast(nvl(t1.total_real_ship_num_sum*t2.unit_molecule/t2.unit_denominator,0)AS DOUBLE) as real_order
            ,t3.store_code
            ,t3.pos_store_id
    FROM    
    order_item t1  -- 明细表
    left join unit_data t2
    on t1.sap_product_code=t2.material_code
    and t1.unit_no = t2.material_unit_code
    left join store t3
    on t1.customer_code = t3.customer_code
    where t1.total_real_ship_num_sum>0
),
real_order as (
    SELECT 
        store_code,
        pos_store_id,
        material_code,
        delivery_date,
        SUM(real_order) AS real_order
    FROM 
        real_order1
    GROUP BY 
        store_code,
        pos_store_id,
        material_code,
        delivery_date
),
---读取大盘盘点表，取最近一次的盘点日的盘点库存+当日盘差作为开始计算日的期初库存
inventory_count AS (
    SELECT 
        a.shop_code,
        a.shop_id,
        a.shop_name,
        a.material_code,
        a.material_name,
        a.create_time,      --物料提交的盘点时间
        a.change_amount,    --盘差
        a.inventory_date    --最近盘点时间
        ,a.sorting_inventory
        ,a.available_stock --盘点前剩余可用库存
        ,a.material_unit
        ,b.customer_code
        ,b.store_code
    FROM (
        select *
        from udi.src_chain_scm_inventory_count_details_time11_df 
        WHERE ds = MAX_PT('udi.src_chain_scm_inventory_count_details_time11_df')
        and REPLACE(SUBSTR(inventory_date, 1, 10), '-', '') <'${today}'
    ) a
    left JOIN store b
    ON a.shop_id = b.pos_store_id   
),
ranked_inventory_count AS (
    SELECT 
        shop_code,
        shop_id,
        shop_name,
        material_code,
        material_name,
        create_time,
        change_amount,
        inventory_date,
        sorting_inventory,
        available_stock,
        material_unit,
        customer_code,
        ROW_NUMBER() OVER (PARTITION BY shop_id, material_code ORDER BY inventory_date DESC) AS rn
    FROM 
        inventory_count
),
-- 筛选出每个分组内 rn 为 1 的记录，即 inventory_date 最大的记录
result_inventory_count as (
    SELECT 
        a.shop_code,
        a.shop_id,
        a.shop_name,
        a.material_code,
        a.material_name,
        a.create_time,
        a.change_amount,
        a.material_unit,
        a.inventory_date,
        a.sorting_inventory,
        a.available_stock,
        a.customer_code
    FROM ranked_inventory_count a
    WHERE a.rn = 1
),
count_is_normal as (
    select pos_store_id,material_code,is_normal 
    from argo_2.dwd_algo_inventory_count_isnormal_df          --后期换表
    where ds='${todayhh}'
),
--取最近一次的盘点日的盘点库存+当日盘差作为开始计算日的期初库存
begin_inventory as (
    select    
        a.shop_id,
        a.shop_name,
        a.material_code,
        a.material_name,
        a.create_time,
        a.change_amount,
        a.material_unit,
        REPLACE(SUBSTR(a.inventory_date, 1, 10), '-', '') as inventory_date,
        a.sorting_inventory,
        a.available_stock,
        a.customer_code,
        nvl(a.available_stock, 0) + nvl(a.change_amount, 0) AS begin_inventory,
        b.is_normal
    from result_inventory_count a
    left join count_is_normal b 
    on a.shop_id = b.pos_store_id
    and a.material_code = b.material_code
    GROUP BY 
        a.shop_id,
        a.shop_name,
        a.material_code,
        a.material_name,
        a.create_time,
        a.change_amount,
        a.material_unit,
        a.inventory_date,
        a.sorting_inventory,
        a.available_stock,
        a.customer_code,
        nvl(a.available_stock, 0) + nvl(a.change_amount, 0),
        b.is_normal
),
-- 最近一个月有开货的店物料
record_past_month as (
    select t1.pos_store_id
            ,t1.shop_name
            ,t1.material_code
            ,t1.material_name
    from table1 t1 
    where EXISTS (
        select 1
        from kc_change r
        where t1.pos_store_id = r.shop_id
        and t1.material_code = r.material_code
    )
    GROUP BY t1.pos_store_id
            ,t1.shop_name
            ,t1.material_code
            ,t1.material_name
),
open_num as (
    SELECT 
        shop_id,material_code,
        set_low_goods_arrived, --物料集低峰日均开货
        set_tall_goods_arrived, --物料集高峰日均开货
        one_low_goods_arrived, --单物料低峰到货
        one_tall_goods_arrived --单物料高峰到货
    FROM argo_2.dws_chain_scm_material_wlj_dwl_df
    WHERE ds='${today-1}'
),
today_stock as (
    select pos_store_id,material_code,final_date
    from argo_2.ads_algo_strategy_final_date_df
    where ds='${todayhh}'
),
base_data1 as (
    select a.pos_store_id,
        a.shop_name,
        a.material_code,
        a.material_name,
        b.set_low_goods_arrived,
        b.set_tall_goods_arrived,
        b.one_low_goods_arrived, --单物料低峰到货
        b.one_tall_goods_arrived,
        c.inventory_date,       -- 最近一次盘点日期
        c.change_amount,
        c.available_stock,
        CASE 
            WHEN c.begin_inventory > 0 THEN c.begin_inventory
            ELSE 0
        END AS begin_inventory,
        case 
            when d.is_normal = '收货异常' then '收货异常'
            else '正常' --最近一次盘点是否正常
        END  as is_normal,
        e.final_date
    from record_past_month a
    left join open_num b
    on a.pos_store_id = b.shop_id
    and a.material_code = b.material_code
    left join begin_inventory c
    on a.pos_store_id = c.shop_id
    and a.material_code = c.material_code
    left join count_is_normal d
    on a.pos_store_id = d.pos_store_id
    and a.material_code = d.material_code
    left join today_stock e
    on a.pos_store_id = e.pos_store_id
    and a.material_code = e.material_code
),
base_data as (
    select t1.pos_store_id,
            shop_name,
            t1.material_code,
            material_name,
            set_low_goods_arrived,
            set_tall_goods_arrived,
            one_low_goods_arrived, --单物料低峰到货
            one_tall_goods_arrived,
            inventory_date,
            change_amount,
            available_stock,
            if(t1.is_normal = '收货异常',GREATEST(t1.begin_inventory, 0) - COALESCE(t2.real_order, 0),GREATEST(t1.begin_inventory, 0)) as begin_inventory,
            is_normal,
            final_date
    from base_data1 t1
    left join real_order t2
    on t1.pos_store_id = t2.pos_store_id
    and t1.material_code = t2.material_code
    and t1.inventory_date = t2.delivery_date
    where set_low_goods_arrived is not null 
    and set_low_goods_arrived <> 0
    and inventory_date is not null
),
--营销日历
peak_dates as (
    select 
        REPLACE(SUBSTR(use_date, 1, 10), '-', '') as use_date
        ,date_attribute 
    from argo_2.ads_alg_ieos_marketing_calendar_df
    where ds=MAX_PT('argo_2.ads_alg_ieos_marketing_calendar_df')
),
high_coefficient as (
     SELECT a.data_time
          ,COALESCE(t2.store_code,t3.store_code) as store_code
          ,COALESCE(t2.store_name,t3.store_name) as store_name
          ,COALESCE(t2.pos_store_id,t3.pos_store_id) as pos_store_id
          --,a.is_calendar_type_name
          --,a.is_calendar_type
          ,a.is_calendar_period
          ,a.is_calendar_day
          ,a.gf_ro
          ,a.df_ro
            ,CASE 
                WHEN a.df_ro = 0 or a.df_ro is null then 1
                WHEN a.is_calendar_period = '节后' and (a.df_ro <> 0 or a.df_ro is not null) then df_ro
                else a.gf_ro
            end as x_ro
          --,CASE WHEN a.is_calendar_period = '节后' THEN a.df_ro ELSE a.gf_ro END AS xs
          ,a.forecast_qty
          ,a.gf_real_qty
          ,a.df_real_qty
    FROM (
        select *
        from alg_prd.ads_forecast_table_holiday_di 
        WHERE ds >= TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-30,'dd'),'yyyymmdd')
            AND ds = data_time
            AND is_holiday_all = 1
    ) AS a
    LEFT JOIN store t2
    on a.store_code = t2.store_code
    left join store t3
    on a.store_code = t3.store_old_code
    
),
range_calc as (
    select pos_store_id,
        shop_name,
        material_code,
        material_name,
        set_low_goods_arrived,
        set_tall_goods_arrived,
        one_low_goods_arrived, --单物料低峰到货
        one_tall_goods_arrived,
        inventory_date,
        begin_inventory,
        replace(SUBSTR(exploded_date,1,10),'-','') as open_date_list
    from base_data 
    LATERAL VIEW explode(
        sequence(
            to_date(inventory_date, 'yyyymmdd'),
            to_date('${today-1}', 'yyyymmdd'),
            interval 1 day
        )
    ) exploded_table AS exploded_date
),
range_final as (
    select pos_store_id,
        shop_name,
        material_code,
        material_name,
        set_low_goods_arrived,
        set_tall_goods_arrived,
        one_low_goods_arrived, --单物料低峰到货
        one_tall_goods_arrived,
        inventory_date,
        begin_inventory,
        final_date,
        replace(SUBSTR(exploded_date,1,10),'-','') as final_date_list
    from base_data 
    LATERAL VIEW explode(
        sequence(
            to_date(inventory_date, 'yyyymmdd'),
            DATEADD(TO_DATE(final_date,'yyyymmdd'),-1,'dd'),
            interval 1 day
        )
    ) exploded_table AS exploded_date
)
,calc_base as (
    select a.pos_store_id,a.shop_name,a.material_code,material_name,inventory_date,begin_inventory,open_date_list,set_low_goods_arrived,set_tall_goods_arrived,
        COALESCE(b.change_amount,0) as change_amount,
        c.date_attribute,
        d.x_ro,
            COALESCE(
                CASE c.date_attribute
                    WHEN 1 THEN  -set_tall_goods_arrived
                    WHEN 2 THEN  -set_low_goods_arrived
                    ELSE 0
                END,
                0
            ) AS daily_value,
            COALESCE(
                CASE date_attribute
                    WHEN 1 THEN 
                        CASE WHEN x_ro IS NOT NULL THEN -set_tall_goods_arrived * x_ro ELSE -set_tall_goods_arrived END
                    WHEN 2 THEN 
                        CASE WHEN x_ro IS NOT NULL THEN -set_low_goods_arrived * x_ro ELSE -set_low_goods_arrived END
                    ELSE 0
                END,
                0
            ) AS ro_daily_value
    from range_calc a
    left join kc_change b
    on a.pos_store_id = b.shop_id
    and a.material_code = b.material_code
    and a.open_date_list = b.busi_date
    left join peak_dates c
    on a.open_date_list = c.use_date
    left join high_coefficient d
    on a.pos_store_id = d.pos_store_id
    and a.open_date_list = d.data_time
)
,final_base as (
    select a.pos_store_id,a.shop_name,a.material_code,material_name,inventory_date,begin_inventory,final_date_list,set_low_goods_arrived,set_tall_goods_arrived,
        COALESCE(b.change_amount,0) as change_amount,final_date,
        c.date_attribute,
        d.x_ro,
            COALESCE(
                CASE c.date_attribute
                    WHEN 1 THEN  -set_tall_goods_arrived
                    WHEN 2 THEN  -set_low_goods_arrived
                    ELSE 0
                END,
                0
            ) AS daily_value,
            COALESCE(
                CASE date_attribute
                    WHEN 1 THEN 
                        CASE WHEN x_ro IS NOT NULL THEN -set_tall_goods_arrived * x_ro ELSE -set_tall_goods_arrived END
                    WHEN 2 THEN 
                        CASE WHEN x_ro IS NOT NULL THEN -set_low_goods_arrived * x_ro ELSE -set_low_goods_arrived END
                    ELSE 0
                END,
                0
            ) AS ro_daily_value
    from range_final a
    left join (
        select shop_id,material_code,busi_date,change_amount
        from kc_change
        where busi_date < '${today}'
        union all
        select pos_store_id as shop_id,material_code,delivery_date as busi_date,real_order as change_amount
        from real_order
        where delivery_date >= '${today}'
     ) b
    on a.pos_store_id = b.shop_id
    and a.material_code = b.material_code
    and a.final_date_list = b.busi_date
    left join peak_dates c
    on a.final_date_list = c.use_date
    left join high_coefficient d
    on a.pos_store_id = d.pos_store_id
    and a.final_date_list = d.data_time
)
,clac_inventory as (
    select pos_store_id,shop_name,material_code,material_name,inventory_date,begin_inventory,open_date_list,set_low_goods_arrived,set_tall_goods_arrived,change_amount,daily_value,ro_daily_value,
        raw_inventory,ro_raw_inventory,final_inventory,ro_final_inventory
    from (
        select pos_store_id,shop_name,material_code,material_name,inventory_date,begin_inventory,open_date_list,set_low_goods_arrived,set_tall_goods_arrived,change_amount,daily_value,ro_daily_value,
            raw_inventory,ro_raw_inventory,
            raw_inventory - LEAST(
                MIN(raw_inventory) OVER (
                    PARTITION BY pos_store_id, material_code
                    ORDER BY open_date_list
                    ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
                ),
                0
            ) AS final_inventory,
            ro_raw_inventory - LEAST(
                MIN(ro_raw_inventory) OVER (
                    PARTITION BY pos_store_id, material_code
                    ORDER BY open_date_list
                    ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
                ),
                0
            ) AS ro_final_inventory
        from (
            select 
                pos_store_id,shop_name,material_code,material_name,inventory_date,begin_inventory,open_date_list,set_low_goods_arrived,set_tall_goods_arrived,change_amount,daily_value,ro_daily_value,
                begin_inventory + SUM(change_amount + daily_value) OVER (
                    PARTITION BY pos_store_id, material_code
                    ORDER BY open_date_list
                    ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
                ) AS raw_inventory,
                begin_inventory+ SUM(change_amount + ro_daily_value) OVER (
                    PARTITION BY pos_store_id, material_code
                    ORDER BY open_date_list
                    ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
                ) AS ro_raw_inventory
            from calc_base 
        )
    )
    where open_date_list = '${today-1}'
)
,final_inventory as (
    select pos_store_id,shop_name,material_code,material_name,inventory_date,begin_inventory,final_date_list,set_low_goods_arrived,set_tall_goods_arrived,change_amount,daily_value,ro_daily_value,
        raw_inventory,ro_raw_inventory,final_inventory,ro_final_inventory,final_date
    from (
        select pos_store_id,shop_name,material_code,material_name,inventory_date,begin_inventory,final_date_list,set_low_goods_arrived,set_tall_goods_arrived,change_amount,daily_value,ro_daily_value,
            raw_inventory,ro_raw_inventory,final_date,
            raw_inventory - LEAST(
                MIN(raw_inventory) OVER (
                    PARTITION BY pos_store_id, material_code
                    ORDER BY final_date_list
                    ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
                ),
                0
            ) AS final_inventory,
            ro_raw_inventory - LEAST(
                MIN(ro_raw_inventory) OVER (
                    PARTITION BY pos_store_id, material_code
                    ORDER BY final_date_list
                    ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
                ),
                0
            ) AS ro_final_inventory
        from (
            select 
                pos_store_id,shop_name,material_code,material_name,inventory_date,begin_inventory,final_date_list,set_low_goods_arrived,set_tall_goods_arrived,change_amount,daily_value,ro_daily_value,final_date,
                begin_inventory + SUM(change_amount + daily_value) OVER (
                    PARTITION BY pos_store_id, material_code
                    ORDER BY final_date_list
                    ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
                ) AS raw_inventory,
                begin_inventory+ SUM(change_amount + ro_daily_value) OVER (
                    PARTITION BY pos_store_id, material_code
                    ORDER BY final_date_list
                    ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
                ) AS ro_raw_inventory
            from final_base 
        )
    )
    where final_date_list = to_char(DATEADD(TO_DATE(final_date,'yyyymmdd'),-1,'dd'),'yyyymmdd')
)
,total_order as (
    select a.pos_store_id,
        a.material_code,
        COALESCE(SUM(r.real_order), 0) AS total_real_order
    from base_data a
    left join real_order r
    ON a.pos_store_id = r.pos_store_id
    AND a.material_code = r.material_code
    AND r.delivery_date >= a.inventory_date 
    AND r.delivery_date <= '${today-1}'
    group by a.pos_store_id,
        a.material_code
),































--到计算日，正常收货的处理逻辑：
-- normal_receipt as (
--     select a.pos_store_id,
--         a.material_code,
--         a.material_name,
--         a.set_low_goods_arrived,
--         a.set_tall_goods_arrived,
--         a.inventory_date, 
--         --a.begin_inventory,
--         GREATEST(a.begin_inventory, 0) AS begin_inventory,  
--         COALESCE(SUM(r.real_order), 0) AS total_real_order,
--         GREATEST(a.begin_inventory, 0) + COALESCE(SUM(r.real_order), 0) AS total_inventory,  --最近一次盘点日到开货日前一日的到货求和
--         a.is_normal
--     from base_data a
--     LEFT JOIN real_order r
--         ON a.pos_store_id = r.pos_store_id
--         AND a.material_code = r.material_code
--         AND r.delivery_date >= a.inventory_date 
--         AND r.delivery_date <= '${today-1}'
--     where a.is_normal <> '收货异常'
--     GROUP BY 
--         a.pos_store_id,
--         a.material_code,
--         a.material_name,
--         a.set_low_goods_arrived,
--         a.set_tall_goods_arrived,
--         a.inventory_date,
--         GREATEST(a.begin_inventory, 0),
--         a.is_normal
-- ),
-- --到销售日（实际可用日），正常收货的处理逻辑：
-- final_normal_receipt as (
--     select a.pos_store_id,
--         a.material_code,
--         a.material_name,
--         a.set_low_goods_arrived,
--         a.set_tall_goods_arrived,
--         a.inventory_date, 
--         --a.begin_inventory,
--         GREATEST(a.begin_inventory, 0) AS begin_inventory,  
--         COALESCE(SUM(r.real_order), 0) AS total_real_order,
--         GREATEST(a.begin_inventory, 0) + COALESCE(SUM(r.real_order), 0) AS total_inventory,  --最近一次盘点日到可用日前一日的到货求和
--         a.is_normal
--     from base_data a
--     LEFT JOIN real_order r
--         ON a.pos_store_id = r.pos_store_id
--         AND a.material_code = r.material_code
--         AND r.delivery_date >= a.inventory_date 
--         AND r.delivery_date < a.final_date
--     where a.is_normal <> '收货异常'
--     GROUP BY 
--         a.pos_store_id,
--         a.material_code,
--         a.material_name,
--         a.set_low_goods_arrived,
--         a.set_tall_goods_arrived,
--         a.inventory_date,
--         GREATEST(a.begin_inventory, 0),
--         a.is_normal
-- ),
-- --收货异常的数据处理
-- base_abnormal as (
--     select a.pos_store_id,
--         a.material_code,
--         a.material_name,
--         a.set_low_goods_arrived,
--         a.set_tall_goods_arrived,
--         a.inventory_date,       -- 最近一次盘点日期
--         GREATEST(a.begin_inventory, 0) AS begin_inventory,  
--         COALESCE(SUM(r.real_order), 0) AS total_real_order,
--         GREATEST(a.begin_inventory, 0) - COALESCE(SUM(r.real_order), 0) AS total_begin_inventory,  
--         a.is_normal, --最近一次盘点是否正常
--         a.final_date
--     from base_data a
--     LEFT JOIN real_order r
--     ON a.pos_store_id = r.pos_store_id
--     AND a.material_code = r.material_code
--     AND a.inventory_date = r.delivery_date 
--     where a.is_normal = '收货异常'
--     GROUP BY a.pos_store_id,
--         a.material_code,
--         a.material_name,
--         a.set_low_goods_arrived,
--         a.set_tall_goods_arrived,
--         a.inventory_date, 
--         GREATEST(a.begin_inventory, 0),
--         a.is_normal,
--         a.final_date
-- ),
-- -- 到计算日，收货异常的数据处理
-- abnormal_receipt as (
--     select a.pos_store_id,
--             a.material_code,
--             a.material_name,
--             a.set_low_goods_arrived,
--             a.set_tall_goods_arrived,
--             a.inventory_date, 
--             a.total_begin_inventory,  
--             COALESCE(SUM(r.real_order), 0) AS total_real_order,
--             GREATEST(a.total_begin_inventory, 0) + COALESCE(SUM(r.real_order), 0) AS total_inventory,
--             a.is_normal
--     from base_abnormal a
--     LEFT JOIN real_order r
--         ON a.pos_store_id = r.pos_store_id
--         AND a.material_code = r.material_code
--         AND r.delivery_date > a.inventory_date 
--         AND r.delivery_date <= '${today-1}'
--     GROUP BY 
--         a.pos_store_id,
--         a.material_code,
--         a.material_name,
--         a.set_low_goods_arrived,
--         a.set_tall_goods_arrived,
--         a.inventory_date,
--         a.total_begin_inventory,
--         a.is_normal
-- ),
-- --到销售日（实际可用日），收货异常的数据处理
-- final_abnormal_receipt as (
--     select a.pos_store_id,
--         a.material_code,
--         a.material_name,
--         a.set_low_goods_arrived,
--         a.set_tall_goods_arrived,
--         a.inventory_date, 
--         a.total_begin_inventory,  
--         COALESCE(SUM(r.real_order), 0) AS total_real_order,
--         GREATEST(a.total_begin_inventory, 0) + COALESCE(SUM(r.real_order), 0) AS total_inventory,
--         a.is_normal,
--         a.final_date
--     from base_abnormal a
--     LEFT JOIN real_order r
--         ON a.pos_store_id = r.pos_store_id
--         AND a.material_code = r.material_code
--         AND r.delivery_date > a.inventory_date 
--         AND r.delivery_date < a.final_date
--     GROUP BY 
--         a.pos_store_id,
--         a.material_code,
--         a.material_name,
--         a.set_low_goods_arrived,
--         a.set_tall_goods_arrived,
--         a.inventory_date,
--         a.total_begin_inventory,
--         a.is_normal,
--         a.final_date
-- ),
-- all_base_data as (
-- select  a.pos_store_id,
--     a.shop_name,
--     a.material_code,
--     a.material_name,
--     a.set_low_goods_arrived,
--     a.set_tall_goods_arrived,
--     a.one_low_goods_arrived, --单物料低峰到货
--     a.one_tall_goods_arrived,
--     a.inventory_date,
--     a.change_amount,
--     a.available_stock,
--     CASE 
--         when a.is_normal <> '收货异常' then b.begin_inventory
--         else c.total_begin_inventory
--     end as begin_inventory,
--     case 
--         when a.is_normal <> '收货异常' then b.total_real_order
--         else c.total_real_order
--     end as total_real_order,
--     case 
--         when a.is_normal <> '收货异常' then b.total_inventory
--         else c.total_inventory
--     end as total_inventory
-- from base_data a
-- left join normal_receipt b
-- ON a.pos_store_id = b.pos_store_id
--     AND a.material_code = b.material_code
-- left join  abnormal_receipt c
-- ON a.pos_store_id = c.pos_store_id
--     AND a.material_code = c.material_code
-- ),
-- final_all_base_data as (
--     select  a.pos_store_id,
--         a.shop_name,
--         a.material_code,
--         a.material_name,
--         a.set_low_goods_arrived,
--         a.set_tall_goods_arrived,
--         a.one_low_goods_arrived, --单物料低峰到货
--         a.one_tall_goods_arrived,
--         a.inventory_date,
--         a.change_amount,
--         a.available_stock,
--         a.final_date,
--         CASE 
--             when a.is_normal <> '收货异常' then b.begin_inventory
--             else c.total_begin_inventory
--         end as begin_inventory,
--         case 
--             when a.is_normal <> '收货异常' then b.total_real_order
--             else c.total_real_order
--         end as total_real_order,
--         case 
--             when a.is_normal <> '收货异常' then b.total_inventory
--             else c.total_inventory
--         end as total_inventory
--     from base_data a
--     left join final_normal_receipt b
--     ON a.pos_store_id = b.pos_store_id
--         AND a.material_code = b.material_code
--     left join final_abnormal_receipt c
--     ON a.pos_store_id = c.pos_store_id
--         AND a.material_code = c.material_code
-- ),

-- --到计算日的日期列表
-- date_range AS (
--     SELECT
--         pos_store_id,
--         shop_name,
--         material_code,
--         material_name,
--         set_low_goods_arrived,
--         set_tall_goods_arrived,
--         one_low_goods_arrived, --单物料低峰到货
--         one_tall_goods_arrived,
--         inventory_date,
--         total_inventory,
--         total_real_order,
--         change_amount,
--         available_stock,
--         replace(SUBSTR(exploded_date,1,10),'-','') as open_date_list
--     FROM all_base_data
--     LATERAL VIEW explode(
--         sequence(
--             to_date(inventory_date, 'yyyymmdd'),
--             to_date('${today-1}', 'yyyymmdd'),
--             interval 1 day
--         )
--     ) exploded_table AS exploded_date
--     where inventory_date is not NULL 
-- ),
-- --到销售日的日期列表
-- final_date_range AS (
--     SELECT
--         pos_store_id,
--         shop_name,
--         material_code,
--         material_name,
--         set_low_goods_arrived,
--         set_tall_goods_arrived,
--         one_low_goods_arrived, --单物料低峰到货
--         one_tall_goods_arrived,
--         inventory_date,
--         total_inventory,
--         total_real_order,
--         change_amount,
--         available_stock,
--         final_date,
--         replace(SUBSTR(exploded_date,1,10),'-','') as final_date_list
--     FROM final_all_base_data
--     LATERAL VIEW explode(
--         sequence(
--             to_date(inventory_date, 'yyyymmdd'),
--             DATEADD(TO_DATE(final_date,'yyyymmdd'),-1,'dd'),
--             --to_date(final_date, 'yyyymmdd'),
--             interval 1 day
--         )
--     ) exploded_table AS exploded_date
--     where inventory_date is not NULL 
--         and inventory_date<final_date
-- ),

-- --关联高低峰日期，盘点日到计算日每日库存变化
-- daily_adjustments AS (
--     SELECT
--         ds.pos_store_id,
--         ds.shop_name,
--         ds.material_code,
--         ds.material_name,
--         ds.open_date_list,
--         ds.total_inventory,
--         ds.total_real_order,
--         ds.inventory_date,
--         ds.change_amount,
--         ds.available_stock,
--         ds.set_tall_goods_arrived,
--         ds.set_low_goods_arrived,
--         ds.one_low_goods_arrived, --单物料低峰到货
--         ds.one_tall_goods_arrived,
--         hc.x_ro,
--         COALESCE(
--             CASE pd.date_attribute
--                 WHEN 1 THEN  -ds.set_tall_goods_arrived
--                 WHEN 2 THEN  -ds.set_low_goods_arrived
--                 ELSE 0
--             END,
--             0
--         ) AS daily_value,
--         COALESCE(
--             CASE pd.date_attribute
--                 WHEN 1 THEN 
--                     CASE WHEN x_ro IS NOT NULL THEN -ds.set_tall_goods_arrived * x_ro ELSE -ds.set_tall_goods_arrived END
--                 WHEN 2 THEN 
--                     CASE WHEN x_ro IS NOT NULL THEN -ds.set_low_goods_arrived * x_ro ELSE -ds.set_low_goods_arrived END
--                 ELSE 0
--             END,
--             0
--         ) AS ro_daily_value,
--         pd.date_attribute
--     FROM date_range ds
--     LEFT JOIN peak_dates pd
--     ON ds.open_date_list = pd.use_date
--     left join high_coefficient hc
--     on ds.pos_store_id = hc.pos_store_id
--         and ds.open_date_list = hc.data_time
-- ),
-- --关联高低峰日期，盘点日到销售日的每日库存变化
-- final_daily_adjustments AS (
--     SELECT
--         ds.pos_store_id,
--         ds.shop_name,
--         ds.material_code,
--         ds.material_name,
--         ds.final_date_list,
--         ds.total_inventory,
--         ds.total_real_order,
--         ds.inventory_date,
--         ds.change_amount,
--         ds.available_stock,
--         ds.set_tall_goods_arrived,
--         ds.set_low_goods_arrived,
--         ds.one_low_goods_arrived, --单物料低峰到货
--         ds.one_tall_goods_arrived,
--         ds.final_date,
--         COALESCE(
--             CASE pd.date_attribute
--                 WHEN 1 THEN  -ds.set_tall_goods_arrived
--                 WHEN 2 THEN  -ds.set_low_goods_arrived
--                 ELSE 0
--             END,
--             0
--         ) AS daily_value,
--         COALESCE(
--             CASE pd.date_attribute
--                 WHEN 1 THEN 
--                     CASE WHEN x_ro IS NOT NULL THEN -ds.set_tall_goods_arrived * x_ro ELSE -ds.set_tall_goods_arrived END
--                 WHEN 2 THEN 
--                     CASE WHEN x_ro IS NOT NULL THEN -ds.set_low_goods_arrived * x_ro ELSE -ds.set_low_goods_arrived END
--                 ELSE 0
--             END,
--             0
--         ) AS ro_daily_value,
--         pd.date_attribute
--     FROM final_date_range ds
--     LEFT JOIN peak_dates pd
--     ON ds.final_date_list = pd.use_date
--     left join high_coefficient hc
--     on ds.pos_store_id = hc.pos_store_id
--         and ds.final_date_list = hc.data_time  
-- ),
-- --计算日理论库存求和
-- cumulative_calculation as (
--     select pos_store_id,
--         shop_name,
--         material_code, 
--         material_name,
--         inventory_date,
--         set_tall_goods_arrived,
--         set_low_goods_arrived,
--         one_low_goods_arrived, 
--         one_tall_goods_arrived,
--         total_inventory,
--         total_real_order,
--         change_amount,
--         available_stock,
--         total_inventory+sum(daily_value) as final_inventory,
--         total_inventory+sum(ro_daily_value) as ro_final_inventory,
--         '0' as calculation_type
--     from daily_adjustments
--     group by pos_store_id,
--     shop_name,
--         material_code,
--         material_name,
--         inventory_date,
--         total_inventory,
--         total_real_order,
--         change_amount,
--         available_stock,
--         set_tall_goods_arrived,
--         set_low_goods_arrived,
--         one_low_goods_arrived, 
--         one_tall_goods_arrived
-- ),
-- --销售日理论库存求和 
-- final_cumulative_calculation as (
--     select pos_store_id,
--         shop_name,
--         material_code, 
--         material_name,
--         inventory_date,
--         set_tall_goods_arrived,
--         set_low_goods_arrived,
--         one_low_goods_arrived, 
--         one_tall_goods_arrived,
--         total_inventory,
--         total_real_order,
--         change_amount,
--         available_stock,
--         final_date,
--         total_inventory+sum(daily_value) as final_inventory,
--         total_inventory+sum(ro_daily_value) as ro_final_inventory
--     from final_daily_adjustments
--     group by pos_store_id,
--     shop_name,
--         material_code,
--         material_name,
--         inventory_date,
--         total_inventory,
--         total_real_order,
--         change_amount,
--         available_stock,
--         set_tall_goods_arrived,
--         set_low_goods_arrived,
--         one_low_goods_arrived, 
--         one_tall_goods_arrived,
--         final_date
-- ),


















-- ranked_date as (
--     select store_code,pos_store_id,material_code,delivery_date,real_order,
--         ROW_NUMBER() OVER (
--             PARTITION BY pos_store_id, material_code 
--             ORDER BY delivery_date DESC
--         ) AS rn
--     from real_order
--     where delivery_date <= '${today-1}'
-- ),
-- ---到计算日理论库存小于0的数据处理逻辑
-- negative_inventory as (
--     select pos_store_id,
--         material_code,
--         set_tall_goods_arrived,
--         set_low_goods_arrived
--     from cumulative_calculation 
--     where ro_final_inventory<= 0
-- ),
-- negative_inventory_base as (
--     SELECT 
--         a.pos_store_id,
--         a.material_code,
--         a.set_tall_goods_arrived,
--         a.set_low_goods_arrived,
--         b.delivery_date,
--         b.total_real_order
--     FROM negative_inventory a
--     INNER JOIN (
--         SELECT 
--             pos_store_id,
--             material_code,
--             SUM(real_order) AS total_real_order,
--             MAX(CASE WHEN rn = 2 THEN delivery_date END) AS delivery_date
--         FROM ranked_date
--         WHERE rn IN (1, 2)
--         GROUP BY pos_store_id, material_code
--         HAVING MAX(CASE WHEN rn = 2 THEN 1 ELSE 0 END) = 1
--     ) b 
--     ON a.pos_store_id = b.pos_store_id 
--     AND a.material_code = b.material_code
-- ),
-- negative_datelist as(
--     SELECT
--         pos_store_id,
--         material_code,
--         set_low_goods_arrived,
--         set_tall_goods_arrived,
--         delivery_date,
--         total_real_order,
--         replace(SUBSTR(exploded_date,1,10),'-','') as delivery_date_list
--     FROM negative_inventory_base
--     LATERAL VIEW explode(
--         sequence(
--             to_date(delivery_date, 'yyyymmdd'),
--             to_date('${today-1}', 'yyyymmdd'),
--             interval 1 day
--         )
--     ) exploded_table AS exploded_date
-- ),
-- negative_daily_adjustments AS (
--     SELECT
--         nd.pos_store_id,
--         nd.material_code,
--         nd.total_real_order,
--         nd.delivery_date,
--         nd.set_tall_goods_arrived,
--         nd.set_low_goods_arrived,
--         nd.delivery_date_list,
--         COALESCE(
--             CASE pd.date_attribute
--                 WHEN 1 THEN  -nd.set_tall_goods_arrived
--                 WHEN 2 THEN  -nd.set_low_goods_arrived
--                 ELSE 0
--             END,
--             0
--         ) AS daily_value,
--         COALESCE(
--             CASE pd.date_attribute
--                 WHEN 1 THEN 
--                     CASE WHEN x_ro IS NOT NULL THEN -nd.set_tall_goods_arrived * x_ro ELSE -nd.set_tall_goods_arrived END
--                 WHEN 2 THEN 
--                     CASE WHEN x_ro IS NOT NULL THEN -nd.set_low_goods_arrived * x_ro ELSE -nd.set_low_goods_arrived END
--                 ELSE 0
--             END,
--             0
--         ) AS ro_daily_value,
--         pd.date_attribute
--     FROM negative_datelist nd
--     LEFT JOIN peak_dates pd
--     ON nd.delivery_date_list = pd.use_date
--     left join high_coefficient hc
--     on nd.pos_store_id = hc.pos_store_id
--         and nd.delivery_date_list = hc.data_time        
-- ),
-- negative_cumulative_calculation as (
--     select pos_store_id,
--         material_code, 
--         delivery_date,
--         total_real_order,
--         total_real_order+sum(daily_value) as final_inventory,
--         total_real_order+sum(ro_daily_value) as ro_final_inventory,
--         '1' as calculation_type
--     from negative_daily_adjustments
--     group by pos_store_id,
--         material_code, 
--         delivery_date,
--         total_real_order
-- ),
--节假日修正高低峰
sell1_new AS (
    SELECT 
        shop_id,material_code,avg_hight_dailysales,avg_low_dailysales
    FROM argo_2.ads_algo_material_avg_dailysales_fix_df 
    WHERE ds= '${today-1}'
),
real_inv AS (
    SELECT  pos_store_id as shop_id
            ,material_code
            ,material_name
            ,available_stock
            ,material_unit_name as material_unit
            ,change_time
            ,ds
    FROM    argo_2.dwd_stock_goods_inventory_snapshot_di
    WHERE   ds = '${today}08'    
)
-- final_ranked_date as (
--     select a.store_code,a.pos_store_id,a.material_code,a.delivery_date,a.real_order,b.final_date,
--         ROW_NUMBER() OVER (
--             PARTITION BY a.pos_store_id, a.material_code 
--             ORDER BY a.delivery_date DESC
--         ) AS rn
--     from real_order a
--     left join  today_stock b
--     on a.pos_store_id = b.pos_store_id
--     and a.material_code = b.material_code
--     WHERE a.delivery_date < b.final_date
-- ),
-- ---到销售日理论库存小于0的数据处理逻辑
-- final_negative_inventory as (
--     select pos_store_id,
--         material_code,
--         set_tall_goods_arrived,
--         set_low_goods_arrived,
--         final_date
--     from final_cumulative_calculation 
--     where ro_final_inventory<= 0
-- ),
-- final_negative_inventory_base as (
--     SELECT 
--         a.pos_store_id,
--         a.material_code,
--         a.set_tall_goods_arrived,
--         a.set_low_goods_arrived,
--         a.final_date,
--         b.delivery_date,
--         b.total_real_order
--     FROM final_negative_inventory a
--     INNER JOIN (
--         SELECT 
--             pos_store_id,
--             material_code,
--             SUM(real_order) AS total_real_order,
--             MAX(CASE WHEN rn = 2 THEN delivery_date END) AS delivery_date
--         FROM final_ranked_date
--         WHERE rn IN (1, 2)
--         GROUP BY pos_store_id, material_code
--         HAVING MAX(CASE WHEN rn = 2 THEN 1 ELSE 0 END) = 1
--     ) b 
--     ON a.pos_store_id = b.pos_store_id 
--         AND a.material_code = b.material_code
-- ),
-- final_negative_datelist as(
--     SELECT
--         pos_store_id,
--         material_code,
--         set_low_goods_arrived,
--         set_tall_goods_arrived,
--         delivery_date,
--         total_real_order,
--         final_date,
--         replace(SUBSTR(exploded_date,1,10),'-','') as delivery_date_list
--     FROM final_negative_inventory_base
--     LATERAL VIEW explode(
--         sequence(
--             to_date(delivery_date, 'yyyymmdd'),
--             DATEADD(TO_DATE(final_date,'yyyymmdd'),-1,'dd'),
--             interval 1 day
--         )
--     ) exploded_table AS exploded_date
-- ),
-- final_negative_daily_adjustments AS (
--     SELECT
--         nd.pos_store_id,
--         nd.material_code,
--         nd.total_real_order,
--         nd.delivery_date,
--         nd.set_tall_goods_arrived,
--         nd.set_low_goods_arrived,
--         nd.delivery_date_list,
--         COALESCE(
--             CASE pd.date_attribute
--                 WHEN 1 THEN  -nd.set_tall_goods_arrived
--                 WHEN 2 THEN  -nd.set_low_goods_arrived
--                 ELSE 0
--             END,
--             0
--         ) AS daily_value,
--         COALESCE(
--             CASE pd.date_attribute
--                 WHEN 1 THEN 
--                     CASE WHEN x_ro IS NOT NULL THEN -nd.set_tall_goods_arrived * x_ro ELSE -nd.set_tall_goods_arrived END
--                 WHEN 2 THEN 
--                     CASE WHEN x_ro IS NOT NULL THEN -nd.set_low_goods_arrived * x_ro ELSE -nd.set_low_goods_arrived END
--                 ELSE 0
--             END,
--             0
--         ) AS ro_daily_value,
--         pd.date_attribute
--     FROM final_negative_datelist nd
--     LEFT JOIN peak_dates pd
--     ON nd.delivery_date_list = pd.use_date
--     left join high_coefficient hc
--     on nd.pos_store_id = hc.pos_store_id
--         and nd.delivery_date_list = hc.data_time      
-- ),
-- final_negative_cumulative_calculation as (
--     select pos_store_id,
--         material_code, 
--         delivery_date,
--         total_real_order,
--         total_real_order+sum(daily_value) as final_inventory,
--         total_real_order+sum(ro_daily_value) as ro_final_inventory
--     from final_negative_daily_adjustments
--     group by pos_store_id,
--         material_code, 
--         delivery_date,
--         total_real_order
-- )

-- INSERT OVERWRITE TABLE argo_2.dwd_algo_theory_stock_df PARTITION (ds = '${todayhh}') 
-- select a.pos_store_id,
--     a.shop_name,
--     a.material_code, 
--     a.material_name,
--     a.inventory_date,
--     a.set_low_goods_arrived,
--     a.set_tall_goods_arrived,
--     a.one_low_goods_arrived, 
--     a.one_tall_goods_arrived,
--     c.avg_low_dailysales,
--     c.avg_hight_dailysales,
--     a.total_real_order,
--     a.change_amount,
--     a.available_stock,
--     d.available_stock as real_stock,
--     e.final_date,
--     CASE 
--         WHEN a.final_inventory > 0 THEN a.final_inventory
--         WHEN b.final_inventory > 0 THEN b.final_inventory
--         ELSE 0
--     END AS opendate_inventory_num,
--     case 
--         WHEN e.final_inventory > 0 THEN e.final_inventory
--         WHEN f.final_inventory > 0 THEN f.final_inventory
--         ELSE 0
--     END AS finaldate_inventory_num,
--     CASE 
--         WHEN a.ro_final_inventory > 0 THEN a.ro_final_inventory
--         WHEN b.ro_final_inventory > 0 THEN b.ro_final_inventory
--         ELSE 0
--     END AS ro_opendate_inventory_num,
--     case 
--         WHEN e.ro_final_inventory > 0 THEN e.ro_final_inventory
--         WHEN f.ro_final_inventory > 0 THEN f.ro_final_inventory
--         ELSE 0
--     END AS ro_finaldate_inventory_num,
--     case 
--         when b.calculation_type is not null then b.calculation_type
--         else a.calculation_type
--     end as calculation_type,
--     ${today} as today
-- from cumulative_calculation a
-- left join negative_cumulative_calculation b
-- on a.pos_store_id = b.pos_store_id
-- and a.material_code = b.material_code
-- left join sell1_new c
-- on a.pos_store_id = c.shop_id
-- and a.material_code = c.material_code
-- left join real_inv d
-- on a.pos_store_id = d.shop_id
-- and a.material_code = d.material_code
-- left join final_cumulative_calculation e
-- on a.pos_store_id = e.pos_store_id
-- and a.material_code = e.material_code 
-- left join final_negative_cumulative_calculation f
-- on a.pos_store_id = f.pos_store_id
-- and a.material_code = f.material_code
-- ;



INSERT OVERWRITE TABLE argo_2.dwd_algo_theory_stock_df PARTITION (ds = '${todayhh}') 
select a.pos_store_id,
    a.shop_name,
    a.material_code, 
    a.material_name,
    a.inventory_date,
    a.set_low_goods_arrived,
    a.set_tall_goods_arrived,
    a.one_low_goods_arrived, 
    a.one_tall_goods_arrived,
    c.avg_low_dailysales,
    c.avg_hight_dailysales,
    e.total_real_order,
    a.change_amount,
    a.available_stock,
    d.available_stock as real_stock,
    a.final_date,
    cast(nvl(ci.final_inventory,0) as DOUBLE),
    cast(nvl(b.final_inventory,0) as DOUBLE ),
    cast(nvl(ci.ro_final_inventory,0) as DOUBLE ),
    cast(nvl(b.ro_final_inventory,0) as DOUBLE ),
    '0' as calculation_type,
    ${today} as today
from base_data a
left join clac_inventory ci
on a.pos_store_id = ci.pos_store_id
and a.material_code = ci.material_code
left join final_inventory b 
on a.pos_store_id = b.pos_store_id
and a.material_code = b.material_code
left join sell1_new c
on a.pos_store_id = c.shop_id
and a.material_code = c.material_code
left join real_inv d
on a.pos_store_id = d.shop_id
and a.material_code = d.material_code
left join total_order e
on a.pos_store_id = e.pos_store_id
and a.material_code = e.material_code
;