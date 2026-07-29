--odps sql 
--********************************************************************--
--创建时间:2026-05-11 15:06:12
--创建者:吴兴宇-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

-- 备菜预测总工时
with pre_dish_hour as (
select store_code,store_name,forecast_date,data_type,sum(sum_time) as pre_dish_hour from (
SELECT
  store_code,
  store_name,
  forecast_date,
  data_type,
  hh,
  dish_unicode,
  dish_name,
  standard_name,
  category_name,
  group_role_name,
  window_can_prepare,
  hour_sale_cnt,
  prepare_standard_seconds,
  sum_time
 FROM argo_2.ads_argo_prepare_dish_hour_df
 WHERE ds = MAX_PT('argo_2.ads_argo_prepare_dish_hour_df') 
)
GROUP BY store_code,store_name,forecast_date,data_type
)
,
tran_hour as ( 
    select store_code,store_name,forecast_date,sum(total_hours) as tran_hour from (
SELECT
  pos_store_id,
  store_code,
  store_name,
  forecast_date,
  hh,
  sum_dish_sales_hh,
  tran_num,
  serving_standard_seconds,
  total_hours
 FROM argo_2.ads_argo_tran_dish_suggest_df
 WHERE ds = MAX_PT('argo_2.ads_argo_tran_dish_suggest_df') 
    )
GROUP BY store_code,store_name,forecast_date
)
,total_time as (
select a.store_code,
        a.store_name,
        a.forecast_date,
        a.data_type,
        nvl(pre_dish_hour,0) + nvl(tran_hour,0) as total_time,
        workday_shift_minutes*60 as workday_shift_minutes,
        holiday_shift_minutes*60 as holiday_shift_minutes
from pre_dish_hour a 
left join tran_hour b 
on a.store_code = b.store_code
and a.forecast_date = b.forecast_date
left join (
    SELECT
  store_code,
  store_name,
  avg(workday_shift_minutes) as workday_shift_minutes,
  avg(holiday_shift_minutes) as holiday_shift_minutes
 FROM argo_2.src_t_dish_prepare_shift_config
 WHERE ds = MAX_PT('argo_2.src_t_dish_prepare_shift_config') 
 GROUP BY   store_code,
  store_name
) c 
on a.store_code = c.store_code
)
,people_need as (
select  store_code,
        store_name,
        forecast_date,
        data_type,
        total_time,
        workday_shift_minutes,
        holiday_shift_minutes,
        case when data_type = '节假日' then ceil(total_time/holiday_shift_minutes)
            else ceil(total_time/workday_shift_minutes)
    end as all_people_num,
    1 as join_key
from total_time 
)
,
position_priority as (
    select
        priority,
        position_code,
        position_name,
        store_code,
        store_name,
        row_number() over (
            partition by store_code
            order by cast(priority as int) asc, position_code asc
        ) as rn,
        count(1) over (
            partition by store_code
        ) as pos_cnt
    from argo_2.src_feishu_position_priority_df
    where ds = MAX_PT('argo_2.src_feishu_position_priority_df')
)

INSERT OVERWRITE TABLE argo_2.ads_argo_position_schedule_suggest_df PARTITION(ds='${today}')
select
    a.store_code,
    a.store_name,
    a.forecast_date,
    a.data_type,
    a.all_people_num,
    cast(b.priority as int) as priority,
    b.position_code,
    b.position_name,
    cast(floor(a.all_people_num / b.pos_cnt) as bigint)
    + case
        when b.rn <= a.all_people_num % b.pos_cnt then 1
        else 0
      end as position_people_num
from people_need a
join position_priority b
    on a.store_code = b.store_code
order by
    a.store_code,
    a.forecast_date,
    b.priority,
    b.position_code
;


-- CREATE TABLE IF NOT EXISTS argo_2.ads_argo_position_schedule_suggest_df(
--     store_code STRING COMMENT '门店编码',
--     store_name STRING COMMENT '门店名称',
--     forecast_date STRING COMMENT '预测日期',
--     data_type STRING COMMENT '日期类型',
--     all_people_num BIGINT COMMENT '门店总需求人数',
--     priority INT COMMENT '岗位优先级，数值越小优先级越高',
--     position_code STRING COMMENT '岗位编码',
--     position_name STRING COMMENT '岗位名称',
--     position_people_num BIGINT COMMENT '岗位建议排班人数'
-- )
-- PARTITIONED BY (ds STRING COMMENT '分区日期')
-- STORED AS aliorc
-- TBLPROPERTIES (
--     'columnar.nested.type' = 'true',
--     'comment' = '门店岗位排班建议结果表'
-- );


