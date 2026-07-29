--odps sql 
--********************************************************************--
--创建时间:2026-04-14 17:50:13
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
select store_name,material_code,sum(recommendnum_1) as recommendnum from (
    select store_name,material_code,recommendnum_1
    from 
    --alg_prd.ads_algo_material_recommend_check_df
    argo_2.dwd_algo_material_recommend_check_df
    where ds >= '2026010711'
    and ds <= '${today31}11'
    and store_name in ('深圳二十三店','深圳五十七店','深圳二十六店','深圳六十二店','深圳五店','深圳三十八店','深圳三十六店','深圳十五店','深圳十九店')
    --and store_name IN ('深圳二十三店','深圳五十七店','深圳六十七店','深圳二十八店','深圳九店','深圳三十五店','深圳四十二店','深圳三十一店','深圳三店','深圳三十七店','深圳十七店','深圳三十三店','深圳七店','深圳四十店','深圳十八店','深圳十四店','深圳新一店','深圳八店','深圳五十一店','深圳二十一店','深圳二十七店','深圳五十三店','深圳七十一店','深圳十二店','深圳六十九店','深圳三十二店','深圳二十店','深圳六十六店','深圳二十四店')
    and ds like '%11'
    and parent_category_name in ('果蔬','保鲜')
)
group by store_name,material_code
)
,
ma as (
    select shop_name,material_code
    FROM udi.ods_chain_scm_material_change_record_df a 
WHERE a.ds = MAX_PT("udi.ods_chain_scm_material_change_record_df")
AND a.change_time >= TO_DATE('20251101', 'yyyymmdd')
AND a.change_time <= TO_DATE('20260131', 'yyyymmdd')
and change_type in ('REDUCE_SALE')
AND change_amount<0
and shop_name in ('深圳二十三店','深圳五十七店','深圳二十六店','深圳六十二店','深圳五店','深圳三十八店','深圳三十六店','深圳十五店','深圳十九店')
--and shop_name IN ('深圳二十三店','深圳五十七店','深圳六十七店','深圳二十八店','深圳九店','深圳三十五店','深圳四十二店','深圳三十一店','深圳三店','深圳三十七店','深圳十七店','深圳三十三店','深圳七店','深圳四十店','深圳十八店','深圳十四店','深圳新一店','深圳八店','深圳五十一店','深圳二十一店','深圳二十七店','深圳五十三店','深圳七十一店','深圳十二店','深圳六十九店','深圳三十二店','深圳二十店','深圳六十六店','深圳二十四店')
GROUP BY shop_name,material_code
)
,table2 as ( 
select shop_name,material_code,sum(abs(change_amount)) as change_amount from (
select shop_name,material_code,change_amount
FROM udi.ods_chain_scm_material_change_record_df a 
WHERE a.ds = MAX_PT("udi.ods_chain_scm_material_change_record_df")
AND a.change_time >= TO_DATE('20251101', 'yyyymmdd')
AND a.change_time <= TO_DATE('20260131', 'yyyymmdd')
and change_type IN  --in ('REDUCE_SALE')
('REDUCE_SALE','REDUCE_ALLOCATE','SCM_SHUHAI_TRANSFER_OUT','SCM_SHUHAI_TRANSFER_GOODS_OUT','RETURN_OCCUPIED','REDUCE_INNER_RECEIVE',
'SCM_COLLECT_TYPE_01','SCM_COLLECT_TYPE_02','SCM_COLLECT_TYPE_04','SCM_COLLECT_TYPE_06','SCM_COLLECT_TYPE_07','SCM_COLLECT_TYPE_NEW_05','SCM_COLLECT_TYPE_NEW_01',
'SCM_COLLECT_TYPE_NEW_02','SCM_COLLECT_TYPE_NEW_06','SCM_COLLECT_TYPE_NEW_07')
AND change_amount<0
and shop_name in ('深圳二十三店','深圳五十七店','深圳二十六店','深圳六十二店','深圳五店','深圳三十八店','深圳三十六店','深圳十五店','深圳十九店')
--AND shop_name IN ('深圳二十三店','深圳五十七店','深圳六十七店','深圳二十八店','深圳九店','深圳三十五店','深圳四十二店','深圳三十一店','深圳三店','深圳三十七店','深圳十七店','深圳三十三店','深圳七店','深圳四十店','深圳十八店','深圳十四店','深圳新一店','深圳八店','深圳五十一店','深圳二十一店','深圳二十七店','深圳五十三店','深圳七十一店','深圳十二店','深圳六十九店','深圳三十二店','深圳二十店','深圳六十六店','深圳二十四店')
   AND EXISTS (
      SELECT 1
      FROM ma
      WHERE ma.shop_name = a.shop_name
        AND ma.material_code = a.material_code
    )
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
                WHERE   REPLACE(SUBSTR(b.create_time,1,10),'-','') >= '20251101'
                and REPLACE(SUBSTR(b.create_time,1,10),'-','') <= '20260131'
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
select store_name,material_code,sum(total_amount)/sum(real_order) as real_order_rate 
from real_order1 
WHERE  store_name in ('深圳二十三店','深圳五十七店','深圳二十六店','深圳六十二店','深圳五店','深圳三十八店','深圳三十六店','深圳十五店','深圳十九店')
--where store_name  IN ('深圳二十三店','深圳五十七店','深圳六十七店','深圳二十八店','深圳九店','深圳三十五店','深圳四十二店','深圳三十一店','深圳三店','深圳三十七店','深圳十七店','深圳三十三店','深圳七店','深圳四十店','深圳十八店','深圳十四店','深圳新一店','深圳八店','深圳五十一店','深圳二十一店','深圳二十七店','深圳五十三店','深圳七十一店','深圳十二店','深圳六十九店','深圳三十二店','深圳二十店','深圳六十六店','深圳二十四店')
and real_order>0
group by store_name,material_code
)
,real1 as (
select store_name,material_code,sum(real_order) as real_order
from real_order1
where store_name  IN 
('深圳二十三店','深圳五十七店','深圳二十六店','深圳六十二店','深圳五店','深圳三十八店','深圳三十六店','深圳十五店','深圳十九店')
--('深圳二十三店','深圳五十七店','深圳六十七店','深圳二十八店','深圳九店','深圳三十五店','深圳四十二店','深圳三十一店','深圳三店','深圳三十七店','深圳十七店','深圳三十三店','深圳七店','深圳四十店','深圳十八店','深圳十四店','深圳新一店','深圳八店','深圳五十一店','深圳二十一店','深圳二十七店','深圳五十三店','深圳七十一店','深圳十二店','深圳六十九店','深圳三十二店','深圳二十店','深圳六十六店','深圳二十四店')
group by store_name,material_code
)
,real2 as (
select store_name,real1.material_code,real_order - change_amount as diff1 
from real1 
left join table2 
on real1.store_name = table2.shop_name 
and real1.material_code = table2.material_code
)
select sum(t1) from (
select a.store_name,b.material_code,diff1*real_order_rate as t1 
from real2 a
inner join table4 b 
on a.material_code = b.material_code
and a.store_name = b.store_name
where diff1 >0
and a.material_code in (
    select material_code from argo_2_dev.src_feishu_argo_material_df
    where ds = MAX_PT('argo_2_dev.src_feishu_argo_material_df')
)
and diff1 > 0
and a.material_code in (
    select material_code
    from table1
    group by material_code
)
)
;



















WITH store AS (
        SELECT 
                store_code,store_name,pos_store_id,
                sap_store_id
                ,customer_code as code
                ,city_name
            FROM argo_2.ads_algo_gyl_base_organization_day_df
            where ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
        ),
        table1 AS (
            select customer_code,unit_no,sap_product_code,delivery_date,sum(real_ship_num_sum) as real_ship_num_sum from (
            SELECT 
                t.order_code,t.customer_code,REPLACE(SUBSTR(t.delivery_date,1,10),'-','') delivery_date,t.unit_no,
                t.sap_product_code,t.arrival_period,
                SUM(t.real_ship_num) AS real_ship_num_sum
            FROM (
                SELECT 
                    b.order_code,b.customer_code,b.delivery_date,a.unit_no,
                    a.sap_product_code,a.arrival_period,a.real_ship_num 
                FROM (
                    SELECT 
                        order_code,sap_product_code,
                        sum(NVL(real_ship_num, order_num)) AS real_ship_num, 
                        unit_no,arrival_period
                    FROM udi.ods_supc_gyl_t_hi_order_item_hh_df
                    WHERE ds = ${today}
                        AND hh = ${hour}
                        and item_status <> 'cancel'
                    GROUP BY order_code,sap_product_code,unit_no,arrival_period
                ) a
                INNER JOIN (
                    SELECT 
                        order_code,customer_code,delivery_date
                    FROM udi.ods_supc_gyl_t_hi_order_hh_df
                    WHERE ds = ${today}
                        AND hh = ${hour}
                        AND TO_CHAR(delivery_date, 'yyyymmdd') < ${today}
                ) b
                ON a.order_code = b.order_code
            ) t
            GROUP BY 
                t.order_code,
                t.customer_code,
                t.delivery_date,
                t.unit_no,
                t.sap_product_code,
                t.arrival_period     
            )
            GROUP BY  customer_code,unit_no,sap_product_code,delivery_date
        )
        ,
        ranked_data AS (
            SELECT *,
                ROW_NUMBER() OVER (
                    PARTITION BY customer_code,sap_product_code
                    ORDER BY delivery_date  DESC 
                ) AS rn
            FROM table1
        )

        -- 筛选出每个分组内 rn 为 1 的记录，即距离当天最近的 delivery_date 那组数据
        ,t2 as (
            SELECT 
                customer_code,
                delivery_date,
                unit_no,
                sap_product_code,
                real_ship_num_sum
            FROM ranked_data
            WHERE rn = 1
        )
        ,table3 as (
            SELECT 
                t2.customer_code,
                t2.delivery_date,
                t2.unit_no,
                t2.sap_product_code,
                t2.real_ship_num_sum,
                s.pos_store_id,
                s.store_code,
                s.store_name
            from t2 
            left join store s
            on t2.customer_code = s.code
            where s.code is not null
        )
        ,table4 AS (  --读取基本单位数据
            SELECT  DISTINCT material_code -- 物料编码
                ,material_name -- 物料名称
                ,material_base_unit_code -- 物料基本单位
                ,material_base_unit_name AS unit_name -- 物料基本单位名称
                ,material_unit_code -- 物料开货单位编码
                ,unit_denominator -- 开货单位转基本单位分母
                ,unit_molecule -- 开货单位转基本单位分子
            FROM argo_2.dwd_jxc_scm_material_unit_base_df
            WHERE ds = MAX_PT('argo_2.dwd_jxc_scm_material_unit_base_df')
        ),
        recent_delivery_df as (
            SELECT  
                t3.customer_code
                ,t3.delivery_date as recent_delivery_date
                ,t3.sap_product_code as material_code
                ,t3.pos_store_id
                ,t3.store_code
                ,cast(nvl(t3.real_ship_num_sum*t4.unit_molecule/t4.unit_denominator,0)AS DOUBLE) as recent_ship_num
                ,t3.unit_no
                ,t4.unit_name
            FROM table3 t3  
            left join table4 t4
            on t3.sap_product_code=t4.material_code
                and t3.unit_no = t4.material_unit_code
        )

    select material_code,
        pos_store_id,
        store_code,
        replace(SUBSTR(recent_delivery_date,1,10),'-','') as recent_delivery_date1,
        recent_ship_num,
        null as recent_delivery_date
    from recent_delivery_df
    where pos_store_id = '6A6E7A27CCF8A7BE000163E32A49206E'
    and material_code in('4036077','3005058','3024674','3027762')
    ;

select * from argo_2.ads_algo_gyl_base_organization_day_df
where ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')


;


WITH store AS (
        SELECT 
                store_code,store_name,pos_store_id,
                sap_store_id
                ,customer_code as code
                ,city_name
            FROM argo_2.ads_algo_gyl_base_organization_day_df
            where ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
        ),
        table1 AS (
            SELECT 
                t.order_code,t.customer_code,t.delivery_date,t.create_time,t.unit_no,
                t.sap_product_code,t.arrival_period,
                SUM(t.real_ship_num) AS real_ship_num_sum
            FROM (
                SELECT 
                    b.order_code,b.customer_code,b.delivery_date,b.create_time,a.unit_no,
                    a.sap_product_code,a.arrival_period,a.real_ship_num 
                FROM (
                    SELECT 
                        order_code,sap_product_code,
                        sum(NVL(real_ship_num, order_num)) AS real_ship_num, 
                        unit_no,arrival_period
                    FROM udi.ods_supc_gyl_t_hi_order_item_hh_df
                    WHERE ds = ${today}
                        AND hh = ${hour}
                        and item_status <> 'cancel'
                    GROUP BY order_code,sap_product_code,unit_no,arrival_period
                ) a
                INNER JOIN (
                    SELECT 
                        order_code,customer_code,delivery_date,create_time
                    FROM udi.ods_supc_gyl_t_hi_order_hh_df
                    WHERE ds = ${today}
                        AND hh = ${hour}
                        AND TO_CHAR(delivery_date, 'yyyymmdd') < ${today}
                ) b
                ON a.order_code = b.order_code
            ) t
            GROUP BY 
                t.order_code,
                t.customer_code,
                t.delivery_date,
                t.create_time,
                t.unit_no,
                t.sap_product_code,
                t.arrival_period      
        )
        select * from table1
        where customer_code = '0N50002740'
        and sap_product_code = '4036077'

        ;
        ,
        ranked_data AS (
            SELECT *,
                ROW_NUMBER() OVER (
                    PARTITION BY customer_code,sap_product_code
                    ORDER BY create_time  DESC 
                ) AS rn
            FROM table1
        )

        -- 筛选出每个分组内 rn 为 1 的记录，即距离当天最近的 delivery_date 那组数据
        ,t2 as (
            SELECT 
                order_code,
                customer_code,
                delivery_date,
                create_time,
                unit_no,
                sap_product_code,
                arrival_period,
                real_ship_num_sum
            FROM ranked_data
            WHERE rn = 1
        )
        ,table3 as (
            SELECT 
                t2.order_code,
                t2.customer_code,
                t2.delivery_date,
                t2.create_time,
                t2.unit_no,
                t2.sap_product_code,
                t2.arrival_period,
                t2.real_ship_num_sum,
                s.pos_store_id,
                s.store_code,
                s.store_name
            from t2 
            left join store s
            on t2.customer_code = s.code
            where s.code is not null
        )
        ,table4 AS (  --读取基本单位数据
            SELECT  DISTINCT material_code -- 物料编码
                ,material_name -- 物料名称
                ,material_base_unit_code -- 物料基本单位
                ,material_base_unit_name AS unit_name -- 物料基本单位名称
                ,material_unit_code -- 物料开货单位编码
                ,unit_denominator -- 开货单位转基本单位分母
                ,unit_molecule -- 开货单位转基本单位分子
            FROM argo_2.dwd_jxc_scm_material_unit_base_df
            WHERE ds = MAX_PT('argo_2.dwd_jxc_scm_material_unit_base_df')
        ),
        recent_delivery_df as (
            SELECT  
                t3.order_code
                ,t3.customer_code
                ,t3.delivery_date as recent_delivery_date
                ,t3.create_time
                ,t3.sap_product_code as material_code
                ,t3.pos_store_id
                ,t3.store_code
                ,cast(nvl(t3.real_ship_num_sum*t4.unit_molecule/t4.unit_denominator,0)AS DOUBLE) as recent_ship_num
                ,t3.unit_no
                ,t4.unit_name
            FROM table3 t3  
            left join table4 t4
            on t3.sap_product_code=t4.material_code
                and t3.unit_no = t4.material_unit_code
        )
    select material_code,
        pos_store_id,
        store_code,
        replace(SUBSTR(recent_delivery_date,1,10),'-','') as recent_delivery_date1,
        recent_ship_num,
        null as recent_delivery_date
    from recent_delivery_df
        where pos_store_id = '6A6E7A27CCF8A7BE000163E32A49206E'
    and material_code = '4036077'
    ;