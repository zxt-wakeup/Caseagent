--@exclude_input=argo_2.ads_alg_ieos_marketing_calendar_df
--odps sql 
--********************************************************************--
--创建时间:2026-04-17 16:10:19
--创建者:李杰-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

-- create table if not EXISTS argo_2.dwd_jxc_ultra_short_shelf_life_df(
--     pos_store_id string comment 'pos门店id',
--     material_code string comment '物料编码',
--     t_minus1_expired_num DOUBLE comment 'T-1过期量',
--     t_expired_base_unit_num double comment 'T日过期量(基础单位)',
--     t1_expired_base_unit_num double comment 'T+1过期量(基础单位)',
--     t2_expired_base_unit_num double comment 'T+2过期量(基础单位)',
--     t3_expired_base_unit_num double comment 'T+3过期量(基础单位)',
--     t4_expired_base_unit_num double comment 'T+4过期量(基础单位)',
--     t5_expired_base_unit_num double comment 'T+5过期量(基础单位)',
--     t6_expired_base_unit_num double comment 'T+6过期量(基础单位)',
--     t7_expired_base_unit_num double comment 'T+7过期量(基础单位)',
--     is_over_short_shelf_life string comment '是否超过短保阈值'
-- ) 
-- PARTITIONED BY (ds STRING) 
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='超短保过期数量');




WITH src AS (
  SELECT
    shop_id,shop_name,
    material_code,material_name,
    to_char(inventory_date,'yyyymmdd') as inventory_date,
    from_json(
      expiring_json,
      'array<struct<expireDate:string,itemList:array<struct<num:string,unitCode:string,unitName:string>>>>'
    ) AS expiring_arr,
    row_number() over(partition by shop_id,material_code order by inventory_date desc) rn
  FROM udi.src_chain_scm_inventory_count_details_hh
  WHERE ds = max_pt('udi.src_chain_scm_inventory_count_details_hh')
  and expiring_json is not null
),
expire_level AS (
  SELECT
    shop_id,
    material_code,
    inventory_date,
    exp.expireDate AS expire_date,
    exp.itemList AS item_list
  FROM src
  LATERAL VIEW explode(expiring_arr) t AS exp
  where rn = 1
),
item_level AS (
  SELECT
    shop_id,
    material_code,
    inventory_date,
    REPLACE(expire_date,'-','') as expire_date,
    item.num AS num,
    item.unitCode AS unit_code,
    item.unitName AS unit_name
  FROM expire_level
  LATERAL VIEW explode(item_list) t AS item
),
unit_base AS (
  SELECT
    material_code,
    material_unit_code,
    unit_molecule,
    unit_denominator
  FROM argo_2.dwd_jxc_scm_material_unit_base_df
  WHERE ds = max_pt('argo_2.dwd_jxc_scm_material_unit_base_df')
),
ultra_short_shelf_material AS (
    select pos_store_id as shop_id,material_code
    from argo_2.dwd_jxc_store_material_base_df a
    where ds = max_pt('argo_2.dwd_jxc_store_material_base_df')
    and exists (
        select material_code
        from argo_2.src_scm_material_configuration_item_df b
        where ds = max_pt('argo_2.src_scm_material_configuration_item_df') 
            and config_type = "LABEL"
            and config_value = "SHORT_SHELF"
            and dr = "N"
            and a.material_code = b.material_code
    )
),
detail_level AS (
  SELECT
    i.shop_id,
    i.material_code,
    i.inventory_date,
    i.expire_date,
    i.num,
    i.unit_code,
    i.unit_name,
    CAST(i.num AS DOUBLE) * CAST(u.unit_molecule AS DOUBLE)
        / CAST(u.unit_denominator AS DOUBLE) AS expire_qty_base_unit
  FROM item_level i
  LEFT JOIN unit_base u
    ON i.material_code = u.material_code
   AND i.unit_code = u.material_unit_code
),
expire_agg AS (
  SELECT
    shop_id,
    material_code,
    inventory_date,
    expire_date,
    SUM(expire_qty_base_unit) AS expire_qty_base_unit
  FROM detail_level a
  where EXISTS (
      select 1
      from ultra_short_shelf_material b
      where a.shop_id = b.shop_id and a.material_code = b.material_code
  )
  GROUP BY
    shop_id,
    material_code,
    inventory_date,
    expire_date
)

