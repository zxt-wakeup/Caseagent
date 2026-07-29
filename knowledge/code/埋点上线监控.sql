--odps sql 
--********************************************************************--
--创建时间:2023-09-05 10:44:37
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--device_rule_hi 
SELECT * FROM 
alg_prd.dwd_anticheat_feature_hi
where ds='${today}'
AND type='device_today'
AND hh='24'

--下一层device_rule_hi 1.找设备命中策略的
SELECT * FROM 
alg_prd.dws_anticheat_rule_hi
where type='device_today'
and ds=${today}
AND  hh='24'

--feature_mbr_hi 2.符合时间规则的出,监测是否有符合规则的
SELECT 
SPLIT(feature,"\\|")[32] AS today_device_rule_code
FROM 
alg_prd.dwd_anticheat_feature_hi
WHERE 
type='mbr'
AND 
ds='${today}'
AND 
hh='14'
AND 
SPLIT(feature,"\\|")[32] <> ''

--mbr_hi 策略层出
SELECT *
FROM 
alg_prd.dws_anticheat_rule_hi 
WHERE 
type='mbr' AND ds="${today}" AND hh="${lasthour}"




--rule_di
SELECT * FROM 
alg_prd.dwd_anticheat_feature_di
where ds='${bizdate}' 
AND type='device'

--mbr_di
SELECT * FROM 
alg_prd.dwd_anticheat_feature_di
where ds='${bizdate}' 
AND type='mbr'