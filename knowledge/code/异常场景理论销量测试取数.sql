--odps sql 
--********************************************************************--
--创建时间:2025-03-20 15:44:40
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--





with 
eff_date as (SELECT
  category_one_name,
  category_three_name,
  dish_code,
  dish_name,
  ds
 FROM alg_prd_dev.ads_algo_feishu_eff_dish_test
 WHERE ds = '20250623')
 ,
 table1 as (
SELECT
  store_code,
  store_name,
  dish_name,
  dish_unicode,
  standard_name,
  forecast_date,
  date_attribute,
  high_tables,
  low_tables,
  calculate_tables,
  history_high_click,
  history_low_click,
  hist_theory_sales,
  theory_sales,
  ds
 FROM alg_prd_dev.ads_algo_dish_abnormal_theory_sales_df_v2
 WHERE forecast_date = replace(substr(ds,1,8),'','')
 and ds >TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-30,'dd'),'yyyymmdd')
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
and REPLACE(SUBSTR(busi_date,1,10),'-','')>=TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-30,'dd'),'yyyymmdd')
GROUP BY id,a.shop_id,st.store_code,a.shop_name,a.dish_name,a.dish_code,b.dish_unicode,a.dr,
a.sale_quantity,a.shop_table_num,a.dish_id,
a.standard_name,a.unit,busi_date,
REPLACE(SUBSTR(a.busi_date,1,10),'-','')
)
,dish_sale_data as (select shop_id,store_code,shop_name,dish_name,dish_code,dish_unicode,
sum(sale_quantity) as sale_quantity ,shop_table_num,dish_id,
standard_name,unit,busi_date,
sale_date from dish_sale_data1
GROUP BY shop_id,store_code,shop_name,dish_name,dish_code,dish_unicode,
shop_table_num,dish_id,
standard_name,unit,busi_date,
sale_date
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
,dish_code as (
select store_code,dish_code,dish_unicode,standard_name from dish_sale_data
GROUP BY store_code,dish_code,dish_unicode,standard_name
),
fac as (SELECT adb_time,store_code,dish_unicode,forecast_qty,real_qty,ds
            FROM alg_prd.ads_forecast_dish_sale_evaluation_di AS a
                                WHERE ds >= '20250620'
                                AND model = 'final'
                                )
,peak_table_num as (
    select REPLACE(SUBSTR(use_date, 1, 10), '-', '') as use_date,
            shop_id,b.store_code,calculate_tables
    from alg_prd.ods_alg_ieos_marketing_calendar_item_df a
    left join store b
    on a.shop_id =b.pos_store_id
    where ds >= TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-30,'dd'),'yyyymmdd')

    --= MAX_PT('alg_prd.ods_alg_ieos_marketing_calendar_item_df')
    and REPLACE(SUBSTR(use_date, 1, 10), '-', '') = ds
    GROUP BY REPLACE(SUBSTR(use_date, 1, 10), '-', ''),shop_id,b.store_code,calculate_tables
)

