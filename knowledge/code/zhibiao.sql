select *
from argo_2.dwd_algo_material_recommend_check_df
where ds = '2026031711'
and store_name='齐河一店'
and material_code='4031654'
;

select *
from argo_2.ads_material_recommend_num_di
where ds = '20260317'
and version = '20260317140000'
and shopname='齐河一店'
and material_code='4031654'

select *
from argo_2.dwd_strategy_inputdata_merge_hf
where ds = '2026041514'
and shop_name='齐河一店'
and material_code='4031654'

select a.*
from 
(select *
from udi.src_chain_scm_material_change_record_hi 
where ds = '${bizdate}' ) a
left anti join (
    select shop_id,material_code,batch_id
    from argo_2.src_argo_scm_collect_details_df
    where ds = max_pt('src_argo_scm_collect_details_df')
    and receive_order_code is not null
) b
on a.shop_id = b.shop_id and a.material_code = b.material_code
and a.extend_item_id = b.batch_id
left anti join (
    select 
    from argo_2.src_scm_sales_order_usage_df
    where ds = max_pt('argo_2.src_scm_sales_order_usage_df')
    and usage_type = 'RECEIVE_TO_COLLECT'
)



select *
from udi.ods_supc_gyl_t_hi_order_hh_df
where ds=max_pt('udi.ods_supc_gyl_t_hi_order_hh_df') and third_order_code='20621915653266636809492312'
limit 1000

select *
from udi.ods_supc_gyl_t_hi_order_item_hh_df
where ds=max_pt('udi.ods_supc_gyl_t_hi_order_item_hh_df') and third_order_code='20621915653266636809492312'
limit 1000

select *
from udi.src_chain_scm_material_change_record_hi
where ds = max_pt('udi.src_chain_scm_material_change_record_hi')
limit 100

select *
    from argo_2.src_scm_sales_order_usage_df
    where ds = max_pt('argo_2.src_scm_sales_order_usage_df')
    and usage_type = 'RECEIVE_TO_COLLECT'
    order by create_time desc

    20393376313512386568343211


select *--shop_id,material_code,batch_id
    from argo_2.src_argo_scm_collect_details_df
    where ds = max_pt('argo_2.src_argo_scm_collect_details_df')
    and receive_order_code is not null
    order by create_time desc

    1691178024169848646
    D260401063871
select *
from udi.ods_chain_scm_material_change_record_hi 
where ds = max_pt('udi.ods_chain_scm_material_change_record_hi') and change_type_name like '%开货%'
--  limit 1000 
and extend_item_id ='D260603072916'

scm_sales_order_usage usage_type=RECEIVE_TO_COLLECT  代表当前销售订单打了收货即领用标识
用scm_sales_order_usage的sales_order_id关联gyl_t_hi_order，gyl_t_hi_order_item的third_order_code
scm_sales_order_item找订单号




领用逻辑：
scm_collect receive_order_code is not null 代表收货即领用的领用单
用scm_collect的batch_id关联scm_material_change_record的extend_item_id

--
select *--shop_id,material_code,batch_id
from argo_2.src_argo_scm_collect_details_df
where ds = max_pt('argo_2.src_argo_scm_collect_details_df')
and receive_order_code is not null and receive_order_code <> ''
;

select *
from udi.ods_chain_scm_material_change_record_hi
where ds = '20260602' --max_pt('udi.ods_chain_scm_material_change_record_hi')
and extend_item_id = 'R101178047316387296'
;


--验证一下收货后的领用
select *
from udi.ods_chain_scm_material_change_record_hi 
where ds = '20260602'
and shop_id='6F365A322C8BC998000163E470F39000'
and material_code='4028621'
order by create_time desc

select shu_hai_order_code.count(1)
        from argo_2.src_scm_sales_order_item_df
        where ds = max_pt('argo_2.src_scm_sales_order_item_df')
        and shu_hai_order_code is not null
        group by shu_hai_order_code

