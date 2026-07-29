--@exclude_input=argo_2.ads_algo_gyl_base_organization_day_df
--odps sql 
--********************************************************************--
--创建时间:2026-03-31 17:12:16
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


with table2 as (
SELECT
  a.id,
  a.material_group_id AS material_replace_code,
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
where ds= MAX_PT('alg_prd.src_jxc_scm_material_group_df')
and dr = 'N') b
on a.material_group_id=b.id
 WHERE a.ds = MAX_PT('alg_prd.src_jxc_scm_material_group_relation_df')
 and a.dr='N'
)
-- 智能开货物料集
,table22 as (
select store_name,material_replace_code,group_name from (
select store_name,a.material_name,parent_category_name,a.material_code,nvl(a.material_replace_code,a.material_code) as material_replace_code,b.group_name
from argo_2.ads_algo_material_recommend_check_df a 
left join table2 b
on a.material_replace_code=b.material_replace_code
where a.ds >= '${today-30}11'
and a.store_name  in (select store_name from 
argo_2.src_feishu_argo_mid_store_df
where ds = MAX_PT('argo_2.src_feishu_argo_mid_store_df')
and flag = '是')
)
GROUP BY store_name,material_replace_code,group_name
)
--分母 可开货物料数
,
order_item AS 
(
    SELECT  t.order_code
            ,t.customer_code
            ,t.delivery_date
            ,t.create_time
            ,t.unit_no
            ,t.unit_name
            ,t.last_modifier_time
            ,t.sap_product_code
            ,product_name
            ,total_amount
            ,total_amount1
            ,SUM(t.total_real_ship_num) AS total_real_ship_num_sum
    FROM    (
                SELECT  b.order_code
                        ,b.customer_code
                        ,b.delivery_date
                        ,b.create_time
                        ,a.unit_no
                        ,a.unit_name
                        ,a.last_modifier_time
                        ,a.sap_product_code
                        ,a.product_name
                        ,a.total_amount
                        ,a.total_amount1
                        ,a.real_ship_num AS total_real_ship_num
                FROM    (
                            SELECT  order_code
                                    ,sap_product_code
                                    ,SUM(NVL(real_ship_num,order_num)) AS real_ship_num
                                    ,unit_no
                                    ,unit_name
                                    ,last_modifier_time
                                    ,product_name
                                    ,total_amount
                                    ,order_num*price as total_amount1
                            FROM    udi.ods_supc_gyl_t_hi_order_item_hh_df
                            WHERE   ds = '${today}'
                            AND     hh = 9
                            and     item_status <> 'cancel'
                            GROUP BY order_code
                                     ,sap_product_code
                                     ,unit_no
                                     ,unit_name
                                     ,last_modifier_time
                                     ,product_name
                                     ,total_amount
                                     ,order_num*price
                        ) a
                INNER JOIN  (
                                SELECT  order_code
                                        ,customer_code
                                        ,delivery_date
                                        ,create_time
                                FROM    udi.ods_supc_gyl_t_hi_order_hh_df
                                WHERE   ds ='${today}'
                                AND     hh = 9
                                AND     order_status <> 'cancel'
                                AND     create_time <= delivery_date
                            ) b
                ON      a.order_code = b.order_code
                -- WHERE   REPLACE(SUBSTR(b.delivery_date,1,10),'-','') = '${today}'
            ) t
    GROUP BY t.order_code
             ,t.customer_code
             ,t.delivery_date
             ,t.create_time
             ,t.unit_no
             ,t.unit_name
             ,t.last_modifier_time
             ,t.sap_product_code
             ,total_amount
             ,total_amount1
             ,product_name
)
,
store as (
select 
    store_code,
    store_name,
    pos_store_id,
    sap_store_id,
    customer_code
    from argo_2.ads_algo_gyl_base_organization_day_df
    where ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
)
,table1 as (
SELECT 
    store_name,
    material_code,
    product_name,
    total_amount,
    total_amount1
FROM (
    SELECT 
        a.customer_code,
        a.sap_product_code AS material_code,
        product_name,
        pos_store_id,
        store_name,
        total_amount,
        total_amount1,
        REPLACE(REPLACE(SUBSTR(create_time,1,10),'-',''),' ','') AS date_str
    FROM order_item a 
    LEFT JOIN store b 
        ON a.customer_code = b.customer_code
    WHERE REPLACE(REPLACE(SUBSTR(create_time,1,10),'-',''),' ','') >= '${today-8}'
    and REPLACE(REPLACE(SUBSTR(create_time,1,10),'-',''),' ','') <= '${today-2}'
      AND store_name IN (
          SELECT DISTINCT store_name
          FROM argo_2.ads_algo_material_recommend_check_df
          WHERE ds > '${today-30}11'
      )
      AND store_name IN (select store_name from 
argo_2.src_feishu_argo_mid_store_df
where ds = MAX_PT('argo_2.src_feishu_argo_mid_store_df')
and flag = '是')
) t
)
,
table11 as (
SELECT
  a.id,
  a.material_group_id AS material_replace_code,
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
where ds= MAX_PT('alg_prd.src_jxc_scm_material_group_df')
and dr = 'N') b
on a.material_group_id=b.id
 WHERE a.ds = MAX_PT('alg_prd.src_jxc_scm_material_group_relation_df')
 and a.dr='N'
)
-- 所有开货物料集
,table111 as (
      select   store_name,material_code,material_replace_code,total_amount from (
select 
store_name,
a.material_code,nvl(material_replace_code,a.material_code) as material_replace_code,product_name,group_name,
total_amount
from table1 a 
left join table2 b 
    on a.material_code = b.material_code
    )

)
,
accept_ratio as (
    select mid_accept_ratio from argo_2.ads_argo_opengoods_accept_ratio_df
    where ds = MAX_PT('argo_2.ads_argo_opengoods_accept_ratio_df')
)
,result1 as (
SELECT
    a.store_name,
    a.material_code,
    a.material_replace_code,
    total_amount,
    CASE
        WHEN c.material_replace_code IS NOT NULL THEN 1
        ELSE 2
    END AS flag
FROM table111 a
LEFT JOIN table22 c
    ON a.material_replace_code = c.material_replace_code
    AND  a.store_name = c.store_name
)
,
result_stat AS (
    SELECT
        COUNT(1) AS 总开货记录数,
        SUM(CASE WHEN flag = 1 THEN 1 ELSE 0 END) AS 智能开货记录数,
        SUM(CASE WHEN flag = 2 THEN 1 ELSE 0 END) AS 非智能开货记录数,
        CASE
            WHEN COUNT(1) = 0 THEN 0
            ELSE SUM(CASE WHEN flag = 1 THEN 1 ELSE 0 END) * 1.0 / COUNT(1)
        END AS 智能开货记录占比,
        CASE
            WHEN COUNT(1) = 0 THEN 0
            ELSE SUM(CASE WHEN flag = 2 THEN 1 ELSE 0 END) * 1.0 / COUNT(1)
        END AS 非智能开货记录占比
    FROM result1
)
INSERT OVERWRITE TABLE argo_2.ads_argo_intel_ratio_df PARTITION(ds='${bizdate}')
SELECT
    CAST((SELECT 总开货记录数 FROM result_stat) AS BIGINT) AS 总开货记录数,
    CAST((SELECT 智能开货记录数 FROM result_stat) AS BIGINT) AS 智能开货记录数,
    CAST((SELECT 非智能开货记录数 FROM result_stat) AS BIGINT) AS 非智能开货记录数,
    CAST((SELECT 智能开货记录占比 FROM result_stat) AS DOUBLE) AS 智能开货记录占比,
    CAST((SELECT 非智能开货记录占比 FROM result_stat) AS DOUBLE) AS 非智能开货记录占比,
    CAST((SELECT mid_accept_ratio FROM accept_ratio) AS DOUBLE) AS 智能开货采纳率,
    CAST(
        CASE
            WHEN (SELECT 总开货记录数 FROM result_stat) = 0 THEN 0
            ELSE (SELECT 智能开货记录数 FROM result_stat) * 1.0
               * (SELECT mid_accept_ratio FROM accept_ratio)
               / (SELECT 总开货记录数 FROM result_stat)
        END
    AS DOUBLE) AS 自动化率,
        CAST(
        1
        - CASE
            WHEN (SELECT 总开货记录数 FROM result_stat) = 0 THEN 0
            ELSE (SELECT 智能开货记录数 FROM result_stat) * 1.0
               * (SELECT mid_accept_ratio FROM accept_ratio)
               / (SELECT 总开货记录数 FROM result_stat)
          END
        - CASE
            WHEN (SELECT 总开货记录数 FROM result_stat) = 0 THEN 0
            ELSE (SELECT 非智能开货记录数 FROM result_stat) * 1.0
               / (SELECT 总开货记录数 FROM result_stat)
          END
    AS DOUBLE) AS 未采纳率;


