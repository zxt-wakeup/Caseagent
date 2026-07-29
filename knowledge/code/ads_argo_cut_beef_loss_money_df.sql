--@exclude_input=argo_2.src_feishu_argo_mid_store_df
--odps sql 
--********************************************************************--
--创建时间:2026-06-17 10:39:17
--创建者:吴兴宇-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

-- 最大沽清时间
with 

dish_status as (
select
    a.store_code,
    a.material_code,
    b.dish_code,
    a.dish_unicode,
    a.is_sale,
    a.is_delete,
    a.pos_store_id,
    case
        when material_code in ('1000538','1013438','4023815','4061244')
            then '鲜切牛肉'
        when material_code in (
            '4060700',
            '4060701',
            '4060697',
            '4060703',
            '4053292',
            '4053294',
            '4053298',
            '4053299',
            '4053297'
        )
            then '鲜切羊肉'
        else null
    end as material_type
from argo_2.dwd_dish_status_df a 
left join (
        SELECT
  pos_store_id,
  store_code,
  store_name,
  dish_id,
  dish_code,
  dish_name,
  standard_id,
  standard_code,
  standard_name,
  unit_name,
  dish_show_name,
  dish_type,
  dish_type_parent_code,
  dish_type_parent_name,
  dish_type_children_code,
  dish_type_children_name,
  dish_short_code,
  quick_code,
  dish_unicode
 FROM cmdm.dim_itm_dish
 WHERE ds = '${today_1}'
   and is_sale = 'Y'
  and is_delete = 'N'
) b 
on a.pos_store_id = b.pos_store_id
and a.dish_unicode = b.dish_unicode
where ds = '${today_1}'
  and material_code in (
      '1000538',
      '1013438',
      '4023815',
      '4061244',
      '4060700',
      '4060701',
      '4060697',
      '4060703',
      '4053292',
      '4053294',
      '4053298',
      '4053299',
      '4053297'
  )
  and is_sale = 'Y'
  and is_delete = 'N'
)
,
gq_time as (
    select 
        g.store_name,
        g.store_code,
        g.dish_code,
        d.material_type,
        max(g.create_time) as max_create_time
    from uds.ads_itm_sell_out_increase_di g
    inner join (
        select distinct
            store_code,
            dish_code,
            material_type
        from dish_status
        where dish_code is not null
          and material_type is not null
    ) d
        on g.store_code = d.store_code
       and g.dish_code = d.dish_code
    where g.ds = '${today_1}'
      and g.adb_time = '${today_1}'
      and substr(g.create_time, 12, 8) > '08:00:00'
    and substr(g.cancle_time, 1, 10) = to_char(
            dateadd(
                to_date(substr(g.create_time, 1, 10), 'yyyy-mm-dd'),
                1,
                'dd'
            ),
            'yyyy-mm-dd'
        )
    group by
        g.store_name,
        g.store_code,
        g.dish_code,
        d.material_type
)

