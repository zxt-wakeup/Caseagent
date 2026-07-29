--odps sql 
--********************************************************************--
--创建时间:2026-07-07 19:03:13
--创建者:张敏-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
-- ********************************************************************--
-- author:张敏-宋振组
-- create time:2026-07-07 17:59:01
-- ********************************************************************--
WITH store_org_raw AS 
(
    SELECT  DISTINCT customer_code
            ,pos_store_id
            ,store_code
            ,store_name
            ,prov_name
            ,city_name
    FROM    argo_2.ads_algo_gyl_base_organization_day_df
    WHERE   ds = CONCAT('${bizdate}','11')
    AND     customer_code IS NOT NULL
    AND     pos_store_id IS NOT NULL
    AND     store_code IS NOT NULL
) -- 菜品转物料
,mid_stores AS 
(
    SELECT  pos_store_id
    FROM    (
                SELECT  store_name
                FROM    argo_2.src_feishu_argo_mid_store_df
                WHERE   ds = MAX_PT('argo_2.src_feishu_argo_mid_store_df')
                AND     flag = '是'
            ) a
    JOIN    (
                SELECT  store_name
                        ,pos_store_id
                FROM    argo_2.ads_algo_gyl_base_organization_day_df
                WHERE   ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
                GROUP BY store_name
                         ,pos_store_id
            ) b
    ON      a.store_name = b.store_name
    GROUP BY pos_store_id
)
,dish_status AS 
(
    SELECT  DISTINCT dish_unicode
            ,a.pos_store_id
            ,b.store_name
            ,material_code
            ,a.store_code
            ,b.customer_code
    FROM    argo_2.dwd_dish_status_df a
    LEFT JOIN store_org_raw b
    ON      a.store_code = b.store_code
    AND     a.pos_store_id = b.pos_store_id
    WHERE   ds = MAX_PT('argo_2.dwd_dish_status_df')
    AND     dish_unicode <> '0000000000'
    AND     is_sale = 'Y'
    AND     is_delete = 'N'
    AND     a.pos_store_id IN (
                SELECT  pos_store_id
                FROM    mid_stores
                GROUP BY pos_store_id
            ) 
) -- 近30天的动促
,dish_sale_task_raw AS 
(
    SELECT  busi_date
            ,store_code
            ,store_name
            ,dish_id
            ,dish_name
            ,standard_name
            ,dish_code
            ,dish_unicode
            ,dish_price
            ,dish_type
            ,task_id
            ,task_price
            ,task_receive_time
            ,task_name
            ,discount_price
            ,inventory
            ,sale_quantity AS task_sales_quantity
            ,NVL(sale_quantity * dish_price,0) AS dish_money_total
            ,NVL(sale_quantity * task_price,0) AS task_money_total
            ,NVL((dish_price - task_price) * sale_quantity,0) AS task_sale_money -- ,ori_sale_money
            -- ,real_dish_quantity
            -- ,complete_quantity
            -- ,adjust_reason
            ,type
            ,ds
    FROM    edw_prd.dwt_trd_dish_sale_task_shop_di
    WHERE   ds = '${bizdate}'
    AND     busi_date = ds
    AND     dr = 'N' -- and sale_quantity > 0 
    AND     store_code IS NOT NULL -- 没有store_code需要确认一下什么原因？
    AND     task_price IS NOT NULL
) -- 短保品
,safe_day_info AS 
(
    SELECT  CAST(CAST(matnr AS BIGINT) AS STRING) AS material_code
            ,MIN(mhdhb) AS safe_day
            ,MAX(CASE    WHEN mhdhb <= 5 AND mhdhb > 0 THEN 1 ELSE 0 END) AS short_flag
    FROM    udi.src_chain_mara_df
    WHERE   ds = MAX_PT('udi.src_chain_mara_df')
    AND     lvorm <> 'X'
    GROUP BY CAST(CAST(matnr AS BIGINT) AS STRING)
)
,material_information AS 
(
    SELECT  material_code
            ,material_name
    FROM    (
                SELECT  material_code
                        ,material_name
                        ,ROW_NUMBER() OVER (PARTITION BY material_code ORDER BY material_name ) AS rn
                FROM    argo_2.dwd_jxc_material_grading_df
                WHERE   ds = '${bizdate}'
            ) t
    WHERE   rn = 1
)
,task_material AS 
(
    SELECT  a.*
            ,b.material_code
            ,d.material_name
            ,c.safe_day
            ,c.short_flag
    FROM    dish_sale_task_raw a
    LEFT JOIN dish_status b
    ON      a.store_code = b.store_code
    AND     a.dish_unicode = b.dish_unicode
    LEFT JOIN safe_day_info c
    ON      b.material_code = c.material_code
    LEFT JOIN material_information d
    ON      b.material_code = d.material_code
)
INSERT OVERWRITE TABLE argo_2_dev.ads_algo_dish_sale_task_material_df PARTITION (ds = '${bizdate}')
SELECT  busi_date
        ,store_code
        ,store_name
        ,task_id
        ,dish_name
        ,dish_code
        ,dish_unicode
        ,standard_name
        ,MAX(cast(dish_price AS DOUBLE)) AS dish_price
        ,MAX(CAST(task_price AS DOUBLE)) AS task_price
        ,MAX(CAST(task_sales_quantity AS DOUBLE)) AS sale_quantity
        ,MAX(CASE   WHEN short_flag = 1 THEN 1 ELSE 0 END) AS has_short
        ,CAST(NVL((MAX(dish_price) - MAX(task_price)) * MAX(task_sales_quantity),0) AS DOUBLE) AS task_discount_money
        ,CAST(NVL(MAX(task_price) * MAX(task_sales_quantity),0) AS DOUBLE) AS task_total_money
        ,CONCAT_WS('，',COLLECT_SET(CASE    WHEN short_flag = 1 THEN material_code ELSE NULL END)) AS `短保material_code`
        ,CONCAT_WS('，',COLLECT_SET(CASE    WHEN short_flag = 1 THEN material_name ELSE NULL END)) AS `短保material_name`
        ,CONCAT_WS('，',COLLECT_SET(material_code)) AS material_code_all
        ,CONCAT_WS('，',COLLECT_SET(material_name)) AS material_name_all
FROM    task_material
GROUP BY busi_date
         ,store_code
         ,store_name
         ,task_id
         ,dish_name
         ,dish_code
         ,dish_unicode
         ,standard_name
