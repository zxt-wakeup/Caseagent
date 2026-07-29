--odps sql 
--********************************************************************--
--创建时间:2023-09-25 10:48:40
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


-----桌数
WITH tb AS (SELECT REPLACE(REPLACE(REPLACE(REPLACE(txzt_text,'[',''),'\'',''),']',''),' ','') AS txzt_text
              FROM alg_prd.src_forecast_table_manual_df 
             WHERE ds = '${bizdate}')
,tb1 AS (
    SELECT UUID() AS id
            ,split_part(txzt_text,',',1)   AS store_code
            ,split_part(txzt_text,',',2,2) AS store_name
            ,split_part(txzt_text,',',3,3) AS start_ds
            ,split_part(txzt_text,',',4,4) AS end_ds
            ,split_part(txzt_text,',',5,5) AS weight
            ,split_part(txzt_text,',',6,6) AS is_er
            ,'1' AS flog
        FROM tb
        WHERE split_part(txzt_text,',',6,6) = 'Y'
        )
,tb2 AS (
    SELECT store_code
          ,store_name
          ,start_ds
          ,end_ds
          ,weight
          ,is_er
          ,cur_day
          ,row_number() OVER (PARTITION BY store_code, cur_day ORDER BY weight ASC) AS rn
    FROM tb1
    JOIN (SELECT REPLACE(SUBSTR(cur_day,1,10),'-','') AS cur_day
            ,'1' AS flog
                FROM  cmdm.dim_pub_day
                where ys IN ('2024','2025','2026')) AS d
      ON tb1.start_ds <= d.cur_day
     AND tb1.end_ds >= d.cur_day
     AND tb1.flog = d.flog
)
INSERT OVERWRITE TABLE alg_prd.ods_forecast_table_manual_df PARTITION (ds = '${bizdate}')
SELECT UUID() AS id
      ,store_code
      ,store_name
      ,start_ds
      ,end_ds
      ,cur_day
      ,weight
      ,is_er
FROM tb2
WHERE rn = 1
; 
SELECT *
FROM alg_prd.ods_forecast_table_manual_df 
WHERE ds = '${bizdate}'
; 

---菜品分类
WITH tb AS (SELECT REPLACE(REPLACE(REPLACE(REPLACE(txzt_text,'[',''),'\'',''),']',''),' ','') AS txzt_text
              FROM alg_prd.src_forecast_store_manual_df 
             WHERE ds = '${bizdate}'
               AND type = 'dish_type')
,tb1 AS (
    SELECT UUID() AS id
          ,split_part(txzt_text,',',1)   AS store_code
          ,split_part(txzt_text,',',2,2) AS store_name
          ,split_part(txzt_text,',',3,3) AS start_ds
          ,split_part(txzt_text,',',4,4) AS end_ds
          ,split_part(txzt_text,',',5,5) AS weight
          ,split_part(txzt_text,',',6,6) AS is_er
          ,split_part(txzt_text,',',7,7) AS code
          ,'' AS son_code
          ,split_part(txzt_text,',',8,8) AS name
            ,'1' AS flog
        FROM tb
        WHERE split_part(txzt_text,',',6,6) = 'Y'
        )
,tb2 AS (
    SELECT store_code
          ,store_name
          ,start_ds
          ,end_ds
          ,weight
          ,is_er
          ,code
          ,son_code
          ,name
          ,cur_day
          ,row_number() OVER (PARTITION BY store_code,code, cur_day ORDER BY weight ASC) AS rn
    FROM tb1
    JOIN (SELECT REPLACE(SUBSTR(cur_day,1,10),'-','') AS cur_day
            ,'1' AS flog
                FROM  cmdm.dim_pub_day
                where ys IN ('2024','2025','2026')) AS d
      ON tb1.start_ds <= d.cur_day
     AND tb1.end_ds >= d.cur_day
     AND tb1.flog = d.flog
)
INSERT OVERWRITE TABLE alg_prd.ods_forecast_store_manual_df PARTITION (ds = '${bizdate}',type = 'dish_type')
SELECT UUID() AS id
      ,store_code
      ,store_name
      ,start_ds
      ,end_ds
      ,cur_day
      ,weight
      ,is_er
      ,code
      ,son_code
      ,name
FROM tb2
WHERE rn = 1
;
---菜品
WITH tb AS (SELECT REPLACE(REPLACE(REPLACE(REPLACE(txzt_text,'[',''),'\'',''),']',''),' ','') AS txzt_text
              FROM alg_prd.src_forecast_store_manual_df 
             WHERE ds = '${bizdate}'
               AND type = 'dish')
,tb1 AS (
    SELECT UUID() AS id
          ,split_part(txzt_text,',',1)   AS store_code
          ,split_part(txzt_text,',',2,2) AS store_name
          ,split_part(txzt_text,',',3,3) AS start_ds
          ,split_part(txzt_text,',',4,4) AS end_ds
          ,split_part(txzt_text,',',5,5) AS weight
          ,split_part(txzt_text,',',6,6) AS is_er
          ,split_part(txzt_text,',',7,7) AS code
          ,split_part(txzt_text,',',8,8) AS son_code
          ,split_part(txzt_text,',',9,9) AS name
            ,'1' AS flog
        FROM tb
        WHERE split_part(txzt_text,',',6,6) = 'Y'
        )
