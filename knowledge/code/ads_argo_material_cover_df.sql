--odps sql 
--********************************************************************--
--创建时间:2026-03-31 15:48:24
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
    WHERE REPLACE(REPLACE(SUBSTR(create_time,1,10),'-',''),' ','') >= '${today-30}'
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
GROUP BY store_name, material_code, product_name,total_amount,total_amount1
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
, material_type as (
select a.material_code,recommend_type,is_cover,is_waste,main_use,a.material_name,nvl(material_replace_code,a.material_code) as material_replace_code
from argo_2.src_feishu_argo_material_type_df a 
left join table11 b 
on a.material_code = b.material_code
where a.ds = MAX_PT('argo_2.src_feishu_argo_material_type_df')
)
,customer_product AS (
    SELECT 
        a.customer_code,sap_code as material_code,store_name, 1 as open
    FROM argo_2.ods_sealstock_gyl_t_customer_product_rel_hf  a 
    left join (
        select customer_code,store_name
        from argo_2.ads_algo_gyl_base_organization_day_df
        where ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
    ) b 
    on a.customer_code = b.customer_code

    WHERE a.ds = MAX_PT ('argo_2.ods_sealstock_gyl_t_customer_product_rel_hf') 
        AND ((status = 1 AND tag!=2)OR (status = 0 AND business_type = 'ZS'))
    GROUP BY 
        a.customer_code,sap_code,store_name
)
,result as (
SELECT
    a.store_name,
    a.material_code,
    b.material_name,
    a.material_replace_code,
    a.total_amount,
    a.flag,
    b.recommend_type,
    b.is_cover,
    b.is_waste,
    b.main_use,
    c.open
FROM result1 a
LEFT JOIN material_type b
    ON a.material_code = b.material_code
LEFT JOIN customer_product c
    ON a.store_name = c.store_name
   AND a.material_code = c.material_code
)
,
-- 智能开货物料集
t1 as (
select store_name,material_replace_code
from table22 
group by store_name,material_replace_code
)
-- 全部开货物料集
,t2 as (
select store_name,material_replace_code
from table111
GROUP BY store_name,material_replace_code
)
, -- 物料覆盖率
material_cover as (
SELECT
    (SELECT COUNT(1) FROM t1) AS 智能开货替换物料集,
    (SELECT COUNT(1) FROM t2) AS 全部开货替换物料集,
    CASE
        WHEN (SELECT COUNT(1) FROM t2) = 0 THEN 0
        ELSE (SELECT COUNT(1) FROM t1) * 1.0 / (SELECT COUNT(1) FROM t2)
    END AS 中台智能开货物料覆盖率
)
,
-- 智能开货物料金额和占比
result2 AS (
    SELECT
        SUM(total_amount) AS 总金额,
        SUM(CASE WHEN flag = 1 THEN total_amount ELSE 0 END) AS 智能开货物料金额,
        SUM(CASE WHEN flag = 2 THEN total_amount ELSE 0 END) AS 非智能开货物料金额,
        CASE
            WHEN SUM(total_amount) = 0 THEN 0
            ELSE SUM(CASE WHEN flag = 1 THEN total_amount ELSE 0 END) * 1.0 / SUM(total_amount)
        END AS 智能开货物料金额占比
    FROM result1
)
-- 可智能开货但是非智能开货的数据
-- 可智能开货但是非智能开货的数据
,not_intel_open AS (
    SELECT
        store_name,
        material_code,
        material_name,
        material_replace_code,
        total_amount,
        flag,
        recommend_type,
        is_cover,
        is_waste,
        main_use,
        open
    FROM result
    WHERE recommend_type = '智能开货'
      AND flag = 2
),

not_intel_open_stat AS (
    SELECT
        SUM(total_amount) AS 可智能开货但是非智能开货_总金额,
        SUM(CASE WHEN material_name LIKE '%鲜牛肉%' THEN total_amount ELSE 0 END) AS 鲜牛肉金额,
        COUNT(1) AS 可智能开货但是非智能开货_数据量,
        SUM(CASE WHEN open IS NULL THEN 1 ELSE 0 END) AS open为空_数据量,
        CASE
            WHEN COUNT(1) = 0 THEN 0
            ELSE SUM(CASE WHEN open IS NULL THEN 1 ELSE 0 END) * 1.0 /(SELECT COUNT(1) FROM result1)
        END AS 已不可开货占比,
        CASE
            WHEN (SELECT COUNT(1) FROM result1) = 0 THEN 0
            ELSE COUNT(1) * 1.0 / (SELECT COUNT(1) FROM result1)
        END AS 占result1数据量比例,
        CASE
            WHEN (SELECT SUM(total_amount) FROM result1) = 0 THEN 0
            ELSE SUM(total_amount) * 1.0 / (SELECT SUM(total_amount) FROM result1)
        END AS 可智能开货但是非智能开货_总金额占全部总金额的比例
    FROM not_intel_open
)
INSERT OVERWRITE TABLE argo_2.ads_argo_material_cover_df PARTITION(ds='${bizdate}')
SELECT 
    CAST((SELECT 中台智能开货物料覆盖率 FROM material_cover) AS DOUBLE) AS 中台智能开货物料覆盖率,
    CAST((SELECT 总金额 FROM result2) AS DOUBLE) AS 历史开货总金额,
    CAST((SELECT 智能开货物料金额 FROM result2) AS DOUBLE) AS 智能开货物料金额,
    CAST((SELECT 智能开货物料金额占比 FROM result2) AS DOUBLE) AS 智能开货物料金额占比,
    CAST((SELECT 可智能开货但是非智能开货_总金额 FROM not_intel_open_stat) AS DOUBLE) AS 可智能开货但是非智能开货_总金额,
    CAST((SELECT 可智能开货但是非智能开货_总金额占全部总金额的比例 FROM not_intel_open_stat) AS DOUBLE) AS 可智能开货但是非智能开货_总金额占全部总金额的比例,
    CAST((SELECT 占result1数据量比例 FROM not_intel_open_stat) AS DOUBLE) AS 可智能开货但暂未智能开货数量占比,
    CAST((SELECT 鲜牛肉金额 FROM not_intel_open_stat) AS DOUBLE) AS 鲜牛肉金额,
    CAST((SELECT 已不可开货占比 FROM not_intel_open_stat) AS DOUBLE) AS 已不可开货占比
