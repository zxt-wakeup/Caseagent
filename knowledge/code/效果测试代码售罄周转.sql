--- 
-- select store_code,material_code,COUNT(1) from alg_prd_dev.hzy_calc_score_1128_for GROUP BY store_code,material_code;

-- --- 
-- select store_code,material_code,COUNT(1)  from     alg_prd_dev.ads_material_recommend_num_di
--     WHERE ds = '${today}'  AND SUBSTR(version,9,2) = 11
--     AND status IN (0,3) GROUP BY store_code,material_code;
select version
    FROM 
        alg_prd_dev.ads_material_recommend_num_di
    -- WHERE ds >= '${today}'  AND SUBSTR(version,9,2) = 11 and version = '20241130115247'
    WHERE ds >= '${today}'  AND SUBSTR(version,9,2) = 11  GROUP BY VERSION;
-- ---
-- select *  from     alg_prd_dev.ads_material_recommend_num_di
--     WHERE ds = '${today}'  AND SUBSTR(version,9,2) = 11
--     AND status IN (0,3) and  store_code = '105196' and material_code = '3004752';
SELECT version,SUBSTR(version,1,10),ROW_NUMBER() OVER(PARTITION BY SUBSTR(VERSION,1,10) ORDER BY VERSION DESC) 
from (select version from alg_prd_dev.ads_material_recommend_num_di where ds>='${today}' GROUP BY version);
----
set odps.sql.type.system.odps2 = true;
drop table if EXISTS alg_prd_dev.hzy_calc_score_1128;
CREATE table alg_prd_dev.hzy_calc_score_1128 as
WITH table1 AS 
    (SELECT 
        store_code,shopname,material_code,material_name,GET_JSON_OBJECT(calc_log,'$.route_categories') AS route_categories,ds
        ,IF(GET_JSON_OBJECT(calc_log,'$.tgt_inv.recent_order_forbid_date_cnt') = '1','日配','非日配') AS shop_type
    FROM 
        alg_prd_dev.ads_material_recommend_num_di
    -- WHERE ds >= '${today}'  AND SUBSTR(version,9,2) = 11 and version = '20241130115247'
    WHERE ds >= '${today}'  AND SUBSTR(version,9,2) = 11 
    AND status IN (0,3) and 
    version in (select version from (SELECT version,SUBSTR(version,1,10),ROW_NUMBER() OVER(PARTITION BY SUBSTR(VERSION,1,10) ORDER BY VERSION DESC)  as rn
                                    from (select version from alg_prd_dev.ads_material_recommend_num_di where ds>='${today}' GROUP BY version)) where rn=1)
    )
--门店实际数据，替换物料集维度
,table2 AS  
    (SELECT 
        store_code,material_code,ds,order_data,inventory,reduce_sale_out,order_date_recommend,order_date_real_order,order_date_recommend_byyy,forecast
    FROM alg_prd_dev.ads_seal_stock_all_index_di_add_for_test
    WHERE ds >= '${today}'
    AND (inventory > 0 or (inventory + (order_date_recommend - order_date_real_order)) > 0)
    )
,table3 as(
    select * from alg_prd_dev.ads_algo_material_recommend_check_df where ds >= '${todayhh}'
)
-- INSERT OVERWRITE TABLE uat.liujie_002 
SELECT 
    a.shopname,a.store_code,a.material_code,a.material_name,a.route_categories,c.ds AS busi_date
    ,b.parent_category_name,c.inventory,c.reduce_sale_out,c.order_date_recommend
    ,c.order_date_recommend_byyy,c.order_date_real_order,shop_type
    ,IF(c.inventory > c.reduce_sale_out,'门店未售罄','门店售罄') AS 门店是否售罄
    ,IF((c.inventory+(c.order_date_recommend - c.order_date_real_order)) > c.reduce_sale_out,'算法未售罄','算法售罄') AS 算法是否售罄
    ,IF((c.inventory+(d.recommendnum - c.order_date_real_order)) > c.reduce_sale_out,'算法未售罄','算法售罄') AS 算法是否售罄新
    ,IF((c.inventory+(c.forecast - c.order_date_real_order)) > c.reduce_sale_out,'算法未售罄','算法售罄') AS 算法是否售罄预测

    ,ROUND(c.inventory / c.reduce_sale_out) 门店周转
    ,ROUND((c.inventory+(c.order_date_recommend - c.order_date_real_order)) / c.reduce_sale_out) 算法周转
    ,ROUND((c.inventory+(c.forecast - c.order_date_real_order)) / c.reduce_sale_out) 算法周转预测

    ,ROUND((c.inventory+(d.recommendnum - c.order_date_real_order)) / c.reduce_sale_out) 算法周转新
    ,c.order_data
    ,d.recommendnum