,real_table as (
     select store_code,REPLACE(SUBSTR(busi_date, 1, 10), '-', '') as use_date,
 sum(real_qty) as real_table
  from alg_prd.ods_forecast_sale_table_basedata_di
 where ds >= 20250620
  AND store_code = '100728'
 group by store_code,REPLACE(SUBSTR(busi_date, 1, 10), '-', '')
)
,table2 as (
select 
  a.store_code,
  a.store_name,
  a.dish_name,
  a.dish_unicode,
  b.dish_code,
  a.standard_name,
  forecast_date,
  date_attribute,
  high_tables,
  low_tables,
  a.calculate_tables,
  history_high_click,
  history_low_click,
  hist_theory_sales,
  theory_sales,
  c.sale_quantity,
  d.forecast_qty,
  p.real_table
  from table1 a
  left join dish_code b 
  on a.store_code = b.store_code
  and a.dish_unicode = b.dish_unicode
  and a.standard_name = b.standard_name
  left join dish_sale_data c 
  on a.store_code = c.store_code 
  and a.dish_unicode = c.dish_unicode
  and a.forecast_date = c.sale_date
  left join fac d 
  on a.store_code = d.store_code
  and a.dish_unicode = d.dish_unicode
  and a.forecast_date = d.ds
  left join real_table p 
  on a.store_code = p.store_code 
  and a.forecast_date = p.use_date
  GROUP BY   
  a.store_code,
  a.store_name,
  a.dish_name,
  a.dish_unicode,
  b.dish_code,
  a.standard_name,
  forecast_date,
  date_attribute,
  high_tables,
  low_tables,
  a.calculate_tables,
  history_high_click,
  history_low_click,
  hist_theory_sales,
  theory_sales,
  c.sale_quantity,
  d.forecast_qty,
  p.real_table
)
--INSERT OVERWRITE TABLE alg_prd_dev.ads_algo_abnormal_theory_sales_num_v2 PARTITION (ds = '${todayhh}')
 ,
 result as (
    select 
  store_code,
  store_name,
  t.dish_name,
  t.dish_unicode,
  t.dish_code,
  standard_name,
  forecast_date as use_date,
  date_attribute,
  high_tables,
  low_tables,
  calculate_tables,
  history_high_click,
  history_low_click,
  hist_theory_sales,
  theory_sales,
  sale_quantity,
  ceil(forecast_qty) as forecast_qty,
  real_table 
  from table2 t 
where EXISTS (
    select 1 from eff_date b
     where t.dish_code = b.dish_code )
     AND store_name IN (
    '石家庄一店', '杭州四十二店', '秦皇岛二店', '北京二店', '广州六十七店', 
    '珠海一店', '太原二店', '蚌埠一店', '义乌二店', '宁波一店', 
    '深圳新一店', '郑州四十一店', '昆明七店', '杭州十九店', '南阳一店', 
    '开封三店', '南宁三店', '石家庄四店', '合肥三店', '广州二店', 
    '菏泽二店', '北京四十七店', '沧州一店', '长春二店', '三亚三店', 
    '厦门三店', '新乡二店', '杭州八店', '银川一店', '湛江一店', 
    '佛山一店', '晋中一店', '杭州二十六店', '芜湖一店', '包头一店', 
    '兰州三店', '南宁二店', '唐山一店', '长治一店', '西安十店', 
    '榆林二店', '哈尔滨二店', '淮安一店', '兰州二店', '长沙三十二店', 
    '广州三十二店', '上海一百店', '东莞一店', '北京六店', '北京十六店'
 )

)
SELECT store_code,store_name,
        round(NULLIF(SUM(abs(hist_theory_sales - sale_quantity)), 0) / NULLIF(SUM(sale_quantity), 0),4) AS 使用高低峰桌数的偏差,
        round(NULLIF(SUM(abs(theory_sales - sale_quantity)), 0) / NULLIF(SUM(sale_quantity), 0),4) AS 使用预测桌数的偏差,
        round(NULLIF(SUM(abs(forecast_qty - sale_quantity)), 0) / NULLIF(SUM(sale_quantity), 0),4) AS 原菜品预测的偏差
        --NULLIF(SUM(abs(calculate_tables - real_table)), 0) / NULLIF(SUM(real_table), 0) AS 预测桌数的偏差
        FROM result 
        GROUP BY store_code,store_name
;





 CREATE TABLE IF NOT EXISTS alg_prd_dev.ads_algo_abnormal_theory_sales_num_v2(
            store_code STRING COMMENT '门店编码',
            store_name STRING COMMENT '门店名称',
            dish_name STRING COMMENT '菜品名称',
            dish_unicode STRING COMMENT '菜品短编码',
            dish_code STRING COMMENT '菜品编码',
            standard_name string COMMENT '菜品规格',
            use_date STRING COMMENT '计算日期',     
            date_attribute STRING COMMENT '日期属性',
            high_tables DOUBLE COMMENT '高峰桌数',
            low_tables DOUBLE COMMENT '低峰桌数',
            calculate_tables DOUBLE COMMENT '预测桌数',
            history_high_click DOUBLE COMMENT '历史高峰点击率',
            history_low_click DOUBLE COMMENT '历史低峰点击率',
            hist_theory_sales DOUBLE COMMENT '历史桌数均值理论销量',
            theory_sales DOUBLE COMMENT '当天预测理论销量',
            sale_quantity DOUBLE COMMENT '当天实际销量',
            forecast_qty double COMMENT '预测数量',
            real_table double COMMENT '实际桌数'
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('columnar.nested.type'='true',
	 'comment'='异常场景理论销量');



