--@exclude_input=argo_2.dwd_jxc_scm_material_unit_base_df
--@exclude_input=argo_2.ads_algo_material_recommend_check_df
--@exclude_input=argo_2_dev.dim_jxc_bom_base_df
--@exclude_input=udi.ods_chain_scm_material_category_rel_df
--@exclude_input=argo_2.dwd_jxc_store_material_base_df
--@exclude_input=argo_2.src_jxc_scm_material_group_relation_df
--@exclude_input=argo_2.src_jxc_scm_material_group_df
--@exclude_input=argo_2.ods_sealstock_gyl_t_customer_product_rel_hf
--@exclude_input=argo_2.src_scm_material_configuration_item_df
--@exclude_input=udi.ods_supc_gyl_t_hi_order_item_hh_df
--@exclude_input=udi.manual_feishu_jm_store_mapping
--@exclude_input=udi.ods_supc_gyl_t_base_organization_hh_df
--@exclude_input=argo_2.src_jxc_scm_open_goods_shop_material_df
--@exclude_input=argo_2.src_jxc_scm_open_goods_shop_category_df
--@exclude_input=argo_2.src_jxc_scm_material_category_rel_df
--@exclude_input=argo_2.src_jxc_scm_material_unit_conversion_df
--@exclude_input=argo_2.src_jxc_scm_unit_df
--@exclude_input=argo_2.ads_algo_gyl_base_organization_day_df
--odps sql 
--********************************************************************--
--创建时间:2026-01-14 11:14:03
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
SET odps.sql.type.system.odps2 = true;

