

with order_d AS (
    SELECT 
        c.pos_store_id,b.sap_product_code material_code,max(product_name) product_name,create_time,b.unit_no,unit_name,sum(order_num) order_num
    FROM 
        (SELECT  
            order_code,customer_code,to_char(create_time,'yyyymmdd') create_time
        FROM udi.ods_supc_gyl_t_hi_order_hh_df 
        WHERE ds= MAX_PT ('udi.ods_supc_gyl_t_hi_order_hh_df')
        AND hh IN  (SELECT MAX(hh) FROM udi.ods_supc_gyl_t_hi_order_hh_df WHERE ds = MAX_PT ('udi.ods_supc_gyl_t_hi_order_hh_df'))
        and order_status <> 'cancel'
        ) a 
    INNER JOIN 
        (SELECT  
            order_code,sap_product_code,product_name,unit_no,unit_name,nvl(real_ship_num,order_num) order_num
        FROM  udi.ods_supc_gyl_t_hi_order_item_hh_df 
        WHERE ds= MAX_PT ('udi.ods_supc_gyl_t_hi_order_item_hh_df')
        AND hh IN  (SELECT MAX(hh) FROM udi.ods_supc_gyl_t_hi_order_item_hh_df WHERE ds = MAX_PT ('udi.ods_supc_gyl_t_hi_order_item_hh_df'))
        and item_status <> 'cancel'
        ) b 
    ON a.order_code = b.order_code
    inner join argo_2.ads_algo_gyl_base_organization_day_df c
    on a.customer_code = c.customer_code
        and c.ds = concat(create_time,'11')
    where create_time >= to_char(date_add(TO_DATE('${today}','yyyymmdd'),-30),'yyyymmdd')
    and create_time < '${today}'
    GROUP BY 
        c.pos_store_id,b.sap_product_code,create_time,b.unit_no,unit_name
    ),
fei_znkh as (
    select t1.pos_store_id,t1.material_code,t1.product_name,t1.create_time,unit_no,unit_name,t1.order_num
    from order_d t1
    left join argo_2.dwd_jxc_store_material_base_df  t2
    on t1.pos_store_id = t2.pos_store_id 
    and t1.material_code = t2.material_code
    and concat(t1.create_time,'11') = t2.ds
    where t2.pos_store_id is null
    order by pos_store_id,material_code,create_time desc
),

unit as (
    SELECT * 
    FROM argo_2.dwd_jxc_scm_material_unit_base_df
    WHERE ds = MAX_PT('argo_2.dwd_jxc_scm_material_unit_base_df')
),
kg_unit as (
    select pos_store_id,a.material_code,product_name,create_time,unit_no,unit_name,order_num,
        base_order_num/b.unit_molecule*b.unit_denominator as kg_order_num,
        b.material_unit_name as kg_material_unit_name,
        b.material_unit_code as kg_material_unit_code
    from
    (
        select pos_store_id,fei_znkh.material_code,product_name,create_time,unit_no,unit_name,order_num,
            order_num * unit_molecule / unit_denominator as base_order_num
        from fei_znkh
        left join unit
        on fei_znkh.unit_no = unit.material_unit_code and fei_znkh.material_code = unit.material_code
    ) a 
    left join( 
        select material_code,material_unit_name,material_unit_code,unit_molecule,unit_denominator
        from (
            select material_code,material_unit_name,material_unit_code,unit_molecule,unit_denominator,
            row_number() over (PARTITION by material_code order by r desc) rn
            from (
                select material_code,material_unit_name,material_unit_code,unit_molecule,unit_denominator,
                case when material_unit_name = '千克' then 7
                    when material_unit_name = '公斤' then 6
                    when material_unit_name = '斤' then 5
                    when material_unit_name = '克' then 4
                    when material_unit_name = '升' then 3
                    when material_unit_name = '公升' then 2
                    when material_unit_name = '毫升' then 1
                    else 0
                end as r
                from unit
                where material_unit_name in ('公斤'，'千克','克','斤','升','毫升','公升')
            )
        )
        where rn=1
        
    ) b
    on a.material_code = b.material_code
),
final_order_data as (
    select pos_store_id,material_code,product_name,create_time,unit_no,unit_name,order_num,kg_order_num,kg_material_unit_name,kg_material_unit_code,
        if(kg_order_num is null,order_num,
            case when kg_material_unit_name='斤' then kg_order_num/2
            when kg_material_unit_name='克' then kg_order_num/1000
            when kg_material_unit_name='毫升' then kg_order_num/1000
            else kg_order_num
        end) final_order_num,
        if(kg_order_num is null,unit_no,'KG') final_unit_code,
        if(kg_order_num is null,unit_name,"千克") final_unit_name
    from kg_unit
)
-- select *
-- from final_order_data
-- where pos_store_id='402AB70A7777ACE2000163E06628F054'
-- and create_time='20251230'

