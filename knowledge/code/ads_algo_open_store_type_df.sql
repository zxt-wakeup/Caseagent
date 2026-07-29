--@exclude_input=udi.ods_chain_scm_material_category_rel_df
--@exclude_input=udi.src_chain_scm_inventory_count_details_time11_df
--@exclude_input=argo_2.dwd_jxc_store_material_base_df
--odps sql 
--********************************************************************--
--创建时间:2025-12-29 17:21:24
--创建者:李杰-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

-- CREATE TABLE IF NOT EXISTS argo_2.ads_algo_open_store_type_df(
-- 	shop_id STRING COMMENT '门店id',
-- 	 store_code STRING COMMENT '门店编码',
-- 	 material_code STRING COMMENT '物料编码',
-- 	 material_name STRING COMMENT '物料名称',
-- 	 parent_category_name STRING,
-- 	 open_store_type STRING COMMENT '物料加入智能开货方式',
-- 	 days_since_inventory STRING COMMENT '最近盘点距开货日天数',
-- 	 days_since_opengoods STRING COMMENT '物料加入智能开货天数',
-- 	 recent_open_days STRING COMMENT '最近开货日距开货日天数'
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='物料加入智能开货方式,距开货日天数') 
-- LIFECYCLE 36500;

with table1 as (SELECT 
        shop_id,
        material_code,
        operate_status,
        approve_time,
        open_store_type
    FROM (
        SELECT 
            shop_id,
            material_code,
            operate_status,
            approve_time,
            CASE 
                WHEN operate_status = 1 THEN '门店申请加入'
                WHEN operate_status = 2 THEN '门店取消加入'
                ELSE NULL
            END AS open_store_type,
            ROW_NUMBER() OVER (PARTITION by shop_id,material_code ORDER BY approve_time DESC) AS rn
        FROM 
            argo_2.scm_sales_order_config_shop_material_approve_df
        WHERE 
            ds = MAX_PT('argo_2.scm_sales_order_config_shop_material_approve_df')
    ) AS subquery
    WHERE rn = 1
)
,table2 as (
    select a.shop_id,
        a.material_code,
        a.material_name,
        b.parent_category_name
    from argo_2.src_jxc_scm_open_goods_shop_material_df a
    left join (
        select  * from udi.ods_chain_scm_material_category_rel_df
        where ds=MAX_PT('udi.ods_chain_scm_material_category_rel_df')) b
    on a.material_code = b.material_code
    where a.ds=MAX_PT('argo_2.src_jxc_scm_open_goods_shop_material_df')
    --and open_goods_status=1     --门店是否可开货,1:可开货，0:不可开货
    and deleted=0               --0:存在,1:已删除
)
,
-- 在物料分类但不在智能开货店物料的数据
table3 as (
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
        where ds = MAX_PT('argo_2.src_jxc_scm_open_goods_shop_category_df')) as c
        INNER JOIN 
        (
            select material_code,category_id,category_name,parent_category_id,parent_category_name  
            from argo_2.src_jxc_scm_material_category_rel_df 
            where ds = MAX_PT('argo_2.src_jxc_scm_material_category_rel_df')
        ) as d
        ON      c.category_id = d.category_id
        WHERE   c.deleted = 0
        AND     c.type = 0
        and 
            NOT EXISTS (
            SELECT 1
            FROM table1 t1
            WHERE t1.shop_id = c.shop_id AND t1.material_code = d.material_code
        )
        AND NOT EXISTS (
            SELECT 1
            FROM table2 t2
            WHERE t2.shop_id = c.shop_id AND t2.material_code = d.material_code
        )
)
,table4 as (
    SELECT pos_store_id as shop_id,
            store_code,
            material_code,
            material_name,
            parent_category_name
            from argo_2.dwd_jxc_store_material_base_df
    where ds=MAX_PT('argo_2.dwd_jxc_store_material_base_df')
)
,result as (
    SELECT 
        t4.shop_id,
        t4.store_code,
        t4.material_code,
        t4.material_name,
        t4.parent_category_name,
        CASE 
            WHEN t1.shop_id IS NOT NULL AND t1.material_code IS NOT NULL THEN t1.open_store_type
            WHEN t2.shop_id IS NOT NULL AND t2.material_code IS NOT NULL THEN '运营配置'
            WHEN t3.shop_id IS NOT NULL AND t3.material_code IS NOT NULL THEN '自动加入'
            ELSE NULL
        END AS open_store_type
    FROM 
        table4 t4
    LEFT JOIN 
        table1 t1
    ON 
        t4.shop_id = t1.shop_id AND t4.material_code = t1.material_code
    LEFT JOIN 
        table2 t2
    ON 
        t4.shop_id = t2.shop_id AND t4.material_code = t2.material_code
    LEFT JOIN 
        table3 t3
    ON 
        t4.shop_id = t3.shop_id AND t4.material_code = t3.material_code
)
-- 最近盘点距开货日天数,使用 CTE 来封装原始查询
,inventory_details AS (
    SELECT 
        shop_id,
        material_code,
        shop_code,
        create_time,
        inventory_date,
        -- 将 20250317 转换为 2025-03-17 格式
        CONCAT(SUBSTR('${today}', 1, 4), '-', SUBSTR('${today}', 5, 2), '-', SUBSTR('${today}', 7, 2)) as today,
        DATEDIFF(
            TO_DATE(CONCAT(SUBSTR('${today}', 1, 4), '-', SUBSTR('${today}', 5, 2), '-', SUBSTR('${today}', 7, 2))),
            TO_DATE(inventory_date)
        ) as days_since_inventory
    FROM 
        udi.src_chain_scm_inventory_count_details_time11_df
    WHERE 
        ds = MAX_PT('udi.src_chain_scm_inventory_count_details_time11_df')
)
-- 从 CTE 中筛选出每个分组中 days_since_inventory 最小的记录
,days_since_inventory as(
    SELECT 
        shop_id,
        material_code,
        shop_code,
        create_time,
        inventory_date,
        today,
        days_since_inventory
    FROM (
        SELECT 
            shop_id,
            material_code,
            shop_code,
            create_time,
            inventory_date,
            today,
            days_since_inventory,
            -- 使用 ROW_NUMBER() 窗口函数对每个分组内的记录按 days_since_inventory 排序
            ROW_NUMBER() OVER (PARTITION BY material_code, shop_id ORDER BY days_since_inventory) as rn
        FROM 
            inventory_details
    ) ranked
    WHERE 
        rn = 1
)
,
--物料加入智能开货天数,使用 CTE 封装原始查询
open_goods_info AS (
    SELECT  pos_store_id
            ,shop_name
            ,material_code
            --,material_name
            ,category_name
            ,parent_category_id
            ,parent_category_name
            ,create_time
            ,days_since_opengoods
    FROM    (
    SELECT  a.shop_id AS pos_store_id
            ,a.shop_name
            ,a.material_code
            ,b.category_id
            ,b.category_name
            ,b.parent_category_id
            ,b.parent_category_name
            ,a.create_time
            ,a.days_since_opengoods
    FROM    (
                SELECT  shop_id
                        ,shop_name
                        ,material_code
                        ,create_time,
                        DATEDIFF(
                            TO_DATE(CONCAT(SUBSTR('${today}', 1, 4), '-', SUBSTR('${today}', 5, 2), '-', SUBSTR('${today}', 7, 2))),
                            TO_DATE(create_time)
                        ) AS days_since_opengoods
                        ,deleted
                FROM    argo_2.src_jxc_scm_open_goods_shop_material_df
                WHERE   ds = MAX_PT('argo_2.src_jxc_scm_open_goods_shop_material_df')
            ) AS a
    LEFT JOIN   (
                    SELECT  material_code
                            ,category_id
                            ,category_name
                            ,parent_category_id
                            ,parent_category_name
                            ,create_time
                            ,ds
                    FROM    argo_2.src_jxc_scm_material_category_rel_df
                    WHERE   ds = MAX_PT('argo_2.src_jxc_scm_material_category_rel_df')
                ) AS b
    ON      a.material_code = b.material_code
    WHERE   a.deleted = 0
    UNION
    SELECT  c.shop_id as pos_store_id
            ,c.shop_name
            ,d.material_code
            ,c.category_id
            ,d.category_name
            ,d.parent_category_id
            ,d.parent_category_name
            ,c.create_time
            ,c.days_since_opengoods
    from ( 
    select 
            shop_id,
            shop_name,
            category_id,
            deleted,
            type, 
            create_time,
            DATEDIFF(
                TO_DATE(CONCAT(SUBSTR('${today}', 1, 4), '-', SUBSTR('${today}', 5, 2), '-', SUBSTR('${today}', 7, 2))),
                TO_DATE(create_time)
            ) AS days_since_opengoods
    FROM  argo_2.src_jxc_scm_open_goods_shop_category_df
    where ds = MAX_PT('argo_2.src_jxc_scm_open_goods_shop_category_df')) as c
    INNER JOIN 
    (
        select material_code,
                category_id,
                category_name,
                parent_category_id,
                parent_category_name 
                ,create_time
            ,ds 
    from argo_2.src_jxc_scm_material_category_rel_df 
    where ds = MAX_PT('argo_2.src_jxc_scm_material_category_rel_df')) as d
    ON      c.category_id = d.category_id
    WHERE   c.deleted = 0
    AND     c.type = 0
    AND     NOT 
        exists(
                SELECT  1
                FROM    argo_2.src_jxc_scm_open_goods_shop_material_df m
                WHERE   ds=MAX_PT('argo_2.src_jxc_scm_open_goods_shop_material_df')
                and     c.shop_id = m.shop_id
                AND     d.material_code = m.material_code
                AND     m.deleted = 0
            ) 
    ) 
)

