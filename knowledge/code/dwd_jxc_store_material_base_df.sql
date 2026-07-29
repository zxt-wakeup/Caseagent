--@exclude_input=argo_2.dwd_jxc_scm_store_material_order_freq_hf

--odps sql 
--********************************************************************--
--create time:2025-09-24 15:58:03
--********************************************************************--
--基础数据   门店物料主数据

-- create table if not EXISTS argo_2.dwd_jxc_store_material_base_df(
--     pos_store_id string comment 'pos门店id',
--     store_code string comment '门店code',
--     store_name string comment '门店名称',
--     material_code string comment '物料code',
--     material_name string comment '物料名称',
--     category_id string comment '类别id',
--     category_name string comment '类别名称',
--     parent_category_id string comment '父类别id',
--     parent_category_name string comment '父类别名称',
--     stock_days bigint comment '库存天数',
--     work_time double comment '',
--     city_code string comment '城市名称',
--     city_name string comment '城市名称',
--     sap_store_id string comment 'sap门店编码',
--     sale_status double comment '营业状态编码',
--     logistic_code string comment '物流code',
--     logistic_name string comment '物流名称',
--     spec string comment '客户商品关系',
--     safe_day string comment '安全库存天数',
--     order_date_source string comment '开货日期来源 1：门店，2：运营-门店，3：运营-分类，4：运营-物料',
--     order_date string comment '门店物料开货日期',
--     customer_code string comment '蜀海门店编码',
--     nation_code string comment '地区编码',
--     nation_name string comment '地区名称',
--     prov_code string comment '省份编码',
--     prov_name string comment '省份名称',
--     sale_status_name string comment '营业状态名称',
--     manager_region_name string comment '大区经理名称'
-- )
-- comment '门店物料主数据'
-- PARTITIONED BY
-- (
--   ds string comment '日期'
-- );


with 
--安全库存天数
safe_day_info as (
    SELECT
        CAST(CAST(matnr AS BIGINT) AS STRING) as material_code, 
        mhdhb as safe_day
    FROM udi.src_chain_mara_df  
    WHERE ds = max_pt('udi.src_chain_mara_df')
    and lvorm <> 'X'
),

--门店物料类别
store_material_category_info as(
    select 
        x.pos_store_id,
        max(shop_name) shop_name,
        x.material_code,
        max(material_name) material_name,
        category_id,
        category_name,
        parent_category_id,
        parent_category_name,
        stock_days,
        work_time,
        order_date_source,
        order_date
    from(
        SELECT  a.shop_id AS pos_store_id
            ,a.shop_name
            ,a.material_code
            ,b.category_id
            ,b.category_name
            ,b.parent_category_id
            ,b.parent_category_name
            ,a.stock_days
            ,a.work_time
        FROM (
            SELECT shop_id,shop_name,material_code,stock_days,work_time
            FROM argo_2.src_jxc_scm_open_goods_shop_material_df
            WHERE ds = MAX_PT('argo_2.src_jxc_scm_open_goods_shop_material_df')
                and deleted = 0
        ) AS a
        LEFT JOIN (
            SELECT  material_code,category_id,category_name,parent_category_id,parent_category_name,creator
                ,create_time,last_modifier,last_modify_time
            FROM argo_2.src_jxc_scm_material_category_rel_df
            WHERE ds = MAX_PT('argo_2.src_jxc_scm_material_category_rel_df')
        ) AS b
        ON a.material_code = b.material_code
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
            where ds = MAX_PT('argo_2.src_jxc_scm_open_goods_shop_category_df')
                and deleted = 0
                and type = 0
        ) as c
        INNER JOIN 
        (
            select material_code,category_id,category_name,parent_category_id,parent_category_name  
            from argo_2.src_jxc_scm_material_category_rel_df 
            where ds = MAX_PT('argo_2.src_jxc_scm_material_category_rel_df')
        ) as d
        ON c.category_id = d.category_id
        WHERE NOT exists(
            SELECT  1
            FROM    argo_2.src_jxc_scm_open_goods_shop_material_df m
            WHERE   ds=MAX_PT('argo_2.src_jxc_scm_open_goods_shop_material_df')
            and     c.shop_id = m.shop_id
            AND     d.material_code = m.material_code
            AND     m.deleted = 0
        ) 
    ) as x
    INNER JOIN  (
        SELECT  *
        FROM argo_2.dwd_jxc_scm_store_material_order_freq_hf
        WHERE ds = MAX_PT('argo_2.dwd_jxc_scm_store_material_order_freq_hf')
    ) q
    ON x.pos_store_id = q.pos_store_id AND x.material_code = q.material_code
    left join
    (
        select *
        from argo_2.dwd_jxc_scm_material_unit_base_df
        where ds = max_pt('argo_2.dwd_jxc_scm_material_unit_base_df')
    ) as z
    on x.material_code = z.material_code
    WHERE NOT EXISTS(
        SELECT  1
        FROM    argo_2.src_jxc_scm_open_goods_shop_material_df Y
        where   ds=MAX_PT('argo_2.src_jxc_scm_open_goods_shop_material_df')
        and     x.pos_store_id = y.shop_id
        AND     x.material_code = y.material_code
        AND     y.black_list_status = 1
        AND     y.deleted = 0
    ) 
    group by 
        x.pos_store_id,
        --shop_name,
        x.material_code,
        category_id,
        category_name,
        parent_category_id,
        parent_category_name,
        stock_days,
        work_time,
        order_date_source,
        order_date
),