FROM 
    table1 a 
INNER JOIN 
    (SELECT 
        material_code,category_name,parent_category_name,category_id,parent_category_id
    FROM 
        udi.src_chain_scm_material_category_rel_df
    WHERE ds = MAX_PT ('udi.src_chain_scm_material_category_rel_df')
    ) b  
ON  a.material_code = b.material_code 
INNER JOIN 
    table2 c  
ON  a.store_code = c.store_code AND a.material_code = c.material_code AND a.ds = c.order_data
INNER JOIN 
    table3 d
ON  a.store_code = d.store_code AND a.material_code = d.material_code AND SUBSTR(d.ds, 1, 8) = c.order_data
;



--- 

-- SELECT parent_category_name,order_data,sum(if(门店是否售罄 = '门店售罄',1,0))/COUNT(1) as 门店售罄率,
-- sum(if(算法是否售罄 = '算法售罄',1,0))/COUNT(1) as 算法售罄率,
-- sum(if(算法是否售罄新 = '算法售罄',1,0))/COUNT(1) as 算法售罄率新,
-- sum(if(算法是否售罄预测 = '算法售罄',1,0))/COUNT(1) as 算法是否售罄预测,
-- avg(门店周转) as 门店周转,avg(算法周转) as 算法周转,avg(算法周转预测) as 算法周转预测,avg(算法周转新) AS 算法周转新,
-- SUM(IF(order_date_real_order = order_date_recommend,1,0)) / COUNT(1) AS 门店采纳算法率old,
-- SUM(IF(order_date_recommend_byyy = order_date_recommend,1,0)) / COUNT(1) AS 运营采纳算法率old,
-- SUM(IF(order_date_real_order = recommendnum,1,0)) / COUNT(1) AS 门店采纳算法率,
-- SUM(IF(order_date_recommend_byyy = recommendnum,1,0)) / COUNT(1) AS 运营采纳算法率
-- from alg_prd_dev.hzy_calc_score_1128
-- WHERE route_categories in ('冷藏','短保品') GROUP BY parent_category_name,order_data;


--- alg_prd.dwd_algo_material_strategy_optimize_di
-- 分类别
SELECT a.parent_category_name,order_data,if(b.is_rate_30<0.4,1,0) as gp1,sum(if(门店是否售罄 = '门店售罄',1,0))/COUNT(1) as 门店售罄率,
sum(if(算法是否售罄 = '算法售罄',1,0))/COUNT(1) as 算法售罄率,
sum(if(算法是否售罄新 = '算法售罄',1,0))/COUNT(1) as 算法售罄率新,
avg(门店周转) as 门店周转,avg(算法周转) as 算法周转,avg(算法周转新) AS 算法周转新,
SUM(IF(a.order_date_real_order = order_date_recommend,1,0)) / COUNT(1) AS 门店采纳算法率old,
SUM(IF(order_date_recommend_byyy = order_date_recommend,1,0)) / COUNT(1) AS 运营采纳算法率old,
SUM(IF(a.order_date_real_order = recommendnum,1,0)) / COUNT(1) AS 门店采纳算法率,
SUM(IF(order_date_recommend_byyy = recommendnum,1,0)) / COUNT(1) AS 运营采纳算法率,
sum(abs(order_date_recommend - a.order_date_real_order))/sum(a.order_date_real_order) as 综合偏差率,
sum(if((order_date_recommend-a.order_date_real_order)>0,(order_date_recommend-a.order_date_real_order),0)) /sum(a.order_date_real_order) as 正向偏差,
sum(if((order_date_recommend-a.order_date_real_order)<0,-1*(order_date_recommend-a.order_date_real_order),0)) /sum(a.order_date_real_order) as 负向偏差,
COUNT(1)
from alg_prd_dev.hzy_calc_score_1128 a 
left JOIN (select * from alg_prd.dwd_algo_material_strategy_optimize_di  where ds = MAX_PT('alg_prd.dwd_algo_material_strategy_optimize_di'))b ON a.shopname = b.store_name and a.material_code = b.material_code
WHERE route_categories in ('冷藏','短保品') GROUP BY a.parent_category_name,order_data,if(b.is_rate_30<0.4,1,0);

---
SELECT order_data,if(b.is_rate_30<0.4,1,0) as gp1,sum(if(门店是否售罄 = '门店售罄',1,0))/COUNT(1) as 门店售罄率,
sum(if(算法是否售罄 = '算法售罄',1,0))/COUNT(1) as 算法售罄率,
avg(门店周转) as 门店周转,avg(算法周转) as 算法周转,

