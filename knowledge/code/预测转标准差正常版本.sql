--odps sql 
--********************************************************************--
--创建时间:2025-02-13 19:03:04
--创建者:黄泽艺-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
-- -0213 8点保存版本保存了 所有的临时表
--- 0214 所有临时表改成 with table方式
-- DROP table if exists uat.fc_data_temp;
-- set odps.sql.type.system.odps2 = true;
-- --- 没有 0填充
-- set odps.sql.hive.compatible=true;
-- CREATE  TABLE uat.fc_data_temp AS
-- SELECT 
--     a.store_code,
--     a.material_code,
--     a.biz_date,
--     a.forecast_qty,
--     b.sale_avg,
--     b.sale_standard,
--     c.parent_category_name,
--     CASE WHEN a.forecast_qty > 0 THEN b.sale_standard / a.forecast_qty ELSE 0 END AS cv,
--     CAST(LOG(a.forecast_qty * 10, 2) AS INT) AS int_fc_qty,
--     0 AS std_fix_sign,
--     b.sale_standard AS new_std,
--     '' AS log
-- FROM 
--     alg_prd.ads_forecast_dish_sale_data_di a
-- LEFT JOIN 
--     (
--         SELECT 
--             store_code, material_code, biz_date, sale_avg, sale_standard
--         FROM 
--             (
--                 SELECT 
--                     store_code, material_code, biz_date, sale_avg, sale_standard,
--                     ROW_NUMBER() OVER (PARTITION BY store_code, material_code, biz_date ORDER BY etl_time DESC) AS rn
--                 FROM 
--                     alg_prd.dwd_forecast_dish_psd_di
--                 WHERE 
--                     ds BETWEEN DATE_FORMAT(DATE_SUB(TO_DATE(${ds}, 'yyyyMMdd'), 7), 'yyyyMMdd') 
--                     AND ${ds}
--                     AND biz_date >= ${ds}
--             ) t
--         WHERE 
--             rn = 1
--     ) b
-- ON 
--     a.biz_date = b.biz_date
--     AND a.store_code = b.store_code
--     AND a.material_code = b.material_code
-- LEFT JOIN 
--     (
--         SELECT 
--             material_code, parent_category_name
--         FROM 
--             udi.src_chain_scm_material_category_rel_df
--         WHERE 
--             ds = MAX_PT('udi.src_chain_scm_material_category_rel_df')
--     ) c
-- ON 
--     a.material_code = c.material_code
-- WHERE 
--     a.ds = MAX_PT('alg_prd.ads_forecast_dish_sale_data_di')
--     AND a.biz_date >= ${ds};
-- ---


-- -- 创建临时表存储 limit_data 的结果
-- drop table if EXISTS uat.limit_data_temp;
-- CREATE  TABLE uat.limit_data_temp AS
-- SELECT 
--     parent_category_name,
--     CAST(forecast_level AS FLOAT) AS int_fc_qty,
--     CAST(upper_limit_cv AS FLOAT) AS upper_limit_cv
-- FROM 
--     alg_prd.src_algo_material_forecast_std_cv_data
-- WHERE 
--     ds = MAX_PT('alg_prd.src_algo_material_forecast_std_cv_data');


-- -- 计算每个 parent_category_name 的 upper_limit_cv 的最小值和最大值
-- drop table if EXISTS uat.limit_data_agg;
-- CREATE  TABLE uat.limit_data_agg AS
-- SELECT 
--     parent_category_name,
--     MIN(upper_limit_cv) AS min_upper_limit_cv,
--     MAX(upper_limit_cv) AS max_upper_limit_cv
-- FROM 
--     uat.limit_data_temp
-- GROUP BY 
--     parent_category_name;

