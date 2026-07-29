--odps sql 
--********************************************************************--
--创建时间:2026-06-01 16:05:55
--创建者:王晓阳-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
SELECT *
FROM argo_2.src_pro_dish_image_df
where ds = 20260525
  AND dr = 'N'
  AND shop_id = 'E6840FBFA4000000F40000000014B020';

--按 dish_code 聚合成菜品维度，一道菜在多个门店出现时合并为一行，shop_id 用分号拼接。
-- 数据量太大了 查不出来
set odps.sql.type.system.odps2 = true;

select
    dish_code,
    max(dish_name) as dish_name,
    max(dish_type) as dish_type,
    max(dish_relate_id) as dish_relate_id,

    count(1) as row_cnt,
    count(distinct shop_id) as shop_cnt,
    wm_concat(distinct ';', shop_id) as shop_id_list,

    max(image_version) as image_version,

    wm_concat(distinct ';', image_path_big) as image_path_big_list,
    wm_concat(distinct ';', image_path_middle) as image_path_middle_list,
    wm_concat(distinct ';', image_path_small) as image_path_small_list,
    wm_concat(distinct ';', list_image) as list_image_list,
    wm_concat(distinct ';', detail_image) as detail_image_list,
    wm_concat(distinct ';', detail_video) as detail_video_list,

    min(gmt_create) as first_create_time,
    max(gmt_modified) as last_modified_time
from argo_2.src_pro_dish_image_df
where ds = 20260525
  and dr = 'N'
  and dish_code is not null
  and trim(dish_code) <> ''
group by dish_code;


--dish_code 作为主键维度，其他字段取代表值，image_path_middle 聚合成分号拼接的图片列表。
set odps.sql.type.system.odps2 = true;

select
    dish_code,
    max(id) as id,
    max(bus_id) as bus_id,
    max(dish_relate_id) as dish_relate_id,
    max(dish_name) as dish_name,
    max(dish_type) as dish_type,
    wm_concat(distinct ';', image_path_middle) as image_path_middle_list,
    max(dr) as dr
from argo_2.src_pro_dish_image_df
where ds = 20260525
  and dr = 'N'
  and dish_code is not null
  and trim(dish_code) <> ''
  and image_path_middle is not null
  and trim(image_path_middle) <> ''
group by dish_code;




  -- 图片表 ds=20260525 数据量
select
    ds,
    count(1) as row_cnt,
    count(distinct dish_code) as dish_code_cnt
from argo_2_dev.src_pro_dish_image_df
group by ds
order by ds desc
limit 30;


-- 分类表数据量
select
    count(1) as row_cnt,
    count(distinct dish_code) as dish_code_cnt,
    count(distinct concat(coalesce(store_code, ''), '#', coalesce(dish_code, ''))) as store_dish_cnt,
    sum(case when dish_code is null or trim(dish_code) = '' then 1 else 0 end) as empty_dish_code_cnt
from alg_prd_dev.dwd_dish_basck_classify_df;




--用 cmdm.dim_itm_dish 作为标准菜品清单，然后和图片表按 dish_code 内连接。这样测试菜、测试套餐、非售卖菜、已删除菜都会被过滤掉。
set odps.sql.type.system.odps2 = true;

with std_dish as (
    select
        dish_code,
        max(dish_name) as std_dish_name,
        max(dish_type) as std_dish_type
    from cmdm.dim_itm_dish
    where is_sale = 'Y'
      and is_delete = 'N'
      and ds = max_pt('cmdm.dim_itm_dish')
      and dish_type in (1, 2)
      and dish_code is not null
      and trim(dish_code) <> ''
    group by dish_code
),

img as (
    select
        dish_code,
        max(id) as id,
        max(bus_id) as bus_id,
        max(dish_relate_id) as dish_relate_id,
        max(dish_name) as image_dish_name,
        max(dish_type) as image_dish_type,
        wm_concat(distinct ';', image_path_middle) as image_path_middle_list,
        max(dr) as dr
    from argo_2.src_pro_dish_image_df
    where ds = 20260525
      and dr = 'N'
      and dish_code is not null
      and trim(dish_code) <> ''
      and image_path_middle is not null
      and trim(image_path_middle) <> ''
    group by dish_code
)

select
    d.dish_code,
    img.id,
    img.bus_id,
    img.dish_relate_id,

    -- 以标准菜品表为准
    d.std_dish_name as dish_name,
    d.std_dish_type as dish_type,

    img.image_path_middle_list,
    img.dr
from std_dish d
join img
  on d.dish_code = img.dish_code;




-- 用 cmdm.dim_itm_dish 作为标准菜品清单，然后和图片表按 dish_code 内连接。
-- 过滤测试菜、测试套餐、非售卖菜、已删除菜。
set odps.sql.type.system.odps2 = true;

with std_dish as (
    select
        dish_code,
        max(dish_name) as std_dish_name,
        max(dish_type) as std_dish_type
    from cmdm.dim_itm_dish
    where is_sale = 'Y'
      and is_delete = 'N'
      and ds = max_pt('cmdm.dim_itm_dish')
      and dish_type in (1, 2)
      and dish_code is not null
      and trim(dish_code) <> ''
      and dish_name is not null
      and trim(dish_name) <> ''
      and dish_name not like '%测试%'
    group by dish_code
),

img as (
    select
        dish_code,
        max(id) as id,
        max(bus_id) as bus_id,
        max(dish_relate_id) as dish_relate_id,
        max(dish_name) as image_dish_name,
        max(dish_type) as image_dish_type,
        wm_concat(distinct ';', image_path_middle) as image_path_middle_list,
        max(dr) as dr
    from argo_2.src_pro_dish_image_df
    where ds = 20260525
      and dr = 'N'
      and dish_code is not null
      and trim(dish_code) <> ''
      and dish_name is not null
      and trim(dish_name) <> ''
      and dish_name not like '%测试%'
      and lower(dish_name) not like '%test%'
      and image_path_middle is not null
      and trim(image_path_middle) <> ''
    group by dish_code
)

