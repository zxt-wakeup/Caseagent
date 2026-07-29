
---------------------------------找出正向偏差率大但未填报疫情影响状态的门店确认

select  adb_time,a.store_code
    ,c.store_name
    ,AVG(a.forecast_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.forecast_qty>a.real_qty,a.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(a.forecast_qty<a.real_qty,a.real_qty-a.forecast_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(a.forecast_qty-a.real_qty>5 AND (a.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.forecast_qty>5 AND (a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.forecast_qty)>5 AND ABS(a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
FROM 
(SELECT store_code,adb_time,SUM(forecast_qty) AS forecast_qty,SUM(real_qty) AS real_qty 
    FROM 
        alg_prd.ads_forecast_table_evaluation_di 
WHERE MODEL = 'lgbm'
AND ds = '20221130'  
    GROUP BY store_code,adb_time
    ) a
LEFT JOIN (select store_code,store_name,ds,case when store_status_code = '0' then '营业' ELSE '非营业' END as yy
                        from cmdm.dim_pub_store_basic 
                        where ds = 20221130
                        and store_type = '大陆'
                ) c
    ON a.store_code = c.store_code
WHERE a.store_code NOT in (SELECT store_code FROM uds.ads_kunlun_epidemic_effect_df b
            WHERE b.ds = '20221201'
                AND replace(substr(b.d_date,1,10),'-','') = '20221130'
                --AND replace(substr(b.d_date,1,10),'-','') >= '20221022'
                ) 
group by adb_time,a.store_code,c.store_name
order by SUM(IF(a.forecast_qty>a.real_qty,a.forecast_qty-a.real_qty,0))/SUM(real_qty) desc
;



-----二次验证门店是否在飞书疫情填报存在 14日
SELECT * FROM uds.ads_kunlun_epidemic_effect_df b
            WHERE b.ds = '20221121'
                AND replace(substr(b.d_date,1,10),'-','') = '20221120'
                AND store_code in ('101189','108056','101201','101007','117049'
				,'110766','115126','106785','109623','100644','103014','102244','110409','116072')
;


-----二次验证门店是否在飞书疫情填报存在 15日
SELECT store_code FROM uds.ads_kunlun_epidemic_effect_df b
            WHERE b.ds = '20221125'
                AND replace(substr(b.d_date,1,10),'-','') = '20221124'
                AND store_code in ('105031','116838','119979','107597'
									,'116144','111379','122417','107177','107294'
									,'119486','113788','117102','105682','120113')
;







--------1.添加列
alter table alg_prd_dev.dwd_forecast_dish_calssify_features_di 
  add columns (cycle_ratio STRING comment '全城桌数同比*'
            ,rise_ratio STRING comment '全城门店上升比例*'
            ,decline_ratio STRING comment '全城门店下降比例*'
            ,sum2 STRING comment '求和2*'
            ,sum9 STRING comment '求和8,9*'
            ,trend2 STRING comment 'sum2/sum9*');
--------2.更改列顺序
alter table alg_prd_dev.dwd_forecast_dish_calssify_features_di 
  change cycle_ratio1 cycle_ratio1 STRING after qty;

drop table alg_prd_dev.dwd_forecast_dish_calssify_features_di;

CREATE TABLE IF NOT EXISTS alg_prd_dev.dwd_forecast_dish_calssify_features_di(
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
	cycle_ratio STRING COMMENT '全城桌数同比*',
	rise_ratio STRING COMMENT '全城门店上升比例*',
	decline_ratio STRING COMMENT '全城门店下降比例*',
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
	sum2 STRING COMMENT '求和2*',
	sum3 STRING COMMENT '求和3',
	sum7 STRING COMMENT '求和7',
	sum9 STRING COMMENT '求和8,9*',
	sum10 STRING COMMENT '求和8,9,10',
	sum14 STRING COMMENT '求和8-14',
	trend1 STRING COMMENT 'lag1/lag8',
	trend2 STRING COMMENT 'sum2/sum9*',
	trend3 STRING COMMENT 'sum3/sum10',
	trend7 STRING COMMENT 'sum7/sum14',
	period STRING COMMENT 'lag7/sum7'
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='菜品分类销量预测特征预处理表');