

with table1 as (
select store_code,store_name,dish_code,dish_name,dish_unicode,forecast_date,date_attribute,
high_peak,low_peak,dish_peak_value,ds 
from alg_prd.ads_algo_newdish_theory_sales_ds
where ds >TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-30,'dd'),'yyyymmdd')
and forecast_date = replace(substr(ds,1,8),'','')
and replace(substr(ds,9,10),'','')='10'
)
,up_time as (
    select dish_updown_type,
    updown_time,
        REPLACE(SUBSTR(updown_time,1,10),'-','') as updown_time1, 
    store_code,store_name,
    dish_code,dish_name,
    material_code,ds
    from alg_prd.ads_open_dish_off_di
where ds >TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-45,'dd'),'yyyymmdd')
AND dish_updown_type='门店上架'
and replace(substr(ds,9,10),'','')='08'
--and process_type = '审核通过'
and parent_category_name <> '酒水'
and REPLACE(SUBSTR(updown_time,1,10),'-','') < '${today}'
)
,dish_sale_data1 as (
    select id,a.shop_id,st.store_code,a.shop_name,a.dish_name,a.dish_code,b.dish_unicode,a.dr,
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
where a.ds = '${today_1}'
and a.dr = 'N'
--a.ds = MAX_PT('udi.ods_pos_rep_dish_sale_shop_df')
and REPLACE(SUBSTR(busi_date,1,10),'-','')>TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-30,'dd'),'yyyymmdd')
GROUP BY id,a.shop_id,st.store_code,a.shop_name,a.dish_name,a.dish_code,b.dish_unicode,a.dr,
a.sale_quantity,a.shop_table_num,a.dish_id,
a.standard_name,a.unit,busi_date,
REPLACE(SUBSTR(a.busi_date,1,10),'-','')
)
,sale_num as (select shop_id,store_code,shop_name,dish_name,dish_code,dish_unicode,
sum(sale_quantity) as sale_quantity ,shop_table_num,dish_id,
standard_name,unit,busi_date,
sale_date from dish_sale_data1
GROUP BY shop_id,store_code,shop_name,dish_name,dish_code,dish_unicode,
shop_table_num,dish_id,
standard_name,unit,busi_date,
sale_date
)

,
fac as (SELECT store_code,dish_unicode,forecast_qty,real_qty,ds
            FROM alg_prd.ads_forecast_dish_sale_evaluation_di AS a
                                WHERE ds >= '20250528'
                                AND model = 'final'
                                )
,
st as 
(select store_code,dish_unicode,standard_name from sale_num
GROUP BY store_code,dish_unicode,standard_name
),
result as (

select 
c.updown_time,
a.store_code,
a.store_name,
a.dish_code,
a.dish_name,
a.dish_unicode,
a.forecast_date as use_date,
a.date_attribute,
a.high_peak,
a.low_peak,
a.dish_peak_value,
b.sale_quantity,
st.standard_name,
fac.forecast_qty
from table1 a 
left join sale_num b
on a.store_code = b.store_code 
and a.dish_unicode = b.dish_unicode
and a.forecast_date = b.sale_date

left join up_time c 
on a.store_code = c.store_code
and a.dish_code = c.dish_code
left join st 
on a.store_code = st.store_code
and a.dish_unicode = st.dish_unicode
left join fac 
on a.store_code = fac.store_code
and a.dish_unicode = fac.dish_unicode
and a.forecast_date = fac.ds

    GROUP BY c.updown_time,
a.store_code,
a.store_name,
a.dish_code,
a.dish_name,
a.dish_unicode,
a.forecast_date,
a.date_attribute,
a.high_peak,
a.low_peak,
a.dish_peak_value,
b.sale_quantity,
st.standard_name,
fac.forecast_qty

)
,store AS 
(
SELECT 
        a.store_code,a.store_name,a.pos_store_id,
        NVL(s.sap_new_code,a.sap_store_id) AS sap_store_id
        ,code AS customer_code
        ,a.city_name
    FROM 
        cmdm.dim_pub_store_basic a 
    LEFT JOIN udi.manual_feishu_jm_store_mapping AS s
           ON s.lose_date IS NULL
          AND a.store_code = s.store_old_code
    LEFT JOIN 
        (SELECT code,sap_code
        FROM udi.ods_supc_gyl_t_base_organization_hh_df 
        WHERE  ds = MAX_PT('udi.ods_supc_gyl_t_base_organization_hh_df')
        AND hh = (SELECT MAX(CAST(hh AS int)) FROM udi.ods_supc_gyl_t_base_organization_hh_df WHERE ds = MAX_PT('udi.ods_supc_gyl_t_base_organization_hh_df')) 
        ) b 
    ON NVL(s.sap_new_code,a.sap_store_id) = sap_code
    WHERE 
        ds = MAX_PT('cmdm.dim_pub_store_basic')
)
,peak_table_num as (
    select REPLACE(SUBSTR(use_date, 1, 10), '-', '') as use_date,
            shop_id,b.store_code,calculate_tables
    from alg_prd.ods_alg_ieos_marketing_calendar_item_df a
    left join store b
    on a.shop_id =b.pos_store_id
    where ds = MAX_PT('alg_prd.ods_alg_ieos_marketing_calendar_item_df')
    --and REPLACE(SUBSTR(use_date, 1, 10), '-', '') >= '${today}'
    GROUP BY REPLACE(SUBSTR(use_date, 1, 10), '-', ''),shop_id,b.store_code,calculate_tables
)


