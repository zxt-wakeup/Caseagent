--odps sql 
--********************************************************************--
--创建时间:2023-04-19 15:53:05
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

----ads有问题 向上溯源
SELECT *
FROM alg_prd.ads_forecast_dish_sale_evaluation_di
WHERE ds = 20230417
  --AND adb_time = 20230417
  AND store_code = '101091'
  AND dish_unicode = '77733'
  AND model_name = 'final'


----修改模型参数 查看准确率
SELECT *
FROM alg_prd_dev.dwd_forecast_dish_sale_ratio_model_di
WHERE ds= '20230415'
 -- AND source = 'lgbm_mse'
  AND store_code = '101091'
  AND dish_unicode in (SELECT dish_unicode
                        FROM alg_prd.dwd_forecast_dish_sale_ratio_model_di 
                        WHERE ds = 20230415
                                AND dish_type_children_code = '4567'
                                AND store_code = '101091')
;
SELECT *
FROM alg_prd_dev.dwd_forecast_dish_sale_ratio_model_di
WHERE ds= '20230415'
  --AND source = 'lgbm_mse'
  AND store_code = '101091'
  AND dish_type_children_code = '4567'
  --AND dish_unicode = '77733'
;


----dws有问题 向上溯源
SELECT * FROM alg_prd.dws_forecast_dish_sale_result_di
WHERE ds = 20230418
AND store_code = '101091'
  AND dish_unicode = '77733'
;


SELECT * FROM alg_prd.ads_dish_recommend_buried_point_di
WHERE event_name = 'shop_boardCart'
AND ds >= 2023040600
LIMIT 100;


----dwd有问题 向上溯源 dwd_forecast_dish_sale_model_lgbm_fix_di
SELECT * FROM alg_prd.dwd_forecast_dish_sale_model_di
WHERE ds = 20230415
AND store_code = '101091'
  AND dish_unicode = '77733'
;

--菜品分类没问题
SELECT *
        FROM alg_prd.dwd_forecast_dish_calssify_model_di AS a 
        WHERE a.ds = '${bizdate}'
        AND a.source IN ('lgbm','resumption','holiday','hw')
        AND store_code = '101091'
        AND dish_type_children_code = '4567'
--查看菜品比例 预测出来的比例有问题
SELECT 
        store_code,
        dish_unicode,
        dish_type_children_code,
        forecast_date,
        forecast_ratio,
        -- 归一化处理
        if(forecast_ratio<0,0,forecast_ratio) / sum(if(forecast_ratio<0,0,forecast_ratio))over(partition by store_code,dish_type_children_code,forecast_date) as forecast_ratio1
        ,version
    FROM alg_prd.dwd_forecast_dish_sale_ratio_model_di 
    WHERE ds = '${bizdate}' 
        AND store_code = '101091'
        AND dish_type_children_code = '4567'
    AND source = 'final'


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
WHERE ds >= 20230304
and ds <= 20230417
and area_city_id not in ('820000','710000','810000')
AND store_code = '101091'
AND dish_type_children_code = '4567'
order by store_code,ds,dish
;

-----查看准确率   测试模型 预测出来的预测结果 和 实际值比较准确率 
SELECT AVG(a.forecast_qty) AS 平均预测值
    ,AVG(b.real_qty) AS 平均实际值
    ,SUM(IF(a.forecast_qty>b.real_qty,a.forecast_qty-b.real_qty,0))/SUM(real_qty) AS 正向偏差率
    ,SUM(IF(a.forecast_qty<b.real_qty,b.real_qty-a.forecast_qty,0))/SUM(real_qty) AS 逆向偏差率
    ,SUM(ABS(b.real_qty-a.forecast_qty))/SUM(real_qty) AS 综合偏差率
    ,SUM(IF(a.forecast_qty-b.real_qty>5 AND (a.forecast_qty-b.real_qty)/b.real_qty>0.2,1,0))/COUNT(1) AS 正向badcase率
    ,SUM(IF(b.real_qty-a.forecast_qty>5 AND (b.real_qty-a.forecast_qty)/b.real_qty>0.2,1,0))/COUNT(1) AS 逆向badcase率
    ,SUM(IF(ABS(b.real_qty-a.forecast_qty)>5 AND ABS(b.real_qty-a.forecast_qty)/b.real_qty>0.2,1,0))/COUNT(1) AS 综合badcase率
FROM alg_prd_dev.dwd_forecast_dish_sale_model_di AS a
left join alg_prd.ads_forecast_dish_sale_evaluation_di AS b 
     ON a.store_code = b.store_code
     AND a.dish_unicode = b.dish_unicode
     AND b.ds = 20230427
     AND b.model = 'final'
WHERE a.ds = 20230426
--AND a.store_code = '101091'
--AND a.dish_unicode = '77733'
AND a.forecast_date = '20230427'
--AND a.dish_unicode in (SELECT dish_unicode
--                      FROM alg_prd.dwd_forecast_dish_sale_ratio_model_di 
--                      WHERE ds = 20230426
--                              AND dish_type_children_code = '4567'
--                              AND store_code = '101091')
AND a.source = 'lgbm'
GROUP BY a.dish_unicode
;

SELECT *
FROM alg_prd.dwd_forecast_dish_sale_ratio_model_di 
WHERE ds = 20230415
AND dish_type_children_code = '4567'
AND store_code = '101091'
;


----调研近一周偏差率有无巨大偏差情况
SELECT store_code,dish_unicode,dish_name
      ,SUM(CAST(forecast_qty AS INT))
      ,SUM(CAST(real_qty AS INT))
      ,SUM(NVL(forecast_qty,0))/SUM(NVL(real_qty,0)) AS A
      ,SUM(CAST(NVL(forecast_qty,0) AS INT) - CAST(NVL(real_qty,0) AS INT)) AS A_B
      ,SUM(NVL(real_qty,0))/SUM(NVL(forecast_qty,0)) AS B
      ,SUM(CAST(NVL(real_qty,0) AS INT) - CAST(NVL(forecast_qty,0) AS INT)) AS B_A
    ,SUM(IF(a.forecast_qty>a.real_qty,a.forecast_qty-a.real_qty,0))/SUM(real_qty) AS 正向偏差率
    ,SUM(IF(a.forecast_qty<a.real_qty,a.real_qty-a.forecast_qty,0))/SUM(real_qty) AS 逆向偏差率
    ,round(SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty),2) AS 综合偏差率
FROM alg_prd.ads_forecast_dish_sale_evaluation_di AS a
WHERE dish_type_children_code = '4567'
AND ds >= 20230412
AND ds <= 20230418
AND model = 'final'
GROUP BY store_code,dish_unicode,dish_name 
;


SELECT * 
FROM alg_prd.dwd_forecast_dish_sale_statistics_di
WHERE ds = 20230415
  AND store_code = '101091'
  AND dish_unicode in (SELECT dish_unicode
                        FROM alg_prd.dwd_forecast_dish_sale_ratio_model_di 
                        WHERE ds = 20230415
                                AND dish_type_children_code = '4567'
                                AND store_code = '101091')