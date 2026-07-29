--odps sql 
--********************************************************************--
--创建时间:2026-01-30 13:53:05
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

-- 门店本月已开货物料
-- 门店物料过去三个月开货金额
with material_order_money as (
    SELECT 
        pos_store_id,store_name,material_code,create_month,create_time,receipt_num,price,total_amount,unit_no
    from (
        SELECT 
            a.sap_product_code as material_code, 
            a.customer_code,
            a.create_month,
            a.create_time,
            a.receipt_num,
            unit_no,
            a.price,
            a.total_amount,
            b.pos_store_id,
            b.store_name
        FROM (
                SELECT 
                    order_code,
                    sap_product_code,
                    customer_code,
                    REPLACE(REPLACE(SUBSTR(create_time,1,7),'-',''),' ','') as create_month,
                    create_time,
                    receipt_num,
                    unit_no,
                    price,
                    total_amount
                FROM 
                    udi.ods_supc_gyl_t_hi_order_item_hh_df
                WHERE 
                    ds = MAX_PT('udi.ods_supc_gyl_t_hi_order_item_hh_df')
                    AND hh = (
                            SELECT  MAX(CAST(hh AS INT))
                            FROM    udi.ods_supc_gyl_t_hi_order_item_hh_df
                            WHERE   ds = MAX_PT('udi.ods_supc_gyl_t_hi_order_item_hh_df')
                            ) 
                    and REPLACE(REPLACE(SUBSTR(create_time,1,7),'-',''),' ','') >= '${month}'
                    and (storage_prop <> 3 or storage_prop is null)
                    and item_status <> 'cancel'
                GROUP BY 
                    order_code,
                    sap_product_code,
                    customer_code,
                    REPLACE(REPLACE(SUBSTR(create_time,1,7),'-',''),' ',''),
                    create_time,
                    receipt_num,
                    unit_no,
                    price,
                    total_amount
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
    WHERE store_name IN ('北京新四十三店','北京六十一店','杭州二十七店','深圳五店','深圳三十六店','深圳十九店','深圳三十店','深圳十五店','深圳三十八店','深圳六十二店','深圳二十六店')
    GROUP BY pos_store_id,store_name,create_month,material_code,create_time,receipt_num,price,total_amount,unit_no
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
select pos_store_id,store_name,a.material_code,create_month,create_time,total_amount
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
-- 门店月度费用
,store_quota as (
select  shop_id,
        shop_name,
        quota_use
from argo_2.ads_argo_material_quota_mi
where ms = '${month}'
GROUP BY shop_id,shop_name,quota_use
)
INSERT OVERWRITE TABLE argo_2.ads_argo_store_quota_df PARTITION(ds=${today})
select  UUID() AS id,
        a.shop_id,
        a.shop_name,
        CONCAT(SUBSTR('${month}',1,4), '-', SUBSTR('${month}',5,2)) as quota_cycle,
        quota_use as total_fee,   --门店月度总费用
        nvl(cast(b.total_amount as DOUBLE),0) as used_fee, --本月已用
        cast((quota_use - nvl(b.total_amount,0)) AS double) as  remaining_fee , -- 剩余费用
        cast((nvl(total_amount,0)/quota_use) as DOUBLE ) as fee_usage_rate,
        'MONTHLY' as sync_type,
        GETDATE() AS algorithm_sync_ime,
        GETDATE() AS create_time

from store_quota a 
left join order_money_month b
on a.shop_id = b.pos_store_id
;


-- CREATE TABLE IF NOT EXISTS argo_2.ads_argo_store_quota_df(
-- 	id STRING COMMENT 'id',
-- 	 shop_id STRING COMMENT '门店id',
-- 	 shop_name STRING COMMENT '门店名称',
-- 	 quota_cycle STRING COMMENT '配额周期',
--      total_fee DECIMAL(12,4) COMMENT '总费用',
--      used_fee DOUBLE COMMENT '已使用费用',
--      remaining_fee DOUBLE COMMENT '剩余费用',
--      fee_usage_rate DOUBLE COMMENT '费用使用率',
--      sync_type STRING COMMENT '周期类型',
--      algorithm_sync_ime STRING COMMENT '算法同步时间',
-- 	 create_time DATETIME COMMENT '创建时间'
-- ) 
-- PARTITIONED BY (ds STRING) 
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='门店日度配额使用情况');
;
;
