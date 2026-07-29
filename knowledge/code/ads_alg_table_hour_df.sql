--odps sql 
--********************************************************************--
--创建时间:2026-03-25 17:20:42
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;




WITH tb1 AS (
    SELECT store_code,date_type,SUM(day_table_cnt) AS day_table_cnt
     FROM (
         SELECT store_code,adb_time,date_type,day_table_cnt
    FROM argo_2.dwd_alg_table_hour_df
    WHERE ds >= '${bizdate_14}'
    AND ds <= '${bizdate}'
    --AND store_name = '北京四十五店'
    GROUP BY store_code,adb_time,date_type,day_table_cnt
     )
     GROUP BY store_code,date_type
)
,tb2 AS (
    SELECT store_code,shop_id,MAX(store_name) AS store_name,open_time,date_type,SUM(table_cnt) AS table_cnt
    FROM argo_2.dwd_alg_table_hour_df
    WHERE ds >= '${bizdate_14}'
    AND ds <= '${bizdate}'
    --AND store_name = '北京四十五店'
    GROUP BY store_code,shop_id,open_time,date_type
)
insert overwrite table argo_2.ads_alg_table_hour_df PARTITION (ds = '${bizdate}')
SELECT tb2.store_code
      ,tb2.shop_id
      ,tb2.store_name
      ,tb2.open_time
      --,tb2.date_type
      --,tb2.table_cnt
      --,tb1.day_table_cnt
      --,tb2.table_cnt/tb1.day_table_cnt
      ,MAX(IF(tb2.date_type = 1,round(tb2.table_cnt/tb1.day_table_cnt*100,2),0)) AS date_type_1
      ,MAX(IF(tb2.date_type = 2,round(tb2.table_cnt/tb1.day_table_cnt*100,2),0)) AS date_type_2
      ,MAX(IF(tb2.date_type = 3,round(tb2.table_cnt/tb1.day_table_cnt*100,2),0)) AS date_type_3
      ,MAX(IF(tb2.date_type = 4,round(tb2.table_cnt/tb1.day_table_cnt*100,2),0)) AS date_type_4
FROM tb2
LEFT JOIN tb1
    ON tb1.store_code = tb2.store_code
    AND tb1.date_type = tb2.date_type
GROUP BY tb2.store_code
      ,tb2.shop_id
      ,tb2.store_name
      ,tb2.open_time
;