select
    d.dish_code,
    img.id,
    img.bus_id,
    img.dish_relate_id,

    -- 以标准菜品表为准
    d.std_dish_name as dish_name,
    d.std_dish_type as dish_type,

    img.image_path_middle_list,
    img.dr
from std_dish d
join img
  on d.dish_code = img.dish_code;


SELECT *
FROM cmdm.dim_itm_dish 
WHERE is_sale = 'Y'
  AND is_delete = 'N'
  AND ds = MAX_PT('cmdm.dim_itm_dish ')
  AND  dish_name not like '%锅%'
  limit 5000


  set odps.sql.type.system.odps2 = true;

create table if not exists alg_prd_dev.dwd_dish_multimodal_similar_raw_feature_df (
    dish_code string,
    dish_id string,
    dish_name string,
    dish_show_name string,
    dish_type string,
    dish_type_parent_code string,
    dish_type_parent_name string,
    dish_type_children_code string,
    dish_type_children_name string,
    standard_id string,
    standard_code string,
    standard_name string,
    unit_name string,
    introduction string,
    dish_price decimal(38,18),
    consumption_rate string,
    print_type string,
    category_id_list string,
    category_name_list string,
    store_code_list string,
    store_name_list string,
    store_cnt bigint,
    image_id bigint,
    image_bus_id bigint,
    dish_relate_id string,
    image_path_middle_list string,
    image_cnt bigint,
    feature_text string
)
partitioned by (ds string)
lifecycle 30;

insert overwrite table alg_prd_dev.dwd_dish_multimodal_similar_raw_feature_df partition (ds = '20260525')
with std_dish as (
    select
        dish_code,
        max(dish_id) as dish_id,
        max(dish_name) as dish_name,
        max(dish_show_name) as dish_show_name,
        max(dish_type) as dish_type,
        max(dish_type_parent_code) as dish_type_parent_code,
        max(dish_type_parent_name) as dish_type_parent_name,
        max(dish_type_children_code) as dish_type_children_code,
        max(dish_type_children_name) as dish_type_children_name,
        max(standard_id) as standard_id,
        max(standard_code) as standard_code,
        max(standard_name) as standard_name,
        max(unit_name) as unit_name,
        max(introduction) as introduction,
        max(dish_price) as dish_price,
        max(consumption_rate) as consumption_rate,
        max(print_type) as print_type
    from cmdm.dim_itm_dish
    where is_sale = 'Y'
      and is_delete = 'N'
      and ds = max_pt('cmdm.dim_itm_dish')
      and dish_type in ('1', '2')
      and dish_code is not null
      and trim(dish_code) <> ''
      and dish_name is not null
      and trim(dish_name) <> ''
      and dish_name not like '%测试%'
      and lower(dish_name) not like '%test%'
      and dish_name not like '%锅%'
    group by dish_code
),

img as (
    select
        dish_code,
        max(id) as image_id,
        max(bus_id) as image_bus_id,
        max(dish_relate_id) as dish_relate_id,
        wm_concat(distinct ';', image_path_middle) as image_path_middle_list,
        count(distinct image_path_middle) as image_cnt
    from argo_2_dev.src_pro_dish_image_df
    where ds = 20260525
      and dr = 'N'
      and dish_code is not null
      and trim(dish_code) <> ''
      and dish_name is not null
      and trim(dish_name) <> ''
      and dish_name not like '%测试%'
      and lower(dish_name) not like '%test%'
      and image_path_middle is not null
      and trim(image_path_middle) <> ''
    group by dish_code
),

cls as (
    select
        dish_code,
        wm_concat(distinct ';', category_id) as category_id_list,
        wm_concat(distinct ';', category_name) as category_name_list,
        wm_concat(distinct ';', store_code) as store_code_list,
        wm_concat(distinct ';', store_name) as store_name_list,
        count(distinct store_code) as store_cnt
    from alg_prd_dev.dwd_dish_basck_classify_df
    where dish_code is not null
      and trim(dish_code) <> ''
      and dish_name is not null
      and trim(dish_name) <> ''
      and dish_name not like '%测试%'
      and lower(dish_name) not like '%test%'
    group by dish_code
)

select
    d.dish_code,
    d.dish_id,
    d.dish_name,
    d.dish_show_name,
    d.dish_type,
    d.dish_type_parent_code,
    d.dish_type_parent_name,
    d.dish_type_children_code,
    d.dish_type_children_name,
    d.standard_id,
    d.standard_code,
    d.standard_name,
    d.unit_name,
    d.introduction,
    d.dish_price,
    d.consumption_rate,
    d.print_type,
    c.category_id_list,
    c.category_name_list,
    c.store_code_list,
    c.store_name_list,
    c.store_cnt,
    i.image_id,
    i.image_bus_id,
    i.dish_relate_id,
    i.image_path_middle_list,
    i.image_cnt,
    concat(
        '菜品名称:', coalesce(d.dish_name, ''), '；',
        '展示名称:', coalesce(d.dish_show_name, ''), '；',
        '规格:', coalesce(d.standard_name, ''), '；',
        '单位:', coalesce(d.unit_name, ''), '；',
        '菜品大类:', coalesce(d.dish_type_parent_name, ''), '；',
        '菜品小类:', coalesce(d.dish_type_children_name, ''), '；',
        '后台分类:', coalesce(c.category_name_list, ''), '；',
        '产品简介:', coalesce(d.introduction, '')
    ) as feature_text
