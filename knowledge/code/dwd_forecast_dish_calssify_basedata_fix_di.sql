--odps sql 
--********************************************************************--
--创建时间:2022-08-15 14:40:10
--创建者:孙文润 
--所属主题：(例如：算法域)
--功能说明：菜品分类清洗表
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


INSERT OVERWRITE TABLE alg_prd.dwd_forecast_dish_calssify_basedata_fix_di PARTITION (ds='${bizdate}',cycle='1')
SELECT a.store_code              --门店编码
      ,a.dish_type_children_code --菜品分类编码
      ,IF(t.flag IS NULL,a.sale_quantity,y.sale_quantity) AS sale_quantity          --销量
  FROM alg_prd.ods_forecast_dish_classify_basedata_di a
  
  LEFT JOIN (SELECT DISTINCT '${bizdate}' AS flag --日期/日期+门店
                    FROM alg_prd.ods_black_list_day b
                    where b.source = 'manual'
                    AND b.ds = '${bizdate}'
                      ) t
        ON a.ds = t.flag

  LEFT JOIN (SELECT a.store_code
                   ,a.dish_type_children_code
                   ,a.sale_quantity
                   ,a.ds
                   ,WEEKDAY(TO_DATE(ds,'yyyymmdd')) AS week_day   --求出当天是星期几
                   ,ROW_NUMBER() OVER(PARTITION BY a.store_code,a.dish_type_children_code,WEEKDAY(TO_DATE(ds,'yyyymmdd')) ORDER BY a.ds DESC) AS rn
               FROM alg_prd.ods_forecast_dish_classify_basedata_di a
              WHERE a.ds >= '${start}'
                AND a.ds <= '${end}'   --bizdate - 5 用不到
                AND a.ds NOT IN (SELECT adb_time 
                                FROM edw_prd.dwd_black_list_day 
                                WHERE store_code = '*' AND category = '*' AND dish_code = '*')
            ) y
        ON a.store_code = y.store_code
       AND a.dish_type_children_code = y.dish_type_children_code
       AND y.rn = 1
       AND WEEKDAY(TO_DATE(a.ds,'yyyymmdd')) = y.week_day
WHERE a.ds = '${bizdate}'
  -- AND a.dish_type_children_code IN ('0902','1001','0901','1002','0904','0903','1003',
  --                                   '0301','1101','1104')
  ;

INSERT OVERWRITE TABLE alg_prd.dwd_forecast_dish_calssify_basedata_fix_di PARTITION (ds='${bizdate}',cycle='7')
SELECT a.store_code
      ,a.dish_type_children_code
      ,a.sale_quantity
FROM (SELECT store_code,dish_type_children_code
            ,REGEXP_REPLACE(CONCAT_WS(',',SORT_ARRAY(
                COLLECT_LIST(CONCAT_WS(':',ds, CAST(NVL(sale_quantity,'0') AS BIGINT ))))),'\\d{8}:','') 
                AS sale_quantity
            ,SUM(NVL(sale_quantity,'0')) AS sum_sale_quantity
        FROM alg_prd.dwd_forecast_dish_calssify_basedata_fix_di                          
       WHERE ds >= '${ds_begin}' AND ds <= '${bizdate}'        
       AND cycle = '1'  
       GROUP BY store_code,dish_type_children_code
    ) a
WHERE a.sum_sale_quantity > 0
  AND a.store_code IN (SELECT store_code 
                         FROM cmdm.dim_pub_store_basic_lite 
                        WHERE ds = '${yestdate}'
                          --AND store_type = '大陆'
                          AND country_name LIKE '%中国%'
                          
                          )
;
