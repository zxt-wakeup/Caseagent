--@exclude_input=argo_2.dwd_jxc_algo_material_smooth_order_result_df
--@exclude_input=argo_2.dwd_material_recommend_num_di
--@exclude_input=argo_2.dws_chain_scm_material_change_stat_percentiles_df
--@exclude_input=argo_2.dws_algo_new_material_sale_trend_df
--@exclude_input=argo_2.ads_alg_ieos_marketing_calendar_df
--@exclude_input=alg_prd.ods_black_list_day
--@exclude_input=udi.src_caiwu_t006a_df
--@exclude_input=udi.src_scm_material_unit_conversion_df
--@exclude_input=argo_2.dwd_jxc_algo_smooth_material_ai_result_df
--@exclude_input=udi.ods_supc_gyl_t_hi_order_item_hh_df
--@exclude_input=udi.ods_supc_gyl_t_hi_order_hh_df
--odps sql 
--********************************************************************--
--创建时间:2026-01-30 16:39:04
--创建者:李杰-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

-- create table if not EXISTS argo_2.ads_jxc_algo_smooth_ordering_multi_round_df(
--     store_code string comment '门店编码',
--     pos_store_id string comment '门店id',
--     shopname string comment '门店名称',
--     material_name string comment '物料名称',
--     material_code string comment '物料编码',
--     recommendnum string comment '推荐订货量',
--     recommendunit string comment '开货单位',
--     recommendunitname string comment '开货单位名称',
--     all_recommend_shipment_kg string comment '推荐开货总量',
--     add_num BIGINT comment '平滑订货量',
--     add_kg DOUBLE comment '平滑开货总量',
--     is_open_material string comment '是否是智能开货物料'
-- ) PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('comment'='平滑订货策略输出平滑开货量');



