drop table if EXISTS hzy_linshi_zs_0118a;
create table hzy_linshi_zs_0118a as 
with table1 as (
    select ds,store_code from alg_prd.ads_material_recommend_num_di 
        WHERE ds>=20241201  and NVL(GET_JSON_OBJECT(calc_log,'$.order_type'),"") !='成品菜'
        and store_code in (SELECT store_code from hzy_linshi_kaihuo_1223a) GROUP BY ds,store_code
),
table2 as (
    select ds,COUNT(1) as store_num from table1 GROUP BY ds
)
SELECT a.adb_time,c.store_name,a.store_code,b.store_num,sum(nvl(forecast_qty,0)) as pred_qty,sum(nvl(real_qty,0)) as real_qty
 FROM alg_prd.ads_forecast_table_evaluation_di  a 
left JOIN (select * from cmdm.dim_pub_store_basic where ds=MAX_PT('cmdm.dim_pub_store_basic')) c
on a.store_code=c.store_code
left JOIN table2 b on a.ds=b.ds
 WHERE a.ds >=20241201 and a.model = 'final' and 
 EXISTS (select 1 from table1 b where b.ds=a.ds and b.store_code=a.store_code)
 GROUP BY a.adb_time,c.store_name,a.store_code,b.store_num;

---
SELECT * FROM hzy_linshi_zs_0118a WHERE  store_name = '北京十九店';

----
select *  FROM alg_prd.ads_forecast_table_evaluation_di  a  
where adb_time='20241203' and ds>20241201 and store_code='100668';
---
SELECT COUNT(1) FROM edw_prd.dws_mbr_pos_bill_di 
where ds= '20241203' and store_code='100668' and ;

--
select ds,store_code from ads_material_recommend_num_di WHERE ds>=20241201 GROUP BY ds,store_code;

select ds,COUNT(1) from (select ds,store_code from alg_prd.ads_material_recommend_num_di 
        WHERE ds>=20241201  and NVL(GET_JSON_OBJECT(calc_log,'$.order_type'),"") !='成品菜'
        and store_code in (SELECT store_code from hzy_linshi_kaihuo_1223a) GROUP BY ds,store_code
) GROUP BY ds;

 --
 SELECT
  adb_time,ds
 FROM alg_prd.ads_forecast_table_evaluation_di
 WHERE ds > '20250101' 
 AND model = 'final' GROUP BY adb_time,ds;



 --
 select order_type,COUNT(1) from alg_prd.ads_algo_material_recommend_check_df where ds = 2025011811 GROUP BY order_type;

 --
SELECT adb_time,store_num FROM hzy_linshi_zs_0118a GROUP BY adb_time,store_num;