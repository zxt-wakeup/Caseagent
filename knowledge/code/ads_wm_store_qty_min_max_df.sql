--odps sql 
--********************************************************************--
--创建时间:2026-05-21 14:56:52
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


with yq_table_out as ( 
    select data_time AS busi_date
    ,b.pos_store_id
    ,busi_type --业务类型
    ,sum(income_tax) as real_qty  
    from argo_2.ads_trd_krywm_store_bill_df a 
    left JOIN argo_2.ads_algo_gyl_base_organization_day_df AS b
    on a.store_code = b.store_code
    AND b.ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
    where  a.ds = MAX_PT('argo_2.ads_trd_krywm_store_bill_df')
    GROUP BY data_time,b.pos_store_id,busi_type
)
,yq_table_qty as ( 
    select busi_date
        ,pos_store_id
        ,busi_type --业务类型
        ,real_qty  
    from yq_table_out
    UNION 
    select busi_date
        ,pos_store_id
        ,'外卖总营业额' AS busi_type --业务类型
        ,sum(real_qty) as real_qty  
    from yq_table_out
    GROUP BY busi_date,pos_store_id
)
,yq_gdf as (
    select busi_date,busi_type,pos_store_id,real_qty,week_day,date_attribute,
        row_number() over(partition by pos_store_id,week_day,busi_type order by busi_date desc) as rn
    from yq_table_qty a
    inner join
    (
        select TO_CHAR(use_date,'yyyymmdd') use_date,week_day,date_attribute,sales_blacklist
        from argo_2.ads_alg_ieos_marketing_calendar_df
        where ds = max_pt('argo_2.ads_alg_ieos_marketing_calendar_df')
            AND nvl(sales_blacklist,0)=0 
    ) b
    on a.busi_date = b.use_date
)
insert overwrite table argo_2.ads_wm_store_qty_min_max_df PARTITION(ds = '${today}')
select pos_store_id,
    busi_type,
    CAST(ROUND(SUM(IF(a.date_attribute=2, a.real_qty, 0)) /
            SUM(IF(a.date_attribute=2, 1, 0)),0) AS INT) AS table_num_min
    ,CAST(ROUND(SUM(IF(a.date_attribute=1, a.real_qty, 0)) /
            SUM(IF(a.date_attribute=1, 1, 0)),0) AS INT) AS table_num_max
from yq_gdf a
where rn <=2
group by pos_store_id,busi_type
;
