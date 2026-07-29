--@exclude_input=argo_2.src_sealstock_gyl_t_customer_product_rel_hf
--odps sql 
--********************************************************************--
--create time:2025-09-29 15:13:19
--********************************************************************--
create table if not EXISTS argo_2.dwd_jxc_scm_store_material_order_freq_hf(
    pos_store_id string comment '门店id',
    material_code string comment '物料编码'，
    order_date_source string comment '开货日期来源 1：门店，2：运营-门店，3：运营-分类，4：运营-物料',
    order_date string comment '门店物料开货日期'
)comment '门店物料开货频率'
PARTITIONED BY
(
  ds string comment '日期'
);

with st_mat AS (
    SELECT x.pos_store_id AS shop_id,-----开货配置店物料
        x.material_code
    FROM (
        ---单独配置物料
        SELECT
            a.shop_id AS pos_store_id,
            a.material_code
        FROM
            argo_2.src_jxc_scm_open_goods_shop_material_df a
        WHERE a.ds = MAX_PT('argo_2.src_jxc_scm_open_goods_shop_material_df')
            and a.deleted = 0 
        UNION
        ----配置物料分类
        SELECT
            c.shop_id,
            d.material_code
        FROM(
            select *
            from argo_2.src_jxc_scm_open_goods_shop_category_df
            where ds = MAX_PT('argo_2.src_jxc_scm_open_goods_shop_category_df')
                and deleted = 0 
                and type = 0 
         ) c
        INNER JOIN argo_2.src_jxc_scm_material_category_rel_df d 
        ON c.category_id = d.category_id 
            AND d.ds = MAX_PT('argo_2.src_jxc_scm_material_category_rel_df')   
    ) X
    WHERE NOT EXISTS (
        SELECT
            1 
        FROM argo_2.src_jxc_scm_open_goods_shop_material_df y
        WHERE
            x.pos_store_id = y.shop_id 
            AND x.material_code = y.material_code 
            AND y.black_list_status = 1 
            AND y.deleted = 0 
            AND y.ds = MAX_PT('argo_2.src_jxc_scm_open_goods_shop_material_df')
    ) 
    GROUP BY
        x.pos_store_id,
        x.material_code
),
order_freq_base AS
(
    SELECT a.pos_store_id
        ,b.material_code
        ,a.config_date AS date_time
        ,1 AS priority
        ,1 AS open_flag
    FROM (
        SELECT shop_id AS pos_store_id
            ,config_date
            ,1 AS rel
        FROM argo_2.src_scm_order_goods_shop_forecast_frequency_df AS a
        WHERE ds = '${todayhh}'
        AND config_date >= TO_DATE('${today}','yyyymmdd')
        ) AS a
    LEFT JOIN (
        select material_code   
                ,1 AS rel   
        FROM st_mat    
        GROUP BY material_code
    ) AS b
    ON a.rel = b.rel
    UNION ALL
    --运营配置门店级数据
    SELECT  a.pos_store_id
        ,b.material_code
        ,a.date_time
        ,2 AS priority
        ,open_flag
    FROM (
        SELECT  shop_id AS pos_store_id
            ,date_time
            ,open_flag
            ,1 AS rel
        FROM argo_2.src_scm_order_goods_shop_frequency_config_df AS a
        WHERE ds = '${todayhh}'
            AND STATUS = 1
            AND date_time >= TO_DATE('${today}','yyyymmdd')
    ) AS a
    LEFT JOIN (
        select material_code   
                ,1 AS rel   
        FROM st_mat    
        GROUP BY material_code
    ) AS b
    ON a.rel = b.rel
    UNION ALL 
    --运营配置门店分类级数据
    SELECT  a.pos_store_id
        ,b.material_code
        ,a.date_time
        ,3 AS priority
        ,open_flag
    FROM (
        SELECT  shop_id AS pos_store_id
            ,category_id
            ,date_time
            ,open_flag
        FROM argo_2.src_scm_order_goods_shop_category_frequency_config_df AS a
        WHERE ds = '${todayhh}'
            AND STATUS = 1
            AND date_time >= TO_DATE('${today}','yyyymmdd')
    ) AS a
    LEFT JOIN ( 
        select m.material_code,
            n.parent_category_id
        from (
            select material_code 
            FROM st_mat    
            GROUP BY material_code
        ) as m
        left join (
            SELECT  material_code
                ,parent_category_id
            FROM argo_2.src_jxc_scm_material_category_rel_df
            WHERE ds = MAX_PT('argo_2.src_jxc_scm_material_category_rel_df')
            GROUP BY material_code,parent_category_id
        ) as n
        on m.material_code = n.material_code
    ) AS b
    ON a.category_id = b.parent_category_id
    UNION ALL
    --运营配置门店物料级数据
    SELECT  
        shop_id AS pos_store_id
        ,material_code
        ,date_time
        ,4 AS priority
        ,open_flag
    FROM  argo_2.src_scm_order_goods_shop_material_frequency_config_df AS a
    WHERE ds = '${todayhh}'
        AND STATUS = 1
        AND date_time >= TO_DATE('${today}','yyyymmdd')
),
order_freq AS (
    SELECT  
        pos_store_id,material_code
        ,to_json(map_agg(date_time,priority)) AS order_date_source
        ,to_json(collect_set(CAST(date_time AS STRING ))) AS order_date
    FROM (
        SELECT pos_store_id,material_code,TO_CHAR(date_time,'yyyymmdd') AS date_time,priority,open_flag
            ,ROW_NUMBER() OVER (PARTITION BY pos_store_id,material_code,date_time ORDER BY priority DESC ) rn
        FROM    order_freq_base
        WHERE material_code IS NOT NULL
    ) 
    WHERE   rn = 1
    AND open_flag = 1
    GROUP BY pos_store_id,material_code
),
store_base_info as (
--门店数据
    select pos_store_id,
        store_code,
        store_name,
        city_name,
        logistic_code,
        logistic_name,
        sap_store_id
    from argo_2.ads_algo_gyl_base_organization_day_df
    where ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
),
--蜀海门店编码
store_attribute AS (
    SELECT pos_store_id
        ,code
    FROM store_base_info a
    LEFT JOIN (
        SELECT code
            ,sap_code
        FROM udi.src_supc_gyl_t_base_organization_hh_df
        WHERE ds = MAX_PT ('udi.src_supc_gyl_t_base_organization_hh_df')
        AND hh = (
            SELECT  MAX(CAST(hh AS INT))
            FROM udi.src_supc_gyl_t_base_organization_hh_df
            WHERE ds = MAX_PT ('udi.src_supc_gyl_t_base_organization_hh_df')
        ) 
    ) b
    ON      a.sap_store_id = sap_code
    
),
--蜀海可开货物料
customer_product AS (
    SELECT 
        customer_code,sap_code 
    FROM argo_2.ods_sealstock_gyl_t_customer_product_rel_hf
    WHERE ds = MAX_PT ('argo_2.ods_sealstock_gyl_t_customer_product_rel_hf') 
        AND ((status = 1 AND tag!=2)OR (status = 0 AND business_type = 'ZS'))
    GROUP BY 
        customer_code,sap_code
),
--此门店物料蜀海存在
customer_product2 AS (
    SELECT 
        customer_code,sap_code 
    FROM argo_2.ods_sealstock_gyl_t_customer_product_rel_hf 
    WHERE ds = MAX_PT ('argo_2.ods_sealstock_gyl_t_customer_product_rel_hf') 
    GROUP BY 
        customer_code,sap_code
),
--库存或在途不为0 -- 潜在风险 替换物料集读丢
kc AS (
    SELECT shopid AS pos_store_id
        ,material_code
    FROM argo_2.dwd_stock_goods_ontheway_snapshot_hf
    WHERE ds = MAX_PT('argo_2.dwd_stock_goods_ontheway_snapshot_hf')
        AND NVL(onthewaynum,0) > 0
    UNION
    SELECT shop_id AS pos_store_id
        ,material_code
    FROM argo_2.dwd_jxc_seal_stock_scm_inventory_replace_snapshot_hf
    WHERE ds = MAX_PT('argo_2.dwd_jxc_seal_stock_scm_inventory_replace_snapshot_hf')
        AND NVL(surplus_available_stock,0) > 0
),
kc_d as (
    SELECT shopid AS pos_store_id
        ,material_code,NVL(max(onthewaynum),0) onthewaynum
    FROM argo_2.dwd_stock_goods_ontheway_snapshot_hf
    WHERE ds = MAX_PT('argo_2.dwd_stock_goods_ontheway_snapshot_hf')
    group by shopid,material_code
),
zc_d as (
    SELECT shop_id AS pos_store_id
        ,material_code,NVL(max(surplus_available_stock),0) surplus_available_stock
    FROM argo_2.dwd_jxc_seal_stock_scm_inventory_replace_snapshot_hf
    WHERE ds = MAX_PT('argo_2.dwd_jxc_seal_stock_scm_inventory_replace_snapshot_hf')
    group by shop_id,material_code
),
dish_status as (
    select pos_store_id,material_code
    from argo_2.dwd_dish_status_df
    where ds = max_pt('argo_2.dwd_dish_status_df')
    and is_sale = 'Y' and is_delete = 'N'
    group by pos_store_id,material_code 
)

