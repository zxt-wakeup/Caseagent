--odps sql 
--********************************************************************--
--创建时间:2022-08-24 12:21:28
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;



select * from alg_prd_dev.dws_forecast_dish_classify_reg_di where ds > 0;


--综合差异
SELECT a.ds,SUM(a.qty) A,SUM(b.qty) B,SUM(ABS(a.qty-b.qty))/SUM(b.qty),
 SUM(IF(ABS(CAST(b.qty AS INT )-CAST(a.qty AS INT))/a.qty>0.2 AND ABS(CAST(b.qty AS INT)-CAST(a.qty AS INT))>5,1,0))/COUNT(1)
FROM alg_prd_dev.ods_forecast_dish_classify_reg_di a 
JOIN alg_prd_dev.dws_forecast_dish_classify_reg_di b
ON a.store_code = b.store_code
AND a.dish_type_children_code = b.dish_type_children_code
AND a.adb_time = b.adb_time
WHERE a.ds > 0
and b.ds = 20220820
--AND a.store_code = '100644'
--AND a.adb_time = 20220817
--AND a.dish_type_children_code = '0301'
group by a.ds
;

alter table alg_prd_Dev.dws_forecast_dish_classify_reg_di drop if exists partition(ds=20220818);
select * from alg_prd_Dev.dws_forecast_dish_classify_reg_di where ds = 20220818;

SELECT SUM(a.qty) A,SUM(b.qty) B,SUM(ABS(a.qty-b.qty))/SUM(b.qty),
 SUM(IF(ABS(CAST(b.qty AS INT )-CAST(a.qty AS INT))/a.qty>0.2 AND ABS(CAST(b.qty AS INT)-CAST(a.qty AS INT))>5,1,0))/COUNT(1)
FROM alg_prd_dev.ods_forecast_dish_classify_reg_di a 
JOIN alg_prd_dev.dws_forecast_dish_classify_reg_di b
ON a.store_code = b.store_code
AND a.dish_type_children_code = b.dish_type_children_code
AND a.adb_time = b.adb_time
WHERE a.ds > 0
and b.ds = 202208120
AND b.adb_time >= 20220817
--AND a.store_code = '100644'
--AND a.adb_time = 20220817
--AND a.dish_type_children_code = '0301'
;
--查询情人节是否经过清洗
select sum(a.qty),sum(b.qty) from alg_prd_dev.dwd_forecast_dish_classify_reg_fix_di a  
join ods_forecast_dish_classify_reg_di b
on b.ds = 20220804
and a.store_code = b.store_code
and a.dish_type_children_code = b.dish_type_children_code
where a.ds = 20220804;

select sum(a.qty),sum(b.qty) from alg_prd_dev.dws_forecast_dish_classify_reg_di a  
join dws_forecast_dish_classify_reg_di b
on b.ds = 20220816
and a.store_code = b.store_code
and a.dish_type_children_code = b.dish_type_children_code
AND a.adb_time = b.adb_time
where a.ds = 20220818;





SELECT ABS(CAST(b.qty AS INT )-CAST(a.qty AS INT)),ABS(CAST(b.qty AS INT)-CAST(a.qty AS INT)>5)
FROM alg_prd_dev.ods_forecast_dish_classify_reg_di a 
JOIN alg_prd_dev.dws_forecast_dish_classify_reg_di b
ON a.store_code = b.store_code
AND a.dish_type_children_code = b.dish_type_children_code
AND a.adb_time = b.adb_time
WHERE a.ds > 0
and b.ds = 20220816
--AND a.store_code = '100644'
--AND a.adb_time = 20220817
--AND a.dish_type_children_code = '0301'
;

select * from alg_prd_dev.ods_forecast_dish_classify_reg_di a where ds > 0 and adb_time = '20220817' and a.store_code = '100644';

select * from alg_prd_dev.dws_forecast_dish_classify_reg_di b where ds = 20220816 and store_code = '100644' AND dish_type_children_code = '0301'
 
SELECT
    pos_id
    ,dish_code
    ,sum(quantity) as qty
    FROM
    edw_prd.dwd_trd_order_di
    WHERE
      ds >= '20220701' and ds<='20220816'
    GROUP BY pos_id,dish_code



select * from cmdm.dim_pub_store_basic where ds = 20220823;


SELECT
    store_code
    ,dish_type_children_code
    ,dish_type_children_name
    ,dish_code
    ,ds
    FROM
    cmdm.dim_itm_dish
    WHERE
      ds = '20220828'
    AND
    dish_type_children_name in ("牛羊肉类","主食类","豆面制品","水产及其制品","经典火锅菜","丸滑类","根茎与菌类","小吃类","特色菜类","叶菜类")
    AND
    is_sale = 'Y'
    AND
    is_delete = 'N'
    AND store_code = '115836'
    group by store_code,dish_type_children_code,dish_code,ds,dish_type_children_name





