--odps sql 
--********************************************************************--
--创建时间:2023-03-08 16:12:03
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
FROM alg_prd.dwd_forecast_dish_psd_di AS a
WHERE ds = 20230227
  AND store_code = '105607'
  AND material_code IN (SELECT material_code
                FROM udi.ods_chain_scm_material_category_rel_df AS f 
                WHERE f.ds = '${yestday}'
                AND parent_category_id = '113')
;


SELECT *
FROM alg_prd.dwd_forecast_dish_psd_di AS a
WHERE ds = 20230307
  AND store_code = '105607'
  AND material_code IN ('3720313',
                        '3023679',
                        '3705835',
                        '3720321',
                        '3721879',
                        '3705864',
                        '3705853',
                        '3720314',
                        '3023678',
                        '3023745')
;







---周六数据标准差
SELECT material_code,material_name,STDDEV(sale_quantity)
FROM alg_prd.ads_chain_scm_material_change_num_di
WHERE shop_id = 'D08C6F4ED4000000B000000000140008'
AND ds in ('20230304','20230225','20230218','20230211','20230204','20230128','20230121','20230114')
AND material_code IN ('3023745',
'4026312',
'4022782',
'4020522',
'4028508',
'3001450',
'4214663',
'4031728',
'4020799',
'4027152')
GROUP BY material_code,material_name
;

---八周数据标准差 工作日
SELECT material_code,material_name,STDDEV(sale_quantity)
FROM alg_prd.ads_chain_scm_material_change_num_di
WHERE shop_id = 'D08C6F4ED4000000B000000000140008'
AND ds > 20230117
AND ds not in ('20230303','20230304','20230305','20230224','20230225','20230226'
                ,'20230217','20230218','20230219','20230210','20230211','20230212','20230203','20230204','20230205'
                ,'20230127','20230128','20230129','20230120','20230121','20230122')
AND material_code IN ('3023745',
'4026312',
'4022782',
'4020522',
'4028508',
'3001450',
'4214663',
'4031728',
'4020799',
'4027152')
GROUP BY material_code,material_name
;

---八周数据标准差 周末
SELECT material_code,material_name,STDDEV(sale_quantity),
FROM alg_prd.ads_chain_scm_material_change_num_di
WHERE shop_id = 'D08C6F4ED4000000B000000000140008'
AND ds > 20230117
AND ds in ('20230303','20230304','20230305','20230224','20230225','20230226'
                ,'20230217','20230218','20230219','20230210','20230211','20230212','20230203','20230204','20230205'
                ,'20230127','20230128','20230129','20230120','20230121','20230122')
AND material_code IN ('3023745',
'4026312',
'4022782',
'4020522',
'4028508',
'3001450',
'4214663',
'4031728',
'4020799',
'4027152')
GROUP BY material_code,material_name
;

sqrt(((x1-x)^2 +(x2-x)^2)/(n-1))
sqrt(((x1-x)^2 +(x2-x)^2)/(n-1))
--四周数据标准差 

SELECT STDDEV(8,10,12)

WITH tb AS (
    SELECT 8 AS a
    union 
    SELECT 10 AS a
    union 
    SELECT 12 AS a
)
SELECT STDDEV(a),SQRT(((8-10)^2+(10-10)^2+(12-10)^2)/(3)),2^2
FROM tb


SELECT * FROM alg_prd.ads_forecast_dish_sale_data_di
WHERE ds = 20230305


--四周标准差 
SELECT ds,material_code,material_name,sale_quantity
FROM alg_prd.ads_chain_scm_material_change_num_di
WHERE shop_id = 'D08C6F4ED4000000B000000000140008'
AND ds > 20230207
AND material_code IN ('3023745',
'4026312',
'4022782',
'4020522',
'4028508',
'3001450',
'4214663',
'4031728',
'4020799',
'4027152')
;

--四周预测数据

SELECT *
 FROM alg_prd.ads_forecast_dish_sale_data_di
WHERE store_code = '105607'
AND ds > 20230205
AND biz_date = replace(SUBSTR(DATEADD(TO_DATE(ds,'yyyymmdd'),2,'dd'),1,10),'-','')
AND material_code IN ('3023745',
'4026312',
'4022782',
'4020522',
'4028508',
'3001450',
'4214663',
'4031728',
'4020799',
'4027152')
;

WITH tb1 AS (
    --SELECT ds,material_code,material_name,sale_quantity
    SELECT *
FROM alg_prd.ads_chain_scm_material_change_num_di
WHERE shop_id = 'D08C6F4ED4000000B000000000140008'
AND ds > 20230207
AND material_code IN ('3023745',
                      '4026312',
                      '4022782',
                      '4020522',
                      '4028508',
                      '3001450',
                      '4214663',
                      '4031728',
                      '4020799',
                      '4027152')
),
tb2 AS (SELECT *
        FROM alg_prd.ads_forecast_dish_sale_data_di
        WHERE store_code = '105607'
        AND ds > 20230225
        AND biz_date = replace(SUBSTR(DATEADD(TO_DATE(ds,'yyyymmdd'),2,'dd'),1,10),'-','')
        AND material_code IN ('3023745',
        '4026312',
        '4022782',
        '4020522',
        '4028508',
        '3001450',
        '4214663',
        '4031728',
        '4020799',
        '4027152')

)


 SELECT ds,material_code,material_name,sale_quantity
FROM alg_prd.ads_chain_scm_material_change_num_di
WHERE shop_id = 'D08C6F4ED4000000B000000000140008'
AND ds >= 20230227
AND ds <= 20230305
AND material_code IN ('3023745',
                      '4026312', 
                      '4022782',
                      '4020522',
                      '4028508',
                      '3001450',
                      '4214663',
                      '4031728',
                      '4020799',
                      '4027152')
;

SELECT *
        FROM alg_prd.ads_forecast_dish_sale_data_di
        WHERE store_code = '105607'
        AND ds >= 20230225
        AND ds <= 20230303
        AND biz_date = replace(SUBSTR(DATEADD(TO_DATE(ds,'yyyymmdd'),2,'dd'),1,10),'-','')
        AND material_code IN ('3023745',
        '4026312',
        '4022782',
        '4020522',
        '4028508',
        '3001450',
        '4214663',
        '4031728',
        '4020799',
        '4027152')
;