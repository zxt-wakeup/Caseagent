--odps sql 
--********************************************************************--
--创建时间:2026-05-13 14:01:21
--创建者:骆云鹏-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--

-- CREATE TABLE IF NOT EXISTS ods_algo_showinfo_new_tmp_df (
--   actors      string COMMENT '明星/艺人信息',
--   city_name   string COMMENT '城市',
--   name        string COMMENT '演出名称',
--   show_time   string COMMENT '演出时间',
--   show_status string COMMENT '演出状态',
--   venue       string COMMENT '场馆'
-- )
-- PARTITIONED BY (ds STRING)
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
--          'comment'='演唱会演出信息临时表')
-- ;


set odps.sql.type.system.odps2=true;

with show_base as (
  select
    get_json_object(cast(extra as string), '$.actors') as actors,        -- 明星/艺人信息
    regexp_replace(
      trim(cast(venue_city as string)),
      '(市|地区|盟|自治州)$',
      ''
    ) as venue_city,                                                    -- 城市
    trim(cast(title as string)) as title,                               -- 演出名称
    trim(cast(show_time as string)) as show_time,                       -- 演出时间
    get_json_object(cast(extra as string), '$.status') as show_status,  -- 演出状态
    trim(cast(venue_name as string)) as venue_name,                     -- 场馆
    trim(cast(event_id as string)) as event_id,
    trim(cast(platform_id as string)) as platform_id
  from alg_prd.ods_algo_showinfo_new_df
  where ds >= '${startdate}'
    and ds <= '${bizdate}'
    and nvl(trim(cast(event_id as string)), '') <> ''
    and nvl(trim(cast(title as string)), '') <> ''
    and nvl(trim(cast(venue_name as string)), '') <> ''
    and (
      trim(cast(event_type as string)) = '演唱会'
      or instr(trim(cast(title as string)), '演唱会') > 0
    )
),

dedup_show as (
  select
    actors,
    venue_city,
    title,
    show_time,
    show_status,
    venue_name
  from (
    select
      actors,
      venue_city,
      title,
      show_time,
      show_status,
      venue_name,
      row_number() over (
        partition by
          nvl(actors, ''),
          nvl(venue_city, ''),
          nvl(title, ''),
          nvl(show_time, ''),
          nvl(show_status, ''),
          nvl(venue_name, '')
        order by platform_id asc, event_id asc
      ) as rn
    from show_base
  ) t
  where rn = 1
)

INSERT OVERWRITE TABLE argo_2_dev.ods_algo_showinfo_new_tmp_df PARTITION (ds='${bizdate}')

select
  concat(
    '艺人：',
    case
      when nvl(trim(cast(actors as string)), '') <> '' then trim(cast(actors as string))
      else nvl(trim(cast(title as string)), '')
    end
  ) as actors,                                 -- 明星/艺人信息
  venue_city,                                  -- 城市
  title,                                       -- 演出名称
  show_time,                                   -- 演出时间
  show_status,                                 -- 演出状态
  venue_name                                   -- 场馆
from dedup_show
;