SUM(IF(a.order_date_real_order = order_date_recommend,1,0)) / COUNT(1) AS 门店采纳算法率old,
SUM(IF(order_date_recommend_byyy = order_date_recommend,1,0)) / COUNT(1) AS 运营采纳算法率old,
SUM(IF(a.order_date_real_order = recommendnum,1,0)) / COUNT(1) AS 门店采纳算法率,
SUM(IF(order_date_recommend_byyy = recommendnum,1,0)) / COUNT(1) AS 运营采纳算法率,
sum(abs(order_date_recommend - a.order_date_real_order))/sum(a.order_date_real_order) as 综合偏差率,
sum(if((order_date_recommend-a.order_date_real_order)>0,(order_date_recommend-a.order_date_real_order),0)) /sum(a.order_date_real_order) as 正向偏差,
sum(if((order_date_recommend-a.order_date_real_order)<0,-1*(order_date_recommend-a.order_date_real_order),0)) /sum(a.order_date_real_order) as 负向偏差,
COUNT(1)
from alg_prd_dev.hzy_calc_score_1128 a 
left JOIN (select * from alg_prd.dwd_algo_material_strategy_optimize_di  where ds = MAX_PT('alg_prd.dwd_algo_material_strategy_optimize_di'))b ON a.shopname = b.store_name and a.material_code = b.material_code
WHERE route_categories in ('冷藏','短保品') GROUP BY order_data,if(b.is_rate_30<0.4,1,0);
---
SELECT if(b.is_rate_30<0.4,1,0) as gp1,sum(if(门店是否售罄 = '门店售罄',1,0))/COUNT(1) as 门店售罄率,
sum(if(算法是否售罄 = '算法售罄',1,0))/COUNT(1) as 算法售罄率,
avg(门店周转) as 门店周转,avg(算法周转) as 算法周转,
SUM(IF(a.order_date_real_order = order_date_recommend,1,0)) / COUNT(1) AS 门店采纳算法率old,
SUM(IF(order_date_recommend_byyy = order_date_recommend,1,0)) / COUNT(1) AS 运营采纳算法率old,
SUM(IF(a.order_date_real_order = recommendnum,1,0)) / COUNT(1) AS 门店采纳算法率,
SUM(IF(order_date_recommend_byyy = recommendnum,1,0)) / COUNT(1) AS 运营采纳算法率,
sum(abs(order_date_recommend - a.order_date_real_order))/sum(a.order_date_real_order) as 综合偏差率,
sum(if((order_date_recommend-a.order_date_real_order)>0,(order_date_recommend-a.order_date_real_order),0)) /sum(a.order_date_real_order) as 正向偏差,
sum(if((order_date_recommend-a.order_date_real_order)<0,-1*(order_date_recommend-a.order_date_real_order),0)) /sum(a.order_date_real_order) as 负向偏差,
COUNT(1)
from alg_prd_dev.hzy_calc_score_1128 a 
left JOIN (select * from alg_prd.dwd_algo_material_strategy_optimize_di  where ds = MAX_PT('alg_prd.dwd_algo_material_strategy_optimize_di'))b ON a.shopname = b.store_name and a.material_code = b.material_code
WHERE route_categories in ('冷藏','短保品') GROUP BY if(b.is_rate_30<0.4,1,0);