,sale_data as (
    select a.shop_id,a.material_code,TO_CHAR(change_time, 'yyyymmdd') change_date,sum(0-change_amount) change_amount,'1' as flag
    from (
        select a.shop_id,a.material_code,min(inventory_date) inventory_date
        from expire_agg a
        inner join ultra_short_shelf_material b
        on a.shop_id = b.shop_id and a.material_code = b.material_code
        group by a.shop_id,a.material_code
    ) a
    left join udi.ods_chain_scm_material_change_record_df b
    on a.shop_id = b.shop_id
    and a.material_code = b.material_code
    and b.ds = max_pt('udi.ods_chain_scm_material_change_record_df')
    where change_type in ('REDUCE_ALLOCATE','REDUCE_SALE','REDUCE_SHOP_ABANDON_OUT','REDUCE_INGREDIENTS_ABANDON','RETURN_OCCUPIED','SCM_COLLECT_TYPE_NEW_01','SCM_COLLECT_TYPE_NEW_02','SCM_COLLECT_TYPE_NEW_03',
    'SCM_COLLECT_TYPE_NEW_04','SCM_COLLECT_TYPE_NEW_05','SCM_COLLECT_TYPE_08_CHARGE_AGAINST','SCM_COLLECT_TYPE_09_CHARGE_AGAINST','SCM_COLLECT_TYPE_10_CHARGE_AGAINST','SCM_COLLECT_TYPE_11_CHARGE_AGAINST',
    'SCM_COLLECT_TYPE_12_CHARGE_AGAINST','SCM_BORROW_REPAY_ORDER_0_LOSS','SCM_BORROW_REPAY_ORDER_1_LOSS','RETURN_RELEASE','SCM_COLLECT_TYPE_NEW_06','SCM_COLLECT_TYPE_NEW_07','SCM_COLLECT_TYPE_NEW_08',
    'SCM_COLLECT_TYPE_14_CHARGE_AGAINST','SCM_COLLECT_TYPE_15_CHARGE_AGAINST','SCM_SHUHAI_TRANSFER_OUT','SCM_SHUHAI_TRANSFER_GOODS_OUT')
    and TO_CHAR(change_time, 'yyyymmdd') >= a.inventory_date
    and TO_CHAR(change_time, 'yyyymmdd') <= '${today-1}'
    AND not EXISTS(
        SELECT 1 
        FROM argo_2.src_scm_material_configuration_item_df AS d
        WHERE d.ds = MAX_PT('argo_2.src_scm_material_configuration_item_df')
            AND a.material_code = d.material_code
            AND d.dr = 'N' and d.config_type = 'LABEL'
            AND d.config_value = 'WASTAGE'
    )
    group by a.shop_id,a.material_code,TO_CHAR(change_time, 'yyyymmdd')

    union all
    select shop_id,material_code,change_date,sum(change_amount) change_amount,flag
    from (
        select t1.shop_id,t1.material_code,exploded_date as change_date,
            cast(if(date_attribute=1,top_table2,low_table2) as double) as change_amount,'2' as flag
        from (
            select shop_id,material_code,to_char(exploded_date,'yyyymmdd') exploded_date
            from (
                select a.shop_id,a.material_code,min(inventory_date) inventory_date
                from expire_agg a
                inner join ultra_short_shelf_material b
                on a.shop_id = b.shop_id and a.material_code = b.material_code
                group by a.shop_id,a.material_code
            ) a
            LATERAL VIEW explode(
                sequence(
                    to_date(inventory_date,'yyyymmdd'),
                    to_date('${today-1}', 'yyyymmdd'),
                    interval 1 day
                )
            ) exploded_table AS exploded_date
            where to_date(inventory_date, 'yyyymmdd') <= to_date('${today-1}', 'yyyymmdd')
            and EXISTS (
                SELECT 1 
                FROM argo_2.src_scm_material_configuration_item_df AS d
                WHERE d.ds = MAX_PT('argo_2.src_scm_material_configuration_item_df')
                    AND a.material_code = d.material_code
                    AND d.dr = 'N' and d.config_type = 'LABEL'
                    AND d.config_value = 'WASTAGE'
            )
        ) t1
        left join argo_2.ads_alg_ieos_marketing_calendar_df t2
        on t1.exploded_date = t2.TO_CHAR(use_date,'yyyymmdd')
        and t2.ds = max_pt('ads_alg_ieos_marketing_calendar_df')
        left join argo_2.dwd_small_start_inventory_df t3
        on t1.shop_id = t3.shop_id
        and t1.material_code = t3.material_code
        and t3.ds = max_pt('argo_2.dwd_small_start_inventory_df')
        union all
        select a.shop_id,a.material_code,TO_CHAR(change_time, 'yyyymmdd') change_date,0-change_amount change_amount,'2' as flag
        from (
            select a.shop_id,a.material_code,min(inventory_date) inventory_date
            from expire_agg a
            inner join ultra_short_shelf_material b
            on a.shop_id = b.shop_id and a.material_code = b.material_code
            group by a.shop_id,a.material_code
        ) a
        left join udi.ods_chain_scm_material_change_record_df b
        on a.shop_id = b.shop_id
        and a.material_code = b.material_code
        and b.ds = max_pt('udi.ods_chain_scm_material_change_record_df')
        where change_type in ('REDUCE_ALLOCATE','REDUCE_SHOP_ABANDON_OUT','REDUCE_INGREDIENTS_ABANDON','RETURN_OCCUPIED','SCM_COLLECT_TYPE_NEW_01','SCM_COLLECT_TYPE_NEW_02','SCM_COLLECT_TYPE_NEW_03',
        'SCM_COLLECT_TYPE_NEW_04','SCM_COLLECT_TYPE_NEW_05','SCM_COLLECT_TYPE_08_CHARGE_AGAINST','SCM_COLLECT_TYPE_09_CHARGE_AGAINST','SCM_COLLECT_TYPE_10_CHARGE_AGAINST','SCM_COLLECT_TYPE_11_CHARGE_AGAINST',
        'SCM_COLLECT_TYPE_12_CHARGE_AGAINST','SCM_BORROW_REPAY_ORDER_0_LOSS','SCM_BORROW_REPAY_ORDER_1_LOSS','RETURN_RELEASE','SCM_COLLECT_TYPE_NEW_06','SCM_COLLECT_TYPE_NEW_07','SCM_COLLECT_TYPE_NEW_08',
        'SCM_COLLECT_TYPE_14_CHARGE_AGAINST','SCM_COLLECT_TYPE_15_CHARGE_AGAINST','SCM_SHUHAI_TRANSFER_OUT','SCM_SHUHAI_TRANSFER_GOODS_OUT')
        and TO_CHAR(change_time, 'yyyymmdd') >= a.inventory_date
        and TO_CHAR(change_time, 'yyyymmdd') <= '${today-1}'
        AND EXISTS(
            SELECT 1 
            FROM argo_2.src_scm_material_configuration_item_df AS d
            WHERE d.ds = MAX_PT('argo_2.src_scm_material_configuration_item_df')
                AND a.material_code = d.material_code
                AND d.dr = 'N' and d.config_type = 'LABEL'
                AND d.config_value = 'WASTAGE'
        )
    )
    group by shop_id,material_code,change_date,flag


    union all

    select a.shop_id,a.material_code,b.biz_date change_date,b.forecast_qty change_amount,'3' as flag
    from (
        select a.shop_id,a.material_code
        from expire_agg a
        inner join ultra_short_shelf_material b
        on a.shop_id = b.shop_id and a.material_code = b.material_code
        group by a.shop_id,a.material_code 
    ) a
    inner join argo_2.ads_forecast_dish_sale_data_df b
    on a.shop_id = b.pos_store_id
    and a.material_code = b.material_code
    and b.ds = max_pt('argo_2.ads_forecast_dish_sale_data_df')
    and biz_date >= '${today}'
    and biz_date <= '${today+7}'
)
,daily_base as (
    select
        shop_id,
        material_code,
        inventory_date,
        biz_date,
        sum(expire_qty) as expire_qty,
        sum(sale_qty) as sale_qty
    from (
        select
            shop_id,
            material_code,
            inventory_date,
            expire_date as biz_date,
            expire_qty_base_unit as expire_qty,
            cast(0 as double) as sale_qty
        from expire_agg

        union all

        select
            s.shop_id,
            s.material_code,
            e.inventory_date,
            s.change_date as biz_date,
            cast(0 as double) as expire_qty,
            cast(s.change_amount as double) as sale_qty
        from sale_data s
        inner join (
            select distinct
                shop_id,
                material_code,
                inventory_date
            from expire_agg
        ) e
        on s.shop_id = e.shop_id
        and s.material_code = e.material_code
    ) t
    group by
        shop_id,
        material_code,
        inventory_date,
        biz_date
)

