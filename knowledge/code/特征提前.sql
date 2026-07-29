--odps sql 
--********************************************************************--
--创建时间:2022-10-13 09:38:19
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

SELECT forecast_date,SUM(forecast_qty)
FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
WHERE ds='20221010'
AND source='lgbm'
GROUP BY forecast_date
;

SELECT forecast_date,SUM(forecast_qty)
FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
WHERE ds='20221009'
AND source='lgbm'
GROUP BY forecast_date
;

SELECT forecast_date,SUM(forecast_qty)
FROM alg_prd.dwd_forecast_dish_calssify_model_di
WHERE ds='20221009'
AND source='lgbm'
GROUP BY forecast_date
;


select real_qty,pred_qty
from alg_prd.ads_forecast_dish_calssify_evaluation_di a 
where a.ds = 20221011
AND a.model = 'lgbm'


---准确率
select  adb_time
    ,AVG(a.pred_qty) AS pred_qty
    ,AVG(a.real_qty) AS real_qty
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS pdr
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS ndr
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS ddr
    ,SUM(IF(a.pred_qty-a.real_qty>5 AND (a.pred_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS a
    ,SUM(IF(a.real_qty-a.pred_qty>5 AND (a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS b
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>5 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS c


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS pdr
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS ndr
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS ddr
    ,SUM(IF(b.forecast_qty-a.real_qty>5 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS a
    ,SUM(IF(a.real_qty-b.forecast_qty>5 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS b
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>5 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS c
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221027'
              AND ds = 20221025
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
WHERE MODEL = 'lgbm'
AND ds = '20221027' 
AND a.store_code in (SELECT store_code FROM uds.ads_kunlun_epidemic_effect_df b
            WHERE b.ds = '20221025' 
               AND replace(substr(b.d_date,1,10),'-','') = '20221025'
               --AND replace(substr(b.d_date,1,10),'-','') >= '20221018'
                )
AND a.store_code not in ('106951','108891','111735','116012','116968','117746','118620','120042','120778','121735','122495')
--AND ds >= '20220913'
--AND ds <= '20220924'
--AND dish_type_children_code NOT IN ('1301','4567','4568','199999')   
group by adb_time;

---准确率
select  adb_time
    ,AVG(a.pred_qty) AS pred_qty
    ,AVG(a.real_qty) AS real_qty
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS pdr
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS ndr
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS ddr
    ,SUM(IF(a.pred_qty-a.real_qty>5 AND (a.pred_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS a
    ,SUM(IF(a.real_qty-a.pred_qty>5 AND (a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS b
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>5 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS c


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS pdr
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS ndr
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS ddr
    ,SUM(IF(b.forecast_qty-a.real_qty>5 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS a
    ,SUM(IF(a.real_qty-b.forecast_qty>5 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS b
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>5 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS c
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221028'
              AND ds = 20221026
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
WHERE MODEL = 'lgbm'
AND ds = '20221028' 
AND a.store_code in (SELECT store_code FROM uds.ads_kunlun_epidemic_effect_df b
            WHERE b.ds = '20221026' 
               AND replace(substr(b.d_date,1,10),'-','') = '20221026'
               --AND replace(substr(b.d_date,1,10),'-','') >= '20221018'
                )
--AND ds >= '20220913'
--AND ds <= '20220924'
AND a.store_code not in ('106951','108891','111735','116012','116968','117746','118620','120042','120778','121735','122495')

--AND dish_type_children_code NOT IN ('1301','4567','4568','199999')   
group by adb_time;



---准确率
select  adb_time
    ,AVG(a.pred_qty) AS pred_qty
    ,AVG(a.real_qty) AS real_qty
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS pdr
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS ndr
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS ddr
    ,SUM(IF(a.pred_qty-a.real_qty>5 AND (a.pred_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS a
    ,SUM(IF(a.real_qty-a.pred_qty>5 AND (a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS b
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>5 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS c


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS pdr
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS ndr
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS ddr
    ,SUM(IF(b.forecast_qty-a.real_qty>5 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS a
    ,SUM(IF(a.real_qty-b.forecast_qty>5 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS b
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>5 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS c
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221029'
              AND ds = 20221027
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
WHERE MODEL = 'lgbm'
AND ds = '20221029' 
AND a.store_code in (SELECT store_code FROM uds.ads_kunlun_epidemic_effect_df b
            WHERE b.ds = '20221027' 
               AND replace(substr(b.d_date,1,10),'-','') = '20221027'
               --AND replace(substr(b.d_date,1,10),'-','') >= '20221018'
                )
AND a.store_code not in ('106951','108891','111735','116012','116968','117746','118620','120042','120778','121735','122495')

--AND ds >= '20220913'
--AND ds <= '20220924'
--AND dish_type_children_code NOT IN ('1301','4567','4568','199999')   
group by adb_time;





---准确率
select  adb_time
    ,AVG(a.pred_qty) AS pred_qty
    ,AVG(a.real_qty) AS real_qty
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS pdr
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS ndr
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS ddr
    ,SUM(IF(a.pred_qty-a.real_qty>5 AND (a.pred_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS a
    ,SUM(IF(a.real_qty-a.pred_qty>5 AND (a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS b
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>5 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS c


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS pdr
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS ndr
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS ddr
    ,SUM(IF(b.forecast_qty-a.real_qty>5 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS a
    ,SUM(IF(a.real_qty-b.forecast_qty>5 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS b
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>5 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS c
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,dish_type_children_code
              FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di
              WHERE forecast_date = '20221020'
              AND ds = 20221018
              AND source = 'lgbm'
              ) b ON a.store_code = b.store_code
              AND a.dish_type_children_code = b.dish_type_children_code
WHERE MODEL = 'lgbm'
AND ds = '20221020' 
AND a.store_code in (SELECT store_code FROM uds.ads_kunlun_epidemic_effect_df b
            WHERE b.ds = '20221018' 
               AND replace(substr(b.d_date,1,10),'-','') = '20221018'
               --AND replace(substr(b.d_date,1,10),'-','') >= '20221018'
                )
--AND ds >= '20220913'
--AND ds <= '20220924'
--AND dish_type_children_code NOT IN ('1301','4567','4568','199999')   
group by adb_time;
