--odps sql 
--********************************************************************--
--创建时间:2023-08-16 14:14:27
--创建者:孙文润 
--所属主题：(进销存)
--功能说明：（用于sap物料库存判断新品物料情况）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
WITH tb AS (
SELECT
  mandt || matnr || werks || lgort AS pj
 FROM udi.src_jxc_mard_hf
 WHERE hs = '${todayhs_1}'
)
INSERT OVERWRITE TABLE alg_prd.ads_jxc_mard_hf PARTITION (hs = '${todayhs}')
SELECT
  mandt,
  matnr,
  werks,
  lgort,
  lvorm,
  labst,
  GETDATE() firstextime,
  1 AS newproduct
 FROM udi.src_jxc_mard_hf AS a
 LEFT JOIN tb
        ON a.mandt || a.matnr || a.werks || a.lgort = tb.pj
 WHERE   hs = '${todayhs}'
   AND tb.pj IS NULL
;