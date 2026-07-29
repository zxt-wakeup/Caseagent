--@exclude_input=argo_2.src_forecast_store_manual_df
--odps sql 
--********************************************************************--
--创建时间:2025-11-14 17:56:56
--创建者:李杰-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

-- CREATE TABLE IF NOT EXISTS argo_2.dwd_forecast_table_manual_df(
-- 	id STRING,
-- 	 store_code STRING COMMENT '门店编码',
-- 	 store_name STRING COMMENT '门店名称',
-- 	 start_ds STRING COMMENT '开始时间',
-- 	 end_ds STRING COMMENT '结束时间',
-- 	 cur_day STRING COMMENT '当前日期',
-- 	 weight STRING COMMENT '权重',
-- 	 is_er STRING COMMENT '是否有有效Y有效N无效',
--   pos_store_id STRING COMMENT 'pos门店id'
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='桌数预测手动buffer') 
-- LIFECYCLE 36500;

-- CREATE TABLE IF NOT EXISTS argo_2.dwd_forecast_store_manual_df(
-- 	id STRING,
-- 	 store_code STRING COMMENT '门店编码',
-- 	 store_name STRING COMMENT '门店名称',
-- 	 start_ds STRING COMMENT '开始时间',
-- 	 end_ds STRING COMMENT '结束时间',
-- 	 cur_day STRING COMMENT '当前时间',
-- 	 weight STRING COMMENT '权重',
-- 	 is_er STRING COMMENT '是否有有效Y有效N无效',
-- 	 code STRING COMMENT '编码',
-- 	 son_code STRING COMMENT '子编码',
-- 	 name STRING COMMENT '名称',
--   pos_store_id STRING COMMENT 'pos门店id'
-- ) 
-- PARTITIONED BY (ds STRING,
-- 	 `type` STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='预测手动干预') 
-- LIFECYCLE 36500;

-----桌数
WITH tb AS (
    SELECT REPLACE(REPLACE(REPLACE(REPLACE(txzt_text,'[',''),'\'',''),']',''),' ','') AS txzt_text
    FROM argo_2.src_forecast_table_manual_df 
    WHERE ds = '${bizdate}'
),
tb1 AS (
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
),
tb2 AS (
    SELECT store_code
        ,store_name
        ,start_ds
        ,end_ds
        ,weight
        ,is_er
        ,REPLACE(SUBSTR(cur_day,1,10),'-','') as cur_day
        ,row_number() OVER (PARTITION BY store_code, REPLACE(SUBSTR(cur_day,1,10),'-','') ORDER BY weight ASC) AS rn
    FROM tb1
    LATERAL VIEW explode(
        sequence(
            to_date(start_ds, 'yyyymmdd'),
            to_date(end_ds, 'yyyymmdd'),
            interval 1 day
        )
    ) exploded_table AS cur_day
)
,new_old_store as (
    select store_code,store_old_code,pos_store_id,store_name
    from argo_2.ads_algo_gyl_base_organization_day_df
    where ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
)



insert overwrite table argo_2.dwd_forecast_table_manual_df PARTITION (ds = '${bizdate}')
SELECT UUID() AS id
      ,COALESCE(t2.store_code,t3.store_code) as store_code
      ,COALESCE(t2.store_name,t3.store_name) as store_name
      ,start_ds
      ,end_ds
      ,cur_day
      ,max(weight) as weight
      ,is_er
      ,COALESCE(t2.pos_store_id,t3.pos_store_id) as pos_store_id
FROM (
    select *
    from tb2
    WHERE rn = 1
) t1
left join new_old_store t2
on t1.store_code = t2.store_code
left join new_old_store t3
on t1.store_code = t3.store_old_code
group by COALESCE(t2.store_code,t3.store_code),
    COALESCE(t2.store_name,t3.store_name),
    start_ds,end_ds,cur_day,is_er,
    COALESCE(t2.pos_store_id,t3.pos_store_id)
