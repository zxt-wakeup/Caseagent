--odps sql 
--********************************************************************--
--创建时间:2026-03-11 16:34:47
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

-- 沽清
select SUM(cnt) from (
 select store_name,COUNT(1) as cnt from (
select store_name,dish_code,adb_time from (
select store_name,dish_code,adb_time
    FROM uds.ads_itm_sell_out_increase_di
    WHERE ds >= 20260305
    and ds <= 20260311
    and adb_time>=20260305
    and adb_time<=20260311
    -- and store_name in ('北京新四十三店')
    and store_name not in
    ('北京新四十三店','北京六十一店','深圳十五店','深圳二十六店','深圳十九店','深圳六十二店','深圳三十六店','深圳三十八店','深圳五店'
    ,'北京二十二店','北京七十五店','北京四十五店','北京新五十店','深圳二十三店','深圳五十七店','北京八十三店')
)
group by store_name,dish_code,adb_time
)
group by store_name
)

    


;
select sum(dish_cnt) from (
SELECT a.ds,a.store_name,COUNT(DISTINCT a.dish_code) AS dish_cnt
FROM st_dish_code_10  AS a
group by a.ds,a.store_name
)

;



-- 周转天数



;

WITH 
table2 as (
select store_name,shop_id,a.material_code,
parent_category_name,inventory,reduce_sale_out
from argo_2.dwd_algo_seal_stock_all_index_df a
--from alg_prd.ads_seal_stock_all_index_di
where ds >= 20260305
and ds <= 20260311
and reduce_sale_out <> 0
and is_recommend = 1
and store_name  in    
    ('北京新四十三店','北京六十一店','深圳十五店','深圳二十六店','深圳十九店','深圳六十二店','深圳三十六店','深圳三十八店','深圳五店'
    ,'北京二十二店','北京七十五店','北京四十五店','北京新五十店','深圳二十三店','深圳五十七店','北京八十三店')
and    NOT  EXISTS(SELECT 1 
            FROM argo_2.src_scm_material_configuration_item_df AS xlt
            WHERE xlt.ds = MAX_PT('argo_2.src_scm_material_configuration_item_df')
              AND a.material_code = xlt.material_code
              AND xlt.dr = 'N' and xlt.config_type = 'LABEL'
              AND xlt.config_value = 'WASTAGE'
            )

)
select 
sum(inventory)/sum(reduce_sale_out) as 周转 from table2;
group by parent_category_name;

---
-- 12-18 : ('北京新四十三店','北京六十一店','深圳十五店','深圳二十六店','深圳十九店','深圳六十二店','深圳三十六店','深圳三十八店','深圳五店'
--     ,'北京二十二店','北京七十五店','北京四十五店','北京新五十店','深圳二十三店','深圳五十七店','北京八十八店','北京八十三店','北京十一店','北京新五店',
--     '深圳九店','深圳六十七店','深圳三十五店','深圳三十一店','深圳四十二店')


WITH table1 AS (
    SELECT 
        shop_id,
        shop_name,
        material_code,
        material_name,
        TO_DATE(SUBSTR(change_time, 1, 10)) AS change_date
    FROM udi.ods_chain_scm_material_change_record_df a
    WHERE a.ds = MAX_PT('udi.ods_chain_scm_material_change_record_df')
      AND a.change_time >= TO_DATE('${today03}', 'yyyymmdd')
      and a.change_time <= TO_DATE('${today09}', 'yyyymmdd')
      AND a.change_type = 'ADD_ORDER_GOODS'
      AND a.shop_name  not IN   ('北京新四十三店','北京六十一店','深圳十五店','深圳二十六店','深圳十九店','深圳六十二店','深圳三十六店','深圳三十八店','深圳五店'
    ,'北京二十二店','北京七十五店','北京四十五店','北京新五十店','深圳二十三店','深圳五十七店','北京八十三店')
    --   AND EXISTS (
    --       SELECT 1
    --       FROM argo_2.ads_algo_material_recommend_check_df b
    --       WHERE b.ds = MAX_PT('argo_2.ads_algo_material_recommend_check_df')
    --         AND b.shop_id = a.shop_id
    --         AND b.material_code = a.material_code
    --   )
)
select COUNT(1) from table1;




---分子  智能开货物料数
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
select count(1) from (
select store_name,material_replace_code,group_name from (
select store_name,a.material_name,parent_category_name,a.material_code,nvl(a.material_replace_code,a.material_code) as material_replace_code,b.group_name
from argo_2.ads_algo_material_recommend_check_df a 
left join table2 b
on a.material_replace_code=b.material_replace_code
where a.ds >= 2026022011
and a.store_name  in ('北京新四十三店','北京六十一店','深圳十五店','深圳二十六店','深圳十九店','深圳六十二店','深圳三十六店','深圳三十八店','深圳五店'
    ,'北京二十二店','北京七十五店','北京四十五店','北京新五十店','深圳二十三店','深圳五十七店','北京八十三店')
)
GROUP BY store_name,material_replace_code,group_name
)
;
--分母 可开货物料数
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
                FROM    (
                            SELECT  order_code
                                    ,sap_product_code
                                    ,SUM(NVL(real_ship_num,order_num)) AS real_ship_num
                                    ,unit_no
                                    ,unit_name
                                    ,last_modifier_time
                                    ,product_name
                            FROM    udi.ods_supc_gyl_t_hi_order_item_hh_df
                            WHERE   ds = 20260319
                            AND     hh = 12
                            and     item_status <> 'cancel'
                            GROUP BY order_code
                                     ,sap_product_code
                                     ,unit_no
                                     ,unit_name
                                     ,last_modifier_time
                                     ,product_name
                        ) a
                INNER JOIN  (
                                SELECT  order_code
                                        ,customer_code
                                        ,delivery_date
                                        ,create_time
                                FROM    udi.ods_supc_gyl_t_hi_order_hh_df
                                WHERE   ds = 20260319
                                AND     hh = 12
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
    COUNT(1) AS num
FROM (
    SELECT 
        a.customer_code,
        a.sap_product_code AS material_code,
        product_name,
        pos_store_id,
        store_name,
        REPLACE(REPLACE(SUBSTR(create_time,1,10),'-',''),' ','') AS date_str
    FROM order_item a 
    LEFT JOIN store b 
        ON a.customer_code = b.customer_code
    WHERE REPLACE(REPLACE(SUBSTR(create_time,1,10),'-',''),' ','') > '20260220'
      AND store_name IN (
          SELECT DISTINCT store_name
          FROM argo_2.ads_algo_material_recommend_check_df
          WHERE ds > 2026022011
      )
      AND store_name IN ('北京新四十三店','北京六十一店','深圳十五店','深圳二十六店','深圳十九店','深圳六十二店','深圳三十六店','深圳三十八店','深圳五店'
    ,'北京二十二店','北京七十五店','北京四十五店','北京新五十店','深圳二十三店','深圳五十七店','北京八十三店')
) t
GROUP BY store_name, material_code, product_name
)

