--odps sql 
--********************************************************************--
--创建时间:2022-08-31 09:50:48
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


SELECT  store_code
        ,dish_type_children_code
        ,sale_quantity
FROM    alg_prd.dwd_forecast_dish_calssify_basedata_fix_di
WHERE   ds = '${bizdate}'
AND     cycle = 7
;


SELECT  store_code
        ,time_region
        ,buss_income_total
        ,real_qty
FROM    alg_prd.ods_forecast_sale_table_basedata_fix_di
WHERE   ds = '${bizdate}'
AND     cycle = 7
;



SELECT  store_code,time_region,buss_income_total,real_qty FROM    alg_prd.ods_forecast_sale_table_basedata_fix_di WHERE   ds = '${bizdate}' AND     cycle = 7


SELECT * FROM alg_prd.dwd_forecast_sale_table_calssify_model_di where ds = '20220822';

SELECT a.ds,SUM(a.qty) A,SUM(b.qty) B,SUM(ABS(a.qty-b.qty))/SUM(b.qty),
 SUM(IF(ABS(CAST(b.qty AS INT )-CAST(a.qty AS INT))/a.qty>0.2 AND ABS(CAST(b.qty AS INT)-CAST(a.qty AS INT))>5,1,0))/COUNT(1)
FROM alg_prd_dev.ods_forecast_dish_classify_reg_di a 
JOIN alg_prd_dev.dws_forecast_dish_classify_reg_di b
ON a.store_code = b.store_code
AND a.dish_type_children_code = b.dish_type_children_code
AND a.adb_time = b.adb_time
WHERE a.ds > 0
and b.ds = 20220820
--AND a.store_code = '100644'
--AND a.adb_time = 20220817
--AND a.dish_type_children_code = '0301'
group by a.ds

