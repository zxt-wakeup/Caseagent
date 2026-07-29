备忘：手动补签区分海豹/蜀海：gyl_t_hi_order 
third_order_code 有的是海豹 没有的是蜀海


SELECT st.store_name AS "门店名称"
      ,a.creator AS "创建人"
      ,a.create_time AS "创建时间"
      ,a.delivery_date AS "交货日期"
      ,a.order_code AS "订单号"
      ,IF(third_order_code IS NOT NULL,'海豹','蜀海') AS "来源"
FROM udi.ods_supc_gyl_t_hi_order_hh_df AS a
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
    ON a.customer_code = c.code
JOIN cmdm.cmdm.dim_pub_store_basic AS st
  ON st.ds = 20240114
 AND st.sap_store_id = c.sap_code
WHERE a.ds = '20240115'
  AND a.hh = '9'
  AND a.order_type = 'SUPPLEMENT'
  AND a.order_storage_type = 'FRCKH-ZGKC'
  AND REPLACE(SUBSTR(a.create_time,1,10),'-','') >= '20231227'
;