; 
-----------------------------------------------------------------------------------------------
---菜品分类
WITH tb AS (
    SELECT REPLACE(REPLACE(REPLACE(REPLACE(txzt_text,'[',''),'\'',''),']',''),' ','') AS txzt_text
    FROM argo_2.src_forecast_store_manual_df 
    WHERE ds = '${bizdate}'
        AND type = 'dish_type'
),
tb1 AS (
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
),
tb2 AS (
    SELECT store_code
          ,store_name
          ,start_ds
          ,end_ds
          ,weight
          ,is_er
          ,code
          ,son_code
          ,name
          ,REPLACE(SUBSTR(cur_day,1,10),'-','')  as cur_day
          ,row_number() OVER (PARTITION BY store_code,code, REPLACE(SUBSTR(cur_day,1,10),'-','') ORDER BY weight ASC) AS rn
    FROM tb1
    LATERAL VIEW explode(
        sequence(
            to_date(start_ds, 'yyyymmdd'),
            to_date(end_ds, 'yyyymmdd'),
            interval 1 day
        )
    ) exploded_table AS cur_day
)
,new_old_store as (
    select store_code,store_old_code,pos_store_id,store_name
    from argo_2.ads_algo_gyl_base_organization_day_df
    where ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
)



insert overwrite table argo_2.dwd_forecast_store_manual_df PARTITION (ds = '${bizdate}',type = 'dish_type')
SELECT UUID() AS id
      ,COALESCE(t2.store_code,t3.store_code) as store_code
      ,COALESCE(t2.store_name,t3.store_name) as store_name
      ,start_ds
      ,end_ds
      ,cur_day
      ,max(weight) as weight
      ,is_er
      ,code
      ,son_code
      ,name
      ,COALESCE(t2.pos_store_id,t3.pos_store_id) as pos_store_id
FROM (
    select *
    from tb2
    WHERE rn = 1
) t1
left join new_old_store t2
on t1.store_code = t2.store_code
left join new_old_store t3
on t1.store_code = t3.store_old_code
group by COALESCE(t2.store_code,t3.store_code),
    COALESCE(t2.store_name,t3.store_name),
    start_ds,end_ds,cur_day,is_er,code,son_code,name
    ,COALESCE(t2.pos_store_id,t3.pos_store_id)
;

----------------------------------------------------------------------------
---菜品
WITH tb AS (
    SELECT REPLACE(REPLACE(REPLACE(REPLACE(txzt_text,'[',''),'\'',''),']',''),' ','') AS txzt_text
    FROM argo_2.src_forecast_store_manual_df 
    WHERE ds = '${bizdate}'
    AND type = 'dish'
)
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
          ,REPLACE(SUBSTR(cur_day,1,10),'-','') as cur_day
          ,row_number() OVER (PARTITION BY store_code,code, REPLACE(SUBSTR(cur_day,1,10),'-','') ORDER BY weight ASC) AS rn
    FROM tb1
    LATERAL VIEW explode(
        sequence(
            to_date(start_ds, 'yyyymmdd'),
            to_date(end_ds, 'yyyymmdd'),
            interval 1 day
        )
    ) exploded_table AS cur_day
)
,new_old_store as (
    select store_code,store_old_code,pos_store_id,store_name
    from argo_2.ads_algo_gyl_base_organization_day_df
    where ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
)


INSERT OVERWRITE TABLE argo_2.dwd_forecast_store_manual_df PARTITION (ds = '${bizdate}',type = 'dish')
SELECT UUID() AS id
      ,COALESCE(t2.store_code,t3.store_code) as store_code
      ,COALESCE(t2.store_name,t3.store_name) as store_name
      ,start_ds
      ,end_ds
      ,cur_day
      ,max(weight) as weight
      ,is_er
      ,code
      ,son_code
      ,name
      ,COALESCE(t2.pos_store_id,t3.pos_store_id) as pos_store_id
FROM (
    select *
    from tb2
    WHERE rn = 1
) t1
left join new_old_store t2
on t1.store_code = t2.store_code
left join new_old_store t3
on t1.store_code = t3.store_old_code
group by COALESCE(t2.store_code,t3.store_code),
    COALESCE(t2.store_name,t3.store_name),
    start_ds,end_ds,cur_day,is_er,code,son_code,name
    ,COALESCE(t2.pos_store_id,t3.pos_store_id)
