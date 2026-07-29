DROP TABLE if EXISTS hzy_sales_predict_240912;
CREATE table hzy_sales_predict_240912 AS 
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
  b.predict_value as history1,
  c.sale_quantity as real_sales,
  a.ds,
--   c.dish_name,
  c.dish_code,
  REPLACE(c.ds, '-', '')  as real_sale_date
from alg_prd.dwd_forecast_dish_sale_model_di a left join alg_prd_dev.hzy_feature_sales_result b 
on b.store_code= a.store_code and a.dish_unicode=b.dish_unicode and a.forecast_date=b.predict_date
left join linshi1 c -- 关连dish_unicode 及 关联真实销量
on a.store_code= c.store_code and a.dish_unicode=c.dish_unicode and a.forecast_date=c.ds
where a.ds>'${bizdate}' and b.ds>'${bizdate}' and c.ds>'${bizdate}' and a.ds<'${bizdate1}' and b.ds<'${bizdate1}' and c.ds<'${bizdate1}'  and a.source='lgbm_stats' 
and a.forecast_date = replace(cast(date_add(cast( CONCAT(substr(a.ds, 1, 4),'-',substr(a.ds, 5, 2),'-',substr(a.ds, 7, 2))  as date), 2) as STRING ),'-','') -- 限制出单日期
and b.predict_date = replace(cast(date_add(cast( CONCAT(substr(b.ds, 1, 4),'-',substr(b.ds, 5, 2),'-',substr(b.ds, 7, 2))  as date), 2) as STRING ),'-','')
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
    ,SUM(ABS(a.real_qty-a.forecast_qty))/(SUM(real_qty)+0.01)  AS 综合偏差
    ,SUM(IF(a.forecast_qty-a.real_qty>5 AND (a.forecast_qty-a.real_qty)/(a.real_qty)>0.2,1,0))/COUNT(1) AS a
    ,SUM(IF(a.real_qty-a.forecast_qty>5 AND (a.real_qty-a.forecast_qty)/(a.real_qty)>0.2,1,0))/COUNT(1) AS b
    ,SUM(IF(ABS(a.real_qty-a.forecast_qty)>5 AND ABS(a.real_qty-a.forecast_qty)/(a.real_qty)>0.2,1,0))/COUNT(1) AS 综合bad
from (select store_code,dish_unicode,act_label,empty_label, history1 as forecast_qty,real_sales as real_qty from hzy_sales_predict_240912 where real_sales>0) a
WHERE  real_qty is not NULL AND forecast_qty is NOT NULL and act_label=0 and empty_label=0;

select
    'A' AS flag
    ,SUM(a.forecast_qty)/COUNT(1) AS forecast_qty
    ,SUM(a.real_qty)/COUNT(1) AS real_qty
    ,SUM(IF(a.forecast_qty>a.real_qty,a.forecast_qty-a.real_qty,0))/(SUM(real_qty)) AS pdr
    ,SUM(IF(a.forecast_qty<a.real_qty,a.real_qty-a.forecast_qty,0))/(SUM(real_qty)) AS ndr
    ,SUM(ABS(a.real_qty-a.forecast_qty))/(SUM(real_qty)+0.01)  AS 综合偏差
    ,SUM(IF(a.forecast_qty-a.real_qty>5 AND (a.forecast_qty-a.real_qty)/(a.real_qty)>0.2,1,0))/COUNT(1) AS a
    ,SUM(IF(a.real_qty-a.forecast_qty>5 AND (a.real_qty-a.forecast_qty)/(a.real_qty)>0.2,1,0))/COUNT(1) AS b
    ,SUM(IF(ABS(a.real_qty-a.forecast_qty)>5 AND ABS(a.real_qty-a.forecast_qty)/(a.real_qty)>0.2,1,0))/COUNT(1) AS 综合bad
from (select store_code,dish_unicode,act_label,empty_label, online as forecast_qty,real_sales as real_qty from hzy_sales_predict_240912 where real_sales>0) a
WHERE  real_qty is not NULL AND forecast_qty is NOT NULL and act_label=0 and empty_label=0;

SELECT * from hzy_sales_predict_240912;