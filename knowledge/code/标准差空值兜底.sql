--odps sql 
--********************************************************************--
--创建时间:2023-02-06 18:40:44
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

SELECT *
FROM udi.ods_chain_scm_material_category_rel_df
WHERE ds = 20230204
;

--物料预测值
SELECT biz_date,COUNT(1)
FROM alg_prd.ads_forecast_dish_sale_data_di AS fore
JOIN (SELECT material_code,
        FROM udi.ods_chain_scm_material_category_rel_df)
WHERE ds = 20230205
GROUP BY biz_date
;
--物料标准差
SELECT biz_date,COUNT(1),COUNT(DISTINCT store_code || material_code)
FROM alg_prd.dwd_forecast_dish_psd_di
WHERE ds = 20230205
GROUP BY biz_date
;

--1.找出预测值中存在但标准差不存在的门店物料
SELECT biz_date,COUNT(1),COUNT(DISTINCT store_code || material_code)
FROM alg_prd.ads_forecast_dish_sale_data_di AS fore
WHERE ds = 20230205
AND NOT EXISTS(SELECT 1
                 FROM alg_prd.dwd_forecast_dish_psd_di AS psd
                WHERE fore.store_code = psd.store_code
                  AND psd.ds = 20230205
                  AND fore.material_code = psd.material_code
                  AND fore.biz_date = psd.biz_date)
GROUP BY biz_date
;

--2.找出标准差存在的同大类物料下预测值最接近的
WITH f_n AS
(SELECT fore.biz_date
      ,fore.store_code
      ,fore.material_code
      ,fore.forecast_qty
      ,bom.parent_category_id
FROM alg_prd.ads_forecast_dish_sale_data_di AS fore
JOIN (SELECT parent_category_id
            ,material_code
        FROM udi.ods_chain_scm_material_category_rel_df
        WHERE ds = 20230204) AS bom
  ON fore.material_code = bom.material_code
WHERE fore.ds = 20230205
AND NOT EXISTS(SELECT 1
                 FROM alg_prd.dwd_forecast_dish_psd_di AS psd
                WHERE fore.store_code = psd.store_code
                  AND psd.ds = 20230205
                  AND fore.material_code = psd.material_code
                  AND fore.biz_date = psd.biz_date)
)
,f_y AS 
(SELECT fore.biz_date
      ,fore.store_code
      ,fore.material_code
      ,fore.forecast_qty
      ,psd.sale_standard
      ,bom.parent_category_id
FROM alg_prd.ads_forecast_dish_sale_data_di AS fore
JOIN (SELECT biz_date
            ,store_code
            ,material_code
            ,sale_standard
        FROM alg_prd.dwd_forecast_dish_psd_di 
       WHERE ds = 20230205) AS psd
  ON fore.store_code = psd.store_code
 AND fore.material_code = psd.material_code
 AND fore.biz_date = psd.biz_date
JOIN (SELECT parent_category_id
            ,material_code
        FROM udi.ods_chain_scm_material_category_rel_df
        WHERE ds = 20230204) AS bom
  ON fore.material_code = bom.material_code
WHERE fore.ds = 20230205
)
SELECT *
FROM (SELECT f_n.biz_date
       ,f_n.store_code
       ,f_n.material_code
       ,f_n.forecast_qty AS A1
       ,f_y.forecast_qty AS A2
       ,f_y.sale_standard
       ,ABS(f_n.forecast_qty - f_y.forecast_qty) ABS_C
       ,row_number() OVER (PARTITION BY f_n.biz_date,f_n.store_code,f_n.material_code ORDER BY ABS(f_n.forecast_qty - f_y.forecast_qty) ASC) AS rn
   FROM f_n
   JOIN f_y
     ON f_n.biz_date = f_y.biz_date
    AND f_n.store_code = f_y.store_code
    AND f_n.parent_category_id = f_y.parent_category_id
) AS f_on
;


--店品维度
--1.大类下标准差为0的情况
--2.大类下标准差为0按照预测加权后的占比 标准差为0默认为1

--3.系统修改为标准差为0的情况下出数，但是需要报警，标志为3

SELECT bom.parent_category_id,count(1)
      ,round(sum(case when NVL(fore.sale_standard,0) = 0 then 1 else 0 end)/count(1)*100) AS zb
      ,SUM(IF(NVL(fore.sale_standard,0)=0,1,0)*qty.forecast_qty)/SUM(IF(NVL(fore.sale_standard,0)=0,1,fore.sale_standard)*qty.forecast_qty)
FROM alg_prd.dwd_forecast_dish_psd_di AS fore
JOIN (SELECT parent_category_id
            ,material_code
        FROM udi.ods_chain_scm_material_category_rel_df
        WHERE ds = 20230204) AS bom
  ON fore.material_code = bom.material_code
JOIN (SELECT biz_date,forecast_qty,material_code,store_code
        FROM alg_prd.ads_forecast_dish_sale_data_di AS fore
        WHERE ds = 20230205
          AND biz_date = '20230206') AS qty
  ON qty.material_code = fore.material_code
  AND qty.store_code = fore.store_code
WHERE ds = 20230205
AND fore.biz_date = '20230206'
group by fore.biz_date,bom.parent_category_id
;