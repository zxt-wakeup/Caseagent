--odps sql 
--********************************************************************--
--创建时间:2025-04-17 17:11:43
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

with table1 as (
    SELECT  x.pos_store_id
        ,x.shop_name
        ,x.material_code
        ,z.material_name
        ,IF(category_id IS NULL,9999,category_id) AS category_id
        ,x.category_name
        ,x.parent_category_id
        ,x.parent_category_name
        ,z.material_base_unit_code
        ,w.unit_name AS material_base_unit_name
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
                        SELECT  shop_id
                                ,shop_name
                                ,material_code
                                ,stock_days
                                ,work_time
                                ,deleted
                        FROM    alg_prd.src_jxc_scm_open_goods_shop_material_df
                        WHERE   ds = MAX_PT('alg_prd.src_jxc_scm_open_goods_shop_material_df')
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
                            FROM    alg_prd.src_jxc_scm_material_category_rel_df
                            WHERE   ds = MAX_PT('alg_prd.src_jxc_scm_material_category_rel_df')
                        ) AS b
            ON      a.material_code = b.material_code
            WHERE   a.deleted = 0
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
            FROM  alg_prd.src_jxc_scm_open_goods_shop_category_df
            where ds = MAX_PT('alg_prd.src_jxc_scm_open_goods_shop_category_df')) as c
            INNER JOIN 
            (
                select material_code,category_id,category_name,parent_category_id,parent_category_name  
            from alg_prd.src_jxc_scm_material_category_rel_df 
            where ds = MAX_PT('alg_prd.src_jxc_scm_material_category_rel_df')) as d
            ON      c.category_id = d.category_id
            WHERE   c.deleted = 0
            AND     c.type = 0
            AND     NOT 
                exists(
                        SELECT  1
                        FROM    alg_prd.src_jxc_scm_open_goods_shop_material_df m
                        WHERE   ds=MAX_PT('alg_prd.src_jxc_scm_open_goods_shop_material_df')
                        and     c.shop_id = m.shop_id
                        AND     d.material_code = m.material_code
                        AND     m.deleted = 0
                    ) 
        ) X
-- INNER JOIN  (
--                 SELECT  *
--                 FROM    alg_prd.ads_scm_order_freq_conf_df
--                 WHERE hs = MAX_PT('alg_prd.ads_scm_order_freq_conf_df')
--             ) q
-- ON      x.pos_store_id = q.pos_store_id
-- AND     x.material_code = q.material_code
LEFT JOIN 
(
    select * from udi.src_scm_material_unit_conversion_df 
 where ds = MAX_PT('udi.src_scm_material_unit_conversion_df')
 ) as z 
-- seal_stock.scm_material_unit_conversion Z
ON      x.material_code = z.material_code
LEFT JOIN 
(
    select * from alg_prd.src_jxc_scm_unit_df
where ds = MAX_PT('alg_prd.src_jxc_scm_unit_df')
) as w
-- seal_stock.scm_unit w
ON      z.material_base_unit_code = w.unit_code
WHERE   
NOT EXISTS(
            SELECT  1
            FROM    alg_prd.src_jxc_scm_open_goods_shop_material_df Y
            where   ds=MAX_PT('alg_prd.src_jxc_scm_open_goods_shop_material_df')
            and     x.pos_store_id = y.shop_id
            AND     x.material_code = y.material_code
            AND     y.black_list_status = 1
            AND     y.deleted = 0
        ) 
GROUP BY x.pos_store_id
         ,x.shop_name
         ,x.material_code
         ,z.material_name
         ,category_id
         ,x.category_name
         ,x.parent_category_id
         ,x.parent_category_name
         ,z.material_base_unit_code
         ,w.unit_name
         ,stock_days
         ,work_time
)

