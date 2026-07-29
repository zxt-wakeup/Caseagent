--@exclude_input=argo_2.dwd_seal_stock_extract_check_df_transfer
--odps sql 
--********************************************************************--
--创建时间:2026-02-26 10:20:06
--创建者:骆云鹏-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--



-- CREATE TABLE IF NOT EXISTS ods_algo_intelligence_characteristics_df (
--     store_code STRING COMMENT '门店ID',
--     store_name STRING COMMENT '门店名称',
--     platform_id STRING COMMENT '三方渠道id',
--     platform_name STRING COMMENT '三方渠道名称',
--     title STRING COMMENT '标题',
--     event_id STRING COMMENT '三方数据id',
--     event_type STRING COMMENT '事件类型',
--     show_time STRING COMMENT '时间',
--     venue_capa STRING COMMENT '场馆容量',
--     ticket_num STRING COMMENT '运营推荐订货量',
--     extra STRING COMMENT '附加信息',
--     venue_name STRING COMMENT '场地名称',
--     venue_addr STRING COMMENT '场地地址',
--     venue_province STRING COMMENT '省',
--     venue_city STRING COMMENT '市',
--     poi_id STRING COMMENT '该POI_ID',
--     actors STRING COMMENT '艺人信息',
--     show_status STRING COMMENT '演出状态',
--     distance_km STRING COMMENT '活动地点和门店距离'
-- )
-- PARTITIONED BY (ds STRING)
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
--          'comment'='情报特征表');



set odps.sql.type.system.odps2=true;
-- set bbox_degree=0.2
-- set match_score_threshold=100

with
-- 门店信息表，先把门店坐标清洗为可计算集合，避免后续笛卡尔阶段携带脏数据。
store_clean as (
  select
    trim(cast(store_code as string)) as store_code,
    trim(cast(store_name as string)) as store_name,
    trim(cast(city_name as string)) as store_city,
    regexp_replace(
      regexp_replace(lower(trim(nvl(cast(city_name as string), ''))), '\\s+', ''),
      '(市|地区|盟|自治州)$',
      ''
    ) as store_city_norm,
    cast(latitude as double) as store_lat,
    cast(longitude as double) as store_lon
  from alg_prd.ods_weather_store_city_baseinfo_di
  where ds = MAX_PT("alg_prd.ods_weather_store_city_baseinfo_di")
	--ds = '${bizdate}'
    and nvl(trim(cast(store_code as string)), '') <> ''
    and latitude is not null
    and longitude is not null
    and cast(latitude as double) between -90 and 90
    and cast(longitude as double) between -180 and 180
),

-- poi信息表，统一 null/空字符串 口径，并提前准备完整度评分需要的字段，减少后续重复 trim/cast。
poi_source as (
  select
    trim(cast(poi_id as string)) as poi_id,
    trim(cast(name as string)) as poi_name,
    trim(cast(address as string)) as poi_address,
    trim(cast(location as string)) as location_text,
    trim(cast(ds as string)) as src_ds,
    trim(cast(type as string)) as type_text,
    trim(cast(tag as string)) as tag_text,
    trim(cast(tel as string)) as tel_text
  from alg_prd.ods_store_around_poi_mf
  where ds = MAX_PT("alg_prd.ods_store_around_poi_mf")
	--ds <= '${bizdate}'
    and nvl(trim(cast(poi_id as string)), '') <> ''
    and nvl(trim(cast(location as string)), '') <> ''
),

-- 用正则安全解析 "经度,纬度"，避免 split 对异常格式(多逗号/脏字符)产生错误坐标。
poi_parsed as (
  select
    poi_id,
    poi_name,
    poi_address,
    src_ds,
    regexp_extract(
      location_text,
      '^\\s*([-+]?\\d+(?:\\.\\d+)?)\\s*,\\s*([-+]?\\d+(?:\\.\\d+)?)\\s*$',
      1
    ) as lon_text,
    regexp_extract(
      location_text,
      '^\\s*([-+]?\\d+(?:\\.\\d+)?)\\s*,\\s*([-+]?\\d+(?:\\.\\d+)?)\\s*$',
      2
    ) as lat_text,
    (
      if(nvl(poi_name, '') <> '', 1, 0)
      + if(nvl(poi_address, '') <> '', 1, 0)
      + if(nvl(location_text, '') <> '', 1, 0)
      + if(nvl(type_text, '') <> '', 1, 0)
      + if(nvl(tag_text, '') <> '', 1, 0)
      + if(nvl(tel_text, '') <> '' and nvl(tel_text, '') <> '0', 1, 0)
    ) as completeness_score
  from poi_source
),