-- select *
-- from argo_2.ads_algo_gyl_base_organization_day_df
-- where ds='2025123011'
-- and pos_store_id='402AB70A7777ACE2000163E06628F054'

-- select ds,count(1)
-- from argo_2.dwd_jxc_scm_store_material_order_freq_hf
-- where ds = max_pt('argo_2.dwd_jxc_scm_store_material_order_freq_hf')
-- and pos_store_id='407D1C7C917CD7B9000163E06628F000'
-- group by ds
,
final_order_num as (
--统计每个店物料在每天每个单位的开货量
    select create_time,pos_store_id,final_unit_code,final_unit_name,sum(final_order_num) as final_order_num
    from final_order_data
    group by create_time,pos_store_id,final_unit_code,final_unit_name
    order by create_time desc,pos_store_id
),
store_order_num as (
    select create_time,pos_store_id,final_unit_code,sum(final_order_num) as final_order_num
    from final_order_num
    where final_unit_code = 'KG'
    group by create_time,pos_store_id,final_unit_code
    HAVING pos_store_id is not null
),
table_num as (
    select shop_id pos_store_id,ds,sum(table_num) real_table_qty
    from uds.ads_trd_yqkr_daily_report_di
    where ds >= TO_CHAR(date_add(TO_DATE('${today}','yyyymmdd'),-30),'yyyymmdd')
    and ds < '${today}'
    group by shop_id,ds
    union 
    select COALESCE(b.pos_store_id,b1.pos_store_id) pos_store_id,a.ds,sum(real_qty) real_table_qty
    from alg_prd.ads_forecast_table_evaluation_all_di a 
    left join argo_2.ads_algo_gyl_base_organization_day_df b
    on a.store_code = b.store_code
    and b.ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
    left join argo_2.ads_algo_gyl_base_organization_day_df b1
    on a.store_code = b1.store_old_code
    and b1.ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
    where a.ds >= TO_CHAR(date_add(TO_DATE('${today}','yyyymmdd'),-30),'yyyymmdd')
    and a.ds < '${today}'
    AND calc_date_t = 0
    AND model_name = 'final'
    group by COALESCE(b.pos_store_id,b1.pos_store_id),a.ds
    HAVING COALESCE(b.pos_store_id,b1.pos_store_id) is not null
),
store_table_order_num as (
    select a.pos_store_id,a.create_time,a.final_order_num,b.real_table_qty
    from store_order_num a
    inner join table_num b
    on a.pos_store_id = b.pos_store_id
    and to_char(date_add(to_date(a.create_time,'yyyymmdd'),1),'yyyymmdd') = b.ds
)

-- select *
-- from store_table_order_num
-- where pos_store_id='402AB70A7777ACE2000163E06628F054'

select pos_store_id,table_num,order_num,cnt
from (
    select pos_store_id,table_num,order_num,cnt,
        row_number() over(partition by pos_store_id,table_num order by cnt desc) rn
    from (
        select pos_store_id,floor(real_table_qty/100)*100 as table_num,floor(final_order_num/100)*100 as order_num,count(1) cnt
        from store_table_order_num
        group by pos_store_id,floor(real_table_qty/100)*100,floor(final_order_num/100)*100
        HAVING pos_store_id is not null and floor(real_table_qty/100)*100 > 0 and floor(final_order_num/100)*100 > 0
        order by pos_store_id,count(1) desc
    )
)
where rn =1
;