;

 
;

-- CREATE TABLE IF NOT EXISTS argo_2.ads_argo_material_cover_df(
-- 	mid_cover_ratio double COMMENT '中台智能开货物料覆盖率',
--     all_money double COMMENT '历史开货总金额',
-- 	mid_cover_money double COMMENT '智能开货物料金额',
--     mid_cover_money_ratio double COMMENT '智能开货物料金额占比',
--     intel_but_not_money double COMMENT '可智能开货但是非智能开货_总金额',
--     intel_but_not_money_ratio double COMMENT '可智能开货但是非智能开货_总金额占全部总金额的比例',
--     intel_but_not_num_ratio double COMMENT '可智能开货但暂未智能开货数量占比',
--     beef_money double COMMENT '鲜牛肉金额',
--     not_intel_open_stat string COMMENT '曾经可智能现在已蜀海不可开货占比'
-- ) 
-- PARTITIONED BY (ds STRING) STORED AS aliorc 
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='指标计算中台门店表_覆盖率和金额');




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
and a.store_name not in (select store_name from 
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
    WHERE REPLACE(REPLACE(SUBSTR(create_time,1,10),'-',''),' ','') >= '${today-30}'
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
GROUP BY store_name, material_code, product_name,total_amount,total_amount1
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
, material_type as (
select a.material_code,recommend_type,is_cover,is_waste,main_use,a.material_name,nvl(material_replace_code,a.material_code) as material_replace_code
from argo_2.src_feishu_argo_material_type_df a 
left join table11 b 
on a.material_code = b.material_code
where a.ds = MAX_PT('argo_2.src_feishu_argo_material_type_df')
)
,customer_product AS (
    SELECT 
        a.customer_code,sap_code as material_code,store_name, 1 as open
    FROM argo_2.ods_sealstock_gyl_t_customer_product_rel_hf  a 
    left join (
        select customer_code,store_name
        from argo_2.ads_algo_gyl_base_organization_day_df
        where ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
    ) b 
    on a.customer_code = b.customer_code

    WHERE a.ds = MAX_PT ('argo_2.ods_sealstock_gyl_t_customer_product_rel_hf') 
        AND ((status = 1 AND tag!=2)OR (status = 0 AND business_type = 'ZS'))
    GROUP BY 
        a.customer_code,sap_code,store_name
)
,result as (
SELECT
    a.store_name,
    a.material_code,
    b.material_name,
    a.material_replace_code,
    a.total_amount,
    a.flag,
    b.recommend_type,
    b.is_cover,
    b.is_waste,
    b.main_use,
    c.open
FROM result1 a
LEFT JOIN material_type b
    ON a.material_code = b.material_code
LEFT JOIN customer_product c
    ON a.store_name = c.store_name
   AND a.material_code = c.material_code
)
,
-- 智能开货物料集
t1 as (
select store_name,material_replace_code
from table22 
group by store_name,material_replace_code
)
-- 全部开货物料集
,t2 as (
select store_name,material_replace_code
from table111
GROUP BY store_name,material_replace_code
) -- 物料覆盖率\
INSERT OVERWRITE TABLE argo_2.ads_argo_nomid_material_cover_df PARTITION(ds='${bizdate}')
SELECT
    (SELECT COUNT(1) FROM t1) AS 智能开货替换物料集,
    (SELECT COUNT(1) FROM t2) AS 全部开货替换物料集,
    CASE
        WHEN (SELECT COUNT(1) FROM t2) = 0 THEN 0
        ELSE (SELECT COUNT(1) FROM t1) * 1.0 / (SELECT COUNT(1) FROM t2)
    END AS 非中台智能开货物料覆盖率
    ;

--     CREATE TABLE IF NOT EXISTS argo_2.ads_argo_nomid_material_cover_df(
--         no_mid_material_group_num DOUBLE  COMMENT '非中台智能开货物料集数',
--         no_mid_material_group_num_cover double COMMENT '非中台全部开货替换物料集',
-- 	    no_mid_cover_ratio double COMMENT '非中台智能开货物料覆盖率'
-- ) 
-- PARTITIONED BY (ds STRING) STORED AS aliorc 
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='指标计算非中台门店表_覆盖率');