with smooth_order_kg as (
    select pos_store_id,material_code,shipment_unit_code,shipment_unit_name,recommend_shipment_qty,recommend_shipment_kg,shipment_unit_2kg,material_smooth_priority,all_recommend_shipment_kg,is_open_material
    from argo_2.dws_jxc_algo_smooth_order_kg_df
    where ds = '${todayhh}'
),
max_order_view as (
    with real_order1 AS (
        SELECT 
            c.pos_store_id
            ,max(c.store_name) store_name
        ,b.material_code
        ,max(b.material_name) material_name
        ,max(b.unit_no) unit_no
        ,MAX(unit_name) AS unit_name
        ,order_date
        ,min(delivery_date) delivery_date
        ,sum(order_num) order_num
        FROM (
            SELECT  
                order_code,customer_code,to_char(create_time,'yyyymmdd') AS order_date,
                REPLACE(SUBSTR(delivery_date,1,10),'-','') delivery_date
            FROM udi.ods_supc_gyl_t_hi_order_hh_df 
            WHERE ds = '${today-1}' 
                AND hh = '23'
                AND order_status IN ('finish','process')
                AND TO_CHAR(create_time,'yyyymmdd') >= '${today-31}'
                and order_status <> 'cancel'
            ) a 
        INNER JOIN (
            SELECT  
                order_code,sap_product_code AS material_code,product_name material_name,unit_no,unit_name,
                nvl(real_ship_num,order_num) order_num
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
        where to_date(order_date,'yyyymmdd') <= to_date(delivery_date,'yyyymmdd')
        GROUP BY 
            c.pos_store_id
        ,b.material_code
        ,order_date
    ),
    order_diff_day as (   
        select pos_store_id,material_code,order_date as order_day,order_num,delivery_date,next_delivery_date,
            if(ABS(COALESCE(datediff(next_delivery_date,delivery_date,'dd'),1)) = 0 ,1,
                ABS(COALESCE(datediff(next_delivery_date,delivery_date,'dd'),1))) day_diff
        from (
            select pos_store_id 
                ,store_name
                ,material_code
                ,material_name
                ,order_date
                ,order_num
                ,to_date(delivery_date,'yyyymmdd') delivery_date
                ,lead(to_date(delivery_date,'yyyymmdd'),1) over (partition by pos_store_id,material_code order by order_date,delivery_date) as next_delivery_date
            from real_order1
        )  
    ),
    unit1 as (
        select a.material_code,material_unit_code,nvl(material_unit_name,unit_name) material_unit_name,
            unit_molecule,unit_denominator,a.ds,material_base_unit_code
        from (
            select material_code,material_unit_code,material_unit_name,unit_molecule,unit_denominator,ds,
                material_base_unit_code
            from udi.src_scm_material_unit_conversion_df
            where ds >= '${today-31}' 
        ) a
        LEFT JOIN (
            SELECT 
                msehi AS unit_code -- 单位编码
                ,MAX(mseht) AS unit_name -- 单位名称
                ,ds
            FROM udi.src_caiwu_t006a_df 
            WHERE ds >= '${today-31}' 
            AND spras = '1'
            GROUP BY msehi,ds
        ) b
        on a.material_unit_code = b.unit_code
            and a.ds = b.ds
    )

    select pos_store_id,material_code,day_diff,order_date,
        case when kg_unit_name='斤' then max_kg_num/2
            when kg_unit_name='克' then max_kg_num/1000
            when kg_unit_name='毫升' then max_kg_num/1000
            else max_kg_num
        end max_order_num,
        if(kg_unit_code is null,null,'KG') kg_unit_code,
        if(kg_unit_name is null,null,'千克') kg_unit_name,
        material_base_unit_code
    from (
        select t1.pos_store_id,t1.material_code,t1.day_diff,order_date,
            if(t2.material_code is not null,max_order_num/t2.unit_molecule*t2.unit_denominator,max_order_num) as max_kg_num,
            t2.material_unit_name as kg_unit_name,t2.material_unit_code as kg_unit_code,
            material_base_unit_code
        from (
            select pos_store_id,material_code,day_diff,order_date,order_num as max_order_num,
                material_base_unit_code
            from (
                select pos_store_id,material_code,day_diff,order_date,order_num,material_base_unit_code,
                    row_number() over(partition by pos_store_id,material_code,day_diff order by order_num desc) rn
                from (
                    select a.pos_store_id,a.store_name,a.material_code,a.material_name,a.order_date,a.unit_no,a.unit_name,
                        a.order_num open_order_num,
                        a.order_num * unit_molecule / unit_denominator  as order_num
                        ,day_diff
                        ,material_base_unit_code
                    from real_order1 a
                    left join unit1 c
                    on a.material_code = c.material_code
                        and a.unit_no = c.material_unit_code
                        and a.order_date = c.ds
                    left join order_diff_day d
                    on a.pos_store_id = d.pos_store_id 
                        and a.material_code = d.material_code
                        and a.order_date = d.order_day
                    where unit_molecule is not null and unit_denominator is not null and day_diff is not null
                )
            )
            where rn = 1
        ) t1
        left join (
            select material_code,ds,material_unit_name,material_unit_code,unit_molecule,unit_denominator
            from (
                select material_code,ds,material_unit_name,material_unit_code,unit_molecule,unit_denominator,
                row_number() over (PARTITION by material_code,ds order by r desc) rn
                from (
                    select material_code,ds,material_unit_name,material_unit_code,unit_molecule,unit_denominator,
                    case when material_unit_name = '千克' then 7
                        when material_unit_name = '公斤' then 6
                        when material_unit_name = '斤' then 5
                        when material_unit_name = '克' then 4
                        when material_unit_name = '升' then 3
                        when material_unit_name = '公升' then 2
                        when material_unit_name = '毫升' then 1
                        else 0
                    end as r
                    from unit1
                    where material_unit_name in ('公斤','千克','克','斤','升','毫升','公升')
                )
            )
            where rn=1
        ) t2
        on t1.material_code = t2.material_code
            and t1.order_date = t2.ds
    )
),
history_sale as (
    WITH details AS (
        SELECT a.shop_id,
            a.material_code,
            a.busi_date AS ds,
            ABS(a.change_amount) AS sale_quantity,
            a.material_unit_name AS material_base_unit_name,
            a.material_unit_code AS material_base_unit_code,
            c.week_day,
            c.date_attribute,
            c.sales_blacklist,
            c.festival_holiday,
            IF(d.is_type IS NULL, 0, 1) AS is_new
        FROM argo_2.dws_chain_scm_material_change_record_df a
        LEFT ANTI
        JOIN alg_prd.ods_black_list_day b
        ON b.ds = a.busi_date
        AND b.source in ('manual', 'low_sale', 'cp')
        AND b.store_code = '*'
        AND b.category = '*'
        AND b.dish_code = '*'

        LEFT JOIN (
            SELECT 
                TO_CHAR(use_date, 'yyyymmdd') use_date
                ,week_day
                ,date_attribute
                ,sales_blacklist
                ,festival_holiday
            FROM 
                argo_2.ads_alg_ieos_marketing_calendar_df 
            WHERE ds = MAX_PT('argo_2.ads_alg_ieos_marketing_calendar_df'))c 
        ON c.use_date = a.busi_date
        LEFT JOIN argo_2.dws_algo_new_material_sale_trend_df d
        ON d.ds = MAX_PT('argo_2.dws_algo_new_material_sale_trend_df')
        AND d.pos_store_id = a.shop_id
        AND d.material_code = a.material_code
        LEFT JOIN 
        (select * from 
            argo_2.dws_chain_scm_material_change_stat_percentiles_df
            where ds=MAX_PT('argo_2.dws_chain_scm_material_change_stat_percentiles_df')
            and category_name like '%酒%' and is_new='0'
        )e
        ON a.shop_id = e.pos_store_id and a.material_code=e.material_code
        WHERE a.ds = MAX_PT('argo_2.dws_chain_scm_material_change_record_df')
            AND a.change_type = 'REDUCE_SALE'
            AND TO_DATE(a.busi_date, 'yyyymmdd') BETWEEN
                TO_DATE('${today-42}', 'yyyymmdd') AND
                TO_DATE('${today}', 'yyyymmdd')
            AND (e.material_code is NULL 
                OR ABS(NVL(change_amount,0))/e.sales_threshold_1 <=3 
                OR ABS(NVL(change_amount,0))<=e.sales_threshold_2) 
    ),
    out_qty AS (
        SELECT a.*,
            if(week_day='星期日',to_char(date_add(to_date(ds,'yyyymmdd'),-1),'yyyymmdd'),ds) new_ds
        FROM details a
        WHERE ((festival_holiday is null AND a.is_new = 0)
            OR a.is_new = 1) and week_day in ('星期六','星期日')
    ),
    max_week_sale_base as (
        select shop_id,material_code,new_ds,material_base_unit_name,material_base_unit_code,
            sum_sale_quantity / 2 * 1.5 as sum_sale_quantity
        from (
            select shop_id,material_code,new_ds,material_base_unit_name,material_base_unit_code,sum_sale_quantity,
                row_number() over(partition by shop_id,material_code order by new_ds desc) rn
            from (
                select shop_id,material_code,new_ds,material_base_unit_name,material_base_unit_code,
                    sum(sale_quantity) sum_sale_quantity,
                    count(1) day_num
                from out_qty
                group by shop_id,material_code,new_ds,material_base_unit_name,material_base_unit_code
            )
            where day_num = 2
        )
        where rn = 1
    ),
    unit as (
        select *
        from argo_2.dwd_jxc_scm_material_unit_base_df 
        where ds = max_pt('argo_2.dwd_jxc_scm_material_unit_base_df')
    )

    select shop_id,material_code,new_ds,sum_sale_quantity,
        case when kg_unit_name='斤' then kg_num/2
            when kg_unit_name='克' then kg_num/1000
            when kg_unit_name='毫升' then kg_num/1000
            else kg_num
        end max_sale_num,
        if(kg_unit_code is null,kg_unit_code,'KG') kg_unit_code,
        if(kg_unit_name is null,kg_unit_name,"千克") kg_unit_name,
        material_base_unit_code
    from (
        select a.shop_id,a.material_code,new_ds,a.material_base_unit_name,a.material_base_unit_code,sum_sale_quantity,
            if(b.material_code is not null,sum_sale_quantity /b.unit_molecule*b.unit_denominator,sum_sale_quantity) as kg_num,
            b.material_unit_name as kg_unit_name,b.material_unit_code as kg_unit_code
        from max_week_sale_base a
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
today_max_order_view as (
    select a.pos_store_id,a.material_code,a.day_diff,b.order_date,b.max_order_num,c.new_ds,c.max_sale_num,
        case 
            when b.max_order_num is null and c.max_sale_num is null then 0.0
            else LEAST(nvl(b.max_order_num,c.max_sale_num),nvl(c.max_sale_num,b.max_order_num))
        end max_kg_num,
        if(case 
            when b.max_order_num is null and c.max_sale_num is null then 0.0
            else LEAST(nvl(b.max_order_num,c.max_sale_num),nvl(c.max_sale_num,b.max_order_num))
        end = b.max_order_num,b.kg_unit_code,c.kg_unit_code) kg_unit_code,
        if(case 
            when b.max_order_num is null and c.max_sale_num is null then 0.0
            else LEAST(nvl(b.max_order_num,c.max_sale_num),nvl(c.max_sale_num,b.max_order_num))
        end = b.max_order_num,b.kg_unit_name,c.kg_unit_name) kg_unit_name,
        if(case 
            when b.max_order_num is null and c.max_sale_num is null then 0.0
            else LEAST(nvl(b.max_order_num,c.max_sale_num),nvl(c.max_sale_num,b.max_order_num))
        end = b.max_order_num,b.material_base_unit_code,c.material_base_unit_code) material_base_unit_code
    from (
        select pos_store_id,material_code,day_diff
        from argo_2.dws_algo_day_diff_df
        where ds = max_pt('argo_2.dws_algo_day_diff_df')
    ) a
    left join max_order_view b
    on a.pos_store_id = b.pos_store_id 
        and a.material_code = b.material_code
        and a.day_diff = b.day_diff
    left join history_sale c
    on a.pos_store_id = c.shop_id
        and a.material_code = c.material_code
)


,store_can_add_kg as (
    select pos_store_id,
        (if(pos_store_id in (select pos_store_id
            from argo_2.src_jxc_algo_smooth_carpool_store_df where ds = max_pt('argo_2.src_jxc_algo_smooth_carpool_store_df')
            group by pos_store_id) and (select date_attribute
            from argo_2.ads_alg_ieos_marketing_calendar_df
            where ds = max_pt('argo_2.ads_alg_ieos_marketing_calendar_df')
            and to_char(use_date,'yyyymmdd') = '${today}') = 2,1250,2500)-max(all_recommend_shipment_kg)) * 0.7 can_add_kg
    from smooth_order_kg
    group by pos_store_id
),
ai_smooth_num as (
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
            if(kg_unit_name is null,kg_unit_name,"千克") kg_unit_name,
            material_base_unit_code
        from (
            select a.pos_store_id,a.material_code,a.open_unit_code,a.open_unit_name,
                if(b.material_code is not null,a.base_num/b.unit_molecule*b.unit_denominator,a.base_num) as kg_num,
                b.material_unit_name as kg_unit_name,b.material_unit_code as kg_unit_code,material_base_unit_code
            from (
                select a.pos_store_id,a.material_code,a.open_unit_code,a.open_unit_name,
                    unit_molecule / unit_denominator as base_num,material_base_unit_code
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
    )
    ,can_order AS (
    select shopid as pos_store_id,material_code
        from argo_2.dwd_material_recommend_num_di
        where ds = '${todayhh}'
        and IF (GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.tgt_inv.order_forbid_date_list') LIKE IF(NVL(GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.order_type'),"") = '早截单','%${today+1}%','%${today}%'),'否','是') = '是'
        GROUP BY shopid, material_code
    ),

    material_group AS (
        SELECT
            material_code,
            material_group_id AS material_replace_code,
            MAX(material_name) AS material_name,
            MAX(sap_unit_code) AS sap_unit_code,
            MAX(sap_unit_name) AS sap_unit_name,
            MAX(CAST(conversion_scale AS DOUBLE)) AS conversion_scale
        FROM argo_2.src_jxc_scm_material_group_relation_df
        WHERE ds = MAX_PT('argo_2.src_jxc_scm_material_group_relation_df')
        AND conversion_scale IS NOT NULL
        AND CAST(conversion_scale AS DOUBLE) > 0
        GROUP BY material_code, material_group_id
    ),

    smooth AS (
        select pos_store_id,store_name,material_code,material_name,is_smooth_order as is_smooth,smooth_num
        from argo_2.dwd_jxc_algo_material_smooth_order_result_df
        where ds = max_pt('argo_2.dwd_jxc_algo_material_smooth_order_result_df')
        and is_smooth_order = '是' and smooth_num  is not null
    ),

    smooth_group AS (
        SELECT
            s.pos_store_id,
            s.store_name,
            s.material_code AS src_material_code,
            s.material_name as src_material_name,
            s.is_smooth,
            s.smooth_num,
            g.material_replace_code,
            g.conversion_scale AS src_conversion_scale
        FROM smooth s
        JOIN material_group g
        ON s.material_code = g.material_code
    ),

    candidate AS (
        SELECT
            s.pos_store_id,
            s.store_name,
            s.src_material_code,
            t.material_code AS target_material_code,
            t.material_name AS target_material_name,
            t.material_replace_code,
            t.sap_unit_code,
            t.sap_unit_name,
            s.smooth_num AS src_smooth_num,
            s.src_conversion_scale,
            t.conversion_scale AS target_conversion_scale,
            s.smooth_num * s.src_conversion_scale / t.conversion_scale AS target_smooth_num,
            ROW_NUMBER() OVER (
                PARTITION BY s.pos_store_id, s.src_material_code
                ORDER BY
                    IF(t.material_code = s.src_material_code, 0, 1),
                    ABS(t.conversion_scale - s.src_conversion_scale),
                    t.material_code
            ) AS rn
        FROM smooth_group s
        JOIN material_group t
        ON s.material_replace_code = t.material_replace_code
        JOIN can_order c
        ON s.pos_store_id = c.pos_store_id
        AND t.material_code = c.material_code
    ),

    mapped AS (
        SELECT
            pos_store_id,
            store_name,
            src_material_code,
            target_material_code,
            target_material_name,
            material_replace_code,
            sap_unit_code,
            sap_unit_name,
            src_smooth_num,
            src_conversion_scale,
            target_conversion_scale,
            target_smooth_num
        FROM candidate
        WHERE rn = 1
    ),

    final_result AS (
        SELECT
            pos_store_id,
            max(store_name) store_name,
            target_material_code AS material_code,
            MAX(target_material_name) AS material_name,
            MAX(material_replace_code) AS material_replace_code,
            MAX(sap_unit_code) AS sap_unit_code,
            MAX(sap_unit_name) AS sap_unit_name,
            SUM(target_smooth_num) AS smooth_num,
            COUNT(DISTINCT src_material_code) AS src_material_cnt,
            CONCAT_WS(',', COLLECT_SET(src_material_code)) AS src_material_codes
        FROM mapped
        GROUP BY
            pos_store_id,
            target_material_code
    )

    select t1.pos_store_id,t1.store_name,t1.material_code,t1.material_name,t1.is_smooth,t1.smooth_num smooth_base_num,t2.base_num,
        open_unit_code,open_unit_name,if(floor(t1.smooth_num/t2.base_num) > 0, floor(t1.smooth_num/t2.base_num),0) smooth_num
    from 
    (
        select a.pos_store_id,a.store_name,a.material_code,a.material_name,is_smooth,smooth_num
        from (
            SELECT
                pos_store_id,
                store_name,
                material_code,
                material_name,
                smooth_num,
                '是' as is_smooth
            FROM final_result
        ) a
    ) t1
    left join 
    (
        select a.pos_store_id,a.material_code,a.open_unit_code,a.open_unit_name,
            unit_molecule / unit_denominator as base_num
        from open_unit a
        left join unit b
        on a.material_code = b.material_code
        and a.open_unit_code = b.material_unit_code
    ) t2
    on t1.pos_store_id = t2.pos_store_id and t1.material_code = t2.material_code
    where t2.base_num is not null
),
smooth_num_view as (

    with unit as (
        select *
        from argo_2.dwd_jxc_scm_material_unit_base_df 
        where ds = max_pt('argo_2.dwd_jxc_scm_material_unit_base_df')
    )

    select a.pos_store_id,a.material_code,shipment_unit_code,shipment_unit_name,recommend_shipment_qty,
        recommend_shipment_kg,shipment_unit_2kg,material_smooth_priority,all_recommend_shipment_kg,is_open_material,
        is_smooth,smooth_num,floor((c.max_kg_num - a.recommend_shipment_kg)/shipment_unit_2kg) max_smooth_num,max_kg_num,
        floor((c.max_kg_num-(recommend_shipment_qty*d.unit_molecule/d.unit_denominator))/(d.unit_molecule/d.unit_denominator)) base_max_smooth_num,
        LEAST(smooth_num,if(shipment_unit_2kg=0.0,floor((c.max_kg_num-(recommend_shipment_qty*d.unit_molecule/d.unit_denominator))/(d.unit_molecule/d.unit_denominator)),
            floor((c.max_kg_num - a.recommend_shipment_kg)/shipment_unit_2kg))) final_smooth_num
    from smooth_order_kg a
    inner join (
        select pos_store_id,material_code,is_smooth,smooth_num
        from ai_smooth_num
        where smooth_num < 10
    ) b
    on a.pos_store_id = b.pos_store_id
    and a.material_code = b.material_code
    left join today_max_order_view c
    on a.pos_store_id = c.pos_store_id 
        and a.material_code = c.material_code
    left join unit d
    on a.material_code = d.material_code and a.shipment_unit_code = d.material_unit_code
    where is_open_material = '1'
        and ((c.max_kg_num - a.recommend_shipment_kg) is not null or (c.max_kg_num-(recommend_shipment_qty*d.unit_molecule/d.unit_denominator)) is not null)
        and (c.max_kg_num - a.recommend_shipment_kg > 0 or (c.max_kg_num-(recommend_shipment_qty*d.unit_molecule/d.unit_denominator)) > 0)
)
,
add_material as (
    select a.pos_store_id,material_code,shipment_unit_2kg,material_smooth_priority,is_open_material,all_recommend_shipment_kg,can_add_kg,pos,total_cumul_shipment_kg
    from (
        select pos_store_id,material_code,shipment_unit_2kg,material_smooth_priority,is_open_material,all_recommend_shipment_kg,pos,
            SUM(shipment_unit_2kg) OVER (
                PARTITION BY pos_store_id 
                ORDER BY pos ASC,material_smooth_priority ASC
                ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
            ) AS total_cumul_shipment_kg,
            sum(cast(is_open_material as INT)) over (
                PARTITION BY pos_store_id 
                ORDER BY pos ASC,material_smooth_priority ASC
                ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
            ) as store_cumul_kg
        from (
            select pos_store_id,material_code,shipment_unit_2kg,material_smooth_priority,is_open_material,all_recommend_shipment_kg,final_smooth_num,pos
            from (
                select *
                from smooth_num_view
                where final_smooth_num > 0
            )
            LATERAL VIEW EXPLODE(SEQUENCE(1, final_smooth_num)) tmp AS pos
            
        )
    ) a
    left join store_can_add_kg b
    on a.pos_store_id = b.pos_store_id
    where total_cumul_shipment_kg <= can_add_kg
    and store_cumul_kg <= 60
),
add_material_num as (
    select pos_store_id,material_code,is_open_material,max(all_recommend_shipment_kg) all_recommend_shipment_kg,count(1) as add_num,sum(shipment_unit_2kg) add_kg
    from add_material
    group by pos_store_id,material_code,is_open_material
)
-- ,
-- dailysales as (
--     SELECT 
--         shop_id as pos_store_id,material_code,avg_hight_dailysales,avg_low_dailysales
--     FROM argo_2.ads_algo_material_avg_dailysales_fix_df 
--     WHERE ds = '${today-1}'
-- ),
-- goods_arrived as (
--     select shop_id as pos_store_id,material_code,set_low_goods_arrived,set_tall_goods_arrived
--     from argo_2.dws_chain_scm_material_wlj_dwl_df
--     WHERE ds = '${today-1}'
-- )


insert overwrite table argo_2.ads_jxc_algo_smooth_ordering_multi_round_df partition(ds='${todayhh}')
select store_code,a.pos_store_id,shopname,material_name,a.material_code,recommendnum,recommendunit,recommendunitcode,
    all_recommend_shipment_kg,add_num,add_kg,is_open_material
    ,c.order_date,c.max_order_num,c.new_ds,c.max_sale_num,version
    -- ,d.avg_hight_dailysales,d.avg_low_dailysales,e.set_tall_goods_arrived,e.set_low_goods_arrived
from add_material_num a
left join (
    select store_code,shopid,shopname,material_name,material_code,recommendnum,recommendunit,recommendunitcode,
        turnunitcode,turnunitname,sourcecode,unitdenominator,unitmolecule,orderdate,currentdate,version,calc_log,
        err_log,status,business_type
    from argo_2.dwd_material_recommend_num_di
    where ds = '${todayhh}'
) b
on a.pos_store_id = b.shopid  
and a.material_code = b.material_code
left join today_max_order_view c
on a.pos_store_id = c.pos_store_id
    and a.material_code = c.material_code
-- left join dailysales d
-- on a.pos_store_id = d.pos_store_id
--     and a.material_code = d.material_code
-- left join goods_arrived e
-- on a.pos_store_id = e.pos_store_id
--     and a.material_code = e.material_code
where add_num is not null
;
