--odps sql 
--********************************************************************--
--创建时间:2024-07-22 09:51:52
--创建者:黄泽艺-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
-- set odps.sql.type.system.odps2 = true;

-- select store_code,dish_unicode,dish_name,forecast_qty,real_qty from alg_prd.ads_forecast_dish_sale_evaluation_di
-- where ds>20230101 and model='final';

-- select
--     'A' AS flag,
--     store_code,
--     dish_unicode,dish_name
--     ,SUM(a.forecast_qty)/COUNT(1) AS forecast_qty
--     ,SUM(a.real_qty)/COUNT(1) AS real_qty
--     ,SUM(IF(a.forecast_qty>a.real_qty,a.forecast_qty-a.real_qty,0))/SUM(real_qty) AS pdr
--     ,SUM(IF(a.forecast_qty<a.real_qty,a.real_qty-a.forecast_qty,0))/SUM(real_qty) AS ndr
--     ,SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty) AS ddr
--     ,SUM(IF(a.forecast_qty-a.real_qty>5 AND (a.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS a
--     ,SUM(IF(a.real_qty-a.forecast_qty>5 AND (a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS b
--     ,SUM(IF(ABS(a.real_qty-a.forecast_qty)>5 AND ABS(a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS c
-- from( 
-- select store_code,dish_unicode,dish_name,forecast_qty,real_qty from alg_prd.ads_forecast_dish_sale_evaluation_di
-- where ds>=20240620 and ds<20240720 and model='final' and real_qty is not NULL AND forecast_qty is NOT NULL  ) a
-- GROUP BY store_code,dish_unicode,dish_name;



-- select   a.store_code,
--   a.dish_unicode,
--   a.forecast_date,a.forecast_qty as f1,
--   a.forecast_qty+b.forecast_qty as forecast_qty  from alg_prd.dwd_forecast_dish_sale_model_di a left join alg_prd.dwd_forecast_dish_sale_model_di b 
-- on b.store_code= a.store_code and a.dish_unicode=substr(b.dish_unicode,4) and a.forecast_date=b.forecast_date
-- where a.ds>20240701 and b.ds>20240701 and a.source='lgbm_stats' and b.source='lgbm_package';

-- select *, substr(dish_unicode,4) from(
-- select store_code,dish_unicode,forecast_date,count(1) as numb from alg_prd.dwd_forecast_dish_sale_model_di where ds>20240701 and source='lgbm_package'
-- group by store_code,dish_unicode,forecast_date);


-- select * from  alg_prd.ads_forecast_dish_sale_evaluation_di
-- where   model='final' and dish_unicode=73284 and store_code= 105041 and ds=20240718;


-- -- 验证下结果
-- select a.*,b.forecast_qty,c.forecast_qty as 套餐 from  alg_prd.ads_forecast_dish_sale_evaluation_di a
-- join alg_prd.dwd_forecast_dish_sale_model_di  b on a.store_code=b.store_code and a.dish_unicode =b.dish_unicode and a.ds = b.forecast_date
-- join alg_prd.dwd_forecast_dish_sale_model_di  c on a.store_code=c.store_code and a.dish_unicode =substr(c.dish_unicode,4) and a.ds = c.forecast_date

-- where a.ds>20240718 and b.ds>20240718 and c.ds>20240708 and a.model='final' and b.source = 'lgbm_stats' and c.source = 'lgbm_package';
-- --
-- select count(1) from alg_prd.ads_forecast_dish_sale_evaluation_di
-- where ds>20240501 and model='final';


-- select * from alg_prd.dwd_pg_details_dish_df where ds = 20240630;

-- select * from alg_prd.ads_forecast_dish_sale_evaluation_di where ds>20240719;


-- -- 直接将lgb 跟 lgbm_stats  与真实数据做对比，不考虑套餐
-- create table  hzy_sales_predict as
-- with table1 as (
-- select   a.store_code,
--   a.dish_unicode,
--   a.forecast_date,
--   a.forecast_qty as online,
--   b.forecast_qty as history1,
--   c.pay_quantity as real_sales,
--   a.ds,
--   c.dish_name,
--   REPLACE(busi_date, '-', '')  as real_sale_date
-- from alg_prd.dwd_forecast_dish_sale_model_di a left join alg_prd.dwd_forecast_dish_sale_model_di b 
-- on b.store_code= a.store_code and a.dish_unicode=b.dish_unicode and a.forecast_date=b.forecast_date
-- left join (select c2.*,c1.dish_unicode from edw_prd.dws_trd_dish_sale_shop_di c2
--      left join cmdm.dim_itm_dish c1 on c1.mdm_dish_id= c2.dish_connect_stan_id 
--      where c2.ds>20240701 and c1.ds= MAX_PT("alg_prd.dwd_forecast_dish_sale_model_di"))c -- 关连dish_unicode 及 关联真实销量
-- on a.store_code= c.store_code and a.dish_unicode=c.dish_unicode and a.forecast_date=REPLACE(c.busi_date, '-', '') 
-- where a.ds>20240701 and b.ds>20240701 and c.ds>20240701 and a.source='lgbm_stats' and b.source='lgbm'
-- and a.forecast_date = replace(cast(date_add(cast( CONCAT(substr(a.ds, 1, 4),'-',substr(a.ds, 5, 2),'-',substr(a.ds, 7, 2))  as date), 2) as STRING ),'-','') -- 限制出单日期
-- and b.forecast_date = replace(cast(date_add(cast( CONCAT(substr(b.ds, 1, 4),'-',substr(b.ds, 5, 2),'-',substr(b.ds, 7, 2))  as date), 2) as STRING ),'-','')
-- )
-- SELECT * from table1
-- ;


-- SELECT REPLACE(busi_date, '-', '') 
-- FROM edw_prd.dws_trd_dish_sale_shop_di 
-- WHERE ds > '20240701';

-- SELECT date_add(cast( CONCAT(substr('20240701', 1, 4),'-',substr('20240701', 5, 2),'-',substr('20240701', 7, 2))  as date), 2);

-- select
--     'A' AS flag,
--     store_code,
--     dish_unicode,dish_name
--     ,SUM(a.forecast_qty)/COUNT(1) AS forecast_qty
--     ,SUM(a.real_qty)/COUNT(1) AS real_qty
--     ,SUM(IF(a.forecast_qty>a.real_qty,a.forecast_qty-a.real_qty,0))/(SUM(real_qty)+0.01) AS pdr
--     ,SUM(IF(a.forecast_qty<a.real_qty,a.real_qty-a.forecast_qty,0))/(SUM(real_qty)+0.01) AS ndr
--     ,SUM(ABS(a.real_qty-a.forecast_qty))/(SUM(real_qty)+0.01)  AS ddr
--     ,SUM(IF(a.forecast_qty-a.real_qty>5 AND (a.forecast_qty-a.real_qty)/(a.real_qty+0.01)>0.2,1,0))/COUNT(1) AS a
--     ,SUM(IF(a.real_qty-a.forecast_qty>5 AND (a.real_qty-a.forecast_qty)/(a.real_qty+0.01)>0.2,1,0))/COUNT(1) AS b
--     ,SUM(IF(ABS(a.real_qty-a.forecast_qty)>5 AND ABS(a.real_qty-a.forecast_qty)/(a.real_qty+0.01)>0.2,1,0))/COUNT(1) AS c
-- from (select store_code,dish_unicode,dish_name, online as forecast_qty,real_sales as real_qty from hzy_sales_predict) a
-- WHERE  real_qty is not NULL AND forecast_qty is NOT NULL 
-- GROUP BY store_code,dish_unicode,dish_name; 


-- SELECT   COUNT(1) 
-- from hzy_sales_predict a where real_sales>0;


-- with table1 as (
-- select   a.store_code,
--   a.dish_unicode,
--   a.forecast_date,
--   a.forecast_qty as online,
--   b.forecast_qty as history1,
--   c.pay_quantity as real_sales,
--   a.ds,
--   c.dish_name,
--   REPLACE(busi_date, '-', '')  as real_sale_date
-- from alg_prd.dwd_forecast_dish_sale_model_di a left join alg_prd.dwd_forecast_dish_sale_model_di b 
-- on b.store_code= a.store_code and a.dish_unicode=b.dish_unicode and a.forecast_date=b.forecast_date
-- left join (select c2.*,c1.dish_unicode from edw_prd.dws_trd_dish_sale_shop_di c2
--      left join cmdm.dim_itm_dish c1 on c1.mdm_dish_id= c2.dish_connect_stan_id 
--      where c2.ds>'${bizdate}' and c1.ds= MAX_PT("alg_prd.dwd_forecast_dish_sale_model_di"))c -- 关连dish_unicode 及 关联真实销量
-- on a.store_code= c.store_code and a.dish_unicode=c.dish_unicode and a.forecast_date=REPLACE(c.busi_date, '-', '') 
-- where a.ds>'${bizdate}' and b.ds>'${bizdate}' and c.ds>'${bizdate}' and a.ds<20240201 and b.ds<20240201 and c.ds<20240201  and a.source='lgbm_stats' and b.source='lgbm'
-- and a.forecast_date = replace(cast(date_add(cast( CONCAT(substr(a.ds, 1, 4),'-',substr(a.ds, 5, 2),'-',substr(a.ds, 7, 2))  as date), 2) as STRING ),'-','') -- 限制出单日期
-- and b.forecast_date = replace(cast(date_add(cast( CONCAT(substr(b.ds, 1, 4),'-',substr(b.ds, 5, 2),'-',substr(b.ds, 7, 2))  as date), 2) as STRING ),'-','')
-- )


-- select
--     'A' AS flag
--     ,SUM(a.forecast_qty)/COUNT(1) AS forecast_qty
--     ,SUM(a.real_qty)/COUNT(1) AS real_qty
--     ,SUM(IF(a.forecast_qty>a.real_qty,a.forecast_qty-a.real_qty,0))/(SUM(real_qty)+0.01) AS pdr
--     ,SUM(IF(a.forecast_qty<a.real_qty,a.real_qty-a.forecast_qty,0))/(SUM(real_qty)+0.01) AS ndr
--     ,SUM(ABS(a.real_qty-a.forecast_qty))/(SUM(real_qty)+0.01)  AS ddr
--     ,SUM(IF(a.forecast_qty-a.real_qty>5 AND (a.forecast_qty-a.real_qty)/(a.real_qty+0.01)>0.2,1,0))/COUNT(1) AS a
--     ,SUM(IF(a.real_qty-a.forecast_qty>5 AND (a.real_qty-a.forecast_qty)/(a.real_qty+0.01)>0.2,1,0))/COUNT(1) AS b
--     ,SUM(IF(ABS(a.real_qty-a.forecast_qty)>5 AND ABS(a.real_qty-a.forecast_qty)/(a.real_qty+0.01)>0.2,1,0))/COUNT(1) AS c
-- from (select store_code,dish_unicode,dish_name, history1 as forecast_qty,real_sales as real_qty from table1 where real_sales>0) a
-- WHERE  real_qty is not NULL AND forecast_qty is NOT NULL;
-- select
--     'A' AS flag
--     ,SUM(a.forecast_qty)/COUNT(1) AS forecast_qty
--     ,SUM(a.real_qty)/COUNT(1) AS real_qty
--     ,SUM(IF(a.forecast_qty>a.real_qty,a.forecast_qty-a.real_qty,0))/(SUM(real_qty)) AS pdr
--     ,SUM(IF(a.forecast_qty<a.real_qty,a.real_qty-a.forecast_qty,0))/(SUM(real_qty)) AS ndr
--     ,SUM(ABS(a.real_qty-a.forecast_qty))/(SUM(real_qty)+0.01)  AS ddr
--     ,SUM(IF(a.forecast_qty-a.real_qty>5 AND (a.forecast_qty-a.real_qty)/(a.real_qty)>0.2,1,0))/COUNT(1) AS a
--     ,SUM(IF(a.real_qty-a.forecast_qty>5 AND (a.real_qty-a.forecast_qty)/(a.real_qty)>0.2,1,0))/COUNT(1) AS b
--     ,SUM(IF(ABS(a.real_qty-a.forecast_qty)>5 AND ABS(a.real_qty-a.forecast_qty)/(a.real_qty)>0.2,1,0))/COUNT(1) AS c
-- from (select store_code,dish_unicode,dish_name, online as forecast_qty,real_sales as real_qty from table1 where real_sales>0) a
-- WHERE  real_qty is not NULL AND forecast_qty is NOT NULL;

-- select * from uds.ads_itm_sell_out_increase_di where ds=MAX_PT("uds.ads_itm_sell_out_increase_di");


-- 剔除动促、沽清
drop table hzy_sales_predict_240802;
-- CREATE table hzy_sales_predict_240802 AS 
with linshi1 AS 
(
    -- 真实销量表
    SELECT  a.store_code
            ,a.dish_unicode
            ,a.dish_name
            ,a.ds
            ,a.dish_code
            ,SUM(NVL(b.pay_quantity,0) + NVL(b.free_quantity,0) + NVL(b.gift_quantity,0)) AS sale_quantity
    FROM    (
                SELECT  store_code
                        ,dish_unicode
                        ,mdm_dish_id
                        ,ds
                        ,dish_name
                        ,dish_code
                FROM    cmdm.dim_itm_dish
                WHERE   dish_type IN ('1','2')
                AND     is_delete = 'N'
                AND     is_sale = 'Y'
                AND     ds < '${bizdate1}'
                AND     ds > '${bizdate}'
            ) a
    LEFT JOIN   (
                    SELECT  dish_connect_stan_id
                            ,CAST(SUM(pay_quantity) AS BIGINT) pay_quantity
                            ,CAST(SUM(free_quantity) AS BIGINT) free_quantity
                            ,CAST(SUM(gift_quantity) AS BIGINT) gift_quantity
                            ,ds
                    FROM    edw_prd.dws_trd_dish_sale_shop_di -- 真实销量表
                    WHERE   ds < '${bizdate1}'
                    AND     ds > '${bizdate}'
                    GROUP BY dish_connect_stan_id
                             ,ds
                ) b
    ON      a.ds = b.ds
    AND     a.mdm_dish_id = b.dish_connect_stan_id
    GROUP BY a.store_code
             ,a.dish_unicode
             ,a.dish_name
             ,a.dish_code
             ,a.ds
),
 table1 as (
select   a.store_code,
  a.dish_unicode,
  a.forecast_date,
  a.forecast_qty as online,
  b.forecast_qty as history1,
  c.sale_quantity as real_sales,
  a.ds,
--   c.dish_name,
  c.dish_code,
  REPLACE(c.ds, '-', '')  as real_sale_date
from alg_prd.dwd_forecast_dish_sale_model_di a left join alg_prd.dwd_forecast_dish_sale_model_di b 
on b.store_code= a.store_code and a.dish_unicode=b.dish_unicode and a.forecast_date=b.forecast_date
left join linshi1 c -- 关连dish_unicode 及 关联真实销量
on a.store_code= c.store_code and a.dish_unicode=c.dish_unicode and a.forecast_date=c.ds
where a.ds>'${bizdate}' and b.ds>'${bizdate}' and c.ds>'${bizdate}' and a.ds<'${bizdate1}' and b.ds<'${bizdate1}' and c.ds<'${bizdate1}'  and a.source='lgbm_stats' and b.source='lgbm'
and a.forecast_date = replace(cast(date_add(cast( CONCAT(substr(a.ds, 1, 4),'-',substr(a.ds, 5, 2),'-',substr(a.ds, 7, 2))  as date), 2) as STRING ),'-','') -- 限制出单日期
and b.forecast_date = replace(cast(date_add(cast( CONCAT(substr(b.ds, 1, 4),'-',substr(b.ds, 5, 2),'-',substr(b.ds, 7, 2))  as date), 2) as STRING ),'-','')
),
-- 去除活促进
table2 as (
    SELECT a.*,1 as act_label from table1 a 
    where EXISTS (SELECT 1 from alg_prd.dwd_urgent_history_df b where a.store_code=b.store_code and a.dish_unicode=b.dish_unicode and a.ds=b.ds  and b.ds>'${bizdate}') 
    UNION ALL 
    SELECT b1.*,0 as act_label from table1 b1
    where not  EXISTS (SELECT 1 from alg_prd.dwd_urgent_history_df b where b1.store_code=b.store_code and b1.dish_unicode=b.dish_unicode and b1.ds=b.ds  and b.ds>'${bizdate}') 
),
table3 as(
    SELECT *,1 as empty_label from table2 a where EXISTS (SELECT 1 from uds.ads_itm_sell_out_increase_di b where a.store_code=b.store_code and a.dish_code=b.dish_code and a.forecast_date>=date_format(cast(b.create_time as timestamp), 'yyyyMMdd') and a.forecast_date<=date_format(cast(b.cancle_time as timestamp), 'yyyyMMdd') and b.ds>'${bizdate}') 
    UNION all
    SELECT *,0 as empty_label from table2 a where not  EXISTS (SELECT 1 from uds.ads_itm_sell_out_increase_di b where a.store_code=b.store_code and a.dish_code=b.dish_code and a.forecast_date>=date_format(cast(b.create_time as timestamp), 'yyyyMMdd') and a.forecast_date<=date_format(cast(b.cancle_time as timestamp), 'yyyyMMdd') and b.ds>'${bizdate}') 
)
select * from table3;

select
    'A' AS flag
    ,SUM(a.forecast_qty)/COUNT(1) AS forecast_qty
    ,SUM(a.real_qty)/COUNT(1) AS real_qty
    ,SUM(IF(a.forecast_qty>a.real_qty,a.forecast_qty-a.real_qty,0))/(SUM(real_qty)) AS pdr
    ,SUM(IF(a.forecast_qty<a.real_qty,a.real_qty-a.forecast_qty,0))/(SUM(real_qty)) AS ndr
    ,SUM(ABS(a.real_qty-a.forecast_qty))/(SUM(real_qty)+0.01)  AS ddr
    ,SUM(IF(a.forecast_qty-a.real_qty>5 AND (a.forecast_qty-a.real_qty)/(a.real_qty)>0.2,1,0))/COUNT(1) AS a
    ,SUM(IF(a.real_qty-a.forecast_qty>5 AND (a.real_qty-a.forecast_qty)/(a.real_qty)>0.2,1,0))/COUNT(1) AS b
    ,SUM(IF(ABS(a.real_qty-a.forecast_qty)>5 AND ABS(a.real_qty-a.forecast_qty)/(a.real_qty)>0.2,1,0))/COUNT(1) AS c
from (select store_code,dish_unicode,dish_name,act_label,empty_label, history1 as forecast_qty,real_sales as real_qty from table3 where real_sales>0) a
WHERE  real_qty is not NULL AND forecast_qty is NOT NULL and act_label=0 and empty_label=0;

-- SELECT count(1) from table3; -- 5464483
-- SELECT count(1) from table3 where act_label=1; -- 动促的数量 96135
SELECT count(1) from table3 where empty_label=1; -- 沽清的数量  29972
SELECT a.*,to_date(a.forecast_date,'YYYYMMDD'),b.* from table2 a 
left join  uds.ads_itm_sell_out_increase_di b 
on a.store_code=b.store_code and a.dish_code=b.dish_code  
WHERE  b.ds>'${bizdate}' and  a.forecast_date>=date_format(cast(b.create_time as timestamp), 'yyyyMMdd') and a.forecast_date<=date_format(cast(b.cancle_time as timestamp), 'yyyyMMdd');




SELECT date_format(cast(b.create_time as timestamp), 'yyyyMMdd'),b.ds,IF(date_format(cast(b.create_time as timestamp), 'yyyyMMdd')>20240720,1,0) as formatted_date  from uds.ads_itm_sell_out_increase_di b where b.ds=MAX_PT("uds.ads_itm_sell_out_increase_di");

select count(1) from hzy_sales_predict_240724;--3613813

SELECT COUNT(1)
FROM (
  SELECT DISTINCT a.store_code, a.dish_unicode, a.forecast_date
  FROM hzy_sales_predict_240724 a
) AS subquery; --3411814

SELECT COUNT(1)
FROM (
  SELECT DISTINCT a.store_code, a.dish_unicode, a.forecast_date，a.online,a.history1,a.real_sales
  FROM hzy_sales_predict_240724 a
) AS subquery; --3411814


SELECT count(1) from (
select distinct c2.dish_code,c2.store_code,c2.dish_name,c1.dish_unicode,c2.busi_date,c2.pay_quantity from edw_prd.dws_trd_dish_sale_shop_di c2
     left join cmdm.dim_itm_dish c1 on c1.mdm_dish_id= c2.dish_connect_stan_id 
     where c2.ds>'${bizdate}' and c1.ds= MAX_PT("alg_prd.dwd_forecast_dish_sale_model_di") and c1.dish_type in ('1','2') and c1.is_delete ='N');


SELECT count(1) from (
select distinct c2.dish_code,c2.store_code,c2.dish_name,c2.dish_connect_stan_id,c2.busi_date,c2.pay_quantity from edw_prd.dws_trd_dish_sale_shop_di c2 where c2.ds>'${bizdate}');--6682483


SELECT * from hzy_sales_predict_240724 where dish_unicode=73320;



SELECT count(1) from (
select distinct c2.dish_code,c2.store_code,c2.dish_name,dish_unicode,c2.busi_date,c2.sale_quantity,c2.ds from edw_prd.dws_trd_dish_sale_shop_di c2
     left join cmdm.dim_itm_dish c1 on c1.mdm_dish_id= c2.dish_connect_stan_id 
     where c2.ds>'${bizdate}' and c1.ds= MAX_PT("alg_prd.dwd_forecast_dish_sale_model_di") and c1.dish_type in ('1','2') and c1.is_delete ='N' );

-- 624739  加上sale_quantity 6489330 去掉dish_uni 6465468  6489330
-- 

SELECT COUNT(DISTINCT mdm_dish_id,dish_unicode ) from cmdm.dim_itm_dish c1 where c1.ds= MAX_PT("alg_prd.dwd_forecast_dish_sale_model_di");
-- 3899215 4051118


with linshi1 AS (
SELECT 
    a.store_code
    ,a.dish_unicode,
    a.dish_name,
    a.ds
    ,b.busi_date
    ,SUM(NVL(b.sale_quantity,0)) AS sale_quantity
FROM 
    (SELECT
        store_code,dish_unicode,mdm_dish_id,ds,dish_name
    FROM cmdm.dim_itm_dish
    WHERE  
        dish_type IN ('1','2')
    AND is_delete = 'N' 
    AND 
        ds>20240701
    ) a 
LEFT JOIN 
    (SELECT
        dish_connect_stan_id,busi_date
        ,CAST(SUM(sale_quantity) AS BIGINT ) sale_quantity
        ,ds
    FROM 
        edw_prd.dws_trd_dish_sale_shop_di
    WHERE 
        ds >20240701
    GROUP BY 
        dish_connect_stan_id,ds,busi_date
    ) b
ON a.ds = b.ds 
AND a.mdm_dish_id = b.dish_connect_stan_id
GROUP BY 
    a.store_code
    ,a.dish_unicode
    ,a.dish_name
    ,a.ds,
    b.busi_date
)
SELECT COUNT(1) from linshi1;



SELECT * from(
SELECT ds,busi_date,IF(REPLACE(CAST(busi_date AS STRING), '-', '') = ds, 1, 0) as a1 from  edw_prd.dws_trd_dish_sale_shop_di where ds>20240701) where a1=0;





---- 更新下真实数据在继续建立一张表
-- with linshi1 AS (
-- SELECT 
--     a.store_code
--     ,a.dish_unicode,
--     a.dish_name,
--     a.ds
--     ,SUM(NVL(b.sale_quantity,0)) AS sale_quantity
-- FROM 
--     (SELECT
--         store_code,dish_unicode,mdm_dish_id,ds,dish_name
--     FROM cmdm.dim_itm_dish
--     WHERE  
--         dish_type IN ('1','2')
--     AND is_delete = 'N' 
--     AND 
--         ds>20240701
--     ) a 
-- LEFT JOIN 
--     (SELECT
--         dish_connect_stan_id
--         ,CAST(SUM(sale_quantity) AS BIGINT ) sale_quantity
--         ,ds
--     FROM 
--         edw_prd.dws_trd_dish_sale_shop_di
--     WHERE 
--         ds >20240701
--     GROUP BY 
--         dish_connect_stan_id,ds
--     ) b
-- ON a.ds = b.ds 
-- AND a.mdm_dish_id = b.dish_connect_stan_id
-- GROUP BY 
--     a.store_code
--     ,a.dish_unicode
--     ,a.dish_name
--     ,a.ds)

-- CREATE table hzy_sales_predict_240724 AS 
with  linshi1 AS (
SELECT 
    a.store_code
    ,a.dish_unicode,
    a.dish_name,
    a.ds,
    a.dish_code
    ,SUM(NVL(b.sale_quantity,0)) AS sale_quantity
FROM 
    (SELECT
        store_code,dish_unicode,mdm_dish_id,ds,dish_name,dish_code
    FROM cmdm.dim_itm_dish
    WHERE  
        dish_type IN ('1','2')
    AND is_delete = 'N' 
    AND 
        ds>'${bizdate}'
    ) a 
LEFT JOIN 
    (SELECT
        dish_connect_stan_id
        ,CAST(SUM(sale_quantity) AS BIGINT ) sale_quantity
        ,ds
    FROM 
        edw_prd.dws_trd_dish_sale_shop_di
    WHERE 
        ds >'${bizdate}'
    GROUP BY 
        dish_connect_stan_id,ds
    ) b
ON a.ds = b.ds 
AND a.mdm_dish_id = b.dish_connect_stan_id
GROUP BY 
    a.store_code
    ,a.dish_unicode
    ,a.dish_name,
    a.dish_code
    ,a.ds),

table1 as (
select   a.store_code,
  a.dish_unicode,
  a.forecast_date,
  a.forecast_qty as online,
  b.forecast_qty as history1,
  c.sale_quantity as real_sales,
  a.ds,
  c.dish_name,
  c.dish_code,
  c.ds as real_sale_date
from alg_prd.dwd_forecast_dish_sale_model_di a left join alg_prd.dwd_forecast_dish_sale_model_di b 
on b.store_code= a.store_code and a.dish_unicode=b.dish_unicode and a.forecast_date=b.forecast_date
left join linshi1 c -- 关连dish_unicode 及 关联真实销量
on a.store_code= c.store_code and a.dish_unicode=c.dish_unicode and a.forecast_date= c.ds
where a.ds>'${bizdate}' and b.ds>'${bizdate}' and c.ds>'${bizdate}' and a.ds<'${bizdate1}' and b.ds<'${bizdate1}' and c.ds<'${bizdate1}'  and a.source='lgbm_stats' and b.source='lgbm'
and a.forecast_date = replace(cast(date_add(cast( CONCAT(substr(a.ds, 1, 4),'-',substr(a.ds, 5, 2),'-',substr(a.ds, 7, 2))  as date), 2) as STRING ),'-','') -- 限制出单日期
and b.forecast_date = replace(cast(date_add(cast( CONCAT(substr(b.ds, 1, 4),'-',substr(b.ds, 5, 2),'-',substr(b.ds, 7, 2))  as date), 2) as STRING ),'-','')
),
-- 去除活促进
table2 as (
    SELECT a.*,1 as act_label from table1 a 
    where EXISTS (SELECT 1 from alg_prd.dwd_urgent_history_df b where a.store_code=b.store_code and a.dish_unicode=b.dish_unicode and a.ds=b.ds  and b.ds>'${bizdate}') 
    UNION ALL 
    SELECT b1.*,0 as act_label from table1 b1
    where not  EXISTS (SELECT 1 from alg_prd.dwd_urgent_history_df b where b1.store_code=b.store_code and b1.dish_unicode=b.dish_unicode and b1.ds=b.ds  and b.ds>'${bizdate}') 
),
table3 as(
    SELECT *,1 as empty_label from table2 a where EXISTS (SELECT 1 from uds.ads_itm_sell_out_increase_di b where a.store_code=b.store_code and a.dish_code=b.dish_code and a.forecast_date>=date_format(cast(b.create_time as timestamp), 'yyyyMMdd') and a.forecast_date<=date_format(cast(b.cancle_time as timestamp), 'yyyyMMdd') and b.ds>'${bizdate}') 
    UNION all
    SELECT *,0 as empty_label from table2 a where not  EXISTS (SELECT 1 from uds.ads_itm_sell_out_increase_di b where a.store_code=b.store_code and a.dish_code=b.dish_code and a.forecast_date>=date_format(cast(b.create_time as timestamp), 'yyyyMMdd') and a.forecast_date<=date_format(cast(b.cancle_time as timestamp), 'yyyyMMdd') and b.ds>'${bizdate}') 
)
-- select * from table3 where dish_unicode=73320;

select
    'A' AS flag
    ,SUM(a.forecast_qty)/COUNT(1) AS forecast_qty
    ,SUM(a.real_qty)/COUNT(1) AS real_qty
    ,SUM(IF(a.forecast_qty>a.real_qty,a.forecast_qty-a.real_qty,0))/(SUM(real_qty)) AS pdr
    ,SUM(IF(a.forecast_qty<a.real_qty,a.real_qty-a.forecast_qty,0))/(SUM(real_qty)) AS ndr
    ,SUM(ABS(a.real_qty-a.forecast_qty))/(SUM(real_qty)+0.01)  AS ddr
    ,SUM(IF(a.forecast_qty-a.real_qty>5 AND (a.forecast_qty-a.real_qty)/(a.real_qty)>0.2,1,0))/COUNT(1) AS a
    ,SUM(IF(a.real_qty-a.forecast_qty>5 AND (a.real_qty-a.forecast_qty)/(a.real_qty)>0.2,1,0))/COUNT(1) AS b
    ,SUM(IF(ABS(a.real_qty-a.forecast_qty)>5 AND ABS(a.real_qty-a.forecast_qty)/(a.real_qty)>0.2,1,0))/COUNT(1) AS c
from (select store_code,dish_unicode,dish_name,act_label,empty_label, history1 as forecast_qty,real_sales as real_qty from table3 where real_sales>0) a
WHERE  real_qty is not NULL AND forecast_qty is NOT NULL and act_label=0 and empty_label=0;


SELECT * FROM hzy_sales_predict_240724;

SELECT min(ds) from alg_prd.dwd_forecast_dish_sale_model_di  where source='lgbm_stats' and ds>20230301;