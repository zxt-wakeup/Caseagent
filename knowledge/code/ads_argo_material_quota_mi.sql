--odps sql 
--********************************************************************--
--创建时间:2026-01-26 15:07:35
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

-- 堂食营业额处理
WITH table1 AS 
(
    SELECT  a.store_code
            ,NVL(b.pos_store_id,c.pos_store_id) AS pos_store_id
            ,NVL(b.store_name,c.store_name) AS store_name
            ,REPLACE(REPLACE(SUBSTR(busi_date,1,7),'-',''),' ','') AS busi_month
            ,time_region
            ,buss_income_total
    FROM    alg_prd.ods_forecast_sale_table_basedata_di a
    LEFT JOIN   (
                    SELECT  *
                    FROM    argo_2.ads_algo_gyl_base_organization_day_df
                    WHERE   ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
                ) b
    ON      a.store_code = b.store_code
    LEFT JOIN   (
                    SELECT  *
                    FROM    argo_2.ads_algo_gyl_base_organization_day_df
                    WHERE   ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
                ) c
    ON      a.store_code = c.store_old_code
    WHERE   a.ds >= '${today_120}'
) -- 月度堂食营业额
,table_income AS 
(
    SELECT  pos_store_id
            ,store_name
            ,busi_month
            ,SUM(buss_income_total) AS fee_month_ts
    FROM    table1
    --WHERE   store_name IN ('北京新四十三店','北京六十一店','杭州二十七店','深圳五店','深圳三十六店','深圳十九店','深圳三十店','深圳十五店','深圳三十八店','深圳六十二店','深圳二十六店')
    GROUP BY pos_store_id
             ,store_name
             ,busi_month
)
,-- 外卖营业额
table_wm AS (
SELECT  data_time
        ,REPLACE(REPLACE(SUBSTR(data_time,1,6),'-',''),' ','') AS busi_month
        ,a.store_name
        ,a.store_code
        ,NVL(b.pos_store_id,c.pos_store_id) AS pos_store_id
        ,income_tax_all
FROM    argo_2.ads_algo_kry_120days_bill_df a 
    LEFT JOIN   (
                    SELECT  *
                    FROM    argo_2.ads_algo_gyl_base_organization_day_df
                    WHERE   ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
                ) b
    ON      a.store_code = b.store_code
    LEFT JOIN   (
                    SELECT  *
                    FROM    argo_2.ads_algo_gyl_base_organization_day_df
                    WHERE   ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
                ) c
    ON      a.store_code = c.store_old_code
WHERE   a.ds = MAX_PT('argo_2.ads_algo_kry_120days_bill_df')
GROUP BY data_time,busi_month,a.store_name
        ,a.store_code,NVL(b.pos_store_id,c.pos_store_id)
        ,income_tax_all
)
-- 月度外卖营业额
,table_wm_income AS (
SELECT  pos_store_id
        ,store_name
        ,busi_month
        ,SUM(income_tax_all) AS fee_month_wm
FROM    table_wm
 --WHERE   store_name IN ('北京新四十三店','北京六十一店','杭州二十七店','深圳五店','深圳三十六店','深圳十九店','深圳三十店','深圳十五店','深圳三十八店','深圳六十二店','深圳二十六店')
GROUP BY pos_store_id
         ,store_name
         ,busi_month
)
-- 总营业额 
,
all_income1 as (
select a.pos_store_id
        ,a.store_name
        ,a.busi_month
        ,fee_month_ts
        ,fee_month_wm
        ,nvl(fee_month_ts,0) + nvl(fee_month_wm,0) as fee_month
    from table_income a 
    left join table_wm_income b 
    on a.pos_store_id = b.pos_store_id
    and a.busi_month = b.busi_month
)
,all_income as (
    select pos_store_id
        ,store_name
        ,busi_month
        ,fee_month_ts
        ,fee_month_wm
        ,fee_month
        from all_income1
        where fee_month_wm<>0
        or fee_month_ts<>0
)