,carry_step1 as (
    select
        shop_id,
        material_code,
        inventory_date,
        biz_date,
        expire_qty,
        sale_qty,
        sum(sale_qty - expire_qty) over(
            partition by shop_id,material_code,inventory_date
            order by biz_date
            rows between unbounded preceding and current row
        ) as raw_balance
    from daily_base
)

,carry_step2 as (
    select
        shop_id,
        material_code,
        inventory_date,
        biz_date,
        expire_qty,
        sale_qty,
        raw_balance
            - least(
                min(raw_balance) over(
                    partition by shop_id,material_code,inventory_date
                    order by biz_date
                    rows between unbounded preceding and current row
                ),
                0
            ) as carry_sale_qty
    from carry_step1
)

,result as (
    select
        shop_id,
        material_code,
        inventory_date,
        biz_date,
        expire_qty,
        sale_qty,
        carry_sale_qty,
        lag(carry_sale_qty,1,0) over(
            partition by shop_id,material_code,inventory_date
            order by biz_date
        ) as prev_carry_sale_qty,
        sale_qty + lag(carry_sale_qty,1,0) over(
            partition by shop_id,material_code,inventory_date
            order by biz_date
        ) as available_sale_qty,
        greatest(
            expire_qty - sale_qty - lag(carry_sale_qty,1,0) over(
                partition by shop_id,material_code,inventory_date
                order by biz_date
            ),
            0
        ) as final_expire_qty
    from carry_step2
)

