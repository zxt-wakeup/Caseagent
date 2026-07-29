--@exclude_input=argo_2.dwd_material_recommend_num_di
--@exclude_input=edw_prd.dwd_trd_order_di
--@exclude_input=cmdm.dim_itm_dish
--@exclude_input=udi.ods_supc_gyl_t_hi_order_item_hh_df
--@exclude_input=udi.ods_supc_gyl_t_hi_order_hh_df
--odps sql 
--********************************************************************--
--创建时间:2026-01-29 14:47:23
--创建者:李杰-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

-- create table if not EXISTS argo_2_dev.dws_jxc_algo_smooth_order_kg_df(
--     pos_store_id STRING COMMENT '门店ID',
--     material_code STRING COMMENT '物料编码',
--     shipment_unit_code STRING COMMENT '开货单位（如KG/L）',
--     shipment_unit_name STRING COMMENT '开货单位名称（如件/箱/升）',
--     recommend_shipment_qty DOUBLE COMMENT '今日推荐开货量（原始单位）',
--     recommend_shipment_kg DOUBLE COMMENT '今日推荐开货量转kg',
--     shipment_unit_2kg DOUBLE COMMENT '开货单位转千克系数（1原始单位=多少kg）',
--     all_recommend_shipment_kg DOUBLE COMMENT '门店今日开货总kg(包含非智能开货)',
--     material_smooth_priority BIGINT COMMENT '物料平滑优先级（数字越小优先级越高）',
--     is_open_material string comment '是否是智能开货物料'
-- ) PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('comment'='平滑订货推荐量转KG');

