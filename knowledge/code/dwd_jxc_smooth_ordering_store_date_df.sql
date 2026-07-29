--@exclude_input=argo_2.dwd_material_recommend_num_di
--@exclude_input=udi.ods_supc_gyl_t_hi_order_item_hh_df
--@exclude_input=udi.ods_supc_gyl_t_hi_order_hh_df
--@exclude_input=alg_prd.dwd_algo_takeout_forecast_di
--@exclude_input=argo_2.dwd_algo_table_forecast_day_di
--@exclude_input=uds.ads_trd_yqkr_daily_report_di
--@exclude_input=edw_prd.dwd_trd_pos_bill_di
--@exclude_input=argo_2.ads_alg_ieos_marketing_calendar_df
--odps sql 
--********************************************************************--
--创建时间:2026-01-24 15:53:53
--创建者:李杰-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

-- create table if not exists argo_2.dwd_jxc_smooth_ordering_store_date_df(
--     pos_store_id string comment 'pos门店id',
--     higt_date string comment '高峰日',
--     kg_theo_shipment DOUBLE comment '千克订货数量',
--     no_ai_kg_theo_shipment double comment '非智能开货千克订货数量'
-- ) PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('comment'='平滑订货门店日期');

-- create table if not EXISTS argo_2.dwd_jxc_smooth_ordering_kg_theo_shipment_df (
--     pos_store_id string comment '门店id',
--     material_code string comment '物料编码',
--     calc_date string comment '计算日期',
--     kg_theo_shipment double comment 'kg理论订货量',
--     kg_unit_code string comment 'kg单位编码',
--     kg_unit_name string comment 'kg单位名称'
-- ) PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('comment'='平滑订货高峰日kg理论订货量');