,tb2 AS (
    SELECT store_code
          ,store_name
          ,start_ds
          ,end_ds
          ,weight
          ,is_er
          ,code
          ,son_code
          ,name
          ,cur_day
          ,row_number() OVER (PARTITION BY store_code,code, cur_day ORDER BY weight ASC) AS rn
    FROM tb1
    JOIN (SELECT REPLACE(SUBSTR(cur_day,1,10),'-','') AS cur_day
            ,'1' AS flog
                FROM  cmdm.dim_pub_day
                where ys IN ('2024','2025','2026')) AS d
      ON tb1.start_ds <= d.cur_day
     AND tb1.end_ds >= d.cur_day
     AND tb1.flog = d.flog
)
INSERT OVERWRITE TABLE alg_prd.ods_forecast_store_manual_df PARTITION (ds = '${bizdate}',type = 'dish')
SELECT UUID() AS id
      ,store_code
      ,store_name
      ,start_ds
      ,end_ds
      ,cur_day
      ,weight
      ,is_er
      ,code
      ,son_code
      ,name
FROM tb2
WHERE rn = 1
;
---物料分类
WITH tb AS (SELECT REPLACE(REPLACE(REPLACE(REPLACE(txzt_text,'[',''),'\'',''),']',''),' ','') AS txzt_text
              FROM alg_prd.src_forecast_store_manual_df 
             WHERE ds = '${bizdate}'
               AND type = 'material_type')
,tb1 AS (
    SELECT UUID() AS id
          ,split_part(txzt_text,',',1)   AS store_code
          ,split_part(txzt_text,',',2,2) AS store_name
          ,split_part(txzt_text,',',3,3) AS start_ds
          ,split_part(txzt_text,',',4,4) AS end_ds
          ,split_part(txzt_text,',',5,5) AS weight
          ,split_part(txzt_text,',',6,6) AS is_er
          ,split_part(txzt_text,',',7,7) AS code
          ,'' AS son_code
          ,split_part(txzt_text,',',8,8) AS name
            ,'1' AS flog
        FROM tb
        WHERE split_part(txzt_text,',',6,6) = 'Y'
        )
,tb2 AS (
    SELECT store_code
          ,store_name
          ,start_ds
          ,end_ds
          ,weight
          ,is_er
          ,code
          ,son_code
          ,name
          ,cur_day
          ,row_number() OVER (PARTITION BY store_code,code, cur_day ORDER BY weight ASC) AS rn
    FROM tb1
    JOIN (SELECT REPLACE(SUBSTR(cur_day,1,10),'-','') AS cur_day
            ,'1' AS flog
                FROM  cmdm.dim_pub_day
                where ys IN ('2024','2025','2026')) AS d
      ON tb1.start_ds <= d.cur_day
     AND tb1.end_ds >= d.cur_day
     AND tb1.flog = d.flog
)
INSERT OVERWRITE TABLE alg_prd.ods_forecast_store_manual_df PARTITION (ds = '${bizdate}',type = 'material_type')
SELECT UUID() AS id
      ,store_code
      ,store_name
      ,start_ds
      ,end_ds
      ,cur_day
      ,weight
      ,is_er
      ,code
      ,son_code
      ,name
FROM tb2
WHERE rn = 1
;
---物料
WITH tb AS (SELECT REPLACE(REPLACE(REPLACE(REPLACE(txzt_text,'[',''),'\'',''),']',''),' ','') AS txzt_text
              FROM alg_prd.src_forecast_store_manual_df 
             WHERE ds = '${bizdate}'
               AND type = 'material')
,tb1 AS (
    SELECT UUID() AS id
          ,split_part(txzt_text,',',1)   AS store_code
          ,split_part(txzt_text,',',2,2) AS store_name
          ,split_part(txzt_text,',',3,3) AS start_ds
          ,split_part(txzt_text,',',4,4) AS end_ds
          ,split_part(txzt_text,',',5,5) AS weight
          ,split_part(txzt_text,',',6,6) AS is_er
          ,split_part(txzt_text,',',7,7) AS code
          ,'' AS son_code
          ,split_part(txzt_text,',',8,8) AS name
            ,'1' AS flog
        FROM tb
        WHERE split_part(txzt_text,',',6,6) = 'Y'
        )
,tb2 AS (
    SELECT store_code
          ,store_name
          ,start_ds
          ,end_ds
          ,weight
          ,is_er
          ,code
          ,son_code
          ,name
          ,cur_day
          ,row_number() OVER (PARTITION BY store_code,code, cur_day ORDER BY weight ASC) AS rn
    FROM tb1
    JOIN (SELECT REPLACE(SUBSTR(cur_day,1,10),'-','') AS cur_day
            ,'1' AS flog
                FROM  cmdm.dim_pub_day
                where ys IN ('2024','2025','2026')) AS d
      ON tb1.start_ds <= d.cur_day
     AND tb1.end_ds >= d.cur_day
     AND tb1.flog = d.flog
)
INSERT OVERWRITE TABLE alg_prd.ods_forecast_store_manual_df PARTITION (ds = '${bizdate}',type = 'material')
SELECT UUID() AS id
      ,store_code
      ,store_name
      ,start_ds
      ,end_ds
      ,cur_day
      ,weight
      ,is_er
      ,code
      ,son_code
      ,name
FROM tb2
WHERE rn = 1
;