drop table alg_prd_dev.ods_forecast_model_priority;
CREATE TABLE IF NOT EXISTS alg_prd_dev.ods_forecast_model_priority
(
    priority                  STRING   COMMENT '优先级',
    source                  STRING   COMMENT '来源'
) 
COMMENT '算法预测优先级类型来源表'
PARTITIONED BY
(
    type  STRING
);


SELECT *
FROM alg_prd.ods_forecast_dish_classify_reg_di where ds = 20221023
AND dish_type_children_code = '1301';
SELECT * FROM alg_prd.dwd_forecast_dish_calssify_model_di where ds > 20221010 and store_code = '121655';

 ----查询门店
 select * from cmdm.dim_pub_store_basic where ds = 20221228
 AND store_code IN (select store_code from cmdm.dim_pub_store_basic where ds >= 20221226 and store_type = '大陆' AND store_status_code = '0')


SELECT a.store_code,a.busi_date,a.time_region,a.qty,b.qty,if(nvl(a.qty,0) = 0,0,NVL(b.qty,0)/a.qty)
FROM (SELECT 
            store_code
            ,busi_date
            ,'day' AS time_region
            ,SUM(NVL(busi_table_cou,0)) AS qty
            ,ds
        FROM edw_prd.dwd_trd_pos_bill_di 
        WHERE ds >= '${start}' AND ds <= '${bizdate}'
        AND time_region IN ('08:00-13:59','14:00-16:59')
        and pay_status=2  
        GROUP BY store_code,busi_date,ds) AS a
    LEFT JOIN (SELECT 
                store_code
                ,busi_date
                ,'day' AS time_region
                ,SUM(NVL(busi_table_cou,0)) AS qty
                ,ds
            FROM edw_prd.dwd_trd_pos_bill_di 
            WHERE ds > '${start}' AND ds <= '${today}'
            AND time_region IN ('08:00-13:59','14:00-16:59')
            and pay_status=2  
            GROUP BY store_code,busi_date,ds) AS b
    ON a.ds = replace(substr(dateadd(to_date(b.ds , 'yyyymmdd'), -1, 'dd'),1,10),'-','') 
    AND a.store_code = b.store_code




SELECT
  store_code,
  area_city_id,
  area_level,
  pro_id,
  mj,
  dish_type_children_code,
  day_of_week,
  adb_time,
  cast(qty as bigint) as qty
FROM alg_prd_dev.dwd_forecast_dish_classify_reg_fix_di WHERE ds <= 20220816
AND qty is null
 order by store_code,dish_type_children_code,ds 

SELECT distinct area_level
FROM alg_prd_dev.dwd_forecast_dish_classify_reg_fix_di WHERE ds <= 20220816   

CASE WHEN area_level = '一线城市' THEN 1
     WHEN area_level = '新一线城市' THEN 2
     WHEN area_level = '二线城市' THEN 3
     WHEN area_level = '三线城市' THEN 4
     WHEN area_level = '四线城市' THEN 5
     WHEN area_level = '五线城市' THEN 6
ELSE 0 END 



----ads lgbm 菜品分类输出表
SELECT 
    alg.store_code                --门店id
    ,alg.dish_type_children_code  --菜品分类id
    ,b.dish_type_children_name     --'菜品分类展示名称',
    ,alg.adb_time            --业务日期
    ,TO_DATE(alg.adb_time,'yyyymmdd') AS data_time      --'业务日期'
    ,od.qty  AS pred_qty --实际销量
    ,CAST(alg.qty AS BIGINT)     AS real_qty --预测销量
    ,'' AS version        --版本号
    ,'lgbm'         AS model_name --'模型',
    ,GETDATE()       AS etl_time   --数据写入时间
    ,UUID()          AS data_id 
    ,alg.ds
    ,'lgbm'         AS model    
FROM (SELECT
    store_code,
    dish_type_children_code,
    adb_time,
    qty,
    ds
    FROM alg_prd_dev.dws_forecast_dish_classify_reg_di
    WHERE ds = '202208119'  --bizdate
    AND adb_time >= '${daydate}'  --今天
    UNION ALL
    SELECT
    store_code,
    dish_type_children_code,
    adb_time,
    qty,
    ds
    FROM alg_prd_dev.dws_forecast_dish_classify_reg_di
    WHERE ds = '202208118' --bizdate-1
    AND adb_time = '${bizdate}'  --昨天
    ) AS alg
 LEFT JOIN alg_prd_dev.ods_forecast_dish_classify_reg_di od
        ON alg.store_code = od.store_code
        AND alg.dish_type_children_code = od.dish_type_children_code
        AND alg.adb_time = od.adb_time
        AND od.ds >= 20220816--AND od.ds = '${bizdate}' 后期改成
 LEFT JOIN(SELECT store_code
                 ,dish_type_children_code
                 ,MAX(dish_type_children_name) AS dish_type_children_name
             FROM cmdm.dim_itm_dish
             WHERE ds = '${bizdate}'
               AND is_delete = 'N'
             GROUP BY store_code
                      ,dish_type_children_code
            ) b
        ON alg.store_code = b.store_code
       AND alg.dish_type_children_code = b.dish_type_children_code
 ;


 select * from alg_prd.dwd_forecast_dish_classify_model_di where ds > 0;



 --
 select * from alg_prd.ads_forecast_dish_classify_reg_di where ds > 0;
 --
 select * from alg_prd.ads_forecast_dish_calssify_evaluation_di where ds > 0;


