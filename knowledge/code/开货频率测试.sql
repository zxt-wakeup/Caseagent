--odps sql 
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
,table1 AS 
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
,table3 as (SELECT pos_store_id,material_code from table1 GROUP BY pos_store_id,material_code)

select count(*) from table3;

,table2 as (
    select pos_store_id,material_code
    from alg_prd.ads_scm_order_freq_conf_df
    where hs=MAX_PT('alg_prd.ads_scm_order_freq_conf_df')
    GROUP BY pos_store_id,material_code
) 

INSERT OVERWRITE TABLE alg_prd_dev.ads_scm_wxy_test PARTITION (ds = '${todayhh}')
SELECT 
    t1.pos_store_id, 
    t1.material_code,
    2 as shop_name,
    1 as material_name
FROM 
    table1 t1
WHERE 
    NOT EXISTS (
        SELECT 1
        FROM 
            table2 t2
        WHERE 
            t1.pos_store_id = t2.pos_store_id
            AND t1.material_code = t2.material_code
    );


