--odps sql 
--********************************************************************--
--创建时间:2023-01-28 16:53:00
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH tb AS (
SELECT list_code
      ,list_name
      ,list_level
      ,adb_time
      ,version
      ,ds
      ,COUNT(1) AS cnt_dish_code
      ,COUNT(distinct dish_code) AS dist_dish_code
      ,SUM(sales_qty) AS sales_qty
FROM alg_prd.ads_dish_recommend_hot_list_di
WHERE ds <= '${curdate}'
  AND ds >= '${bizdate}'
GROUP BY list_code,list_name,list_level,adb_time,version,ds
)
INSERT OVERWRITE TABLE alg_prd.ads_dish_recommend_hot_list_verify_di PARTITION (ds= '${curdate}')
SELECT tb1.list_code
      ,tb1.list_name
      ,tb1.list_level
      ,tb1.adb_time
      ,tb1.version
      ,tb1.dist_dish_code
      ,tb1.sales_qty
      ,IF(NVL(tb2.dist_dish_code,0) = 0,0,ROUND(tb1.dist_dish_code/tb2.dist_dish_code - 1,4)) AS dish_ftn
      ,IF(NVL(tb2.sales_qty,0) = 0,0,ROUND(tb1.sales_qty/tb2.sales_qty - 1,4)) AS sales_qty_ftn
      ,GETDATE()        AS etl_time 

FROM tb AS tb1
LEFT JOIN tb AS tb2
       ON tb1.list_code = tb2.list_code
      AND tb2.ds = '${bizdate}'
WHERE tb1.ds = '${curdate}'
;