,-- 门店物料过去三个月开货金额
material_order_money as (
    SELECT 
        pos_store_id,store_name,material_code,create_month,create_time,receipt_num,price,total_amount,unit_no,unit_name,storage_prop
    from (
        SELECT 
            a.sap_product_code as material_code, 
            a.customer_code,
            a.create_month,
            a.create_time,
            a.receipt_num,
            unit_no,
            unit_name,
            a.price,
            nvl(a.total_amount,0) as total_amount,
            b.pos_store_id,
            b.store_name,storage_prop
        FROM (
                SELECT 
                    order_code,
                    sap_product_code,
                    customer_code,
                    REPLACE(REPLACE(SUBSTR(create_time,1,7),'-',''),' ','') as create_month,
                    create_time,
                    receipt_num,
                    unit_no,
                    unit_name,
                    price,
                    real_ship_num*price as total_amount,
                    storage_prop
                FROM 
                    udi.ods_supc_gyl_t_hi_order_item_hh_df
                WHERE 
                    ds = MAX_PT('udi.ods_supc_gyl_t_hi_order_item_hh_df')
                    AND hh = (
                            SELECT  MAX(CAST(hh AS INT))
                            FROM    udi.ods_supc_gyl_t_hi_order_item_hh_df
                            WHERE   ds = MAX_PT('udi.ods_supc_gyl_t_hi_order_item_hh_df')
                            ) 
                    and REPLACE(REPLACE(SUBSTR(create_time,1,7),'-',''),' ','') >= '${bizmonth_4}'
                    and (storage_prop <> 3 or storage_prop is null)
                    and item_status <> 'cancel'
                    -- and storage_prop =3
                GROUP BY 
                    order_code,
                    sap_product_code,
                    customer_code,
                    REPLACE(REPLACE(SUBSTR(create_time,1,7),'-',''),' ',''),
                    create_time,
                    receipt_num,
                    unit_no,
                    unit_name,
                    price,
                    real_ship_num*price,
                    total_amount,storage_prop
            ) a
        left join (
            SELECT   pos_store_id
                    ,store_code
                    ,sap_store_id
                    ,store_name
                    ,customer_code as code
            FROM    argo_2.ads_algo_gyl_base_organization_day_df
            WHERE   ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
        ) b
        on a.customer_code = b.code
    )t 
    --WHERE store_name IN ('北京新四十三店','北京六十一店','杭州二十七店','深圳五店','深圳三十六店','深圳十九店','深圳三十店','深圳十五店','深圳三十八店','深圳六十二店','深圳二十六店')
    GROUP BY pos_store_id,store_name,create_month,material_code,create_time,receipt_num,price,total_amount,unit_no,unit_name,storage_prop
)

,--配额开货物料
quota_material as (
    select *
    from argo_2.src_algo_quota_material_df
    where ds = MAX_PT('argo_2.src_algo_quota_material_df')
    and recommend_method in ('配额开货')
)
, -- 配额开货物料金额日维度
order_money_day as (
select pos_store_id,store_name,a.material_code,create_month,create_time,total_amount,storage_prop
from material_order_money a 
where EXISTS ( 
    select 1 
    from quota_material b 
    where a.material_code = b.material_code
    )
)

-- 自主开货物料月度总金额
,order_money_month as (
select pos_store_id,store_name,create_month,sum(total_amount) as total_amount
from order_money_day
group by pos_store_id,store_name,create_month
)

-- 调拨入库和出库
,material_change as (
select shop_id,shop_name,a.material_code,material_unit_code,change_amount,
    change_type,change_time from udi.ods_chain_scm_material_change_record_df a 
where a.ds = MAX_PT('udi.ods_chain_scm_material_change_record_df') 
--and shop_name IN ('北京新四十三店','北京六十一店','杭州二十七店','深圳五店','深圳三十六店','深圳十九店','深圳三十店','深圳十五店','深圳三十八店','深圳六十二店','深圳二十六店')
and REPLACE(REPLACE(SUBSTR(change_time,1,7),'-',''),' ','') >= '${bizmonth_4}'
AND change_type in ('REDUCE_ALLOCATE','ADD_ALLOCATE')
and EXISTS ( 
    select 1 
    from quota_material b 
    where a.material_code = b.material_code
    )
)