-- -- 合并数据并计算新的标准差
-- drop table if EXISTS  uat.fc_data_final;
-- CREATE  TABLE uat.fc_data_final AS
-- SELECT store_code,
--     material_code,
--     biz_date,
--     forecast_qty,
--     sale_avg,
--     sale_standard,
--     parent_category_name,
--     cv,
--     int_fc_qty,
--     log,
--     upper_limit_cv,
--     min_upper_limit_cv,
--     max_upper_limit_cv,
--     upper_limit_cv_new,
--     CASE 
--         WHEN cv > upper_limit_cv_new THEN upper_limit_cv_new * forecast_qty
--         ELSE sale_standard
--     END AS new_std,
--     CASE 
--         WHEN cv >upper_limit_cv_new THEN 1
--         ELSE 0
--     END AS std_fix_sign
--     from (
-- SELECT 
--     f.store_code,
--     f.material_code,
--     f.biz_date,
--     f.forecast_qty,
--     f.sale_avg,
--     f.sale_standard,
--     f.parent_category_name,
--     f.cv,
--     f.int_fc_qty,
--     f.std_fix_sign,
--     f.new_std,
--     f.log,
--     l.upper_limit_cv,
--     a.min_upper_limit_cv,
--     a.max_upper_limit_cv,
--     IF(
--         l.upper_limit_cv IS NULL AND f.int_fc_qty > 0,
--         a.max_upper_limit_cv,
--         IF(
--             l.upper_limit_cv IS NULL AND f.int_fc_qty < 0,
--             a.min_upper_limit_cv,
--             l.upper_limit_cv
--         )
--     ) AS upper_limit_cv_new
-- FROM 
--     uat.fc_data_temp f
-- LEFT JOIN 
--     uat.limit_data_temp l
-- ON 
--     f.parent_category_name = l.parent_category_name
--     AND f.int_fc_qty = l.int_fc_qty
-- LEFT JOIN 
--     uat.limit_data_agg a
-- ON 
--     f.parent_category_name = a.parent_category_name);

-- -- 最终结果表
-- DROP table if EXISTS uat.fc_data_final_a;
-- create table uat.fc_data_final_a as 
-- with claim_data as( --- 1年没更新了
--     select 
--     store_code,material_code,
--         cast(nvl(claim_ratio,0) as FLOAT ) as claim_ratio
--         ,cast(nvl(loss_ratio,0) as FLOAT ) as loss_ratio,
--         cast(nvl(claim_loss_ratio,0) as FLOAT) as claim_loss_ratio
--     FROM 
--     alg_prd.ads_algo_material_claim_di
--     WHERE 
--     NVL(claim_loss_ratio,0) > 0 
--     AND ds = ${ds} 
-- ),
-- fc_tab_data as(
--      SELECT store_code
--             ,SUM(forecast_qty) AS fc_table
--             ,ds AS biz_date
--     FROM alg_prd.ads_forecast_table_evaluation_di
--     WHERE ds >= ${ds}
--     AND model = 'final'
--     GROUP BY store_code,ds 
-- ),
-- divides_data  as(
--     select store_code, material_code, nvl(divides,'N') as divides from (
--     select a.*,b.store_code
--     from
--     (select shop_id AS pos_store_id,material_code,is_abc as divides
--     FROM 
--     alg_prd.dwd_algo_material_grading_wi 
--     WHERE 
--     ws = MAX_PT('alg_prd.dwd_algo_material_grading_wi')
--     ) a
--     left join
--     (
--     select 
--     store_code,pos_store_id
--     from
--     cmdm.dim_pub_store_basic
--     where
--     ds=max_pt('cmdm.dim_pub_store_basic')
--     ) b
--     on a.pos_store_id=b.pos_store_id)
-- )，
-- --下述完成拼接
-- merge1 as(
-- SELECT 
--     a.store_code,
--     a.material_code,
--     a.biz_date,
--     forecast_qty,
--     sale_avg,
--     sale_standard,
--     parent_category_name,
--     cv,
--     int_fc_qty,
--     std_fix_sign,
--     new_std,
--     log,
--     b.claim_ratio,
--     b.loss_ratio,
--     b.claim_loss_ratio,
--     d.divides,
--     c.fc_table
-- FROM 
--     uat.fc_data_final a
--     left JOIN claim_data b on a.store_code=b.store_code and a.material_code=b.material_code
--     left JOIN fc_tab_data c on a.store_code=c.store_code and a.biz_date=c.biz_date
--     left JOIN divides_data d on a.store_code=d.store_code and a.material_code=d.material_code)
-- select * from merge1;

