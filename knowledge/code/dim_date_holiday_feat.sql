--odps sql 
--********************************************************************--
--创建时间:2026-03-19 20:11:37
--创建者:黄泽艺-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


-- 可按需改库名/表名
DROP table  if exists alg_prd.dim_date_holiday_feat;
CREATE TABLE alg_prd.dim_date_holiday_feat AS
WITH base AS (
SELECT
-- 原始日期
to_date(substr(date_time,1,10)) AS dt,
-- 业务key: yyyyMMdd
regexp_replace(substr(date_time,1,10), '-', '') AS date_key,

-- 原始字段
cast(is_solar_term as int) AS is_solar_term,
cast(is_working_day as int) AS is_working_day,
cast(holiday_type as int) AS holiday_type,
cast(other_holiday_type as int) AS other_holiday_type,

-- 节假日定义（可按你们口径调整）
case when nvl(cast(holiday_type as int),0) > 2 then 1 else 0 end AS is_holiday,

-- 周末标记
case when dayofweek(to_date(substr(date_time,1,10))) in (1,7)
then 1 else 0 end AS is_weekend
FROM cmdm.dim_date_ya
),

holiday_grp AS (
SELECT
b.*,
-- 若当天是holiday且前一天不是holiday，则为一段新假期开始
case
when is_holiday = 1
and nvl(lag(is_holiday,1) over(order by dt),0) = 0
then 1 else 0
end as holiday_start_flag
FROM base b
),

holiday_spell AS (
SELECT
hg.*,
-- 连续累加得到每段假期ID；非holiday行该值保留但后续只在holiday行使用
sum(holiday_start_flag) over(order by dt
rows between unbounded preceding and current row) AS holiday_spell_id
FROM holiday_grp hg
),

holiday_range AS (
SELECT
holiday_spell_id,
min(dt) AS holiday_start_dt,
max(dt) AS holiday_end_dt,
count(1) AS holiday_span_days
FROM holiday_spell
WHERE is_holiday = 1
GROUP BY holiday_spell_id
),

nearest_holiday AS (
SELECT
s.*,

-- 最近上一个假期日（含当天若当天是holiday）
max(case when is_holiday = 1 then dt end)
over(order by dt rows between unbounded preceding and current row) AS prev_holiday_dt,

-- 最近下一个假期日（含当天若当天是holiday）
min(case when is_holiday = 1 then dt end)
over(order by dt rows between current row and unbounded following) AS next_holiday_dt
FROM holiday_spell s
)

SELECT
n.date_key,
n.dt,

-- 原始/基础特征
n.is_solar_term,
n.is_working_day,
n.holiday_type,
n.other_holiday_type,
n.is_holiday,
n.is_weekend,
case when n.is_working_day = 1 and n.is_weekend = 1 then 1 else 0 end AS is_makeup_workday,

-- 距离特征
-- 到下一个holiday还有几天（当天若holiday则为0）
datediff(n.next_holiday_dt, n.dt) AS days_to_holiday,
-- 距离上一个holiday过去几天（当天若holiday则为0）
datediff(n.dt, n.prev_holiday_dt) AS days_after_holiday,

-- 节前窗口
case when n.is_holiday = 0 and datediff(n.next_holiday_dt, n.dt) = 1 then 1 else 0 end AS is_holiday_lead_1,
case when n.is_holiday = 0 and datediff(n.next_holiday_dt, n.dt) between 1 and 3 then 1 else 0 end AS is_holiday_lead_3,
case when n.is_holiday = 0 and datediff(n.next_holiday_dt, n.dt) between 1 and 7 then 1 else 0 end AS is_holiday_lead_7,

-- 节后窗口
case when n.is_holiday = 0 and datediff(n.dt, n.prev_holiday_dt) = 1 then 1 else 0 end AS is_holiday_lag_1,
case when n.is_holiday = 0 and datediff(n.dt, n.prev_holiday_dt) between 1 and 3 then 1 else 0 end AS is_holiday_lag_3,
case when n.is_holiday = 0 and datediff(n.dt, n.prev_holiday_dt) between 1 and 7 then 1 else 0 end AS is_holiday_lag_7,

-- 节中位置特征（仅节假日当天有值）
case
when n.is_holiday = 1 then datediff(n.dt, r.holiday_start_dt) + 1
else null
end AS holiday_span_day_idx,
case
when n.is_holiday = 1 then r.holiday_span_days
else null
end AS holiday_span_days

FROM nearest_holiday n
LEFT JOIN holiday_range r
ON n.holiday_spell_id = r.holiday_spell_id
;


---
select * from alg_prd.dim_date_holiday_feat;