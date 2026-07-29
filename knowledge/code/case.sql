--odps sql 
--********************************************************************--
--创建时间:2025-11-27 19:37:58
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
table1 as (
SELECT 门店名称,实际沽清是否剔除 FROM argo_2_dev.gyl_store
                WHERE   实际沽清是否剔除 IN ('否','仅剔除果蔬')
)
,
table2 as (
select store_name,shop_id,material_code,
parent_category_name,inventory,reduce_sale_out
from argo_2.dwd_algo_seal_stock_all_index_df
--from alg_prd.ads_seal_stock_all_index_di
where ds >= 20260207
and ds <= 20260228
and reduce_sale_out <> 0
and is_recommend = 1
and store_name  in ('北京新四十三店','北京六十一店','深圳十五店','深圳二十六店','深圳十九店','深圳六十二店','深圳三十六店','深圳三十八店','深圳五店'
)
-- and parent_category_name <>'杂货'
-- and parent_category_name <> '手作饮品类'
)
,
table3 as (
SELECT t2.store_name,t2.material_code,t2.parent_category_name,   
    CASE 
        WHEN t2.inventory < 0 THEN 0 
        ELSE t2.inventory 
    END AS inventory,
    reduce_sale_out
FROM table2 t2
JOIN table1 t1 ON t2.store_name = t1.门店名称
WHERE (t1.实际沽清是否剔除 = '否') 
   OR (t1.实际沽清是否剔除 = '仅剔除果蔬' AND t2.parent_category_name != '果蔬')
)
select parent_category_name,sum(inventory)/sum(reduce_sale_out) as 周转
from table3
group by parent_category_name

;




with st_mat AS (
    SELECT x.pos_store_id AS shop_id,-----开货配置店物料
        x.material_code
    FROM (
        ---单独配置物料
        SELECT
            a.shop_id AS pos_store_id,
            a.material_code
        FROM
            argo_2.src_jxc_scm_open_goods_shop_material_df a
        WHERE a.ds = MAX_PT('argo_2.src_jxc_scm_open_goods_shop_material_df')
            and a.deleted = 0 
        UNION
        ----配置物料分类
        SELECT
            c.shop_id,
            d.material_code
        FROM(
            select *
            from argo_2.src_jxc_scm_open_goods_shop_category_df
            where ds = MAX_PT('argo_2.src_jxc_scm_open_goods_shop_category_df')
                and deleted = 0 
                and type = 0 
         ) c
        INNER JOIN argo_2.src_jxc_scm_material_category_rel_df d 
        ON c.category_id = d.category_id 
            AND d.ds = MAX_PT('argo_2.src_jxc_scm_material_category_rel_df')   
    ) X
    WHERE NOT EXISTS (
        SELECT
            1 
        FROM argo_2.src_jxc_scm_open_goods_shop_material_df y
        WHERE
            x.pos_store_id = y.shop_id 
            AND x.material_code = y.material_code 
            AND y.black_list_status = 1 
            AND y.deleted = 0 
            AND y.ds = MAX_PT('argo_2.src_jxc_scm_open_goods_shop_material_df')
    ) 
    GROUP BY
        x.pos_store_id,
        x.material_code
)
,table1 as (
select  a.shop_id,a.material_code,c.store_name,nvl(material_replace_code,a.material_code) as material_replace_code
from    st_mat a 
left join (
    SELECT  material_code
            ,MAX(material_group_id) AS material_replace_code
    FROM    argo_2.src_jxc_scm_material_group_relation_df
    WHERE   ds = MAX_PT('argo_2.src_jxc_scm_material_group_relation_df')
    AND     dr = 'N'
    GROUP BY material_code) b 
    on a.material_code = b.material_code
left join (
    select pos_store_id,store_name
    from argo_2.ads_algo_gyl_base_organization_day_df
    where ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
) c 
on a.shop_id = c.pos_store_id
)




select store_name,COUNT(1) from (
select store_name,material_replace_code from (
select shop_id,store_name,material_code,material_replace_code
from table1 
where   store_name in ('北京新四十三店','北京六十一店','深圳十五店','深圳二十六店','深圳十九店','深圳六十二店','深圳三十六店','深圳三十八店','深圳五店'
) 
)
group by store_name,material_replace_code
)
GROUP BY store_name
;


with table as (
select pos_store_id,material_code from argo_2.dwd_jxc_scm_store_material_order_freq_hf
where ds = MAX_PT('argo_2.dwd_jxc_scm_store_material_order_freq_hf')
)
,table1 as (
select  a.pos_store_id,a.material_code,c.store_name,nvl(material_replace_code,a.material_code) as material_replace_code,b.material_name
,d.parent_category_name
from    table a 
left join (
    SELECT  material_code
            ,MAX(material_group_id) AS material_replace_code
            ,material_name
    FROM    argo_2.src_jxc_scm_material_group_relation_df
    WHERE   ds = MAX_PT('argo_2.src_jxc_scm_material_group_relation_df')
    AND     dr = 'N'
    GROUP BY material_code,material_name) b 
    on a.material_code = b.material_code
left join (
    select pos_store_id,store_name
    from argo_2.ads_algo_gyl_base_organization_day_df
    where ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
) c 
on a.pos_store_id = c.pos_store_id
left join (
    select * from argo_2.src_jxc_scm_material_category_rel_df
    where ds = MAX_PT('argo_2.src_jxc_scm_material_category_rel_df')
) d 
on a.material_code = d.material_code
)

select * from table1
where store_name = '北京新四十三店'


;
select store_name,COUNT(1) from (
select store_name,material_replace_code from (
select pos_store_id,store_name,material_code,material_replace_code
from table1 
where   store_name in ('北京新四十三店','北京六十一店','深圳十五店','深圳二十六店','深圳十九店','深圳六十二店','深圳三十六店','深圳三十八店','深圳五店'
) 
)
group by store_name,material_replace_code
)
GROUP BY store_name

;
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

select store_name,material_code,material_name,material_replace_code,group_name from (
select store_name,a.material_name,parent_category_name,a.material_code,nvl(a.material_replace_code,a.material_code) as material_replace_code,b.group_name
from argo_2.ads_algo_material_recommend_check_df a 
left join table2 b
on a.material_replace_code=b.material_replace_code
where a.ds = 2026030511
and a.store_name in ('北京新四十三店','北京六十一店','深圳十五店','深圳二十六店',
'深圳十九店','深圳六十二店','深圳三十六店','深圳三十八店','深圳五店')
)
GROUP BY store_name,material_code,material_name,material_replace_code,group_name



;





--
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
                            WHERE   ds = 20260306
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
                                WHERE   ds = 20260306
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
select store_name,material_code,product_name,count(1) as num from (
select a.customer_code,a.sap_product_code as material_code,product_name,pos_store_id,store_name, 
REPLACE(REPLACE(SUBSTR(create_time,1,10),'-',''),' ','')
from order_item a 
left join store b on a.customer_code = b.customer_code
where REPLACE(REPLACE(SUBSTR(create_time,1,10),'-',''),' ','') >20260204
and store_name in ('北京新四十三店','北京六十一店','深圳十五店','深圳二十六店',
'深圳十九店','深圳六十二店','深圳三十六店','深圳三十八店','深圳五店')
)
GROUP BY store_name,material_code,product_name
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
select 
store_name,
a.material_code,nvl(material_replace_code,a.material_code) as material_replace_code,product_name,group_name,
num
from table1 a 
left join table2 b 
    on a.material_code = b.material_code
;
-- )
-- GROUP BY store_name,material_replace_code


;