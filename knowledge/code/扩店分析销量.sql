SELECT store_code,dish_unicode,forecast_qty,real_qty
                                FROM alg_prd.ads_forecast_dish_sale_evaluation_di AS a
                                                    WHERE ds = '${bizdate}'
                                                    AND model = 'final';

-- 物料预测 实际预测
drop table if EXISTS hzy_linshi_1224a;
create table hzy_linshi_1224a as 
 SELECT adb_time,a.store_code,a.store_name,parent_category_name,nvl(material_qty,0) as material_qty,nvl(mat_qty,0) as real_qty,
 b.batch_num,b.start_time,b.end_time,b.status,a.material_code,a.material_name,
    REPLACE(SUBSTR(DATEADD(TO_DATE(b.start_time,'yyyymmdd'),6,'dd'),1,10),'-','') as midtime
    ,if(a.ds<=REPLACE(SUBSTR(DATEADD(TO_DATE(b.start_time,'yyyymmdd'),6,'dd'),1,10),'-',''),'上下后前一周','上下后后续周') as 上线时间分类
    ,if(a.ds>=b.start_time and a.ds<=b.end_time,1,0) as 是否目标时间内
    ,case
        when a.ds>=REPLACE(SUBSTR(DATEADD(TO_DATE(b.start_time,'yyyymmdd'),-13,'dd'),1,10),'-','') and a.ds<b.start_time then '上线前半个月'
        when a.ds>=start_time and a.ds<=b.end_time  then '上线后'
        else '其它' 
        end as 上线前后
    ,c.city_name,c.area_level
 FROM alg_prd.ads_jxc_inventory_sales_warning_v2_df a 
 left JOIN (SELECT * from alg_prd_dev.hecha_kaihuo_batch_store where ds = 20241223) b
on a.store_code=b.store_code
left JOIN (select * from cmdm.dim_pub_store_basic where ds=MAX_PT('cmdm.dim_pub_store_basic')) c
on a.store_code=c.store_code
 WHERE a.ds >20240920 and b.store_code is not NULL and parent_category_name in ('保鲜','常温','果蔬','冷冻','火锅底料','酒水');


