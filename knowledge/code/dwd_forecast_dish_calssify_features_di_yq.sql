--odps sql 
--********************************************************************--
--创建时间:2022-10-31 14:32:23
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
set odps.sql.session.resources=forecast_dish_classify_features.py;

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
  --a.mj,
  cast(nvl(yq.gbts,0) as string) AS mj,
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
  --cast(nvl(bzmd.qty,0) as string) AS md, --月日
  cast(nvl(yq.ygjszs,0) as string) AS md,       --因疫情预计减少人数

  cast(nvl(a.qty,0) as string) as qty,
  cast(nvl(yq.yqcs,0) as string) AS yqcs,       --近七天疫情次数
  cast(nvl(yq.status,0) as string) AS status,   --昨日疫情状态
  cast(nvl(yq.bzyq,0) as string) AS bzyq        --昨日是否疫情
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
                  WHERE ds <= '${bizdate}' ) w
     ON a.store_code = w.store_code
    AND a.ds = w.ds
  LEFT JOIN (SELECT store_code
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
              WHERE ds = '20220919') p
    ON a.store_code = p.store_code
  LEFT JOIN (SELECT yq1.store_code
                   ,yq1.ds
                   ,COUNT(1) yqcs
                   ,NVL(yq2.status,0) AS status
                   ,NVL(yq2.ygjszs,0) AS ygjszs
                   ,IF(NVL(yq2.status,0)>0,1,0) AS bzyq --昨日是否受疫情影响
                   ,SUM(IF(NVL(yq1.status,0)='关闭堂食',1,0)) AS gbts --近七天关闭堂食天数
              FROM uds.ads_kunlun_epidemic_effect_df yq1
              LEFT JOIN (SELECT  store_code
                                ,ds
                                ,ygjszs
                                ,CASE WHEN status = '关闭堂食' THEN 1
                                        WHEN status = '受影响' THEN 2
                                        WHEN status = '闭店' THEN 3
                                        WHEN status = '限时' THEN 4
                                        WHEN status = '限流' THEN 5
                                        ELSE 6
                                    END status
                            FROM uds.ads_kunlun_epidemic_effect_df
                            WHERE ds >= 20220801
                            AND ds <= '${bizdate}'
                            AND replace(substr(d_date,1,10),'-','') = ds) yq2
                    ON yq1.ds = yq2.ds
                    AND yq1.store_code = yq2.store_code
              WHERE yq1.ds >= 20220801
              AND yq1.ds <= '${bizdate}'
              --AND yq1.STORE_CODE = '123006'
              AND replace(substr(d_date,1,10),'-','') > replace(substr(dateadd(to_date(yq1.ds, 'yyyymmdd'), -7, 'dd'),1,10),'-','')
              GROUP BY yq1.store_code,yq1.ds,yq2.status,yq2.ygjszs
              ) yq
    ON a.store_code = yq.store_code
    AND a.ds = yq.ds
WHERE ((a.ds <= '${bizdate}'
        AND a.ds >= 20220801)
      OR (replace(substr(dateadd(dateadd(to_date('${bizdate}', 'yyyymmdd'), -1, 'yyyy'), -14, 'dd'),1,10),'-','') <= a.ds
      AND replace(substr(dateadd(dateadd(to_date('${bizdate}', 'yyyymmdd'), -1, 'yyyy'), 14, 'dd'),1,10),'-','') >=  a.ds
          )
      )
--AND a.store_code = '107515'
AND a.store_code in (SELECT store_code FROM uds.ads_kunlun_epidemic_effect_df b
            WHERE b.ds = '${bizdate}' 
                AND replace(substr(b.d_date,1,10),'-','') = '${bizdate}'
                --AND replace(substr(b.d_date,1,10),'-','') >= '20221022'
                )
 order by a.store_code,a.dish_type_children_code,a.ds
)
INSERT OVERWRITE TABLE alg_prd.dwd_forecast_dish_calssify_features_di_yq PARTITION (ds='${bizdate}')
  select TRANSFORM(a.*) using 'python forecast_dish_classify_features.py'
  as (store_code,city,city_level,province,mj,dish_type_children_code,wk,ds,day_weather_code,day_air_temperature,night_weather_code,night_air_temperature,num_residence,num_school,num_shopping,num_catering,num_sights,md,qty,yqcs,status,bzyq,lag1,lag2,lag3,lag4,lag5,lag6,lag7,lag8,lag9,lag10,lag11,lag12,lag13,lag14,sum3,sum7,sum10,sum14,trend1,trend3,trend7,period)
  from (
  select tb.*
  from tb
  
  DISTRIBUTE BY store_code sort by store_code,dish_type_children_code,ds
  ) a
;