-- --- 拼接json


-- ---
-- drop table if EXISTS uat.temp_hzy_onthewaytest_d;
-- create table uat.temp_hzy_onthewaytest_d as
-- WITH  temp_json_data AS(
-- SELECT
--     store_code,
--     material_code,
--     biz_date,
--         to_json(named_struct(
--             'forecast_qty', round(forecast_qty, 4),
--             'new_std', round(new_std, 4),
--             'sale_standard', round(sale_standard, 4),
--             'std_fix_sign', round(std_fix_sign, 4),
--             'divides', divides,
--             'claim_ratio', round(claim_ratio, 4),
--             'loss_ratio', round(loss_ratio, 4),
--             'claim_loss_ratio', round(claim_loss_ratio, 4),
--             'fc_table', round(fc_table, 4)
--         )
--     ) AS json_data
-- FROM
--     uat.fc_data_final_a)
-- select store_code,material_code,
--     COLLECT_LIST(
--         to_json(MAP(biz_date,json_data
--         )))
--      AS json_data from temp_json_data GROUP BY store_code,material_code;

--  --- 完成
-- set odps.sql.python.version=cp37;
-- DROP TABLE if exists uat.temp_hzy_onthewaytest_e;
-- CREATE table uat.temp_hzy_onthewaytest_e as
--  select store_code,material_code,consist_json(json_data) as json_data
--  from uat.temp_hzy_onthewaytest_d a;

 --- V2 版本
drop table if EXISTS uat.hzy_std_fix_reload_1;
set odps.sql.type.system.odps2 = true;
--- 没有 0填充
set odps.sql.hive.compatible=true;
set odps.sql.python.version=cp37;
CREATE table if not exists uat.hzy_std_fix_reload_1 as
WITH  fc_data_temp AS(
SELECT 
    a.store_code,
    a.material_code,
    a.biz_date,
    a.forecast_qty,
    nvl(b.sale_avg,0) as sale_avg,
    nvl(b.sale_standard,0) as sale_standard,
    c.parent_category_name,
    CASE WHEN a.forecast_qty > 0 THEN b.sale_standard / a.forecast_qty ELSE 0 END AS cv,
    round(LOG(2,a.forecast_qty*10),0) as int_fc_qty,
    0 AS std_fix_sign,
    b.sale_standard AS new_std,
    '' AS log
FROM 
    alg_prd.ads_forecast_dish_sale_data_di a
LEFT JOIN 
    (
        SELECT 
            store_code, material_code, biz_date, sale_avg, sale_standard
        FROM 
            (
                SELECT 
                    store_code, material_code, biz_date, sale_avg, sale_standard,
                    ROW_NUMBER() OVER (PARTITION BY store_code, material_code, biz_date ORDER BY etl_time DESC) AS rn
                FROM 
                    alg_prd.dwd_forecast_dish_psd_di
                WHERE 
                    ds BETWEEN DATE_FORMAT(DATE_SUB(TO_DATE(${ds}, 'yyyyMMdd'), 7), 'yyyyMMdd') 
                    AND ${ds}
                    AND biz_date >= ${ds}
            ) t
        WHERE 
            rn = 1
    ) b
ON 
    a.biz_date = b.biz_date
    AND a.store_code = b.store_code
    AND a.material_code = b.material_code
LEFT JOIN 
    (
        SELECT 
            material_code, parent_category_name
        FROM 
            udi.src_chain_scm_material_category_rel_df
        WHERE 
            ds = MAX_PT('udi.src_chain_scm_material_category_rel_df')
    ) c
ON 
    a.material_code = c.material_code
WHERE 
    a.ds = MAX_PT('alg_prd.ads_forecast_dish_sale_data_di')
    AND a.biz_date >= ${ds}),