--
select DISTINCT parent_category_name
 FROM alg_prd.ads_jxc_inventory_sales_warning_v2_df a 
 where store_code ='122710' and adb_time='20241107' and ds = '20241107';
 
 -- 到天
 select    
 上线前后,batch_num,status,area_level,adb_time,COUNT(DISTINCT store_code) as 门店数量,SUM(IF(a.material_qty>a.real_qty,a.material_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(a.material_qty<a.real_qty,a.real_qty-a.material_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-a.material_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(a.material_qty-a.real_qty>5 AND (a.material_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.material_qty>5 AND (a.real_qty-a.material_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.material_qty)>5 AND ABS(a.real_qty-a.material_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
     from  alg_prd_dev.hzy_linshi_1224a a where 上线前后!='其它' GROUP BY 上线前后,batch_num,area_level,adb_time,status;

-- 聚合半个月
 select    
 上线前后,batch_num,area_level,COUNT(DISTINCT store_code) as 门店数量,SUM(IF(a.material_qty>a.real_qty,a.material_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(a.material_qty<a.real_qty,a.real_qty-a.material_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-a.material_qty))/SUM(real_qty) AS "综合偏差"
        ,SUM(IF(a.material_qty-a.real_qty>5 AND (a.material_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.material_qty>5 AND (a.real_qty-a.material_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.material_qty)>5 AND ABS(a.real_qty-a.material_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
     from  alg_prd_dev.hzy_linshi_1224a a where 上线前后!='其它' GROUP BY 上线前后,batch_num,area_level;
---
 select    
 上线前后,batch_num,area_level,COUNT(DISTINCT store_code) as 门店数量,SUM(IF(a.material_qty>a.real_qty,a.material_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(a.material_qty<a.real_qty,a.real_qty-a.material_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-a.material_qty))/SUM(real_qty) AS "综合偏差"
        ,SUM(IF(a.material_qty-a.real_qty>5 AND (a.material_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.material_qty>5 AND (a.real_qty-a.material_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.material_qty)>5 AND ABS(a.real_qty-a.material_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
     from  alg_prd_dev.hzy_linshi_1224a a where 上线前后!='其它' GROUP BY 上线前后,batch_num,area_level;


-- 物料看
select parent_category_name,COUNT(1) from(
 select    a.parent_category_name,a.material_code,a.material_name,SUM(IF(a.material_qty>a.real_qty,a.material_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(a.material_qty<a.real_qty,a.real_qty-a.material_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-a.material_qty))/SUM(real_qty) AS "综合偏差"
        ,SUM(IF(a.material_qty-a.real_qty>5 AND (a.material_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.material_qty>5 AND (a.real_qty-a.material_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.material_qty)>5 AND ABS(a.real_qty-a.material_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
     from  alg_prd_dev.hzy_linshi_1224a a where 上线前后!='其它' and
      material_code in (SELECT material_code from(SELECT material_code,COUNT(DISTINCT store_code) as 门店数 from(
select store_code,material_code from alg_prd.ads_algo_material_recommend_check_df where ds >2024121011 GROUP BY store_code,material_code) 
GROUP BY material_code HAVING COUNT(DISTINCT store_code) > 20))
     and not EXISTS 
(SELECT 1 from alg_prd.dwd_dishnew_bom_material_df b where is_type in ('1','2','3') and a.material_code = b.material_code and a.store_code=b.store_code and b.ds=a.adb_time and b.ds>20241001) 
    and 
    material_code in (SELECT material_code
from alg_prd_dev.hzy_linshi_1224a a  
GROUP BY material_code  having AVG(real_qty) > 3)
      GROUP BY a.material_code,a.material_name,a.parent_category_name) where 综合badcase>0.14 GROUP BY parent_category_name;

--
SELECT material_code
from alg_prd_dev.hzy_linshi_1224a a  
GROUP BY material_code  having AVG(real_qty) > 3; 

--
SELECT material_code,COUNT(DISTINCT store_code) as 门店数 from(
select store_code,material_code from alg_prd.ads_algo_material_recommend_check_df where ds >2024121011 GROUP BY store_code,material_code) 
GROUP BY material_code HAVING COUNT(DISTINCT store_code) > 20;

--
SELECT * from alg_prd.dwd_dishnew_bom_material_df where ds = '${bizdate}' and is_type in ('1','2','3');

--
 select    parent_category_name,SUM(IF(a.material_qty>a.real_qty,a.material_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(a.material_qty<a.real_qty,a.real_qty-a.material_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-a.material_qty))/SUM(real_qty) AS "综合偏差"
        ,SUM(IF(a.material_qty-a.real_qty>5 AND (a.material_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.material_qty>5 AND (a.real_qty-a.material_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.material_qty)>5 AND ABS(a.real_qty-a.material_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
     from  alg_prd_dev.hzy_linshi_1224a a where 上线前后!='其它' GROUP BY parent_category_name;

-- 天
-- select store_name,adb_time,SUM(IF(a.material_qty>a.real_qty,a.material_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
--     ,SUM(IF(a.material_qty<a.real_qty,a.real_qty-a.material_qty,0))/SUM(real_qty) AS "负向偏差"
--     ,SUM(ABS(nvl(a.real_qty,0)-a.material_qty))/SUM(nvl(real_qty,0)) AS "综合偏差" 
--         ,SUM(IF(a.material_qty-a.real_qty>5 AND (a.material_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
--     ,SUM(IF(a.real_qty-a.material_qty>5 AND (a.real_qty-a.material_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
--     ,SUM(IF(ABS(a.real_qty-a.material_qty)>5 AND ABS(a.real_qty-a.material_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
--     from  alg_prd_dev.hzy_linshi_1224a a where 上线前后!='其它' and 上线前后='上下后前半个月' and batch_num='第三批' GROUP BY store_name,adb_time;
--

-- 半个月
 select    
 上线前后,batch_num,area_level,status,parent_category_name,COUNT(DISTINCT store_code) as 门店数量,SUM(IF(a.material_qty>a.real_qty,a.material_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(a.material_qty<a.real_qty,a.real_qty-a.material_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-a.material_qty))/SUM(real_qty) AS "综合偏差" 
        ,SUM(IF(a.material_qty-a.real_qty>5 AND (a.material_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.material_qty>5 AND (a.real_qty-a.material_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.material_qty)>5 AND ABS(a.real_qty-a.material_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
    from  alg_prd_dev.hzy_linshi_1224a a where 上线前后!='其它' GROUP BY 上线前后,batch_num,area_level,parent_category_name,status;

---
SELECT *     from  alg_prd_dev.hzy_linshi_1224a a where 上线前后!='其它' and 上线前后='上下后前半个月' and batch_num='第三批' and store_name='定西一店';


--- 桌数预测
select * from alg_prd.ads_forecast_table_evaluation_di where ds='${bizdate}' and model='final';

-- 物料预测 实际预测
drop table if EXISTS hzy_linshi_zs_1224a;
create table hzy_linshi_zs_1224a as 
 SELECT adb_time,a.store_code,nvl(forecast_qty,0) as pred_qty,nvl(real_qty,0) as real_qty,
 b.batch_num,b.start_time,b.end_time,b.status,
    REPLACE(SUBSTR(DATEADD(TO_DATE(b.start_time,'yyyymmdd'),6,'dd'),1,10),'-','') as midtime
    ,if(a.ds<=REPLACE(SUBSTR(DATEADD(TO_DATE(b.start_time,'yyyymmdd'),6,'dd'),1,10),'-',''),'上下后前一周','上下后后续周') as 上线时间分类
    ,if(a.ds>=b.start_time and a.ds<=b.end_time,1,0) as 是否目标时间内
    ,case
        when a.ds>=REPLACE(SUBSTR(DATEADD(TO_DATE(b.start_time,'yyyymmdd'),-13,'dd'),1,10),'-','') and a.ds<b.start_time then '上线前前半个月'
        -- when a.ds>=start_time and a.ds<=b.end_time  and a.ds <= REPLACE(SUBSTR(DATEADD(TO_DATE(b.start_time,'yyyymmdd'),14,'dd'),1,10),'-','') then '上线后'
        -- WHEN a.ds > REPLACE(SUBSTR(DATEADD(TO_DATE(b.start_time,'yyyymmdd'),14,'dd'),1,10),'-','') then 
        -- when a.ds>=start_time and a.ds<=b.end_time  and a.ds <= REPLACE(SUBSTR(DATEADD(TO_DATE(b.start_time,'yyyymmdd'),28,'dd'),1,10),'-','') then '上线后28天'
        when a.ds>=start_time and a.ds<=b.end_time  then '上线后'
        else '其它'
        end as 上线前后
    ,c.city_name,c.area_level
 FROM alg_prd.ads_forecast_table_evaluation_di  a 
 left JOIN (SELECT * from alg_prd_dev.hecha_kaihuo_batch_store where ds = 20241223) b
on a.store_code=b.store_code
left JOIN (select * from cmdm.dim_pub_store_basic where ds=MAX_PT('cmdm.dim_pub_store_basic')) c
on a.store_code=c.store_code
 WHERE a.ds >20240920 and a.model = 'final' and b.store_code is not NULL;
 
 
 --  整体偏差
select  
    COUNT(DISTINCT store_code) as 门店数量 ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(a.pred_qty-a.real_qty>5 AND (a.pred_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>5 AND (a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>5 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
from  alg_prd_dev.hzy_linshi_zs_1224a a WHERE 上线前后!='其它' and status in ('目标门店','对标门店') ;
-- 批次
select  batch_num,
    COUNT(DISTINCT store_code) as 门店数量 ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(a.pred_qty-a.real_qty>5 AND (a.pred_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>5 AND (a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>5 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
from  alg_prd_dev.hzy_linshi_zs_1224a a WHERE 上线前后!='其它' and status in ('目标门店','对标门店') GROUP BY batch_num;


 -- 批次 + 天
 select  batch_num,adb_time,
    COUNT(DISTINCT store_code) as 门店数量 ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(a.pred_qty-a.real_qty>5 AND (a.pred_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>5 AND (a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>5 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
from  alg_prd_dev.hzy_linshi_zs_1224a a WHERE 上线前后!='其它' and status in ('目标门店','对标门店') GROUP BY batch_num,adb_time;
 

 --
select  batch_num,上线前后,
    COUNT(DISTINCT store_code) as 门店数量 ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(a.pred_qty-a.real_qty>5 AND (a.pred_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>5 AND (a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>5 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
from  alg_prd_dev.hzy_linshi_zs_1224a a WHERE 上线前后!='其它' and status in ('目标门店','对标门店') GROUP BY batch_num,上线前后;

--
select  上线前后,
    COUNT(DISTINCT store_code) as 门店数量 ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(a.pred_qty-a.real_qty>5 AND (a.pred_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>5 AND (a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>5 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
from  alg_prd_dev.hzy_linshi_zs_1224a a WHERE 上线前后!='其它' and status in ('目标门店','对标门店') GROUP BY 上线前后;
 
 --
select  
    area_level,COUNT(DISTINCT store_code) as 门店数量 ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(a.pred_qty-a.real_qty>5 AND (a.pred_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>5 AND (a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>5 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
from  alg_prd_dev.hzy_linshi_zs_1224a a WHERE 上线前后!='其它' and status in ('目标门店','对标门店')  
GROUP BY area_level;


---

-- 物料预测 实际预测
drop table if EXISTS hzy_linshi_zs_1224a_qita;
create table hzy_linshi_zs_1224a_qita as 
 SELECT adb_time,a.store_code,nvl(forecast_qty,0) as pred_qty,nvl(real_qty,0) as real_qty,
 b.batch_num,b.start_time,b.end_time,b.status,
    REPLACE(SUBSTR(DATEADD(TO_DATE(b.start_time,'yyyymmdd'),6,'dd'),1,10),'-','') as midtime
    ,if(a.ds<=REPLACE(SUBSTR(DATEADD(TO_DATE(b.start_time,'yyyymmdd'),6,'dd'),1,10),'-',''),'上下后前一周','上下后后续周') as 上线时间分类
    ,if(a.ds>=b.start_time and a.ds<=b.end_time,1,0) as 是否目标时间内
    ,case
        when a.ds>=REPLACE(SUBSTR(DATEADD(TO_DATE(b.start_time,'yyyymmdd'),-13,'dd'),1,10),'-','') and a.ds<b.start_time then '上线前前半个月'
        -- when a.ds>=start_time and a.ds<=b.end_time  and a.ds <= REPLACE(SUBSTR(DATEADD(TO_DATE(b.start_time,'yyyymmdd'),14,'dd'),1,10),'-','') then '上线后'
        -- WHEN a.ds > REPLACE(SUBSTR(DATEADD(TO_DATE(b.start_time,'yyyymmdd'),14,'dd'),1,10),'-','') then 
        -- when a.ds>=start_time and a.ds<=b.end_time  and a.ds <= REPLACE(SUBSTR(DATEADD(TO_DATE(b.start_time,'yyyymmdd'),28,'dd'),1,10),'-','') then '上线后28天'
        when a.ds>=start_time and a.ds<=b.end_time  then '上线后'
        else '其它'
        end as 上线前后
    ,c.city_name,c.area_level
 FROM alg_prd.ads_forecast_table_evaluation_di  a 
 left JOIN (SELECT * from alg_prd_dev.hecha_kaihuo_batch_store where ds = 20241223) b
on a.store_code=b.store_code
left JOIN (select * from cmdm.dim_pub_store_basic where ds=MAX_PT('cmdm.dim_pub_store_basic')) c
on a.store_code=c.store_code
 WHERE a.ds >=20241008 and a.ds<20241223 and a.model = 'final' and b.store_code is NULL and c.store_type='大陆' and 
 a.store_code in (select store_code from  alg_prd.ads_algo_material_recommend_check_df 
WHERE ds = MAX_PT('alg_prd.ads_algo_material_recommend_check_df') and 
store_code not in (SELECT store_code from alg_prd_dev.hecha_kaihuo_batch_store where ds = 20241223)
GROUP BY store_code);
 
 
--  整体偏差
select  
    COUNT(DISTINCT store_code) as 门店数量 ,SUM(IF(a.pred_qty>a.real_qty,a.pred_qty-a.real_qty,0))/SUM(real_qty) AS "正向偏差"
    ,SUM(IF(a.pred_qty<a.real_qty,a.real_qty-a.pred_qty,0))/SUM(real_qty) AS "负向偏差"
    ,SUM(ABS(a.real_qty-a.pred_qty))/SUM(real_qty) AS "综合偏差"
    ,SUM(IF(a.pred_qty-a.real_qty>5 AND (a.pred_qty-a.real_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "正向badcase"
    ,SUM(IF(a.real_qty-a.pred_qty>5 AND (a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "负向badcase"
    ,SUM(IF(ABS(a.real_qty-a.pred_qty)>5 AND ABS(a.real_qty-a.pred_qty)/a.real_qty>0.2,1,0))/COUNT(1) AS "综合badcase"
from  alg_prd_dev.hzy_linshi_zs_1224a_qita a;


--
select store_code from  alg_prd.ads_algo_material_recommend_check_df 
WHERE ds = MAX_PT('alg_prd.ads_algo_material_recommend_check_df') 
GROUP BY store_code;

-----
SELECT material_unit_code,COUNT(1) from(
SELECT
  material_unit_code,material_base_unit_name
 FROM alg_prd.dwd_jxc_scm_stock_material_unit_df
 WHERE ds = '20250426' GROUP BY material_unit_code,material_base_unit_name) GROUP BY material_unit_code;

 ---
WITH  unit AS 
    (SELECT 
        material_unit_code,c.unit_name AS material_unit_name,material_code,unit_denominator ,unit_molecule,material_base_unit_code,b.unit_name 
    FROM 
        alg_prd.dwd_jxc_scm_stock_material_unit_df a 
    LEFT JOIN 
        (SELECT 
            msehi AS unit_code -- 单位编码
            ,MAX(mseht) AS unit_name -- 单位名称
        FROM udi.ods_caiwu_t006a_df 
        WHERE ds = '${bizdate}'
        AND spras = '1'
        GROUP BY msehi
        ) b 
    ON  a.material_base_unit_code = b.unit_code
    LEFT JOIN 
        (SELECT 
            msehi AS unit_code -- 单位编码
            ,MAX(mseht) AS unit_name -- 单位名称
        FROM udi.ods_caiwu_t006a_df 
        WHERE ds = '${bizdate}'
        AND spras = '1'
        GROUP BY msehi
        ) c 
    ON  a.material_unit_code = c.unit_code
    WHERE 
        ds = '${bizdate}'
    )
select material_unit_code from unit GROUP BY material_unit_code;