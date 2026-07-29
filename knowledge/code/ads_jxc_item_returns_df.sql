--odps sql 
--********************************************************************--
--创建时间:2024-04-12 15:04:10
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


--退货
INSERT OVERWRITE TABLE alg_prd.ads_jxc_item_returns_df PARTITION (ds = '${bizdate}')
SELECT a.return_time AS "退货时间"
      ,st.city_name AS "城市"
      ,st.store_code AS "门店编码"
      ,st.store_name AS "门店名称"
      ,a.creator AS "创建者"
      ,a.apply_code AS "申请单号"
      ,a.order_code AS "订单号"
      ,mx.sap_product_code AS material_code
      ,mx.product_name AS material_name
      --,a.return_status AS "退货状态"
      ,DECODE(a.return_status,'finish','完成','cancel','取消','process','进行中','reject','拒绝','fail','失败','audit','审计','init','初始化',a.return_status)  --订单状态
      ,a.remark AS "退货原因"
      ,a.return_time AS review_time
      ,a.audit_opinion AS "审核意见"
      ,DECODE(a.return_sales_source,'API','KPAD','PC','蜀海','IMPORT','蜀海',a.return_sales_source)  AS "退货来源"
      ,'${bizdate}' AS adb_time
FROM alg_prd.src_jxc_scm_return_order_df AS a
INNER JOIN (
        SELECT  
            code            -- 顾客编码
            ,sap_code       -- sap门店编码
            ,short_name     -- 门店简称
            ,level          -- 门店级别
        FROM  udi.ods_supc_gyl_t_base_organization_hh_df 
        WHERE ds = '${today}'
          AND hh = (SELECT  MAX(CAST(hh AS INT)) FROM udi.ods_supc_gyl_t_base_organization_hh_df WHERE ds = '${today}') 
        ) c 
    ON a.return_owner = c.code
JOIN cmdm.cmdm.dim_pub_store_basic AS st
  ON st.ds = MAX_PT('cmdm.cmdm.dim_pub_store_basic')
 AND st.sap_store_id = c.sap_code
JOIN alg_prd.src_jxc_scm_return_order_item_df AS mx
  ON mx.ds = '${bizdate}'
 AND mx.apply_code = a.apply_code
WHERE a.ds = '${bizdate}'
  AND REPLACE(SUBSTR(return_time,1,10),'-','') = '${bizdate}'
  --AND LENGTH(order_code) > 5
;