from std_dish d
join img i
  on d.dish_code = i.dish_code
left join cls c
  on d.dish_code = c.dish_code;


  set odps.sql.type.system.odps2 = true;

-- 3. 查看数据量
select
    ds,
    count(1) as row_cnt,
    count(distinct dish_code) as dish_code_cnt
from alg_prd_dev.dwd_dish_multimodal_similar_raw_feature_df
group by ds
order by ds desc;


set odps.sql.type.system.odps2 = true;

-- 4. 查看所有字段的数据，建议先 limit，避免结果太大渲染失败
select *
from alg_prd_dev.dwd_dish_multimodal_similar_raw_feature_df
where ds = '20260525'
limit 100;
-- 1. 看目标表是否有分区
show partitions alg_prd_dev.dwd_dish_multimodal_similar_raw_feature_df;

-- 2. 看目标表所有分区数据量
select
    ds,
    count(1) as row_cnt
from alg_prd_dev.dwd_dish_multimodal_similar_raw_feature_df
group by ds
order by ds desc;


-- 3. 看图片源表到底哪个有数据
select 'argo_2' as src_project, count(1) as row_cnt
from argo_2.src_pro_dish_image_df
where ds = 20260525
  and dr = 'N'

union all

select 'argo_2_dev' as src_project, count(1) as row_cnt
from argo_2_dev.src_pro_dish_image_df
where ds = 20260525
  and dr = 'N';

  insert overwrite table alg_prd_dev.dwd_dish_multimodal_similar_raw_feature_df partition (ds = '20260525')
with std_dish as (
    select
        dish_code,
        max(dish_id) as dish_id,
        max(dish_name) as dish_name,
        max(dish_show_name) as dish_show_name,
        max(dish_type) as dish_type,
        max(dish_type_parent_code) as dish_type_parent_code,
        max(dish_type_parent_name) as dish_type_parent_name,
        max(dish_type_children_code) as dish_type_children_code,
        max(dish_type_children_name) as dish_type_children_name,
        max(standard_id) as standard_id,
        max(standard_code) as standard_code,
        max(standard_name) as standard_name,
        max(unit_name) as unit_name,
        max(introduction) as introduction,
        max(dish_price) as dish_price,
        max(consumption_rate) as consumption_rate,
        max(print_type) as print_type
    from cmdm.dim_itm_dish
    where is_sale = 'Y'
      and is_delete = 'N'
      and ds = max_pt('cmdm.dim_itm_dish')
      and dish_type in ('1', '2')
      and dish_code is not null
      and trim(dish_code) <> ''
      and dish_name is not null
      and trim(dish_name) <> ''
      and dish_name not like '%测试%'
      and lower(dish_name) not like '%test%'
      and dish_name not like '%锅%'
    group by dish_code
),

img as (
    select
        dish_code,
        max(id) as image_id,
        max(bus_id) as image_bus_id,
        max(dish_relate_id) as dish_relate_id,
        wm_concat(distinct ';', image_path_middle) as image_path_middle_list,
        count(distinct image_path_middle) as image_cnt
    from argo_2.src_pro_dish_image_df
    where ds = 20260525
      and dr = 'N'
      and dish_code is not null
      and trim(dish_code) <> ''
      and dish_name is not null
      and trim(dish_name) <> ''
      and dish_name not like '%测试%'
      and lower(dish_name) not like '%test%'
      and image_path_middle is not null
      and trim(image_path_middle) <> ''
    group by dish_code
),

cls as (
    select
        dish_code,
        wm_concat(distinct ';', category_id) as category_id_list,
        wm_concat(distinct ';', category_name) as category_name_list,
        wm_concat(distinct ';', store_code) as store_code_list,
        wm_concat(distinct ';', store_name) as store_name_list,
        count(distinct store_code) as store_cnt
    from alg_prd_dev.dwd_dish_basck_classify_df
    where dish_code is not null
      and trim(dish_code) <> ''
      and dish_name is not null
      and trim(dish_name) <> ''
      and dish_name not like '%测试%'
      and lower(dish_name) not like '%test%'
    group by dish_code
)

select
    d.dish_code,
    d.dish_id,
    d.dish_name,
    d.dish_show_name,
    d.dish_type,
    d.dish_type_parent_code,
    d.dish_type_parent_name,
    d.dish_type_children_code,
    d.dish_type_children_name,
    d.standard_id,
    d.standard_code,
    d.standard_name,
    d.unit_name,
    d.introduction,
    d.dish_price,
    d.consumption_rate,
    d.print_type,
    c.category_id_list,
    c.category_name_list,
    c.store_code_list,
    c.store_name_list,
    c.store_cnt,
    i.image_id,
    i.image_bus_id,
    i.dish_relate_id,
    i.image_path_middle_list,
    i.image_cnt,
    concat(
        '菜品名称:', coalesce(d.dish_name, ''), '；',
        '展示名称:', coalesce(d.dish_show_name, ''), '；',
        '规格:', coalesce(d.standard_name, ''), '；',
        '单位:', coalesce(d.unit_name, ''), '；',
        '菜品大类:', coalesce(d.dish_type_parent_name, ''), '；',
        '菜品小类:', coalesce(d.dish_type_children_name, ''), '；',
        '后台分类:', coalesce(c.category_name_list, ''), '；',
        '产品简介:', coalesce(d.introduction, '')
    ) as feature_text
from std_dish d
join img i
  on d.dish_code = i.dish_code
left join cls c
  on d.dish_code = c.dish_code;



  insert overwrite table alg_prd_dev.dwd_dish_multimodal_similar_raw_feature_df partition (ds = '20260525')
