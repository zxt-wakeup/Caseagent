--odps sql 
--********************************************************************--
--创建时间:2026-06-10 13:59:31
--创建者:吴兴宇-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

-- 过去14天高低峰销售出库(库存流水)
-- 鲜牛肉对应菜的过去14天高低峰动促优惠额（动促明细表里鲜切肉对应的菜）
-- 过去14天高低峰订货
-- 昨日订货、昨日销量、昨日菜品促销数

-- 历史订货
with
order_item AS 
(
    SELECT  t.order_code
            ,t.customer_code
            ,t.delivery_date
            ,t.create_time
            ,t.unit_no
            ,t.unit_name
            ,t.last_modifier_time
            ,t.sap_product_code
            ,product_name
            ,SUM(t.total_real_ship_num) AS total_real_ship_num_sum
            ,sum(total_amount) as total_amount
    FROM    (
                SELECT  b.order_code
                        ,b.customer_code
                        ,b.delivery_date
                        ,b.create_time
                        ,a.unit_no
                        ,a.unit_name
                        ,a.last_modifier_time
                        ,a.sap_product_code
                        ,a.product_name
                        ,a.real_ship_num AS total_real_ship_num
                        ,total_amount
                FROM    (
                            SELECT  order_code
                                    ,sap_product_code
                                    ,SUM(NVL(real_ship_num,order_num)) AS real_ship_num
                                    ,unit_no
                                    ,unit_name
                                    ,last_modifier_time
                                    ,product_name
                                    ,total_amount
                            FROM    udi.ods_supc_gyl_t_hi_order_item_hh_df
                            WHERE   ds = '${today}'
                            AND     hh = 9
                            and     item_status <> 'cancel'
                            GROUP BY order_code
                                     ,sap_product_code
                                     ,unit_no
                                     ,unit_name
                                     ,last_modifier_time
                                     ,product_name
                                     ,total_amount
                        ) a
                INNER JOIN  (
                                SELECT  order_code
                                        ,customer_code
                                        ,delivery_date
                                        ,create_time
                                FROM    udi.ods_supc_gyl_t_hi_order_hh_df
                                WHERE   ds = '${today}'
                                AND     hh = 9
                                AND     order_status <> 'cancel'
                                AND     create_time <= delivery_date
                            ) b
                ON      a.order_code = b.order_code
                WHERE   REPLACE(SUBSTR(b.create_time,1,10),'-','') >= '${today_14}'
                and REPLACE(SUBSTR(b.create_time,1,10),'-','') <= '${today-1}'
            ) t
    GROUP BY t.order_code
             ,t.customer_code
             ,t.delivery_date
             ,t.create_time
             ,t.unit_no
             ,t.unit_name
             ,t.last_modifier_time
             ,t.sap_product_code
             ,product_name
)
,unit_data AS 
(
    SELECT  DISTINCT material_code -- 物料编码
            ,material_name -- 物料名称
            ,material_base_unit_code -- 物料基本单位
            ,material_base_unit_name
            ,material_unit_code -- 物料开货单位编码
            ,unit_denominator -- 开货单位转基本单位分母
            ,unit_molecule -- 开货单位转基本单位分子
    FROM    alg_prd.dwd_jxc_scm_stock_material_unit_df t1
    WHERE   ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
)
,store as (
select 
    store_code,
    store_name,
    pos_store_id,
    sap_store_id,
    customer_code
    from argo_2.ads_algo_gyl_base_organization_day_df
    where ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
)
,real_order AS 
(
    -- 做单位处理
    SELECT  t1.order_code
            ,t1.customer_code
            ,REPLACE(SUBSTR(t1.delivery_date,1,10),'-','') AS delivery_date
            ,REPLACE(SUBSTR(t1.create_time,1,10),'-','') AS create_time
            ,t1.unit_no
            ,t1.unit_name
            ,t1.last_modifier_time
            ,t2.material_base_unit_code
            ,t2.material_base_unit_name
            ,t1.product_name
            ,t1.total_real_ship_num_sum as open_num
            ,t1.sap_product_code AS material_code --,t1.total_real_ship_num_sum
            ,CAST(NVL(t2.unit_molecule / t2.unit_denominator,0) AS DOUBLE) AS standard_quantity --转基本单位的理论规格
            ,CAST(NVL(t1.total_real_ship_num_sum * t2.unit_molecule / t2.unit_denominator,0) AS DOUBLE) AS real_order
            ,t1.total_amount
            ,t3.store_code
            ,t3.store_name
            ,t3.pos_store_id
    FROM    order_item t1 -- 明细表
    LEFT JOIN unit_data t2
    ON      t1.sap_product_code = t2.material_code
    AND     t1.unit_no = t2.material_unit_code
    LEFT JOIN store t3
    ON      t1.customer_code = t3.customer_code
    WHERE   t1.total_real_ship_num_sum > 0
)
-- 实际订货
,real_order1 as (
select pos_store_id,store_code,store_name,material_code,product_name,sum(real_order) as real_order,material_base_unit_code,material_base_unit_name,create_time from real_order
where material_code = '1000538'
and store_name in (  select store_name from 
argo_2.src_feishu_argo_mid_store_df
where ds = MAX_PT('argo_2.src_feishu_argo_mid_store_df')
and store_name like "%北京%")  
GROUP BY pos_store_id,store_code,store_name,material_code,product_name,material_base_unit_code,material_base_unit_name,create_time
)

