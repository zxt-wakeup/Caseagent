
--1.重跑 udi任务 src_caiwu_ztinv_item_mf
--2.手动执行推送生产任务
INSERT OVERWRITE TABLE udi.src_caiwu_ztinv_item_mf PARTITION (ms = '202503')
SELECT
  mandt,
  id,
  line,
  status,
  bmid,
  bukrs,
  werks,
  matnr,
  matxt,
  meins,
  menge,
  menge_pd,
  msehi1,
  pici,
  users,
  zdate,
  ztime,
  pdate,
  mat_doc,
  zxtly
 FROM udi_dev.src_caiwu_ztinv_item_mf
 WHERE ms = '202503' 
 ;