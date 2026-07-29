--odps sql 
--********************************************************************--
--创建时间:2026-05-21 14:38:30
--创建者:王晓阳-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
SET odps.sql.type.system.odps2 = true
;


SELECT
  store_code,
  areacode,
  area,
  daytime,
  day_wind_direction,
  day_wind_power,
  day_weather_code,
  day_weather,
  day_air_temperature,
  night_wind_direction,
  night_wind_power,
  night_weather_code,
  night_weather,
  night_air_temperature,
  etl_time,
  ds
 FROM alg_prd.ods_future_weather_week_di
 WHERE ds = '20260528';