,yesterday_fix_base as (
    select
        a.shop_id,
        a.material_code,
        a.inventory_date,
        '${today-1}' as biz_date,
        cast(nvl(b.expire_qty_base_unit, 0) as double) as expire_qty,
        cast(nvl(c.change_amount, 0) as double) as sale_qty,
        cast(0 as double) as prev_carry_sale_qty,
        cast(nvl(c.change_amount, 0) as double) as available_sale_qty,
        case
            when a.inventory_date = '${today}' then cast(0 as double)
            when a.inventory_date = '${today-1}' then greatest(
                cast(nvl(b.expire_qty_base_unit, 0) as double) - cast(nvl(c.change_amount, 0) as double),
                0
            )
        end as final_expire_qty,
        cast(0 as double) as carry_sale_qty
    from (
        select distinct
            shop_id,
            material_code,
            inventory_date
        from expire_agg
        where inventory_date in ('${today}','${today-1}')
    ) a
    left join expire_agg b
    on a.shop_id = b.shop_id
    and a.material_code = b.material_code
    and a.inventory_date = b.inventory_date
    and b.expire_date = '${today-1}'
    left join sale_data c
    on a.shop_id = c.shop_id
    and a.material_code = c.material_code
    and c.change_date = '${today-1}'
)

,final_result as (
    select
        shop_id,
        material_code,
        inventory_date,
        biz_date,
        expire_qty,
        sale_qty,
        prev_carry_sale_qty,
        available_sale_qty,
        final_expire_qty,
        carry_sale_qty
    from result
    where not (
        biz_date = '${today-1}'
        and inventory_date in ('${today}','${today-1}')
    )

    union all

    select
        shop_id,
        material_code,
        inventory_date,
        biz_date,
        expire_qty,
        sale_qty,
        prev_carry_sale_qty,
        available_sale_qty,
        final_expire_qty,
        carry_sale_qty
    from yesterday_fix_base
)

