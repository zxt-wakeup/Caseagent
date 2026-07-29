--@exclude_input=alg_prd.src_haiwai_sap_marm_hi
--@exclude_input=alg_prd.src_haiwai_sap_mara_hi
--@exclude_input=alg_prd.src_haiwai_makt_hi
--odps sql 
--********************************************************************--
--创建时间:2023-07-10 14:58:02
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;



INSERT OVERWRITE TABLE alg_prd.ods_haiwai_makt_hi PARTITION (ds = '${bizdate}')
SELECT
    CASE 
        WHEN matnr NOT LIKE '0%' THEN matnr
        ELSE CAST(CAST(matnr AS INT) AS STRING)
    END AS matnr,
  spras,
  mandt,
  maktx
 FROM alg_prd.src_haiwai_makt_hi
 WHERE   ds = '${bizdate}' 
;


INSERT OVERWRITE TABLE alg_prd.ods_haiwai_sap_mara_hi PARTITION (ds = '${bizdate}')
SELECT
    CASE 
        WHEN matnr NOT LIKE '0%' THEN matnr
        ELSE CAST(CAST(matnr AS INT) AS STRING)
    END AS matnr,
  mandt,
  meins
 FROM alg_prd.src_haiwai_sap_mara_hi
 WHERE   ds = '${bizdate}' 
;


INSERT OVERWRITE TABLE alg_prd.ods_haiwai_sap_marm_hi PARTITION (ds = '${bizdate}')
SELECT
    CASE 
        WHEN matnr NOT LIKE '0%' THEN matnr
        ELSE CAST(CAST(matnr AS INT) AS STRING)
    END AS matnr,
  meinh,
  mandt
 FROM alg_prd.src_haiwai_sap_marm_hi
 WHERE   ds = '${bizdate}'
;