,

marketing_calendar AS (
    SELECT  REPLACE(SUBSTR(use_date, 1, 10), '-', '') AS use_date
           ,date_attribute
    FROM argo_2.ads_alg_ieos_marketing_calendar_df
    WHERE ds = MAX_PT('argo_2.ads_alg_ieos_marketing_calendar_df')
),

real_order_with_calendar AS (
    SELECT  r.pos_store_id
           ,r.store_code
           ,r.store_name
           ,r.material_code
           ,r.product_name
           ,r.create_time
           ,r.real_order
           ,r.material_base_unit_code
           ,r.material_base_unit_name
           ,c.date_attribute
    FROM real_order1 r
    LEFT JOIN marketing_calendar c
           ON r.create_time = c.use_date
)
,avg_order as (
SELECT  store_code
        ,pos_store_id
       ,store_name
       ,material_code
       ,product_name
       ,AVG(CASE WHEN date_attribute = 1 THEN real_order END) AS high_peak_avg_real_order
       ,AVG(CASE WHEN date_attribute = 2 THEN real_order END) AS low_peak_avg_real_order
       ,COUNT(DISTINCT CASE WHEN date_attribute = 1 THEN create_time END) AS high_peak_days,
COUNT(DISTINCT CASE WHEN date_attribute = 2 THEN create_time END) AS low_peak_days

FROM real_order_with_calendar
GROUP BY store_code
        ,pos_store_id
        ,store_name
        ,material_code
        ,product_name
)


-- 库存流水

, sales as (
SELECT shop_id,shop_name,
         material_code,
         IF(CAST(SUBSTR(change_time, 12, 2) AS BIGINT) >= 8,
            TO_CHAR(change_time, 'yyyymmdd'),
            TO_CHAR(DATEADD(change_time, -1, 'dd'), 'yyyymmdd')) AS busi_date,
         ABS(ROUND(SUM(NVL(change_amount, 0)), 2)) AS sale_quantity
    FROM udi.ods_chain_scm_material_change_record_df a
   WHERE ds = MAX_PT("udi.ods_chain_scm_material_change_record_df")
     AND change_type = 'REDUCE_SALE'
     AND change_time > TO_DATE('${today_14}', 'yyyymmdd')
     AND material_code = '1000538'
and shop_name in (select store_name from 
argo_2.src_feishu_argo_mid_store_df
where ds = MAX_PT('argo_2.src_feishu_argo_mid_store_df')
and store_name like "%北京%")  
   GROUP BY shop_id,shop_name,
            material_code,
            IF(CAST(SUBSTR(change_time, 12, 2) AS BIGINT) >= 8,
               TO_CHAR(change_time, 'yyyymmdd'),
               TO_CHAR(DATEADD(change_time, -1, 'dd'), 'yyyymmdd'))
)
,