,wide_result as (
    select
        shop_id,
        material_code,
        inventory_date,
        max(case when biz_date = to_char(dateadd(to_date('${today}','yyyymmdd'),-1,'dd'),'yyyymmdd') then final_expire_qty else 0 end) as yesterday_expired_base_unit_num,
        max(case when biz_date = '${today}' then final_expire_qty else 0 end) as t_expired_base_unit_num,
        max(case when biz_date = to_char(dateadd(to_date('${today}','yyyymmdd'),1,'dd'),'yyyymmdd') then final_expire_qty else 0 end) as t1_expired_base_unit_num,
        max(case when biz_date = to_char(dateadd(to_date('${today}','yyyymmdd'),2,'dd'),'yyyymmdd') then final_expire_qty else 0 end) as t2_expired_base_unit_num,
        max(case when biz_date = to_char(dateadd(to_date('${today}','yyyymmdd'),3,'dd'),'yyyymmdd') then final_expire_qty else 0 end) as t3_expired_base_unit_num,
        max(case when biz_date = to_char(dateadd(to_date('${today}','yyyymmdd'),4,'dd'),'yyyymmdd') then final_expire_qty else 0 end) as t4_expired_base_unit_num,
        max(case when biz_date = to_char(dateadd(to_date('${today}','yyyymmdd'),5,'dd'),'yyyymmdd') then final_expire_qty else 0 end) as t5_expired_base_unit_num,
        max(case when biz_date = to_char(dateadd(to_date('${today}','yyyymmdd'),6,'dd'),'yyyymmdd') then final_expire_qty else 0 end) as t6_expired_base_unit_num,
        max(case when biz_date = to_char(dateadd(to_date('${today}','yyyymmdd'),7,'dd'),'yyyymmdd') then final_expire_qty else 0 end) as t7_expired_base_unit_num,
        sum(expire_qty) as total_expired_base_unit_num,
        sum(sale_qty) as total_sale_base_unit_num
    from final_result
    where biz_date >= to_char(dateadd(to_date('${today}','yyyymmdd'),-1,'dd'),'yyyymmdd')
    and biz_date <= to_char(dateadd(to_date('${today}','yyyymmdd'),7,'dd'),'yyyymmdd')
    group by
        shop_id,
        material_code,
        inventory_date
)


-- select
--     a.shop_id,
--     shop_name,
--     a.material_code,
--     material_name,
--     a.inventory_date,
--     yesterday_expired_base_unit_num,
--     t_expired_base_unit_num,
--     t1_expired_base_unit_num,
--     t2_expired_base_unit_num,
--     t3_expired_base_unit_num,
--     t4_expired_base_unit_num,
--     t5_expired_base_unit_num,
--     t6_expired_base_unit_num,
--     t7_expired_base_unit_num,
--     total_expired_base_unit_num,
--     total_sale_base_unit_num,
--     expiring_arr
-- from wide_result a 
-- left join src b
-- on a.shop_id = b.shop_id
-- and a.material_code = b.material_code
-- and b.rn=1
-- ;



,material_raplace AS (
    SELECT  material_group_id,material_code,material_name,sap_unit_code,sap_unit_name,CAST(conversion_scale AS DOUBLE ) AS conversion_scale
    FROM argo_2.src_jxc_scm_material_group_relation_df
    WHERE ds = MAX_PT('argo_2.src_jxc_scm_material_group_relation_df')
        AND dr = 'N'
)