---
-- 创建临时表存储 limit_data 的结果
limit_data_temp AS(
SELECT 
    parent_category_name,
    CAST(forecast_level AS FLOAT) AS int_fc_qty,
    CAST(upper_limit_cv AS FLOAT) AS upper_limit_cv
FROM 
    alg_prd.src_algo_material_forecast_std_cv_data
WHERE 
    ds = MAX_PT('alg_prd.src_algo_material_forecast_std_cv_data')),

-- 计算每个 parent_category_name 的 upper_limit_cv 的最小值和最大值
limit_data_agg AS(
SELECT 
    parent_category_name,
    MIN(upper_limit_cv) AS min_upper_limit_cv,
    MAX(upper_limit_cv) AS max_upper_limit_cv
FROM 
    limit_data_temp
GROUP BY 
    parent_category_name)

-- 合并数据并计算新的标准差
,fc_data_final AS(
        SELECT store_code,
            material_code,
            biz_date,
            forecast_qty,
            sale_avg,
            sale_standard,
            parent_category_name,
            cv,
            int_fc_qty,
            log,
            upper_limit_cv,
            min_upper_limit_cv,
            max_upper_limit_cv,
            upper_limit_cv_new,
            CASE 
                WHEN cv > upper_limit_cv_new THEN upper_limit_cv_new * forecast_qty
                ELSE sale_standard
            END AS new_std,
            CASE 
                WHEN cv >upper_limit_cv_new THEN 1
                ELSE 0
            END AS std_fix_sign
            from (
        SELECT 
            f.store_code,
            f.material_code,
            f.biz_date,
            f.forecast_qty,
            f.sale_avg,
            f.sale_standard,
            f.parent_category_name,
            f.cv,
            f.int_fc_qty,
            f.std_fix_sign,
            f.new_std,
            f.log,
            l.upper_limit_cv,
            a.min_upper_limit_cv,
            a.max_upper_limit_cv,
            IF(
                l.upper_limit_cv IS NULL AND f.int_fc_qty > 0,
                a.max_upper_limit_cv,
                IF(
                    l.upper_limit_cv IS NULL AND f.int_fc_qty < 0,
                    a.min_upper_limit_cv,
                    l.upper_limit_cv
                )
            ) AS upper_limit_cv_new
        FROM 
            fc_data_temp f
        LEFT JOIN 
            limit_data_temp l
        ON 
            f.parent_category_name = l.parent_category_name
            AND f.int_fc_qty = l.int_fc_qty
        LEFT JOIN 
            limit_data_agg a
        ON 
            f.parent_category_name = a.parent_category_name)),
