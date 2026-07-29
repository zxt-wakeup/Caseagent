--odps sql 
--********************************************************************--
--创建时间:2023-05-15 16:36:49
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE TABLE ods_jxc_scm_smaller_booth_dish_di_test PARTITION(ds=${bizdate})
SELECT
  id,
  shop_id,
  booth_id,
  booth_name,
  dish_code,
  dish_name,
  show_name,
  dish_unicode,
  start_time,
  end_time,
  show_flag,
  type,
  dr,
  created_by,
  created_time,
  updated_by,
  updated_time,
  dish_image_path
 FROM alg_prd.src_jxc_scm_smaller_booth_dish_di_test
WHERE   ds = ${bizdate}
;