INSERT OVERWRITE TABLE argo_2.dwd_jxc_scm_store_material_order_freq_hf PARTITION (ds = '${todayhh}')
SELECT 
    a.pos_store_id
    ,a.material_code
    ,a.order_date_source
    ,a.order_date 
FROM 
    order_freq a
INNER JOIN 
    store_attribute b
ON a.pos_store_id = b.pos_store_id
LEFT JOIN 
    customer_product AS cu --限制为只取可开货物料
ON  cu.customer_code = b.code
    AND cu.sap_code = a.material_code
LEFT JOIN 
    customer_product2 AS cu2 --限制为可替换物料中在蜀海可开货物料存在
ON  cu2.customer_code = b.code
    AND cu2.sap_code = a.material_code
left join kc_d j
on a.pos_store_id = j.pos_store_id
and a.material_code = j.material_code
left join zc_d k
on a.pos_store_id = k.pos_store_id
and a.material_code = k.material_code
left join dish_status l
on a.pos_store_id = l.pos_store_id
and a.material_code = l.material_code
WHERE --1.运营配置可替换物料
    (
        a.material_code IN 
            (SELECT
                material_code
            FROM argo_2.src_jxc_scm_material_group_relation_df
            WHERE ds = MAX_PT ('argo_2.src_jxc_scm_material_group_relation_df')
            AND dr = 'N'
            GROUP BY material_code
            )
        AND cu2.sap_code IS NOT NULL
    )
    OR --2.开货状态为可开货的物料
        cu.sap_code IS NOT NULL
    OR --3.库存或在途库存不为0的物料
        (EXISTS
            (SELECT 1
            FROM kc
            WHERE a.pos_store_id = kc.pos_store_id
                AND a.material_code = kc.material_code
            )
    )
    OR (
        (NVL(j.onthewaynum,0) = 0 and NVL(k.surplus_available_stock,0) = 0) 
        and 
        l.material_code is not null
    )
;
