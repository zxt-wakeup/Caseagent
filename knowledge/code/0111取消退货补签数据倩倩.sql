--取消
SELECT st.store_name AS "门店名称"
      ,a.reason AS "取消原因"
      ,a.sh_orderid AS "订单号"
      ,a.creator AS "操作人"
      ,a.create_date AS "取消时间"
FROM alg_prd.src_jxc_scm_order_cancel_list_df AS a
INNER JOIN (
        SELECT  
            code            -- 顾客编码
            ,sap_code       -- sap门店编码
            ,short_name     -- 门店简称
            ,level          -- 门店级别
        FROM  udi.ods_supc_gyl_t_base_organization_hh_df 
        WHERE  ds=${today}
        AND hh=${hour}
        ) c 
    ON a.shop_code = c.code
JOIN cmdm.cmdm.dim_pub_store_basic AS st
  ON st.ds = 20240110
 AND st.sap_store_id = c.sap_code
WHERE a.ds = 20240110
;


--退货
drop table uat.wqq_0111;
create table uat.wqq_0111 AS  
SELECT st.store_name AS "门店名称"
      ,order_code AS "订单号"
      ,apply_code AS "申请单号"
      ,return_status AS "退货状态"
      ,return_time AS "退货时间"
      ,return_sales_source  AS "退货来源"
      ,remark AS "问题描述"
FROM alg_prd.src_jxc_scm_return_order_df AS a
INNER JOIN (
        SELECT  
            code            -- 顾客编码
            ,sap_code       -- sap门店编码
            ,short_name     -- 门店简称
            ,level          -- 门店级别
        FROM  udi.ods_supc_gyl_t_base_organization_hh_df 
        WHERE  ds=${today}
        AND hh=${hour}
        ) c 
    ON a.return_owner = c.code
JOIN cmdm.cmdm.dim_pub_store_basic AS st
  ON st.ds = 20240110
 AND st.sap_store_id = c.sap_code
WHERE a.ds = 20240110
  AND REPLACE(SUBSTR(create_time,1,10),'-','') >= '20231227'
  --AND LENGTH(order_code) > 5
;
SELECT *
FROM alg_prd.src_jxc_scm_return_order_item_df
WHERE ds = 20240110
;


--补签
SELECT st.store_name AS "门店名称"
      ,a.creator AS "创建人"
      ,a.create_time AS "创建时间"
      ,a.delivery_date AS "交货日期"
      ,a.shu_hai_order_code AS "发起补签的蜀海订单号"
FROM alg_prd.src_jxc_scm_sales_order_supplement_df AS a
JOIN cmdm.dim_pub_store_basic AS st  
  ON a.shop_id = st.pos_store_id
 AND st.ds = 20240110
WHERE a.ds = 20240110
;
SELECT st.store_name AS "门店名称"
      ,quantity AS "补签数量"
FROM alg_prd.src_jxc_scm_sales_order_supplement_item_df AS a
JOIN cmdm.dim_pub_store_basic AS st  
  ON a.shop_id = st.pos_store_id
 AND st.ds = 20240110
WHERE ds = 20240110
;
