--odps sql 
--********************************************************************--
--创建时间:2023-12-18 17:12:48
--创建者:孙文润 
--所属主题：(菜品预测)
--功能说明：（新品前期点击率）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH t_date AS (
    SELECT TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),1,'dd'),'yyyymmdd') AS forecast_date,'y' AS id UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),2,'dd'),'yyyymmdd') AS forecast_date,'y' AS id UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),3,'dd'),'yyyymmdd') AS forecast_date,'y' AS id UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),4,'dd'),'yyyymmdd') AS forecast_date,'y' AS id UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),5,'dd'),'yyyymmdd') AS forecast_date,'y' AS id UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),6,'dd'),'yyyymmdd') AS forecast_date,'y' AS id UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),7,'dd'),'yyyymmdd') AS forecast_date,'y' AS id UNION ALL
    SELECT TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),8,'dd'),'yyyymmdd') AS forecast_date,'y' AS id
    )
,xp AS (
    -----新品数据
    SELECT a.store_code
          ,a.dish_unicode
          ,a.dish_type_children_code
          ,a.sx_effect_time
          ,NVL(w.ratio,0.001)*0.5 AS ratio
          ,'y' AS id
    FROM alg_prd.dws_forecast_new_old_di AS a
    JOIN alg_prd.dwd_itm_dish_level_avg_wi AS w
      ON a.store_code = w.store_code
     AND a.dish_type_children_code = w.category_id
     AND w.category_id IN ('13','14','15','16','17','18','19','20','21','22','23','24'
                          ,'25','26','27','29','30','31','32','33','34','35','36','37'
                          ,'38','39','40')
     AND w.ds = '${bizdate}'
    WHERE a.ds = '${bizdate}'
    --AND a.store_code = '122338'
    AND '${today}' <= TO_CHAR(DATEADD(TO_DATE(sx_effect_time,'yyyymmdd'),8,'dd'),'yyyymmdd')
    AND sx_effect_time <= TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),8,'dd'),'yyyymmdd')
    AND NOT EXISTS(SELECT 1
                    FROM cmdm.dim_itm_dish AS b
                    WHERE b.ds <= TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'), -5,'dd'),'yyyymmdd')
                        AND b.ds >= TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'), -14,'dd'),'yyyymmdd')
                        AND b.is_sale = 'Y'
                        AND b.is_delete = 'N'
                        AND a.store_Code = b.store_code
                        AND a.dish_unicode = b.dish_unicode
                        )
          )
INSERT OVERWRITE TABLE alg_prd.dwd_forecast_dish_old_di PARTITION(ds = '${bizdate}')
SELECT t.forecast_date
      ,xp.store_code
      ,xp.dish_unicode
      ,xp.dish_type_children_code AS category_id
      ,xp.sx_effect_time
      ,xp.ratio
FROM t_date AS t
JOIN xp
  ON t.id = xp.id
;

INSERT OVERWRITE TABLE alg_prd.dwd_forecast_dish_sale_model_di PARTITION(ds = '${bizdate}' ,source = 'dish_new')
SELECT 
    ratio.store_code,
    ratio.dish_unicode,
    ratio.forecast_date,
    ratio.forecast_ratio * qty.forecast_qty as forecast_qty,
    CONCAT('菜品销量点击率预测特征:','forecast_ratio:',ratio.forecast_ratio,'table_forecast_qty:',qty.forecast_qty) as calc_log,
    ratio.version
FROM (
    SELECT 
        store_code,
        dish_unicode,
        forecast_date,
        ratio AS forecast_ratio
        ,'dish_new' AS version
    FROM alg_prd.dwd_forecast_dish_old_di
    WHERE ds = '${bizdate}'  
    --AND store_code = '100728'
    ) ratio 
-- 桌数销量数据
LEFT JOIN (SELECT store_code
                 ,SUM(forecast_qty) AS forecast_qty
                 ,ds AS forecast_date
        FROM alg_prd.ads_forecast_table_evaluation_di
        WHERE ds >= '${bizdate}' 
          AND model = 'final'
          --AND store_code = '100644'
        GROUP BY store_code,ds
    ) qty
ON ratio.store_code = qty.store_code
AND ratio.forecast_date = qty.forecast_date
;
