--odps sql 
--********************************************************************--
--创建时间:2023-02-17 09:49:11
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

----开发环境
SELECT * FROM alg_prd_dev.ads_material_recommend_num_di 
WHERE ds >= 20230209
AND shopname LIKE '%北京二十六%'
AND material_code = '4021653'
;

SELECT * FROM alg_prd_dev.algo_smartorder_order_task_hi
WHERE ds=20230214
  AND hh='09'
;

----生产环境
SELECT * FROM alg_prd.ads_material_recommend_num_di 
WHERE ds = 20230214
;

SELECT * FROM alg_prd.algo_smartorder_order_task_hi
WHERE ds=20230214
  AND hh='13'
;

SELECT *
FROM alg_prd.dwd_algo_material_grading_wi
WHERE ws = 20230212
AND shop_name LIKE '%西安十九%'
;


select * from ads_forecast_dish_sale_data_di where biz_date >= '20230214'




select * from alg_prd_dev.ads_material_recommend_num_di WHERE ds = 20230219;
select * from alg_prd_dev.algo_smartorder_order_task_hi WHERE ds = 20230219;


select * from alg_prd.ads_material_recommend_num_di WHERE ds = 20230218;
select * from alg_prd.algo_smartorder_order_task_hi WHERE ds = 20230218;

------ABC品预测
SELECT shopname,material_code
      ,material_name,orderdate,
       SUM(recommendnum) AS "订货数",
       SUM(GET_JSON_OBJECT(calc_log,'$.fc_inv.inventory')) AS "盘点数量"

FROM alg_prd_dev.ads_material_recommend_num_di 
WHERE ds = 20230216
AND shopname LIKE '%北京二十六%'
--AND material_code = '4021653'
AND status = '0'
AND version = '20230216143122'
GROUP BY shopname,material_name,orderdate,material_code
;

------ABC品预测 生产
SELECT shopname,material_code
      ,material_name,orderdate,
       SUM(recommendnum) AS "订货数",
       SUM(GET_JSON_OBJECT(calc_log,'$.fc_inv.inventory')) AS "盘点数量"

FROM alg_prd.ads_material_recommend_num_di 
WHERE ds = 20230216
AND shopname LIKE '%北京二十六%'
--AND material_code = '4021653'
AND status = '0'
AND version = '20230216140017'
GROUP BY shopname,material_name,orderdate,material_code
;

SELECT material_code,is_abc
FROM alg_prd.dwd_algo_material_grading_wi
WHERE ws = 20230212
  AND shop_name LIKE '%北京二十六%'
  AND parent_category_id = 'C25A97FCD00000008E0000000035700A'
;


SELECT *
FROM alg_prd.ads_material_recommend_num_di 
WHERE ds = 20230220
;

SELECT *
FROM udi.ods_chain_scm_material_change_record_df
WHERE ds = 20230221
;


SELECT 
         f.parent_category_id --物料分类
        ,a.shop_id            --POS门店ID
        ,a.shop_name          --门店名称
        ,a.material_code      --物料编码
        ,a.material_name      --物料名称
        ,a.material_unit_code --物料单位编码
        ,a.material_unit      --物料单位
        ,ROUND(SUM(NVL(a.delivery,0)),2) AS sale_quantity        
    FROM udi.ods_chain_scm_outbound_detail_df AS a
    JOIN udi.ods_chain_scm_material_category_rel_df AS f 
          ON f.ds = '${yestday}'
         AND a.material_code = f.material_code
    WHERE a.ds = TO_CHAR(DATEADD(GETDATE(),-1,'dd'),'yyyymmdd')
    AND a.outbound_type_code = 'SHOP_SALE' 
    AND a.delivery_time 
    BETWEEN CONCAT(TO_CHAR(TO_DATE('${biz_7}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00') 
    AND CONCAT(TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),1,'dd'),'yyyy-mm-dd'),' ','08:00:00')
    GROUP BY 
        f.parent_category_id
        ,a.shop_id
        ,a.shop_name
        ,a.material_code
        ,a.material_name
        ,a.material_unit_code
        ,a.material_unit
;

SELECT 
         f.parent_category_id --物料分类
        ,a.shop_id            --POS门店ID
        ,a.shop_name          --门店名称
        ,a.material_code      --物料编码
        ,a.material_name      --物料名称
        ,a.material_unit_code --物料单位编码
        ,a.material_unit      --物料单位
        ,ROUND(SUM(NVL(ABS(a.change_amount),0)),2) AS sale_quantity  --dish_num
    FROM udi.ods_chain_scm_material_change_record_df AS a
    JOIN udi.ods_chain_scm_material_category_rel_df AS f 
          ON f.ds = '${yestday}'
         AND a.material_code = f.material_code
    WHERE a.ds = TO_CHAR(DATEADD(GETDATE(),-1,'dd'),'yyyymmdd')
    AND a.change_type = 'REDUCE_SALE' 
    AND a.change_time 
    BETWEEN CONCAT(TO_CHAR(TO_DATE('${biz_7}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00') 
    AND CONCAT(TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),1,'dd'),'yyyy-mm-dd'),' ','08:00:00')
    GROUP BY 
        f.parent_category_id
        ,a.shop_id
        ,a.shop_name
        ,a.material_code
        ,a.material_name
        ,a.material_unit_code
        ,a.material_unit


SELECT  ROUND(SUM(NVL(a.delivery,0)),2) AS sale_quantity        
    FROM udi.ods_chain_scm_outbound_detail_df AS a
    JOIN udi.ods_chain_scm_material_category_rel_df AS f 
          ON f.ds = '${yestday}'
         AND a.material_code = f.material_code
    WHERE a.ds = TO_CHAR(DATEADD(GETDATE(),-1,'dd'),'yyyymmdd')
    AND a.outbound_type_code = 'SHOP_SALE' 
    AND a.delivery_time 
    BETWEEN CONCAT(TO_CHAR(TO_DATE('${biz_7}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00') 
    AND CONCAT(TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),1,'dd'),'yyyy-mm-dd'),' ','08:00:00') 
;

SELECT  ROUND(SUM(NVL(ABS(a.change_amount),0)),2) AS sale_quantity  --dish_num
    FROM udi.ods_chain_scm_material_change_record_df AS a
    JOIN udi.ods_chain_scm_material_category_rel_df AS f 
          ON f.ds = '${yestday}'
         AND a.material_code = f.material_code
    WHERE a.ds = TO_CHAR(DATEADD(GETDATE(),-1,'dd'),'yyyymmdd')
    AND a.change_type = 'REDUCE_SALE' 
    AND a.change_time 
    BETWEEN CONCAT(TO_CHAR(TO_DATE('${biz_7}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00') 
    AND CONCAT(TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),1,'dd'),'yyyy-mm-dd'),' ','08:00:00')