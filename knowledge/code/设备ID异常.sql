--odps sql 
--********************************************************************--
--创建时间:2025-04-11 10:20:04
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


select value,
   GET_JSON_OBJECT(GET_JSON_OBJECT(value,'$.params'),'$.ipad_mac')   AS pad_mac
    ,GET_JSON_OBJECT(GET_JSON_OBJECT(value,'$.params'),'$.ipad_longitude')               AS ipad_longitude
    ,GET_JSON_OBJECT(GET_JSON_OBJECT(value,'$.params'),'$.ipad_latitude')                AS ipad_latitude
    ,GET_JSON_OBJECT(value,'$.event_name')                  AS event_name
from udi.src_emr_events_di
where concat(ys,ms,ds)='20251125' limit 100
    and GET_JSON_OBJECT(GET_JSON_OBJECT(value,'$.params'),'$.pad_mac')='43791934-A78E-4B1D-A13F-22BA669179EA'