---
SELECT if(b.is_rate_30<0.4,1,0) as gp1,sum(if(门店是否售罄 = '门店售罄',1,0))/COUNT(1) as 门店售罄率,
sum(if(算法是否售罄 = '算法售罄',1,0))/COUNT(1) as 算法售罄率,
avg(门店周转) as 门店周转,avg(算法周转) as 算法周转,
SUM(IF(a.order_date_real_order = order_date_recommend,1,0)) / COUNT(1) AS 门店采纳算法率old,
SUM(IF(order_date_recommend_byyy = order_date_recommend,1,0)) / COUNT(1) AS 运营采纳算法率old,
SUM(IF(a.order_date_real_order = recommendnum,1,0)) / COUNT(1) AS 门店采纳算法率,
SUM(IF(order_date_recommend_byyy = recommendnum,1,0)) / COUNT(1) AS 运营采纳算法率,
sum(abs(order_date_recommend - a.order_date_real_order))/sum(a.order_date_real_order) as 综合偏差率,
sum(if((order_date_recommend-a.order_date_real_order)>0,(order_date_recommend-a.order_date_real_order),0)) /sum(a.order_date_real_order) as 正向偏差,
sum(if((order_date_recommend-a.order_date_real_order)<0,-1*(order_date_recommend-a.order_date_real_order),0)) /sum(a.order_date_real_order) as 负向偏差,
COUNT(1)
from alg_prd_dev.hzy_calc_score_1128 a 
left JOIN (select * from alg_prd.dwd_algo_material_strategy_optimize_di  where ds = MAX_PT('alg_prd.dwd_algo_material_strategy_optimize_di'))b ON a.shopname = b.store_name and a.material_code = b.material_code
WHERE route_categories in ('冷藏','短保品') GROUP BY if(b.is_rate_30<0.4,1,0);
---
SELECT a.parent_category_name,if(b.is_rate_30<0.4,1,0) as gp1,sum(if(门店是否售罄 = '门店售罄',1,0))/COUNT(1) as 门店售罄率,
sum(if(算法是否售罄 = '算法售罄',1,0))/COUNT(1) as 算法售罄率,
avg(门店周转) as 门店周转,avg(算法周转) as 算法周转,
SUM(IF(a.order_date_real_order = order_date_recommend,1,0)) / COUNT(1) AS 门店采纳算法率old,
SUM(IF(order_date_recommend_byyy = order_date_recommend,1,0)) / COUNT(1) AS 运营采纳算法率old,
SUM(IF(a.order_date_real_order = recommendnum,1,0)) / COUNT(1) AS 门店采纳算法率,
SUM(IF(order_date_recommend_byyy = recommendnum,1,0)) / COUNT(1) AS 运营采纳算法率,
sum(abs(order_date_recommend - a.order_date_real_order))/sum(a.order_date_real_order) as 综合偏差率,
sum(if((order_date_recommend-a.order_date_real_order)>0,(order_date_recommend-a.order_date_real_order),0)) /sum(a.order_date_real_order) as 正向偏差,
sum(if((order_date_recommend-a.order_date_real_order)<0,-1*(order_date_recommend-a.order_date_real_order),0)) /sum(a.order_date_real_order) as 负向偏差,
COUNT(1)
from alg_prd_dev.hzy_calc_score_1128 a 
left JOIN (select * from alg_prd.dwd_algo_material_strategy_optimize_di  where ds = MAX_PT('alg_prd.dwd_algo_material_strategy_optimize_di'))b ON a.shopname = b.store_name and a.material_code = b.material_code
WHERE route_categories in ('冷藏','短保品') GROUP BY a.parent_category_name,if(b.is_rate_30<0.4,1,0);
--- 线上
----
set odps.sql.type.system.odps2 = true;
drop table if EXISTS alg_prd_dev.hzy_calc_score_1128_for;
CREATE table alg_prd_dev.hzy_calc_score_1128_for as
WITH table1 AS 
    (SELECT 
        store_code,shopname,material_code,material_name,GET_JSON_OBJECT(calc_log,'$.route_categories') AS route_categories,ds
        ,IF(GET_JSON_OBJECT(calc_log,'$.tgt_inv.recent_order_forbid_date_cnt') = '1','日配','非日配') AS shop_type
    FROM 
        alg_prd.ads_material_recommend_num_di
    WHERE ds >= '${today}'  AND SUBSTR(version,9,2) = 11
    AND status IN (0,3) AND 
    version in (select version from (SELECT version,SUBSTR(version,1,10),ROW_NUMBER() OVER(PARTITION BY SUBSTR(VERSION,1,10) ORDER BY VERSION DESC)  as rn
                                    from (select version from alg_prd.ads_material_recommend_num_di where ds>='${today}' GROUP BY version)) where rn=1)
    )
--门店实际数据，替换物料集维度
,table2 AS  
    (SELECT 
        store_code,material_code,ds,order_data,inventory,reduce_sale_out,order_date_recommend,order_date_real_order,order_date_recommend_byyy,forecast
    FROM alg_prd.ads_seal_stock_all_index_di
    WHERE ds >= '${today}'
    AND (inventory > 0 or (inventory + (order_date_recommend - order_date_real_order)) > 0)
    )
