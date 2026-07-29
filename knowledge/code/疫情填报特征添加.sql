--odps sql 
--********************************************************************--
--创建时间:2022-10-31 10:03:32
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


SELECT replace(substr(d_date,1,10),'-',''),count(distinct store_name),count(1)
FROM uds.ads_kunlun_epidemic_effect_df
WHERE ds = '20221030' 
group by replace(substr(d_date,1,10),'-','')

---准确率
select  a.adb_time
    ,AVG(a.pred_qty) AS pred_qty
    ,AVG(a.real_qty) AS real_qty
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS pdr
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS ndr
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS ddr
    ,SUM(IF(a.pred_qty-a.real_qty>20 AND (a.pred_qty-a.real_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS a
    ,SUM(IF(a.real_qty-a.pred_qty>20 AND (a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS b
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>20 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS c
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
WHERE MODEL = 'lgbm'
AND ds = '20221029'
--AND ds >= '20220913'
--AND ds <= '20220924'
--AND dish_type_children_code NOT IN ('1301','4567','4568','199999')  
AND EXISTS(SELECT 1 FROM uds.ads_kunlun_epidemic_effect_df b
            WHERE b.ds = '20221030' 
                AND substr(b.d_date,1,10)= '2022-10-29'
                AND a.store_code = b.store_code
    )
group by a.adb_time;


---准确率
select  a.adb_time
    ,AVG(a.pred_qty) AS pred_qty
    ,AVG(a.real_qty) AS real_qty
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS pdr
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS ndr
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS ddr
    ,SUM(IF(a.pred_qty-a.real_qty>20 AND (a.pred_qty-a.real_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS a
    ,SUM(IF(a.real_qty-a.pred_qty>20 AND (a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS b
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>20 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS c
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
WHERE MODEL = 'lgbm'
AND ds = '20221029'
--AND ds >= '20220913'
--AND ds <= '20220924'
--AND dish_type_children_code NOT IN ('1301','4567','4568','199999')  
group by a.adb_time;


---准确率
select  a.adb_time
    ,AVG(a.pred_qty) AS pred_qty
    ,AVG(a.real_qty) AS real_qty
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS pdr
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS ndr
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS ddr
    ,SUM(IF(a.pred_qty-a.real_qty>20 AND (a.pred_qty-a.real_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS a
    ,SUM(IF(a.real_qty-a.pred_qty>20 AND (a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS b
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>20 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS c
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
WHERE MODEL = 'lgbm'
AND ds = '20221028'
--AND ds >= '20220913'
--AND ds <= '20220924'
--AND dish_type_children_code NOT IN ('1301','4567','4568','199999')  
AND EXISTS(SELECT 1 FROM uds.ads_kunlun_epidemic_effect_df b
            WHERE b.ds = '20221030' 
                AND substr(b.d_date,1,10)= '2022-10-28'
                AND a.store_code = b.store_code
    )
group by a.adb_time;


---准确率
select  a.adb_time
    ,AVG(a.pred_qty) AS pred_qty
    ,AVG(a.real_qty) AS real_qty
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS pdr
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS ndr
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS ddr
    ,SUM(IF(a.pred_qty-a.real_qty>20 AND (a.pred_qty-a.real_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS a
    ,SUM(IF(a.real_qty-a.pred_qty>20 AND (a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS b
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>20 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS c
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
WHERE MODEL = 'lgbm'
AND ds = '20221028'
--AND ds >= '20220913'
--AND ds <= '20220924'
--AND dish_type_children_code NOT IN ('1301','4567','4568','199999')  
group by a.adb_time;


---准确率
select  a.adb_time
    ,AVG(a.pred_qty) AS pred_qty
    ,AVG(a.real_qty) AS real_qty
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS pdr
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS ndr
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS ddr
    ,SUM(IF(a.pred_qty-a.real_qty>20 AND (a.pred_qty-a.real_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS a
    ,SUM(IF(a.real_qty-a.pred_qty>20 AND (a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS b
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>20 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS c
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
WHERE MODEL = 'lgbm'
AND ds = '20221027'
--AND ds >= '20220913'
--AND ds <= '20220924'
--AND dish_type_children_code NOT IN ('1301','4567','4568','199999')  
AND EXISTS(SELECT 1 FROM uds.ads_kunlun_epidemic_effect_df b
            WHERE b.ds = '20221030' 
                AND substr(b.d_date,1,10)= '2022-10-27'
                AND a.store_code = b.store_code
    )
group by a.adb_time;


---准确率
select  a.adb_time
    ,AVG(a.pred_qty) AS pred_qty
    ,AVG(a.real_qty) AS real_qty
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS pdr
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS ndr
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS ddr
    ,SUM(IF(a.pred_qty-a.real_qty>20 AND (a.pred_qty-a.real_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS a
    ,SUM(IF(a.real_qty-a.pred_qty>20 AND (a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS b
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>20 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS c
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
WHERE MODEL = 'lgbm'
AND ds = '20221027'
--AND ds >= '20220913'
--AND ds <= '20220924'
--AND dish_type_children_code NOT IN ('1301','4567','4568','199999')  
group by a.adb_time;


---准确率
select  a.adb_time
    ,AVG(a.pred_qty) AS pred_qty
    ,AVG(a.real_qty) AS real_qty
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS pdr
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS ndr
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS ddr
    ,SUM(IF(a.pred_qty-a.real_qty>20 AND (a.pred_qty-a.real_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS a
    ,SUM(IF(a.real_qty-a.pred_qty>20 AND (a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS b
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>20 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS c
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
WHERE MODEL = 'lgbm'
AND ds = '20221026'
--AND ds >= '20220913'
--AND ds <= '20220924'
--AND dish_type_children_code NOT IN ('1301','4567','4568','199999')  
AND EXISTS(SELECT 1 FROM uds.ads_kunlun_epidemic_effect_df b
            WHERE b.ds = '20221030' 
                AND substr(b.d_date,1,10)= '2022-10-26'
                AND a.store_code = b.store_code
    )
group by a.adb_time;


---准确率
select  a.adb_time
    ,AVG(a.pred_qty) AS pred_qty
    ,AVG(a.real_qty) AS real_qty
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS pdr
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS ndr
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS ddr
    ,SUM(IF(a.pred_qty-a.real_qty>20 AND (a.pred_qty-a.real_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS a
    ,SUM(IF(a.real_qty-a.pred_qty>20 AND (a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS b
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>20 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS c
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
WHERE MODEL = 'lgbm'
AND ds = '20221026'
--AND ds >= '20220913'
--AND ds <= '20220924'
--AND dish_type_children_code NOT IN ('1301','4567','4568','199999')  
group by a.adb_time;


---准确率
select  a.adb_time
    ,AVG(a.pred_qty) AS pred_qty
    ,AVG(a.real_qty) AS real_qty
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS pdr
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS ndr
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS ddr
    ,SUM(IF(a.pred_qty-a.real_qty>20 AND (a.pred_qty-a.real_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS a
    ,SUM(IF(a.real_qty-a.pred_qty>20 AND (a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS b
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>20 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS c
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
WHERE MODEL = 'lgbm'
AND ds = '20221025'
--AND ds >= '20220913'
--AND ds <= '20220924'
--AND dish_type_children_code NOT IN ('1301','4567','4568','199999')  
AND EXISTS(SELECT 1 FROM uds.ads_kunlun_epidemic_effect_df b
            WHERE b.ds = '20221030' 
                AND substr(b.d_date,1,10)= '2022-10-25'
                AND a.store_code = b.store_code
    )
group by a.adb_time;


---准确率
select  a.adb_time
    ,AVG(a.pred_qty) AS pred_qty
    ,AVG(a.real_qty) AS real_qty
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS pdr
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS ndr
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS ddr
    ,SUM(IF(a.pred_qty-a.real_qty>20 AND (a.pred_qty-a.real_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS a
    ,SUM(IF(a.real_qty-a.pred_qty>20 AND (a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS b
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>20 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS c
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
WHERE MODEL = 'lgbm'
AND ds = '20221025'
--AND ds >= '20220913'
--AND ds <= '20220924'
--AND dish_type_children_code NOT IN ('1301','4567','4568','199999')  
group by a.adb_time;


---准确率
select  a.adb_time
    ,AVG(a.pred_qty) AS pred_qty
    ,AVG(a.real_qty) AS real_qty
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS pdr
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS ndr
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS ddr
    ,SUM(IF(a.pred_qty-a.real_qty>20 AND (a.pred_qty-a.real_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS a
    ,SUM(IF(a.real_qty-a.pred_qty>20 AND (a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS b
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>20 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS c
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
WHERE MODEL = 'lgbm'
AND ds = '20221024'
--AND ds >= '20220913'
--AND ds <= '20220924'
--AND dish_type_children_code NOT IN ('1301','4567','4568','199999')  
AND EXISTS(SELECT 1 FROM uds.ads_kunlun_epidemic_effect_df b
            WHERE b.ds = '20221030' 
                AND substr(b.d_date,1,10)= '2022-10-24'
                AND a.store_code = b.store_code
    )
group by a.adb_time;


---准确率
select  a.adb_time
    ,AVG(a.pred_qty) AS pred_qty
    ,AVG(a.real_qty) AS real_qty
    ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS pdr
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS ndr
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS ddr
    ,SUM(IF(a.pred_qty-a.real_qty>20 AND (a.pred_qty-a.real_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS a
    ,SUM(IF(a.real_qty-a.pred_qty>20 AND (a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS b
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>20 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.3,1,0))/COUNT(1) AS c
FROM 
    alg_prd.ads_forecast_dish_calssify_evaluation_di a
WHERE MODEL = 'lgbm'
AND ds = '20221024'
--AND ds >= '20220913'
--AND ds <= '20220924'
--AND dish_type_children_code NOT IN ('1301','4567','4568','199999')  
group by a.adb_time;




CREATE TABLE IF NOT EXISTS alg_prd_dev.dwd_forecast_dish_calssify_features_di_yq(
	store_code STRING COMMENT '门店ID',
	city STRING COMMENT '城市编码',
	city_level STRING COMMENT '城市等级',
	province STRING COMMENT '省份编码',
	mj STRING COMMENT '是否美甲',
	`type` STRING COMMENT '菜品小类',
	wk STRING COMMENT '周几',
	adb_time STRING COMMENT '业务日期',
	day_weather_code STRING COMMENT '白天天气编码',
	day_air_temperature STRING COMMENT '白天温度',
	night_weather_code STRING COMMENT '夜晚天气编码',
	night_air_temperature STRING COMMENT '夜晚温度',
	num_residence STRING COMMENT '住宅',
	num_school STRING COMMENT '学校',
	num_shopping STRING COMMENT '购物',
	num_catering STRING COMMENT '餐饮',
	num_sights STRING COMMENT '风景名胜',
	md STRING COMMENT '月日',
	qty STRING COMMENT '销量',
	yqcs STRING COMMENT '近七天疫情次数',
	status STRING COMMENT '昨日疫情填报状态',
	bzyq STRING COMMENT '昨日是否疫情',
	lag1 STRING COMMENT '延1',
	lag2 STRING COMMENT '延2',
	lag3 STRING COMMENT '延3',
	lag4 STRING COMMENT '延4',
	lag5 STRING COMMENT '延5',
	lag6 STRING COMMENT '延6',
	lag7 STRING COMMENT '延7',
	lag8 STRING COMMENT '延8',
	lag9 STRING COMMENT '延9',
	lag10 STRING COMMENT '延10',
	lag11 STRING COMMENT '延11',
	lag12 STRING COMMENT '延12',
	lag13 STRING COMMENT '延13',
	lag14 STRING COMMENT '延14',
	sum3 STRING COMMENT '求和3',
	sum7 STRING COMMENT '求和7',
	sum10 STRING COMMENT '求和8,9,10',
	sum14 STRING COMMENT '求和8-14',
	trend1 STRING COMMENT 'lag1/lag8',
	trend3 STRING COMMENT 'sum3/sum10',
	trend7 STRING COMMENT 'sum7/sum14',
	period STRING COMMENT 'lag7/sum7'
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='菜品分类销量预测特征预处理表_疫情');