-- 最终结果表
claim_data as( --- 1年没更新了
    select 
    store_code,material_code,
        cast(nvl(claim_ratio,0) as FLOAT ) as claim_ratio
        ,cast(nvl(loss_ratio,0) as FLOAT ) as loss_ratio,
        cast(nvl(claim_loss_ratio,0) as FLOAT) as claim_loss_ratio
    FROM 
    alg_prd.ads_algo_material_claim_di
    WHERE 
    NVL(claim_loss_ratio,0) > 0 
    AND ds = ${ds} 
),
fc_tab_data as(
     SELECT store_code
            ,SUM(forecast_qty) AS fc_table
            ,ds AS biz_date
    FROM alg_prd.ads_forecast_table_evaluation_di
    WHERE ds >= ${ds}
    AND model = 'final'
    GROUP BY store_code,ds 
),
divides_data  as(
    select store_code, material_code, nvl(divides,'N') as divides from (
    select a.*,b.store_code
    from
    (select shop_id AS pos_store_id,material_code,is_abc as divides
    FROM 
    alg_prd.dwd_algo_material_grading_wi 
    WHERE 
    ws = MAX_PT('alg_prd.dwd_algo_material_grading_wi')
    ) a
    left join
    (
    select 
    store_code,pos_store_id
    from
    cmdm.dim_pub_store_basic
    where
    ds=max_pt('cmdm.dim_pub_store_basic')
    ) b
    on a.pos_store_id=b.pos_store_id)
)，
--下述完成拼接
merge1 as(
SELECT 
    a.store_code,
    a.material_code,
    a.biz_date,
    forecast_qty,
    sale_avg,
    sale_standard,
    parent_category_name,
    cv,
    int_fc_qty,
    std_fix_sign,
    new_std,
    log,
    cast(nvl(b.claim_ratio,0) as FLOAT ) as claim_ratio,
    cast(nvl(b.loss_ratio,0) as FLOAT ) as loss_ratio,
    cast(nvl(b.claim_loss_ratio,0) as FLOAT) as claim_loss_ratio,
    nvl(d.divides,'N') as divides,
    cast(nvl(c.fc_table,0) as FLOAT ) as fc_table
FROM 
    fc_data_final a
    left JOIN claim_data b on a.store_code=b.store_code and a.material_code=b.material_code
    left JOIN fc_tab_data c on a.store_code=c.store_code and a.biz_date=c.biz_date
    left JOIN divides_data d on a.store_code=d.store_code and a.material_code=d.material_code),

--- 拼接json
temp_json_data AS(
SELECT
    store_code,
    material_code,
    biz_date,
        to_json(named_struct(
            'forecast_qty', round(forecast_qty, 4),
            'new_std', round(new_std, 4),
            'sale_standard', round(sale_standard, 4),
            'std_fix_sign', round(std_fix_sign, 4),
            'divides', divides,
            'claim_ratio', round(claim_ratio, 4),
            'loss_ratio', round(loss_ratio, 4),
            'claim_loss_ratio', round(claim_loss_ratio, 4),
            'fc_table', round(fc_table, 4),
            'int_fc_qty',int_fc_qty
        )
    ) AS json_data
FROM
    merge1),

temp_json_data2 as (
    select store_code,material_code,
        COLLECT_LIST(
            to_json(MAP(biz_date,json_data
            )))
        AS json_data from temp_json_data GROUP BY store_code,material_code
),
 --- 完成
temp_hzy_onthewaytest_e as(
    select store_code,material_code,consist_json(json_data) as json_data
    from temp_json_data2 a)

SELECT * from temp_hzy_onthewaytest_e;



---
-- select COUNT(1) from uat.hzy_std_fix_reload_1 where   
--     store_code in (select store_code from uat.fc_data_final_a where fc_table is NULL GROUP BY store_code);
-- ---
-- select COUNT(1) from alg_prd.ads_forecast_dish_sale_data_fusion_di 
-- where ds= 20250217 and  
--     store_code in (select store_code from uat.fc_data_final_a where fc_table is NULL GROUP BY store_code);
-- -- and store_code='100632' and material_code='4021984';

-- ---
-- select store_code from uat.fc_data_final_a where fc_table is NULL GROUP BY store_code;

-- ---
-- -- 闭店
-- SELECT *  FROM cmdm.dim_pub_store_basic where ds=MAX_PT('cmdm.dim_pub_store_basic') and  
--     store_code in (select store_code from uat.fc_data_final_a where fc_table is NULL GROUP BY store_code);


-- --- 对比差异
select * from(
select a.*,b.fc_list as f1,GET_JSON_OBJECT(a.fc_list,'$.20250217') as l1,
                            GET_JSON_OBJECT(GET_JSON_OBJECT(a.fc_list,'$.20250217'),'$.std_fix_sign') as fix1,
                            GET_JSON_OBJECT(GET_JSON_OBJECT(a.fc_list,'$.20250217'),'$.new_std') as std1,  
                            GET_JSON_OBJECT(b.fc_list,'$.20250217') as l2,
                            GET_JSON_OBJECT(GET_JSON_OBJECT(b.fc_list,'$.20250217'),'$.std_fix_sign') as fix2,
                            GET_JSON_OBJECT(GET_JSON_OBJECT(b.fc_list,'$.20250217'),'$.new_std') as std2

from (select * from alg_prd.ads_forecast_data_fusion_std_fix_di where ds=20250217) a
left JOIN (select * from alg_prd.ads_forecast_dish_sale_data_fusion_di where ds= 20250217) b
on a.store_code=b.store_code and a.material_code = b.material_code)
 where std1!=std2;