with std_dish as (
    select
        dish_code,
        max(dish_id) as dish_id,
        max(dish_name) as dish_name,
        max(dish_show_name) as dish_show_name,
        max(dish_type) as dish_type,
        max(dish_type_parent_code) as dish_type_parent_code,
        max(dish_type_parent_name) as dish_type_parent_name,
        max(dish_type_children_code) as dish_type_children_code,
        max(dish_type_children_name) as dish_type_children_name,
        max(standard_id) as standard_id,
        max(standard_code) as standard_code,
        max(standard_name) as standard_name,
        max(unit_name) as unit_name,
        max(introduction) as introduction,
        max(dish_price) as dish_price,
        max(consumption_rate) as consumption_rate,
        max(print_type) as print_type
    from cmdm.dim_itm_dish
    where is_sale = 'Y'
      and is_delete = 'N'
      and ds = max_pt('cmdm.dim_itm_dish')
      and dish_type in ('1', '2')
      and dish_code is not null
      and trim(dish_code) <> ''
      and dish_name is not null
      and trim(dish_name) <> ''
      and dish_name not like '%测试%'
      and lower(dish_name) not like '%test%'
      and dish_name not like '%锅%'
    group by dish_code
),

img as (
    select
        dish_code,
        max(id) as image_id,
        max(bus_id) as image_bus_id,
        max(dish_relate_id) as dish_relate_id,
        wm_concat(distinct ';', image_path_middle) as image_path_middle_list,
        count(distinct image_path_middle) as image_cnt
    from argo_2.src_pro_dish_image_df
    where ds = 20260525
      and dr = 'N'
      and dish_code is not null
      and trim(dish_code) <> ''
      and dish_name is not null
      and trim(dish_name) <> ''
      and dish_name not like '%测试%'
      and lower(dish_name) not like '%test%'
      and image_path_middle is not null
      and trim(image_path_middle) <> ''
    group by dish_code
),

cls as (
    select
        dish_code,
        wm_concat(distinct ';', category_id) as category_id_list,
        wm_concat(distinct ';', category_name) as category_name_list,
        wm_concat(distinct ';', store_code) as store_code_list,
        wm_concat(distinct ';', store_name) as store_name_list,
        count(distinct store_code) as store_cnt
    from argo_2.dwd_dish_basck_classify_df
    where ds = max_pt('argo_2.dwd_dish_basck_classify_df')
      and dish_code is not null
      and trim(dish_code) <> ''
      and dish_name is not null
      and trim(dish_name) <> ''
      and dish_name not like '%测试%'
      and lower(dish_name) not like '%test%'
    group by dish_code
)

select
    d.dish_code,
    d.dish_id,
    d.dish_name,
    d.dish_show_name,
    d.dish_type,
    d.dish_type_parent_code,
    d.dish_type_parent_name,
    d.dish_type_children_code,
    d.dish_type_children_name,
    d.standard_id,
    d.standard_code,
    d.standard_name,
    d.unit_name,
    d.introduction,
    d.dish_price,
    d.consumption_rate,
    d.print_type,
    c.category_id_list,
    c.category_name_list,
    c.store_code_list,
    c.store_name_list,
    c.store_cnt,
    i.image_id,
    i.image_bus_id,
    i.dish_relate_id,
    i.image_path_middle_list,
    i.image_cnt,
    concat(
        '菜品名称:', coalesce(d.dish_name, ''), '；',
        '展示名称:', coalesce(d.dish_show_name, ''), '；',
        '规格:', coalesce(d.standard_name, ''), '；',
        '单位:', coalesce(d.unit_name, ''), '；',
        '菜品大类:', coalesce(d.dish_type_parent_name, ''), '；',
        '菜品小类:', coalesce(d.dish_type_children_name, ''), '；',
        '后台分类:', coalesce(c.category_name_list, ''), '；',
        '产品简介:', coalesce(d.introduction, '')
    ) as feature_text
from std_dish d
join img i
  on d.dish_code = i.dish_code
left join cls c
  on d.dish_code = c.dish_code;


  set odps.sql.type.system.odps2 = true;

-- 4. 查看所有字段的数据，建议先 limit，避免结果太大渲染失败
select *
from alg_prd_dev.dwd_dish_multimodal_similar_raw_feature_df
where ds = '20260525'


set odps.sql.type.system.odps2 = true;

-- 3. 查看数据量
set odps.sql.type.system.odps2 = true;

select
    count(1) as row_cnt,
    count(distinct dish_code) as dish_code_cnt
from alg_prd_dev.dwd_dish_multimodal_similar_raw_feature_df
where ds = '20260525';


set odps.sql.type.system.odps2 = true;

select *
from alg_prd_dev.dwd_dish_multimodal_similar_raw_feature_df
where ds = '20260525';

select
    dish_code,
    dish_name,
    image_cnt,
    length(image_path_middle_list) as image_path_len,
    length(feature_text) as feature_text_len
from alg_prd_dev.dwd_dish_multimodal_similar_raw_feature_df
where ds = '20260525'
order by image_path_len desc
limit 100;

set odps.sql.type.system.odps2 = true;

select
    dish_code,
    dish_name,
    image_path_middle
from argo_2.src_pro_dish_image_df
where ds = 20260525
  and dr = 'N'
  and dish_code = '10020027'
  and dish_name is not null
  and trim(dish_name) <> ''
  and dish_name not like '%测试%'
  and lower(dish_name) not like '%test%'
  and image_path_middle is not null
  and trim(image_path_middle) <> ''
group by
    dish_code,
    dish_name,
    image_path_middle
order by image_path_middle;


set odps.sql.type.system.odps2 = true;