select *
from argo_2.dws_jxc_algo_smooth_order_kg_df
where ds=max_pt('argo_2.dws_jxc_algo_smooth_order_kg_df')


select *
from argo_2.ads_jxc_algo_smooth_ordering_multi_round_df
where ds = max_pt('argo_2.ads_jxc_algo_smooth_ordering_multi_round_df')
and is_open_material='1'


select a.pos_store_id,a.dish_unicode,material_code,stock_usage,avg_stock_usage
    from argo_2.dwd_jxc_bom_base_data_df a
    left join (
        select pos_store_id,dish_unicode,avg(cast(stock_usage as DOUBLE)) avg_stock_usage
        from argo_2.dwd_jxc_bom_base_data_df
        where ds = max_pt('argo_2.dwd_jxc_bom_base_data_df')
        group by pos_store_id,dish_unicode
    ) b
    on a.pos_store_id = b.pos_store_id 
    and a.dish_unicode = b.dish_unicode
    where a.ds = max_pt('argo_2.dwd_jxc_bom_base_data_df')
    and cast(stock_usage as DOUBLE) >= avg_stock_usage
    and a.pos_store_id='401B43A90B77ACE2000163E06628F061' and material_code='3002481'

select *
from 
(
select *
from argo_2.dwd_material_recommend_num_di
where ds = '2026020311'    
) t1
full join
(
    select *
    from argo_2.ads_material_recommend_num_di
    where ds = 'result'
) t2
on t1.shopid = t2.shopid
and t1.material_code = t2.material_code
where (t1.recommendnum is null and t2.recommendnum is not null) 
or (t1.recommendnum is not null and t2.recommendnum is null)
or t1.recommendnum <> t2.recommendnum

selec
西安九店

select *
from argo_2.dwd_jxc_smooth_ordering_kg_theo_shipment_df
where ds ='2026020311'
and pos_store_id='D23D057F1800000090C800000014000C'


select *
from argo_2.dwd_jxc_smooth_ordering_store_date_df
where ds='2026020311'
and pos_store_id='D23D057F1800000090C800000014000C'


select pos_store_id,sum(add_num)
from argo_2.ads_jxc_algo_smooth_ordering_multi_round_df
where ds='2026020311'
and is_open_material='1'
group by pos_store_id


select *
from argo_2.dwd_jxc_store_material_base_df
where ds = '2026020311'
and pos_store_id='D23D057F1800000090C800000014000C'
and material_code in ('4016894','4016894')

select *
from argo_2.ads_algo_gyl_base_organization_day_df
where ds=max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
and pos_store_id='E322E360FC000000940000000014B002'

select *
        from argo_2.ads_material_recommend_num_di
        where ds = '20260203' and version = '20260203110000' and shopid='E322E360FC000000940000000014B002' and material_code='4042188'

select *
from argo_2.dwd_strategy_inputdata_merge_hf
where ds = '2026020311' and material_code='4042188' and pos_store_id='E322E360FC000000940000000014B002'


select *
from argo_2_dev.ads_material_recommend_num_di
where ds='batch1' and shopid='E322E360FC000000940000000014B002' and material_code='4042188'


select t1.shop_id,t1.store_name,t1.material_code,t1.material_name,t1.recommendnum,t1.recommendunit,t1.recommendunitcode,t1.spec_proportion,
    t2.shop_id,t2.store_name,t2.material_code,t2.material_name,t2.recommendnum,t2.recommendunit,t2.recommendunitcode,t2.spec_proportion
from
(select *
from argo_2_dev.dwd_algo_material_recommend_check_df
where ds='2026020311') t1
left join
(select *
from argo_2.dwd_algo_material_recommend_check_df
where ds='2026020311') t2
on t1.shop_id = t2.shop_id and t1.material_code = t2.material_code
where t1.spec_proportion <> t2.spec_proportion

select order_type
from argo_2.dwd_algo_material_recommend_check_df 
where ds = max_pt('argo_2.dwd_algo_material_recommend_check_df')
group by order_type
and material_code='4030818'

select shop_id,material_code,order_type,t_one_refer_order,t_set_refer_order
from argo_2.dwd_algo_material_recommend_check_df
where ds = max_pt('argo_2.dwd_algo_material_recommend_check_df')
and order_type='新品订货'

