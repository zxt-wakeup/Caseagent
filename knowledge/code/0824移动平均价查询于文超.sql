--odps sql 
--********************************************************************--
--创建时间:2023-08-24 17:55:18
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

SELECT SUBSTR(matnr,12,7) AS material_code -- 物料编码
            ,bwkey AS sap_store_id -- sap编码
            ,verpr AS price -- 价格
FROM udi.ods_caiwu_mbew_di AS a
--LEFT JOIN cmdm.dim_pub_store_basic AS st
--       ON st.ds = MAX_PT('cmdm.dim_pub_store_basic')
--      AND a.bwkey = st.sap_store_id
WHERE ds = 20230823
  AND bwkey = '4212'
  AND SUBSTR(matnr,12,7) IN ('4034570','4034031')
;

SELECT SUBSTR(matnr,12,7) AS material_code -- 物料编码
            ,bwkey AS sap_store_id -- sap编码
            ,verpr AS price -- 价格
FROM udi.ods_caiwu_mbew_di AS a
--LEFT JOIN cmdm.dim_pub_store_basic AS st
--       ON st.ds = MAX_PT('cmdm.dim_pub_store_basic')
--      AND a.bwkey = st.sap_store_id
WHERE ds = 20230829
  AND bwkey = '4712'
  AND SUBSTR(matnr,12,7) IN ('4000660')
;


SELECT *
FROM cmdm.dim_pub_store_basic AS st
WHERE st.ds = MAX_PT('cmdm.dim_pub_store_basic')
--      AND a.bwkey = st.sap_store_id
;