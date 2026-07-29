with real_order AS (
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
        WHERE ds = '${today}' 
            AND hh = '23'
            AND order_status IN ('finish','process')
            AND TO_CHAR(create_time,'yyyymmdd') >= '${today90}'
            and order_status <> 'cancel'
        ) a 
    INNER JOIN (
        SELECT  
            order_code,sap_product_code AS material_code,product_name material_name,unit_no,unit_name,
            nvl(real_ship_num,order_num) order_num
        FROM  udi.ods_supc_gyl_t_hi_order_item_hh_df 
        WHERE ds = '${today}' 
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
gdf as (
    select TO_CHAR(use_date,'yyyymmdd') as rq,date_attribute
    from argo_2.ads_alg_ieos_marketing_calendar_df
    where ds = max_pt('argo_2.ads_alg_ieos_marketing_calendar_df')
),
unit as (
    select material_code,material_unit_code,unit_molecule,unit_denominator,ds
    from udi.src_scm_material_unit_conversion_df
    where ds >= '${today90}' 
),
order_diff_day as (
    select pos_store_id,material_code,order_date as order_day,delivery_date,next_delivery_date,
        if(ABS(COALESCE(datediff(next_delivery_date,delivery_date,'dd'),1)) = 0 ,1,
            ABS(COALESCE(datediff(next_delivery_date,delivery_date,'dd'),1))) day_diff
    from (
        select pos_store_id 
            ,store_name
            ,material_code
            ,material_name
            ,order_date
            ,to_date(delivery_date,'yyyymmdd') delivery_date
            ,lead(to_date(delivery_date,'yyyymmdd'),1) over (partition by pos_store_id,material_code order by order_date,delivery_date) as next_delivery_date
        from real_order
    )
),
order_data as (
    select pos_store_id,material_code,max(store_name) store_name,max(material_name) material_name,
        COLLECT_LIST(
        NAMED_STRUCT(
        'order_date', order_date,
        'order_num', order_num,
        'date_attribute', date_attribute
        )) order_data
    from (
        select a.pos_store_id,a.store_name,a.material_code,a.material_name,a.order_date,a.unit_no,a.unit_name,
            a.order_num open_order_num,
            if(unit_molecule is null or unit_denominator is null or d.day_diff is null,
                a.order_num, 
                (a.order_num * unit_molecule / unit_denominator) / d.day_diff) as order_num,
            if(unit_molecule is null or unit_denominator is null or d.day_diff is null,0,1) is_base_unit,
            d.day_diff,b.date_attribute,unit_denominator
        from real_order a
        left join unit c
        on a.material_code = c.material_code
            and a.unit_no = c.material_unit_code
            and a.order_date = c.ds
        left join gdf b
        on a.order_date = b.rq
        left join order_diff_day d
        on a.pos_store_id = d.pos_store_id 
            and a.material_code = d.material_code
            and a.order_date = d.order_day
        where a.material_code in (
            select material_code
            from argo_2.src_jxc_algo_mid_material_detail_df
            where ds = max_pt('argo_2.src_jxc_algo_mid_material_detail_df')
            and (first_level_name in ('常温','火锅底料','杂货','酒水') or second_level_name in ('水果'))
        )
        and if(unit_molecule is null or unit_denominator is null or d.day_diff is null,0,1) = 1
        order by a.pos_store_id,a.material_code,a.order_date
    )
    group by pos_store_id,material_code
),
sc_material as (
    select material_code
    from argo_2.dwd_jxc_material_grading_df
    where ds =max_pt('argo_2.dwd_jxc_material_grading_df')
    and category_name = '蔬菜'  
    group by material_code
)  
select pos_store_id,order_data.material_code,store_name,material_name,
    to_json(order_data) order_data
from order_data
left anti join sc_material
on order_data.material_code = sc_material.material_code
where pos_store_id in ('438BE31CA5D32C1E000163E06628F00A','40590FF86A7CD7B9000163E06628F045','45B63B0BC3D24BA0000163E06011D016')

