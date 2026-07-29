--odps sql 
--********************************************************************--
--创建时间:20240513
--创建者:刘杰
--所属主题：(进销存)
--功能说明：（新版开货频率）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
SET odps.sql.type.system.odps2 = true
;
--门店配置影响日期
with st_mat AS (SELECT x.pos_store_id AS shop_id,-----开货配置店物料
                x.shop_name,
                x.material_code,
                z.material_name
                FROM
                    (
                    ---单独配置物料
                    SELECT
                        a.shop_id AS pos_store_id,
                        a.shop_name,
                        a.material_code
                    FROM
                        alg_prd.src_jxc_scm_open_goods_shop_material_df a
                    WHERE
                        a.deleted = 0 
                        AND a.ds = MAX_PT('alg_prd.src_jxc_scm_open_goods_shop_material_df')
                    UNION
                    ----配置物料分类
                    SELECT
                        c.shop_id,
                        c.shop_name,
                        d.material_code
                    FROM
                        alg_prd.src_jxc_scm_open_goods_shop_category_df c
                        INNER JOIN alg_prd.src_jxc_scm_material_category_rel_df d 
                                ON c.category_id = d.category_id 
                            AND d.ds = MAX_PT('alg_prd.src_jxc_scm_material_category_rel_df')
                    WHERE c.deleted = 0 
                        AND c.type = 0 
                        AND c.ds = MAX_PT('alg_prd.src_jxc_scm_open_goods_shop_category_df')
                    ) X
                    --INNER JOIN ( SELECT * FROM alg_prd.ads_jxc_scm_open_new_cycle_configuration_df
                    --                    WHERE ds = MAX_PT('alg_prd.ads_jxc_scm_open_new_cycle_configuration_df')
                    --            ) q ON x.pos_store_id = q.pos_store_id 
                    --AND x.material_code = q.material_code
                    LEFT JOIN alg_prd.src_jxc_scm_material_unit_conversion_df z
                            ON x.material_code = z.material_code
                        AND z.ds = MAX_PT('alg_prd.src_jxc_scm_material_unit_conversion_df')
                    LEFT JOIN alg_prd.src_jxc_scm_unit_df w 
                            ON z.material_base_unit_code = w.unit_code 
                        AND w.ds = MAX_PT('alg_prd.src_jxc_scm_unit_df')
                WHERE
                    NOT EXISTS (
                            SELECT
                                1 
                            FROM
                                alg_prd.src_jxc_scm_open_goods_shop_material_df y
                            WHERE
                                x.pos_store_id = y.shop_id 
                                AND x.material_code = y.material_code 
                                AND y.black_list_status = 1 
                                AND y.deleted = 0 
                                AND y.ds = MAX_PT('alg_prd.src_jxc_scm_open_goods_shop_material_df')
                                ) 
                GROUP BY
                    x.pos_store_id,
                    x.shop_name,
                    x.material_code,
                    z.material_name
),
order_freq_base AS
    (SELECT  a.pos_store_id
            ,b.material_code
            ,a.config_date AS date_time
            ,1 AS priority
            ,1 AS open_flag
    FROM    (
                SELECT  shop_id AS pos_store_id
                        ,config_date
                        ,1 AS rel
                FROM    alg_prd.src_scm_order_goods_shop_forecast_frequency_df AS a
                WHERE   hs = '${todayhh}'
                AND config_date >= TO_DATE('${today}','yyyymmdd')
            ) AS a
    LEFT JOIN   (
                    select material_code   
                            ,1 AS rel   
                    FROM st_mat    
                    GROUP BY material_code
                    -- SELECT  material_code
                    --         ,1 AS rel
                    -- FROM    udi.ods_chain_scm_material_category_rel_df
                    -- WHERE   ds = MAX_PT('udi.ods_chain_scm_material_category_rel_df')
                    -- AND parent_category_name <> '杂货'
                    -- GROUP BY material_code
                ) AS b
    ON      a.rel = b.rel
    UNION ALL
    --运营配置门店级数据
    SELECT  a.pos_store_id
            ,b.material_code
            ,a.date_time
            ,2 AS priority
            ,open_flag
    FROM    (
                SELECT  shop_id AS pos_store_id
                        ,date_time
                        ,open_flag
                        ,1 AS rel
                FROM    alg_prd.src_scm_order_goods_shop_frequency_config_df AS a
                WHERE   hs = '${todayhh}'
                AND STATUS = 1
                 AND date_time >= TO_DATE('${today}','yyyymmdd')
            ) AS a
    LEFT JOIN   (
                    select material_code   
                            ,1 AS rel   
                    FROM st_mat    
                    GROUP BY material_code
                    -- SELECT  material_code
                    --         ,1 AS rel
                    -- FROM    udi.ods_chain_scm_material_category_rel_df
                    -- WHERE   ds = MAX_PT('udi.ods_chain_scm_material_category_rel_df')
                    -- AND parent_category_name <> '杂货'
                    -- GROUP BY material_code
                ) AS b
    ON      a.rel = b.rel
    UNION ALL 
    --运营配置门店分类级数据
    SELECT  a.pos_store_id
            ,b.material_code
            ,a.date_time
            ,3 AS priority
            ,open_flag
    FROM    (
                SELECT  shop_id AS pos_store_id
                        ,category_id
                        ,date_time
                        ,open_flag
                FROM    alg_prd.src_scm_order_goods_shop_category_frequency_config_df AS a
                WHERE   hs = '${todayhh}'
                AND STATUS = 1
                 AND date_time >= TO_DATE('${today}','yyyymmdd')
            ) AS a
    LEFT JOIN   ( select m.material_code,
                        n.parent_category_id

                    from (
                    select material_code   
                            ,1 AS rel   
                    FROM st_mat    
                    GROUP BY material_code) as m
                    left join (
                     SELECT  material_code
                            ,parent_category_id
                    FROM    udi.ods_chain_scm_material_category_rel_df
                    WHERE   ds = MAX_PT('udi.ods_chain_scm_material_category_rel_df')
                    GROUP BY material_code,parent_category_id
                    ) as n
                    on m.material_code = n.material_code
                    -- SELECT  material_code
                    --         ,parent_category_id
                    -- FROM    udi.ods_chain_scm_material_category_rel_df
                    -- WHERE   ds = MAX_PT('udi.ods_chain_scm_material_category_rel_df')
                    -- GROUP BY material_code,parent_category_id
                ) AS b
    ON      a.category_id = b.parent_category_id
    UNION ALL
    --运营配置门店物料级数据
    SELECT  
        shop_id AS pos_store_id
        ,material_code
        ,date_time
        ,4 AS priority
        ,open_flag
    FROM  alg_prd.src_scm_order_goods_shop_material_frequency_config_df AS a
    WHERE hs = '${todayhh}'
    AND STATUS = 1
     AND date_time >= TO_DATE('${today}','yyyymmdd')
    )
