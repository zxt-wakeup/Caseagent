--odps sql 
--********************************************************************--
--创建时间:2026-04-27 18:59:36
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

SELECT shop_id,last14_arrived
FROM argo_2.dwd_algo_material_recommend_check_df
WHERE ds='2026042711' and
    store_name='北京六十六店' and material_code=4005824

SELECT a.shop_id,a.material_code
,'{' || WM_CONCAT(',', '"' || REPLACE(SUBSTR(a.data_time,1,10),'-','') || '":"' || a.purchase_num|| '"') 
    WITHIN GROUP (ORDER BY REPLACE(SUBSTR(a.data_time,1,10),'-','') DESC) || '}'
    AS last14_arrived
FROM alg_prd.ads_jxc_scm_shop_material_purchase_sales_df AS a
WHERE a.ds >= '20260413'
AND a.purchase_num > 0
AND REPLACE(SUBSTR(a.data_time,1,10),'-','') = TO_CHAR(DATEADD(TO_DATE(a.ds,'yyyymmdd'),1,'dd'),'yyyymmdd')
GROUP BY a.shop_id,a.material_code


SELECT a.shop_id,a.material_code,a.data_time,a.purchase_num
FROM alg_prd.ads_jxc_scm_shop_material_purchase_sales_df AS a
WHERE a.ds >= '20260413'
AND a.purchase_num > 0
AND REPLACE(SUBSTR(a.data_time,1,10),'-','') = TO_CHAR(DATEADD(TO_DATE(a.ds,'yyyymmdd'),1,'dd'),'yyyymmdd')
    and a.shop_id=''