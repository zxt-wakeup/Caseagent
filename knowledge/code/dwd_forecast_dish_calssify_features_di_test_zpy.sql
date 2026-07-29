--odps sql 
--********************************************************************--
--创建时间:2022-11-22 15:34:51
--创建者:朱朋洋 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
set odps.sql.session.resources=forecast_dish_classify_features.py;

-- CREATE TABLE IF NOT EXISTS alg_prd_dev.dwd_forecast_dish_calssify_features_di_test(
-- 	store_code STRING COMMENT '门店ID',
-- 	city STRING COMMENT '城市编码',
-- 	city_level STRING COMMENT '城市等级',
-- 	province STRING COMMENT '省份编码',
-- 	mj STRING COMMENT '是否美甲',
-- 	`type` STRING COMMENT '菜品小类',
-- 	wk STRING COMMENT '周几',
-- 	adb_time STRING COMMENT '业务日期',
-- 	day_weather_code STRING COMMENT '白天天气编码',
-- 	day_air_temperature STRING COMMENT '白天温度',
-- 	night_weather_code STRING COMMENT '夜晚天气编码',
-- 	night_air_temperature STRING COMMENT '夜晚温度',
-- 	num_residence STRING COMMENT '住宅',
-- 	num_school STRING COMMENT '学校',
-- 	num_shopping STRING COMMENT '购物',
-- 	num_catering STRING COMMENT '餐饮',
-- 	num_sights STRING COMMENT '风景名胜',
-- 	md STRING COMMENT '月日',
-- 	qty STRING COMMENT '销量',
-- 	lag1 STRING COMMENT '延1',
-- 	lag2 STRING COMMENT '延2',
-- 	lag3 STRING COMMENT '延3',
-- 	lag4 STRING COMMENT '延4',
-- 	lag5 STRING COMMENT '延5',
-- 	lag6 STRING COMMENT '延6',
-- 	lag7 STRING COMMENT '延7',
-- 	lag8 STRING COMMENT '延8',
-- 	lag9 STRING COMMENT '延9',
-- 	lag10 STRING COMMENT '延10',
-- 	lag11 STRING COMMENT '延11',
-- 	lag12 STRING COMMENT '延12',
-- 	lag13 STRING COMMENT '延13',
-- 	lag14 STRING COMMENT '延14',
-- 	sum3 STRING COMMENT '求和3',
-- 	sum7 STRING COMMENT '求和7',
-- 	sum10 STRING COMMENT '求和8,9,10',
-- 	sum14 STRING COMMENT '求和8-14',
-- 	trend1 STRING COMMENT 'lag1/lag8',
-- 	trend3 STRING COMMENT 'sum3/sum10',
-- 	trend7 STRING COMMENT 'sum7/sum14',
-- 	period STRING COMMENT 'lag7/sum7'
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('comment'='菜品分类销量预测特征预处理表');

with tb as (
    SELECT
  a.store_code,
  a.area_city_id,  
  CASE WHEN a.area_level = '一线城市' THEN 'a'
     WHEN a.area_level = '新一线城市' THEN 'b'
     WHEN a.area_level = '二线城市' THEN 'c'
     WHEN a.area_level = '三线城市' THEN 'd'
     WHEN a.area_level = '四线城市' THEN 'e'
     WHEN a.area_level = '五线城市' THEN 'f'
    ELSE 0 END AS area_level,
  a.pro_id,
  a.mj,
  a.dish_type_children_code,
  a.day_of_week,
  a.adb_time AS ds,
  w.day_weather_code,     --白天天气编码
  w.day_air_temperature,  --白天温度
  w.night_weather_code,   --夜晚天气编码
  w.night_air_temperature, --夜晚温度
  p.num_residence,  --住宅
  p.num_school,     --学校
  p.num_shopping,   --购物
  p.num_catering,   --餐饮
  p.num_sights,     --风景名胜
  cast(nvl(bzmd.qty,0) as string) AS md, --月日
  cast(nvl(a.qty,0) as string) as qty
FROM alg_prd.dwd_forecast_dish_classify_reg_fix_di_test a
LEFT JOIN (
    SELECT 
        store_code
        ,dish_type_children_code
        ,qty
        ,wk_bzds
    FROM (
        SELECT 
            b.b_ds AS wk_bzds
            ,ds
            ,store_code
            ,dish_type_children_code
            ,cast(nvl(qty,0) as string) as qty
            ,row_number() OVER (PARTITION BY store_code,dish_type_children_code,b.b_ds ORDER BY cast(nvl(qty,0) as int) desc) AS rn
        FROM alg_prd.dwd_forecast_dish_classify_reg_fix_di_test a
        LEFT JOIN (
            SELECT 
                distinct 
                ds AS b_ds 
            FROM alg_prd.dwd_forecast_dish_classify_reg_fix_di_test 
            WHERE ds >= '20220801'
            ) b
        ON (SUBSTR(ds,1,4) = SUBSTR(b.b_ds,1,4) - 1
        AND weekofyear(to_date(ds, 'yyyymmdd')) = weekofyear(to_date(b.b_ds, 'yyyymmdd')) )
        WHERE a.ds > 0
        AND b.b_ds IS NOT NULL
        )
    WHERE rn = 4
    ) bzmd
ON bzmd.store_code = a.store_code
AND bzmd.dish_type_children_code = a.dish_type_children_code
AND bzmd.wk_bzds = a.ds
LEFT JOIN (
    SELECT  
        store_code
        ,areacode
        ,CASE 
            WHEN day_weather = '雾'     THEN '18'
            WHEN day_weather = '大雨'   THEN '09'
            WHEN day_weather = '中雨'   THEN '08'
            WHEN day_weather = '大暴雨' THEN '11'
            WHEN day_weather = '阵雨'   THEN '03'
            WHEN day_weather = '多云'   THEN '01'
            WHEN day_weather = '晴'     THEN '00'
            WHEN day_weather = '小雨'   THEN '07'
            WHEN day_weather = '阴'     THEN '02'
            WHEN day_weather = '暴雨'   THEN '10'
            WHEN day_weather = '雷阵雨' THEN '04'
            ELSE day_weather_code END AS day_weather_code
        ,day_air_temperature                    
        ,CASE 
            WHEN night_weather = '雾'     THEN '18'
            WHEN night_weather = '大雨'   THEN '09'
            WHEN night_weather = '中雨'   THEN '08'
            WHEN night_weather = '大暴雨' THEN '11'
            WHEN night_weather = '阵雨'   THEN '03'
            WHEN night_weather = '多云'   THEN '01'
            WHEN night_weather = '晴'     THEN '00'
            WHEN night_weather = '小雨'   THEN '07'
            WHEN night_weather = '阴'     THEN '02'
            WHEN night_weather = '暴雨'   THEN '10'
            WHEN night_weather = '雷阵雨' THEN '04'
            ELSE night_weather_code END AS night_weather_code
        ,night_air_temperature
        ,ds
    FROM alg_prd.ods_future_weather_week_di
    WHERE ds <= '${bizdate}' 
    ) w
ON a.store_code = w.store_code
AND a.ds = w.ds
LEFT JOIN (
    SELECT 
        store_code
        ,NVL(num_residence,0) AS num_residence --住宅
        ,IF(NVL(num_school,0)>=1,1,0) AS num_school --学校
        ,IF(NVL(num_shopping,0)>=1,1,0) AS num_shopping --购物
        ,CASE 
            WHEN NVL(num_catering,0) > 0 AND NVL(num_catering,0) <= 5 THEN 1
            WHEN NVL(num_catering,0) > 5 AND NVL(num_catering,0) <= 10 THEN 2
            WHEN NVL(num_catering,0) > 10 AND NVL(num_catering,0) <= 15 THEN 3
            WHEN NVL(num_catering,0) > 15 AND NVL(num_catering,0) <= 20 THEN 4
            WHEN NVL(num_catering,0) > 20 AND NVL(num_catering,0) <= 25 THEN 5
            WHEN NVL(num_catering,0) > 25 AND NVL(num_catering,0) <= 30 THEN 6
            WHEN NVL(num_catering,0) > 30 AND NVL(num_catering,0) <= 35 THEN 7
            WHEN NVL(num_catering,0) > 35 AND NVL(num_catering,0) <= 40 THEN 8
            WHEN NVL(num_catering,0) > 40 AND NVL(num_catering,0) <= 45 THEN 9
            WHEN NVL(num_catering,0) > 45 THEN 0
            ELSE 0 END AS num_catering --餐饮
        ,CASE 
            WHEN NVL(num_sights,0) = 0 THEN 0
            WHEN NVL(num_sights,0) = 1 THEN 1
            WHEN NVL(num_sights,0) = 2  THEN 2
            WHEN NVL(num_sights,0) = 3  THEN 3
            WHEN NVL(num_sights,0) = 4  THEN 4
            WHEN NVL(num_sights,0) >= 5  THEN 5
            ELSE 0 END AS num_sights --风景名胜
    FROM alg_prd.ods_store_poi_features_df
    WHERE ds = '${bizdate}' 
    ) p
ON a.store_code = p.store_code
WHERE ((a.ds <= '${bizdate}' AND a.ds >= 20220801)
      OR (replace(substr(dateadd(dateadd(to_date('${bizdate}', 'yyyymmdd'), -1, 'yyyy'), -14, 'dd'),1,10),'-','') <= a.ds
      AND replace(substr(dateadd(dateadd(to_date('${bizdate}', 'yyyymmdd'), -1, 'yyyy'), 14, 'dd'),1,10),'-','') >=  a.ds)
      )
--AND a.store_code = '107515'
order by a.store_code,a.dish_type_children_code,a.ds
)
INSERT OVERWRITE TABLE alg_prd_dev.dwd_forecast_dish_calssify_features_di_test PARTITION (ds='${bizdate}')
select 
    TRANSFORM(a.*) using 'python forecast_dish_classify_features.py'
    as (store_code,city,city_level,province,mj,dish_type_children_code,wk,ds,day_weather_code,day_air_temperature,night_weather_code,night_air_temperature,num_residence,num_school,num_shopping,num_catering,num_sights,md,qty,lag1,lag2,lag3,lag4,lag5,lag6,lag7,lag8,lag9,lag10,lag11,lag12,lag13,lag14,sum3,sum7,sum10,sum14,trend1,trend3,trend7,period)
from (
    select tb.*
    from tb
    DISTRIBUTE BY store_code sort by store_code,dish_type_children_code,ds
    ) a
;
