--odps sql 
--********************************************************************--
--创建时间:2025-01-22 20:37:14
--创建者:侯明辉-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE TABLE alg_prd.ods_emr_events_di PARTITION(ds)
  SELECT GET_JSON_OBJECT(value, '$.user.ssid') AS distinct_id,
         GET_JSON_OBJECT(value, '$.user.user_unique_id') AS login_id,
         GET_JSON_OBJECT(value, '$.header.carrier') AS carrier,
         GET_JSON_OBJECT(value, '$.header.os_name') AS os,
         GET_JSON_OBJECT(value, '$.header.app_version') AS app_version,
         GET_JSON_OBJECT(value, '$.header.app_name') AS app_name,
         GET_JSON_OBJECT(value, '$.header.access') AS network_type,
         GET_JSON_OBJECT(value, '$.header.device_brand') AS manufacturer,
         GET_JSON_OBJECT(value, '$.header.device_model') AS model,
         GET_JSON_OBJECT(GET_JSON_OBJECT(value, '$.header.custom'),
                         '$.system_name') AS all_platform,
         GET_JSON_OBJECT(value, '$.user.device_id') AS device_id,
         from_unixtime(cast(cast(GET_JSON_OBJECT(value, '$.local_time_ms') as
                                 bigint) / 1000 as bigint)) AS time,
         NVL(GET_JSON_OBJECT(value, '$.user.web_id'),
             GET_JSON_OBJECT(value, '$.user.device_id')) AS track_signup_original_id,
         GET_JSON_OBJECT(GET_JSON_OBJECT(value, '$.header.custom'),
                         '$.open_id') AS open_id,
         GET_JSON_OBJECT(value, '$.header.client_ip') AS ip,
         GET_JSON_OBJECT(value, '$.params.loc_city_id') as city,
         GET_JSON_OBJECT(value, '$.session_id') as session_id,
         GET_JSON_OBJECT(value, '$.event_name') AS event_name,
         CONCAT(ys, ms, ds) AS ds
    FROM udi.src_emr_events_di
   WHERE CONCAT(ys, ms, ds) >= '${bizdate}'
