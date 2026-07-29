--odps sql 
--********************************************************************--
--创建时间:2023-06-26 13:51:46
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

SELECT mon AS "月份"
      ,store_code AS "门店编码"
      ,store_name AS "门店名称"
      ,je_1 AS "当月费用"
      ,je_2 AS "上月费用"
      ,employ_name AS "名称"
      ,employ_phone AS "手机号"
      ,job_name AS "职位"
      ,top_zp AS "超出百分比"
FROM alg_prd.dwd_jxc_meals_chain_df
WHERE ds = 20230625
;


SELECT *
FROM alg_prd.dwd_jxc_meals_chain_df
WHERE ds = 20230625