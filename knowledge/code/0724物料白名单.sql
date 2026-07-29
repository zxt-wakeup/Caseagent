--odps sql 
--********************************************************************--
--创建时间:2023-07-24 17:52:33
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

drop table alg_prd.wul_0724;
CREATE TABLE IF NOT EXISTS alg_prd.wul_0724(
	store_name STRING COMMENT '门店编码',
	dl_name STRING COMMENT '物料大类名称',
	wl_code STRING COMMENT '物料编码'
) 
TBLPROPERTIES ('comment'='门店物料白名单');

Tunnel upload  C:/Users/sunwr/Desktop/111/wl_0724.csv  alg_prd.wul_0724 ;

SELECT * FROM alg_prd.wul_0724;

SELECT own_category_parent_name,own_category_parent_id,COUNT(1)
FROM uds.scm_customer_product_rel_temp
WHERE pt = 20230722
GROUP BY own_category_parent_name,own_category_parent_id
;


    SELECT st.store_name,pos_store_id AS shop_id,a.wl_code
FROM alg_prd.wul_0724 AS a  
JOIN cmdm.dim_pub_store_basic AS st 
  ON st.ds = MAX_PT('cmdm.dim_pub_store_basic')
 AND a.store_name = st.store_code
GROUP BY st.store_name,pos_store_id,a.wl_code



---正式库
SELECT count(1)
FROM uds.scm_customer_product_rel_temp
WHERE pt = 20230725
  --AND shop_id = 'F243919F64000000C20000000014B005'
  AND shop_name NOT IN ('北京一百零三店','北京二十六店','北京六十店','北京六十一店')

---测试表
SELECT shop_name,own_category_parent_id,own_category_parent_name,sap_code,sku_name
FROM uds_dev.scm_customer_product_rel_temp
WHERE pt = 20230722
  --AND shop_id = 'F243919F64000000C20000000014B005'
  AND shop_name IN ('北京一百零三店','北京二十六店','北京六十店','北京六十一店')
;
SELECT shop_name,own_category_parent_id,own_category_parent_name,sap_code,sku_name
FROM uds_dev.scm_customer_product_rel_temp
WHERE pt = 20230723
  --AND shop_id = 'F243919F64000000C20000000014B005'
  AND shop_name IN ('北京一百零三店','北京二十六店','北京六十店','北京六十一店')
;



---测试表
SELECT COUNT(1)
FROM uds_dev.scm_customer_product_rel_temp
WHERE pt = 20230722
  --AND shop_id = 'F243919F64000000C20000000014B005'
  AND shop_name NOT IN ('北京一百零三店','北京二十六店','北京六十店','北京六十一店')
;
SELECT COUNT(1)
FROM uds_dev.scm_customer_product_rel_temp
WHERE pt = 20230723
  --AND shop_id = 'F243919F64000000C20000000014B005'
  AND shop_name IN ('北京一百零三店','北京二十六店','北京六十店','北京六十一店')
;
---正式表
SELECT COUNT(1)
FROM uds.scm_customer_product_rel_temp
WHERE pt = 20230722
  --AND shop_id = 'F243919F64000000C20000000014B005'
  AND shop_name NOT IN ('北京一百零三店','北京二十六店','北京六十店','北京六十一店')
;
SELECT COUNT(1)
FROM uds.scm_customer_product_rel_temp
WHERE pt = 20230723
  --AND shop_id = 'F243919F64000000C20000000014B005'
  AND shop_name NOT IN ('北京一百零三店','北京二十六店','北京六十店','北京六十一店')
;
SELECT COUNT(1)
FROM uds.scm_customer_product_rel_temp
WHERE pt = 20230724
  --AND shop_id = 'F243919F64000000C20000000014B005'
  AND shop_name NOT IN ('北京一百零三店','北京二十六店','北京六十店','北京六十一店')
;


https://haidilao.feishu.cn/sheets/O2N9sCEZ9h1HBdtMmIqcuRIHn1d?sheet=2o6ffi


src_jxc_inventory_whitelist_df


CREATE TABLE IF NOT EXISTS alg_prd.src_jxc_inventory_whitelist_df(
	txzt_text STRING COMMENT '填写数据'
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='门店盘点白名单表');

CREATE TABLE IF NOT EXISTS alg_prd_dev.src_jxc_inventory_whitelist_df(
	txzt_text STRING COMMENT '填写数据'
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='门店盘点白名单表');

SELECT *
FROM alg_prd.src_jxc_inventory_whitelist_df
where ds = 20230724
;