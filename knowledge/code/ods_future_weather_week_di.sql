--@exclude_input=alg_prd.ods_weather_store_city_baseinfo_di
--odps sql 
--********************************************************************--
--创建时间:2022-09-20 09:42:17
--创建者:孙文润 
--所属主题：(算法域)
--功能说明：（门店天气一周预报）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
--
INSERT OVERWRITE TABLE alg_prd.ods_future_weather_week_di PARTITION (ds)
SELECT a.store_code --门店id
      ,a.areacode  --城市编码
      ,b.area      --城市名称
      ,b.daytime --预测时间
      ,b.day_wind_direction --白天风向
      ,b.day_wind_power     --白天风力
      ,b.day_weather_code   --白天天气编码
      ,b.day_weather      --白天天气
      ,b.day_air_temperature    --白天气温
      ,b.night_wind_direction   --晚上风向
      ,b.night_wind_power       --晚上风力
      ,b.night_weather_code     --晚上天气编码
      ,b.night_weather        --晚上天气
      ,b.night_air_temperature  --晚上气温
      ,GETDATE() AS etl_time
      ,b.daytime  --动态分区
FROM alg_prd.ods_weather_store_city_baseinfo_di a 
LEFT JOIN alg_prd.ods_future_weather_info_di b
ON a.areacode = b.areacode
AND b.ds = '${daydate}'
AND b.daytime > '${daydate}'
AND b.daytime <= '${daydate_7}'
WHERE a.ds = replace(date_sub(to_date('${daydate}','yyyymmdd'),dayofmonth(to_date('${daydate}','yyyymmdd'))),'-','')
AND b.daytime IS NOT NULL
;
 