--spec
get_df as(
    select 
        b.sap_code AS sap_store_id,
        a.sap_code AS material_code,
        a.source_code,
        a.unit_name,
        a.unit_code,
        NVL(min_quantity,0) AS min_quantity,
        a.business_type,
        sku_properties,
        NVL(GET_JSON_OBJECT(sku_properties,'$.baseProp.storageModeLabel'),"") AS storage_mode_label,
        NVL(GET_JSON_OBJECT(sku_properties,'$.baseProp.jiqDay'),"") AS jiqDay,
        a.tag,
        a.sku_type,
        a.storage_type,
        a.status,
        a.customer_code
    from (
        select *
        from argo_2.ods_sealstock_gyl_t_customer_product_rel_hf
        where ds = max_pt('argo_2.ods_sealstock_gyl_t_customer_product_rel_hf')
    ) a 
    inner join (
        select *
        from udi.src_gyl_t_base_organization_df
        where ds = max_pt('udi.src_gyl_t_base_organization_df')
    ) b 
    ON a.customer_code = b.code 
    inner join (
        select *
        from udi.gyl_t_product_sku_3
        where ds = max_pt('udi.gyl_t_product_sku_3')
        and conversion_sku_id is not null
    ) c 
    on a.source_code = c.source_code  
    WHERE ((status = 1) OR (status = 0 AND business_type = 'ZS')) -- 直送不过滤status状态
),
df_store as (
    select store_code,
        sap_store_id,
        store_name,
        pos_store_id,
        sale_status,
        city_code,
        city_name,
        logistic_code,
        logistic_name,
        customer_code,
        nation_code,
        nation_name,
        prov_code,
        prov_name,
        sale_status_name,
        manager_region_name
    from argo_2.ads_algo_gyl_base_organization_day_df
    where ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
),
df2 as (
    select shop_id as pos_store_id,
        material_code,
        unit_code,
        min_quantity as new_min_quantity,
        supplier_code 
    from udi.src_chain_scm_min_quantity_config 
    where  ds = max_pt('udi.src_chain_scm_min_quantity_config')
    and dr='N' 
    and min_quantity!=0 
    and min_quantity is not NULL 
),
base as (
    select from_json(get_json_object(config_values_json, '$.shopDtos'),'array<string>') as shopDtos,
        from_json(get_json_object(config_values_json, '$.categotyDtos'),'array<string>') as categotyDtos,
        from_json(get_json_object(config_values_json, '$.materialDtos'),'array<string>') as materialDtos,
        get_json_object(config_values_json, '$.priority') as priority,
        get_json_object(config_values_json, '$.effective') as effective,
        get_json_object(config_values_json, '$.deliverymode') as deliverymode,
        get_json_object(config_values_json, '$.suppliers') as suppliers
    from argo_2.src_scm_config_field_value_group_hf
    where ds = max_pt('argo_2.src_scm_config_field_value_group_hf')
        and config_id in (
            select id 
            from argo_2.src_scm_config_field_type_hf 
            where ds = max_pt("argo_2.src_scm_config_field_type_hf")
                and config_code='specifysuppliers'
        )
    and status = 0
    and  get_json_object(config_values_json, '$.status') = '0'
),
split_data as (
    select store_code,
        category_id,
        material_code,
        priority,
        effective,
        deliverymode,
        suppliers
    from base
    LATERAL VIEW explode(shopDtos) t1 as store_code
    LATERAL VIEW explode(categotyDtos) t2 as category_id
    LATERAL VIEW explode(materialDtos) t3 as material_code
),
order_base as (
    SELECT 
        table1.pos_store_id as store_code,
        nvl(table2.store_name,table1.shop_name) shop_name,
        material_code,
        material_name,
        category_name,
        parent_category_name,
        category_id
    FROM 
    (SELECT
        pos_store_id,
        shop_name,
        material_code,
        material_name,
        category_id,
        category_name,
        parent_category_name
        FROM store_material_category_info
    ) table1
    left join(
        select pos_store_id,store_name
        from argo_2.ads_algo_gyl_base_organization_day_df
        where ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
     ) table2
    on table1.pos_store_id = table2.pos_store_id
    GROUP BY  table1.pos_store_id,
        nvl(table2.store_name,table1.shop_name),
        material_code,
        material_name,
        category_name,
        parent_category_name,
        category_id
),
join_data as (
    select t.*,
        a.priority,
        a.deliverymode as deliverymode,
        a.suppliers as suppliers
    from 
        (select *,'1' as tag from split_data) a 
    inner join 
        (select *,'1' as tag from order_base) t 
    on a.tag=t.tag
        and if(TRIM(a.store_code) = '*',TRIM(t.store_code),TRIM(a.store_code)) = TRIM(t.store_code)
        and if(TRIM(a.material_code) = '*',TRIM(t.material_code),TRIM(a.material_code)) = TRIM(t.material_code)
        and if(TRIM(a.category_id) = '*',TRIM(t.category_id),if(TRIM(a.material_code) = '*',TRIM(a.category_id),TRIM(t.category_id))) = TRIM(t.category_id)
),
specifysuppliers as (
    select *
    from (
        select store_code,shop_name,material_code,material_name,category_name,parent_category_name,category_id,
            tag,priority,deliverymode,suppliers, 
            ROW_NUMBER() OVER (PARTITION BY shop_name, material_code ORDER BY priority DESC) AS rn
        from (
            select store_code,shop_name,material_code,material_name,category_name,
                parent_category_name,category_id,tag,priority,deliverymode,suppliers
            from join_data
            GROUP BY store_code,shop_name,material_code,material_name,category_name,
                parent_category_name,category_id,tag,priority,deliverymode,suppliers
        )
    )
    where rn = 1
),
df_supplier as(
    select shop_name as store_name,
        material_code,
        deliverymode as new_business_type,
        code customer_code,
        sap_store_id sap_shop_code
    from specifysuppliers a
    LEFT JOIN 
    df_store b 
    ON a.store_code = b.pos_store_id
    LEFT JOIN 
    (
        select *
        from udi.src_gyl_t_base_organization_df
        where ds = MAX_PT('udi.src_gyl_t_base_organization_df')
    ) c 
    ON b.sap_store_id = c.sap_code
),
inputSpec as (  -- 包含物料可开货单位 及 最小起订量
    SELECT 
        a.sap_store_id,a.material_code,a.source_code,unit_name,a.unit_code,cast(min_quantity as STRING),
        business_type,sku_properties,storage_mode_label,jiqDay,tag,sku_type,storage_type,status,
        b.store_name,b.store_code,cast(nvl(c.new_min_quantity,0) as STRING) as new_min_quantity,
        c.supplier_code,nvl(d.new_business_type,'None') as new_business_type
    FROM 
        get_df a
    INNER JOIN 
        df_store b 
    ON a.sap_store_id = b.sap_store_id
    LEFT JOIN 
        (
            SELECT 
                material_code,
                new_min_quantity,
                supplier_code,
                pos_store_id,
                unit_code
            FROM df2
        ) c 
        ON b.pos_store_id = c.pos_store_id 
            AND a.material_code = c.material_code 
            and a.unit_code=c.unit_code
    LEFT JOIN df_supplier d 
    ON a.customer_code = d.customer_code 
        AND a.material_code = d.material_code
    GROUP BY
        a.sap_store_id,a.material_code,a.source_code,unit_name,a.unit_code,min_quantity,business_type,
        sku_properties,storage_mode_label,jiqDay,tag,sku_type,storage_type,status,b.store_name,
        b.store_code,c.new_min_quantity,c.supplier_code,d.new_business_type
),
inputSpec1 as (  -- 限制zs物料
    select     
        sap_store_id,material_code,source_code,unit_name,unit_code,min_quantity,business_type,sku_properties,
        storage_mode_label,jiqDay,tag,sku_type,storage_type,status,store_name,store_code,new_min_quantity,
        supplier_code,new_business_type 
    from inputSpec 
    where business_type='ZS'
    and   new_business_type <> '物流' -- 剔除强配“物流”的直送物料
),
inputSpec2 as(
    select * from inputSpec1
    UNION 
    select     --- 不存在zs物料的话 取限制条件
        sap_store_id,material_code,source_code,unit_name,unit_code,min_quantity,business_type,sku_properties,
        storage_mode_label,jiqDay,tag,sku_type,storage_type,status,store_name,store_code,new_min_quantity,
        supplier_code,new_business_type 
    from inputSpec a 
    where 
        not EXISTS (
            select 1 
            from inputSpec1 b 
            where a.store_code = b.store_code 
                and a.material_code = b.material_code
        )
        and tag!=2 and status=1
),
inputSpecEnd as(
    select store_code,
        material_code,
        to_json(
            named_struct(
                'spec',COLLECT_LIST(
                    named_struct(
                        'source_code', source_code,
                        'material_unit_name', unit_name,
                        'material_unit_code', unit_code,
                        'min_quantity', min_quantity,
                        'business_type', business_type,
                        'storage_mode_label', storage_mode_label,
                        'tag', tag,
                        'sku_type', sku_type,
                        'storage_type', storage_type,
                        'status', status,
                        'new_business_type', new_business_type,
                        'new_min_quantity', new_min_quantity
                    )
                )
            )
        ) as spec 
    from inputSpec2 
    GROUP BY store_code,material_code
),