sales_with_calendar AS (
    SELECT  s.shop_id
           ,s.shop_name
           ,s.material_code
           ,s.busi_date
           ,s.sale_quantity
           ,c.date_attribute
    FROM sales s
    LEFT JOIN marketing_calendar c
           ON s.busi_date = c.use_date
)
,avg_sales as (
SELECT  shop_id
       ,shop_name
       ,material_code
       ,AVG(CASE WHEN date_attribute = 1 THEN sale_quantity END) AS high_peak_avg_sale_quantity
       ,AVG(CASE WHEN date_attribute = 2 THEN sale_quantity END) AS low_peak_avg_sale_quantity
       ,COUNT(DISTINCT CASE WHEN date_attribute = 1 THEN busi_date END) AS high_peak_days
       ,COUNT(DISTINCT CASE WHEN date_attribute = 2 THEN busi_date END) AS low_peak_days
FROM sales_with_calendar
GROUP BY shop_id
        ,shop_name
        ,material_code
)

-- 动促优惠额
,dish_sale_task_raw as (
    select busi_date
            ,store_code
            ,store_name
            ,standard_name
            ,dish_code
            ,dish_unicode
            ,dish_price
            ,task_price 
            ,sale_quantity as task_sales_quantity
            , nvl((dish_price - task_price) * sale_quantity,0) as task_sale_money
            -- ,ori_sale_money
            -- ,real_dish_quantity
            -- ,complete_quantity
            -- ,adjust_reason
    from edw_prd.dwt_trd_dish_sale_task_shop_di
    where ds >= '${today_14}'
    and busi_date = ds
    and dr = 'N'
    AND dish_type_parent_name = "鲜切牛肉"
    and sale_quantity > 0 
    and store_name in (select store_name from 
argo_2.src_feishu_argo_mid_store_df
where ds = MAX_PT('argo_2.src_feishu_argo_mid_store_df')
and store_name like "%北京%")  
)
,

dish_sale_task AS (
    SELECT  busi_date
           ,store_code
           ,store_name
           ,SUM(task_sales_quantity) AS task_sales_quantity
           ,SUM(task_sale_money) AS task_sale_money
    FROM dish_sale_task_raw
    GROUP BY busi_date
            ,store_code
            ,store_name
),

 
dish_sale_task_with_calendar AS (
    SELECT  t.busi_date
           ,t.store_code
           ,t.store_name
           ,t.task_sales_quantity
           ,t.task_sale_money
           ,c.date_attribute
    FROM dish_sale_task t
    LEFT JOIN marketing_calendar c
           ON t.busi_date = c.use_date
),
avg_discount as (
SELECT  store_code
       ,store_name
       ,AVG(CASE WHEN date_attribute = 1 THEN task_sales_quantity END) AS high_peak_avg_task_sales_quantity
       ,AVG(CASE WHEN date_attribute = 2 THEN task_sales_quantity END) AS low_peak_avg_task_sales_quantity
       ,AVG(CASE WHEN date_attribute = 1 THEN task_sale_money END) AS high_peak_avg_task_sale_money
       ,AVG(CASE WHEN date_attribute = 2 THEN task_sale_money END) AS low_peak_avg_task_sale_money
       ,COUNT(DISTINCT CASE WHEN date_attribute = 1 THEN busi_date END) AS high_peak_days
       ,COUNT(DISTINCT CASE WHEN date_attribute = 2 THEN busi_date END) AS low_peak_days
FROM dish_sale_task_with_calendar
GROUP BY store_code
        ,store_name
)
,real_table as (
    SELECT 
        a.store_code
        ,b.store_name
        ,sum(real_qty) as real_qty, a.ds                                           
    FROM     
        alg_prd.ods_forecast_sale_table_basedata_di a      
    inner JOIN argo_2.ads_algo_gyl_base_organization_day_df b
       ON a.store_code = b.store_code
      AND b.ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
      and b.store_name in (select store_name from 
argo_2.src_feishu_argo_mid_store_df
where ds = MAX_PT('argo_2.src_feishu_argo_mid_store_df')
and store_name like "%北京%")                      
    WHERE    
        a.ds = ${bizdate}
    GROUP BY         a.store_code
        ,b.store_name, a.ds    
)
,fore_table as (
    SELECT  a.store_code
       ,b.store_name
       ,SUM(a.forecast_qty) AS forecast_qty
       ,a.ds AS forecast_date
       ,2 AS rn
FROM alg_prd.ads_forecast_table_evaluation_di a
inner JOIN argo_2.ads_algo_gyl_base_organization_day_df b
       ON a.store_code = b.store_code
      AND b.ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
      and b.store_name in (select store_name from 
argo_2.src_feishu_argo_mid_store_df
where ds = MAX_PT('argo_2.src_feishu_argo_mid_store_df')
and store_name like "%北京%")
WHERE a.ds >= '${bizdate}'
  AND a.ds = '${today+1}'
  AND a.model = 'final'
GROUP BY a.store_code
        ,b.store_name
        ,a.ds
)
INSERT OVERWRITE TABLE argo_2.ads_argo_cut_beef_check_field_df PARTITION(ds='${today}')
select 
        a.store_code
        ,a.pos_store_id
       ,a.store_name
       ,a.material_code
       ,a.product_name as material_name
       ,round(high_peak_avg_real_order,2) as high_avg_order
       ,round(low_peak_avg_real_order,2) as low_avg_order
       ,ROUND(high_peak_avg_sale_quantity,2) as high_avg_sales
       ,ROUND(low_peak_avg_sale_quantity,2) as low_avg_sales
       ,ROUND(high_peak_avg_task_sales_quantity,2) as high_avg_dis_quantity
       ,ROUND(low_peak_avg_task_sales_quantity,2) as low_avg_dis_quantity
       ,ROUND(high_peak_avg_task_sale_money,2) as high_avg_dis_money
       ,ROUND(low_peak_avg_task_sale_money,2) as low_avg_dis_money
       ,d.real_order as yesterday_order
       ,e.sale_quantity as yesterday_sales
       ,round(f.task_sales_quantity,0) as yesterday_dis_quantity
       ,g.real_qty as yesterday_real_table
       ,h.forecast_qty