,table3 as(
    select * from alg_prd.ads_algo_material_recommend_check_df where (ds = '${todayhh}' or ds = '${todayhh1}')
)
-- INSERT OVERWRITE TABLE uat.liujie_002 
SELECT 
    a.shopname,a.store_code,a.material_code,a.material_name,a.route_categories,c.ds AS busi_date
    ,b.parent_category_name,c.inventory,c.reduce_sale_out,c.order_date_recommend
    ,c.order_date_recommend_byyy,c.order_date_real_order,shop_type
    ,IF(c.inventory > c.reduce_sale_out,'门店未售罄','门店售罄') AS 门店是否售罄
    ,IF((c.inventory+(c.order_date_recommend - c.order_date_real_order)) > c.reduce_sale_out,'算法未售罄','算法售罄') AS 算法是否售罄
    ,IF((c.inventory+(d.recommendnum - c.order_date_real_order)) > c.reduce_sale_out,'算法未售罄','算法售罄') AS 算法是否售罄新
    ,IF((c.inventory+(c.forecast - c.order_date_real_order)) > c.reduce_sale_out,'算法未售罄','算法售罄') AS 算法是否售罄预测

    ,ROUND(c.inventory / c.reduce_sale_out) 门店周转
    ,ROUND((c.inventory+(c.order_date_recommend - c.order_date_real_order)) / c.reduce_sale_out) 算法周转
    ,ROUND((c.inventory+(c.forecast - c.order_date_real_order)) / c.reduce_sale_out) 算法周转预测

    ,ROUND((c.inventory+(d.recommendnum - c.order_date_real_order)) / c.reduce_sale_out) 算法周转新
    ,c.order_data
    ,d.recommendnum
FROM 
    table1 a 
INNER JOIN 
    (SELECT 
        material_code,category_name,parent_category_name,category_id,parent_category_id
    FROM 
        udi.src_chain_scm_material_category_rel_df
    WHERE ds = MAX_PT ('udi.src_chain_scm_material_category_rel_df')
    ) b  
ON  a.material_code = b.material_code 
INNER JOIN 
    table2 c  
ON  a.store_code = c.store_code AND a.material_code = c.material_code AND a.ds = c.order_data
INNER JOIN 
    table3 d
ON  a.store_code = d.store_code AND a.material_code = d.material_code AND SUBSTR(d.ds, 1, 8) = c.order_data
;

--- 

-- SELECT parent_category_name,order_data,sum(if(门店是否售罄 = '门店售罄',1,0))/COUNT(1) as 门店售罄率,
-- sum(if(算法是否售罄 = '算法售罄',1,0))/COUNT(1) as 算法售罄率,
-- sum(if(算法是否售罄新 = '算法售罄',1,0))/COUNT(1) as 算法售罄率新,
-- sum(if(算法是否售罄预测 = '算法售罄',1,0))/COUNT(1) as 算法是否售罄预测,
-- avg(门店周转) as 门店周转,avg(算法周转) as 算法周转,avg(算法周转预测) as 算法周转预测,avg(算法周转新) AS 算法周转新,
-- SUM(IF(order_date_real_order = order_date_recommend,1,0)) / COUNT(1) AS 门店采纳算法率old,
-- SUM(IF(order_date_recommend_byyy = order_date_recommend,1,0)) / COUNT(1) AS 运营采纳算法率old,
-- SUM(IF(order_date_real_order = recommendnum,1,0)) / COUNT(1) AS 门店采纳算法率,
-- SUM(IF(order_date_recommend_byyy = recommendnum,1,0)) / COUNT(1) AS 运营采纳算法率
-- from alg_prd_dev.hzy_calc_score_1128_for
-- WHERE route_categories in ('冷藏','短保品') GROUP BY parent_category_name,order_data;




SELECT a.parent_category_name,order_data,if(b.is_rate_30<0.4,1,0) as gp1,sum(if(门店是否售罄 = '门店售罄',1,0))/COUNT(1) as 门店售罄率,
sum(if(算法是否售罄 = '算法售罄',1,0))/COUNT(1) as 算法售罄率,
sum(if(算法是否售罄新 = '算法售罄',1,0))/COUNT(1) as 算法售罄率新,
avg(门店周转) as 门店周转,avg(算法周转) as 算法周转,avg(算法周转新) AS 算法周转新,
SUM(IF(a.order_date_real_order = order_date_recommend,1,0)) / COUNT(1) AS 门店采纳算法率old,
SUM(IF(order_date_recommend_byyy = order_date_recommend,1,0)) / COUNT(1) AS 运营采纳算法率old,
SUM(IF(a.order_date_real_order = recommendnum,1,0)) / COUNT(1) AS 门店采纳算法率,
SUM(IF(order_date_recommend_byyy = recommendnum,1,0)) / COUNT(1) AS 运营采纳算法率,
sum(abs(order_date_recommend - a.order_date_real_order))/sum(a.order_date_real_order) as 综合偏差率,
sum(if((order_date_recommend-a.order_date_real_order)>0,(order_date_recommend-a.order_date_real_order),0)) /sum(a.order_date_real_order) as 正向偏差,
sum(if((order_date_recommend-a.order_date_real_order)<0,-1*(order_date_recommend-a.order_date_real_order),0)) /sum(a.order_date_real_order) as 负向偏差,
COUNT(1)
from alg_prd_dev.hzy_calc_score_1128_for a 
left JOIN (select * from alg_prd.dwd_algo_material_strategy_optimize_di  where ds = MAX_PT('alg_prd.dwd_algo_material_strategy_optimize_di'))b ON a.shopname = b.store_name and a.material_code = b.material_code
WHERE route_categories in ('冷藏','短保品') GROUP BY a.parent_category_name,order_data,if(b.is_rate_30<0.4,1,0);

