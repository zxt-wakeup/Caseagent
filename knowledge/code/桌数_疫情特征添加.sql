--odps sql 
--********************************************************************--
--创建时间:2022-11-10 10:33:32
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


---准确率 forecast_qty
select  adb_time 
    ,AVG(a.forecast_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.forecast_qty>a.real_qty,a.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(a.forecast_qty<a.real_qty,a.real_qty-a.forecast_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(a.forecast_qty-a.real_qty>5 AND (a.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.forecast_qty>5 AND (a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.forecast_qty)>5 AND ABS(a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(b.forecast_qty-a.real_qty>5 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>5 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>5 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_table_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,time_region
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20221026'
              AND ds = 20221024
              AND source = 'lgbm_yq'
              ) b ON a.store_code = b.store_code
              AND a.time_region = b.time_region
WHERE MODEL = 'lgbm'
AND ds = '20221026' 
AND a.store_code in (SELECT store_code FROM uds.ads_kunlun_epidemic_effect_df b
            WHERE b.ds = '20221024' 
                AND status <> '受影响'
                AND replace(substr(b.d_date,1,10),'-','') = '20221024'
                --AND replace(substr(b.d_date,1,10),'-','') >= '20221022'
                ) 
--AND ds >= '20220913'
--AND ds <= '20220924'
--AND dish_type_children_code NOT IN ('1301','4567','4568','199999')   
--AND a.store_code = '101591'
group by adb_time 
;





---准确率 forecast_qty
select  adb_time 
    ,AVG(a.forecast_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.forecast_qty>a.real_qty,a.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(a.forecast_qty<a.real_qty,a.real_qty-a.forecast_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(a.forecast_qty-a.real_qty>5 AND (a.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.forecast_qty>5 AND (a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.forecast_qty)>5 AND ABS(a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(b.forecast_qty-a.real_qty>5 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>5 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>5 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_table_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,time_region
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20221027'
              AND ds = 20221025
              AND source = 'lgbm_yq'
              ) b ON a.store_code = b.store_code
              AND a.time_region = b.time_region
WHERE MODEL = 'lgbm'
AND ds = '20221027' 
--AND ds >= '20220913'
--AND ds <= '20220924'
--AND dish_type_children_code NOT IN ('1301','4567','4568','199999')   
--AND a.store_code = '101591'
AND a.store_code in (SELECT yq1.store_code
              FROM uds.ads_kunlun_epidemic_effect_df yq1
              WHERE ds = 20221025
                AND status <> '受影响'
                AND replace(substr(d_date,1,10),'-','')  = ds)
group by adb_time 
;



---准确率 forecast_qty
select  adb_time 
    ,AVG(a.forecast_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.forecast_qty>a.real_qty,a.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(a.forecast_qty<a.real_qty,a.real_qty-a.forecast_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(a.forecast_qty-a.real_qty>5 AND (a.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.forecast_qty>5 AND (a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.forecast_qty)>5 AND ABS(a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(b.forecast_qty-a.real_qty>5 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>5 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>5 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_table_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,time_region
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20221028'
              AND ds = 20221026
              AND source = 'lgbm_yq'
              ) b ON a.store_code = b.store_code
              AND a.time_region = b.time_region
WHERE MODEL = 'lgbm'
AND ds = '20221028' 
--AND ds >= '20220913'
--AND ds <= '20220924'
--AND dish_type_children_code NOT IN ('1301','4567','4568','199999')   
--AND a.store_code = '101591'
AND a.store_code in (SELECT store_code FROM uds.ads_kunlun_epidemic_effect_df b
            WHERE b.ds = '20221026' 
                AND replace(substr(b.d_date,1,10),'-','') = '20221026'
                --AND replace(substr(b.d_date,1,10),'-','') >= '20221022'
                ) 
AND a.real_qty > 5
group by adb_time
;

---准确率 forecast_qty
select  adb_time 
    ,AVG(a.forecast_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.forecast_qty>a.real_qty,a.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(a.forecast_qty<a.real_qty,a.real_qty-a.forecast_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(a.forecast_qty-a.real_qty>5 AND (a.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.forecast_qty>5 AND (a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.forecast_qty)>5 AND ABS(a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(b.forecast_qty-a.real_qty>5 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>5 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>5 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_table_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,time_region
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20221029'
              AND ds = 20221027
              AND source = 'lgbm_yq'
              ) b ON a.store_code = b.store_code
              AND a.time_region = b.time_region
WHERE MODEL = 'lgbm'
AND ds = '20221029' 
--AND ds >= '20220913'
--AND ds <= '20220924'
--AND dish_type_children_code NOT IN ('1301','4567','4568','199999')   
--AND a.store_code = '101591'
AND a.store_code in (SELECT store_code FROM uds.ads_kunlun_epidemic_effect_df b
            WHERE b.ds = '20221027' 
                AND status <> '受影响'
                AND replace(substr(b.d_date,1,10),'-','') = '20221027'
                --AND replace(substr(b.d_date,1,10),'-','') >= '20221022'
                ) 
group by adb_time 
;

drop table alg_prd_dev.yq_test;
create table alg_prd_dev.yq_test as
SELECT a.ds,a.store_code,SUM(a.real_qty) as "实际桌数",b.status,c.store_name,c.yy,d.day_of_week
FROM alg_prd.ods_forecast_sale_table_basedata_di a 
LEFT JOIN (SELECT store_code
                 ,status
                 ,replace(substr(b.d_date,1,10),'-','') AS yqds
            FROM uds.ads_kunlun_epidemic_effect_df b
            WHERE b.ds = '20221109' 
                --AND status <> '受影响'
                AND replace(substr(b.d_date,1,10),'-','') = '20221101'
                --AND replace(substr(b.d_date,1,10),'-','') >= '20221022'
                ) b 
    ON a.store_code = b.store_code
    AND a.ds = b.yqds
JOIN (select store_code,store_name,ds,case when store_status_code = '0' then '营业' ELSE '非营业' END as yy
                        from cmdm.dim_pub_store_basic 
                        where ds >= 20221001 
                        and store_type = '大陆'
                ) c
    ON a.store_code = c.store_code
    AND a.ds = c.ds
INNER JOIN 
        cmdm.dim_date_ya d 
    ON a.ds = TO_CHAR(d.date_time,'yyyymmdd')
WHERE a.ds >= 20221001
group by a.ds,a.store_code,b.status,c.store_name,c.yy,d.day_of_week
;
select count(1) from alg_prd_dev.yq_test;



------------------------------------------------


SELECT * FROM alg_prd.dwd_common_changepoint_di a 
WHERE ds >= 20221020
AND is_changepoint <> 0
;
 

--------所有北京门店  字段是 门店名，经度，纬度，近14天的桌数，一共17列
SELECT a.store_code AS "门店编码"
        ,c.store_name AS "门店名称"
        ,longitude AS "经度"
        ,latitude AS "维度"
        ,SUM(CASE WHEN a.ds = '20221028' THEN a.real_qty ELSE 0 END) as "20221028"
        ,SUM(CASE WHEN a.ds = '20221029' THEN a.real_qty ELSE 0 END) as "20221029"
        ,SUM(CASE WHEN a.ds = '20221030' THEN a.real_qty ELSE 0 END) as "20221030"
        ,SUM(CASE WHEN a.ds = '20221031' THEN a.real_qty ELSE 0 END) as "20221031"
        ,SUM(CASE WHEN a.ds = '20221101' THEN a.real_qty ELSE 0 END) as "20221101"
        ,SUM(CASE WHEN a.ds = '20221102' THEN a.real_qty ELSE 0 END) as "20221102"
        ,SUM(CASE WHEN a.ds = '20221103' THEN a.real_qty ELSE 0 END) as "20221103"
        ,SUM(CASE WHEN a.ds = '20221104' THEN a.real_qty ELSE 0 END) as "20221104"
        ,SUM(CASE WHEN a.ds = '20221105' THEN a.real_qty ELSE 0 END) as "20221105"
        ,SUM(CASE WHEN a.ds = '20221106' THEN a.real_qty ELSE 0 END) as "20221106"
        ,SUM(CASE WHEN a.ds = '20221107' THEN a.real_qty ELSE 0 END) as "20221107"
        ,SUM(CASE WHEN a.ds = '20221108' THEN a.real_qty ELSE 0 END) as "20221108"
        ,SUM(CASE WHEN a.ds = '20221109' THEN a.real_qty ELSE 0 END) as "20221109"
        ,SUM(CASE WHEN a.ds = '20221110' THEN a.real_qty ELSE 0 END) as "20221110"
FROM alg_prd.ods_forecast_sale_table_basedata_di a 
JOIN (select store_code,store_name,ds
                       , province_name,city_name,longitude,latitude
                        from cmdm.dim_pub_store_basic 
                        where ds >= 20221028
                        and store_type = '大陆'
                        AND province_name = '北京'
                ) c
    ON a.store_code = c.store_code
    AND a.ds = c.ds
INNER JOIN 
        cmdm.dim_date_ya d 
    ON a.ds = TO_CHAR(d.date_time,'yyyymmdd')
WHERE a.ds >= 20221028
group by a.store_code,c.store_name,longitude,latitude
;












---准确率 forecast_qty
select  adb_time 
    ,AVG(a.forecast_qty) AS "预测销量"
    ,AVG(a.real_qty) AS "实际销量"
    ,SUM(IF(a.forecast_qty>a.real_qty,a.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(a.forecast_qty<a.real_qty,a.real_qty-a.forecast_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-a.forecast_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(a.forecast_qty-a.real_qty>5 AND (a.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.forecast_qty>5 AND (a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.forecast_qty)>5 AND ABS(a.real_qty-a.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"


    , AVG(b.forecast_qty) AS "预测销量"
    ,SUM(IF(b.forecast_qty>a.real_qty,b.forecast_qty-a.real_qty,0))/SUM(real_qty) AS "正向综合"
    ,SUM(IF(b.forecast_qty<a.real_qty,a.real_qty-b.forecast_qty,0))/SUM(real_qty) AS "负向综合"
    ,SUM(ABS(a.real_qty-b.forecast_qty))/SUM(real_qty) AS "综合"
    ,SUM(IF(b.forecast_qty-a.real_qty>5 AND (b.forecast_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-b.forecast_qty>5 AND (a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-b.forecast_qty)>5 AND ABS(a.real_qty-b.forecast_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
FROM 
    alg_prd.ads_forecast_table_evaluation_di a
    LEFT JOIN (SELECT forecast_qty,store_code,time_region
              FROM alg_prd_dev.dwd_forecast_table_model_di
              WHERE forecast_date = '20221026'
              AND ds = 20221024
              AND source = 'lgbm_cs'
              ) b ON a.store_code = b.store_code
              AND a.time_region = b.time_region
WHERE MODEL = 'lgbm'
AND ds = '20221026'  
--AND ds >= '20220913'
--AND ds <= '20220924'
--AND dish_type_children_code NOT IN ('1301','4567','4568','199999')   
--AND a.store_code = '101591'
group by adb_time 
;

