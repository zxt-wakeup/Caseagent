--odps sql 
--********************************************************************--
--创建时间:2025-08-26 16:19:15
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

with table1 as (
SELECT
  store_code,
  store_name,
  dish_code,
  dish_unicode,
  dish_name,
  high_click as high_click_rate,
  low_click as low_click_rate,
  forecast_date as use_date,
  calculate_tables,
  dish_fore_num as fac_num,
  ds
 FROM alg_prd_dev.ads_algo_guqing_theory_sales_df
 WHERE ds >= '20250901' 
 and forecast_date = ds 
)

,dish_sale_data as (
    select a.shop_id,st.store_code,a.shop_name,a.dish_name,a.dish_code,b.dish_unicode,
a.sale_quantity,a.shop_table_num,a.dish_id,
a.standard_name,a.unit,busi_date,
REPLACE(SUBSTR(a.busi_date,1,10),'-','') as sale_date
from udi.ods_pos_rep_dish_sale_shop_df a
JOIN cmdm.dim_pub_store_basic AS st 
  ON a.shop_id = st.pos_store_id
 AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
 left join (
     select * --dish_id,dish_unicode
     from cmdm.dim_itm_dish
     where ds=max_pt('cmdm.dim_itm_dish')
     ) b
     on a.dish_id = b.dish_id
     and a.standard_name =b.standard_name
where a.ds = '${today-1}'--MAX_PT('udi.ods_pos_rep_dish_sale_shop_df')
and REPLACE(SUBSTR(busi_date,1,10),'-','')>TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-30,'dd'),'yyyymmdd')

)
-- select * from dish_sale_data
-- where shop_name = '合肥三店';
-- and dish_unicode = '1011542';

,real_table as (select store_code,sale_date,shop_table_num as real_table
from dish_sale_data
GROUP BY store_code,sale_date,shop_table_num
)
,fac as (SELECT adb_time,store_code,dish_unicode,forecast_qty,real_qty,ds
            FROM alg_prd.ads_forecast_dish_sale_evaluation_di AS a
                                WHERE ds >= '20250825'
                                AND model = 'final'
                                )
,
final_date as (
select   a.store_code,
  store_name,
  a.dish_code,
  a.dish_unicode,
  a.dish_name,
  high_click_rate,
  low_click_rate,
  use_date,
  calculate_tables,
  fac_num,
 b.sale_quantity,b.shop_table_num,forecast_qty
  from table1 a
  left join dish_sale_data b
  on a.dish_unicode = b.dish_unicode
   and a.store_code = b.store_code
   and a.use_date = b.sale_date
left join fac f 
on a.store_code = f.store_code
and a.dish_unicode = f.dish_unicode
and a.use_date = f.adb_time

   GROUP BY a.store_code,
  store_name,
  a.dish_code,
  a.dish_unicode,
  a.dish_name,
  high_click_rate,
  low_click_rate,
  use_date,
  calculate_tables,
  fac_num,
 b.sale_quantity,b.shop_table_num,forecast_qty
)
,guqing as
(select adb_time,store_code,store_name,dish_code,dish_name,create_time,cancle_time
from uds.ads_itm_sell_out_increase_di
where ds >= TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-25,'dd'),'yyyymmdd')
GROUP BY adb_time,store_code,store_name,dish_code,dish_name,create_time,cancle_time
)
,peak_dates as (
    select 
        REPLACE(SUBSTR(use_date, 1, 10), '-', '') as use_date
        ,date_attribute,festival_holiday
    from alg_prd.ads_alg_ieos_marketing_calendar_df
    where ds='${today}'
)
,rqt as (
select f.store_code,
  f.store_name,
  f.dish_code,
  f.dish_unicode,
  f.dish_name,
  high_click_rate,
  low_click_rate,
  f.use_date,
  calculate_tables,
  fac_num,
 nvl(f.sale_quantity,0) as sale_quantity, forecast_qty,f.shop_table_num,date_attribute,festival_holiday,r.real_table
  from final_date f 
  left join peak_dates p
    on f.use_date = p.use_date
left join real_table r
    on f.store_code = r.store_code
   AND f.use_date = r.sale_date
where not EXISTS (select 1 from guqing g
where f.use_date = g.adb_time
and f.store_code = g.store_code
and f.dish_code = g.dish_code)

)