drop table if exists alg_prd_dev.dwd_dish_multimodal_similar_raw_feature_df;

create table if not exists alg_prd_dev.dwd_dish_multimodal_similar_raw_feature_df (
    dish_code string,
    dish_id string,
    dish_name string,
    dish_show_name string,
    dish_type string,
    dish_type_parent_code string,
    dish_type_parent_name string,
    dish_type_children_code string,
    dish_type_children_name string,
    standard_id string,
    standard_code string,
    standard_name string,
    unit_name string,
    introduction string,
    dish_price decimal(38,18),
    consumption_rate string,
    print_type string,
    category_id_list string,
    category_name_list string,
    store_code_list string,
    store_name_list string,
    store_cnt bigint,
    image_id bigint,
    image_bus_id bigint,
    dish_relate_id string,
    image_path_middle_list string,
    image_cnt bigint,
    feature_text string
)
partitioned by (ds string)
lifecycle 30;

insert overwrite table alg_prd_dev.dwd_dish_multimodal_similar_raw_feature_df partition (ds = '20260525')
with std_dish as (
    select
        dish_code,
        max(dish_id) as dish_id,
        max(dish_name) as dish_name,
        max(dish_show_name) as dish_show_name,
        max(dish_type) as dish_type,
        max(dish_type_parent_code) as dish_type_parent_code,
        max(dish_type_parent_name) as dish_type_parent_name,
        max(dish_type_children_code) as dish_type_children_code,
        max(dish_type_children_name) as dish_type_children_name,
        max(standard_id) as standard_id,
        max(standard_code) as standard_code,
        max(standard_name) as standard_name,
        max(unit_name) as unit_name,
        max(introduction) as introduction,
        max(dish_price) as dish_price,
        max(consumption_rate) as consumption_rate,
        max(print_type) as print_type
    from cmdm.dim_itm_dish
    where is_sale = 'Y'
      and is_delete = 'N'
      and ds = max_pt('cmdm.dim_itm_dish')
      and dish_type in ('1', '2')
      and dish_code is not null
      and trim(dish_code) <> ''
      and dish_name is not null
      and trim(dish_name) <> ''
      and dish_name not like '%测试%'
      and lower(dish_name) not like '%test%'
      and dish_name not like '%锅%'
    group by dish_code
),

img_detail as (
    select
        dish_code,
        image_path_middle,
        max(id) as image_id,
        max(bus_id) as image_bus_id,
        max(dish_relate_id) as dish_relate_id
    from (
        select
            dish_code,
            trim(image_path_middle) as image_path_middle,
            id,
            bus_id,
            dish_relate_id
        from argo_2.src_pro_dish_image_df
        where ds = 20260525
          and dr = 'N'
          and dish_code is not null
          and trim(dish_code) <> ''
          and dish_name is not null
          and trim(dish_name) <> ''
          and dish_name not like '%测试%'
          and lower(dish_name) not like '%test%'
          and image_path_middle is not null
          and trim(image_path_middle) <> ''
    ) t
    group by
        dish_code,
        image_path_middle
),

img as (
    select
        dish_code,
        max(image_id) as image_id,
        max(image_bus_id) as image_bus_id,
        max(dish_relate_id) as dish_relate_id,
        wm_concat(';', image_path_middle) as image_path_middle_list,
        count(1) as image_cnt
    from img_detail
    group by dish_code
),

cls as (
    select
        dish_code,
        wm_concat(distinct ';', category_id) as category_id_list,
        wm_concat(distinct ';', category_name) as category_name_list,
        wm_concat(distinct ';', store_code) as store_code_list,
        wm_concat(distinct ';', store_name) as store_name_list,
        count(distinct store_code) as store_cnt
    from alg_prd_dev.dwd_dish_basck_classify_df
    where ds = '20260525'
      and dish_code is not null
      and trim(dish_code) <> ''
      and dish_name is not null
      and trim(dish_name) <> ''
      and dish_name not like '%测试%'
      and lower(dish_name) not like '%test%'
    group by dish_code
)

select
    d.dish_code,
    d.dish_id,
    d.dish_name,
    d.dish_show_name,
    d.dish_type,
    d.dish_type_parent_code,
    d.dish_type_parent_name,
    d.dish_type_children_code,
    d.dish_type_children_name,
    d.standard_id,
    d.standard_code,
    d.standard_name,
    d.unit_name,
    d.introduction,
    d.dish_price,
    d.consumption_rate,
    d.print_type,
    c.category_id_list,
    c.category_name_list,
    c.store_code_list,
    c.store_name_list,
    c.store_cnt,
    i.image_id,
    i.image_bus_id,
    i.dish_relate_id,
    i.image_path_middle_list,
    i.image_cnt,
    concat(
        '菜品名称:', coalesce(d.dish_name, ''), '；',
        '展示名称:', coalesce(d.dish_show_name, ''), '；',
        '规格:', coalesce(d.standard_name, ''), '；',
        '单位:', coalesce(d.unit_name, ''), '；',
        '菜品大类:', coalesce(d.dish_type_parent_name, ''), '；',
        '菜品小类:', coalesce(d.dish_type_children_name, ''), '；',
        '后台分类:', coalesce(c.category_name_list, ''), '；',
        '产品简介:', coalesce(d.introduction, '')
    ) as feature_text
from std_dish d
join img i
  on d.dish_code = i.dish_code
left join cls c
  on d.dish_code = c.dish_code;

  select
    count(1) as row_cnt,
    count(distinct dish_code) as dish_code_cnt,
    sum(image_cnt) as total_image_cnt,
    max(image_cnt) as max_image_cnt
from alg_prd_dev.dwd_dish_multimodal_similar_raw_feature_df
where ds = '20260525';

