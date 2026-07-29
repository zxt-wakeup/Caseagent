--odps sql 
--********************************************************************--
--创建时间:2026-03-27 14:00:03
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;




with table2 as (
SELECT
  a.id,
  a.material_group_id AS material_replace_code,
  a.material_id,
  b.group_code,
  b.group_name,
  a.sap_unit_name,
  a.sap_unit_code,
  a.material_code,
  a.material_name,
  a.ds
 FROM alg_prd.src_jxc_scm_material_group_relation_df a
 left join 
 (select *
from alg_prd.src_jxc_scm_material_group_df
where ds= MAX_PT('alg_prd.src_jxc_scm_material_group_df')
and dr = 'N') b
on a.material_group_id=b.id
 WHERE a.ds = MAX_PT('alg_prd.src_jxc_scm_material_group_relation_df')
 and a.dr='N'
)
-- 智能开货物料集
,table22 as (
    select store_name,material_code from (
select store_name,material_code,material_replace_code,group_name from (
select store_name,a.material_name,a.material_code
,nvl(b.material_replace_code,a.material_code) as material_replace_code,b.group_name
from argo_2.dwd_algo_material_recommend_check_df a 
left join table2 b
on a.material_code=b.material_code
where a.ds >= 20260309
and a.store_name not
in ('北京新四十三店','北京六十一店','深圳十五店','深圳二十六店','深圳十九店','深圳六十二店','深圳三十六店','深圳三十八店','深圳五店'
    ,'北京二十二店','北京七十五店','北京四十五店','北京新五十店','深圳二十三店','深圳五十七店','北京八十三店')
)
GROUP BY store_name,material_replace_code,group_name,material_code
    )
    GROUP BY store_name,material_code
)

--分母 开货物料数
,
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
            ,total_amount1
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
                            WHERE   ds = 20260325
                            AND     hh = 12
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
                                WHERE   ds = 20260325
                                AND     hh = 12
                                AND     order_status <> 'cancel'
                                AND     create_time <= delivery_date
                            ) b
                ON      a.order_code = b.order_code
                WHERE   REPLACE(SUBSTR(b.create_time,1,10),'-','') >= 20260317
                AND  REPLACE(SUBSTR(b.create_time,1,10),'-','') <= 20260323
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
    date_str
FROM (
    SELECT 
        a.customer_code,
        a.sap_product_code AS material_code,
        product_name,
        pos_store_id,
        store_name,
        total_amount,
        total_amount1,
        REPLACE(REPLACE(SUBSTR(create_time,1,10),'-',''),' ','') AS date_str
    FROM order_item a 
    LEFT JOIN store b 
        ON a.customer_code = b.customer_code
    WHERE REPLACE(REPLACE(SUBSTR(create_time,1,10),'-',''),' ','') > '20260220'
      AND store_name IN (
          SELECT DISTINCT store_name
          FROM argo_2.ads_algo_material_recommend_check_df
          WHERE ds > 2026032011
      )
      AND store_name not IN ('北京新四十三店','北京六十一店','深圳十五店','深圳二十六店','深圳十九店','深圳六十二店','深圳三十六店','深圳三十八店','深圳五店'
    ,'北京二十二店','北京七十五店','北京四十五店','北京新五十店','深圳二十三店','深圳五十七店','北京八十三店')
) t
GROUP BY store_name, material_code, product_name,total_amount,date_str
)
select store_name from table1
group by store_name
;

SELECT
    COUNT(1) AS table1_total_cnt,
    SUM(CASE WHEN b.store_name IS NOT NULL THEN 1 ELSE 0 END) AS match_cnt,
    SUM(CASE WHEN b.store_name IS NULL THEN 1 ELSE 0 END) AS unmatch_cnt
FROM table1 a
LEFT JOIN table22 b
    ON a.store_name = b.store_name
   AND a.material_code = b.material_code
;
,


