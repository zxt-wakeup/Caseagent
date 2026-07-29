--odps sql 
--********************************************************************--
--创建时间:2026-03-07 10:32:38
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
with table1 as (
SELECT
shop_id,
store_name,
area,
material_code,
recommendnum,
CASE
WHEN store_name IN (
'北京新四十三店','北京六十一店','深圳十五店','深圳二十六店',
'深圳十九店','深圳六十二店','深圳三十六店','深圳三十八店','深圳五店'
) THEN '中台化门店'
ELSE '非中台化门店'
END AS 门店标签
FROM argo_2.ads_algo_material_recommend_check_df
WHERE 
    SUBSTR(ds,1,8)>='${start_dt}' and SUBSTR(ds,1,8)<='${end_dt}' and SUBSTR(ds,9,10)=11
    and store_name IN (
    '北京新四十三店','北京六十一店','深圳十五店','深圳二十六店',
    '深圳十九店','深圳六十二店','深圳三十六店','深圳三十八店','深圳五店'
    )
)
select ROUND(sum(recommendnum)/10000,2)  as 推荐量_单位_万
from table1
;


-- 昨日开货数据
with
table2 as (
select store_name,shop_id,material_code,manager_region_name,
parent_category_name,recommendnum,real_order,case WHEN store_name IN (
'北京新四十三店','北京六十一店','深圳十五店','深圳二十六店',
'深圳十九店','深圳六十二店','深圳三十六店','深圳三十八店','深圳五店'
) THEN '中台化门店'
ELSE '非中台化门店'
END AS 门店标签
from argo_2.dwd_algo_seal_stock_all_index_df
where ds >= '${start_dt}' and ds <= '${end_dt}'
    and store_name IN (
    '北京新四十三店','北京六十一店','深圳十五店','深圳二十六店',
    '深圳十九店','深圳六十二店','深圳三十六店','深圳三十八店','深圳五店'
    )
)
select round(sum(real_order)/10000,2) as 开货总量_单位_万
from table2
;

-- 整体采纳量
with table1 as (
SELECT
shop_id,
store_name,
area,
material_code,
recommendnum,
CASE
WHEN store_name IN (
'北京新四十三店','北京六十一店','深圳十五店','深圳二十六店',
'深圳十九店','深圳六十二店','深圳三十六店','深圳三十八店','深圳五店'
) THEN '中台化门店'
ELSE '非中台化门店'
END AS 门店标签
FROM argo_2.ads_algo_material_recommend_check_df
WHERE SUBSTR(ds,1,8)>='${start_dt}' and SUBSTR(ds,1,8)<='${end_dt}' and SUBSTR(ds,9,10)=11
and store_name IN (
'北京新四十三店','北京六十一店','深圳十五店','深圳二十六店',
'深圳十九店','深圳六十二店','深圳三十六店','深圳三十八店','深圳五店'
)
)
,table2 as (
select store_name,shop_id,material_code,
parent_category_name,recommendnum,real_order,case WHEN store_name IN (
'北京新四十三店','北京六十一店','深圳十五店','深圳二十六店',
'深圳十九店','深圳六十二店','深圳三十六店','深圳三十八店','深圳五店'
) THEN '中台化门店'
ELSE '非中台化门店'
END AS 门店标签
from argo_2.dwd_algo_seal_stock_all_index_df
where ds >= '${start_dt}' and ds <= '${end_dt}'
)
,res as (
select 
    shop_id,store_name,area,门店标签,门店开货物料总数,门店采纳数量 
from (
SELECT 
    shop_id,
    store_name,
    area,
    material_code,
    门店标签,
    是否采纳,
    COUNT(*) OVER(PARTITION BY shop_id) AS 门店开货物料总数,
    SUM(是否采纳) OVER(PARTITION BY shop_id) AS 门店采纳数量
FROM (
    SELECT 
        a.shop_id,
        a.store_name,
        area,
        a.material_code,
        a.门店标签,
        CASE WHEN a.recommendnum = b.real_order THEN 1 ELSE 0 END AS 是否采纳
    FROM table1 a
    LEFT JOIN table2 b 
        ON a.shop_id = b.shop_id 
        AND a.material_code = b.material_code
) t 
)GROUP BY shop_id,store_name,area,门店标签,门店开货物料总数,门店采纳数量 )
SELECT round(sum(门店采纳数量)/10000,2) as 采纳量 
FROM res
;




-- 核查下发的门店数
WITH table1 AS (
    SELECT
        shop_id,
        store_name,
        area,
        material_code,
        recommendnum,
        CASE
            WHEN store_name IN (
                '北京新四十三店','北京六十一店','深圳十五店','深圳二十六店',
                '深圳十九店','深圳六十二店','深圳三十六店','深圳三十八店','深圳五店'
            ) THEN '中台化门店'
            ELSE '非中台化门店'
        END AS 门店标签
    FROM argo_2.ads_algo_material_recommend_check_df
    WHERE SUBSTR(ds,1,8)>='${start_dt}' and SUBSTR(ds,1,8)<='${end_dt}' and SUBSTR(ds,9,10)=11
    AND store_name IN (
                '北京新四十三店','北京六十一店','深圳十五店','深圳二十六店',
                '深圳十九店','深圳六十二店','深圳三十六店','深圳三十八店','深圳五店'
            )
)
SELECT 
    COUNT(DISTINCT shop_id) AS 门店数量
FROM table1

;
-- 门店实际营业桌数

SELECT
    SUM(a.real_qty) AS real_table
FROM alg_prd.ads_forecast_table_evaluation_di a
JOIN cmdm.dim_pub_store_basic AS b
    ON a.store_code = b.store_code
WHERE  a.ds >= '${start_dt}' and a.ds <= '${end_dt}'
    AND a.model = 'final'
    AND b.ds = MAX_PT('cmdm.dim_pub_store_basic')
    AND b.store_name IN (
    '北京新四十三店','北京六十一店','深圳十五店','深圳二十六店',
    '深圳十九店','深圳六十二店','深圳三十六店','深圳三十八店','深圳五店'
    ) 