select shop_id,material_code,order_type,t_one_refer_order,t_set_refer_order
from argo_2.dwd_algo_material_recommend_check_df
where ds = max_pt('argo_2.dwd_algo_material_recommend_check_df')
and order_type='新品订货'
and shop_id = '49E216526EC64452000163E32A49206E' and material_code='4045996'


select *
from argo_2.ads_algo_material_avg_dailysales_fix_df
where ds=max_pt('argo_2.ads_algo_material_avg_dailysales_fix_df')
and shop_id = '49E216526EC64452000163E32A49206E' and material_code='4045996'

select *
from argo_2.dwd_algo_material_recommend_check_df
where ds = max_pt('argo_2.dwd_algo_material_recommend_check_df')
and yc_brand_code='315'

select t1.shop_id,t1.material_code,t1.order_type,t1.t_one_refer_order,
t2.shop_id,t2.material_code,t2.order_type,t2.t_one_refer_order
from
(select *
from argo_2_dev.dwd_algo_material_recommend_check_df
where ds = '2026020914') t1
full join (
    select *
    from argo_2.dwd_algo_material_recommend_check_df
where ds = '2026020914'
) t2
on t1.shop_id = t2.shop_id
and t1.material_code = t2.material_code
where t1.t_one_refer_order <> t2.t_one_refer_order
or (t1.t_one_refer_order is null and t2.t_one_refer_order is not null)
or (t1.t_one_refer_order is not null and t2.t_one_refer_order is null)


select *
from argo_2.src_feishu_dwd_dish_new_df
where ds = max_pt('argo_2.src_feishu_dwd_dish_new_df')
limit 1000


create table argo_2_dev.src_feishu_dwd_dish_new_df_20260210 as
select *
from argo_2.src_feishu_dwd_dish_new_df
where ds>'20260130';

drop table argo_2.src_feishu_dwd_dish_new_df;

create table if not exists argo_2.src_feishu_dwd_dish_new_df(
    store_code STRING COMMENT '门店编码',
	 area_city_id STRING COMMENT '城市',
	 pro_id STRING COMMENT '省份',
	 store_name STRING COMMENT '门店名称',
	 dish_code STRING COMMENT '菜品编码',
	 dish_unicode STRING COMMENT '菜品短编码',
	 dish_type_children_code STRING COMMENT '分类编码',
	 dish_type_children_name STRING COMMENT '分类名称',
	 dish_name STRING COMMENT '菜品名称',
	 sx_effect_time STRING COMMENT '上新时间',
     qty_a STRING COMMENT 'A类平均值',
	 qty_b STRING COMMENT 'B类平均值',
	 qty_c STRING COMMENT 'C类平均值',
     qty_a_d STRING COMMENT '低峰A类平均值',
     qty_b_d STRING COMMENT '低峰B类平均值',
     qty_c_d STRING COMMENT '低峰C类平均值',
     standard_name STRING COMMENT '规格信息',
	 yy_abc STRING COMMENT '运营修改ABC品',
	 abs_buffer STRING COMMENT 'abcbuffer',
	 re_dish_unicode STRING COMMENT '替换菜品短编码',
	 re_dish_name STRING COMMENT '替换菜品名称',
	 dish_dd STRING COMMENT '菜品销售天数',
	 yxj STRING COMMENT '是否关注本店',
	 qy_yxj STRING COMMENT '是否关注本菜',
     yesterday_sale STRING COMMENT '昨日销量',
	 sheet_token STRING,
	 sheet_id STRING
)
PARTITIONED BY (ds STRING)
TBLPROPERTIES ('columnar.nested.type'='true',
	 'comment'='新品核查回抽表');


select yc_brand_code,yc_brand_name,count(*)
from argo_2.ads_algo_gyl_base_organization_day_df
where ds =max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
group by yc_brand_code,yc_brand_name

select *
from cmdm.dim_itm_dish
where ds ='20260209'
limit 100