,table2 as (
SELECT
  a.id,
  a.material_group_id,
  a.material_id,
  b.group_code,
  b.group_name,
  a.sap_unit_name,
  a.sap_unit_code,
  a.material_code,
  a.material_name,
  a.ds
 FROM alg_prd.src_jxc_scm_material_group_relation_df a
 left join 
 (select *
from alg_prd.src_jxc_scm_material_group_df
where ds='${today-1}'
and dr = 'N') b
on a.material_group_id=b.id
 WHERE a.ds = '${today-1}' 
 and a.dr='N'
)
,table3 as 
(
    SELECT a.pos_store_id,
        a.shop_name,
        a.material_code,
        a.material_name,
        a.parent_category_name,
        COALESCE(b.group_code, a.material_code) AS materia_group_code,
        b.group_name
from table1 a
LEFT join table2 b
on a.material_code = b.material_code
where b.group_name is not null
GROUP BY a.pos_store_id,
        a.shop_name,
        a.material_code,
        a.material_name,
        a.parent_category_name,
        COALESCE(b.group_code, a.material_code),
        b.group_name

)
,store AS 
(
    SELECT  pos_store_id
            ,store_code
            ,sap_store_id
            ,store_name
            ,code
    FROM    cmdm.dim_pub_store_basic a
    LEFT JOIN   (
                    SELECT  code
                            ,sap_code
                    FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                    WHERE   ds = MAX_PT('udi.ods_supc_gyl_t_base_organization_hh_df')
                    AND     hh = (
                                SELECT  MAX(CAST(hh AS INT))
                                FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                                WHERE   ds = MAX_PT('udi.ods_supc_gyl_t_base_organization_hh_df')
                            ) 
                ) b
    ON      a.sap_store_id = sap_code
    WHERE   ds = MAX_PT('cmdm.dim_pub_store_basic')
    --and store_name = '三亚三店'
)
,result as (
    SELECT a.pos_store_id,
        s.store_code,
        a.shop_name,
        a.material_code,
        a.material_name,
        a.parent_category_name,
        a.materia_group_code,
        a.group_name
from table3 a
left join store s
on a.pos_store_id = s.pos_store_id
)
-- ,order_freq_base AS (
--     select pos_store_id from (
--                 SELECT  shop_id AS pos_store_id
--                     --,config_date
--                 FROM    alg_prd.src_scm_order_goods_shop_forecast_frequency_df 
--                 WHERE   hs = '${todayhh}'
--                 AND config_date >= TO_DATE('${today}','yyyymmdd')
--                 GROUP BY shop_id
--         union ALL 
--                         SELECT  shop_id AS pos_store_id
--                 FROM    alg_prd.src_scm_order_goods_shop_frequency_config_df
--                 WHERE   hs = '${todayhh}'
--                 AND STATUS = 1
--                  AND date_time >= TO_DATE('${today}','yyyymmdd')
--         union ALL 
--                 SELECT  shop_id AS pos_store_id
--                 FROM    alg_prd.src_scm_order_goods_shop_category_frequency_config_df
--                 WHERE   hs = '${todayhh}'
--                 AND STATUS = 1
--                  AND date_time >= TO_DATE('${today}','yyyymmdd')
--         UNION ALL
--     --运营配置门店物料级数据
--                 SELECT  
--                     shop_id AS pos_store_id
--                 FROM  alg_prd.src_scm_order_goods_shop_material_frequency_config_df
--                 WHERE hs = '${todayhh}'
--                 AND STATUS = 1
--                     AND date_time >= TO_DATE('${today}','yyyymmdd')
--     )
--     GROUP BY pos_store_id
-- )
,st_mat AS (SELECT x.pos_store_id AS shop_id,-----开货配置店物料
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
INSERT OVERWRITE TABLE alg_prd_dev.ads_algo_yy_config_category_details PARTITION (ds = '${todayhh}')
--,final as (
    select * from result
where EXISTS (
    select 1
    from order_freq 
where result.pos_store_id = order_freq.pos_store_id
and result.material_code = order_freq.material_code
)


;



-- CREATE TABLE IF NOT EXISTS ads_algo_yy_config_category_details(
-- 	pos_store_id STRING COMMENT '门店id',
-- 	 store_code STRING COMMENT '门店编码',
-- 	 store_name STRING COMMENT '门店名称',
-- 	 material_code STRING COMMENT '物料编码',
--      material_name STRING COMMENT '物料名称',
-- 	 parent_category_name STRING COMMENT '一级父项分类',
-- 	 materia_group_code STRING COMMENT '物料集分类数量',
-- 	 group_name STRING COMMENT '物料集分类名称'
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='运营配置的物料种类明细，过滤黑名单后') 
-- LIFECYCLE 36500;




 