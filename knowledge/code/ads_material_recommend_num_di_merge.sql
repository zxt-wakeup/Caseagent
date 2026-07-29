--odps sql 
--********************************************************************--
--创建时间:2024-11-07 15:42:39
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

 
INSERT OVERWRITE TABLE alg_prd.ads_material_recommend_num_di PARTITION (ds = 'result')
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
  --REPLACE(REPLACE(SUBSTR(GETDATE(),1,13),'-',''),' ','') || '0000' AS version,
  '${today}' || '${hh}' || '0000' AS version,
  calc_log,
  err_log,
  status,
  business_type
 FROM alg_prd.ads_material_recommend_num_di
 WHERE ds LIKE 'batch%'
 GROUP BY 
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
  --REPLACE(REPLACE(SUBSTR(GETDATE(),1,13),'-',''),' ','') || '0000' AS version,
  calc_log,
  err_log,
  status,
  business_type
 ;