开货逻辑：
1）内销订单
scm_sales_order_usage usage_type=RECEIVE_TO_COLLECT  代表当前销售订单打了收货即领用标识
用scm_sales_order_usage的sales_order_id关联scm_sales_order_item的scm_sales_order_id拿到订单号(shu_hai_order_code)
用scm_sales_order_item的shu_hai_order_code关联gyl_t_hi_order，gyl_t_hi_order_item的order_code

2）库存流水
scm_sales_order_usage usage_type=RECEIVE_TO_COLLECT  代表当前销售订单打了收货即领用标识
用scm_sales_order_usage的sales_order_id关联scm_sales_order_item的scm_sales_order_id拿到订单号(shu_hai_order_code)
用scm_sales_order_item的shu_hai_order_code关联gyl_t_hi_order_item的order_code,获取订单明细
用gyl_t_hi_order_item的order_code，sap_product_code，gaia_product_code，line_no关联收货单明细scm_receive_bill_detail的open_bill_id，material_id，sku_id，line_no，取open_bill_id，consignment_order_id
ON b.order_code = ce.open_bill_id 
AND b.sap_product_code = ce.material_id 
and b.gaia_product_code = ce.sku_id
AND ( CASE WHEN ce.line_no IS NOT NULL THEN ce.line_no = b.line_no ELSE 1 = 1 END )
用open_bill_id，consignment_order_id关联库存流水scm_material_change_record的extend_item_id，还有关联门店和物料(需要关联门店表)
AND (a.extend_item_id = t.open_bill_id OR a.extend_item_id = t.consignment_order_id) --关联开货的订单
AND a.shop_id = t.pos_store_id
AND a.material_code = t.material_code

--获取收货及领用订单
select *
from argo_2.src_scm_sales_order_usage_df
where ds = max_pt('argo_2.src_scm_sales_order_usage_df')
and usage_type = 'RECEIVE_TO_COLLECT'
order by create_time desc
--销售单id(sales_order_id):20606367968977387529404983
;
--获取订单号
select *
from argo_2.src_scm_sales_order_item_df
where ds = max_pt('argo_2.src_scm_sales_order_item_df')
and scm_sales_order_id = '20606367968977387529404983'
;
--获取内销订单
select *
from udi.ods_supc_gyl_t_hi_order_hh_df
where ds=max_pt('udi.ods_supc_gyl_t_hi_order_hh_df') 
and order_code = 'D260530028268'
;
select *
from udi.ods_supc_gyl_t_hi_order_item_hh_df
where ds=max_pt('udi.ods_supc_gyl_t_hi_order_item_hh_df') 
and order_code = 'D260530028268'
;

--获取交货单
select *
from udi.ods_chain_scm_receive_bill_detail_used_inventory_hf
where ds = max_pt('udi.ods_chain_scm_receive_bill_detail_used_inventory_hf')
and open_bill_id = 'D260530028268' 
and material_id = '4062053'
and sku_id = '4062053002'
;
--获取门店id
--C133523EC8000000A60000000016E000
select *
from argo_2.ads_algo_gyl_base_organization_day_df
where ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
and customer_code='0N50000332'
;


--获取库存流水
select *
from udi.ods_chain_scm_material_change_record_hi 
where ds >= '20260528' --max_pt('udi.ods_chain_scm_material_change_record_hi')
and shop_id='C133523EC8000000A60000000016E000'
and material_code='4062053'
and extend_item_id in ('D260530028268','J260530026662')
;
--验证一下收货后的领用
select *
from udi.ods_chain_scm_material_change_record_hi 
where ds = '20260531'
and shop_id='C133523EC8000000A60000000016E000'
and material_code='4062053'
order by create_time desc