--------------------------------------------------------------------------------------------
--高峰日桌数
with gfr as (
    select to_char(use_date,'yyyymmdd') use_date
    from argo_2.ads_alg_ieos_marketing_calendar_df
    where ds = max_pt('argo_2.ads_alg_ieos_marketing_calendar_df')
    and DATEDIFF(use_date,to_date('${today}','yyyymmdd')) >= 2
    and DATEDIFF(to_date('${today+6}','yyyymmdd'),use_date) >= 0 
    and date_attribute = 1
),
history_sale_amt_pre_table as (
    select COALESCE(t2.pos_store_id,t3.pos_store_id) pos_store_id,
        sum(account_dish_ti) sale_amt,
        sum(qty) table_cnt,
        sum(account_dish_ti)/sum(qty) sale_amt_per_table
    from (
        SELECT 
            store_code
            ,busi_date
            ,time_region
            ,nvl(actual_bill_money,0)-nvl(goods_money,0) AS account_dish_ti     -- 菜品收入(含税)(实际收入-商品收入)
            ,NVL(busi_table_cou,0) AS qty
            ,ds
        FROM edw_prd.dwd_trd_pos_bill_di 
        WHERE ds >= '${today-60}'
        AND ds <= '${today-1}'
        and pay_status = 2
        and sales_mode = 1
    ) t1
    left join argo_2.ads_algo_gyl_base_organization_day_df t2
    on t1.store_code = t2.store_code
    and t2.ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
    left join argo_2.ads_algo_gyl_base_organization_day_df t3
    on t1.store_code = t3.store_old_code
    and t3.ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
    group by COALESCE(t2.pos_store_id,t3.pos_store_id)
    union 
    select t2.pos_store_id pos_store_id,
        sum(orig_total) sale_amt,
        sum(table_num) table_cnt,
        sum(orig_total)/sum(table_num) sale_amt_per_table
    from uds.ads_trd_yqkr_daily_report_di t1
    left join (
        select shop_id,max(pos_store_id) pos_store_id
        from argo_2.dwd_algo_table_forecast_day_di
        where ds = max_pt('argo_2.dwd_algo_table_forecast_day_di')
        group by shop_id
    ) t2
    on t1.shop_id = t2.shop_id
    where t1.ds >= '${today-60}'
    AND t1.ds <= '${today-1}'
    group by t2.pos_store_id
),
wm_turnover as (
    select wm.pos_store_id,
        wm.forecast_date,
        wm.forecast_turnover
    from (
        select COALESCE(b.pos_store_id,b1.pos_store_id) pos_store_id,
            forecast_date,
            sum(forecast_turnover) forecast_turnover
        from alg_prd.dwd_algo_takeout_forecast_di a
        left join argo_2.ads_algo_gyl_base_organization_day_df b
        on a.ts_store_code = b.store_code
        and b.ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
        left join argo_2.ads_algo_gyl_base_organization_day_df b1
        on a.ts_store_code = b1.store_old_code
        and b1.ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
        where a.ds = max_pt('alg_prd.dwd_algo_takeout_forecast_di')
            and COALESCE(b.pos_store_id,b1.pos_store_id) is not null
        group by COALESCE(b.pos_store_id,b1.pos_store_id),forecast_date
    ) wm
    inner join gfr
    on wm.forecast_date = gfr.use_date
)
,
wm_to_table as (
    select a.pos_store_id,
        a.forecast_date,
        CAST(ROUND(a.forecast_turnover/b.sale_amt_per_table, 0) AS INT) as table_cnt
        ,a.forecast_turnover,b.sale_amt_per_table
    from wm_turnover a
    left join history_sale_amt_pre_table b
    on a.pos_store_id = b.pos_store_id
),
forecast_table as (
    select COALESCE(b.pos_store_id,b1.pos_store_id) pos_store_id,
        forecast_date,
        sum(forecast_qty) forecast_table_qty
    from (
        select t1.store_code,t1.forecast_date,t1.forecast_qty
        from alg_prd.dws_forecast_table_result_di t1
        inner join gfr
        on t1.forecast_date = gfr.use_date
        where t1.ds = max_pt('alg_prd.dws_forecast_table_result_di')
    ) a
    left join argo_2.ads_algo_gyl_base_organization_day_df b
    on a.store_code = b.store_code 
    and b.ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
    left join argo_2.ads_algo_gyl_base_organization_day_df b1
    on a.store_code = b1.store_old_code
    and b1.ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
    group by COALESCE(b.pos_store_id,b1.pos_store_id),forecast_date
    union 
    select pos_store_id,forecast_date,sum(forecast_qty) forecast_table_qty
    from argo_2.dwd_algo_table_forecast_day_di t1
    inner join gfr
    on t1.forecast_date = gfr.use_date
    where ds = max_pt('argo_2.dwd_algo_table_forecast_day_di')
    group by pos_store_id,forecast_date
),
gfr_table_cnt as (
    select pos_store_id,forecast_date,sum(cast(forecast_table_cnt as int)) as forecast_table_cnt
    from (
        select pos_store_id,forecast_date,table_cnt as forecast_table_cnt
        from wm_to_table
        union all
        select pos_store_id,forecast_date,forecast_table_qty as forecast_table_cnt
        from forecast_table
    )
    where pos_store_id is not null
    group by pos_store_id,forecast_date
),
smooth_date_t as (
    select pos_store_id,forecast_date,forecast_table_cnt
    from gfr_table_cnt
    where forecast_table_cnt >= 450 and forecast_table_cnt <= 600
),
customer_product AS (
    select t2.pos_store_id,t1.sap_code material_code
    from (
        SELECT 
            customer_code,sap_code 
        FROM argo_2.ods_sealstock_gyl_t_customer_product_rel_hf 
        WHERE ds = MAX_PT ('argo_2.ods_sealstock_gyl_t_customer_product_rel_hf') 
            AND ((status = 1 AND tag!=2)OR (status = 0 AND business_type = 'ZS'))
        GROUP BY customer_code,sap_code
    ) t1
    left join argo_2.ads_algo_gyl_base_organization_day_df t2
    on t1.customer_code = t2.customer_code
    and t2.ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
    group by t2.pos_store_id,t1.sap_code
),
recommend_num as (
    select shopid as pos_store_id,material_code,
        IF (GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.tgt_inv.order_forbid_date_list') LIKE IF(NVL(GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.order_type'),"") = '早截单','%${today+1}%','%${today}%'),'否','是') AS is_order_day
    from argo_2.dwd_material_recommend_num_di 
    where ds = '${todayhh}'
),
smooth_material as (
    select a.pos_store_id,a.material_code,calc_date,theo_shipment_qty
    from argo_2.dwd_jxc_algo_theo_shipment_qty_df a
    inner join smooth_date_t b
    on a.pos_store_id = b.pos_store_id 
    and a.calc_date = b.forecast_date
    inner join customer_product c
    on a.pos_store_id = c.pos_store_id
    and a.material_code = c.material_code
    left join recommend_num d
    on a.pos_store_id = d.pos_store_id
    and a.material_code = d.material_code
    where a.ds = max_pt('argo_2.dwd_jxc_algo_theo_shipment_qty_df')
    and d.is_order_day = '是'
),
unit as (
    SELECT * 
    FROM argo_2.dwd_jxc_scm_material_unit_base_df
    WHERE ds = MAX_PT('argo_2.dwd_jxc_scm_material_unit_base_df')
),
weight_unit as (
    select t1.pos_store_id,t1.material_code,t1.calc_date,t1.theo_shipment_qty,
        t1.theo_shipment_qty/t2.unit_molecule*t2.unit_denominator theo_shipment_weight,
        t2.material_unit_name weight_unit_name,t2.material_unit_code weight_unit_code,
        t2.unit_molecule,t2.unit_denominator
    from smooth_material t1
    left join (
        select material_code,material_unit_name,material_unit_code,unit_molecule,unit_denominator
        from (
            select material_code,material_unit_name,material_unit_code,unit_molecule,unit_denominator,
            row_number() over (PARTITION by material_code order by r desc) rn
            from (
                select material_code,material_unit_name,material_unit_code,unit_molecule,unit_denominator,
                case when material_unit_name = '千克' then 7
                    when material_unit_name = '公斤' then 6
                    when material_unit_name = '斤' then 5
                    when material_unit_name = '克' then 4
                    when material_unit_name = '升' then 3
                    when material_unit_name = '公升' then 2
                    when material_unit_name = '毫升' then 1
                    else 0
                end as r
                from unit
                where material_unit_name in ('公斤'，'千克','克','斤','升','毫升','公升')
            )
        )
        where rn=1
    ) t2
    on t1.material_code = t2.material_code
),
kg_unit_num as (
    select pos_store_id,material_code,calc_date,
        case when weight_unit_name='斤' then theo_shipment_weight/2
            when weight_unit_name='克' then theo_shipment_weight/1000
            when weight_unit_name='毫升' then theo_shipment_weight/1000
            else theo_shipment_weight
        end kg_theo_shipment,
        if(theo_shipment_weight is null,weight_unit_code,'KG') kg_unit_code,
        if(theo_shipment_weight is null,weight_unit_name,"千克") kg_unit_name
    from weight_unit
)

