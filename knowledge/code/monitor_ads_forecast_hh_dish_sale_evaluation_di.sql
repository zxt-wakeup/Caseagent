--odps sql 
--********************************************************************--
--创建时间:2022-11-09 15:38:29
--创建者:朱朋洋 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

insert overwrite table alg_prd.monitor_ads_forecast_hh_dish_sale_evaluation_di partition(ds='${bizdate}')
select 
    'ads_forecast_hh_classify_evaluation_di' as table_name,
    '${bizdate}' as adb_time,
    max(etl_time) as max_etl_time,
    getdate() as etl_time
from alg_prd.ads_forecast_hh_dish_sale_evaluation_di where ds >= '${bizdate}'