alter table alg_prd.ads_forecast_dish_classify_reg_di drop if exists partition(ds=202208119,model=lgbm)



--原始
SELECT * FROM alg_prd.ods_forecast_table_basedata_di WHERE ds > 0
and store_code = '108445'
--更新
SELECT * FROM alg_prd.ods_forecast_sale_table_basedata_di WHERE ds > 0
and store_code = '108445'
--更新1
SELECT * FROM alg_prd.ods_forecast_sale_table_basedata_fix_di WHERE ds > 0
and store_code = '108445'
AND cycle='1'
--更新7
SELECT * FROM alg_prd.ods_forecast_sale_table_basedata_fix_di WHERE ds > 0
and store_code = '108445'
AND cycle='7'
 
SELECT   store_code
                  ,adb_time
                  ,time_region
                  ,real_qty
                  ,row_number() OVER (PARTITION BY t2,store_code,time_region ORDER BY adb_time ASC) AS ab_day --bizdate当天如果=2即未来7天预测均填0
            FROM (SELECT a.date_day AS adb_time
                        ,ds
                        ,a.store_code
                        ,'day' AS time_region
                        ,NVL(b.real_qty,0) AS real_qty
                        ,rank() over(partition by a.store_code order by a.date_day)
                        ,a.date_day - rank() over(partition by a.store_code order by a.date_day) as t
                        ,date_sub(TO_DATE(a.date_day,'yyyymmdd'),rank() over(partition by a.store_code order by a.date_day)) as t2
                        FROM (SELECT REPLACE(SUBSTR(a.date_time,1,10),'-','') AS date_day,b.store_code
                              FROM cmdm.dim_date_ya a 
                              left join cmdm.dim_pub_store_basic_status b 
                              ON REPLACE(SUBSTR(a.date_time,1,10),'-','') = b.ds
                              AND b.ds <= '${bizdate}'
                              AND b.ds >= '${bizdate_1}'
                              WHERE REPLACE(SUBSTR(a.date_time,1,10),'-','') <= '${bizdate}'
                              AND REPLACE(SUBSTR(a.date_time,1,10),'-','') >= '${bizdate_1}') a
                        LEFT JOIN alg_prd.ods_forecast_sale_table_basedata_di b 
                        ON a.date_day = b.ds 
                          AND a.store_code = b.store_code
                          AND time_region = 'day'
                        WHERE (NVL(b.real_qty,0) < 5 OR b.real_qty = '')
                  UNION ALL
                  SELECT a.date_day AS adb_time
                        ,ds
                        ,a.store_code
                        ,'night' AS time_region
                        ,NVL(b.real_qty,0) AS real_qty
                        ,rank() over(partition by a.store_code order by a.date_day)
                        ,a.date_day - rank() over(partition by a.store_code order by a.date_day) as t
                        ,date_sub(TO_DATE(a.date_day,'yyyymmdd'),rank() over(partition by a.store_code order by a.date_day)) as t2
                        FROM (SELECT REPLACE(SUBSTR(a.date_time,1,10),'-','') AS date_day,b.store_code
                              FROM cmdm.dim_date_ya a 
                              left join cmdm.dim_pub_store_basic_status b 
                              ON REPLACE(SUBSTR(a.date_time,1,10),'-','') = b.ds
                              AND b.ds <= '${bizdate}'
                              AND b.ds >= '${bizdate_1}'
                              WHERE REPLACE(SUBSTR(a.date_time,1,10),'-','') <= '${bizdate}'
                              AND REPLACE(SUBSTR(a.date_time,1,10),'-','') >= '${bizdate_1}') a
                        LEFT JOIN alg_prd.ods_forecast_sale_table_basedata_di b 
                        ON a.date_day = b.ds 
                          AND a.store_code = b.store_code
                          AND time_region = 'night'
                        WHERE (NVL(b.real_qty,0) < 5 OR b.real_qty = '')
                        
                        --AND mhy = 'raw'
                        )
  WHERE store_Code = '108445'