WITH can_order AS (
   select shopid as pos_store_id,material_code
	from argo_2.dwd_material_recommend_num_di
	where ds = '${todayhh}'
	and IF (GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.tgt_inv.order_forbid_date_list') LIKE IF(NVL(GET_JSON_OBJECT(REPLACE(calc_log,'NaN',0),'$.order_type'),"") = '早截单','%${today+1}%','%${today}%'),'否','是') = '是'
    GROUP BY shopid, material_code
),

material_group AS (
    SELECT
        material_code,
        material_group_id AS material_replace_code,
        MAX(material_name) AS material_name,
        MAX(sap_unit_code) AS sap_unit_code,
        MAX(sap_unit_name) AS sap_unit_name,
        MAX(CAST(conversion_scale AS DOUBLE)) AS conversion_scale
    FROM argo_2.src_jxc_scm_material_group_relation_df
    WHERE ds = MAX_PT('argo_2.src_jxc_scm_material_group_relation_df')
      AND conversion_scale IS NOT NULL
      AND CAST(conversion_scale AS DOUBLE) > 0
    GROUP BY material_code, material_group_id
),

smooth AS (
    -- SELECT
    --     pos_store_id,
    --     material_code,
    --     SUM(smooth_num) AS smooth_num
    -- FROM argo_2.dwd_jxc_algo_smooth_material_ai_result_df
    -- WHERE ds = MAX_PT('argo_2.dwd_jxc_algo_smooth_material_ai_result_df')
    --   AND smooth_num > 0
    -- GROUP BY pos_store_id, material_code
    select pos_store_id,store_name,material_code,material_name,is_smooth,smooth_num
            from (
                select pos_store_id,store_name,material_code,material_name,
                    if(if(response like '{%' and response like '%}' ,GET_JSON_OBJECT(response,'$.是否做过平滑订货'),'否') = '是','是','否') is_smooth,
                    cast(if(if(response like '{%' and response like '%}' ,GET_JSON_OBJECT(response,'$.是否做过平滑订货'),'否')= '是',GET_JSON_OBJECT(response,'$.平滑数量'),'-1') as float) smooth_num
                    --response,order_data
                from argo_2.dwd_jxc_algo_smooth_material_ai_result_df
                where ds = max_pt('argo_2.dwd_jxc_algo_smooth_material_ai_result_df')
            )
            where is_smooth = '是'
            and smooth_num  is not null
),

smooth_group AS (
    SELECT
        s.pos_store_id,
        s.store_name,
        s.material_code AS src_material_code,
        s.material_name as src_material_name,
        s.is_smooth,
        s.smooth_num,
        g.material_replace_code,
        g.conversion_scale AS src_conversion_scale
    FROM smooth s
    JOIN material_group g
      ON s.material_code = g.material_code
),

candidate AS (
    SELECT
        s.pos_store_id,
        s.store_name,
        s.src_material_code,
        t.material_code AS target_material_code,
        t.material_name AS target_material_name,
        t.material_replace_code,
        t.sap_unit_code,
        t.sap_unit_name,
        s.smooth_num AS src_smooth_num,
        s.src_conversion_scale,
        t.conversion_scale AS target_conversion_scale,
        s.smooth_num * s.src_conversion_scale / t.conversion_scale AS target_smooth_num,
        ROW_NUMBER() OVER (
            PARTITION BY s.pos_store_id, s.src_material_code
            ORDER BY
                IF(t.material_code = s.src_material_code, 0, 1),
                ABS(t.conversion_scale - s.src_conversion_scale),
                t.material_code
        ) AS rn
    FROM smooth_group s
    JOIN material_group t
      ON s.material_replace_code = t.material_replace_code
    JOIN can_order c
      ON s.pos_store_id = c.pos_store_id
     AND t.material_code = c.material_code
),

mapped AS (
    SELECT
        pos_store_id,
        store_name,
        src_material_code,
        target_material_code,
        target_material_name,
        material_replace_code,
        sap_unit_code,
        sap_unit_name,
        src_smooth_num,
        src_conversion_scale,
        target_conversion_scale,
        target_smooth_num
    FROM candidate
    WHERE rn = 1
),

final_result AS (
    SELECT
        pos_store_id,
        max(store_name) store_name,
        target_material_code AS material_code,
        MAX(target_material_name) AS material_name,
        MAX(material_replace_code) AS material_replace_code,
        MAX(sap_unit_code) AS sap_unit_code,
        MAX(sap_unit_name) AS sap_unit_name,
        SUM(target_smooth_num) AS smooth_num,
        COUNT(DISTINCT src_material_code) AS src_material_cnt,
        CONCAT_WS(',', COLLECT_SET(src_material_code)) AS src_material_codes
    FROM mapped
    GROUP BY
        pos_store_id,
        target_material_code
)

SELECT
    pos_store_id,
    store_name,
    material_code,
    material_name,
    -- material_replace_code,
    -- sap_unit_code,
    -- sap_unit_name,
    smooth_num,
    -- src_material_cnt,
    -- src_material_codes
    '是' as is_smooth
FROM final_result
;

  CREATE TABLE IF NOT EXISTS argo_2_dev.dwd_jxc_algo_material_smooth_order_result_df (
    pos_store_id             STRING COMMENT '门店ID',
    material_code            STRING COMMENT '物料编码',
    store_name               STRING COMMENT '门店名称',
    material_name            STRING COMMENT '物料名称',
    is_smooth_order          STRING COMMENT '是否做过平滑订货',
    smooth_num               DOUBLE COMMENT '平滑数量',
    judge_reason             STRING COMMENT '判断原因',
    judge_dependency_data    STRING COMMENT '判断依赖数据'
)
COMMENT '门店物料平滑订货识别结果表'
PARTITIONED BY (
    ds STRING COMMENT '业务日期'
);

select DISTINCT material_code
from argo_2_dev.dwd_jxc_algo_material_smooth_order_result_df
where ds = '20260705' and is_smooth_order='是'
GROUP BY is_smooth_order
limit 500

select *
from argo_2_dev.dwd_jxc_algo_material_smooth_order_result_df
where ds = '20260705' 
and store_name='安吉一店' and material_code='4001673'

 select * --material_code,material_unit_code,unit_molecule,unit_denominator,ds
            from udi.src_scm_material_unit_conversion_df
            where ds = max_pt('udi.src_scm_material_unit_conversion_df')
and material_code='3004565'

select count(1)
from argo_2.dwd_jxc_algo_smooth_material_ai_result_df
where ds = max_pt('argo_2.dwd_jxc_algo_smooth_material_ai_result_df')
and GET_JSON_OBJECT(response,'$.是否做过平滑订货')='是'


select distinct pos_store_id,material_code
from argo_2.src_jxc_algo_smooth_store_material_base_df
where ds = max_pt('argo_2.src_jxc_algo_smooth_store_material_base_df')


select material_code,material_name,first_level_name,second_level_name
from argo_2.src_jxc_algo_mid_material_detail_df a
where ds = max_pt('argo_2.src_jxc_algo_mid_material_detail_df')
and material_code in (
    select DISTINCT material_code
    from argo_2.src_jxc_algo_smooth_store_material_base_df 
    where ds = max_pt('argo_2.src_jxc_algo_smooth_store_material_base_df')
)
and (first_level_name in ('常温','火锅底料','杂货','酒水','粮油干货','日常杂货') or 
    second_level_name in ('水果','浆果小果类','核果仁果类','带壳厚皮类','瓜类大型果','柑橘橙柚类','果切类'))

select *
from 
(
select DISTINCT material_code
    from argo_2.src_jxc_algo_smooth_store_material_base_df 
    where ds = max_pt('argo_2.src_jxc_algo_smooth_store_material_base_df')
) t1
left join (
    select material_code,material_name,first_level_name,second_level_name
from argo_2.src_jxc_algo_mid_material_detail_df a
where ds = max_pt('argo_2.src_jxc_algo_mid_material_detail_df')
) t2 
on t1.material_code = t2.material_code



select *
from argo_2.ads_jxc_algo_smooth_ordering_multi_round_df
where ds = max_pt('argo_2.ads_jxc_algo_smooth_ordering_multi_round_df')
limit 1000


select t1.pos_store_id,t1.store_name,t1.material_code,t1.material_name,t1.smooth_num,t2.add_num
from
(
    select *
    from argo_2_dev.dwd_jxc_algo_material_smooth_order_result_df
    where ds = '20260705'  and is_smooth_order = '是'
) t1
left join
(
    -- select *
    -- from (
    --     select pos_store_id,store_name,material_code,material_name,
    --         if(if(response like '{%' and response like '%}' ,GET_JSON_OBJECT(response,'$.是否做过平滑订货'),'否') = '是','是','否') is_smooth,
    --         cast(if(if(response like '{%' and response like '%}' ,GET_JSON_OBJECT(response,'$.是否做过平滑订货'),'否')= '是',GET_JSON_OBJECT(response,'$.平滑数量'),'-1') as float) smooth_num
    --         --response,order_data
    --     from argo_2.dwd_jxc_algo_smooth_material_ai_result_df
    --     where ds = max_pt('argo_2.dwd_jxc_algo_smooth_material_ai_result_df')
    -- )
    -- where is_smooth = '是'
    -- and smooth_num  is not null
    select *
    from argo_2.ads_jxc_algo_smooth_ordering_multi_round_df
    where ds = max_pt('argo_2.ads_jxc_algo_smooth_ordering_multi_round_df')
    and add_num is not null 
) t2
on t1.pos_store_id = t2.pos_store_id and t1.material_code = t2.material_code

select a.*,material_name
from argo_2.dws_jxc_algo_smooth_order_kg_df  AS a
left join argo_2.dwd_jxc_store_material_base_df b
on a.pos_store_id = b.pos_store_id and a.material_code = b.material_code and b.ds = max_pt('argo_2.dwd_jxc_store_material_base_df')
where a.ds = max_pt('argo_2.dws_jxc_algo_smooth_order_kg_df')

select t1.store_name,t1.material_name,t2.recommend_shipment_qty,t2.shipment_unit_2kg
from
(
    select *
    from argo_2_dev.dwd_jxc_algo_material_smooth_order_result_df
    where ds = '20260705'  and is_smooth_order = '是'
) t1
left join argo_2_dev.dws_jxc_algo_smooth_order_kg_df t2
on t1.pos_store_id = t2.pos_store_id and t1.material_code = t2.material_code
and t2.ds = max_pt('argo_2_dev.dws_jxc_algo_smooth_order_kg_df')

select *
from argo_2.dwd_material_recommend_num_di
where ds = max_pt('argo_2.dwd_material_recommend_num_di')
and material_code='4062191'

select *
from argo_2.dwd_jxc_store_material_base_df
where ds >='2026060100'
and material_name like '%一次性餐具包%'
order by ds desc
limit 1000


SELECT *
from argo_2.dws_jxc_algo_smooth_order_kg_df
where ds = max_pt('argo_2.dws_jxc_algo_smooth_order_kg_df')
limit 5000

select DISTINCT pos_store_id
from argo_2.src_jxc_algo_smooth_store_material_base_df
where ds = max_pt('argo_2.src_jxc_algo_smooth_store_material_base_df')

select *
from argo_2_dev.dws_jxc_algo_smooth_order_kg_df
where ds = max_pt('argo_2_dev.dws_jxc_algo_smooth_order_kg_df')


select LEAST(null,1)


select *
from argo_2.ads_algo_material_avg_dailysales_fix_df
where ds = 20260706
and shop_name='杭州二十店' and material_code='4067532'

20260706

select *
from argo_2.dws_chain_scm_material_change_record_df
where ds = 20260706 
and shop_name='杭州二十店' and material_code='4067532'

select *
from argo_2_dev.ads_jxc_algo_smooth_ordering_multi_round_df
where ds = max_pt('argo_2_dev.ads_jxc_algo_smooth_ordering_multi_round_df')

select *
from
(
    select *
    from argo_2_dev.ads_algo_material_avg_dailysales_fix_df
    where ds = '20260707'
) t1
right join (
    select *
    from argo_2.ads_algo_material_avg_dailysales_fix_df
    where ds = '20260707'
) t2
on t1.shop_id = t2.shop_id and t1.material_code = t2.material_code
where t1.avg_hight_dailysales <> t2.avg_hight_dailysales or t1.avg_low_dailysales <> t2.avg_low_dailysales
select *

select t1.pos_store_id,t1.shopname,t1.material_code,t1.material_name,t1.recommendnum,t1.add_num,t2.add_num,nvl(t1.add_num,0)-nvl(t2.add_num,0)
from
(select *
from argo_2_dev.ads_jxc_algo_smooth_ordering_multi_round_df
where ds = '2026071311') t1
left join (
    select *
from argo_2.ads_jxc_algo_smooth_ordering_multi_round_df
where ds = '2026071311'
) t2
on t1.pos_store_id = t2.pos_store_id and t1.material_code = t2.material_code
order by nvl(t1.add_num,0)-nvl(t2.add_num,0) 


select status,recommendnum
from argo_2.dwd_algo_material_recommend_check_df
where ds = max_pt('argo_2.dwd_algo_material_recommend_check_df')
and status in ('1','2')

with real_order AS (
            SELECT
                c.pos_store_id
                ,max(c.store_name) store_name
            ,b.material_code
            ,max(b.material_name) material_name
            ,max(b.unit_no) unit_no
            ,MAX(unit_name) AS unit_name
            ,order_date
            ,min(delivery_date) delivery_date
            ,sum(order_num) order_num
            FROM (
                SELECT
                    order_code,customer_code,to_char(create_time,'yyyymmdd') AS order_date,
                    REPLACE(SUBSTR(delivery_date,1,10),'-','') delivery_date
                FROM udi.ods_supc_gyl_t_hi_order_hh_df
                WHERE ds = '20260713'
                    AND hh = '23'
                    AND order_status IN ('finish','process')
                    AND TO_CHAR(create_time,'yyyymmdd') >= '20260414'
                    and order_status <> 'cancel'
                ) a
            INNER JOIN (
                SELECT
                    order_code,sap_product_code AS material_code,product_name material_name,unit_no,unit_name,
                    nvl(real_ship_num,order_num) order_num
                FROM  udi.ods_supc_gyl_t_hi_order_item_hh_df
                WHERE ds = '20260713'
                    AND hh = '23'
                    AND item_status IN ('ready','delivery','init','receipt')
                    AND nvl(real_ship_num,order_num) > 0
                    and item_status <> 'cancel'
            ) b
            ON a.order_code = b.order_code
            JOIN argo_2.ads_algo_gyl_base_organization_day_df c
            ON c.customer_code = a.customer_code
            and c.ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
            where to_date(order_date,'yyyymmdd') <= to_date(delivery_date,'yyyymmdd')
            GROUP BY
                c.pos_store_id
            ,b.material_code
            ,order_date
        ),
        gdf as (
            select TO_CHAR(use_date,'yyyymmdd') as rq,date_attribute
            from argo_2.ads_alg_ieos_marketing_calendar_df
            where ds = max_pt('argo_2.ads_alg_ieos_marketing_calendar_df')
        ),
        unit as (
            select material_code,material_unit_code,unit_molecule,unit_denominator,ds
            from udi.src_scm_material_unit_conversion_df
            where ds >= '20260414'
        ),
        order_diff_day as (
            select pos_store_id,material_code,order_date as order_day,delivery_date,next_delivery_date,
                if(ABS(COALESCE(datediff(next_delivery_date,delivery_date,'dd'),1)) = 0 ,1,
                    ABS(COALESCE(datediff(next_delivery_date,delivery_date,'dd'),1))) day_diff
            from (
                select pos_store_id
                    ,store_name
                    ,material_code
                    ,material_name
                    ,order_date
                    ,to_date(delivery_date,'yyyymmdd') delivery_date
                    ,lead(to_date(delivery_date,'yyyymmdd'),1) over (partition by pos_store_id,material_code order by order_date,delivery_date) as next_delivery_date
                from real_order
            )
        ),
        order_data as (
            select pos_store_id,material_code,max(store_name) store_name,max(material_name) material_name,
                COLLECT_LIST(
                NAMED_STRUCT(
                'order_date', order_date,
                'order_num', order_num,
                'date_attribute', date_attribute
                )) order_data
            from (
                select a.pos_store_id,a.store_name,a.material_code,a.material_name,a.order_date,a.unit_no,a.unit_name,
                    a.order_num open_order_num,
                    if(unit_molecule is null or unit_denominator is null or d.day_diff is null,
                        a.order_num,
                        (a.order_num * unit_molecule / unit_denominator) / d.day_diff) as order_num,
                    if(unit_molecule is null or unit_denominator is null or d.day_diff is null,0,1) is_base_unit,
                    d.day_diff,b.date_attribute,unit_denominator
                from real_order a
                left join unit c
                on a.material_code = c.material_code
                    and a.unit_no = c.material_unit_code
                    and a.order_date = c.ds
                left join gdf b
                on a.order_date = b.rq
                left join order_diff_day d
                on a.pos_store_id = d.pos_store_id
                    and a.material_code = d.material_code
                    and a.order_date = d.order_day
                where 
                --    a.material_code in (
                --    select material_code
                --    from argo_2.src_jxc_algo_mid_material_detail_df
                --    where ds = max_pt('argo_2.src_jxc_algo_mid_material_detail_df')
                --    and (first_level_name in ('常温','火锅底料','杂货','酒水','粮油干货','日常杂货') or second_level_name in ('水果','浆果小果类','核果仁果类','带壳厚皮类','瓜类大型果','柑橘橙柚类','果切类'))
                --)
                --and 
                if(unit_molecule is null or unit_denominator is null or d.day_diff is null,0,1) = 1
                order by a.pos_store_id,a.material_code,a.order_date
            )
            group by pos_store_id,material_code
        ),
        sc_material as (
            select distinct pos_store_id,material_code
            from argo_2.src_jxc_algo_smooth_store_material_base_df
            where ds = max_pt('argo_2.src_jxc_algo_smooth_store_material_base_df')
        )
        select order_data.pos_store_id,order_data.material_code,store_name,material_name,
            to_json(order_data) order_data
        from order_data
        inner join sc_material
        on order_data.pos_store_id = sc_material.pos_store_id and order_data.material_code = sc_material.material_code
        limit 100


        select *
        from argo_2.dwd_jxc_algo_material_smooth_order_result_df
        where ds = max_pt('argo_2.dwd_jxc_algo_material_smooth_order_result_df') limit 100

select *
from (
select t1.shop_id as shopid1,t2.shop_id,t4.store_name,t1.material_code as material_code1,t2.material_code,t4.material_name,t3.category_level2,t1.busi_type,t2.eval_busi_type,
    t1.one_table_use,t2.final_usage_value,abs(nvl(t1.one_table_use,0)-nvl(t2.final_usage_value,0)) col11,
    abs(nvl(t1.one_table_use,0)-nvl(t2.final_usage_value,0))/nvl(t1.one_table_use,1)
from 
(
    select *
    from argo_2.dwd_consume_material_change_df
    where ds = '2026072111'
) t1
full join (
    select *
    from argo_2_dev.dwd_consume_material_change_refactor_df
    where ds = max_pt('argo_2_dev.dwd_consume_material_change_refactor_df')
) t2
on t1.shop_id = t2.shop_id and t1.material_code = t2.material_code
left join argo_2.dwd_mid_jxc_consumables_strategy_deal_df t3
on nvl(t1.shop_id,t2.shop_id) = t3.pos_store_id and nvl(t1.material_code,t2.material_code) = t3.material_code
and t3.ds = max_pt('argo_2.dwd_mid_jxc_consumables_strategy_deal_df')
left join argo_2.dwd_jxc_store_material_base_df t4
on nvl(t1.shop_id,t2.shop_id) = t4.pos_store_id and nvl(t1.material_code,t2.material_code) = t4.material_code
and t4.ds = max_pt('argo_2.dwd_jxc_store_material_base_df')
)




select t2.shop_id,t4.store_name,t2.material_code,t4.material_name,
    t1.one_table_use,t2.final_usage_value,t5.table_num_min,t5.table_num_max
from 
(
    select *
    from argo_2_dev.dwd_consume_material_change_refactor_df
    where ds = max_pt('argo_2_dev.dwd_consume_material_change_refactor_df')
) t2
left join (
    select *
    from argo_2.dwd_consume_material_change_df
    where ds = '2026072111'
) t1
on t1.shop_id = t2.shop_id and t1.material_code = t2.material_code
left join argo_2.dwd_mid_jxc_consumables_strategy_deal_df t3
on nvl(t1.shop_id,t2.shop_id) = t3.pos_store_id and nvl(t1.material_code,t2.material_code) = t3.material_code
and t3.ds = max_pt('argo_2.dwd_mid_jxc_consumables_strategy_deal_df')
left join argo_2.dwd_jxc_store_material_base_df t4
on nvl(t1.shop_id,t2.shop_id) = t4.pos_store_id and nvl(t1.material_code,t2.material_code) = t4.material_code
and t4.ds = max_pt('argo_2.dwd_jxc_store_material_base_df')
left join (
    SELECT COALESCE(b.pos_store_id,b1.pos_store_id) as pos_store_id
            ,c.material_code
            ,max(CAST(a.table_num_min AS DOUBLE)) as table_num_min
            ,max(CAST(a.table_num_max AS DOUBLE)) as table_num_max
        FROM alg_prd.ads_store_table_min_max_di AS a
        left JOIN argo_2.ads_algo_gyl_base_organization_day_df AS b 
        ON a.store_code = b.store_code
        AND b.ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
        left join argo_2.ads_algo_gyl_base_organization_day_df as b1
        on a.store_code = b1.store_old_code
        and b1.ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
        JOIN argo_2.dwd_jxc_consumables_strategy_deal_df AS c 
        ON c.pos_store_id = COALESCE(b.pos_store_id,b1.pos_store_id)
        AND c.ds = MAX_PT('argo_2.dwd_jxc_consumables_strategy_deal_df')
        AND c.category_level2 = '桌均'
        WHERE a.ds = MAX_PT('alg_prd.ads_store_table_min_max_di')
            and COALESCE(b.pos_store_id,b1.pos_store_id) is not null
        group by COALESCE(b.pos_store_id,b1.pos_store_id),c.material_code
        union 
        select t1.pos_store_id,
            t3.material_code,
            CAST(t1.table_num_min AS DOUBLE) AS table_num_min,
            CAST(t1.table_num_max AS DOUBLE) AS table_num_max
        from argo_2.ads_yq_store_table_min_max_df t1
        join argo_2.ads_algo_gyl_base_organization_day_df t2
        on t1.pos_store_id = t2.pos_store_id
        and t2.ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
        join argo_2.dwd_jxc_consumables_strategy_deal_df as t3
        on t1.pos_store_id = t3.pos_store_id
        and t3.ds = max_pt('argo_2.dwd_jxc_consumables_strategy_deal_df')
        and t3.category_level2 = '桌均'
        where t1.ds = max_pt('argo_2.ads_yq_store_table_min_max_df')
        union 
        select t1.pos_store_id,
            t3.material_code,
            ROUND(t1.table_num_min/1000,4) AS table_num_min,
            ROUND(t1.table_num_max/1000,4) AS table_num_max
        from argo_2.ads_wm_store_qty_min_max_df t1
        join argo_2.dwd_jxc_consumables_strategy_deal_df as t3
        on t1.pos_store_id = t3.pos_store_id
        and t3.ds = max_pt('argo_2.dwd_jxc_consumables_strategy_deal_df')
        and t3.category_level2 = t1.busi_type
        where t1.ds = max_pt('argo_2.ads_yq_store_table_min_max_df')
) t5
on nvl(t1.shop_id,t2.shop_id) = t5.pos_store_id and nvl(t1.material_code,t2.material_code) = t5.material_code
    