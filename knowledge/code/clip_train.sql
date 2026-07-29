--odps sql 
--********************************************************************--
--创建时间:2026-06-08 17:39:00
--创建者:王晓阳-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

drop table if exists alg_prd_dev.tmp_clip_train_20260525;

create table alg_prd_dev.tmp_clip_train_20260525 lifecycle 7 as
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
    dataset_type
from alg_prd_dev.dwd_dish_multimodal_clip_train_valid_test_feature_df
where ds = '20260525'
  and dataset_type = 'train';