,expired_base as (
    select
        shop_id,
        material_code,
        inventory_date,
        yesterday_expired_base_unit_num,
        t_expired_base_unit_num,
        t1_expired_base_unit_num,
        t2_expired_base_unit_num,
        t3_expired_base_unit_num,
        t4_expired_base_unit_num,
        t5_expired_base_unit_num,
        t6_expired_base_unit_num,
        t7_expired_base_unit_num,
        total_expired_base_unit_num,
        total_sale_base_unit_num
    from wide_result 
)

,group_expired_base as (
    select shop_id,material_code,
        group_yesterday_expired_base_unit_num,
        group_t_expired_base_unit_num,
        group_t1_expired_base_unit_num,
        group_t2_expired_base_unit_num,
        group_t3_expired_base_unit_num,
        group_t4_expired_base_unit_num,
        group_t5_expired_base_unit_num,
        group_t6_expired_base_unit_num,
        group_t7_expired_base_unit_num
    from (
        select
            a.shop_id,b.material_code,
            group_yesterday_expired_base_unit_num/conversion_scale as group_yesterday_expired_base_unit_num,
            group_t_expired_base_unit_num/conversion_scale as group_t_expired_base_unit_num,
            group_t1_expired_base_unit_num/conversion_scale as group_t1_expired_base_unit_num,
            group_t2_expired_base_unit_num/conversion_scale as group_t2_expired_base_unit_num,
            group_t3_expired_base_unit_num/conversion_scale as group_t3_expired_base_unit_num,
            group_t4_expired_base_unit_num/conversion_scale as group_t4_expired_base_unit_num,
            group_t5_expired_base_unit_num/conversion_scale as group_t5_expired_base_unit_num,
            group_t6_expired_base_unit_num/conversion_scale as group_t6_expired_base_unit_num,
            group_t7_expired_base_unit_num/conversion_scale as group_t7_expired_base_unit_num
        from (
            select a.shop_id,b.material_group_id,
                sum(yesterday_expired_base_unit_num * conversion_scale) group_yesterday_expired_base_unit_num,
                sum(t_expired_base_unit_num * conversion_scale) group_t_expired_base_unit_num,
                sum(t1_expired_base_unit_num * conversion_scale) group_t1_expired_base_unit_num,
                sum(t2_expired_base_unit_num * conversion_scale) group_t2_expired_base_unit_num,
                sum(t3_expired_base_unit_num * conversion_scale) group_t3_expired_base_unit_num,
                sum(t4_expired_base_unit_num * conversion_scale) group_t4_expired_base_unit_num,
                sum(t5_expired_base_unit_num * conversion_scale) group_t5_expired_base_unit_num,
                sum(t6_expired_base_unit_num * conversion_scale) group_t6_expired_base_unit_num,
                sum(t7_expired_base_unit_num * conversion_scale) group_t7_expired_base_unit_num
            from expired_base a
            INNER JOIN material_raplace b
            ON a.material_code = b.material_code
            GROUP BY a.shop_id,b.material_group_id
        ) a
        INNER JOIN material_raplace b
        on a.material_group_id = b.material_group_id
        union 
        select a.shop_id,a.material_code,
            yesterday_expired_base_unit_num as group_yesterday_expired_base_unit_num,
            t_expired_base_unit_num as group_t_expired_base_unit_num,
            t1_expired_base_unit_num as group_t1_expired_base_unit_num,
            t2_expired_base_unit_num as group_t2_expired_base_unit_num,
            t3_expired_base_unit_num as group_t3_expired_base_unit_num,
            t4_expired_base_unit_num as group_t4_expired_base_unit_num,
            t5_expired_base_unit_num as group_t5_expired_base_unit_num,
            t6_expired_base_unit_num as group_t6_expired_base_unit_num,
            t7_expired_base_unit_num as group_t7_expired_base_unit_num
        from expired_base a
        left join material_raplace b  
        ON a.material_code = b.material_code
        where b.material_group_id is null
    ) a
    where EXISTS (
        select 1
        from ultra_short_shelf_material b
        where a.shop_id = b.shop_id
        and a.material_code = b.material_code
    )
)
,dwl_wlj_expired as (
    select a.shop_id,a.material_code,
        a.inventory_date,
        yesterday_expired_base_unit_num,
        t_expired_base_unit_num,
        t1_expired_base_unit_num,
        t2_expired_base_unit_num,
        t3_expired_base_unit_num,
        t4_expired_base_unit_num,
        t5_expired_base_unit_num,
        t6_expired_base_unit_num,
        t7_expired_base_unit_num,
        group_yesterday_expired_base_unit_num,
        group_t_expired_base_unit_num,
        group_t1_expired_base_unit_num,
        group_t2_expired_base_unit_num,
        group_t3_expired_base_unit_num,
        group_t4_expired_base_unit_num,
        group_t5_expired_base_unit_num,
        group_t6_expired_base_unit_num,
        group_t7_expired_base_unit_num
    from expired_base a
    left join group_expired_base b
    on a.shop_id = b.shop_id
    and a.material_code = b.material_code
)