with real_order AS (
    SELECT 
        c.pos_store_id
       ,b.material_code
       ,max(b.unit_no) unit_no
       ,MAX(unit_name) AS unit_name
       ,order_date
       ,sum(order_num) order_num
    FROM (
        SELECT  
            order_code,customer_code,to_char(create_time,'yyyymmdd') AS order_date
        FROM udi.ods_supc_gyl_t_hi_order_hh_df 
        WHERE ds = '${today-1}' 
            AND hh = '23'
            AND order_status IN ('finish','process')
            AND TO_CHAR(create_time,'yyyymmdd') >= '${today-31}'
            and order_status <> 'cancel'
        ) a 
    INNER JOIN (
        SELECT  
            order_code,sap_product_code AS material_code,unit_no,unit_name,nvl(real_ship_num,order_num) order_num
        FROM  udi.ods_supc_gyl_t_hi_order_item_hh_df 
        WHERE ds = '${today-1}' 
            AND hh = '23'
            AND item_status IN ('ready','delivery','init','receipt')
            AND nvl(real_ship_num,order_num) > 0
            and item_status <> 'cancel'
    ) b 
    ON a.order_code = b.order_code
    JOIN argo_2.ads_algo_gyl_base_organization_day_df c
    ON c.customer_code = a.customer_code
    and c.ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
    GROUP BY 
        c.pos_store_id
       ,b.material_code
       ,order_date
),
check as (
    select shop_id,material_code,material_name,recommendnum,ds
    from argo_2.dwd_algo_material_recommend_check_df
    where ds > concat('${today-31}','11') and ds like '%11'
)

select b.shop_id,b.material_code,SUBSTRING(b.ds,1,8),b.recommendnum,
    a.order_num,order_date,a.unit_name,
    b.material_name
from real_order a
right join check b
on a.pos_store_id = b.shop_id
and a.material_code = b.material_code
-- and to_char(date_add(to_date(order_date,'yyyymmdd'),-1),'yyyymmdd') = SUBSTRING(b.ds,1,8)
and order_date = SUBSTRING(b.ds,1,8)
ORDER BY order_date desc
;
select shop_id,material_code,to_char(change_time,'yyyymmdd'),count(distinct material_unit)
from udi.ods_chain_scm_material_change_record_hi
    where ds >= '20260201'
    and change_type_name in ('订单销售出库','开货收货入库')
group by shop_id,material_code,to_char(change_time,'yyyymmdd')
HAVING count(distinct material_unit)>1

with t as (
    select shop_id,max(shop_name),material_code,max(material_name) material_name,to_char(change_time,'yyyymmdd') change_time,change_type_name,sum(change_amount) sum_change_amount,max(material_unit) material_unit
    from udi.ods_chain_scm_material_change_record_hi
    where ds >= '20260201'
    and change_type_name in ('订单销售出库','开货收货入库')
    group by shop_id,material_code,to_char(change_time,'yyyymmdd'),change_type_name
    order by shop_id,material_code,change_time,change_type_name desc
),
t1 as (
    select nvl(a.shop_id,b.shop_id) shop_id,
        nvl(a.material_code,b.material_code) material_code,
        nvl(a.material_name,b.material_name) material_name,
        nvl(a.change_time,b.change_time) change_time,
        nvl(a.material_unit,b.material_unit) material_unit,
        case when a.sum_change_amount is null then '无收货'
        when b.sum_change_amount is null then '无出库'
        else abs(a.sum_change_amount/b.sum_change_amount) end as bj,
        a.sum_change_amount as ru,b.sum_change_amount as chu
    from
    (select *
    from t
    where change_type_name='开货收货入库') a
    full join
    (select *
    from t
    where change_type_name='订单销售出库') b
    on a.shop_id=b.shop_id
    and a.material_code=b.material_code
    and a.change_time=b.change_time
)

select *
from t1
order by shop_id,material_code,change_time
;





