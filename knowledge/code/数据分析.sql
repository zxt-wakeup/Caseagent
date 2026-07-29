--odps sql 
--********************************************************************--
--创建时间:2026-04-22 10:15:32
--创建者:宋振-李玉乐组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


-- 补货输入数据
-- select count(*) from argo_2.dwd_strategy_inputdata_merge_hf
-- where ds=2026071510
-- limit 10

-- select * from argo_2.dwd_strategy_inputdata_merge_hf
-- where ds=2026071510
-- limit 10


-- 智能开货推荐表
SELECT
  store_code,
  shopid,
  shopname,
  material_name,
  material_code,
  recommendnum,
  recommendunit,
  recommendunitcode,
  turnunitcode,
  turnunitname,
  sourcecode,
  unitdenominator,
  unitmolecule,
  orderdate,
  currentdate,
  version,
  calc_log,
  err_log,
  status,
  business_type,
  ds
 FROM argo_2.ads_material_recommend_num_di
 WHERE ds = '20260715'
 limit 500