set odps.sql.type.system.odps2 = true;

select *
from alg_prd_dev.dwd_dish_multimodal_similar_raw_feature_df
where ds = '20260525';


set odps.sql.type.system.odps2 = true;

drop table if exists alg_prd_dev.dwd_dish_multimodal_similar_raw_feature_df;

create table if not exists alg_prd_dev.dwd_dish_multimodal_similar_raw_feature_df (
    dish_code string,
    dish_id string,
    dish_name string,
    dish_show_name string,
    dish_type string,
    dish_type_parent_code string,
    dish_type_parent_name string,
    dish_type_children_code string,
    dish_type_children_name string,
    standard_id string,
    standard_code string,
    standard_name string,
    unit_name string,
    introduction string,
    dish_price decimal(38,18),
    consumption_rate string,
    print_type string,
    category_id_list string,
    category_name_list string,
    store_code_list string,
    store_name_list string,
    store_cnt bigint,
    image_id bigint,
    image_bus_id bigint,
    dish_relate_id string,
    image_path_middle_list string,
    image_cnt bigint,
    feature_text string
)
partitioned by (ds string)
lifecycle 30;

insert overwrite table alg_prd_dev.dwd_dish_multimodal_similar_raw_feature_df partition (ds = '20260525')
with std_dish as (
    select
        trim(dish_code) as dish_code,
        max(dish_id) as dish_id,
        max(dish_name) as dish_name,
        max(dish_show_name) as dish_show_name,
        max(dish_type) as dish_type,
        max(dish_type_parent_code) as dish_type_parent_code,
        max(dish_type_parent_name) as dish_type_parent_name,
        max(dish_type_children_code) as dish_type_children_code,
        max(dish_type_children_name) as dish_type_children_name,
        max(standard_id) as standard_id,
        max(standard_code) as standard_code,
        max(standard_name) as standard_name,
        max(unit_name) as unit_name,
        max(introduction) as introduction,
        max(dish_price) as dish_price,
        max(consumption_rate) as consumption_rate,
        max(print_type) as print_type
    from cmdm.dim_itm_dish
    where is_sale = 'Y'
      and is_delete = 'N'
      and ds = max_pt('cmdm.dim_itm_dish')
      and dish_type in ('1', '2')
      and dish_code is not null
      and trim(dish_code) <> ''
      and dish_name is not null
      and trim(dish_name) <> ''
      and dish_name not like '%测试%'
      and lower(dish_name) not like '%test%'
      and dish_name not like '%锅%'
    group by trim(dish_code)
),

img_detail as (
    select
        dish_code,
        image_path_middle,
        max(id) as image_id,
        max(bus_id) as image_bus_id,
        max(dish_relate_id) as dish_relate_id
    from (
        select
            trim(dish_code) as dish_code,
            trim(image_path_middle) as image_path_middle,
            id,
            bus_id,
            dish_relate_id
        from argo_2.src_pro_dish_image_df
        where ds = 20260525
          and dr = 'N'
          and dish_code is not null
          and trim(dish_code) <> ''
          and dish_name is not null
          and trim(dish_name) <> ''
          and dish_name not like '%测试%'
          and lower(dish_name) not like '%test%'
          and image_path_middle is not null
          and trim(image_path_middle) <> ''
    ) t
    group by
        dish_code,
        image_path_middle
),

img as (
    select
        dish_code,
        max(image_id) as image_id,
        max(image_bus_id) as image_bus_id,
        max(dish_relate_id) as dish_relate_id,
        wm_concat(';', image_path_middle) as image_path_middle_list,
        count(1) as image_cnt
    from img_detail
    group by dish_code
),

cls as (
    select
        trim(dish_code) as dish_code,
        wm_concat(distinct ';', category_id) as category_id_list,
        wm_concat(distinct ';', category_name) as category_name_list,
        wm_concat(distinct ';', store_code) as store_code_list,
        wm_concat(distinct ';', store_name) as store_name_list,
        count(distinct store_code) as store_cnt
    from argo_2.dwd_dish_basck_classify_df
    where ds = 20260525
      and dish_code is not null
      and trim(dish_code) <> ''
      and dish_name is not null
      and trim(dish_name) <> ''
      and dish_name not like '%测试%'
      and lower(dish_name) not like '%test%'
    group by trim(dish_code)
)

select
    d.dish_code,
    d.dish_id,
    d.dish_name,
    d.dish_show_name,
    d.dish_type,
    d.dish_type_parent_code,
    d.dish_type_parent_name,
    d.dish_type_children_code,
    d.dish_type_children_name,
    d.standard_id,
    d.standard_code,
    d.standard_name,
    d.unit_name,
    d.introduction,
    d.dish_price,
    d.consumption_rate,
    d.print_type,
    c.category_id_list,
    c.category_name_list,
    c.store_code_list,
    c.store_name_list,
    c.store_cnt,
    i.image_id,
    i.image_bus_id,
    i.dish_relate_id,
    i.image_path_middle_list,
    i.image_cnt,
    concat(
        '菜品名称:', coalesce(d.dish_name, ''), '；',
        '展示名称:', coalesce(d.dish_show_name, ''), '；',
        '规格:', coalesce(d.standard_name, ''), '；',
        '单位:', coalesce(d.unit_name, ''), '；',
        '菜品大类:', coalesce(d.dish_type_parent_name, ''), '；',
        '菜品小类:', coalesce(d.dish_type_children_name, ''), '；',
        '后台分类:', coalesce(c.category_name_list, ''), '；',
        '产品简介:', coalesce(d.introduction, '')
    ) as feature_text
from std_dish d
join img i
  on d.dish_code = i.dish_code
left join cls c
  on d.dish_code = c.dish_code;