,sale_num as (
    select
        s.id,
        s.shop_id,
        s.shop_name,
        d.store_code,
        d.material_type,
        s.areas_id,
        s.areas_name,
        s.dish_id,
        s.dish_name,
        s.dish_code,
        s.dish_parent_class,
        s.dish_class_id,
        s.dish_class_name,
        s.dish_class_code,
        s.dish_type,
        s.standard_id,
        s.standard_name,
        s.unit,
        s.dish_price,
        s.sale_quantity,
        s.sale_money,
        s.retreat_quantity,
        s.retreat_money,
        s.gift_quantity,
        s.gift_money,
        s.free_quantity,
        s.free_money,
        s.pay_quantity,
        s.pay_money,
        s.busi_date,
        s.avg_bill_discount_money,
        s.ignore_money,
        s.gift_card_money,
        s.dish_discount_money,
        s.shop_table_num,
        s.sale_product_money,
        s.tax,
        s.net,
        s.dish_rate,
        s.exchange_rate,
        s.ts,
        s.create_time,
        s.sale_status,
        s.company_id,
        s.company_name,
        s.dr,
        s.is_mainland,
        s.coupon_quantity,
        s.coupon_money,
        s.etl_flag,
        s.etl_date,
        s.etl_time,
        s.dish_unicode
    from udi.ods_pos_rep_dish_sale_shop_df s
    inner join (
        select distinct
            pos_store_id,
            store_code,
            dish_code,
            material_type
        from dish_status
        where dish_code is not null
          and material_type is not null
    ) d
        on s.shop_id = d.pos_store_id
       and s.dish_code = d.dish_code
    where s.ds = '${today_1}'
      and replace(substr(s.busi_date, 1, 10), '-', '') = '${today_1}'
)
,table_detail as (
    select store_code,store_name,open_time,busi_table_cou
    from edw_prd.dwd_trd_pos_bill_di
    where ds =  '${today_1}'
    and pay_status = 2
    --and store_name = '北京新五十店'
    GROUP BY store_code,store_name,open_time,busi_table_cou
),
gq_sale as (
    select
        a.store_name,
        b.shop_id,
        a.dish_code,
        a.material_type,
        a.max_create_time,
        b.dish_unicode,
        b.dish_name,
        b.standard_name,
        sum(b.pay_quantity) as pay_quantity
    from gq_time a
    left join sale_num b
        on a.store_name = b.shop_name
       and a.dish_code = b.dish_code
    group by
        a.store_name,
        b.shop_id,
        a.dish_code,
        a.material_type,
        a.max_create_time,
        b.dish_unicode,
        b.dish_name,
        b.standard_name
)
,after_guqing_table as (
select
    g.store_name,
    g.shop_id,
    g.dish_code,
    g.dish_unicode,
    g.material_type,
    g.dish_name,
    g.standard_name,
    g.max_create_time,
    nvl(g.pay_quantity,0) as pay_quantity,

    sum(
        case
            when td.open_time < g.max_create_time
            then td.busi_table_cou
            else 0
        end
    ) as before_guqing_table,

    sum(
        case
            when td.open_time >= g.max_create_time
            then td.busi_table_cou
            else 0
        end
    ) as after_guqing_table,

    sum(td.busi_table_cou) as all_day_table

from gq_sale g
left join table_detail td
    on g.store_name = td.store_name
   --and substr(td.open_time, 1, 10) = substr(g.max_create_time, 1, 10)

group by
    g.store_name,
    g.shop_id,
    g.dish_code,
    g.material_type,
    g.dish_unicode,
    g.dish_name,
    g.standard_name,
    g.max_create_time,
    g.pay_quantity
)
,result as (
select     g.store_name,
    g.shop_id,
    g.dish_code,
    g.dish_unicode,
    material_type,
    g.dish_name,
    g.standard_name,
    g.max_create_time,
    g.pay_quantity,
    before_guqing_table,
    after_guqing_table,
    all_day_table,
    a.profit,
    after_guqing_table * (pay_quantity / before_guqing_table) as loss_num,
    after_guqing_table * (pay_quantity / before_guqing_table) * profit as loss_money
    from after_guqing_table AS g 
    left join (
            select
                store_name,
                dish_code,
                case
                    when actual_sale_price_ti > theory_cost_price
                        then actual_sale_price_ti - theory_cost_price
                    else actual_sale_price_ti * 0.6
                end as profit
            from uds.ads_itm_dish_rate_detail_di
            where ds =  MAX_PT('uds.ads_itm_dish_rate_detail_di')
            group by
                store_name,
                dish_code,
                actual_sale_price_ti,
                theory_cost_price
    ) a 
    on g.store_name = a.store_name
    and g.dish_code = a.dish_code
)
INSERT OVERWRITE TABLE argo_2.ads_argo_cut_beef_loss_money_df PARTITION(ds='${bizdate}')

select shop_id,store_name,material_type,sum(loss_money) as loss_money
from result
where loss_money is not null
AND shop_id is not NULL 
group by shop_id,store_name,material_type;
-- select a.store_name,
-- a.dish_code,a.max_create_time,b.dish_unicode,b.dish_name,b.standard_name,sum(b.pay_quantity) as pay_quantity
-- from gq_time a 
-- left join sale_num b 
-- on a.store_name = b.shop_name
-- and a.dish_code = b.dish_code
-- GROUP BY a.store_name,a.dish_code,a.max_create_time,b.dish_unicode,b.dish_name,b.standard_name
;


-- CREATE TABLE IF NOT EXISTS argo_2.ads_argo_cut_beef_loss_money_df(
--     shop_id STRING COMMENT "门店编码",
--     store_name STRING COMMENT "门店名称",
--     dish_type_name1 STRING COMMENT "分类",
-- 	loss_money DOUBLE COMMENT '鲜切肉损失金额'
-- ) 
-- PARTITIONED BY (ds STRING) STORED AS aliorc 
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='鲜切肉损失金额');
