--@exclude_input=udi.ods_chain_scm_material_change_record_df
--@exclude_input=cmdm.dim_pub_store_basic
--@exclude_input=udi.src_chain_scm_material_category_rel_df
--@exclude_input=cmdm.dim_date_ya
--odps sql 
--********************************************************************--
--创建时间:2023-06-30 16:09:55
--创建者:李越-数据组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
set odps.sql.session.resources=forecast_material_classify_feature.py;

with whether_tb as (
select 
store_code,daytime,day_weather,day_weather_code,night_weather,night_weather_code,day_air_temperature,night_air_temperature,ds
from
alg_prd.ods_future_weather_week_di
where
ds between ${bds} and ${lds}
)
,date_tb as (
select 
date_time,is_last_day_of_month,is_weekend,is_holiday,day_of_week,
is_solar_term,is_working_day,holiday_type,other_holiday_type
from
cmdm.dim_date_ya
where
TO_CHAR(date_time,'yyyymmdd') between ${bds} and ${lds}
)
,store_tb as (
select 
store_code,pos_store_id,store_type,country_name,province_name,city_name,store_nickname,
mj_store_id,formal_open_date,area_level,store_status_code,area_city_id
from
cmdm.dim_pub_store_basic
where
ds=MAX_PT('cmdm.dim_pub_store_basic')
and store_status_code=0
and store_type='大陆'
),
sale_quantity as (
SELECT 
        shop_id
        ,a.material_code
        ,MAX(material_name) AS material_name
        ,d.parent_category_name
        ,d.parent_category_id
        ,d.category_name
        ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
        AS busi_date
        ,ABS(ROUND(SUM(NVL((change_amount* b.unit_molecule) / b.unit_denominator,0)),2)) AS sale_quantity
        ,b.material_base_unit_name,b.material_base_unit_code
        ,IF(WEEKDAY(TO_DATE(
                        IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
                        ,'yyyymmdd')) >= 4 OR c.holiday_type IN (2,3,4,5,6,7,8,9,10),'周末','工作日') AS day_type
    FROM udi.ods_chain_scm_material_change_record_df a 
    LEFT JOIN 
        (SELECT 
            material_unit_code,material_code,unit_denominator,unit_molecule,material_base_unit_code,unit_name AS material_base_unit_name 
        FROM 
            alg_prd.dwd_jxc_scm_stock_material_unit_df a 
        LEFT JOIN 
            (SELECT 
                msehi AS unit_code -- 单位编码
                ,MAX(mseht) AS unit_name -- 单位名称
            FROM udi.ods_caiwu_t006a_df 
            WHERE ds = MAX_PT('udi.ods_caiwu_t006a_df')
            AND spras = '1'
            GROUP BY msehi
            ) b 
        ON  a.material_base_unit_code = b.unit_code
        WHERE 
            ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
        ) b
        ON a.material_unit_code = b.material_unit_code
        AND a.material_code = b.material_code
    INNER JOIN 
        (SELECT date_time,holiday_type FROM cmdm.dim_date_ya) c 
         ON TO_DATE(a.ds,'yyyymmdd') = c.date_time
    JOIN
        (SELECT 
        material_code,category_name,parent_category_name,category_id,parent_category_id
        FROM 
        udi.src_chain_scm_material_category_rel_df
        WHERE ds = MAX_PT ('udi.src_chain_scm_material_category_rel_df')
        AND parent_category_name = "火锅底料") d
        ON a.material_code = d.material_code
    WHERE ds = MAX_PT ("udi.ods_chain_scm_material_change_record_df")
    AND change_type = 'REDUCE_SALE' 
    AND change_time 
    BETWEEN CONCAT(TO_CHAR(TO_DATE(${bds},'yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
    AND CONCAT(TO_CHAR(TO_DATE(${tds},'yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
    GROUP BY 
        shop_id
        ,a.material_code
        ,d.parent_category_name
        ,d.parent_category_id
        ,d.category_name
        ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
        ,b.material_base_unit_name,b.material_base_unit_code
        ,IF(WEEKDAY(TO_DATE(
            IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
            ,'yyyymmdd')) >= 4 OR c.holiday_type IN (2,3,4,5,6,7,8,9,10),'周末','工作日')
),
history_sale_quantity as (
    select TRANSFORM(a.*) using 'python forecast_material_classify_feature.py' 
    as (shop_id,material_code,material_name,parent_category_name,parent_category_id,category_name,busi_date,sale_quantity,material_base_unit_name,material_base_unit_code,day_type,lag1,lag2,lag3,lag4,lag5,lag6,lag7,lag8,lag9,lag10,lag11,lag12,lag13,lag14,sum2,sum3,sum7,sum9,sum10,sum14,trend1,trend2,trend3,trend7,period)
    from
    (
    select sale_quantity.*
    from sale_quantity
    distribute by shop_id sort by shop_id,material_code,busi_date
    ) a
)

INSERT OVERWRITE TABLE alg_prd.dwd_forecast_material_classify_features_di_v1 PARTITION (ds=${lds})
    select
    t1.store_code,
    t1.daytime,
    t1.day_weather,
    t1.day_weather_code,
    t1.night_weather,
    t1.night_weather_code,
    t1.day_air_temperature,
    t1.night_air_temperature,
    t2.area_city_id,
    case when t2.area_level = '一线城市' then 'a'
        when t2.area_level = '新一线城市' then 'b'
        when t2.area_level = '二线城市' then 'c'
        when t2.area_level = '三线城市' then 'd'
        when t2.area_level = '四线城市' then 'e'
        when t2.area_level = '五线城市' then 'f'
    else 0 end as area_level,
    t2.formal_open_date,
    t2.city_name,
    t2.province_name,
    t3.is_last_day_of_month,
    t3.is_weekend,
    t3.is_holiday,
    t3.is_solar_term,
    t3.is_working_day,
    t3.holiday_type,
    t3.other_holiday_type,
    t4.*
    ,t3.day_of_week
    from
    whether_tb as t1
    join store_tb as t2
    on t1.store_code=t2.store_code
    join date_tb as t3
    on t1.ds=to_char(t3.date_time,'yyyymmdd')
    join history_sale_quantity as t4
    on t2.pos_store_id = t4.shop_id and t1.ds = t4.busi_date
;