-- 过滤解析失败/越界坐标，并计算可稳定排序的数值日期键。
poi_clean as (
  select
    poi_id,
    poi_name,
    poi_address,
    cast(lon_text as double) as poi_lon,
    cast(lat_text as double) as poi_lat,
    src_ds,
    cast(regexp_replace(nvl(src_ds, ''), '[^0-9]', '') as bigint) as src_ds_num,
    completeness_score
  from poi_parsed
  where nvl(lon_text, '') <> ''
    and nvl(lat_text, '') <> ''
    and cast(lon_text as double) between -180 and 180
    and cast(lat_text as double) between -90 and 90
),

-- 先按 poi_id 去重，缩小后续 latest 匹配输入规模。
poi_best as (
  select
    poi_id,
    poi_name,
    poi_address,
    poi_lon,
    poi_lat,
    src_ds,
    nvl(src_ds_num, 0) as src_ds_num
  from (
    select
      poi_id,
      poi_name,
      poi_address,
      poi_lon,
      poi_lat,
      src_ds,
      src_ds_num,
      row_number() over (
        partition by poi_id
        order by nvl(src_ds_num, 0) desc, completeness_score desc, poi_id asc
      ) as rn
    from poi_clean
  ) t
  where rn = 1
),

-- latest爬虫表 仅保留必要字段并统一标准化表达式，避免在 join/打分中重复计算。
latest_clean as (
  select
    trim(cast(platform_id as string)) as platform_id,
    trim(cast(platform_name as string)) as platform_name,
    trim(cast(event_id as string)) as event_id,
    trim(cast(title as string)) as title,
    trim(cast(event_type as string)) as event_type,
    trim(cast(show_time as string)) as show_time,
    cast(venue_capa as bigint) as venue_capa,
    cast(ticket_num as bigint) as ticket_num,
    cast(extra as string) as extra,
    get_json_object(cast(extra as string), '$.actors') as actors,
    get_json_object(cast(extra as string), '$.status') as show_status,
    trim(cast(venue_name as string)) as venue_name,
    trim(cast(venue_addr as string)) as venue_addr,
    trim(cast(venue_province as string)) as venue_province,
    trim(cast(venue_city as string)) as venue_city,
    regexp_replace(
      regexp_replace(lower(trim(nvl(cast(venue_city as string), ''))), '\\s+', ''),
      '(市|地区|盟|自治州)$',
      ''
    ) as venue_city_norm,
    regexp_replace(lower(trim(nvl(cast(venue_name as string), ''))), '\\s+', '') as venue_name_norm,
    regexp_replace(lower(trim(nvl(cast(venue_addr as string), ''))), '\\s+', '') as venue_addr_norm
  from alg_prd.ods_algo_showinfo_new_df 
  where ds >= '${startdate}'
    and ds <= '${bizdate}'
    and nvl(trim(cast(event_id as string)), '') <> ''
    and nvl(trim(cast(venue_name as string)), '') <> ''
),

-- POI 侧标准化只做一次，主匹配仍使用“场馆名精确匹配”保证保守语义。
poi_match_base as (
  select
    poi_id,
    poi_name,
    poi_address,
    poi_lon,
    poi_lat,
    src_ds,
    src_ds_num,
    regexp_replace(lower(trim(nvl(poi_name, ''))), '\\s+', '') as poi_name_norm,
    regexp_replace(lower(trim(nvl(poi_address, ''))), '\\s+', '') as poi_addr_norm
  from poi_best
),

-- 场馆名完全一致的poi才会进入候选集，减少数据量。
venue_name_exact_candidates as (
  select
    l.platform_id,
    l.platform_name,
    l.event_id,
    l.title,
    l.event_type,
    l.show_time,
    l.venue_capa,
    l.ticket_num,
    l.extra,
    l.actors,
    l.show_status,
    l.venue_name,
    l.venue_addr,
    l.venue_province,
    l.venue_city,
    l.venue_city_norm,
    l.venue_name_norm,
    l.venue_addr_norm,
    p.poi_id,
    p.poi_name,
    p.poi_address,
    p.poi_lon,
    p.poi_lat,
    p.src_ds,
    p.src_ds_num,
    p.poi_addr_norm
  from latest_clean l
  join poi_match_base p
    on l.venue_name_norm = p.poi_name_norm
),

