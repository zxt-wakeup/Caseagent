--odps sql 
--********************************************************************--
--创建时间:2023-07-31 15:00:03
--创建者:孙文润 
--所属主题：(进销存)
--功能说明：（飞书群url）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


INSERT OVERWRITE TABLE udi.manual_region_webhook_url PARTITION(ds='19700101')
SELECT
  manager_region_name,
  webhook_url,
  add_date
 FROM udi_dev.manual_region_webhook_url
 WHERE ds = '19700101' 
 AND 
(WEEKDAY(TO_DATE('${today}' , 'yyyymmdd')) IN ('0','2','4')
  OR 
  (WEEKDAY(TO_DATE('${today}' , 'yyyymmdd')) IN ('1','3')
   AND manager_region_name IN ('王刚','朱小林')
   ))
;