from avg_order a 
left join avg_sales b 
on a.pos_store_id = b.shop_id
and a.material_code = b.material_code
left join avg_discount c 
on a.store_code = c.store_code
left join (
    select pos_store_id,store_code,store_name,material_code,product_name, real_order from real_order1
    where create_time = '${today-1}'
) d 
on a.pos_store_id = d.pos_store_id
and a.material_code = d.material_code
left join (
    select shop_id,shop_name,material_code,busi_date,sale_quantity from sales
    where busi_date = '${today-1}'
) e 
on a.pos_store_id = e.shop_id
and a.material_code = e.material_code
left join (
    select  busi_date,store_code,store_name,task_sales_quantity from dish_sale_task
    where busi_date = '${today-1}'
) f 
on a.store_code = f.store_code
left join real_table g 
on a.store_code = g.store_code
left join fore_table h 
on a.store_code = h.store_code

;


-- CREATE TABLE IF NOT EXISTS argo_2.ads_argo_cut_beef_check_field_df (
--      store_code STRING COMMENT '门店编码',
--      pos_store_id STRING COMMENT 'POS门店ID',
--      store_name STRING COMMENT '门店名称',
--      material_code STRING COMMENT '物料编码',
--      material_name STRING COMMENT '物料名称',
--      high_avg_order DECIMAL(38,2) COMMENT '高峰日均实际订货量',
--      low_avg_order DECIMAL(38,2) COMMENT '低峰日均实际订货量',
--      high_avg_sales DECIMAL(38,2) COMMENT '高峰日均实际销量',
--      low_avg_sales DECIMAL(38,2) COMMENT '低峰日均实际销量',
--      high_avg_dis_quantity DECIMAL(38,2) COMMENT '高峰日均促销数量',
--      low_avg_dis_quantity DECIMAL(38,2) COMMENT '低峰日均促销数量',
--      high_avg_dis_money DECIMAL(38,2) COMMENT '高峰日均动促优惠金额',
--      low_avg_dis_money DECIMAL(38,2) COMMENT '低峰日均动促优惠金额',
--      yesterday_order DECIMAL(38,2) COMMENT '昨日实际订货量',
--      yesterday_sales DECIMAL(38,2) COMMENT '昨日实际销量',
--      yesterday_dis_quantity DECIMAL(38,2) COMMENT '昨日动促数量',
--      yesterday_real_table DECIMAL(38,2) COMMENT '昨日营业桌数',
--      forecast_qty DECIMAL(38,2) COMMENT '明日预测桌数'
-- )
-- PARTITIONED BY (ds STRING)
-- STORED AS aliorc
-- TBLPROPERTIES (
--      'columnar.nested.type' = 'true',
--      'comment' = '鲜切牛肉高低峰销量核查字段'
-- )
-- LIFECYCLE 3650;



 