;
------------------------------------------------------------------------------------------

---物料分类
WITH tb AS (
    SELECT REPLACE(REPLACE(REPLACE(REPLACE(txzt_text,'[',''),'\'',''),']',''),' ','') AS txzt_text
    FROM argo_2.src_forecast_store_manual_df 
    WHERE ds = '${bizdate}'
        AND type = 'material_type'
)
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
          ,REPLACE(SUBSTR(cur_day,1,10),'-','') as cur_day
          ,row_number() OVER (PARTITION BY store_code,code, REPLACE(SUBSTR(cur_day,1,10),'-','') ORDER BY weight ASC) AS rn
    FROM tb1
    LATERAL VIEW explode(
        sequence(
            to_date(start_ds, 'yyyymmdd'),
            to_date(end_ds, 'yyyymmdd'),
            interval 1 day
        )
    ) exploded_table AS cur_day
)
,new_old_store as (
    select store_code,store_old_code,pos_store_id,store_name
    from argo_2.ads_algo_gyl_base_organization_day_df
    where ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
)


INSERT OVERWRITE TABLE argo_2.dwd_forecast_store_manual_df PARTITION (ds = '${bizdate}',type = 'material_type')
SELECT UUID() AS id
      ,COALESCE(t2.store_code,t3.store_code) as store_code
      ,COALESCE(t2.store_name,t3.store_name) as store_name
      ,start_ds
      ,end_ds
      ,cur_day
      ,max(weight) as weight
      ,is_er
      ,code
      ,son_code
      ,name
      ,COALESCE(t2.pos_store_id,t3.pos_store_id) as pos_store_id
FROM (
    select *
    from tb2
    WHERE rn = 1
) t1
left join new_old_store t2
on t1.store_code = t2.store_code
left join new_old_store t3
on t1.store_code = t3.store_old_code
group by COALESCE(t2.store_code,t3.store_code)
      ,COALESCE(t2.store_name,t3.store_name),
      start_ds,end_ds,cur_day,is_er,code,son_code,name
      ,COALESCE(t2.pos_store_id,t3.pos_store_id)
;

-----------------------------------------------------------------

---物料
WITH tb AS (
    SELECT REPLACE(REPLACE(REPLACE(REPLACE(txzt_text,'[',''),'\'',''),']',''),' ','') AS txzt_text
    FROM argo_2.src_forecast_store_manual_df 
    WHERE ds = '${bizdate}'
        AND type = 'material'
)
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
          ,REPLACE(SUBSTR(cur_day,1,10),'-','') as cur_day
          ,row_number() OVER (PARTITION BY store_code,code, REPLACE(SUBSTR(cur_day,1,10),'-','') ORDER BY weight ASC) AS rn
    FROM tb1
    LATERAL VIEW explode(
        sequence(
            to_date(start_ds, 'yyyymmdd'),
            to_date(end_ds, 'yyyymmdd'),
            interval 1 day
        )
    ) exploded_table AS cur_day
)
,new_old_store as (
    select store_code,store_old_code,pos_store_id,store_name
    from argo_2.ads_algo_gyl_base_organization_day_df
    where ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
)


INSERT OVERWRITE TABLE argo_2.dwd_forecast_store_manual_df PARTITION (ds = '${bizdate}',type = 'material')
SELECT UUID() AS id
      ,COALESCE(t2.store_code,t3.store_code) as store_code
      ,COALESCE(t2.store_name,t3.store_name) as store_name
      ,start_ds
      ,end_ds
      ,cur_day
      ,max(weight) as weight
      ,is_er
      ,code
      ,son_code
      ,name
      ,COALESCE(t2.pos_store_id,t3.pos_store_id) as pos_store_id
FROM (
    select *
    from tb2
    WHERE rn = 1
) t1
left join new_old_store t2
on t1.store_code = t2.store_code
left join new_old_store t3
on t1.store_code = t3.store_old_code
group by COALESCE(t2.store_code,t3.store_code)
    ,COALESCE(t2.store_name,t3.store_name),
    start_ds,end_ds,cur_day,is_er,code,son_code,name
    ,COALESCE(t2.pos_store_id,t3.pos_store_id)
;