WITH 
md AS 
(
    SELECT  store_code
            ,store_old_code
            ,pos_store_id
            ,store_name
            ,NVL(city_code,1) AS city_id
            ,1 AS cou
            ,customer_code
    FROM    argo_2.ads_algo_gyl_base_organization_day_df
    WHERE   ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
    AND     nation_code = 'CHN'
),
store_material_base AS 
(
    SELECT pos_store_id,material_code,max(material_name) material_name
    FROM argo_2.dim_jxc_bom_base_df
    WHERE ds = '${bizdate}' 
    GROUP BY pos_store_id,material_code
)
,material_category AS 
(
    SELECT  material_code
            ,category_id
            ,category_name
            ,parent_category_id
            ,parent_category_name
    FROM    udi.ods_chain_scm_material_category_rel_df 
    WHERE   ds = MAX_PT('udi.ods_chain_scm_material_category_rel_df')
)
,store_material_open_goods AS 
(
    SELECT  pos_store_id,material_code
    FROM    argo_2.dwd_jxc_store_material_base_df
    WHERE   ds = MAX_PT('argo_2.dwd_jxc_store_material_base_df')
)
-- 物料集信息
,material_group as (
    SELECT  material_code
            ,MAX(material_group_id) AS material_replace_code
    FROM    argo_2.src_jxc_scm_material_group_relation_df
    WHERE   ds = MAX_PT('argo_2.src_jxc_scm_material_group_relation_df')
    AND     dr = 'N'
    GROUP BY material_code
) 
,bom_mt AS (
    SELECT
        a.material_code,MAX(b.group_name) AS group_name
    FROM argo_2.src_jxc_scm_material_group_relation_df AS a
    JOIN argo_2.src_jxc_scm_material_group_df AS b
        ON a.material_group_id = b.id
        AND b.ds = MAX_PT('argo_2.src_jxc_scm_material_group_df')
    WHERE a.ds = MAX_PT ('argo_2.src_jxc_scm_material_group_relation_df')
    AND a.dr = 'N'
    GROUP BY a.material_code
)
,customer_product AS 
(
    SELECT 
        customer_code,sap_code FROM argo_2.ods_sealstock_gyl_t_customer_product_rel_hf 
        WHERE ds = MAX_PT ('argo_2.ods_sealstock_gyl_t_customer_product_rel_hf') 
        AND ((status = 1 AND tag!=2) OR (status = 0 AND business_type = 'ZS'))
    GROUP BY 
        customer_code,sap_code
)
,zs_type AS 
(
    SELECT 
        customer_code,sap_code FROM argo_2.ods_sealstock_gyl_t_customer_product_rel_hf 
        WHERE ds = MAX_PT ('argo_2.ods_sealstock_gyl_t_customer_product_rel_hf')  
        AND storage_type = 'RCKH' and business_type='ZS'
    GROUP BY 
        customer_code,sap_code
)
,config_status AS (
    SELECT material_code AS sap_code,1 AS task_config_status
    FROM argo_2.src_scm_material_configuration_item_df
    WHERE ds = MAX_PT('argo_2.src_scm_material_configuration_item_df')
    AND config_type='BRAND' 
    AND config_value="111"
    AND dr="N"
    GROUP BY material_code
)
,recent_open as
(
    SELECT 
        material_code,pos_store_id,
        MAX(TO_CHAR(create_time,'yyyymmdd')) recent_open_day
    from (
        SELECT 
            a.sap_product_code as material_code, 
            a.customer_code,
            a.create_time,
            b.pos_store_id,
            b.store_code
        FROM (
                SELECT 
                    order_code,
                    sap_product_code,
                    customer_code,
                    create_time
                FROM 
                    udi.ods_supc_gyl_t_hi_order_item_hh_df
                WHERE 
                    ds = MAX_PT('udi.ods_supc_gyl_t_hi_order_item_hh_df')
                    AND hh = (
                            SELECT  MAX(CAST(hh AS INT))
                            FROM    udi.ods_supc_gyl_t_hi_order_item_hh_df
                            WHERE   ds = MAX_PT('udi.ods_supc_gyl_t_hi_order_item_hh_df')
                            ) 
                GROUP BY 
                    order_code,
                    sap_product_code,
                    customer_code,
                    create_time
            ) a
        left join (
            SELECT   pos_store_id
                    ,store_code
                    ,sap_store_id
                    ,store_name
                    ,customer_code as code
            FROM    argo_2.ads_algo_gyl_base_organization_day_df
            WHERE   ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
        ) b
        on a.customer_code = b.code
    )t 
    WHERE pos_store_id IS NOT NULL 
    GROUP BY material_code,pos_store_id
)
-- 智能开货店物料
,tb AS 
(
    SELECT  x.pos_store_id
            ,x.material_code
    FROM    (
                ---单独配置物料
                SELECT  a.shop_id AS pos_store_id
                        ,a.shop_name
                        ,a.material_code
                FROM    argo_2.src_jxc_scm_open_goods_shop_material_df a
                WHERE   a.deleted = 0
                AND     a.ds = MAX_PT('argo_2.src_jxc_scm_open_goods_shop_material_df')
                UNION ----配置物料分类
                SELECT  c.shop_id
                        ,c.shop_name
                        ,d.material_code
                FROM    argo_2.src_jxc_scm_open_goods_shop_category_df c
                INNER JOIN argo_2.src_jxc_scm_material_category_rel_df d
                ON      c.category_id = d.category_id
                AND     d.ds = MAX_PT('argo_2.src_jxc_scm_material_category_rel_df')
                WHERE   c.deleted = 0
                AND     c.type = 0
                AND     c.ds = MAX_PT('argo_2.src_jxc_scm_open_goods_shop_category_df')
            ) X
    LEFT JOIN argo_2.src_jxc_scm_material_unit_conversion_df z
    ON      x.material_code = z.material_code
    AND     z.ds = MAX_PT('argo_2.src_jxc_scm_material_unit_conversion_df')
    LEFT JOIN argo_2.src_jxc_scm_unit_df w
    ON      z.material_base_unit_code = w.unit_code
    AND     w.ds = MAX_PT('argo_2.src_jxc_scm_unit_df')
    WHERE   NOT EXISTS(
                SELECT  1
                FROM    argo_2.src_jxc_scm_open_goods_shop_material_df y
                WHERE   x.pos_store_id = y.shop_id
                AND     x.material_code = y.material_code
                AND     y.black_list_status = 1
                AND     y.deleted = 0
                AND     y.ds = MAX_PT('argo_2.src_jxc_scm_open_goods_shop_material_df')
            )     
    GROUP BY x.pos_store_id
             ,x.material_code
)
,available_stock AS (
    SELECT 
        a.pos_store_id,a.material_code,
        max(round((a.available_stock+nvl(b.real_ship_num_base,0)),4)) as available_stock
    FROM (
        -- SELECT 
        --     store_code
        --     ,pos_store_id 
        --     ,material_code
        --     ,if(surplus_available_stock<0,0,surplus_available_stock) AS surplus_available_stock
        --     ,ds,material_unit_code
        -- FROM 
        --     argo_2.dwd_stock_goods_inventory_snapshot_di
        -- WHERE 
        --     ds = concat('${today}','08') and pos_store_id is not NULL
        SELECT pos_store_id,material_code,if(available_stock>0,available_stock,0) available_stock
        FROM (
            SELECT shop_id as pos_store_id,shop_name,material_code,material_name,change_amount,change_type,change_time
                ,TO_CHAR(create_time,'yyyymmdd') AS change_date,surplus_available_stock,material_unit,material_unit_code
                ,round((surplus_available_stock - nvl(seal_order_lock_inventory, 0) -nvl(refund_lock_inventory, 0)),3) as available_stock
                ,ROW_NUMBER() OVER (PARTITION BY shop_id,material_code ORDER BY change_time DESC) AS rn
            FROM 
                udi.src_chain_scm_material_change_record_hi
            WHERE ds ='${bizdate}'
                and TO_CHAR(change_time,'yyyymmdd')='${bizdate}'
        )t WHERE rn=1  
        
    )a 
    LEFT JOIN (
        SELECT 
            d.pos_store_id,b.sap_product_code as material_code
            ,sum(real_ship_num* unit_molecule/unit_denominator) AS real_ship_num_base
        FROM 
            (SELECT  
                order_code,customer_code,create_time,receiver_time,product_num,TO_CHAR(create_time,'yyyymmdd') AS create_day
            FROM udi.ods_supc_gyl_t_hi_order_hh_df 
            WHERE ds= MAX_PT ('udi.ods_supc_gyl_t_hi_order_hh_df')
                and TO_CHAR(receiver_time,'yyyymmdd')='${today}'
                -- and HOUR(receiver_time)>=8 
                and HOUR(receiver_time)<=${hour}
            and order_status <> 'cancel'
            GROUP BY order_code,customer_code,create_time,receiver_time,product_num
            ) a 
        INNER JOIN 
            (SELECT  
                order_code,sap_product_code,cast(real_ship_num as DOUBLE),unit_no
            FROM  udi.ods_supc_gyl_t_hi_order_item_hh_df 
            WHERE ds= MAX_PT ('udi.ods_supc_gyl_t_hi_order_item_hh_df')
            and item_status <> 'cancel' and real_ship_num>0
            and TO_CHAR(last_modifier_time,'yyyymmdd')='${today}'
            GROUP BY order_code,sap_product_code,real_ship_num,unit_no
            ) b 
        ON a.order_code = b.order_code
        LEFT JOIN (
            SELECT 
                material_unit_code,material_unit_name,material_code,unit_denominator,unit_molecule
            FROM argo_2.dwd_jxc_scm_material_unit_base_df
            WHERE ds = '${bizdate}'
        ) c on b.unit_no = c.material_unit_code and b.sap_product_code=c.material_code
        LEFT JOIN (
                SELECT  pos_store_id,customer_code
                FROM    argo_2.ads_algo_gyl_base_organization_day_df
                WHERE   ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
            )d ON a.customer_code=d.customer_code
        LEFT JOIN (
            SELECT 
                a.shop_id,a.material_code,final_date, SUBSTR(ds,1,8) check_day
            FROM 
                argo_2.ads_algo_material_recommend_check_df a
            WHERE ds >= concat(TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-7,'dd'),'yyyymmdd') ,'11')
            GROUP BY a.shop_id,a.material_code,final_date,SUBSTR(ds,1,8)
        )e ON d.pos_store_id=e.shop_id and b.sap_product_code=e.material_code and e.check_day=a.create_day
        GROUP BY d.pos_store_id,b.sap_product_code
    )b ON a.material_code=b.material_code AND a.pos_store_id=b.pos_store_id
    GROUP BY a.pos_store_id,a.material_code
)
,recent_date as(
    WITH store AS (
        SELECT 
                store_code,store_name,pos_store_id,
                sap_store_id
                ,customer_code as code
                ,city_name
            FROM argo_2.ads_algo_gyl_base_organization_day_df
            where ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
        ),
        table1 AS (
            select customer_code,unit_no,sap_product_code,delivery_date,sum(real_ship_num_sum) as real_ship_num_sum from (
            SELECT 
                t.order_code,t.customer_code,REPLACE(SUBSTR(t.delivery_date,1,10),'-','') delivery_date,t.unit_no,
                t.sap_product_code,t.arrival_period,
                SUM(t.real_ship_num) AS real_ship_num_sum
            FROM (
                SELECT 
                    b.order_code,b.customer_code,b.delivery_date,a.unit_no,
                    a.sap_product_code,a.arrival_period,a.real_ship_num 
                FROM (
                    SELECT 
                        order_code,sap_product_code,
                        sum(NVL(real_ship_num, order_num)) AS real_ship_num, 
                        unit_no,arrival_period
                    FROM udi.ods_supc_gyl_t_hi_order_item_hh_df
                    WHERE 
                        ds = ${today}
                        AND hh = '9'
                        and item_status <> 'cancel'
                    GROUP BY order_code,sap_product_code,unit_no,arrival_period
                ) a
                INNER JOIN (
                    SELECT 
                        order_code,customer_code,delivery_date
                    FROM udi.ods_supc_gyl_t_hi_order_hh_df
                    WHERE ds = ${today}
                        AND hh = '9'
                        AND TO_CHAR(delivery_date, 'yyyymmdd') < ${today}
                ) b
                ON a.order_code = b.order_code
            ) t
            GROUP BY 
                t.order_code,
                t.customer_code,
                t.delivery_date,
                t.unit_no,
                t.sap_product_code,
                t.arrival_period     
            )
            GROUP BY  customer_code,unit_no,sap_product_code,delivery_date
        )
        ,
        ranked_data AS (
            SELECT *,
                ROW_NUMBER() OVER (
                    PARTITION BY customer_code,sap_product_code
                    ORDER BY delivery_date  DESC 
                ) AS rn
            FROM table1
        )

        -- 筛选出每个分组内 rn 为 1 的记录，即距离当天最近的 delivery_date 那组数据
        ,t2 as (
            SELECT 
                customer_code,
                delivery_date,
                unit_no,
                sap_product_code,
                real_ship_num_sum
            FROM ranked_data
            WHERE rn = 1
        )
        ,table3 as (
            SELECT 
                t2.customer_code,
                t2.delivery_date,
                t2.unit_no,
                t2.sap_product_code,
                t2.real_ship_num_sum,
                s.pos_store_id,
                s.store_code,
                s.store_name
            from t2 
            left join store s
            on t2.customer_code = s.code
            where s.code is not null
        )
        ,table4 AS (  --读取基本单位数据
            SELECT  DISTINCT material_code -- 物料编码
                ,material_name -- 物料名称
                ,material_base_unit_code -- 物料基本单位
                ,material_base_unit_name AS unit_name -- 物料基本单位名称
                ,material_unit_code -- 物料开货单位编码
                ,unit_denominator -- 开货单位转基本单位分母
                ,unit_molecule -- 开货单位转基本单位分子
            FROM argo_2.dwd_jxc_scm_material_unit_base_df
            WHERE ds = MAX_PT('argo_2.dwd_jxc_scm_material_unit_base_df')
        ),
        recent_delivery_df as (
            SELECT  
                t3.customer_code
                ,t3.delivery_date as recent_delivery_date
                ,t3.sap_product_code as material_code
                ,t3.pos_store_id
                ,t3.store_code
                ,cast(nvl(t3.real_ship_num_sum*t4.unit_molecule/t4.unit_denominator,0)AS DOUBLE) as recent_ship_num
                ,t3.unit_no
                ,t4.unit_name
            FROM table3 t3  
            left join table4 t4
            on t3.sap_product_code=t4.material_code
                and t3.unit_no = t4.material_unit_code
        )

    select material_code,
        pos_store_id,
        store_code,
        replace(SUBSTR(recent_delivery_date,1,10),'-','') as recent_delivery_date,
        recent_ship_num
    from recent_delivery_df
)


