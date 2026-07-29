--@exclude_input=alg_prd.ods_alg_ieos_marketing_calendar_df
--odps sql 
--********************************************************************--
--创建时间:2025-04-15 10:19:25
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
set odps.sql.hive.compatible=true;

INSERT OVERWRITE TABLE alg_prd.ads_alg_ieos_marketing_calendar_df PARTITION(ds = '${today}')
SELECT 
    a.use_date,
    a.week_day,
    a.festival_holiday,
    a.date_attribute,
    a.rest_day_status,
    a.sales_blacklist,
    case when nvl(a.festival_holiday,'')<>'' and b.table_num_max_ratio is not null then b.table_num_max_ratio
        when nvl(a.festival_holiday,'')<>'' and b.table_num_max_ratio is null then a.festival_holiday_num
    else 1 end as festival_holiday_num,
    a.create_name,
    a.create_time,
    a.update_name,
    GETDATE() update_time,
    if(nvl(a.festival_holiday,'')<>'' and b.table_num_max_ratio>0,1,push_status) as push_status
FROM 
alg_prd.ods_alg_ieos_marketing_calendar_df a
LEFT JOIN 
(   select
    use_date,SUM(calculate_tables)/SUM(high_tables) table_num_max_ratio
    from (
        select * from alg_prd.ads_alg_ieos_marketing_calendar_item_di
        where ds='${today}' and category_id='110') a
    GROUP BY use_date
) b ON a.use_date=b.use_date
WHERE a.ds='${today}'