-- 地址评分为互斥逻辑，地址匹配分，地址完全相等+20分，地址部分相等+10分，否则0分。
scored_candidates as (
  select
    platform_id,
    platform_name,
    event_id,
    title,
    event_type,
    show_time,
    venue_capa,
    ticket_num,
    extra,
    actors,
    show_status,
    venue_name,
    venue_addr,
    venue_province,
    venue_city,
    venue_city_norm,
    poi_id,
    poi_name,
    poi_address,
    poi_lon,
    poi_lat,
    src_ds,
    src_ds_num,
    (
      100
      + case
          when nvl(venue_addr_norm, '') <> ''
           and nvl(poi_addr_norm, '') <> ''
           and venue_addr_norm = poi_addr_norm
            then 20
          when nvl(venue_addr_norm, '') <> ''
           and nvl(poi_addr_norm, '') <> ''
           and (
             instr(venue_addr_norm, poi_addr_norm) > 0
             or instr(poi_addr_norm, venue_addr_norm) > 0
           )
            then 10
          else 0
        end
    ) as match_score  --地址匹配分
  from venue_name_exact_candidates
),

-- 每个 (platform_id,event_id) 保留唯一最佳 POI，排序键明确避免不稳定结果。
latest_best_poi as (
  select
    platform_id,
    platform_name,
    event_id,
    title,
    event_type,
    show_time,
    venue_capa,
    ticket_num,
    extra,
    actors,
    show_status,
    venue_name,
    venue_addr,
    venue_province,
    venue_city,
    venue_city_norm,
    poi_id,
    poi_name,
    poi_address,
    poi_lon,
    poi_lat,
    match_score
  from (
    select
      platform_id,
      platform_name,
      event_id,
      title,
      event_type,
      show_time,
      venue_capa,
      ticket_num,
      extra,
      actors,
      show_status,
      venue_name,
      venue_addr,
      venue_province,
      venue_city,
      venue_city_norm,
      poi_id,
      poi_name,
      poi_address,
      poi_lon,
      poi_lat,
      match_score,
      row_number() over (
        partition by platform_id, event_id
        order by match_score desc, nvl(src_ds_num, 0) desc, poi_id asc
      ) as rn
    from scored_candidates
  ) t
  where rn = 1
    and match_score >= ${match_score_threshold}
),

-- 通过城市名先做等值关联，降低候选规模；再叠加 bbox 做空间粗过滤。
store_event_candidates as (
  select
    s.store_code,
    s.store_name,
    s.store_lat,
    s.store_lon,
    e.platform_id,
    e.platform_name,
    e.event_id,
    e.title,
    e.event_type,
    e.show_time,
    e.venue_capa,
    e.ticket_num,
    e.extra,
    e.actors,
    e.show_status,
    e.venue_name,
    e.venue_addr,
    e.venue_province,
    e.venue_city,
    e.poi_id,
    e.poi_name,
    e.poi_address,
    e.poi_lon,
    e.poi_lat,
    e.match_score
  from store_clean s
  join latest_best_poi e
    on s.store_city_norm = e.venue_city_norm
   and nvl(s.store_city_norm, '') <> ''
   and nvl(e.venue_city_norm, '') <> ''
  where abs(s.store_lat - e.poi_lat) <= ${bbox_degree}
	and abs(s.store_lon - e.poi_lon) <= ${bbox_degree}
),

-- Haversine 仅计算一次，后续直接过滤，避免重复表达式开销。
distance_computed as (
  select
    store_code,
    store_name,
    platform_id,
    platform_name,
    event_id,
    title,
    event_type,
    show_time,
    venue_capa,
    ticket_num,
    extra,
    actors,
    show_status,
    venue_name,
    venue_addr,
    venue_province,
    venue_city,
    poi_id,
    poi_name,
    poi_address,
    poi_lon,
    poi_lat,
    match_score,
    (
      2 * 6371 * asin(
        sqrt(
          pow(sin((radians(poi_lat) - radians(store_lat)) / 2), 2)
          + cos(radians(store_lat)) * cos(radians(poi_lat))
          * pow(sin((radians(poi_lon) - radians(store_lon)) / 2), 2)
        )
      )
    ) as distance_km
  from store_event_candidates
)

INSERT OVERWRITE TABLE alg_prd.ods_algo_intelligence_characteristics_df PARTITION (ds='${bizdate}')
select
  store_code,
  store_name,
  platform_id,
  platform_name,
  title,
  event_id,
  event_type,
  show_time,
  venue_capa,
  ticket_num,
  extra,
  venue_name,
  venue_addr,
  venue_province,
  venue_city,
  poi_id,
  --match_score,
  actors,
  show_status,
  round(distance_km, 4) as distance_km
from distance_computed
where distance_km <= 10
;