,days_since_opengoods as (
    SELECT 
        pos_store_id,
        shop_name,
        material_code,
        category_name,
        parent_category_id,
        parent_category_name,
        create_time,
        days_since_opengoods
    FROM (
        SELECT 
            pos_store_id,
            shop_name,
            material_code,
            category_name,
            parent_category_id,
            parent_category_name,
            create_time,
            days_since_opengoods,
            ROW_NUMBER() OVER (PARTITION BY material_code, pos_store_id ORDER BY days_since_opengoods DESC) AS rn
        FROM 
            open_goods_info
    ) ranked
    WHERE 
        rn = 1
)
-- ,
-- store AS 
-- (
--     SELECT 
--             store_code,store_name,pos_store_id,sap_store_id
--             ,customer_code as code
--             ,city_name
--         FROM argo_2.ads_algo_gyl_base_organization_day_df
--         WHERE 
--             ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
-- )
,material AS 
(
    SELECT   pos_store_id
            ,store_name as shop_name
            ,material_code
            ,material_name
            ,store_code
            ,customer_code
    FROM    argo_2.dwd_jxc_store_material_base_df A
    WHERE   ds = MAX_PT('argo_2.dwd_jxc_store_material_base_df') 
    GROUP BY pos_store_id,store_name,material_code,material_name,store_code,customer_code
)
,recent_date as (
    SELECT 
    *,
    ROW_NUMBER() OVER (
        PARTITION BY pos_store_id,material_code
        ORDER BY recent_open_days
    ) as rn
    from (
SELECT 
    a.sap_product_code as material_code, 
    a.customer_code,
    a.create_time,
    b.pos_store_id,
    b.store_code,
    DATEDIFF(
    TO_DATE(CONCAT(SUBSTR('${today}', 1, 4), '-', SUBSTR('${today}', 5, 2), '-', SUBSTR('${today}', 7, 2))),
    TO_DATE(a.create_time)
        ) as recent_open_days
FROM (
    SELECT 
        a.order_code,
        b.customer_code,
        a.sap_product_code,
        b.create_time
    FROM (
        SELECT 
            order_code,
            sap_product_code
        FROM 
            udi.ods_supc_gyl_t_hi_order_item_hh_df
        WHERE 
            ds = ${today}
            AND hh = ${hour}
            and item_status <> 'cancel'
        GROUP BY 
            order_code,
            sap_product_code

    ) a
    INNER JOIN (
        SELECT 
            order_code,
            customer_code,
            --replace(SUBSTR(create_time,1,10),'-','') as create_time
            create_time
        FROM 
            udi.ods_supc_gyl_t_hi_order_hh_df
        WHERE 
            ds = ${today}
            AND hh = ${hour}
    ) b
    ON 
        a.order_code = b.order_code
) a
left join material b
on a.customer_code = b.customer_code
and a.sap_product_code = b.material_code
)
)
,recent_open_days as (
    SELECT pos_store_id,material_code,recent_open_days,rn,create_time
    FROM recent_date
    where pos_store_id is not null
    and rn = 1
)


insert overwrite table argo_2.ads_algo_open_store_type_df PARTITION (ds = '${todayhh}')
select r.shop_id,
        r.store_code,
        r.material_code,
        r.material_name,
       r.parent_category_name,
       r.open_store_type,          --物料加入智能开货方式
        a.days_since_inventory,    --最近盘点距开货日天数
        b.days_since_opengoods,    --物料加入智能开货天数
        c.recent_open_days         --最近开货日距开货日天数

FROM result r
left join days_since_inventory a
on r.shop_id = a.shop_id 
and r.material_code = a.material_code 
left join days_since_opengoods b
on r.shop_id = b.pos_store_id 
and r.material_code = b.material_code 
left join recent_open_days c
on r.shop_id = c.pos_store_id 
and r.material_code = c.material_code 
GROUP BY 
r.shop_id,
        r.store_code,
        r.material_code,
        r.material_name,
       r.parent_category_name,
       r.open_store_type,          --物料加入智能开货方式
        a.days_since_inventory,    --最近盘点距开货日天数
        b.days_since_opengoods,    --物料加入智能开货天数
        c.recent_open_days         --最近开货日距开货日天数

;