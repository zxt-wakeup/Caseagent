--@exclude_input=argo_2.ads_alg_ieos_marketing_calendar_df
--@exclude_input=argo_2.src_yc_shop_hf
--odps sql 
--********************************************************************--
--创建时间:2026-01-16 14:01:36
--创建者:李杰-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

-- CREATE TABLE IF NOT EXISTS argo_2.ads_yq_store_table_min_max_df(
-- 	pos_store_id STRING COMMENT 'pos门店id',
-- 	 table_num_min STRING COMMENT '低峰桌数销量',
-- 	 table_num_max STRING COMMENT '高峰桌数销量'
-- ) 
-- PARTITIONED BY (ds STRING) 
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='门店桌数高低峰');

with yq_table_qty as (
    select busi_date,b.pos_id as pos_store_id,sum(table_num_in) as real_qty 
    from uds.ads_trd_second_brand_bus_report_di a 
    left join argo_2.src_yc_shop_hf b 
    on a.shop_id = b.third_party_shop
    where  a.ds>=TO_CHAR(DATE_SUB(TO_DATE('${today}', 'yyyymmdd'), 50),
                                'yyyymmdd')
    and brand_name = '焰请烤肉'
    AND b.ds = MAX_PT('argo_2.src_yc_shop_hf')
    GROUP BY busi_date,b.pos_id
),
yq_gdf as (
    select busi_date,pos_store_id,real_qty,week_day,date_attribute,
        row_number() over(partition by pos_store_id,week_day order by busi_date desc) as rn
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

insert overwrite table argo_2.ads_yq_store_table_min_max_df PARTITION(ds = '${today}')
select pos_store_id,
    CAST(ROUND(SUM(IF(a.date_attribute=2, a.real_qty, 0)) /
            SUM(IF(a.date_attribute=2, 1, 0)),0) AS INT) AS table_num_min
    ,CAST(ROUND(SUM(IF(a.date_attribute=1, a.real_qty, 0)) /
            SUM(IF(a.date_attribute=1, 1, 0)),0) AS INT) AS table_num_max
from yq_gdf a
where rn <=2
group by pos_store_id
;