with real_order AS (
    SELECT 
        c.pos_store_id
       ,b.material_code
       ,b.unit_no   
       ,MAX(unit_name) AS unit_name
       ,MAX(order_data) AS order_data
    FROM (
        SELECT  
            order_code,customer_code,create_time AS order_data
        FROM udi.ods_supc_gyl_t_hi_order_hh_df 
        WHERE ds = '${today-1}' 
            AND hh = '23'
            AND order_status IN ('finish','process')
            AND TO_CHAR(create_time,'yyyymmdd') >= '${today-31}'
            and order_status <> 'cancel'
        ) a 
    INNER JOIN (
        SELECT  
            order_code,sap_product_code AS material_code,unit_no,unit_name      
        FROM  udi.ods_supc_gyl_t_hi_order_item_hh_df 
        WHERE ds = '${today-1}' 
            AND hh = '23'
            AND item_status IN ('ready','delivery','init','receipt')
            AND nvl(real_ship_num,order_num) > 0
            and item_status <> 'cancel'
    ) b 
    ON a.order_code = b.order_code
    JOIN argo_2.ads_algo_gyl_base_organization_day_df c
    ON c.customer_code = a.customer_code
    and c.ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
    GROUP BY 
        c.pos_store_id
       ,b.material_code
       ,b.unit_no
),
order_open_unit as (
    select pos_store_id,material_code,unit_no open_unit_code,unit_name open_unit_name
    from (
        select pos_store_id,material_code,unit_no,unit_name,
            row_number() OVER (PARTITION BY pos_store_id,material_code ORDER BY order_data DESC) AS rn
        from real_order
    )
    where rn = 1
)
,open_unit as (
    select pos_store_id,material_code,open_unit_code,open_unit_name
    from order_open_unit
    union 
    select shopid pos_store_id,material_code,recommendunitcode open_unit_code,recommendunit open_unit_name
    from argo_2.dwd_material_recommend_num_di a
    where ds = '${todayhh}'
    and not EXISTS (
        select 1
        from order_open_unit b
        where a.shopid = b.pos_store_id and a.material_code = b.material_code
    )

    -- select pos_store_id,material_code,get_json_object(unit_no,'$.1') as open_unit_code,
    --     get_json_object(unit_name,'$.1') as open_unit_name
    -- from argo_2.dwd_algo_material_strategy_optimize_df
    -- where ds = '${todayhh}'
),
unit as (
    select *
    from argo_2.dwd_jxc_scm_material_unit_base_df 
    where ds = max_pt('argo_2.dwd_jxc_scm_material_unit_base_df')
),
open2kg_unit as (
    select pos_store_id,material_code,open_unit_code,open_unit_name,
        case when kg_unit_name='斤' then kg_num/2
            when kg_unit_name='克' then kg_num/1000
            when kg_unit_name='毫升' then kg_num/1000
            else kg_num
        end kg_num,
        if(kg_unit_code is null,kg_unit_code,'KG') kg_unit_code,
        if(kg_unit_name is null,kg_unit_name,"千克") kg_unit_name
    from (
        select a.pos_store_id,a.material_code,a.open_unit_code,a.open_unit_name,
            a.base_num/b.unit_molecule*b.unit_denominator as kg_num,
            b.material_unit_name as kg_unit_name,b.material_unit_code as kg_unit_code
        from (
            select a.pos_store_id,a.material_code,a.open_unit_code,a.open_unit_name,
                unit_molecule / unit_denominator as base_num
            from open_unit a
            left join unit b
            on a.material_code = b.material_code
            and a.open_unit_code = b.material_unit_code
        ) a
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
                    where material_unit_name in ('公斤','千克','克','斤','升','毫升','公升')
                )
            )
            where rn=1
        ) b
        on a.material_code = b.material_code
    )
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
open_material as (
    select a.shopid as pos_store_id,a.material_code,recommendnum,'1' as is_open_material
    from argo_2.dwd_material_recommend_num_di a
    inner join customer_product b
    on a.shopid = b.pos_store_id
    and a.material_code = b.material_code
    where ds = '${todayhh}'
    and IF (GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.tgt_inv.order_forbid_date_list') LIKE IF(NVL(GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.order_type'),"") = '早截单','%${today+1}%','%${today}%'),'否','是') = '是'
),
no_open_material as (
    select pos_store_id,material_code,'0' as recommendnum,'0' as is_open_material
    from open_unit a
    where not EXISTS (
        select 1
        from argo_2.dwd_jxc_store_material_base_df b
        where ds = max_pt('argo_2.dwd_jxc_store_material_base_df')
        and a.pos_store_id = b.pos_store_id 
        and a.material_code = b.material_code
    )
),
recommend2kg as (
    select a.pos_store_id,a.material_code,b.open_unit_code,b.open_unit_name,recommendnum,
        recommendnum * b.kg_num recommend_shipment_kg,
        b.kg_num,is_open_material
    from (
        select pos_store_id,material_code,recommendnum,is_open_material
        from open_material
        union 
        select pos_store_id,material_code,recommendnum,is_open_material 
        from no_open_material no_op
        where not EXISTS (
            select 1
            from open_material op
            where no_op.pos_store_id = op.pos_store_id
            and no_op.material_code = op.material_code
        )
    ) a
    left join open2kg_unit b
    on a.pos_store_id = b.pos_store_id
    and a.material_code = b.material_code
),
smooth_ordering_store as (
    select pos_store_id,no_ai_kg_theo_shipment
    from argo_2.dwd_jxc_smooth_ordering_store_date_df
    where ds = '${todayhh}'
    group by pos_store_id,no_ai_kg_theo_shipment
),
can_smoothable_store as (
    select a.pos_store_id,all_recommend_shipment_kg,
        no_ai_kg_theo_shipment,
        all_recommend_shipment_kg+no_ai_kg_theo_shipment all_order_kg
    from (
        select pos_store_id,sum(cast(recommend_shipment_kg as DOUBLE)) all_recommend_shipment_kg
        from recommend2kg
        where recommend_shipment_kg is not null
        and is_open_material = '1'
        group by pos_store_id
    ) a
    inner join smooth_ordering_store b
    on a.pos_store_id = b.pos_store_id
    where all_recommend_shipment_kg+no_ai_kg_theo_shipment < 2500
),
smoothable_store_material as (
    select a.pos_store_id,a.material_code,open_unit_code,open_unit_name,recommendnum,recommend_shipment_kg,nvl(kg_num,0.0) kg_num,
        all_order_kg,is_open_material
    from recommend2kg a
    inner join can_smoothable_store b
    on a.pos_store_id = b.pos_store_id
    -- where recommend_shipment_kg is not null
    inner join argo_2.src_jxc_algo_smooth_store_material_base_df c
    on a.pos_store_id = c.pos_store_id and a.material_code = c.material_code
    and c.ds = max_pt('argo_2.src_jxc_algo_smooth_store_material_base_df')
),
-- smooth_ordering_kg_theo_shipment_df as (
--     select pos_store_id,material_code,calc_date,kg_theo_shipment
--     from argo_2.dwd_jxc_smooth_ordering_kg_theo_shipment_df
--     where ds = '${todayhh}'
--     and kg_unit_code = 'KG'
-- ),
-- store_material_order_ratio as (
--     select a.pos_store_id,material_code,kg_theo_shipment,sum_kg_theo_shipment,kg_theo_shipment/sum_kg_theo_shipment order_ratio
--     from (
--         select pos_store_id,material_code,sum(kg_theo_shipment) kg_theo_shipment
--         from smooth_ordering_kg_theo_shipment_df
--         group by pos_store_id,material_code
--      ) a
--     left join (  
--         select pos_store_id,sum(kg_theo_shipment) sum_kg_theo_shipment
--         from smooth_ordering_kg_theo_shipment_df
--         group by pos_store_id
--     ) b
--     on a. pos_store_id = b.pos_store_id
-- ),
dish_order_t as (
    select order_dish_id,a.pos_store_id,a.ds,dish_connect_stan_id,mdm_dish_id,dish_unicode
    from edw_prd.dwd_trd_order_di a
    left join cmdm.dim_itm_dish b
    on a.dish_connect_stan_id = b.mdm_dish_id
    and a.ds = b.ds
    where a.ds >= '${today-7}'
    and a.ds < '${today}'
    and dish_unicode is not null
),
dish_order_ratio as (
    select t1.pos_store_id,dish_unicode,dish_order_num,all_order_num,dish_order_num/all_order_num dish_order_ratio
    from (
        select pos_store_id,dish_unicode,count(distinct order_dish_id) dish_order_num
        from dish_order_t
        group by pos_store_id,dish_unicode
    ) t1
    left join (
        select pos_store_id,count(distinct order_dish_id) all_order_num
        from dish_order_t
        group by pos_store_id
    ) t2
    on t1.pos_store_id = t2.pos_store_id
),
material_usage as (
    select pos_store_id,dish_unicode,material_code,cast(stock_usage as DOUBLE),
        row_number() over(partition by pos_store_id,dish_unicode,material_code order by cast(stock_usage as DOUBLE) desc) rn
    from argo_2.dwd_jxc_bom_base_data_df
    where ds = max_pt('argo_2.dwd_jxc_bom_base_data_df')

    -- select a.pos_store_id,a.dish_unicode,material_code,stock_usage,avg_stock_usage
    -- from argo_2.dwd_jxc_bom_base_data_df a
    -- left join (
    --     select pos_store_id,dish_unicode,avg(cast(stock_usage as DOUBLE)) avg_stock_usage
    --     from argo_2.dwd_jxc_bom_base_data_df
    --     where ds = max_pt('argo_2.dwd_jxc_bom_base_data_df')
    --     group by pos_store_id,dish_unicode
    -- ) b
    -- on a.pos_store_id = b.pos_store_id 
    -- and a.dish_unicode = b.dish_unicode
    -- where a.ds = max_pt('argo_2.dwd_jxc_bom_base_data_df')
    -- and cast(stock_usage as DOUBLE) >= avg_stock_usage
),
material_out_ratio as (
    select pos_store_id,material_code,material_ratio
    from (
        select a.pos_store_id,b.material_code,sum(dish_order_ratio) material_ratio
        from dish_order_ratio a
        left join material_usage b
        on a.pos_store_id = b.pos_store_id
        and a.dish_unicode = b.dish_unicode
        and b.rn = 1
        where b.material_code is not null
        group by a.pos_store_id,b.material_code
    )
),
smoothable_priority as (
    select a.pos_store_id,a.material_code,first_level_name,main_usage,first_priority,material_ratio,
        row_number() over(partition by a.pos_store_id order by nvl(first_priority,5),nvl(material_ratio,0.0) desc,a.material_code desc) as smooth_priority
    from (
        select a.pos_store_id,a.material_code,first_level_name,main_usage,first_priority
        from (
            select pos_store_id,material_code
            from smoothable_store_material
            group by pos_store_id,material_code
        ) a
        left join (
            select material_code,material_name,first_level_name,main_usage,
                case when main_usage = '前堂零食' then 1
                    when main_usage = '前堂玩具' then 2
                    when main_usage like '%外卖%' then 3
                else 4 end as first_priority
            from argo_2.src_jxc_algo_mid_material_detail_df
            where ds = max_pt('argo_2.src_jxc_algo_mid_material_detail_df')
            -- and (first_level_name in ('常温','火锅底料','杂货','酒水','粮油干货','日常杂货') or second_level_name in ('水果','浆果小果类','核果仁果类','带壳厚皮类','瓜类大型果','柑橘橙柚类','果切类'))
        ) b
        on a.material_code = b.material_code
    ) a
    left join material_out_ratio b
    on a.pos_store_id = b.pos_store_id
    and a.material_code = b.material_code
)

insert overwrite table argo_2.dws_jxc_algo_smooth_order_kg_df partition(ds='${todayhh}')
select a.pos_store_id,a.material_code,open_unit_code,open_unit_name,recommendnum,recommend_shipment_kg,kg_num,
        all_order_kg,smooth_priority,is_open_material
from smoothable_store_material a
inner join smoothable_priority b
on a.pos_store_id = b.pos_store_id
and a.material_code = b.material_code
;