-- --
-- ---
-- select std_fix_sign,COUNT(1) from uat.fc_data_final_a  GROUP BY std_fix_sign;

-- ---
-- SELECT * from uat.fc_data_final where store_code='100656' and material_code = '3728018';

-- SELECT * from uat.fc_data_temp where store_code='100656' and material_code = '3728018';
-- ---
-- set odps.sql.type.system.odps2 = true;
-- --- 没有 0填充
-- set odps.sql.hive.compatible=true;
-- SELECT 
--     a.store_code,
--     a.material_code,
--     a.biz_date,
--     a.forecast_qty,
--     nvl(b.sale_avg,0) as sale_avg,
--     nvl(b.sale_standard,0) as sale_standard,
--     c.parent_category_name,
--     CASE WHEN a.forecast_qty > 0 THEN b.sale_standard / a.forecast_qty ELSE 0 END AS cv,
--     CAST(LOG(a.forecast_qty * 10, 2) AS INT) AS int_fc_qty,
--     0 AS std_fix_sign,
--     b.sale_standard AS new_std,
--     '' AS log
-- FROM 
--     alg_prd.ads_forecast_dish_sale_data_di a
-- LEFT JOIN 
--     (
--         SELECT 
--             store_code, material_code, biz_date, sale_avg, sale_standard
--         FROM 
--             (
--                 SELECT 
--                     store_code, material_code, biz_date, sale_avg, sale_standard,
--                     ROW_NUMBER() OVER (PARTITION BY store_code, material_code, biz_date ORDER BY etl_time DESC) AS rn
--                 FROM 
--                     alg_prd.dwd_forecast_dish_psd_di
--                 WHERE 
--                     ds BETWEEN DATE_FORMAT(DATE_SUB(TO_DATE(${ds}, 'yyyyMMdd'), 7), 'yyyyMMdd') 
--                     AND ${ds}
--                     AND biz_date >= ${ds}
--             ) t
--         WHERE 
--             rn = 1
--     ) b
-- ON 
--     a.biz_date = b.biz_date
--     AND a.store_code = b.store_code
--     AND a.material_code = b.material_code
-- LEFT JOIN 
--     (
--         SELECT 
--             material_code, parent_category_name
--         FROM 
--             udi.src_chain_scm_material_category_rel_df
--         WHERE 
--             ds = MAX_PT('udi.src_chain_scm_material_category_rel_df')
--     ) c
-- ON 
--     a.material_code = c.material_code
-- WHERE 
--     a.ds = MAX_PT('alg_prd.ads_forecast_dish_sale_data_di')
--     AND a.biz_date >= ${ds} and a.store_code='100656' and a.material_code='1013209' and a.biz_date='20250217';
-- --
-- SELECT  round(LOG(2,15.57 * 10),0);

-- ---
-- set odps.sql.type.system.odps2 = true;
-- --- 没有 0填充
-- set odps.sql.hive.compatible=true;
-- -- CREATE  TABLE uat.fc_data_temp AS
-- SELECT 
--     a.store_code,
--     a.material_code,
--     a.biz_date,
--     a.forecast_qty,
--     LOG(2,a.forecast_qty) as int_fc_qty,
--     0 AS std_fix_sign,
--     '' AS log
-- FROM 
--     alg_prd.ads_forecast_dish_sale_data_di a

-- WHERE 
--     a.ds = MAX_PT('alg_prd.ads_forecast_dish_sale_data_di')
--     AND a.biz_date >= ${ds} and a.store_code='100656' and a.material_code = '3728018';