SELECT * FROM alg_prd.dwd_forecast_sale_model_di WHERE ds = 20220904;


SELECT
  store_code,
  dish_type_children_code,
  forecast_date,
  forecast_qty,
  calc_log,
  version,
  ds,
  source
 FROM alg_prd.dwd_forecast_dish_calssify_model_di
 WHERE ds = '20220920' 
 AND source = 'lgbm' 
 LIMIT 10;

 SELECT * FROM alg_prd_dev.dwd_forecast_dish_calssify_model_di WHERE ds >0;



 SELECT store_code
                 ,dish_type_children_code
                 ,sale_quantity
                 ,ds
             FROM alg_prd.ods_forecast_dish_classify_basedata_di
             WHERE ds > 20220910
             AND store_code = '111583'
             AND dish_type_children_code = '0301'


 SELECT *
             FROM alg_prd.dwd_forecast_dish_calssify_basedata_fix_di
             WHERE ds > 20220910
             AND store_code = '111583'
             AND dish_type_children_code = '0301'



SELECT 
    a.store_code
    ,CASE WHEN a.dish_type_children_code NOT IN ('1301','4567','4568') AND a.dish_type_parent_name = '酒水' THEN '199999'
     ELSE a.dish_type_children_code END AS dish_type_children_code
    ,b.sale_quantity AS sale_quantity
    ,b.dish_connect_stan_id
    ,b.store_code
    ,b.dish_code,b.dish_name
FROM 
    (SELECT
        store_code,dish_type_children_code,mdm_dish_id,ds,dish_type_parent_name
    FROM cmdm.dim_itm_dish
    WHERE is_delete = 'N' 
      AND dish_type IN ('1','2')
      AND ds = '${bizdate}'
        --0914增加酒水大类
        AND (dish_type_children_name 
            IN ('丸滑类','豆面制品','牛羊肉类','叶菜类','经典火锅菜','水产及其制品','根茎与菌类','特色菜类','小吃类','主食类')
        OR dish_type_parent_name = '酒水')
    ) a 
LEFT JOIN 
    (SELECT
        dish_connect_stan_id,store_code,dish_code,dish_name
        ,CAST(SUM(sale_quantity) AS BIGINT ) sale_quantity
        ,ds
    FROM 
        edw_prd.dws_trd_dish_sale_shop_di
    WHERE ds = '${bizdate}' 
    GROUP BY dish_connect_stan_id,ds,store_code,dish_code,dish_name
    ) b
ON a.ds = b.ds 
AND a.mdm_dish_id = b.dish_connect_stan_id
WHERE a.dish_type_children_code = '0301'
AND a.store_code = '111583'
;

SELECT * FROM edw_prd.dws_trd_dish_sale_shop_di
WHERE ds = '20220925'
AND dish_code = '03010027'
AND store_code = '111583';

SELECT * FROM alg_prd.dwd_forecast_dish_classify_reg_fix_di
WHERE ds = '20220925' 
AND store_code = '111583';


select store_code,store_name from alg_prd.ods_weather_store_city_baseinfo_di where ds = 20220930
group by store_code,store_name;



select * from alg_prd.ods_weather_store_city_baseinfo_di where ds = 20220930
and store_code = '100704'


SELECT a.store_code --门店id
      ,a.areacode  --城市编码
      ,b.area      --城市名称
      ,b.daytime --预测时间
      ,b.day_wind_direction --白天风向
      ,b.day_wind_power     --白天风力
      ,b.day_weather_code   --白天天气编码
      ,b.day_weather      --白天天气
      ,b.day_air_temperature    --白天气温
      ,b.night_wind_direction   --晚上风向
      ,b.night_wind_power       --晚上风力
      ,b.night_weather_code     --晚上天气编码
      ,b.night_weather        --晚上天气
      ,b.night_air_temperature  --晚上气温
      ,GETDATE() AS etl_time
      ,b.daytime  --动态分区
FROM alg_prd.ods_weather_store_city_baseinfo_di a 
LEFT JOIN alg_prd.ods_future_weather_info_di b
ON a.areacode = b.areacode
AND b.ds = '${daydate}'
AND b.daytime > '${daydate}'
AND b.daytime <= '${daydate_7}'
WHERE a.ds = replace(date_sub(to_date('${daydate}','yyyymmdd'),dayofmonth(to_date('${daydate}','yyyymmdd'))),'-','')
and a.store_code = '100704'




SELECT DISTINCT store_code 
FROM alg_prd.ods_forecast_dish_classify_reg_di
WHERE ds = 20230102
;

SELECT forecast_date
FROM alg_prd.dwd_forecast_dish_calssify_model_di
WHERE ds = 20230127
AND source = 'hw'
group by forecast_date
;


SELECT * FROM alg_prd.algo_smartorder_order_task_hi
WHERE ds = 20230128;



