insert overwrite table argo_2.dwd_jxc_smooth_ordering_kg_theo_shipment_df partition (ds = '${todayhh}')
select pos_store_id,material_code,calc_date,kg_theo_shipment,kg_unit_code,kg_unit_name
from kg_unit_num
;





with unit as (
    SELECT * 
    FROM argo_2.dwd_jxc_scm_material_unit_base_df
    WHERE ds = MAX_PT('argo_2.dwd_jxc_scm_material_unit_base_df')
),
kg_unit_num as (
    select pos_store_id,material_code,calc_date,kg_theo_shipment,kg_unit_code,kg_unit_name
    from argo_2.dwd_jxc_smooth_ordering_kg_theo_shipment_df
    where ds = '${todayhh}'
),
store_all_kg_theo_shipment as (
    select pos_store_id,calc_date,kg_unit_code,kg_unit_name,sum(kg_theo_shipment) all_kg_theo_shipment
    from kg_unit_num
    where kg_unit_code = 'KG'
    group by pos_store_id,calc_date,kg_unit_code,kg_unit_name
),
order_d AS (
    SELECT 
        c.pos_store_id,b.sap_product_code material_code,max(product_name) product_name,create_time,b.unit_no,unit_name,sum(order_num) order_num
    FROM 
        (SELECT  
            order_code,customer_code,to_char(create_time,'yyyymmdd') create_time
        FROM udi.ods_supc_gyl_t_hi_order_hh_df 
        WHERE ds= MAX_PT ('udi.ods_supc_gyl_t_hi_order_hh_df')
        AND hh IN  (SELECT MAX(hh) FROM udi.ods_supc_gyl_t_hi_order_hh_df WHERE ds = MAX_PT ('udi.ods_supc_gyl_t_hi_order_hh_df'))
        and order_status <> 'cancel'
        ) a 
    INNER JOIN 
        (SELECT  
            order_code,sap_product_code,product_name,unit_no,unit_name,nvl(real_ship_num,order_num) order_num
        FROM  udi.ods_supc_gyl_t_hi_order_item_hh_df 
        WHERE ds= MAX_PT ('udi.ods_supc_gyl_t_hi_order_item_hh_df')
        AND hh IN  (SELECT MAX(hh) FROM udi.ods_supc_gyl_t_hi_order_item_hh_df WHERE ds = MAX_PT ('udi.ods_supc_gyl_t_hi_order_item_hh_df'))
        and item_status <> 'cancel'
        ) b 
    ON a.order_code = b.order_code
    inner join argo_2.ads_algo_gyl_base_organization_day_df c
    on a.customer_code = c.customer_code
        and c.ds = concat(create_time,'11')
    where create_time >= to_char(date_add(TO_DATE('${today}','yyyymmdd'),-30),'yyyymmdd')
    and create_time < '${today}'
    GROUP BY 
        c.pos_store_id,b.sap_product_code,create_time,b.unit_no,unit_name
    ),
