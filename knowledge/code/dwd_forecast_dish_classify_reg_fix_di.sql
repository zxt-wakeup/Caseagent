--@exclude_input=edw_prd.dwd_black_list_day
--odps sql 
--********************************************************************--
--创建时间:2022-08-24 13:39:24
--创建者:孙文润 
--所属主题：算法域
--功能说明：菜品分类预测基础数据表（清洗后）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
 

INSERT OVERWRITE TABLE alg_prd.dwd_forecast_dish_classify_reg_fix_di PARTITION (ds='${bizdate}')
SELECT a.store_code              --门店编码
      ,area_city_id
      ,area_level
      ,pro_id
      ,mj
      ,a.dish_type_children_code --菜品分类编码
      ,day_of_week
      ,adb_time
      ,IF(t.flag IS NULL,a.qty,y.qty) AS qty          --销量
  FROM alg_prd.ods_forecast_dish_classify_reg_di a
  
  LEFT JOIN (SELECT DISTINCT '${bizdate}' AS flag --日期/日期+门店
                    FROM alg_prd.ods_black_list_day b
                    where b.source = 'manual'
                    AND b.ds = '${bizdate}'
                      ) t
        ON a.ds = t.flag
  LEFT JOIN (SELECT a.store_code
                   ,a.dish_type_children_code
                   ,a.qty
                   ,a.ds
                   ,WEEKDAY(TO_DATE(ds,'yyyymmdd')) AS week_day   --求出当天是星期几
                   ,ROW_NUMBER() OVER(PARTITION BY a.store_code,a.dish_type_children_code,WEEKDAY(TO_DATE(ds,'yyyymmdd')) ORDER BY a.ds DESC) AS rn
               FROM alg_prd.ods_forecast_dish_classify_reg_di a
              WHERE a.ds >= '${start}'
                AND a.ds < '${bizdate}'   --bizdate - 5 用不到
                AND a.ds NOT IN (SELECT adb_time 
                                FROM edw_prd.dwd_black_list_day 
                                WHERE store_code = '*' AND category = '*' AND dish_code = '*')
            ) y
        ON a.store_code = y.store_code
       AND a.dish_type_children_code = y.dish_type_children_code
       AND y.rn = 1
       AND WEEKDAY(TO_DATE(a.ds,'yyyymmdd')) = y.week_day
WHERE a.ds = '${bizdate}'
AND EXISTS(SELECT 1
        FROM (SELECT store_code
                    --,dish_type_children_code
                    ,COUNT(1) AS sl
                FROM alg_prd.ods_forecast_dish_classify_reg_di
                WHERE ds >= '${bizdate_28}'
                AND qty > 0
                GROUP BY store_code
                        --,dish_type_children_code
                        ) bb
        WHERE bb.sl >= 14
          AND a.store_code = bb.store_code
          --AND a.dish_type_children_code = bb.dish_type_children_code
        )
  ; 



