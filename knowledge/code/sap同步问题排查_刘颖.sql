--odps sql 
--********************************************************************--
--创建时间:2023-07-27 12:06:27
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


SELECT *
FROM cmdm.dim_pub_store_basic 
WHERE ds = 20230726
  AND store_name = '哈尔滨十店'
;




SELECT matnr,werks,labst
FROM mard
where WERKS = 'TJ06'
AND MATNR LIKE '%4042102%'
;

SELECT *
FROM alg_prd.ads_ixc_scm_stock_large_market_hi
WHERE ds = 20231129
  AND shop_name = '天津六店'
  AND material_code LIKE '%4042102%'
;