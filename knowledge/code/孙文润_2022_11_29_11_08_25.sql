
---准确率
SELECT adb_time,store_code,time_region,pdr
,row_number () over ( PARTITION BY a.store_code,a.time_region,a.lx ORDER BY a.adb_time ) AS zx
FROM(SELECT adb_time,store_code,time_region,pdr
        ,REPLACE(SUBSTR(dateadd(to_date(adb_time,'yyyymmdd'),-CAST(row_number () 
                over ( PARTITION BY a.store_code,a.time_region 
                        ORDER BY a.adb_time ) AS INT ),'dd'),1,10),'-','') AS lx
    FROM (select  adb_time,store_code,time_region
            ,SUM(IF(a.forecast_qty>a.real_qty,a.forecast_qty-a.real_qty,0))/SUM(real_qty) AS pdr
            ,SUM(IF(a.forecast_qty<a.real_qty,a.real_qty-a.forecast_qty,0))/SUM(real_qty) AS ndr
        FROM 
            alg_prd.alg_prd.ads_forecast_table_evaluation_di a
        WHERE MODEL = 'lgbm'
        AND ds >= '20220801'
        AND ds <= '20221110'  
        group by adb_time,store_code,time_region) AS a
    WHERE pdr > 0) AS a

;





drop table alg_prd_dev.dwd_forecast_table_basedata_lgbm_di_test;
drop table alg_prd.dwd_forecast_table_basedata_lgbm_di_test;
CREATE TABLE IF NOT EXISTS alg_prd.dwd_forecast_table_basedata_lgbm_di_test(
	store_code STRING COMMENT '门店ID',
	city STRING COMMENT '城市编码',
	city_level STRING COMMENT '城市等级',
	province STRING COMMENT '省份编码',
	mj STRING COMMENT '是否美甲',
	`type` STRING COMMENT '菜品小类',
	wk STRING COMMENT '周几',
	adb_time STRING COMMENT '业务日期',
	weather_code STRING COMMENT '天气编码',
	air_temperature STRING COMMENT '温度',
	num_residence STRING COMMENT '住宅',
	num_school STRING COMMENT '学校',
	num_shopping STRING COMMENT '购物',
	num_catering STRING COMMENT '餐饮',
	num_sights STRING COMMENT '风景名胜',
	qty STRING COMMENT '销量',
	cycle_ratio STRING COMMENT '全城桌数同比*',
	rise_ratio STRING COMMENT '全城门店上升比例*',
	decline_ratio STRING COMMENT '全城门店下降比例*',
	rise_offset STRING COMMENT '门店上升偏差',
	decline_offset STRING COMMENT '门店下降偏差',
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
TBLPROPERTIES ('comment'='桌数预测特征预处理表_特征添加');