--@exclude_input=argo_2.dwd_material_recommend_num_di
--odps sql 
--********************************************************************--
--创建时间:2026-01-28 16:04:45
--创建者:李杰-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

-- CREATE TABLE IF NOT EXISTS argo_2.dwd_jxc_algo_theo_shipment_qty_df (
--     pos_store_id STRING COMMENT '门店ID',
--     material_code STRING COMMENT '物料编码',
--     calc_date STRING COMMENT '日期（yyyymmdd格式）',
--     theo_shipment_qty DOUBLE COMMENT '理论开货量'
-- ) PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('comment'='门店物料维度每日理论开货量')
-- ;

with inventory AS (
    SELECT 
        shop_id as pos_store_id,material_code,available_stock,ds
    FROM argo_2.dwd_jxc_seal_stock_scm_inventory_replace_snapshot_hf
    WHERE ds = concat('${today}','11')
),
unit as (
    SELECT * 
    FROM argo_2.dwd_jxc_scm_material_unit_base_df
    WHERE ds = MAX_PT('argo_2.dwd_jxc_scm_material_unit_base_df')
),
recommend_num as (
    select shopid as pos_store_id,a.material_code,
        cast(GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.real_inventory') as DOUBLE) AS real_inventory, --早截单实时库存
        NVL(GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.order_type'),"") AS order_type,
        recommendnum * unit_molecule / unit_denominator as recommendnum,--推荐订货量
        NVL(GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.hood.calc_date_sale_log'),'{}') AS calc_date_sale_log
    from argo_2.dwd_material_recommend_num_di a
    left join unit b
    on a.material_code = b.material_code
    and a.recommendunitcode = b.material_unit_code
    where a.ds = '${todayhh}'
),
unsigne_inventory as (
    SELECT 
        shop_id AS pos_store_id,
        material_code,
        onthewaynum,
        onthewaydate
    FROM argo_2.dwd_stock_opengoods_ontheway_material_replace_hf  
    WHERE ds = concat('${today}','11')
    and REPLACE(SUBSTR(onthewaydate,1,10),'-','') = '${today}'
),
real_time_inventory as (
    --实时库存+在途库存
    select t1.pos_store_id,t1.material_code,
        if(t1.order_type!='早截单',t2.available_stock,t1.real_inventory)+onthewaynum as available_stock,
        t1.recommendnum
    from recommend_num t1
    left join inventory t2
    on t1.pos_store_id = t2.pos_store_id
        and t1.material_code = t2.material_code
    left join unsigne_inventory t3
    on t1.pos_store_id = t3.pos_store_id
        and t1.material_code = t3.material_code
),
future_refer_order as(
    --n天参考订货
    -- select pos_store_id,material_code,
    --     t_set_refer_order,t1_set_refer_order,t2_set_refer_order,t3_set_refer_order,
    --     t4_set_refer_order,t5_set_refer_order,t6_set_refer_order,t7_set_refer_order
    -- from argo_2.ads_algo_future_refer_order_df
    -- where ds=MAX_PT('argo_2.ads_algo_future_refer_order_df')

    SELECT
        pos_store_id,        
        material_code,
        split_part(refer_order_value,':',1) as refer_order_date,
        split_part(refer_order_value,':',2) as refer_order_value
    from argo_2.ads_algo_future_refer_order_df
    LATERAL VIEW EXPLODE(
        ARRAY(
            -- concat('${today}',':',nvl(t_set_refer_order,'0.0')),
            concat('${today+1}',':',nvl(t1_set_refer_order,'0.0')),
            concat('${today+2}',':',nvl(t2_set_refer_order,'0.0')),
            concat('${today+3}',':',nvl(t3_set_refer_order,'0.0')),
            concat('${today+4}',':',nvl(t4_set_refer_order,'0.0')),
            concat('${today+5}',':',nvl(t5_set_refer_order,'0.0')),
            concat('${today+6}',':',nvl(t6_set_refer_order,'0.0'))
        )
    ) tmp AS refer_order_value
    WHERE ds = MAX_PT('argo_2.ads_algo_future_refer_order_df')
),
future_refer_sale as (
    --n天参考销量
    select pos_store_id,material_code,
        split_part(calc_date_sale_value,':',1) as calc_date_sale_date,
        split_part(calc_date_sale_value,':',2) as calc_date_sale_value
    from recommend_num
    LATERAL VIEW EXPLODE(
        ARRAY(
            concat('${today}',':',nvl(GET_JSON_OBJECT(calc_date_sale_log, '$.calc_date_1_sale'),'0.0')),
            concat('${today+1}',':',nvl(GET_JSON_OBJECT(calc_date_sale_log, '$.calc_date_2_sale'),'0.0')),
            concat('${today+2}',':',nvl(GET_JSON_OBJECT(calc_date_sale_log, '$.calc_date_3_sale'),'0.0')),
            concat('${today+3}',':',nvl(GET_JSON_OBJECT(calc_date_sale_log, '$.calc_date_4_sale'),'0.0')),
            concat('${today+4}',':',nvl(GET_JSON_OBJECT(calc_date_sale_log, '$.calc_date_5_sale'),'0.0')),
            concat('${today+5}',':',nvl(GET_JSON_OBJECT(calc_date_sale_log, '$.calc_date_6_sale'),'0.0')),
            concat('${today+6}',':',nvl(GET_JSON_OBJECT(calc_date_sale_log, '$.calc_date_7_sale'),'0.0'))
        )
    ) tmp AS calc_date_sale_value
),
max_30_in as (
    --过去30天最大订货
    select pos_store_id,material_code,
        max(cast(split_part(kv,':',2) as DOUBLE)) max_qty_in
    FROM argo_2.dwd_algo_material_inspec_hood_df
    LATERAL VIEW EXPLODE(SPLIT(REGEXP_REPLACE(GET_JSON_OBJECT(max_qty_in,'$'), '[{}"]', ''),',')) tmp AS kv
    WHERE ds = MAX_PT('argo_2.dwd_algo_material_inspec_hood_df')
    group by pos_store_id,material_code
),
forecast_qty as (
    select pos_store_id,material_code,biz_date,forecast_qty
    from argo_2.ads_forecast_dish_sale_data_df
    where ds = max_pt('argo_2.ads_forecast_dish_sale_data_df')
)
,
future_order_difference as (
    select fro.pos_store_id,fro.material_code,to_date(fro.refer_order_date,'yyyymmdd') as refer_order_date,
        cast(fro.refer_order_value as DOUBLE)-cast(frs.calc_date_sale_value as DOUBLE) as order_difference 
    from future_refer_order fro
    left join future_refer_sale frs
    on fro.pos_store_id = frs.pos_store_id
    and fro.material_code = frs.material_code
    and fro.refer_order_date = frs.calc_date_sale_date
),
initial_stock_t as (
     select 
        t1.pos_store_id,t1.material_code,to_char(t1.exploded_date,'yyyymmdd') exploded_date,
        t1.initial_stock+nvl(sum(t2.order_difference),0.0) as initial_stock
    from (
        select pos_store_id,material_code,initial_stock,exploded_date
        from (
            select t1.pos_store_id,t1.material_code,
                nvl(cast(available_stock as DOUBLE) +cast(recommendnum as DOUBLE),0.0) - nvl(cast(t2.calc_date_sale_value as DOUBLE),0.0) as initial_stock
            from real_time_inventory t1
            left join (
                select pos_store_id,material_code,calc_date_sale_value
                from future_refer_sale
                where calc_date_sale_date = '${today}'
            ) t2
            on t1.pos_store_id = t2.pos_store_id
            and t1.material_code = t2.material_code
        )
        LATERAL VIEW explode(
            sequence(
                to_date('${today+1}', 'yyyymmdd'),
                to_date('${today+6}', 'yyyymmdd'),
                interval 1 day
            )
        ) exploded_table AS exploded_date
    ) t1
    left join future_order_difference t2
    on t1.pos_store_id = t2.pos_store_id
    and t1.material_code = t2.material_code
    and datediff(t1.exploded_date,t2.refer_order_date,'dd') > 0 
    group by t1.pos_store_id,t1.material_code,t1.exploded_date,t1.initial_stock
    order by t1.pos_store_id,t1.material_code,t1.exploded_date
),
target_stock_t as (
    select a.pos_store_id,a.material_code,a.exploded_date,b.max_qty_in,c.refer_order_value,d.forecast_qty,
        greatest(nvl(cast(b.max_qty_in as DOUBLE),0.0),nvl(cast(c.refer_order_value as DOUBLE),0.0),nvl(cast(d.forecast_qty as DOUBLE),0.0)) target_stock
    from (
        select pos_store_id,material_code,to_char(exploded_date,'yyyymmdd') exploded_date
        from argo_2.dwd_jxc_store_material_base_df
        LATERAL VIEW explode(
                sequence(
                    to_date('${today+1}', 'yyyymmdd'),
                    to_date('${today+6}', 'yyyymmdd'),
                    interval 1 day
                )
            ) exploded_table AS exploded_date
        where ds = max_pt('argo_2.dwd_jxc_store_material_base_df')
    ) a
    left join max_30_in b
    on a.pos_store_id = b.pos_store_id
    and a.material_code = b.material_code
    left join (
        select pos_store_id,material_code,max(refer_order_value) refer_order_value
        from future_refer_order
        group by pos_store_id,material_code
    ) c
    on a.pos_store_id = c.pos_store_id
    and a.material_code = c.material_code
    left join (
        select pos_store_id,material_code,biz_date,forecast_qty
        from forecast_qty
        where biz_date >= '${today+1}' and biz_date <= '${today+6}'
    ) d
    on a.pos_store_id = d.pos_store_id
    and a.material_code = d.material_code
    and a.exploded_date = d.biz_date
)


insert overwrite table argo_2.dwd_jxc_algo_theo_shipment_qty_df PARTITION (ds = '${todayhh}')
select t1.pos_store_id,t1.material_code,t1.exploded_date,
    if(t1.target_stock-t2.initial_stock+nvl(t3.calc_date_sale_value,0.0) < 0.0,0.0,
    t1.target_stock-t2.initial_stock+nvl(t3.calc_date_sale_value,0.0)) as theo_shipment_qty
from target_stock_t t1
left join initial_stock_t t2
on t1.pos_store_id = t2.pos_store_id
and t1.material_code = t2.material_code
and t1.exploded_date = t2.exploded_date
left join future_refer_sale t3
on t1.pos_store_id = t3.pos_store_id
and t1.material_code = t3.material_code
and t1.exploded_date = t3.calc_date_sale_date
;