,unit AS 
(
    SELECT  *
    FROM    argo_2.dwd_jxc_scm_material_unit_base_df
    WHERE   ds = MAX_PT('argo_2.dwd_jxc_scm_material_unit_base_df')
)
-- 计算调拨入库和出库的量转开货单位
, material_change_unit AS (
select shop_id,shop_name,a.material_code,
    a.material_unit_code,change_amount,
    change_type,change_time,a.unit_no,unit.material_base_unit_code,
    nvl(change_amount*unit_denominator/unit_molecule,0) as unit_change,unit_denominator,unit_molecule 
    from (
select shop_id,shop_name,a.material_code,
    a.material_unit_code,change_amount,
    change_type,change_time,b.unit_no
    from material_change a 
left join (
    select pos_store_id,material_code,max(unit_no) as unit_no
    from material_order_money
    GROUP BY pos_store_id,material_code
) b 
on a.shop_id = b.pos_store_id
and a.material_code = b.material_code
) a
left join unit 
ON a.material_code = unit.material_code
and a.unit_no = unit.material_unit_code
)

-- 计算调拨量的总金额
, change_money as (
select shop_id,shop_name,a.material_code,change_amount,change_type,
REPLACE(REPLACE(SUBSTR(change_time,1,7),'-',''),' ','') AS change_month,
nvl(unit_change*price,0) as change_price from material_change_unit a 
left join (
select pos_store_id,material_code,avg(price) as price
from material_order_money
group by pos_store_id,material_code,price
) b 
on a.shop_id = b.pos_store_id
and a.material_code = b.material_code 
)
-- 门店月维度总调拨缺口
, trans_money as (
select shop_id,shop_name,change_month,sum(change_price) as change_price
from change_money
group by shop_id,shop_name,change_month
)

-- 配额物料总订货金额
,order_money_all as (
select pos_store_id,store_name,create_month,total_amount+nvl(change_price,0) as total_amount
from order_money_month a 
left join trans_money b 
on a.pos_store_id = b.shop_id
and a.create_month = b.change_month
)

-- 计算总订货量占总营业额的比例
,ratio as (
select a.pos_store_id,a.store_name,create_month,fee_month,total_amount,total_amount/fee_month as ratio
from order_money_all a 
left join all_income b
on a.pos_store_id = b.pos_store_id
and a.create_month = b.busi_month
where create_month <> '${month}'
)

--取配额比例的最大值
,max_ratio as (
SELECT pos_store_id,store_name,max(ratio) as ratio
from ratio
GROUP BY pos_store_id,store_name
)
-- 取上个月的总营业额
,lastmonth_incom as (
select pos_store_id,store_name,busi_month,fee_month
from all_income
where busi_month = '${bizmonth}'
and fee_month is not null
)

--- 下月门店配额使用额度
,store_quota_use as (
select a.pos_store_id,a.store_name,b.fee_month,a.ratio*b.fee_month as quota_use
from max_ratio a 
left join lastmonth_incom b
on a.pos_store_id = b.pos_store_id
)


---
---下面计算物料配额
---
-- 门店区域营业额
,area_incom as (
select pos_store_id,city_code,sum(fee_month) as store_incom from (
select a.pos_store_id,a.store_name,a.fee_month,b.city_code
from all_income a 
    LEFT JOIN   (
                    SELECT  *
                    FROM    argo_2.ads_algo_gyl_base_organization_day_df
                    WHERE   ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
                ) b
on a.pos_store_id = b.pos_store_id
where a.busi_month = '${bizmonth}'
)
GROUP BY pos_store_id,city_code
)

