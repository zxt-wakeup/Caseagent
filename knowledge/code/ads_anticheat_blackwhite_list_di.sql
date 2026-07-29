--@exclude_output=alg_prd.ads_anticheat_blackwhite_list_hi
--@exclude_input=alg_prd.dws_anticheat_blackwhite_list_hi
--@exclude_input=udi.src_cust_info_collection_di
--@exclude_input=cmdm.dim_pub_store_basic
--odps sql 
--********************************************************************--
--创建时间:2022-08-25 16:13:49
--创建者:康乐 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
INSERT OVERWRITE TABLE alg_prd.ads_anticheat_blackwhite_list_hi 
PARTITION (type,ds,hh)
    SELECT 
    uuid() AS data_id
    ,mbr_mobile
    ,mbr_id
    ,create_time
    ,expire_time
    ,rules
    ,'${bizdate}'   AS  adb_time
    ,TO_DATE('${bizdate}','yyyymmdd') AS data_time
    ,getdate() AS etl_time
    ,type
    ,ds
    ,hh
    FROM 
    alg_prd.dws_anticheat_blackwhite_list_hi 
    where ds = '${bizdate}' and hh = 'daily_rules'