-- CREATE TABLE IF NOT EXISTS argo_2.ads_argo_intel_ratio_df(
-- 	all_open_count double COMMENT '总开货记录数',
--     intel_count double COMMENT '智能开货记录数',
-- 	no_intel_count double COMMENT '非智能开货记录数',
--     intel_count_ratio double COMMENT '智能开货记录占比',
--     no_intel_count_ratio double COMMENT '非智能开货记录占比',
--     mid_accept_ratio double COMMENT '智能开货采纳率',
--     intel_ratio double COMMENT '自动化率',
--     alldata_unintal double COMMENT '整体未采纳率'
-- ) 
-- PARTITIONED BY (ds STRING) STORED AS aliorc 
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='指标计算中台门店表_自动化率');

;


with table2 as (
SELECT
  a.id,
  a.material_group_id AS material_replace_code,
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
where ds= MAX_PT('alg_prd.src_jxc_scm_material_group_df')
and dr = 'N') b
on a.material_group_id=b.id
 WHERE a.ds = MAX_PT('alg_prd.src_jxc_scm_material_group_relation_df')
 and a.dr='N'
)
-- 智能开货物料集
,table22 as (
select store_name,material_replace_code,group_name from (
select store_name,a.material_name,parent_category_name,a.material_code,nvl(a.material_replace_code,a.material_code) as material_replace_code,b.group_name
from argo_2.ads_algo_material_recommend_check_df a 
left join table2 b
on a.material_replace_code=b.material_replace_code
where a.ds >= '${today-30}11'
and a.store_name NOT in (select store_name from 
argo_2.src_feishu_argo_mid_store_df
where ds = MAX_PT('argo_2.src_feishu_argo_mid_store_df')
and flag = '是')
)
GROUP BY store_name,material_replace_code,group_name
)
--分母 可开货物料数
,
order_item AS 
(
    SELECT  t.order_code
            ,t.customer_code
            ,t.delivery_date
            ,t.create_time
            ,t.unit_no
            ,t.unit_name
            ,t.last_modifier_time
            ,t.sap_product_code
            ,product_name
            ,total_amount
            ,total_amount1
            ,SUM(t.total_real_ship_num) AS total_real_ship_num_sum
    FROM    (
                SELECT  b.order_code
                        ,b.customer_code
                        ,b.delivery_date
                        ,b.create_time
                        ,a.unit_no
                        ,a.unit_name
                        ,a.last_modifier_time
                        ,a.sap_product_code
                        ,a.product_name
                        ,a.total_amount
                        ,a.total_amount1
                        ,a.real_ship_num AS total_real_ship_num
                FROM    (
                            SELECT  order_code
                                    ,sap_product_code
                                    ,SUM(NVL(real_ship_num,order_num)) AS real_ship_num
                                    ,unit_no
                                    ,unit_name
                                    ,last_modifier_time
                                    ,product_name
                                    ,total_amount
                                    ,order_num*price as total_amount1
                            FROM    udi.ods_supc_gyl_t_hi_order_item_hh_df
                            WHERE   ds = '${today}'
                            AND     hh = 9
                            and     item_status <> 'cancel'
                            GROUP BY order_code
                                     ,sap_product_code
                                     ,unit_no
                                     ,unit_name
                                     ,last_modifier_time
                                     ,product_name
                                     ,total_amount
                                     ,order_num*price
                        ) a
                INNER JOIN  (
                                SELECT  order_code
                                        ,customer_code
                                        ,delivery_date
                                        ,create_time
                                FROM    udi.ods_supc_gyl_t_hi_order_hh_df
                                WHERE   ds ='${today}'
                                AND     hh = 9
                                AND     order_status <> 'cancel'
                                AND     create_time <= delivery_date
                            ) b
                ON      a.order_code = b.order_code
                -- WHERE   REPLACE(SUBSTR(b.delivery_date,1,10),'-','') = '${today}'
            ) t
    GROUP BY t.order_code
             ,t.customer_code
             ,t.delivery_date
             ,t.create_time
             ,t.unit_no
             ,t.unit_name
             ,t.last_modifier_time
             ,t.sap_product_code
             ,total_amount
             ,total_amount1
             ,product_name
)
,
store as (
select 
    store_code,
    store_name,
    pos_store_id,
    sap_store_id,
    customer_code
    from argo_2.ads_algo_gyl_base_organization_day_df
    where ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
)
,table1 as (
SELECT 
    store_name,
    material_code,
    product_name,
    total_amount,
    total_amount1
FROM (
    SELECT 
        a.customer_code,
        a.sap_product_code AS material_code,
        product_name,
        pos_store_id,
        store_name,
        total_amount,
        total_amount1,
        REPLACE(REPLACE(SUBSTR(create_time,1,10),'-',''),' ','') AS date_str
    FROM order_item a 
    LEFT JOIN store b 
        ON a.customer_code = b.customer_code
    WHERE REPLACE(REPLACE(SUBSTR(create_time,1,10),'-',''),' ','') >= '${today-8}'
    and REPLACE(REPLACE(SUBSTR(create_time,1,10),'-',''),' ','') <= '${today-2}'
      AND store_name IN (
          SELECT DISTINCT store_name
          FROM argo_2.ads_algo_material_recommend_check_df
          WHERE ds > '${today-30}11'
      )
      AND store_name not IN (select store_name from 
argo_2.src_feishu_argo_mid_store_df
where ds = MAX_PT('argo_2.src_feishu_argo_mid_store_df')
and flag = '是')
) t
)
,
table11 as (
SELECT
  a.id,
  a.material_group_id AS material_replace_code,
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
where ds= MAX_PT('alg_prd.src_jxc_scm_material_group_df')
and dr = 'N') b
on a.material_group_id=b.id
 WHERE a.ds = MAX_PT('alg_prd.src_jxc_scm_material_group_relation_df')
 and a.dr='N'
)
-- 所有开货物料集
,table111 as (
      select   store_name,material_code,material_replace_code,total_amount from (
select 
store_name,
a.material_code,nvl(material_replace_code,a.material_code) as material_replace_code,product_name,group_name,
total_amount
from table1 a 
left join table2 b 
    on a.material_code = b.material_code
    )

)
,
accept_ratio as (
    select no_mid_accept_ratio from argo_2.ads_argo_opengoods_accept_ratio_df
    where ds = MAX_PT('argo_2.ads_argo_opengoods_accept_ratio_df')
)
,result1 as (
SELECT
    a.store_name,
    a.material_code,
    a.material_replace_code,
    total_amount,
    CASE
        WHEN c.material_replace_code IS NOT NULL THEN 1
        ELSE 2
    END AS flag
FROM table111 a
LEFT JOIN table22 c
    ON a.material_replace_code = c.material_replace_code
    AND  a.store_name = c.store_name
)
,
result_stat AS (
    SELECT
        COUNT(1) AS 总开货记录数,
        SUM(CASE WHEN flag = 1 THEN 1 ELSE 0 END) AS 智能开货记录数,
        SUM(CASE WHEN flag = 2 THEN 1 ELSE 0 END) AS 非智能开货记录数,
        CASE
            WHEN COUNT(1) = 0 THEN 0
            ELSE SUM(CASE WHEN flag = 1 THEN 1 ELSE 0 END) * 1.0 / COUNT(1)
        END AS 智能开货记录占比,
        CASE
            WHEN COUNT(1) = 0 THEN 0
            ELSE SUM(CASE WHEN flag = 2 THEN 1 ELSE 0 END) * 1.0 / COUNT(1)
        END AS 非智能开货记录占比
    FROM result1
)
INSERT OVERWRITE TABLE argo_2.ads_argo_nomid_intel_ratio_df PARTITION(ds='${bizdate}')
SELECT
    CAST((SELECT 总开货记录数 FROM result_stat) AS BIGINT) AS 总开货记录数,
    CAST((SELECT 智能开货记录数 FROM result_stat) AS BIGINT) AS 智能开货记录数,
    CAST((SELECT 非智能开货记录数 FROM result_stat) AS BIGINT) AS 非智能开货记录数,
    CAST((SELECT 智能开货记录占比 FROM result_stat) AS DOUBLE) AS 智能开货记录占比,
    CAST((SELECT 非智能开货记录占比 FROM result_stat) AS DOUBLE) AS 非智能开货记录占比,
    CAST((SELECT no_mid_accept_ratio FROM accept_ratio) AS DOUBLE) AS 智能开货采纳率,
    CAST(
        CASE
            WHEN (SELECT 总开货记录数 FROM result_stat) = 0 THEN 0
            ELSE (SELECT 智能开货记录数 FROM result_stat) * 1.0
               * (SELECT no_mid_accept_ratio FROM accept_ratio)
               / (SELECT 总开货记录数 FROM result_stat)
        END
    AS DOUBLE) AS 自动化率,
        CAST(
        1
        - CASE
            WHEN (SELECT 总开货记录数 FROM result_stat) = 0 THEN 0
            ELSE (SELECT 智能开货记录数 FROM result_stat) * 1.0
               * (SELECT no_mid_accept_ratio FROM accept_ratio)
               / (SELECT 总开货记录数 FROM result_stat)
          END
        - CASE
            WHEN (SELECT 总开货记录数 FROM result_stat) = 0 THEN 0
            ELSE (SELECT 非智能开货记录数 FROM result_stat) * 1.0
               / (SELECT 总开货记录数 FROM result_stat)
          END
    AS DOUBLE) AS 未采纳率
;
-- CREATE TABLE IF NOT EXISTS argo_2.ads_argo_nomid_intel_ratio_df(
-- 	all_open_count double COMMENT '总开货记录数',
--     intel_count double COMMENT '智能开货记录数',
-- 	no_intel_count double COMMENT '非智能开货记录数',
--     intel_count_ratio double COMMENT '智能开货记录占比',
--     no_intel_count_ratio double COMMENT '非智能开货记录占比',
--     mid_accept_ratio double COMMENT '智能开货采纳率',
--     intel_ratio double COMMENT '自动化率',
--     alldata_unintal double COMMENT '整体未采纳率'
-- ) 
-- PARTITIONED BY (ds STRING) STORED AS aliorc 
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='指标计算中台门店表_自动化率');