insert overwrite table argo_2.dwd_jxc_ultra_short_shelf_life_df partition(ds = '${todayhh}')
SELECT
  u.shop_id,
  u.material_code,
  COALESCE(ROUND(r.group_yesterday_expired_base_unit_num,5), 0.0) AS yesterday_expired_base_unit_num,
  COALESCE(ROUND(r.group_t_expired_base_unit_num,5), 0.0) AS t_expired_base_unit_num,
  COALESCE(ROUND(r.group_t1_expired_base_unit_num,5), 0.0) AS t1_expired_base_unit_num,
  COALESCE(ROUND(r.group_t2_expired_base_unit_num,5), 0.0) AS t2_expired_base_unit_num,
  COALESCE(ROUND(r.group_t3_expired_base_unit_num,5), 0.0) AS t3_expired_base_unit_num,
  COALESCE(ROUND(r.group_t4_expired_base_unit_num,5), 0.0) AS t4_expired_base_unit_num,
  COALESCE(ROUND(r.group_t5_expired_base_unit_num,5), 0.0) AS t5_expired_base_unit_num,
  COALESCE(ROUND(r.group_t6_expired_base_unit_num,5), 0.0) AS t6_expired_base_unit_num,
  COALESCE(ROUND(r.group_t7_expired_base_unit_num,5), 0.0) AS t7_expired_base_unit_num,
  CASE
    WHEN u.shop_id IS NOT NULL THEN '是'
    ELSE '否'
  END AS is_over_short_shelf_life,
  COALESCE(ROUND(r.yesterday_expired_base_unit_num,5), 0.0) AS d_yesterday_expired_base_unit_num,
  COALESCE(ROUND(r.t_expired_base_unit_num,5), 0.0) AS d_t_expired_base_unit_num,
  COALESCE(ROUND(r.t1_expired_base_unit_num,5), 0.0) AS d_t1_expired_base_unit_num,
  COALESCE(ROUND(r.t2_expired_base_unit_num,5), 0.0) AS d_t2_expired_base_unit_num,
  COALESCE(ROUND(r.t3_expired_base_unit_num,5), 0.0) AS d_t3_expired_base_unit_num,
  COALESCE(ROUND(r.t4_expired_base_unit_num,5), 0.0) AS d_t4_expired_base_unit_num,
  COALESCE(ROUND(r.t5_expired_base_unit_num,5), 0.0) AS d_t5_expired_base_unit_num,
  COALESCE(ROUND(r.t6_expired_base_unit_num,5), 0.0) AS d_t6_expired_base_unit_num,
  COALESCE(ROUND(r.t7_expired_base_unit_num,5), 0.0) AS d_t7_expired_base_unit_num
FROM ultra_short_shelf_material u
left join dwl_wlj_expired r
on u.shop_id = r.shop_id 
and u.material_code = r.material_code
;
