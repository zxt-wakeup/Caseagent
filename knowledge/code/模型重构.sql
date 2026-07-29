--odps sql 
--********************************************************************--
--创建时间:2023-02-27 13:38:07
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

SELECT *
FROM alg_prd.dwd_forecast_dish_sale_ratio_model_di
WHERE ds = 20230225
AND store_code = '100644'
;

SELECT *
FROM alg_prd.dwd_forecast_dish_sale_ratio_model_di_test 
WHERE store_code = '105474'
   AND forecast_date = '20230226'
   AND ds = 20230225
;

SELECT *
FROM alg_prd.dwd_forecast_dish_sale_ratio_model_di_test
WHERE ds = 20230225
AND store_code = '100644'
;


SELECT adb_time,calc_date
    ,AVG(a.forecast_qty) AS 平均预测值
    ,AVG(a.real_qty) AS 平均实际值
    ,SUM(IF(a.forecast_qty>a.real_qty,a.forecast_qty-a.real_qty,0))/SUM(real_qty) AS 正向偏差率
    ,SUM(IF(a.forecast_qty<a.real_qty,a.real_qty-a.forecast_qty,0))/SUM(real_qty) AS 逆向偏差率
    ,SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty) AS 综合偏差率
    ,SUM(IF(a.forecast_qty-a.real_qty>5 AND (a.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS 正向badcase率
    ,SUM(IF(a.real_qty-a.forecast_qty>5 AND (a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS 逆向badcase率
    ,SUM(IF(ABS(a.real_qty-a.forecast_qty)>5 AND ABS(a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS 综合badcase率
FROM alg_prd.ads_forecast_dish_sale_evaluation_all_di a  
WHERE a.calc_date_t = '0'
  AND ds = 20230226
  AND model = 'final'
  --AND a.store_code = '105474'
  AND dish_type_children_code = '4567'
group by adb_time,calc_date
;


SELECT adb_time,calc_date
    ,AVG(b.forecast_ratio) AS 平均预测值
    ,AVG(a.real_qty) AS 平均实际值
    ,SUM(IF(b.forecast_ratio>a.real_qty,b.forecast_ratio-a.real_qty,0))/SUM(real_qty) AS 正向偏差率
    ,SUM(IF(b.forecast_ratio<a.real_qty,a.real_qty-b.forecast_ratio,0))/SUM(real_qty) AS 逆向偏差率
    ,SUM(ABS(a.real_qty-b.forecast_ratio))/SUM(real_qty) AS 综合偏差率
    ,SUM(IF(b.forecast_ratio-a.real_qty>5 AND (b.forecast_ratio-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS 正向badcase率
    ,SUM(IF(a.real_qty-b.forecast_ratio>5 AND (a.real_qty-b.forecast_ratio)/a.real_qty>0.2,1,0))/COUNT(1) AS 逆向badcase率
    ,SUM(IF(ABS(a.real_qty-b.forecast_ratio)>5 AND ABS(a.real_qty-b.forecast_ratio)/a.real_qty>0.2,1,0))/COUNT(1) AS 综合badcase率
FROM alg_prd.ads_forecast_dish_sale_evaluation_all_di a  
LEFT JOIN alg_prd.dwd_forecast_dish_sale_ratio_model_di_test AS b 
    ON a.store_code = b.store_code
   AND a.adb_time = b.forecast_date
   AND a.dish_unicode = b.dish_unicode
   AND b.ds = 20230225
   AND b.source = 'lgbm_mse'
WHERE a.calc_date_t = '0'
  AND a.ds = 20230226
  AND a.model = 'final'
  --AND a.store_code = '105474'
  AND a.dish_type_children_code = '4567'
group by a.adb_time,a.calc_date
;

SELECT *
FROM alg_prd.dwd_forecast_dish_sale_ratio_model_di_test
WHERE ds = 20230221
AND forecast_ratio < 0
;

-----新函数
SELECT adb_time,calc_date
    ,AVG(b.forecast_ratio) AS 平均预测值
    ,AVG(a.real_qty) AS 平均实际值
    ,SUM(IF(b.forecast_ratio>a.real_qty,b.forecast_ratio-a.real_qty,0))/SUM(real_qty) AS 正向偏差率
    ,SUM(IF(b.forecast_ratio<a.real_qty,a.real_qty-b.forecast_ratio,0))/SUM(real_qty) AS 逆向偏差率
    ,SUM(ABS(a.real_qty-b.forecast_ratio))/SUM(real_qty) AS 综合偏差率
    ,SUM(IF(b.forecast_ratio-a.real_qty>5 AND (b.forecast_ratio-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS 正向badcase率
    ,SUM(IF(a.real_qty-b.forecast_ratio>5 AND (a.real_qty-b.forecast_ratio)/a.real_qty>0.2,1,0))/COUNT(1) AS 逆向badcase率
    ,SUM(IF(ABS(a.real_qty-b.forecast_ratio)>5 AND ABS(a.real_qty-b.forecast_ratio)/a.real_qty>0.2,1,0))/COUNT(1) AS 综合badcase率
FROM alg_prd.ads_forecast_dish_sale_evaluation_all_di a  
LEFT JOIN alg_prd.dwd_forecast_dish_sale_ratio_model_di_test AS b 
    ON a.store_code = b.store_code
   AND a.adb_time = b.forecast_date
   AND a.dish_unicode = b.dish_unicode
   AND b.ds = a.ds - 1
   AND b.source = 'lgbm_mae'
WHERE a.calc_date_t = '0'
  AND a.ds >= 20230215
  AND a.ds <= 20230222
  AND a.model = 'final'
  --AND a.store_code = '105474'
  AND a.dish_type_children_code = '4567'
group by a.adb_time,a.calc_date
;


-----原函数, 
SELECT adb_time,calc_date
    ,AVG(a.forecast_qty) AS 平均预测值
    ,AVG(a.real_qty) AS 平均实际值
    ,SUM(IF(a.forecast_qty>a.real_qty,a.forecast_qty-a.real_qty,0))/SUM(real_qty) AS 正向偏差率
    ,SUM(IF(a.forecast_qty<a.real_qty,a.real_qty-a.forecast_qty,0))/SUM(real_qty) AS 逆向偏差率
    ,SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty) AS 综合偏差率
    ,SUM(IF(a.forecast_qty-a.real_qty>5 AND (a.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS 正向badcase率
    ,SUM(IF(a.real_qty-a.forecast_qty>5 AND (a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS 逆向badcase率
    ,SUM(IF(ABS(a.real_qty-a.forecast_qty)>5 AND ABS(a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS 综合badcase率
FROM alg_prd.ads_forecast_dish_sale_evaluation_all_di a  
WHERE a.calc_date_t = '0'
  AND a.ds >= 20230215
  AND a.ds <= 20230222
  AND a.model = 'final'
  --AND a.store_code = '105474'
  AND a.dish_type_children_code = '4567'
group by a.adb_time,a.calc_date
;


-----比较
WITH tb1 AS (SELECT adb_time
    ,AVG(b.forecast_ratio) AS yc1
    ,AVG(a.real_qty) AS sj1
FROM alg_prd.ads_forecast_dish_sale_evaluation_all_di a  
LEFT JOIN alg_prd.dwd_forecast_dish_sale_ratio_model_di_test AS b 
    ON a.store_code = b.store_code
   AND a.adb_time = b.forecast_date
   AND a.dish_unicode = b.dish_unicode
   AND b.ds = a.ds - 1
   AND b.source = 'lgbm_mae'
WHERE a.calc_date_t = '0'
  AND a.ds >= 20230215
  AND a.ds <= 20230221
  AND a.model = 'final'
  AND a.store_code = '101825'
  AND a.dish_type_children_code = '4567'
group by a.adb_time,a.calc_date)
,tb2 AS (SELECT adb_time,calc_date
    ,AVG(a.forecast_qty) AS yc2
    ,AVG(a.real_qty) AS sj2
FROM alg_prd.ads_forecast_dish_sale_evaluation_all_di a  
WHERE a.calc_date_t = '0'
  AND a.ds >= 20230215
  AND a.ds <= 20230221
  AND a.model = 'final'
  AND a.store_code = '101825'
  AND a.dish_type_children_code = '4567'
group by a.adb_time,a.calc_date)
SELECT tb1.adb_time,tb1.yc1 AS "新模型",tb1.sj1 AS "实际值",tb2.yc2 AS "原模型",tb2.sj2
FROM tb1 
JOIN tb2
ON tb1.adb_time = tb2.adb_time
;


SELECT store_code,ds,dish_unicode,MAX(forecast_qty - real_qty)
FROM alg_prd.ads_forecast_dish_sale_evaluation_all_di a  
WHERE ds >= 20230215
  AND model = 'final'
  AND calc_date_t = '2'
  AND dish_type_children_code = '4567'
GROUP BY store_code,ds,dish_unicode
;

SELECT store_code,ds,dish_unicode,forecast_qty,real_qty,forecast_qty-real_qty
FROM alg_prd.ads_forecast_dish_sale_evaluation_all_di a  
WHERE ds >= 20230215
  AND ds <= 20230227
  AND model = 'final'
  AND calc_date_t = '2'
  AND dish_type_children_code = '4567'
  AND store_code IN ('116094','121388','108200','105051')
;

SELECT *
FROM alg_prd.ods_forecast_dish_reconstitution_basedata_di
WHERE ds = 20230227
AND store_code = '101091'
--AND calc_date_t = '1'
AND dish_type_children_code = '4567'
;

----排查成都一店 酒水异常曲线 ads
SELECT *
FROM alg_prd.ads_forecast_dish_sale_evaluation_all_di
WHERE ds = 20230225
AND model = 'final'
AND calc_date_t = '1'
AND store_code = '101091'
AND dish_type_children_code = '4567'
;
--排查成都一店 酒水异常曲线 dws
SELECT *
FROM alg_prd.dws_forecast_dish_sale_result_di
WHERE ds = 20230224 --计算日为t-1
AND store_code = '101091'
AND dish_unicode = '77733'
;
--排查成都一店 酒水异常曲线 dwd
SELECT *
            FROM alg_prd.dwd_forecast_dish_sale_model_di
            WHERE ds = 20230224 --计算日为t-1
            AND source = 'lgbm'
            AND store_code = '101091'
            AND dish_unicode = '77733'
;
--排查成都一店 酒水异常曲线 销量占比模型结果
SELECT *
FROM alg_prd.dwd_forecast_dish_sale_ratio_model_di
WHERE ds >= 20230124 --计算日为t-1
AND store_code = '101091'
AND dish_type_children_code = '4567'
AND forecast_date = TO_CHAR(DATEADD(TO_DATE(ds,'yyyymmdd'),2,'dd'),'yyyymmdd')
AND dish_unicode = '77733'
;
--排查成都一店 酒水异常曲线 销量占比模型前置fix
SELECT *
FROM alg_prd.ods_forecast_dish_sale_ratio_basedata_fix_di
WHERE ds = 20230225 --计算日为t-1
AND store_code = '101091'
AND dish_type_children_code = '4567'
;

SELECT dish_type_children_code,ds
      ,sum(sale_quantity) AS "酒水销量"
      ,sum(CASE WHEN dish_unicode = '77733' THEN sale_quantity ELSE 0 END) AS "77733销量"
      ,sum(CASE WHEN dish_unicode = '77733' THEN sale_quantity ELSE 0 END)/sum(sale_quantity) AS "占比"
FROM alg_prd.ods_forecast_dish_sale_ratio_basedata_fix_di
WHERE ds >= 20230125 --计算日为t-1
AND store_code = '101091'
AND dish_type_children_code = '4567'
group by dish_type_children_code,ds
;

--查看分类模型是否存在问题
SELECT *
FROM alg_prd.dwd_forecast_dish_calssify_model_di
WHERE ds >= 20230125
AND forecast_date = TO_CHAR(DATEADD(TO_DATE(ds,'yyyymmdd'),2,'dd'),'yyyymmdd')
AND store_code = '101091'
AND dish_type_children_code = '4567'
AND source = 'lgbm'
;
--查看分类原始数据
SELECT *
FROM alg_prd.ods_forecast_dish_classify_reg_di
WHERE ds >= 20230125
AND store_code = '101091'
AND dish_type_children_code = '4567'
;

-------定位为菜品销量预测问题
SELECT 
    store_code,
    area_city_id,
    pro_id,
    day_of_week,
    dish_unicode as dish,
    dish_type_children_code,
    sale_quantity,
    ds
FROM alg_prd.ods_forecast_dish_sale_ratio_basedata_fix_di
WHERE ds >= 20230115
and ds <= 20230227
AND store_code = '101091'
AND dish_type_children_code = '4567'
order by store_code,ds,dish
;


SELECT * FROM alg_prd_dev.dwd_forecast_dish_sale_ratio_model_di 
where ds = 20230225
AND store_code = '101091'
AND dish_type_children_code = '4567'
;


SELECT * FROM alg_prd_DEV.dwd_forecast_dish_sale_ratio_model_di 
where ds = 20230225
AND store_code = '101091'
AND dish_type_children_code = '4567'
;


SELECT * FROM alg_prd.ads_forecast_dish_sale_evaluation_all_di
WHERE ds = 20230226
AND store_code = '101091'
AND dish_type_children_code = '4567'
AND calc_date_t = 0
;