INSERT OVERWRITE TABLE argo_2.dim_jxc_store_material_base_df PARTITION (ds = '${bizdate}')
SELECT  
    a.pos_store_id
    ,md.store_code
    ,md.store_name
    ,a.material_code
    ,a.material_name
    ,b.parent_category_name                                                          -- 一级物料分类
    ,b.category_name                                                                 -- 二级物料分类
    ,IF(tb.material_code IS NOT NULL,'是','否') AS if_open                           -- 是否智能开货物料
    ,if(material_group.material_code is not null,'是','否') if_replace_open          -- 是否配置替换物料集
    ,bom_mt.group_name AS bom_list                                  -- 替换物料集信息
    ,IF(cu.sap_code is not null,'是','否')  is_open_material         -- 蜀海是否可开货
    ,IF(zs_type.sap_code IS NOT NULL,'是','否') AS direct_delivery_open_status -- 直送是否可开货
    ,IF(cs.task_config_status = 1,'是','否') AS task_config_status             -- 是否可加入智能物料
    ,recent_open.recent_open_day                                    -- 最近开货日
    ,IF(EXISTS (
            SELECT 1 
            FROM argo_2.src_jxc_scm_open_goods_shop_material_df y
            JOIN argo_2.ads_algo_gyl_base_organization_day_df AS st
              ON y.shop_id = st.pos_store_id
             AND st.ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df') 
            WHERE st.pos_store_id = a.pos_store_id 
              AND a.material_code = y.material_code 
              AND y.black_list_status = 1 
              AND y.deleted = 0 
              AND y.ds = MAX_PT('argo_2.src_jxc_scm_open_goods_shop_material_df')
            ),'是','否'
    ) AS is_blacklist                                             -- 是否黑名单物料
    ,IF(EXISTS(
            SELECT 1 
            FROM argo_2.src_scm_material_configuration_item_df AS xlt
            WHERE xlt.ds = MAX_PT('argo_2.src_scm_material_configuration_item_df')
            AND a.material_code = xlt.material_code
            AND xlt.dr = 'N' and xlt.config_type = 'LABEL'
            AND xlt.config_value = 'WASTAGE'
            ),'是','否'
    ) AS is_clutter                                               -- 小料台物料
    ,available_stock.available_stock --今日可用库存
    ,recent_date.recent_ship_num  --最近一次开货的交货日期对应的订单数量
    ,recent_date.recent_delivery_date --最近一次开货的交货日期