--数据初步聚合
material_category_spec as (
    select
        a.pos_store_id pos_store_id,
        a.material_code material_code,
        a.material_name material_name,
        a.shop_name shop_name,
        a.category_id category_id,
        a.category_name category_name,
        a.parent_category_id parent_category_id,
        a.parent_category_name parent_category_name,
        a.stock_days stock_days,
        a.work_time work_time,
        spec.spec spec,
        a.order_date_source order_date_source,
        a.order_date order_date
    from store_material_category_info a
    left join df_store store 
    on a.pos_store_id= store.pos_store_id --门店信息
    left join inputSpecEnd spec -- spec信息
    on store.store_code = spec.store_code and a.material_code = spec.material_code
)

insert overwrite table argo_2.dwd_jxc_store_material_base_df PARTITION (ds='${todayhh}')
select 
    t1.pos_store_id pos_store_id,
    t2.store_code store_code,
    t2.store_name store_name,
    t1.material_code material_code,
    t1.material_name material_name,
    t1.category_id category_id,
    t1.category_name category_name,
    t1.parent_category_id parent_category_id,
    t1.parent_category_name parent_category_name,
    cast(t1.stock_days as bigint) stock_days,
    cast(t1.work_time as DOUBLE) work_time,
    t2.city_code city_code,
    t2.city_name city_name,
    t2.sap_store_id sap_store_id,
    cast(t2.sale_status as DOUBLE) sale_status,
    t2.logistic_code logistic_code,
    t2.logistic_name logistic_name,
    t1.spec spec,
    t3.safe_day safe_day,
    t1.order_date_source,
    t1.order_date,
    t2.customer_code,
    t2.nation_code,
    t2.nation_name,
    t2.prov_code,
    t2.prov_name,
    t2.sale_status_name,
    t2.manager_region_name
from material_category_spec t1
left join
df_store t2
on t1.pos_store_id = t2.pos_store_id
left join
safe_day_info t3
on t1.material_code = t3.material_code
;