select *
from alg_prd_dev.dwd_dish_multimodal_similar_raw_feature_df
where ds = '20260525'
limit 100;

set odps.sql.type.system.odps2 = true;

create table if not exists alg_prd_dev.dwd_dish_multimodal_clip_train_feature_df (
    dish_code string,
    dish_id string,
    dish_name string,
    dish_show_name string,
    dish_type string,
    dish_type_parent_code string,
    dish_type_parent_name string,
    dish_type_children_code string,
    dish_type_children_name string,
    standard_id string,
    standard_code string,
    standard_name string,
    unit_name string,
    introduction string,
    dish_price decimal(38,18),
    consumption_rate string,
    print_type string,
    category_id_list string,
    category_name_list string,
    store_code_list string,
    store_name_list string,
    store_cnt bigint,
    image_url string,
    feature_text string,
    clip_text string
)
partitioned by (ds string)
lifecycle 30;

insert overwrite table alg_prd_dev.dwd_dish_multimodal_clip_train_feature_df partition (ds = '20260525')
select
    t.dish_code,
    t.dish_id,
    t.dish_name,
    t.dish_show_name,
    t.dish_type,
    t.dish_type_parent_code,
    t.dish_type_parent_name,
    t.dish_type_children_code,
    t.dish_type_children_name,
    t.standard_id,
    t.standard_code,
    t.standard_name,
    t.unit_name,
    t.introduction,
    t.dish_price,
    t.consumption_rate,
    t.print_type,
    t.category_id_list,
    t.category_name_list,
    t.store_code_list,
    t.store_name_list,
    t.store_cnt,
    trim(img.image_url) as image_url,
    t.feature_text,

    concat(
        '菜品名称:', coalesce(t.dish_name, ''), '；',
        '展示名称:', coalesce(t.dish_show_name, ''), '；',
        '菜品类型:', coalesce(t.dish_type, ''), '；',
        '菜品大类:', coalesce(t.dish_type_parent_name, ''), '；',
        '菜品小类:', coalesce(t.dish_type_children_name, ''), '；',
        '规格:', coalesce(t.standard_name, ''), '；',
        '单位:', coalesce(t.unit_name, ''), '；',
        '后台分类:', coalesce(t.category_name_list, ''), '；',
        '菜品简介:', coalesce(t.introduction, '')
    ) as clip_text
from alg_prd_dev.dwd_dish_multimodal_similar_raw_feature_df t
lateral view explode(split(t.image_path_middle_list, ';')) img as image_url
where t.ds = '20260525'
  and t.dish_code is not null
  and trim(t.dish_code) <> ''
  and t.dish_name is not null
  and trim(t.dish_name) <> ''
  and t.image_path_middle_list is not null
  and trim(t.image_path_middle_list) <> ''
  and img.image_url is not null
  and trim(img.image_url) <> ''
  and t.feature_text is not null
  and trim(t.feature_text) <> '';




  set odps.sql.type.system.odps2 = true;

create table if not exists alg_prd_dev.dwd_dish_multimodal_clip_train_test_feature_df (
    dish_code string,
    dish_id string,
    dish_name string,
    dish_show_name string,
    dish_type string,
    dish_type_parent_code string,
    dish_type_parent_name string,
    dish_type_children_code string,
    dish_type_children_name string,
    standard_id string,
    standard_code string,
    standard_name string,
    unit_name string,
    introduction string,
    dish_price decimal(38,18),
    consumption_rate string,
    print_type string,
    category_id_list string,
    category_name_list string,
    store_code_list string,
    store_name_list string,
    store_cnt bigint,
    image_url string,
    feature_text string,
    clip_text string,
    dataset_type string
)
partitioned by (ds string)
lifecycle 30;

insert overwrite table alg_prd_dev.dwd_dish_multimodal_clip_train_test_feature_df partition (ds = '20260525')
select
    dish_code,
    dish_id,
    dish_name,
    dish_show_name,
    dish_type,
    dish_type_parent_code,
    dish_type_parent_name,
    dish_type_children_code,
    dish_type_children_name,
    standard_id,
    standard_code,
    standard_name,
    unit_name,
    introduction,
    dish_price,
    consumption_rate,
    print_type,
    category_id_list,
    category_name_list,
    store_code_list,
    store_name_list,
    store_cnt,
    image_url,
    feature_text,
    clip_text,
    case
        when pmod(abs(hash(dish_code)), 10) < 8 then 'train'
        else 'test'
    end as dataset_type
from alg_prd_dev.dwd_dish_multimodal_clip_train_feature_df
where ds = '20260525'
  and dish_code is not null
  and trim(dish_code) <> ''
  and image_url is not null
  and trim(image_url) <> ''
  and clip_text is not null
  and trim(clip_text) <> '';


  select
    dataset_type,
    count(1) as sample_cnt,
    count(distinct dish_code) as dish_cnt
from alg_prd_dev.dwd_dish_multimodal_clip_train_test_feature_df
where ds = '20260525'
group by dataset_type;

set odps.sql.type.system.odps2 = true;

-- 2. 抽查训练集样本
select
    dataset_type,
    dish_code,
    dish_name,
    dish_show_name,
    dish_type_parent_name,
    dish_type_children_name,
    category_name_list,
    image_url,
    clip_text
from alg_prd_dev.dwd_dish_multimodal_clip_train_test_feature_df
where ds = '20260525'
  and dataset_type = 'train'
limit 100;

set odps.sql.type.system.odps2 = true;

-- 6. 检查同一个 dish_code 是否同时出现在训练集和测试集
select
    dish_code,
    count(distinct dataset_type) as dataset_type_cnt,
    wm_concat(distinct ';', dataset_type) as dataset_type_list