FROM store_material_base a
LEFT JOIN md ON a.pos_store_id=md.pos_store_id
LEFT JOIN material_category b ON a.material_code = b.material_code
LEFT JOIN store_material_open_goods c ON a.pos_store_id = c.pos_store_id AND a.material_code = c.material_code
LEFT JOIN bom_mt ON a.material_code = bom_mt.material_code
LEFT JOIN customer_product cu ON cu.customer_code = md.customer_code AND cu.sap_code = a.material_code 
LEFT JOIN zs_type ON zs_type.customer_code = md.customer_code AND zs_type.sap_code = a.material_code 
LEFT JOIN config_status AS cs ON cs.sap_code = a.material_code 
LEFT JOIN recent_open ON recent_open.material_code=a.material_code and recent_open.pos_store_id=a.pos_store_id
LEFT JOIN material_group ON a.material_code = material_group.material_code
LEFT JOIN tb ON a.material_code = tb.material_code AND a.pos_store_id=tb.pos_store_id
LEFT JOIN available_stock ON a.pos_store_id=available_stock.pos_store_id and a.material_code=available_stock.material_code
LEFT JOIN recent_date ON a.pos_store_id=recent_date.pos_store_id and a.material_code=recent_date.material_code

-- WHERE   a.material_code IN ('3728213','1001349')
-- AND     a.pos_store_id IN ('4846199C57741771000163E32A492034','6D3C9D38FBE4FB430000000000000007')
;