fei_znkh as (
    select t1.pos_store_id,t1.material_code,t1.product_name,t1.create_time,unit_no,unit_name,t1.order_num
    from order_d t1
    left join argo_2.dwd_jxc_store_material_base_df  t2
    on t1.pos_store_id = t2.pos_store_id 
    and t1.material_code = t2.material_code
    and concat(t1.create_time,'11') = t2.ds
    where t2.pos_store_id is null
    order by pos_store_id,material_code,create_time desc
),
fei_weight_theo_shipment as (
    select pos_store_id,a.material_code,product_name,create_time,unit_no,unit_name,order_num,
        base_order_num/b.unit_molecule*b.unit_denominator as kg_order_num,
        b.material_unit_name as kg_material_unit_name,
        b.material_unit_code as kg_material_unit_code
    from
    (
        select pos_store_id,fei_znkh.material_code,product_name,create_time,unit_no,unit_name,order_num,
            order_num * unit_molecule / unit_denominator as base_order_num
        from fei_znkh
        left join unit
        on fei_znkh.unit_no = unit.material_unit_code and fei_znkh.material_code = unit.material_code
    ) a 
    left join( 
        select material_code,material_unit_name,material_unit_code,unit_molecule,unit_denominator
        from (
            select material_code,material_unit_name,material_unit_code,unit_molecule,unit_denominator,
            row_number() over (PARTITION by material_code order by r desc) rn
            from (
                select material_code,material_unit_name,material_unit_code,unit_molecule,unit_denominator,
                case when material_unit_name = '千克' then 7
                    when material_unit_name = '公斤' then 6
                    when material_unit_name = '斤' then 5
                    when material_unit_name = '克' then 4
                    when material_unit_name = '升' then 3
                    when material_unit_name = '公升' then 2
                    when material_unit_name = '毫升' then 1
                    else 0
                end as r
                from unit
                where material_unit_name in ('公斤','千克','克','斤','升','毫升','公升')
            )
        )
        where rn=1
        
    ) b
    on a.material_code = b.material_code
),
fei_kg_theo_shipment as (
    select pos_store_id,material_code,create_time,
        if(kg_order_num is null,order_num,
            case when kg_material_unit_name='斤' then kg_order_num/2
            when kg_material_unit_name='克' then kg_order_num/1000
            when kg_material_unit_name='毫升' then kg_order_num/1000
            else kg_order_num
        end) fei_kg_order_num,
        if(kg_order_num is null,unit_no,'KG') fei_unit_code,
        if(kg_order_num is null,unit_name,"千克") fei_unit_name
    from fei_weight_theo_shipment
),
fei_store_kg_order as (
    select pos_store_id,create_time,fei_unit_code,sum(fei_kg_order_num) fei_kg_order_num
    from fei_kg_theo_shipment
    where fei_unit_code = 'KG'
    group by pos_store_id,create_time,fei_unit_code
),
table_num as (
    select t2.pos_store_id,ds,sum(table_num) real_table_qty
    from uds.ads_trd_yqkr_daily_report_di t1
    left join (
        select shop_id,max(pos_store_id) pos_store_id
        from argo_2.dwd_algo_table_forecast_day_di
        where ds = max_pt('argo_2.dwd_algo_table_forecast_day_di')
        group by shop_id
    ) t2
    on t1.shop_id = t2.shop_id
    where t1.ds >= TO_CHAR(date_add(TO_DATE('${today}','yyyymmdd'),-30),'yyyymmdd')
    and ds < '${today}'
    group by t2.pos_store_id,ds
    union 
    select COALESCE(b.pos_store_id,b1.pos_store_id) pos_store_id,a.ds,sum(real_qty) real_table_qty
    from alg_prd.ads_forecast_table_evaluation_all_di a 
    left join argo_2.ads_algo_gyl_base_organization_day_df b
    on a.store_code = b.store_code
    and b.ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
    left join argo_2.ads_algo_gyl_base_organization_day_df b1
    on a.store_code = b1.store_old_code
    and b1.ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
    where a.ds >= TO_CHAR(date_add(TO_DATE('${today}','yyyymmdd'),-30),'yyyymmdd')
    and a.ds < '${today}'
    AND calc_date_t = 0
    AND model_name = 'final'
    group by COALESCE(b.pos_store_id,b1.pos_store_id),a.ds
    HAVING COALESCE(b.pos_store_id,b1.pos_store_id) is not null
),
fei_store_table_order_num as (
    select a.pos_store_id,a.create_time,a.fei_kg_order_num,b.real_table_qty
    from fei_store_kg_order a
    inner join table_num b
    on a.pos_store_id = b.pos_store_id
    and to_char(date_add(to_date(a.create_time,'yyyymmdd'),1),'yyyymmdd') = b.ds
),
fei_store_table_min_order_num as (
    select pos_store_id,min(fei_kg_order_num) fei_kg_order_num
    from (
        select pos_store_id,table_num,fei_kg_order_num,cnt
        from (
            select pos_store_id,table_num,fei_kg_order_num,cnt,
                row_number() over(partition by pos_store_id,table_num order by cnt desc) rn
            from (
                select pos_store_id,floor(real_table_qty/100)*100 as table_num,floor(fei_kg_order_num/100)*100 as fei_kg_order_num,count(1) cnt
                from fei_store_table_order_num
                group by pos_store_id,floor(real_table_qty/100)*100,floor(fei_kg_order_num/100)*100
                HAVING pos_store_id is not null and floor(real_table_qty/100)*100 > 0 and floor(fei_kg_order_num/100)*100 > 0
            )  
            where table_num = 200 or table_num = 300
        )
        where rn = 1
    )
    group by pos_store_id
),
fei_store_most_order_num as (
    select pos_store_id,fei_kg_order_num,cnt
    from (
        select pos_store_id,fei_kg_order_num,cnt,
            row_number() over(partition by pos_store_id order by cnt desc) rn
        from (
            select pos_store_id,floor(fei_kg_order_num/100)*100 as fei_kg_order_num,count(1) cnt
            from fei_store_kg_order
            group by pos_store_id,floor(fei_kg_order_num/100)*100
            HAVING pos_store_id is not null and floor(fei_kg_order_num/100)*100 > 0
        )
    )
    where rn = 1
),
fei_kg_order_qty as (
    select pos_store_id,min(fei_kg_order_num) fei_kg_order_num
    from (
        select pos_store_id,fei_kg_order_num
        from fei_store_table_min_order_num
        union all
        select pos_store_id,fei_kg_order_num
        from fei_store_most_order_num
    )
    group by pos_store_id
)

insert overwrite table argo_2.dwd_jxc_smooth_ordering_store_date_df PARTITION (ds = '${todayhh}')
select a.pos_store_id,calc_date,all_kg_theo_shipment,fei_kg_order_num
from store_all_kg_theo_shipment a
left join fei_kg_order_qty b
on a.pos_store_id = b.pos_store_id
where all_kg_theo_shipment+fei_kg_order_num > 2500
;