SELECT 
    -- 计算综合偏差
    ROUND(NULLIF(SUM(ABS(fac_num - sale_quantity)), 0) / NULLIF(SUM(sale_quantity), 0), 4) AS 理论销量偏差,
    ROUND(NULLIF(SUM(ABS(forecast_qty - sale_quantity)), 0) / NULLIF(SUM(sale_quantity), 0), 4) AS 原菜品预测的偏差,
    ROUND(NULLIF(SUM(ABS(real_table - calculate_tables)), 0) / NULLIF(SUM(real_table), 0), 4) AS 桌数预测,
    -- 计算正向偏差 (fac_num > sale_quantity)
    ROUND(NULLIF(SUM(CASE WHEN forecast_qty > sale_quantity THEN (forecast_qty - sale_quantity) ELSE 0 END), 0) / 
          NULLIF(SUM(sale_quantity), 0), 4) AS 预测正向偏差,
    
    -- 计算负向偏差 (fac_num < sale_quantity)
    ROUND(NULLIF(SUM(CASE WHEN forecast_qty < sale_quantity THEN (sale_quantity - forecast_qty) ELSE 0 END), 0) / 
          NULLIF(SUM(sale_quantity), 0), 4) AS 预测负向偏差,

              -- 计算正向偏差 (fac_num > sale_quantity)
    ROUND(NULLIF(SUM(CASE WHEN fac_num > sale_quantity THEN (fac_num - sale_quantity) ELSE 0 END), 0) / 
          NULLIF(SUM(sale_quantity), 0), 4) AS 理论销量正向偏差,
    
    -- 计算负向偏差 (fac_num < sale_quantity)
    ROUND(NULLIF(SUM(CASE WHEN fac_num < sale_quantity THEN (sale_quantity - fac_num) ELSE 0 END), 0) / 
          NULLIF(SUM(sale_quantity), 0), 4) AS 理论销量负向偏差
    
FROM rqt 
WHERE sale_quantity>0 and forecast_qty IS NOT NULL and festival_holiday is null and real_table is not null;

INSERT OVERWRITE TABLE alg_prd_dev.ads_algo_guqing_theory_sales_num_df PARTITION (ds = '${today}')
select 
    store_code,
    store_name,
    dish_code,
    dish_unicode,
    dish_name,
    high_click_rate,
    low_click_rate,
    use_date,
    calculate_tables,
    fac_num,
    sale_quantity,
    forecast_qty,
    real_table
    
from rqt;





;


 CREATE TABLE IF NOT EXISTS alg_prd_dev.ads_algo_guqing_theory_sales_num_df(
            store_code STRING COMMENT '门店编码',
            store_name STRING COMMENT '门店名称',
            dish_code STRING COMMENT '菜品编码',
            dish_unicode STRING COMMENT '菜品短编码',
            dish_name STRING COMMENT '菜品名称',
            high_click_rate DOUBLE COMMENT '历史高峰点击率',
            low_click_rate DOUBLE COMMENT '历史低峰点击率',
            use_date STRING COMMENT '计算日期',    
            calculate_tables DOUBLE COMMENT '预测桌数',
            fac_num DOUBLE COMMENT '当天理论销量',
            sale_quantity DOUBLE COMMENT '当天实际销量',
            forecast_qty double COMMENT '预测数量',
            shop_table_num double COMMENT '实际桌数'    
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('columnar.nested.type'='true',
	 'comment'='沽清场景理论销量');







;