-- DROP table dim_jxc_store_material_base_df;
-- CREATE TABLE IF NOT EXISTS dim_jxc_store_material_base_df(
-- 	pos_store_id STRING COMMENT '门店POS ID',
-- 	store_code STRING COMMENT '门店编码',
-- 	store_name STRING COMMENT '门店名称',
-- 	material_code STRING COMMENT '物料编码',
-- 	material_name STRING COMMENT '物料名称',
--  parent_category_name STRING COMMENT '一级类目名称',
--  category_name STRING COMMENT '二级类目名称',
-- 	if_open STRING COMMENT '是否智能开货物料',
-- 	if_replace_open STRING COMMENT '是否配置替换物料集',
-- 	bom_list STRING COMMENT '替换物料集信息',
-- 	is_open_material STRING COMMENT '蜀海是否可开货',
-- 	direct_delivery_open_status STRING COMMENT '直送是否可开货',
-- 	task_config_status STRING COMMENT '是否可加入智能物料',
-- 	recent_open_day STRING COMMENT '最近开货日',
-- 	is_blacklist STRING COMMENT '是否黑名单物料',
-- 	is_clutter STRING COMMENT '小料台物料'
-- ) 
-- COMMENT '进销存门店物料基础信息维度表'
-- PARTITIONED BY (ds STRING COMMENT '日期分区'); 