,
table2 as (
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
--,table2 as (
-- select store_name,material_replace_code,sum(num) from (
    select count(1) from (

      select   store_name,material_replace_code from (
select 
store_name,
a.material_code,nvl(material_replace_code,a.material_code) as material_replace_code,product_name,group_name,
num
from table1 a 
left join table2 b 
    on a.material_code = b.material_code
    )
    group by store_name,material_replace_code
    )
    ;



-- 自动化率
----近一周数据

---自动化率
WITH tb AS (
    SELECT
  adb_time AS 开货日期,
  area AS 区域名称,
  parent_category_id AS 品类编码,
  parent_category_name AS 品类名称,
  sales_warning.store_code AS 门店编码,
  store_name AS 门店名称,
  sales_warning.material_code AS 物料编码,
  material_name AS 物料名称,
  material_qty AS 物料预测销量,
  mat_qty AS 物料实际销量,
  dish_for_qty AS 菜品预测销量,
  dish_real_qty AS 菜品实际销量,
  ql_qty AS 销售物料数量,
  gq_qty AS 沽清物料数量,
  top2 AS 连续2天高估店品,
  low2 AS 连续2天低估店品,
  algo_yy AS 运营采纳量,
  algo_st AS 门店采纳量,
  yy_st AS 门店采纳运营,
  zs - yy_st AS 门店修改量,
  zs AS 推荐量
 FROM alg_prd.ads_jxc_inventory_sales_warning_v2_df AS sales_warning
WHERE ds >= 20251201
  AND store_name not IN ('北京新四十三店','北京六十一店','深圳十五店','深圳二十六店','深圳十九店','深圳六十二店','深圳三十六店','深圳三十八店','深圳五店'
    ,'北京二十二店','北京七十五店','北京四十五店','北京新五十店','深圳二十三店','深圳五十七店','北京八十三店')
  AND  adb_time >= 20260310
  AND  adb_time <= 20260316
)
--按门店
SELECT SUM(门店修改量) AS 门店采纳量
FROM tb  
;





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
                FROM    (
                            SELECT  order_code
                                    ,sap_product_code
                                    ,SUM(NVL(real_ship_num,order_num)) AS real_ship_num
                                    ,unit_no
                                    ,unit_name
                                    ,last_modifier_time
                                    ,product_name
                            FROM    udi.ods_supc_gyl_t_hi_order_item_hh_df
                            WHERE   ds = 20260319
                            AND     hh = 12
                            and     item_status <> 'cancel'
                            GROUP BY order_code
                                     ,sap_product_code
                                     ,unit_no
                                     ,unit_name
                                     ,last_modifier_time
                                     ,product_name
                        ) a
                INNER JOIN  (
                                SELECT  order_code
                                        ,customer_code
                                        ,delivery_date
                                        ,create_time
                                FROM    udi.ods_supc_gyl_t_hi_order_hh_df
                                WHERE   ds = 20260319
                                AND     hh = 12
                                AND     order_status <> 'cancel'
                                AND     create_time <= delivery_date
                            ) b
                ON      a.order_code = b.order_code
                WHERE   REPLACE(SUBSTR(b.create_time,1,10),'-','') >= 20260310
                AND  REPLACE(SUBSTR(b.create_time,1,10),'-','') <= 20260316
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
    COUNT(1) AS num
FROM (
    SELECT 
        a.customer_code,
        a.sap_product_code AS material_code,
        product_name,
        pos_store_id,
        store_name,
        REPLACE(REPLACE(SUBSTR(create_time,1,10),'-',''),' ','') AS date_str
    FROM order_item a 
    LEFT JOIN store b 
        ON a.customer_code = b.customer_code
      AND store_name IN (
          SELECT DISTINCT store_name
          FROM argo_2.ads_algo_material_recommend_check_df
          WHERE ds > 2026022011
      )

) t
GROUP BY store_name, material_code, product_name
)
select sum(num) from table1
where   store_name not IN ('北京新四十三店','北京六十一店','深圳十五店','深圳二十六店','深圳十九店','深圳六十二店','深圳三十六店','深圳三十八店','深圳五店'
    ,'北京二十二店','北京七十五店','北京四十五店','北京新五十店','深圳二十三店','深圳五十七店','北京八十三店');