,order_freq AS 
    (SELECT  
        pos_store_id,material_code
        ,to_json(map_agg(date_time,priority)) AS order_date_source
        ,to_json(collect_set(CAST(date_time AS STRING ))) AS order_date
    FROM    (
                SELECT  pos_store_id,material_code,TO_CHAR(date_time,'yyyymmdd') AS date_time,priority,open_flag
                        ,ROW_NUMBER() OVER (PARTITION BY pos_store_id,material_code,date_time ORDER BY priority DESC ) rn
                FROM    order_freq_base
                WHERE material_code IS NOT NULL
            ) 
    WHERE   rn = 1
    AND open_flag = 1
    -- AND TO_DATE(date_time,'yyyymmdd') >= TO_DATE('${today}','yyyymmdd')
    -- AND TO_DATE(date_time,'yyyymmdd') <= DATEADD(TO_DATE('${today}','yyyymmdd'),2,'mm')
    GROUP BY pos_store_id,material_code
    )
--蜀海门店编码
,store_attribute AS 
    (SELECT  pos_store_id
            ,code
    FROM    cmdm.dim_pub_store_basic a
    LEFT JOIN   (
                    SELECT  code
                            ,sap_code
                    FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                    WHERE   ds = MAX_PT ('udi.ods_supc_gyl_t_base_organization_hh_df')
                    AND     hh = (
                                SELECT  MAX(CAST(hh AS INT))
                                FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                                WHERE   ds = MAX_PT ('udi.ods_supc_gyl_t_base_organization_hh_df')
                            ) 
                ) b
    ON      a.sap_store_id = sap_code
    WHERE   ds = MAX_PT('cmdm.dim_pub_store_basic')
    
    )