---
SELECT order_data,if(b.is_rate_30<0.4,1,0) as gp1,sum(if(门店是否售罄 = '门店售罄',1,0))/COUNT(1) as 门店售罄率,
sum(if(算法是否售罄 = '算法售罄',1,0))/COUNT(1) as 算法售罄率,
avg(门店周转) as 门店周转,avg(算法周转) as 算法周转,
SUM(IF(a.order_date_real_order = order_date_recommend,1,0)) / COUNT(1) AS 门店采纳算法率old,
SUM(IF(order_date_recommend_byyy = order_date_recommend,1,0)) / COUNT(1) AS 运营采纳算法率old,
SUM(IF(a.order_date_real_order = recommendnum,1,0)) / COUNT(1) AS 门店采纳算法率,
SUM(IF(order_date_recommend_byyy = recommendnum,1,0)) / COUNT(1) AS 运营采纳算法率,
sum(abs(order_date_recommend - a.order_date_real_order))/sum(a.order_date_real_order) as 综合偏差率,
sum(if((order_date_recommend-a.order_date_real_order)>0,(order_date_recommend-a.order_date_real_order),0)) /sum(a.order_date_real_order) as 正向偏差,
sum(if((order_date_recommend-a.order_date_real_order)<0,-1*(order_date_recommend-a.order_date_real_order),0)) /sum(a.order_date_real_order) as 负向偏差,
COUNT(1)
from alg_prd_dev.hzy_calc_score_1128_for a 
left JOIN (select * from alg_prd.dwd_algo_material_strategy_optimize_di  where ds = MAX_PT('alg_prd.dwd_algo_material_strategy_optimize_di'))b ON a.shopname = b.store_name and a.material_code = b.material_code
WHERE route_categories in ('冷藏','短保品') GROUP BY order_data,if(b.is_rate_30<0.4,1,0);
--
SELECT if(b.is_rate_30<0.4,1,0) as gp1,sum(if(门店是否售罄 = '门店售罄',1,0))/COUNT(1) as 门店售罄率,
sum(if(算法是否售罄 = '算法售罄',1,0))/COUNT(1) as 算法售罄率,
avg(门店周转) as 门店周转,avg(算法周转) as 算法周转,
SUM(IF(a.order_date_real_order = order_date_recommend,1,0)) / COUNT(1) AS 门店采纳算法率old,
SUM(IF(order_date_recommend_byyy = order_date_recommend,1,0)) / COUNT(1) AS 运营采纳算法率old,
SUM(IF(a.order_date_real_order = recommendnum,1,0)) / COUNT(1) AS 门店采纳算法率,
SUM(IF(order_date_recommend_byyy = recommendnum,1,0)) / COUNT(1) AS 运营采纳算法率,
sum(abs(order_date_recommend - a.order_date_real_order))/sum(a.order_date_real_order) as 综合偏差率,
sum(if((order_date_recommend-a.order_date_real_order)>0,(order_date_recommend-a.order_date_real_order),0)) /sum(a.order_date_real_order) as 正向偏差,
sum(if((order_date_recommend-a.order_date_real_order)<0,-1*(order_date_recommend-a.order_date_real_order),0)) /sum(a.order_date_real_order) as 负向偏差,
COUNT(1)
from alg_prd_dev.hzy_calc_score_1128_for a 
left JOIN (select * from alg_prd.dwd_algo_material_strategy_optimize_di  where ds = MAX_PT('alg_prd.dwd_algo_material_strategy_optimize_di'))b ON a.shopname = b.store_name and a.material_code = b.material_code
WHERE route_categories in ('冷藏','短保品') GROUP BY if(b.is_rate_30<0.4,1,0);
--
SELECT a.parent_category_name,if(b.is_rate_30<0.4,1,0) as gp1,sum(if(门店是否售罄 = '门店售罄',1,0))/COUNT(1) as 门店售罄率,
sum(if(算法是否售罄 = '算法售罄',1,0))/COUNT(1) as 算法售罄率,
avg(门店周转) as 门店周转,avg(算法周转) as 算法周转,
SUM(IF(a.order_date_real_order = order_date_recommend,1,0)) / COUNT(1) AS 门店采纳算法率old,
SUM(IF(order_date_recommend_byyy = order_date_recommend,1,0)) / COUNT(1) AS 运营采纳算法率old,
SUM(IF(a.order_date_real_order = recommendnum,1,0)) / COUNT(1) AS 门店采纳算法率,
SUM(IF(order_date_recommend_byyy = recommendnum,1,0)) / COUNT(1) AS 运营采纳算法率,
sum(abs(order_date_recommend - a.order_date_real_order))/sum(a.order_date_real_order) as 综合偏差率,
sum(if((order_date_recommend-a.order_date_real_order)>0,(order_date_recommend-a.order_date_real_order),0)) /sum(a.order_date_real_order) as 正向偏差,
sum(if((order_date_recommend-a.order_date_real_order)<0,-1*(order_date_recommend-a.order_date_real_order),0)) /sum(a.order_date_real_order) as 负向偏差,
COUNT(1)
from alg_prd_dev.hzy_calc_score_1128_for a 
left JOIN (select * from alg_prd.dwd_algo_material_strategy_optimize_di  where ds = MAX_PT('alg_prd.dwd_algo_material_strategy_optimize_di'))b ON a.shopname = b.store_name and a.material_code = b.material_code
WHERE route_categories in ('冷藏','短保品') GROUP BY a.parent_category_name,if(b.is_rate_30<0.4,1,0);