-- 上个月门店区域物料配额总费用
,area_material_fee as (
select a.pos_store_id,store_name,material_code,a.city_code,sum(total_amount) as material_fee,b.store_incom
from (
    SELECT 
        a.pos_store_id,a.store_name,material_code,create_month,sum(total_amount) as total_amount ,city_code
    from order_money_day a 
        LEFT JOIN   (
                    SELECT  *
                    FROM    argo_2.ads_algo_gyl_base_organization_day_df
                    WHERE   ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
                ) b
    on a.pos_store_id = b.pos_store_id
    where a.create_month = '${bizmonth}'
    GROUP BY a.pos_store_id,a.store_name,material_code,create_month,city_code
) a 
left join area_incom b 
on a.pos_store_id = b.pos_store_id 
GROUP BY a.pos_store_id,store_name,material_code,a.city_code,b.store_incom
)
-- 有开货记录的区域物料配额比例
,material_ratio as (
    select city_code,material_code,sum(material_fee)/sum(store_incom) as material_ratio
    from area_material_fee 
    where store_incom is not null 
    GROUP BY city_code,material_code
)


--物料费用占比
-- ,material_ratio as (
-- select material_code, a.city_code, area_material_fee/area_incom as material_ratio
-- from area_material_fee a
-- left join area_incom b 
-- on a.city_code = b.city_code
-- where area_incom is not null
-- )


-- 物料费用占比*门店上个月的总营业额，作为本月该门店的物料配额
,material_use as (
select a.pos_store_id,a.store_name,c.material_code,a.fee_month,b.city_code,c.material_ratio,a.fee_month*c.material_ratio as material_use
from all_income a 
    LEFT JOIN   (
                    SELECT  *
                    FROM    argo_2.ads_algo_gyl_base_organization_day_df
                    WHERE   ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
                ) b
on a.pos_store_id = b.pos_store_id
left join material_ratio c 
on b.city_code = c.city_code
where a.busi_month = '${bizmonth}'
)

--门店配额物料的平均值
, avg_material_use as (
    select pos_store_id,store_name,avg(material_use) as avg_material_use
    from material_use
    GROUP BY pos_store_id,store_name
)

--关联替换物料集和门店下月配额、物料单价
,material_use_base as (
select a.pos_store_id,a.store_name,a.material_code,material_use,b.material_group_id,c.quota_use,d.price
from material_use a 
LEFT JOIN argo_2.src_jxc_scm_material_group_relation_df AS b  ---获取物料集分类
  ON a.material_code = b.material_code
 AND b.ds = MAX_PT('argo_2.src_jxc_scm_material_group_relation_df')
 AND b.dr = 'N'
left join store_quota_use c
ON a.pos_store_id = c.pos_store_id
left join (
    select pos_store_id,material_code,max(price) as price
    from material_order_money
    GROUP BY pos_store_id,material_code
) d 
on a.pos_store_id = d.pos_store_id
and a.material_code = d.material_code
)

-- 最终区域内有开货的门店物料
,final_material_use as (
select a.pos_store_id,
        a.store_name,
        material_code,
        quota_use,
        material_use,
        price,
        avg_material_use,
        case 
            when (material_use < price and material_use < avg_material_use)
            or (price is NULL  and material_use < avg_material_use)
            then b.avg_material_use
        else material_use 
        end as material_use1
    from material_use_base a 
    left join avg_material_use b 
    on a.pos_store_id = b.pos_store_id
)

-- 没有订过货的物料
, no_order_material as (
select material_code, '1' as flag from quota_material a 
where not EXISTS (
    select 1
    from final_material_use b
    where a.material_code = b.material_code
)
)