SELECT * FROM alg_prd_dev.ads_forecast_sale_table_calssify_evaluation_di_test WHERE ds > 0;
--桌数    SUM（ABS(实际值-预测值)）/ SUM（实际值）
--SUM（IF(ABS(预测值-实际值)/实际值>0.2 AND ABS（预测值-实际值）>5,1,0）/COUNT(1)
select sum(forecast_sale),sum(real_sale) 
,SUM(ABS(nvl(real_sale,0)-nvl(forecast_sale,0)))/SUM(nvl(real_sale,0))
,SUM(IF(ABS(nvl(forecast_sale,0)-nvl(real_sale,0))/nvl(real_sale,0)>0.2 AND ABS(nvl(forecast_sale,0)-nvl(nvl(real_sale,0),0))>5,1,0))/COUNT(1)
from alg_prd_dev.ads_forecast_sale_table_calssify_evaluation_di_test
where ds >= 20220822 AND ds <= 20220830 AND type = 'qty' 
;

select time_region,adb_time,sum(forecast_sale),sum(real_sale) 
,SUM(ABS(nvl(real_sale,0)-nvl(forecast_sale,0)))/SUM(nvl(real_sale,0))
,SUM(IF(ABS(forecast_sale-real_sale)/real_sale>0.2 AND ABS(forecast_sale-real_sale)>5,1,0))/COUNT(1)
,SUM(IF(ABS(nvl(forecast_sale,0)-nvl(real_sale,0))/nvl(real_sale,0)>0.2 AND ABS(nvl(forecast_sale,0)-nvl(nvl(real_sale,0),0))>5,1,0))/COUNT(1)
from alg_prd_dev.ads_forecast_sale_table_calssify_evaluation_di_test
where ds >= 20220822 AND ds <= 20220830 AND type = 'qty' 
group by time_region,adb_time
;


--桌数
select sum(forecast_sale),sum(real_sale)
,SUM(ABS(nvl(real_sale,0)-nvl(forecast_sale,0)))/SUM(nvl(real_sale,0))
,SUM(IF(ABS(nvl(real_sale,0)-nvl(forecast_sale,0))/nvl(real_sale,0)>0.2 AND ABS(nvl(real_sale,0)-nvl(forecast_sale,0))>5,1,0))/COUNT(1)
from alg_prd.ads_forecast_sale_table_calssify_evaluation_di 
where ds >= 20220803 AND ds <= 20220830 AND type = 'qty' 
AND store_code = '108445'

AND store_code not in (SELECT store_code
                    FROM alg_prd.ods_black_list_day b
                    where b.source in ('manual','low_sale','cp') 
                      AND ds > 20220820
                      AND ds <= 20220830
                      AND (b.category = '*' AND b.dish_code = '*'));

select data_time,sum(forecast_qty),sum(real_qty) 
from alg_prd.ads_forecast_table_evaluation_di 
where ds = 20220824 
group by data_time;

--销售额
select data_time,sum(forecast_sale),sum(real_sale) 
,SUM(ABS(nvl(real_sale,0)-nvl(forecast_sale,0)))/SUM(nvl(real_sale,0))
,SUM(IF(ABS(nvl(forecast_sale,0)-nvl(real_sale,0))/nvl(real_sale,0)>0.2 AND ABS(nvl(forecast_sale,0)-nvl(nvl(real_sale,0),0))>2000,1,0))/COUNT(1)
from alg_prd_dev.ads_forecast_sale_table_calssify_evaluation_di_test
where ds >= 20220822 AND ds <= 20220830 AND type = 'income' 
group by data_time;
--销售额
select sum(forecast_sale),sum(real_sale) 
,SUM(ABS(nvl(real_sale,0)-nvl(forecast_sale,0)))/SUM(nvl(real_sale,0))
,SUM(IF(ABS(nvl(forecast_sale,0)-nvl(real_sale,0))/nvl(real_sale,0)>0.2 AND ABS(nvl(forecast_sale,0)-nvl(nvl(real_sale,0),0))>5,1,0))/COUNT(1)


,SUM(ABS(real_sale-forecast_sale))/SUM(real_sale) AS "综合偏差率"
,SUM(IF(ABS(nvl(real_sale,0)-nvl(forecast_sale,0))>2000 AND ABS(nvl(real_sale,0)-nvl(forecast_sale,0))/nvl(real_sale,0)>0.2,1,0))/COUNT(1) AS "综合badcase"
from alg_prd_dev.ads_forecast_sale_table_calssify_evaluation_di_test
where ds >= 20220822 AND ds <= 20220830 AND type = 'income' 
AND store_code not in (SELECT store_code
                    FROM alg_prd.ods_black_list_day b
                    where b.source in ('manual','low_sale','cp') 
                      AND ds > 20220820
                      AND ds <= 20220830
                      AND (b.category = '*' AND b.dish_code = '*'));



select data_time,sum(forecast_sale),sum(real_sale) 
from alg_prd.ads_forecast_sale_evaluation_di 
where ds = 20220827
group by data_time;


------------
SELECT * FROM alg_prd.ods_black_list_day b WHERE ds > 0;




--查找badcase差值大的原因

select data_time,store_code,time_region,
sum(nvl(forecast_sale,0)) AS "预测"  --预测
,sum(nvl(real_sale,0))  AS "实际"     --实际
,SUM(ABS(nvl(real_sale,0)-nvl(forecast_sale,0)))/SUM(nvl(real_sale,0))
,SUM(IF(ABS(nvl(forecast_sale,0)-nvl(real_sale,0))/nvl(real_sale,0)>0.2 AND ABS(nvl(forecast_sale,0)-nvl(nvl(real_sale,0),0))>5,1,0))/COUNT(1)
from alg_prd.ads_forecast_sale_table_calssify_evaluation_di 
where ds = 20220830
--AND ds <= 20220830 
AND type = 'qty' 
group by data_time,store_code,time_region;


122393

select store_code,
time_region,
adb_time,
data_time,
forecast_sale,
real_sale,
version,
source,
model_name,
type,
etl_time,
data_id,
ds,
model
from alg_prd.ads_forecast_sale_table_calssify_evaluation_di 
where ds > 0
AND store_code = '104230'
AND type = 'qty'  ;


select sum(forecast_sale),sum(real_sale)
,SUM(ABS(nvl(real_sale,0)-nvl(forecast_sale,0)))/SUM(nvl(real_sale,0))
,SUM(IF(ABS(nvl(forecast_sale,0)-nvl(real_sale,0))/nvl(real_sale,0)>0.2 AND ABS(nvl(forecast_sale,0)-nvl(nvl(real_sale,0),0))>5,1,0))/COUNT(1)
from alg_prd.ads_forecast_sale_table_calssify_evaluation_di 
where ds >= 20220824 AND ds <= 20220830 AND type = 'qty' 
AND store_code = '122745';

--销售量
select adb_time,SUM(forecast_sale),SUM(real_sale)
from alg_prd.ads_forecast_sale_table_calssify_evaluation_di 
where ds >= 20220824 AND ds <= 20220830 AND type = 'income' 
group by adb_time;



select adb_time,SUM(forecast_sale),SUM(real_sale)
from alg_prd.ads_forecast_sale_evaluation_di 
where ds >= 20220824 AND ds <= 20220830 
group by adb_time;


--桌数
select adb_time,SUM(forecast_sale),SUM(real_sale)
from alg_prd.ads_forecast_sale_table_calssify_evaluation_di 
where ds >= 20220824 AND ds <= 20220830 AND type = 'qty' 
group by adb_time;



select adb_time,SUM(forecast_sale),SUM(real_sale)
from alg_prd.ads_forecast_sale_evaluation_di 
where ds >= 20220824 AND ds <= 20220830 
group by adb_time;




--最终
--桌数
select time_region,sum(forecast_sale),sum(real_sale) 
,SUM(ABS(nvl(real_sale,0)-nvl(forecast_sale,0)))/SUM(nvl(real_sale,0))
,SUM(IF(ABS(forecast_sale-real_sale)/real_sale>0.2 AND ABS(forecast_sale-real_sale)>5,1,0))/COUNT(1)
,SUM(IF(ABS(nvl(forecast_sale,0)-nvl(real_sale,0))/nvl(real_sale,0)>0.2 AND ABS(nvl(forecast_sale,0)-nvl(nvl(real_sale,0),0))>5,1,0))/COUNT(1)
from alg_prd_dev.ads_forecast_sale_table_calssify_evaluation_di_test
where ds >= 20220822 AND ds <= 20220831 AND type = 'qty' 
group by time_region 
;

select time_region
,sum(forecast_qty),sum(real_qty) 
,SUM(ABS(nvl(real_qty,0)-nvl(forecast_qty,0)))/SUM(nvl(real_qty,0))
,SUM(IF(ABS(forecast_qty-real_qty)/real_qty>0.2 AND ABS(forecast_qty-real_qty)>5,1,0))/COUNT(1)
,SUM(IF(ABS(nvl(forecast_qty,0)-nvl(real_qty,0))/nvl(real_qty,0)>0.2 AND ABS(nvl(forecast_qty,0)-nvl(nvl(real_qty,0),0))>5,1,0))/COUNT(1)
from alg_prd.ads_forecast_table_evaluation_di 
where ds >= 20220822 AND ds <= 20220831
group by time_region
;
--销售额
select time_region,sum(forecast_sale),sum(real_sale) 
,SUM(ABS(nvl(real_sale,0)-nvl(forecast_sale,0)))/SUM(nvl(real_sale,0))
,SUM(IF(ABS(nvl(forecast_sale,0)-nvl(real_sale,0))/nvl(real_sale,0)>0.2 AND ABS(nvl(forecast_sale,0)-nvl(nvl(real_sale,0),0))>2000,1,0))/COUNT(1)
from alg_prd_dev.ads_forecast_sale_table_calssify_evaluation_di_test
where ds >= 20220822 AND ds <= 20220831 AND type = 'income' 
group by time_region;

select time_region,sum(forecast_sale),sum(real_sale) 
,SUM(ABS(nvl(real_sale,0)-nvl(forecast_sale,0)))/SUM(nvl(real_sale,0))
,SUM(IF(ABS(nvl(forecast_sale,0)-nvl(real_sale,0))/nvl(real_sale,0)>0.2 AND ABS(nvl(forecast_sale,0)-nvl(nvl(real_sale,0),0))>2000,1,0))/COUNT(1)
from alg_prd.ads_forecast_sale_evaluation_di
where ds >= 20220822 AND ds <= 20220831 
group by time_region;