--
SELECT 
        COUNT(1)
    FROM 
        alg_prd_dev.ads_material_recommend_num_di
    WHERE ds >= '${today}'  AND SUBSTR(version,9,2) = 11
    AND status IN (0,3) AND 
    version in (select version from (SELECT version,SUBSTR(version,1,10),ROW_NUMBER() OVER(PARTITION BY SUBSTR(VERSION,1,10) ORDER BY VERSION DESC)  as rn
                                    from (select version from alg_prd.ads_material_recommend_num_di where ds>='${today}' GROUP BY version)) where rn=1);

---
select parent_category_name from alg_prd.ads_algo_material_recommend_check_df where ds = 2024120211 GROUP BY parent_category_name;














-- ---
-- SELECT 
--     a.route_categories,turn_day_flag,COUNT(1) AS count_num
--     ,COUNT(1) / MAX(route_categories_num) AS proportion
-- FROM 
--     (SELECT  *
--             ,CASE   WHEN order_date_recommend = order_date_real_order THEN '采纳'
--                     WHEN 门店是否售罄 = '门店未售罄'
--                         AND 算法是否售罄 = '算法未售罄'
--                         AND order_date_recommend < order_date_real_order THEN '算法周转好'
--                     WHEN 门店是否售罄 = '门店售罄' AND 算法是否售罄 = '算法未售罄' THEN '算法周转好'
--                     WHEN 门店是否售罄 = '门店售罄'
--                         AND 算法是否售罄 = '算法售罄'
--                         AND order_date_recommend > order_date_real_order THEN '算法周转好'
--                     ELSE '算法周转差'
--             END turn_day_flag
--     FROM    uat.liujie_002
--     ) a 
-- LEFT JOIN 
--     (SELECT route_categories,COUNT(1) AS route_categories_num  FROM uat.liujie_002 GROUP BY route_categories) b
-- ON  a.route_categories = b.route_categories
-- GROUP BY 
--     a.route_categories,turn_day_flag
-- ;
-- ---
-- SELECT * from hzy_calc_score_1128;

-- ----
-- with table2 AS  
--     (SELECT 
--         store_code,material_code,ds,order_data,inventory,reduce_sale_out,order_date_recommend,order_date_real_order,order_date_recommend_byyy
--     FROM alg_prd.ads_seal_stock_all_index_di
--     WHERE ds >= '20241125'
--     AND (inventory > 0 or (inventory + (order_date_recommend - order_date_real_order)) > 0)
--     ) 
-- select MAX(ds),MAX(order_data) from table2;

-- --- big