--门店
,store_peie as (
    select pos_store_id,store_name,'1' as flag
    from material_use_base
    GROUP BY pos_store_id,store_name
)
-- 没有开货的门店物料
,no_order as (
select a.pos_store_id,a.store_name,b.material_code,c.quota_use,d.avg_material_use as material_use
from store_peie a 
left join no_order_material b 
on a.flag = b.flag
left join store_quota_use c
ON a.pos_store_id = c.pos_store_id
left join  avg_material_use d 
on a.pos_store_id = d.pos_store_id
)
,result as (
    select pos_store_id,
        store_name,
        material_code,
        quota_use,
        material_use
from final_material_use
union 
select pos_store_id,
        store_name,
        material_code,
        quota_use,
        material_use
from no_order
)
-- 门店物料价格
,store_mat_price as (
    select pos_store_id,material_code,price from (
    SELECT 
        pos_store_id,
        store_name,
        material_code,
        create_month,
        create_time,
        receipt_num,
        price,
        total_amount,
        unit_no,
        storage_prop,
        -- 为每个pos_store_id和material_code组合按create_time降序排名
        ROW_NUMBER() OVER (
            PARTITION BY pos_store_id, material_code 
            ORDER BY create_time DESC
        ) AS rn
    FROM material_order_money
    )
    where rn = 1
)
--区域物料价格
, mat_price as (
    select material_code,city_code,avg(price) as price
    from (
        select material_code,city_code,price
            from (
                SELECT 
                    a.pos_store_id,a.store_name,material_code,price,city_code
                    from material_order_money a 
                LEFT JOIN   (
                    SELECT  *
                    FROM    argo_2.ads_algo_gyl_base_organization_day_df
                    WHERE   ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
            ) b
on a.pos_store_id = b.pos_store_id
)
GROUP BY material_code,city_code,price)
    GROUP BY material_code,city_code
)
,result1 as (
select a.pos_store_id,
        a.store_name,
        a.material_code,
        a.quota_use,
        a.material_use,
        c.city_code,
        b.price as store_price,
        d.price as material_price,
        case 
        WHEN b.price > 0
            THEN CEIL(a.material_use / b.price)
        WHEN d.price > 0
            THEN CEIL(a.material_use / d.price)
        when b.price  is null and d.price is NULL 
            then 1
        end as material_use_num

from result a 
left join store_mat_price b 
on a.pos_store_id = b.pos_store_id
and a.material_code = b.material_code
LEFT JOIN   (
    SELECT  *
    FROM    argo_2.ads_algo_gyl_base_organization_day_df
    WHERE   ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
) c
on a.pos_store_id = c.pos_store_id
left join mat_price d
on a.material_code = d.material_code
and c.city_code = d.city_code
)
--物料开货单位
,store_mat_unit as (
    select pos_store_id,material_code,unit_no,unit_name from (
    SELECT 
        pos_store_id,
        store_name,
        material_code,
        create_month,
        create_time,
        receipt_num,
        price,
        total_amount,
        unit_no,
        unit_name,
        storage_prop,
        -- 为每个pos_store_id和material_code组合按create_time降序排名
        ROW_NUMBER() OVER (
            PARTITION BY pos_store_id, material_code 
            ORDER BY create_time DESC
        ) AS rn
    FROM material_order_money
    )
    where rn = 1
)
,material_unit as (
    select material_code,unit_no,unit_name from (
    SELECT 
        material_code,
        create_time,
        total_amount,
        unit_no,
        unit_name,
        -- 为每个pos_store_id和material_code组合按create_time降序排名
        ROW_NUMBER() OVER (
            PARTITION BY material_code 
            ORDER BY create_time DESC
        ) AS rn
    FROM material_order_money
    )
    where rn = 1
)
,result2 as (
select a.pos_store_id,
        a.store_name,
        a.material_code,
        a.quota_use,
        a.material_use,
        store_price,
        material_price,
        material_use_num,
        nvl(c.unit_no,d.unit_no) as unit_no,
        nvl(c.unit_name,d.unit_name) as unit_name
    from result1 a  
    left join store_mat_unit c 
    on a.pos_store_id = c.pos_store_id
    and a.material_code = c.material_code
    left join material_unit d 
    on a.material_code = d.material_code
)
,result3 as (
select  a.pos_store_id,
        a.store_name,
        a.material_code,
        a.quota_use,
        a.material_use,
        store_price,
        material_price,
        CAST(NVL(a.material_use_num * b.unit_molecule / b.unit_denominator,0) AS DOUBLE) AS material_use_num,
        b.material_base_unit_code,
        b.material_base_unit_name
        from result2 a 
        left join unit b 
        on a.material_code = b.material_code
        and a.unit_no = b.material_unit_code

)

