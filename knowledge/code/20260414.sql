with table1 as (
select store_name,material_code,sum(recommendnum_1) from (
select a.data_id,store_name,material_code,b.recommendnum_1
from argo_2.dwd_algo_seal_stock_all_index_df a 
left join (
    select data_id,recommendnum_1
    from argo_2.dwd_algo_material_recommend_check_df
    where ds >= '20260301'
) b 
on a.data_id = b.data_id
where ds >= '20260301'
and ds<= '20260331'
and store_name in ('深圳二十三店','深圳五十七店','深圳二十六店','深圳六十二店','深圳五店','深圳三十八店','深圳三十六店','深圳十五店','深圳十九店')
and recommendnum<> 0 
and recommendnum = real_order
)
GROUP BY store_name,material_code
)

SELECT store_code,dish_code,dish_unicode
FROM cmdm.dim_itm_dish 
where ds = MAX_PT('cmdm.dim_itm_dish')

select a.data_id,store_name,material_code,b.recommendnum_1
from argo_2.dwd_algo_seal_stock_all_index_df a 
left join (
    select data_id,recommendnum_1
    from argo_2.dwd_algo_material_recommend_check_df
    where ds >= '20260301'
) b 
on a.data_id = b.data_id
where ds >= '20260301'
and ds<= '20260331'
and store_name in ('深圳二十三店','深圳五十七店','深圳二十六店','深圳六十二店','深圳五店','深圳三十八店','深圳三十六店','深圳十五店','深圳十九店')
and recommendnum<> 0 
and recommendnum = real_order

select a.data_id,store_name,material_code,recommendnum,real_order
from argo_2.dwd_algo_seal_stock_all_index_df a 
where ds = '20260302'
and store_name in ('深圳二十三店','深圳五十七店','深圳二十六店','深圳六十二店','深圳五店','深圳三十八店','深圳三十六店','深圳十五店','深圳十九店')
--and recommendnum<> 0 
and recommendnum = real_order
;

 select *
    from argo_2.ads_algo_material_recommend_check_df
    where ds >= '2026030111'
    AND data_id = 'eda9f87b-f704-43a9-a897-147055c1dcc3'



select ds,COUNT(1) from (
    select store_name,material_code,recommendnum_1,ds
    from alg_prd.ads_algo_material_recommend_check_df
    where SUBSTR(ds,1,10) >= '2026010711'
    and SUBSTR(ds,1,10) <= '2026013111'
    and store_name in ('深圳二十三店','深圳五十七店','深圳二十六店','深圳六十二店','深圳五店','深圳三十八店','深圳三十六店','深圳十五店','深圳十九店')
    and SUBSTR(ds,1,10) like '%11'
    and ds like '%old'
    UNION
    select store_name,material_code,recommendnum_1,ds
    from alg_prd.ads_algo_material_recommend_check_df
    where ds >= '2025110111'
    and ds <= '2026010711'
    and store_name in ('深圳二十三店','深圳五十七店','深圳二十六店','深圳六十二店','深圳五店','深圳三十八店','深圳三十六店','深圳十五店','深圳十九店')
    and ds like '%11'
)
group by ds
--------------------------------------

with table1 as (
select store_name,material_code,sum(recommendnum_1) as recommendnum from (
    select store_name,material_code,recommendnum_1
    from agro_2.dwd_algo_material_recommend_check_df
    where ds >= '2026030111'
    and ds <= '2026033111'
    and store_name in ('深圳二十三店','深圳五十七店','深圳二十六店','深圳六十二店','深圳五店','深圳三十八店','深圳三十六店','深圳十五店','深圳十九店')
    and ds like '%11'
)
group by store_name,material_code
)
,table2 as ( select shop_name,material_code,sum(abs(change_amount)) as change_amount from (
select shop_name,material_code,change_amount
FROM udi.ods_chain_scm_material_change_record_df a 
WHERE a.ds = MAX_PT("udi.ods_chain_scm_material_change_record_df")
AND a.change_time >= TO_DATE('20260301', 'yyyymmdd')
AND a.change_time <= TO_DATE('20260331', 'yyyymmdd')
and change_type = 'REDUCE_SALE'
)
group by shop_name,material_code
)
,table3 as (
select store_name,a.material_code,recommendnum,change_amount,recommendnum-change_amount as diff
from table1 a
left join table2 b on a.store_name = b.shop_name and a.material_code = b.material_code
)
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
                            AND     hh = ${hour}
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
                                AND     hh = ${hour}
                                AND     order_status <> 'cancel'
                                AND     create_time <= delivery_date
                            ) b
                ON      a.order_code = b.order_code
                WHERE   REPLACE(SUBSTR(b.create_time,1,10),'-','') >= '20260301'
                and REPLACE(SUBSTR(b.create_time,1,10),'-','') <= '20260331'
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
    where ds = '${todayhh}'
)
,real_order1 AS 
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
,table4 as (
select material_code,sum(total_amount)/sum(real_order) as real_order_rate ,SUM(real_order) AS real_order
from real_order1 
where store_name in ('深圳二十三店','深圳五十七店','深圳二十六店','深圳六十二店','深圳五店','深圳三十八店','深圳三十六店','深圳十五店','深圳十九店')
group by material_code
)
select SUM(real_order),SUM(change_amount),SUM(real_order*real_order_rate)-SUM(change_amount*real_order_rate)
from (
select a.store_name,a.material_code,diff*real_order_rate as money,real_order_rate,change_amount,real_order
from table3 a
join table4 b 
on a.material_code = b.material_code
where diff >0
and a.material_code in (
    select material_code from argo_2_dev.src_feishu_argo_material_df
    where ds = MAX_PT('argo_2_dev.src_feishu_argo_material_df')
)
)
;