-- set odps.sql.type.system.odps2 = true;
-- drop table if EXISTS alg_prd_dev.hzy_calc_score_1128a;
-- CREATE table alg_prd_dev.hzy_calc_score_1128a as
-- WITH table1 AS 
--     (SELECT 
--         store_code,shopname,material_code,material_name,GET_JSON_OBJECT(calc_log,'$.route_categories') AS route_categories,ds
--         ,IF(GET_JSON_OBJECT(calc_log,'$.tgt_inv.recent_order_forbid_date_cnt') = '1','日配','非日配') AS shop_type
--     FROM 
--         alg_prd.ads_material_recommend_num_di
--     WHERE ds >= '20241125' AND ds <= '20241128' AND SUBSTR(version,9,2) = 11
--     AND status IN (0,3)
--     )
-- --门店实际数据，替换物料集维度
-- ,table2 AS  
--     (SELECT 
--         store_code,material_code,ds,order_data,inventory,reduce_sale_out,order_date_recommend,order_date_real_order,order_date_recommend_byyy
--     FROM alg_prd.ads_seal_stock_all_index_di
--     WHERE ds >= '20241125'
--     AND (inventory > 0 or (inventory + (order_date_recommend - order_date_real_order)) > 0)
--     )
-- ,table3 as(
--     select * from alg_prd_dev.ads_algo_material_recommend_check_df where ds = '2024112511'
-- )
-- -- INSERT OVERWRITE TABLE uat.liujie_002 
-- SELECT 
--     a.shopname,a.store_code,a.material_code,a.material_name,a.route_categories,c.ds AS busi_date
--     ,b.parent_category_name,c.inventory,c.reduce_sale_out,c.order_date_recommend
--     ,c.order_date_recommend_byyy,c.order_date_real_order,shop_type
--     ,IF(c.inventory > c.reduce_sale_out,'门店未售罄','门店售罄') AS 门店是否售罄
--     ,IF(c.inventory+(c.order_date_recommend - c.order_date_real_order) > c.reduce_sale_out,'算法未售罄','算法售罄') AS 算法是否售罄
--     ,IF(c.inventory+(d.recommendnum - c.order_date_real_order) > c.reduce_sale_out,'算法未售罄','算法售罄') AS 算法是否售罄新
--     ,ROUND(c.inventory / c.reduce_sale_out) 门店周转
--     ,ROUND(c.inventory+(c.order_date_recommend - c.order_date_real_order) / c.reduce_sale_out) 算法周转
--     ,ROUND(c.inventory+(d.recommendnum - c.order_date_real_order) / c.reduce_sale_out) 算法周转新
--     ,c.order_data
--     ,d.recommendnum
-- FROM 
--     table1 a 
-- INNER JOIN 
--     (SELECT 
--         material_code,category_name,parent_category_name,category_id,parent_category_id
--     FROM 
--         udi.src_chain_scm_material_category_rel_df
--     WHERE ds = MAX_PT ('udi.src_chain_scm_material_category_rel_df')
--     ) b  
-- ON  a.material_code = b.material_code 
-- INNER JOIN 
--     table2 c  
-- ON  a.store_code = c.store_code AND a.material_code = c.material_code AND a.ds = c.order_data

-- INNER JOIN 
--     table3 d
-- ON  a.store_code = d.store_code AND a.material_code = d.material_code AND SUBSTR(d.ds, 1, 8) = c.order_data
-- ;
-- --- 
-- SELECT parent_category_name,order_data,sum(if(门店是否售罄 = '门店售罄',1,0))/COUNT(1) as 门店售罄率,
-- sum(if(算法是否售罄 = '算法售罄',1,0))/COUNT(1) as 算法售罄率,
-- sum(if(算法是否售罄新 = '算法售罄',1,0))/COUNT(1) as 算法售罄率新,
-- avg(门店周转) as 门店周转,avg(算法周转) as 算法周转,avg(算法周转新) AS 算法周转新
-- from alg_prd_dev.hzy_calc_score_1128a
-- WHERE route_categories in ('冷藏','短保品') GROUP BY parent_category_name,order_data;
-- --



-- select * from 
-- alg_prd_dev.ads_material_recommend_num_di WHERE ds = '20241129' and substr(version,9,2) = 11 limit 10;

-- select count(1) from 
-- (SELECT store_name,material_code from alg_prd_dev.ads_algo_material_recommend_check_df where ds = 2024113011 GROUP BY store_name,material_code);

-- SELECT version,COUNT(1) from alg_prd_dev.ads_algo_material_recommend_check_df where ds = 2024113011 GROUP BY version;



-- --- 
-- SELECT 
--         store_code,material_code,ds,order_data,inventory,reduce_sale_out,order_date_recommend,order_date_real_order,order_date_recommend_byyy,forecast
--     FROM alg_prd_dev.ads_seal_stock_all_index_di_add_for_test
--     WHERE ds >= '${today}'
--     AND (inventory > 0 or (inventory + (order_date_recommend - order_date_real_order)) > 0) and order_data = '20241129';


-- ------------
-- CREATE table hzy_sto_linshi_1 as (
--     SELECT * from alg_prd_dev.ads_seal_stock_all_index_di_add_for_test WHERE ds = '20241201'
-- )