with real_order AS (
    SELECT 
        c.pos_store_id
       ,b.material_code
       ,max(b.unit_no) unit_no
       ,MAX(unit_name) AS unit_name
       ,order_date
       ,sum(order_num) order_num
    FROM (
        SELECT  
            order_code,customer_code,to_char(create_time,'yyyymmdd') AS order_date
        FROM udi.ods_supc_gyl_t_hi_order_hh_df 
        WHERE ds = '${today-1}' 
            AND hh = '23'
            AND order_status IN ('finish','process')
            AND TO_CHAR(create_time,'yyyymmdd') >= '${today-31}'
            and order_status <> 'cancel'
        ) a 
    INNER JOIN (
        SELECT  
            order_code,sap_product_code AS material_code,unit_no,unit_name,nvl(real_ship_num,order_num) order_num
        FROM  udi.ods_supc_gyl_t_hi_order_item_hh_df 
        WHERE ds = '${today-1}' 
            AND hh = '23'
            AND item_status IN ('ready','delivery','init','receipt')
            AND nvl(real_ship_num,order_num) > 0
            and item_status <> 'cancel'
    ) b 
    ON a.order_code = b.order_code
    JOIN argo_2.ads_algo_gyl_base_organization_day_df c
    ON c.customer_code = a.customer_code
    and c.ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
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
order_data as (
    select pos_store_id,material_code,
        COLLECT_LIST(
        NAMED_STRUCT(
        'order_date', order_date,
        'order_num', order_num,
        'date_attribute', date_attribute,
        'unit_no', unit_no,
        'unit_name', unit_name
        )) order_data
    from (
        select a.pos_store_id,a.material_code,a.order_date,a.unit_no,a.unit_name,a.order_num,b.date_attribute
        from real_order a
        left join gdf b
        on a.order_date = b.rq
        order by a.pos_store_id,a.material_code,a.order_date
    )
    group by pos_store_id,material_code
)

select pos_store_id,material_code
    ,to_json(order_data)
from order_data
where pos_store_id='EF34CB0078000000C00000000014B02D'
and material_code='4042142'


create table argo_2.dwd_jxc_algo_smooth_material_ai_result_df(
    pos_store_id string COMMENT 'pos门店id',
    store_name string COMMENT '门店名称',
    material_code string COMMENT '物料编码',
    material_name string COMMENT '物料名称',
    order_data string COMMENT '订货数据',
    response string COMMENT '大模型结果'
) PARTITIONED BY (ds STRING) 
TBLPROPERTIES ('comment'='大模型生成平滑物料')
; 

select pos_store_id,store_name,material_code,material_name,
    if(response like '{%' and response like '%}' ,GET_JSON_OBJECT(response,'$.是否做过平滑订货'),'否') smooth,
    if(response like '{%' and response like '%}' ,GET_JSON_OBJECT(response,'$.平滑数量'),'-1') smooth_num,
    response,order_data
from argo_2_dev.smooth_test_check_df
where ds = '20260228' max_pt('argo_2_dev.smooth_test_check_df')

北京新四十三店

select pos_store_id,store_name,material_code,material_name,
    if(response like '{%' and response like '%}' ,GET_JSON_OBJECT(response,'$.是否做过平滑订货'),'否') smooth,
    if(response like '{%' and response like '%}' ,GET_JSON_OBJECT(response,'$.平滑数量'),'-1') smooth_num,
    response,order_data
from argo_2.dwd_jxc_algo_smooth_material_ai_result_df
where ds = max_pt('argo_2.dwd_jxc_algo_smooth_material_ai_result_df')
limit 1000

create table if not EXISTS argo_2.dwd_jxc_algo_smooth_material_details_mf (
    pos_store_id string comment 'pos门店id',
    store_name string comment '门店名称',
    material_code string comment '物料编码',
    material_name string comment '物料名称',
    is_smooth string comment '是否平滑订货',
    smooth_num float comment '平滑数量'
)
PARTITIONED BY (ds STRING) 
TBLPROPERTIES ('comment'='平滑物料明细')
; 

insert overwrite table argo_2.dwd_jxc_algo_smooth_material_details_mf partition(ds='${month}')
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



insert overwrite table argo_2.dwd_jxc_algo_smooth_material_ai_result_df partition(ds='20260304')
select pos_store_id,
  store_name,
  material_code,
  material_name,
  order_data,
  response
from argo_2.dwd_jxc_algo_smooth_material_ai_result_df
where ds in ('20260303','20260302','20260301')
;


select *
from argo_2.ads_jxc_algo_smooth_ordering_multi_round_df
where ds = max_pt('argo_2.ads_jxc_algo_smooth_ordering_multi_round_df')
limit 100