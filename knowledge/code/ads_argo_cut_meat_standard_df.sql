--@exclude_input=uds.ads_fin_materials_average_price_mi
--@exclude_input=argo_2.ads_algo_gyl_base_organization_day_df
--@exclude_input=argo_2.src_feishu_argo_mid_store_df
--odps sql 
--********************************************************************--
--创建时间:2026-06-16 10:31:40
--创建者:吴兴宇-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;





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


,store_flag as (

    select store_name,store_code,pos_store_id,city_name
    from argo_2.ads_algo_gyl_base_organization_day_df
    where ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')

)
,stock_change as (
        SELECT 
        shop_id,
        shop_name,
        material_code,
        material_name,
        replace(SUBSTR(change_time, 1, 10),'-','') AS change_date,abs(change_amount) as change_amount
    FROM udi.ods_chain_scm_material_change_record_df a
    WHERE a.ds = MAX_PT('udi.ods_chain_scm_material_change_record_df')
      AND a.change_time >= TO_DATE('${today_4}', 'yyyymmdd')
      and a.change_time <= TO_DATE('${today}', 'yyyymmdd')
      AND a.change_type = 'REDUCE_SALE'
        AND material_code IN (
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
  and shop_id in (select pos_store_id from store_flag where shop_id = pos_store_id)
)
,yester_sales as (
select  shop_id,
        shop_name,
        material_code,
        material_name,
        change_date,
        sum(change_amount) as sale_num 
        from stock_change
        where change_date = '${today_1}'
        group by 
        shop_id,
        shop_name,
        material_code,
        material_name,
        change_date
)
,
T_3 as (
select pos_store_id,material_code,forecast_qty as T_3 from argo_2.ads_forecast_dish_sale_data_df
where ds = "${today_5}"
and pos_store_id in (select pos_store_id from store_flag)
  AND material_code IN (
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
 and biz_date  = "${today_1}"
)
,
T_2 as (
select pos_store_id,material_code,forecast_qty as T_2 from argo_2.ads_forecast_dish_sale_data_df
where ds = "${today_4}"
and pos_store_id in (select pos_store_id from store_flag)
  AND material_code IN (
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
 and biz_date  = "${today_1}"
),
T_1 as (
select pos_store_id,material_code,forecast_qty as T_1 from argo_2.ads_forecast_dish_sale_data_df
where ds = "${today_3}"
and pos_store_id in (select pos_store_id from store_flag)
  AND material_code IN (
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
 and biz_date  = "${today_1}"
)
-- 门店预测量
,fore as (
  select 
        a.shop_id,
        a.shop_name,
        a.material_code,
        a.material_name,
        a.change_date,
        a.sale_num ,
        b.T_3,
        c.T_2,
        d.T_1,
    case
        when a.material_code in ('1000538','1013438','4023815','4061244')
            then '鲜切牛肉'
        when a.material_code in (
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
        from yester_sales a 
        left join T_3 b 
        on a.shop_id = b.pos_store_id
        and a.material_code = b.material_code
                left join T_2 c 
        on a.shop_id = c.pos_store_id
        and a.material_code = c.material_code
                left join T_1 d 
        on a.shop_id = d.pos_store_id
        and a.material_code = d.material_code
)
-- 预测准确率
,forecast_ratio as (
select    shop_id,
          shop_name,
          change_date,
sum(abs(T_3-sale_num))/sum(sale_num) as t_3_ratio,
sum(abs(T_2-sale_num))/sum(sale_num) as t_2_ratio,
sum(abs(T_1-sale_num))/sum(sale_num) as t_1_ratio
from fore 
GROUP BY  shop_id,
          shop_name,
          change_date
)
,fore_detail as (
select shop_id,shop_name,change_date,material_type,sum(sale_num) as sale_num,sum(T_3) as T_3,sum(T_2) as T_2,sum(T_1) as T_1 from fore
GROUP BY shop_id,shop_name,change_date,material_type
)

--- 鲜切肉店天均销售额
,dish_sale AS (
    SELECT
        s.shop_id,
        s.shop_name,
        d.store_code,
        REPLACE(SUBSTR(s.busi_date, 1, 10), '-', '') AS busi_date,
        s.dish_code,
        s.dish_unicode,
        s.dish_name,
        d.material_type AS dish_parent_class,
        NVL(s.pay_money, 0) AS pay_money
    FROM udi.ods_pos_rep_dish_sale_shop_df s
    INNER JOIN (
        SELECT DISTINCT
            pos_store_id,
            store_code,
            dish_code,
            material_type
        FROM dish_status
        WHERE dish_code IS NOT NULL
          AND material_type IS NOT NULL
    ) d
        ON s.shop_id = d.pos_store_id
       AND s.dish_code = d.dish_code
    WHERE s.ds = '${today_1}'
      AND REPLACE(SUBSTR(s.busi_date, 1, 10), '-', '') = '${today_1}'
      AND s.shop_id IN (
          SELECT pos_store_id
          FROM store_flag
          WHERE shop_id = pos_store_id
      )
)

,
-- 门店昨日鲜切肉销售额明细
store_day_sale AS (
    SELECT  shop_id
           ,shop_name
           ,busi_date
           ,dish_parent_class
           ,SUM(pay_money) AS shop_day_pay_money
    FROM dish_sale
    GROUP BY shop_id
            ,shop_name
            ,busi_date
            ,dish_parent_class
)

-- ,avg_shop_day_pay_money as (
-- SELECT  
-- -- shop_id
-- --            ,shop_name
-- --            ,busi_date,
--        SUM(shop_day_pay_money) AS total_pay_money
--        ,COUNT(DISTINCT shop_id) AS shop_cnt
--        ,ROUND(SUM(shop_day_pay_money) / COUNT(DISTINCT shop_id), 2) AS avg_shop_day_pay_money
--        ,1 AS join_key
-- FROM store_day_sale)
-- -- GROUP BY shop_id
-- --            ,shop_name
-- --            ,busi_date )

-- 门店昨日总销售额
,alldish_sale AS (
    SELECT  
            shop_id,
            COUNT(DISTINCT shop_id) AS shop_cnt,
           sum(NVL(pay_money, 0)) AS all_money,
           ROUND(SUM(NVL(pay_money, 0)) / COUNT(DISTINCT shop_id), 2) AS avg_sales
           ,1 AS join_key
    FROM udi.ods_pos_rep_dish_sale_shop_df
    WHERE ds = MAX_PT('udi.ods_pos_rep_dish_sale_shop_df')
      AND REPLACE(SUBSTR(busi_date, 1, 10), '-', '') = '${today_1}'
      AND shop_id IN (
          SELECT shop_id
          FROM store_day_sale
         -- WHERE shop_id = shop_id
      )
      GROUP BY shop_id
)

-- 鲜切肉销售额占比
-- , cut_sales_ratio as (
-- SELECT  a.total_pay_money AS cut_meat_total_pay_money
--        ,a.shop_cnt AS cut_meat_shop_cnt
--        ,a.avg_shop_day_pay_money AS cut_meat_avg_shop_day_pay_money
--        ,b.all_money AS all_total_pay_money
--        ,b.shop_cnt AS all_shop_cnt
--        ,b.avg_sales AS all_avg_shop_day_pay_money
--        ,CASE
--             WHEN b.avg_sales = 0 OR b.avg_sales IS NULL THEN NULL
--             ELSE ROUND(a.avg_shop_day_pay_money / b.avg_sales, 4)
--         END AS cut_meat_avg_sales_ratio
-- FROM avg_shop_day_pay_money a
-- JOIN alldish_sale b
--   ON a.join_key = b.join_key
-- )
-- 动促优惠额
,dish_sale_task_raw as (
    select 
        s.store_code,
        s.store_name,
        s.dish_code,
        s.dish_unicode,
        d.material_type as dish_type_parent_name,
        s.dish_price,
        s.task_price,
        s.sale_quantity as task_sales_quantity,
        nvl((s.dish_price - s.task_price) * s.sale_quantity, 0) as task_sale_money
    from edw_prd.dwt_trd_dish_sale_task_shop_di s
    inner join (
        select distinct
            store_code,
            dish_code,
            material_type
        from dish_status
        where dish_code is not null
          and material_type is not null
    ) d
        on s.store_code = d.store_code
       and s.dish_code = d.dish_code
    where s.ds = '${bizdate}'
      and s.busi_date = '${bizdate}'
      and s.dr = 'N'
      and s.sale_quantity > 0
      and s.store_code in (
          select store_code
          from store_flag
      )
)
,avg_task_money as (
SELECT  store_code,store_name,dish_type_parent_name,
        SUM(task_sale_money) AS total_task_sale_money
       ,COUNT(DISTINCT store_code) AS store_cnt
       ,ROUND(SUM(task_sale_money) / COUNT(DISTINCT store_code), 2) AS avg_store_task_sale_money
FROM dish_sale_task_raw
GROUP BY store_code,store_name,dish_type_parent_name
)

-- 门店领用+废弃
,abandoned as (
        SELECT 
        shop_id,
        shop_name,
        b.city_name,
        material_code,
        material_name,
        replace(SUBSTR(change_time, 1, 10),'-','') AS change_date,abs(change_amount) as change_amount,change_type,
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
    FROM udi.ods_chain_scm_material_change_record_df a
    left join store_flag b 
    on a.shop_id = b.pos_store_id
    WHERE a.ds = MAX_PT('udi.ods_chain_scm_material_change_record_df')
      AND a.change_time >= TO_DATE('${today_4}', 'yyyymmdd')
      and a.change_time <= TO_DATE('${today}', 'yyyymmdd')
      AND a.change_type in ('REDUCE_OWN_DISH_ABANDON','REDUCE_INNER_RECEIVE','SCM_COLLECT_TYPE_01','SCM_COLLECT_TYPE_02','SCM_COLLECT_TYPE_03','SCM_COLLECT_TYPE_04','SCM_COLLECT_TYPE_05','SCM_COLLECT_TYPE_06','SCM_COLLECT_TYPE_07',
      'SCM_COLLECT_TYPE_02_CHARGE_AGAINST','SCM_COLLECT_TYPE_06_CHARGE_AGAINST','SCM_COLLECT_TYPE_07_CHARGE_AGAINST','SCM_COLLECT_TYPE_NEW_01','SCM_COLLECT_TYPE_NEW_02','SCM_COLLECT_TYPE_NEW_03',
      'SCM_COLLECT_TYPE_NEW_04','SCM_COLLECT_TYPE_NEW_05','SCM_COLLECT_TYPE_08_CHARGE_AGAINST','SCM_COLLECT_TYPE_09_CHARGE_AGAINST','SCM_COLLECT_TYPE_10_CHARGE_AGAINST','SCM_COLLECT_TYPE_11_CHARGE_AGAINST'
      ,'SCM_COLLECT_TYPE_12_CHARGE_AGAINST','SCM_COLLECT_TYPE_NEW_06','SCM_COLLECT_TYPE_13_CHARGE_AGAINST','SCM_COLLECT_TYPE_14_CHARGE_AGAINST','REDUCE_SHOP_ABANDON_OUT','WRITE_OFF_ABANDONED')
        AND material_code IN (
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
  and shop_id in (select pos_store_id from store_flag where shop_id = pos_store_id)
)

,price as (
    SELECT
  date_id,
  adb_time,
  material_code,
  city_id,
  city_name,
  city_avg_price,
  country_avg_price,
  etl_time,
  country_code,
  country_name
 FROM uds.ads_fin_materials_average_price_mi
 WHERE ms = MAX_PT('uds.ads_fin_materials_average_price_mi')
)
,yes_abandoned1 as (
select  shop_id,
        shop_name,
        a.material_code,
        material_name,
        change_date,change_type,
        material_type,
        sum(change_amount) as sale_num ,
        b.city_avg_price
        from abandoned a 
        left join price  b 
        on a.material_code = b.material_code
        AND a.city_name =b.city_name
        where change_date = '${today_1}'
        group by 
        shop_id,
        shop_name,
        a.material_code,
        material_name,
        change_date,change_type,b.city_avg_price,material_type

)

,yes_abandoned as (
    select shop_id,shop_name,material_type,sum(aband_sale_money) as aband_sale_money from (
    select 
        shop_id,shop_name,material_code,material_type,
        sale_num * city_avg_price as aband_sale_money
    from yes_abandoned1
    )
    group BY shop_id,shop_name,material_type
)
,
tb AS (

                SELECT store_code, store_name
                FROM    argo_2.ads_algo_gyl_base_organization_day_df
                WHERE   ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')

)
,st AS (
    SELECT
        a.ds,
        a.store_code,
        a.store_name,
        a.dish_code,
        MAX(a.dish_name) AS dish_name,
        MAX(d.material_type) AS dish_type_parent_name,
        MAX(a.dish_type_children_name) AS dish_type_children_name
    FROM cmdm.dim_itm_dish AS a
    JOIN tb AS b
        ON a.store_code = b.store_code
    INNER JOIN (
        SELECT DISTINCT
            store_code,
            dish_code,
            material_type
        FROM dish_status
        WHERE dish_code IS NOT NULL
          AND material_type IS NOT NULL
    ) d
        ON a.store_code = d.store_code
       AND a.dish_code = d.dish_code
    WHERE a.ds = '${today_1}'
      AND a.is_sale = 'Y'
      AND a.is_delete = 'N'
    GROUP BY
        a.ds,
        a.store_code,
        a.store_name,
        a.dish_code
)

,dish_sales as (
SELECT a.ds,a.store_name,dish_type_parent_name,COUNT(DISTINCT a.dish_code) AS dish_cnt
FROM st AS a 
WHERE store_name in (select store_name from store_flag)
group by a.ds,a.store_name,dish_type_parent_name
)

-- 鲜切肉沽清数 和鲜切肉在售数
, gq_num as (
    select
        a.store_name,
        a.material_type,
        a.gq_cnt,
        b.dish_cnt
    from (
        select
            store_name,
            material_type,
            count(dish_code) as gq_cnt
        from (
            select
                store_name,
                store_code,
                dish_code,
                material_type
            from (
                select
                    g.store_code,
                    g.store_name,
                    g.dish_code,
                    d.material_type,
                    g.adb_time,
                    g.create_time,
                    replace(substr(g.create_time, 12, 2), '-', '') as create_hh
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
                  and g.store_name in (
                      select store_name
                      from store_flag
                  )
                  and replace(substr(g.create_time, 12, 2), '-', '') < '20'
                and substr(g.create_time, 12, 8) > '08:00:00'
                and substr(g.cancle_time, 1, 10) = to_char(
            dateadd(
                to_date(substr(g.create_time, 1, 10), 'yyyy-mm-dd'),
                1,
                'dd'
            ),
            'yyyy-mm-dd'
        )
            )
            group by
                store_name,
                store_code,
                dish_code,
                material_type
        )
        group by
            store_name,
            material_type
    ) a
    left join dish_sales b
        on a.store_name = b.store_name
       and a.material_type = b.dish_type_parent_name
)

INSERT OVERWRITE TABLE argo_2.ads_argo_cut_meat_standard_df PARTITION(ds='${bizdate}')

select 
    a.shop_id,
    a.shop_name,
    a.change_date,
    round(a.sale_num,4) as sale_num,
    a.material_type,
    round(T_3,4) as T_3,
    round(T_2,4) as T_2,
    round(T_1,4) as T_1,
    round(b.all_money,4) as all_money,
    c.shop_day_pay_money,
    CAST(round(nvl(d.total_task_sale_money, 0), 4) AS DOUBLE) as task_money,
    round(nvl(e.aband_sale_money,0),4) as aband_sale_money,
    nvl(f.gq_cnt,0) as gq_cnt,
    g.dish_cnt,
    round(nvl(h.loss_money,0),4) as loss_money

from fore_detail a 
left join alldish_sale b 
on a.shop_id = b.shop_id

LEFT join store_day_sale c 
on a.shop_id = c.shop_id
AND a.material_type = c.dish_parent_class

left join avg_task_money d 
on a.shop_name = d.store_name
AND a.material_type = d.dish_type_parent_name

left join yes_abandoned e 
on a.shop_id =e.shop_id
AND a.material_type = e.material_type

left join gq_num f 
on a.shop_name = f.store_name
AND a.material_type = f.material_type

left join dish_sales g 
on a.shop_name = g.store_name
and a.material_type = g.dish_type_parent_name

left join 
(
    SELECT
  shop_id,
  store_name,
  dish_type_name1,
  loss_money
 FROM argo_2.ads_argo_cut_beef_loss_money_df
 WHERE ds = '${today_1}'
) h
on a.shop_id = h.shop_id
and a.material_type = h.dish_type_name1

;




-- CREATE TABLE IF NOT EXISTS argo_2.ads_argo_cut_meat_standard_df (
--     shop_id STRING COMMENT '门店编码',
--     shop_name STRING COMMENT '门店名称',
--     change_date STRING COMMENT '业务日期',
--     sale_num DOUBLE COMMENT '物料销量',
--     material_type STRING COMMENT '物料类型',
--     t_3 DOUBLE COMMENT 'T-3预测',
--     t_2 DOUBLE COMMENT 'T-2预测',
--     t_1 DOUBLE COMMENT 'T-1预测',
--     all_money DOUBLE COMMENT '门店总营业金额',
--     shop_day_pay_money DOUBLE COMMENT '门店鲜切肉营业额',
--     task_money DOUBLE COMMENT '动促销售金额',
--     aband_sale_money DOUBLE COMMENT '废弃+领用金额',
--     gq_cnt BIGINT COMMENT '鲜切肉沽清数量',
--     dish_cnt BIGINT COMMENT '鲜切肉在售菜品数',
--     loss_money DOUBLE COMMENT '鲜切肉损失金额'
-- )
-- PARTITIONED BY (ds STRING)
-- STORED AS ALIORC
-- TBLPROPERTIES (
--     'columnar.nested.type'='true',
--     'comment'='鲜切肉标准表'
-- )



-- ;

-- select * from argo_2_dev.ads_argo_cut_meat_standard_df
-- where ds = MAX_PT('argo_2_dev.ads_argo_cut_meat_standard_df')
