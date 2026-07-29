--@exclude_output=alg_prd.ads_anticheat_tag_di
--@exclude_input=alg_prd.dws_anticheat_tag_di
--odps sql 
--********************************************************************--
--创建时间:2022-11-29 22:44:01
--创建者:康乐 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
set odps.sql.hive.compatible=true;
INSERT OVERWRITE TABLE alg_prd.ads_anticheat_tag_di
PARTITION (ds='${bizdate}')
SELECT 
    uuid() AS data_id
    ,mbr_id
    ,tag
    ,tag_log
    ,type
    ,TO_DATE(create_time,'yyyy-mm-dd hh:mi:ss')
    ,TO_DATE(expire_time,'yyyy-mm-dd hh:mi:ss')
    ,'${bizdate}'   AS  adb_time
    ,TO_DATE('${fbizdate}') AS data_time
    ,getdate() AS etl_time
FROM 
    alg_prd.dws_anticheat_tag_di
WHERE 
    ds = '${bizdate}'