,result1 as (
SELECT
  updown_time,
  r.store_code,
  store_name,
  dish_code,
  dish_name,
  dish_unicode,
  high_peak,
  low_peak,
  r.use_date,
  dish_peak_value,
  nvl(sale_quantity,0) as sale_quantity,
  standard_name,
  forecast_qty,
  b.calculate_tables
 FROM result r
 left join peak_table_num b 
 on r.store_code = b.store_code
 and r.use_date =b.use_date
 )
 ,table11 as (select updown_time,
 store_code,store_name,dish_code,  dish_name,
  dish_unicode,REPLACE(SUBSTR(updown_time,1,10),'-','') as use_date,standard_name

 from result
 GROUP BY updown_time,
 store_code,store_name,dish_code,  dish_name,
  dish_unicode,REPLACE(SUBSTR(updown_time,1,10),'-',''),standard_name
  )
    ,result2 as (
select updown_time,
r.store_code,
r.store_name,
r.dish_code,
r.dish_name,
r.dish_unicode,
  '0' as high_peak,
  '0' as low_peak,
r.use_date,
'0' as dish_peak_value,
sn.sale_quantity,
r.standard_name,
fac.forecast_qty,
b.calculate_tables
from table11 r
left join sale_num sn
on r.store_code = sn.store_code 
and r.dish_unicode = sn.dish_unicode
and REPLACE(SUBSTR(updown_time,1,10),'-','') = sn.sale_date
 left join fac 
on r.store_code = fac.store_code
and r.dish_unicode = fac.dish_unicode
and REPLACE(SUBSTR(updown_time,1,10),'-','') = fac.ds
   left join peak_table_num b 
 on r.store_code = b.store_code
 and r.use_date =b.use_date
    )

INSERT OVERWRITE TABLE alg_prd_dev.ads_algo_dish_new_theory_sales_num_wxy0624 PARTITION (ds = '${todayhh}')
select 
  updown_time,
  store_code,
  store_name,
  dish_code,
  dish_name,
  dish_unicode,
  high_peak,
  low_peak,
  use_date,
  dish_peak_value,
    sale_quantity,
  standard_name,
  forecast_qty,
  calculate_tables
  from result1 
  union all 
  select 
updown_time,
store_code,
store_name,
dish_code,
dish_name,
dish_unicode,
CAST(high_peak AS DOUBLE) as high_peak,
CAST(low_peak AS DOUBLE) as low_peak,
use_date,
CAST(dish_peak_value AS DOUBLE) as dish_peak_value,
sale_quantity,
standard_name,
forecast_qty,
calculate_tables

from result2;


 CREATE TABLE IF NOT EXISTS alg_prd_dev.ads_algo_dish_new_theory_sales_num_wxy0624(
	updown_time STRING COMMENT '上架时间',
	 store_code STRING COMMENT '门店编码',
	 store_name STRING COMMENT '门店名称',
	 dish_code STRING COMMENT '菜品编码',
	 dish_name STRING COMMENT '菜品名称',
	 dish_unicode STRING COMMENT '菜品短编码',
	 high_peak DOUBLE COMMENT '高峰理论销量',
	 low_peak DOUBLE COMMENT '低峰理论销量',
	 use_date STRING COMMENT '计算日期',
	 dish_peak_value DOUBLE COMMENT '当天理论销量',
	 sale_quantity DOUBLE COMMENT '当天实际销量',
	 standard_name string COMMENT '菜品规格',
	 forecast_qty double COMMENT '预测数量',
     calculate_tables double COMMENT '预测桌数'
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('columnar.nested.type'='true',
	 'comment'='新品理论销量');






select * from alg_prd_dev.ads_algo_dish_new_theory_sales_num_wxy0624
where ds = MAX_PT('alg_prd_dev.ads_algo_dish_new_theory_sales_num_wxy0624')
and store_code = '121000'
and dish_code = '90005189';