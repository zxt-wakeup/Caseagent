--odps sql 
--********************************************************************--
--创建时间:2026-04-20 16:08:20
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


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
            ,total_amount
            ,SUM(t.total_real_ship_num) AS total_real_ship_num_sum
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
                        ,a.total_amount
                        ,a.total_amount1
                        ,a.real_ship_num AS total_real_ship_num
                FROM    (
                            SELECT  order_code
                                    ,sap_product_code
                                    ,SUM(NVL(real_ship_num,order_num)) AS real_ship_num
                                    ,unit_no
                                    ,unit_name
                                    ,last_modifier_time
                                    ,product_name
                                    ,total_amount
                                    ,order_num*price as total_amount1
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
                                     ,order_num*price
                        ) a
                INNER JOIN  (
                                SELECT  order_code
                                        ,customer_code
                                        ,delivery_date
                                        ,create_time
                                FROM    udi.ods_supc_gyl_t_hi_order_hh_df
                                WHERE   ds ='${today}'
                                AND     hh = 9
                                AND     order_status <> 'cancel'
                                AND     create_time <= delivery_date
                            ) b
                ON      a.order_code = b.order_code
                -- WHERE   REPLACE(SUBSTR(b.delivery_date,1,10),'-','') = '${today}'
            ) t
    GROUP BY t.order_code
             ,t.customer_code
             ,t.delivery_date
             ,t.create_time
             ,t.unit_no
             ,t.unit_name
             ,t.last_modifier_time
             ,t.sap_product_code
             ,total_amount
             ,total_amount1
             ,product_name
)
,
store as (
select 
    store_code,
    store_name,
    pos_store_id,
    sap_store_id,
    customer_code
    from argo_2.ads_algo_gyl_base_organization_day_df
    where ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
)
,table1 as (
SELECT 
    store_name,
    material_code,
    product_name,
    total_amount,
    pos_store_id
FROM (
    SELECT 
        a.customer_code,
        a.sap_product_code AS material_code,
        product_name,
        pos_store_id,
        store_name,
        total_amount,
        REPLACE(REPLACE(SUBSTR(create_time,1,10),'-',''),' ','') AS date_str
    FROM order_item a 
    LEFT JOIN store b 
        ON a.customer_code = b.customer_code
    WHERE REPLACE(REPLACE(SUBSTR(create_time,1,10),'-',''),' ','') >= '${today-30}'
      AND store_name IN (
          SELECT DISTINCT store_name
          FROM argo_2.ads_algo_material_recommend_check_df
          WHERE ds > '${today-30}11'
      )
      AND store_name not IN (select store_name from 
argo_2.src_feishu_argo_mid_store_df
where ds = MAX_PT('argo_2.src_feishu_argo_mid_store_df')
and flag = '是')
) t
GROUP BY store_name, material_code, product_name,total_amount,pos_store_id
)
, t1 AS (
    SELECT
        pos_store_id,
        store_name,
        material_code,
        total_amount
    FROM table1
),
t2 AS (
    SELECT DISTINCT
        pos_store_id,
        material_code
    FROM argo_2.dwd_dish_status_df
    WHERE ds = '20260419'
    and is_sale = 'Y'
    and is_delete = 'N'
)

SELECT
    SUM(t1.total_amount) AS total_amount_all,
    SUM(CASE WHEN t2.pos_store_id IS NOT NULL THEN t1.total_amount ELSE 0 END) AS total_amount_in_t2,
    SUM(CASE WHEN t2.pos_store_id IS NULL THEN t1.total_amount ELSE 0 END) AS total_amount_not_in_t2
FROM t1
LEFT JOIN t2
    ON t1.pos_store_id = t2.pos_store_id
   AND t1.material_code = t2.material_code
;









;
select pos_store_id,store_name,material_code,total_amount from table1
;


SELECT
  store_code,
  material_code,
  dish_unicode,
  is_sale,
  is_delete,
  pos_store_id,
  ds
 FROM argo_2.dwd_dish_status_df
 WHERE ds = '20260419' 



 ;

           SELECT DISTINCT store_name
          FROM argo_2.ads_algo_material_recommend_check_df
          WHERE ds > '${today-30}11'
      AND store_name not IN (select store_name from 
argo_2.src_feishu_argo_mid_store_df
where ds = MAX_PT('argo_2.src_feishu_argo_mid_store_df')
and flag = '是')