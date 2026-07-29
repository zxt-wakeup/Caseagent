--odps sql 
--********************************************************************--
--创建时间:2022-09-02 10:26:35
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

SELECT forecast_date,
ds,count(1)
source FROM alg_prd.dwd_forecast_table_model_di WHERE ds = 20220901
group by forecast_date,ds

SELECT store_code,
time_region,
forecast_date,
forecast_qty,
calc_log,
version,
ds,
source FROM alg_prd.dwd_forecast_table_model_di WHERE ds = 20220901;


SELECT store_code,
time_region,
sale_quantity,
ds,
type FROM alg_prd.dwd_forecast_sale_table_calssify_model_di WHERE ds = 20220901;


SELECT store_code,time_region,buss_income_total,real_qty 
FROM alg_prd.ods_forecast_sale_table_basedata_fix_di 
WHERE ds = 20220901
AND cycle = 7;


SELECT * FROM alg_prd_dev.dwd_forecast_table_model_di WHERE ds = 20220901;


select SUM(real_qty) from alg_prd.ods_forecast_table_basedata_di where ds = 20220901;
select SUM(real_qty) from alg_prd.ods_forecast_sale_table_basedata_di where ds = 20220901;
select forecast_date,SUM(forecast_qty) from alg_prd.dws_forecast_table_result_di where ds = 20220901 group by forecast_date;
select forecast_date,SUM(forecast_qty) from alg_prd_dev.dws_forecast_table_result_di where ds = 20220901 group by forecast_date;



SELECT * FROM alg_prd_dev.dwd_forecast_sale_model_di WHERE ds = 20220901 limit 10;




select date_sub(TO_DATE('20220801','yyyymmdd'),1);

SELECT *
                       FROM alg_prd.ods_forecast_sale_table_basedata_di b 
                       WHERE store_code = '111980'
                       AND ds <= '${bizdate}'
                       AND ds >= '${bizdate_1}';


SELECT *
                       FROM alg_prd.ods_forecast_sale_table_basedata_di b 
                       WHERE (ds <= '${bizdate1}'
                            AND ds >= '${bizdate2}'
                            AND real_qty < 5)
                       AND store_code in (SELECT store_code
                                FROM alg_prd.ods_forecast_sale_table_basedata_di b 
                                WHERE (ds <= '${bizdate3}'
                                        AND ds >= '${bizdate4}'
                                        AND real_qty < 5))
                       ;