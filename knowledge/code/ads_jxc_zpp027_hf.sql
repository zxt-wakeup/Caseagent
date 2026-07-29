--odps sql 
--********************************************************************--
--创建时间:2023-09-19 11:01:31
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE TABLE alg_prd.ads_jxc_zpp027_hf PARTITION (hs = '${bizdate}')
SELECT mandt
      ,CAST(CAST(matnr AS BIGINT) AS STRING) AS matnr
      ,ztext
FROM udi.src_jxc_zpp027_hf
WHERE hs = MAX_PT('udi.src_jxc_zpp027_hf')
AND matnr IS NOT NULL
;
