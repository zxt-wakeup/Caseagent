--odps sql 
--********************************************************************--
--创建时间:2022-10-18 14:03:38
--创建者:朱朋洋 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
set odps.sql.session.resources=forecast_hh_dish_classify_features_di.py;

WITH tb AS (
    select 
        a.store_code
        ,a.area_city_id
        ,CASE WHEN a.area_level = '一线城市' THEN 'a'
            WHEN a.area_level = '新一线城市' THEN 'b'
            WHEN a.area_level = '二线城市' THEN 'c'
            WHEN a.area_level = '三线城市' THEN 'd'
            WHEN a.area_level = '四线城市' THEN 'e'
            WHEN a.area_level = '五线城市' THEN 'f'
        ELSE 0 END AS area_level
        ,a.pro_id
        ,is_mj
        ,day_of_week
        ,time_slot
        ,busi_date
        ,dish_type_children_code
        ,salequantity
    from alg_prd.ods_forecast_hh_dish_classify_basedata_fix_di a
    left join cmdm.dim_pub_store_basic b
    on a.store_code = b.store_code
    and b.ds = '${bizdate}'
    where a.ds >= '${last_45_days}'
    -- and dish_type_children_code in ('0902','0901','0903','0301','0904')
    -- AND a.store_code = '107515'
    order by 
        a.store_code,
        dish_type_children_code,
        cast(time_slot as int),
        busi_date
    )

INSERT OVERWRITE TABLE alg_prd.dwd_forecast_hh_dish_classify_features_di PARTITION (ds='${bizdate}')
select 
    TRANSFORM(a.*) using 'python forecast_hh_dish_classify_features_di.py'
    as (store_code,area_city_id,area_level,pro_id,is_mj,day_of_week,time_slot,busi_date,dish_type_children_code,salequantity,lag1,lag2,lag3,lag4,lag5,lag6,lag7,lag8,lag9,lag10,lag11,lag12,lag13,lag14,sum3,sum7,sum10,sum14,trend1,trend3,trend7,period)
from (
    select tb.*
    from tb
    DISTRIBUTE BY store_code sort by store_code,dish_type_children_code,cast(time_slot as int),busi_date
    ) a;