from alg_prd_dev.dwd_dish_multimodal_clip_train_test_feature_df
where ds = '20260525'
group by dish_code
having count(distinct dataset_type) > 1;

set odps.sql.type.system.odps2 = true;

-- 4. 随机抽查训练集
select
    dataset_type,
    dish_code,
    dish_name,
    image_url,
    clip_text
from alg_prd_dev.dwd_dish_multimodal_clip_train_test_feature_df
where ds = '20260525'
  and dataset_type = 'train'
order by rand()
limit 50;



set odps.sql.type.system.odps2 = true;

drop table if exists alg_prd_dev.dwd_dish_multimodal_clip_train_valid_test_feature_df;

create table if not exists alg_prd_dev.dwd_dish_multimodal_clip_train_valid_test_feature_df (
    dish_code string,
    dish_id string,
    dish_name string,
    dish_show_name string,
    dish_type string,
    dish_type_parent_code string,
    dish_type_parent_name string,
    dish_type_children_code string,
    dish_type_children_name string,
    standard_id string,
    standard_code string,
    standard_name string,
    unit_name string,
    introduction string,
    dish_price decimal(38,18),
    consumption_rate string,
    print_type string,
    category_id_list string,
    category_name_list string,
    store_code_list string,
    store_name_list string,
    store_cnt bigint,
    image_url string,
    feature_text string,
    clip_text string,
    dataset_type string
)
partitioned by (ds string)
lifecycle 30;

insert overwrite table alg_prd_dev.dwd_dish_multimodal_clip_train_valid_test_feature_df partition (ds = '20260525')
select
    dish_code,
    dish_id,
    dish_name,
    dish_show_name,
    dish_type,
    dish_type_parent_code,
    dish_type_parent_name,
    dish_type_children_code,
    dish_type_children_name,
    standard_id,
    standard_code,
    standard_name,
    unit_name,
    introduction,
    dish_price,
    consumption_rate,
    print_type,
    category_id_list,
    category_name_list,
    store_code_list,
    store_name_list,
    store_cnt,
    image_url,
    feature_text,
    clip_text,
    case
        when split_bucket < 80 then 'train'
        when split_bucket < 90 then 'valid'
        else 'test'
    end as dataset_type
from (
    select
        *,
        pmod(abs(hash(dish_code)), 100) as split_bucket
    from alg_prd_dev.dwd_dish_multimodal_clip_train_feature_df
    where ds = '20260525'
      and dish_code is not null
      and trim(dish_code) <> ''
      and image_url is not null
      and trim(image_url) <> ''
      and clip_text is not null
      and trim(clip_text) <> ''
) t;


select
    dataset_type,
    count(1) as sample_cnt,
    count(distinct dish_code) as dish_cnt,
    count(distinct image_url) as image_cnt
from alg_prd_dev.dwd_dish_multimodal_clip_train_valid_test_feature_df
where ds = '20260525'
group by dataset_type;

select
    dish_code,
    count(distinct dataset_type) as dataset_type_cnt,
    wm_concat(distinct ';', dataset_type) as dataset_type_list
from alg_prd_dev.dwd_dish_multimodal_clip_train_valid_test_feature_df
where ds = '20260525'
group by dish_code
having count(distinct dataset_type) > 1;

set odps.sql.type.system.odps2 = true;

-- 2. 随机抽查训练集
select
    dataset_type,
    dish_code,
    dish_name,
    dish_show_name,
    dish_type_parent_name,
    dish_type_children_name,
    category_name_list,
    image_url,
    clip_text
from alg_prd_dev.dwd_dish_multimodal_clip_train_valid_test_feature_df
where ds = '20260525'
  and dataset_type = 'train'
order by rand()
limit 50;

select
    dataset_type,
    dish_code,
    dish_name,
    dish_show_name,
    dish_type_parent_name,
    dish_type_children_name,
    category_name_list,
    image_url,
    clip_text
from alg_prd_dev.dwd_dish_multimodal_clip_train_valid_test_feature_df
where ds = '20260525'
  and dataset_type = 'train';


  select
    dataset_type,
    dish_code,
    dish_name,
    dish_show_name,
    dish_type_parent_name,
    dish_type_children_name,
    category_name_list,
    image_url,
    clip_text
from alg_prd_dev.dwd_dish_multimodal_clip_train_valid_test_feature_df
where ds = '20260525'
  and dataset_type = 'valid';


  select
    image_url,
    count(1) as cnt
from alg_prd_dev.dwd_dish_multimodal_clip_train_valid_test_feature_df
where ds = '20260525'
  and (
      image_url like '%SEVEN:FORBID%'
      or image_url not like 'http%'
  )
group by image_url
order by cnt desc
limit 100;


select
    dish_code,
    dish_name,
    dish_show_name,
    dish_type_parent_name,
    dish_type_children_name,
    category_name_list,
    image_url,
    clip_text
from alg_prd_dev.dwd_dish_multimodal_clip_train_valid_test_feature_df
where ds = '20260525'
  and (
      dish_name like '%套餐%'
      or dish_name like '%赠%'
      or dish_name like '%赠送%'
      or dish_name like '%小份菜%'
      or dish_name like '%半份%'
      or dish_name like '%加量%'
      or dish_name like '%换购%'
  )
limit 200;


set odps.sql.type.system.odps2 = true;

-- 4. 随机抽查测试集
select
    dataset_type,
    dish_code,
    dish_name,
    dish_show_name,
    dish_type_parent_name,
    dish_type_children_name,
    category_name_list,
    image_url,
    clip_text
from alg_prd_dev.dwd_dish_multimodal_clip_train_valid_test_feature_df
where ds = '20260525'
  and dataset_type = 'test';