INSERT OVERWRITE TABLE argo_2.ads_argo_material_quota_mi PARTITION(ms=${nextmonth})
select 
        UUID() AS id,
        a.pos_store_id,
        a.store_name,
        a.material_code,
        b.material_name,
        CAST(a.store_price AS DECIMAL(12,4)) as store_price, 
        CAST(a.material_price AS DECIMAL(12,4)) as material_price,
        CAST(a.material_use AS DECIMAL(12,4)) as material_use,
        CAST(a.quota_use AS DECIMAL(12,4)) as quota_use,
        CAST(a.material_use_num AS DECIMAL(12,4)) as quota_total,
        material_base_unit_code,
        material_base_unit_name,
        CONCAT(SUBSTR('${nextmonth}',1,4), '-', SUBSTR('${nextmonth}',5,2)) as quota_cycle,
        'MONTHLY' as cycle_type,
        CAST(TO_DATE(CONCAT(SUBSTR('${nextmonth}',1,4), '-', SUBSTR('${nextmonth}',5,2), '-01'), 'yyyy-mm-dd') AS DATE) as cycle_start_date,
    -- 转换为DATE类型
        CAST(LAST_DAY(TO_DATE(CONCAT(SUBSTR('${nextmonth}',1,4), '-', SUBSTR('${nextmonth}',5,2), '-01'), 'yyyy-mm-dd')) AS DATE) as cycle_end_date,
        1 as status,
        '算法' AS creator,
        GETDATE() AS create_time
from result3 a 
left join quota_material b 
on a.material_code = b.material_code
inner join (
    select pos_store_id,city_name
    from argo_2.ads_algo_gyl_base_organization_day_df
    where ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
   and city_name in ('北京市','深圳市')
) c 
on a.pos_store_id = c.pos_store_id
-- WHERE   a.store_name IN 
-- ('北京新四十三店','北京六十一店','杭州二十七店','深圳五店','深圳三十六店',
-- '深圳十九店','深圳三十店','深圳十五店','深圳三十八店','深圳六十二店','深圳二十六店'
-- )
and material_price is not null

;
-- CREATE TABLE IF NOT EXISTS argo_2_dev.ads_argo_material_quota_mi(
-- 	id STRING COMMENT 'id',
-- 	 shop_id STRING COMMENT '门店id',
-- 	 shop_name STRING COMMENT '门店名称',
-- 	 material_code STRING COMMENT '物料编码',
-- 	 material_name STRING COMMENT '物料名称',
--      store_price DECIMAL(12,4) COMMENT '门店最近开货价格',
--      material_price DECIMAL(12,4) COMMENT '区域物料平均价格',
--     material_use DECIMAL(12,4) COMMENT '门店物料配额金额',
--      quota_use DECIMAL(12,4) COMMENT '门店配额',
-- 	 quota_total DECIMAL(12,4) COMMENT '物料配额总量',
--      base_unit_code STRING COMMENT '物料基本单位编码',
--      base_unit_name STRING COMMENT '物料基本单位名称',
-- 	 quota_cycle STRING COMMENT '配额周期',
--      cycle_type STRING COMMENT '周期类型',
--      cycle_start_date DATE COMMENT '周期开始日期',
--      cycle_end_date DATE COMMENT '周期结束日期',
--      status int COMMENT '数据状态',
-- 	 creator STRING COMMENT '创建人',
-- 	 create_time DATETIME COMMENT '创建时间'
-- ) 
-- PARTITIONED BY (ms STRING) 
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='门店物料月度配额使用量');