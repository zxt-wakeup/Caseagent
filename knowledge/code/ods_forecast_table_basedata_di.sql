--odps sql 
--********************************************************************--
--创建时间:2022-08-15 09:30:00
--创建者:刘杰 
--所属主题：(例如：桌数预测)
--功能说明：基础数据
--加工逻辑：
--影响说明：
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE TABLE alg_prd.ods_forecast_table_basedata_di
PARTITION(ds)
SELECT   
    store_code
    ,time_region
    ,sum(busi_table_cou) as qty
    ,ds 
FROM 
    edw_prd.dwd_trd_pos_bill_di 
WHERE 
    ds>='${bizone}'
AND ds<='${bizdate}'
AND pay_status=2  
GROUP BY store_code,time_region,ds
;

