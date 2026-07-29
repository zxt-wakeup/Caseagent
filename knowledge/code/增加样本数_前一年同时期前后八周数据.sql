--odps sql 
--********************************************************************--
--创建时间:2022-09-23 15:08:41
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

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
  a.adb_time,
  cast(nvl(a.qty,0) as string) as qty
FROM alg_prd.dwd_forecast_dish_classify_reg_fix_di a
WHERE a.ds <= """ + str(bizdate) + """
 order by a.store_code,a.dish_type_children_code,a.ds 




  SELECT dish_code
        ,dish_name
        ,dish_type_children_code
        ,dish_type_children_name
        ,count(1)
    FROM
    cmdm.dim_itm_dish
    WHERE
      ds >= '${bizdate01}'
      AND ds <= '${bizdate02}'
    --AND dish_type_children_name in ("牛羊肉类","主食类","豆面制品","水产及其制品","经典火锅菜","丸滑类","根茎与菌类","小吃类","特色菜类","叶菜类")

    --0914增加酒水大类
    AND dish_type_parent_name = '酒水'

    AND
    is_sale = 'Y'
    AND
    is_delete = 'N'
    group by dish_code
        ,dish_name
        ,dish_type_children_code
        ,dish_type_children_name
        ;




SELECT dish_type_children_code,sum(qty) FROM alg_prd.ods_forecast_dish_classify_reg_di WHERE ds = 20210801
group by dish_type_children_code
;

SELECT dish_type_children_code,sum(sale_quantity) FROM alg_prd.ods_forecast_dish_classify_basedata_di WHERE ds >0
group by dish_type_children_code
;


SELECT ds,count(distinct dish_type_children_code),count(1),sum(sale_quantity)  FROM alg_prd.ods_forecast_dish_classify_basedata_di WHERE ds > 0
group by ds
;


SELECT dish_type_children_code,sum(qty) FROM alg_prd.dwd_forecast_dish_classify_reg_fix_di WHERE ds = 20210801
group by dish_type_children_code
;







SELECT count(distinct store_code) FROM alg_prd.dwd_forecast_dish_classify_reg_fix_di WHERE ds = 20220928;
SELECT count(distinct store_code) FROM alg_prd.dwd_forecast_dish_calssify_basedata_fix_di WHERE ds = 20220928;



SELECT ds,source,count(distinct store_code) FROM alg_prd.dwd_forecast_dish_calssify_model_di WHERE ds >= 20220925 AND ds <= 20220928
group by ds,source;



SELECT ds,model,count(distinct store_code) FROM alg_prd.ads_forecast_dish_calssify_evaluation_di WHERE ds >= 20220925 AND ds <= 20220928
group by ds,model
;



SELECT ds,count(distinct store_code) FROM alg_prd.ods_forecast_dish_classify_reg_di WHERE ds >= 20220925 AND ds <= 20220928
group by ds
;




select * from alg_prd.ods_forecast_dish_classify_reg_di where ds = 20210801;

select ds,dish_type_children_code,sum(qty) from alg_prd.dwd_forecast_dish_classify_reg_fix_di where ds <= 20211031
group by ds,dish_type_children_code;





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
  a.adb_time,
  CAST(SUBSTR(a.adb_time,5,4) AS INT) y_md,
  w.day_weather_code,     --白天天气编码
  w.day_air_temperature,  --白天温度
  w.night_weather_code,   --夜晚天气编码
  w.night_air_temperature, --夜晚温度
  p.num_residence,  --住宅
  p.num_school,     --学校
  p.num_shopping,   --购物
  p.num_catering,   --餐饮
  p.num_sights,     --风景名胜
  cast(nvl(a.qty,0) as string) as qty

SELECT DISTINCT a.store_code
FROM alg_prd.dwd_forecast_dish_classify_reg_fix_di a
  LEFT JOIN (SELECT  store_code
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
                  WHERE ds <= 20220929 ) w
     ON a.store_code = w.store_code
    AND a.ds = w.ds
  LEFT JOIN (SELECT store_code
              ,IF(ROUND(NVL(num_residence,0)/10,1)>=1,1,ROUND(NVL(num_residence,0)/10,1)) AS num_residence --住宅
              ,IF(NVL(num_school,0)>=1,1,0) AS num_school --学校
              ,IF(NVL(num_shopping,0)>=1,1,0) AS num_shopping --购物
              ,CASE 
                  WHEN NVL(num_catering,0) > 0 AND NVL(num_catering,0) <= 5 THEN 0.1
                  WHEN NVL(num_catering,0) > 5 AND NVL(num_catering,0) <= 10 THEN 0.2
                  WHEN NVL(num_catering,0) > 10 AND NVL(num_catering,0) <= 15 THEN 0.3
                  WHEN NVL(num_catering,0) > 15 AND NVL(num_catering,0) <= 20 THEN 0.4
                  WHEN NVL(num_catering,0) > 20 AND NVL(num_catering,0) <= 25 THEN 0.5
                  WHEN NVL(num_catering,0) > 25 AND NVL(num_catering,0) <= 30 THEN 0.6
                  WHEN NVL(num_catering,0) > 30 AND NVL(num_catering,0) <= 35 THEN 0.7
                  WHEN NVL(num_catering,0) > 35 AND NVL(num_catering,0) <= 40 THEN 0.8
                  WHEN NVL(num_catering,0) > 40 AND NVL(num_catering,0) <= 45 THEN 0.9
                  WHEN NVL(num_catering,0) > 45 THEN 1
                  ELSE 0 END AS num_catering --餐饮
              ,CASE 
                  WHEN NVL(num_sights,0) = 0 THEN 0
                  WHEN NVL(num_sights,0) = 1 THEN 0.2
                  WHEN NVL(num_sights,0) = 2  THEN 0.4
                  WHEN NVL(num_sights,0) = 3  THEN 0.6
                  WHEN NVL(num_sights,0) = 4  THEN 0.8
                  WHEN NVL(num_sights,0) >= 5  THEN 1
                  ELSE 0 END AS num_sights --风景名胜
              FROM alg_prd.ods_store_poi_features_df
              WHERE ds = '20220919') p
    ON a.store_code = p.store_code
WHERE a.ds <= 20220929
--AND a.store_code = '100632'
AND nvl(a.qty,0) > 0
AND p.num_catering IS NULL
;



SELECT ds,adb_time,dish_type_children_code,sum(qty) FROM alg_prd.dwd_forecast_dish_classify_reg_fix_di WHERE ds <= 20220301
group by ds,adb_time,dish_type_children_code
order by ds,adb_time,dish_type_children_code;



select dateadd(dateadd(to_date('${bizdate}', 'yyyymmdd'), -1, 'yyyy'), -28, 'dd')
      ,dateadd(dateadd(to_date('${bizdate}', 'yyyymmdd'), -1, 'yyyy'), 28, 'dd')
;

SELECT replace(substr(dateadd(dateadd(to_date('${bizdate}', 'yyyymmdd'), -1, 'yyyy'), -28, 'dd'),1,10),'-','')
  ,datepart(to_date('${bizdate}', 'yyyymmdd'), 'mm')||datepart(to_date('${bizdate}', 'yyyymmdd'), 'dd')
  ,SUBSTR('${bizdate}',5,4)


;



drop table alg_prd_dev.dwd_forecast_dish_calssify_features_di;
drop table alg_prd.dwd_forecast_dish_calssify_features_di;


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
TBLPROPERTIES ('comment'='菜品分类销量预测特征预处理表');