--蜀海可开货物料
,customer_product AS 
    (SELECT 
        customer_code,sap_code 
        FROM alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf 
        WHERE ds = MAX_PT ('alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf') 
        AND ((status = 1 AND tag!=2)OR (status = 0 AND business_type = 'ZS'))

    GROUP BY 
        customer_code,sap_code
    )
--此门店物料蜀海存在
,customer_product2 AS 
    (SELECT 
        customer_code,sap_code FROM alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf 
        WHERE ds = MAX_PT ('alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf') 
    GROUP BY 
        customer_code,sap_code
    )
--库存或在途不为0 -- 潜在风险 替换物料集读丢
,kc AS 
    (SELECT shopid AS pos_store_id
        ,material_code
    FROM alg_prd.dws_stock_goods_ontheway_snapshot_hh_df
    WHERE ds = MAX_PT('alg_prd.dws_stock_goods_ontheway_snapshot_hh_df')
    AND NVL(onthewaynum,0) > 0
    UNION
    SELECT shop_id AS pos_store_id
        ,material_code
    FROM alg_prd.dwd_seal_stock_scm_inventory_snapshot_replace_df
    WHERE ds = MAX_PT('alg_prd.dwd_seal_stock_scm_inventory_snapshot_replace_df')
    AND NVL(surplus_available_stock,0) > 0)
,kc_d as (
    SELECT shopid AS pos_store_id
        ,material_code,NVL(max(onthewaynum),0) onthewaynum
    FROM alg_prd.dws_stock_goods_ontheway_snapshot_hh_df
    WHERE ds = MAX_PT('alg_prd.dws_stock_goods_ontheway_snapshot_hh_df')
    group by shopid,material_code
)
,zc_d as (
    SELECT shop_id AS pos_store_id
        ,material_code,NVL(max(surplus_available_stock),0) surplus_available_stock
    FROM alg_prd.dwd_seal_stock_scm_inventory_snapshot_replace_df
    WHERE ds = MAX_PT('alg_prd.dwd_seal_stock_scm_inventory_snapshot_replace_df')
    group by shop_id,material_code
)
,dish_status as (
    select b.pos_store_id,a.material_code
    from (
        select store_code,material_code
        from alg_prd.dwd_dish_status_df
        where ds = max_pt('alg_prd.dwd_dish_status_df')
        and is_sale = 'Y' and is_delete = 'N'
        group by store_code,material_code
    ) a
    left join cmdm.dim_pub_store_basic_lite b
    on a.store_code = b.store_code
    and b.ds = max_pt('cmdm.dim_pub_store_basic_lite')
    where b.pos_store_id is not null
)

INSERT OVERWRITE TABLE alg_prd.ads_scm_order_freq_conf_df PARTITION (hs = '${todayhh}')
SELECT 
    UUID() AS data_id
    ,a.pos_store_id
    ,a.material_code
    ,a.order_date_source
    ,a.order_date 
    ,GETDATE()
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
WHERE 
    ( --1.运营配置可替换物料
        (a.material_code IN 
                        (SELECT
                            material_code
                        FROM alg_prd.src_jxc_scm_material_group_relation_df
                        WHERE ds = MAX_PT ('alg_prd.src_jxc_scm_material_group_relation_df')
                        AND dr = 'N'
                        GROUP BY material_code
                        )
        AND cu2.sap_code IS NOT NULL
        )
    OR --2.开货状态为可开货的物料
        (cu.sap_code IS NOT NULL
        )
    OR --3.库存或在途库存不为0的物料
        (EXISTS(SELECT 1
                 FROM kc
                WHERE a.pos_store_id = kc.pos_store_id
                  AND a.material_code = kc.material_code
                )
        )
    or (
        (NVL(j.onthewaynum,0) = 0 and NVL(k.surplus_available_stock,0) = 0) 
        and 
        l.material_code is not null
    )
    )
;
