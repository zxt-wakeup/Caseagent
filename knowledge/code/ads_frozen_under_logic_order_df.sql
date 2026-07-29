--odps sql 
--********************************************************************--
--create time:2025-10-23 14:48:55
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH base AS (
    SELECT
        shop_id,
        store_code,
        material_code,
        stock_day,
        ds,             --订货日期
        recommendnum,
        sell_num_avg_begin_inventory,
        final_date,
        is_order_day,
        sumsale,
        rn,
        real_order,
        order_type,
        ratio1,
        ratio2,
        hecha_group,
        develiver_date --到货日期
    FROM
        argo_2.ads_frozen_open_daystock_df
    WHERE
        hs = '${todayhh}' 

)
-- 筛选 develiver_date 小于等于 {today} 的数据并按 develiver_date 降序排名
,smaller_than_today AS (
    SELECT
        shop_id,
        store_code,
        material_code,
        real_order,
        rn,
        ds,
        stock_day,
        final_date,
        hecha_group,
        DENSE_RANK() OVER (PARTITION BY store_code, material_code ORDER BY develiver_date DESC) as rn_rank,
        develiver_date
    FROM
        base
    WHERE
        develiver_date <= '${today}'
        and ds<=develiver_date
       --and real_order > 0
)
-- 计算 develiver_date 小于等于 {today} 且 rn_rank 最小的两组 real_order 之和
,sum_smaller_than_today AS (
    SELECT
        store_code,
        material_code,
        SUM(real_order) as sum_real_order_smaller
    FROM
        smaller_than_today
    WHERE
        rn_rank <= 2
    GROUP BY
        store_code,
        material_code
)
-- 计算 develiver_date 大于 {today} 的 real_order 之和
,sum_larger_than_today AS (
    SELECT
        store_code,
        material_code,
        SUM(real_order) as sum_real_order_larger
    FROM
        base
    WHERE
        develiver_date > '${today}'
        --and ds = '${today}'
    GROUP BY
        store_code,
        material_code
)
-- 汇总两部分结果
--理论库存
,theory_inventory as (
    SELECT
    COALESCE(sst.store_code, slt.store_code) as store_code,
    COALESCE(sst.material_code, slt.material_code) as material_code,
    COALESCE(sst.sum_real_order_smaller, 0) + COALESCE(slt.sum_real_order_larger, 0) as two_real_order
FROM
    sum_smaller_than_today sst
FULL OUTER JOIN
    sum_larger_than_today slt
ON
    sst.store_code = slt.store_code AND sst.material_code = slt.material_code
    )
    
,
--本次开货日对应的实际可用日
today_open_final as (
    SELECT pos_store_id as shopid,material_code,
REPLACE(SUBSTR(GETDATE(),1,10),'-','') as ds,
final_date
from argo_2.ads_algo_strategy_final_date_df
where ds=MAX_PT('argo_2.ads_algo_strategy_final_date_df')
)

--关联过去开货日的实际可用日和当前开货日的实际可用日
,result as (
    select a.shop_id,
a.material_code,
a.ds,
a.store_code,
a.stock_day,
a.final_date,
a.rn_rank,
b.final_date as today_final_date,
TO_CHAR(DATEADD(TO_DATE(b.final_date,'yyyymmdd'),-1,'dd'),'yyyymmdd') as today_final_date_1,
a.hecha_group
from smaller_than_today a
left join today_open_final b
on a.shop_id=b.shopid
and a.material_code=b.material_code
where a.rn_rank = 2)
--and a.final_date >TO_CHAR(DATEADD(TO_DATE(b.final_date,'yyyymmdd'),-1,'dd'),'yyyymmdd')
-- 计算两次实际可用日之间的日期
-- select * from result 
-- where final_date<=today_final_date_1;
,final_date_list as (
SELECT 
    r.shop_id,
    r.material_code,
    r.store_code,
    r.ds,
    r.stock_day,
    r.final_date,
    r.today_final_date,
    replace(SUBSTR(exploded_date,1,10),'-','') as final_date_list,
    r.hecha_group
FROM 
    result r
LATERAL VIEW explode(
    sequence(
        to_date(r.final_date, 'yyyymmdd'),
        to_date(r.today_final_date_1, 'yyyymmdd'),
        interval 1 day
    )
) exploded_table AS exploded_date
where final_date<=today_final_date_1
)
--读取参考订货数据
,cankao_order as (SELECT
  pos_store_id,
  shop_name,
  material_code,
  material_name,
  store_code,
  date1,
  t_one_refer_order,
  hs
 FROM argo_2.ads_frozen_reference_order_df
 WHERE hs = MAX_PT('argo_2.ads_frozen_reference_order_df')

 )
 -- 【过去第一次开货日对应实际可用日，本次开货日对应实际可用日-1日】的参考订货
 ,refer_order_sum as (
    select a.shop_id,a.material_code,a.store_code,a.final_date,a.today_final_date,
    sum(b.t_one_refer_order) as refer_order_sum,a.hecha_group
from final_date_list a
left join cankao_order b
on a.shop_id=b.pos_store_id
and a.material_code=b.material_code
and a.final_date_list=b.date1
group by a.shop_id,a.material_code,a.store_code,a.final_date,a.today_final_date,a.hecha_group
)
--②计算理论期初库存：理论库存-【过去第一次开货日对应实际可用日，本次开货日对应实际可用日-1日】的参考订货

,begin_inventory as (
SELECT  a.store_code,
    a.material_code,
    a.two_real_order,
    b.refer_order_sum,
    CASE 
        WHEN (a.two_real_order - b.refer_order_sum) > 0 THEN (a.two_real_order - b.refer_order_sum)
        ELSE 0
    END AS difference,
    b.hecha_group
FROM theory_inventory a
left join refer_order_sum b
on a.store_code = b.store_code
and a.material_code = b.material_code
)


-- 当前开货日的备货天数
,today_stock1 as (select shopid,store_code,material_code,order_type,next_order_date,is_order_day,
IF(IF(a.is_order_day = '是',DATEDIFF(TO_DATE(a.next_order_date,'yyyymmdd'),TO_DATE(SUBSTR(IF(a.order_type = '早截单','${today+1}','${today}'),1,8),'yyyymmdd'),'dd'),0)<0,0,IF(a.is_order_day = '是',DATEDIFF(TO_DATE(a.next_order_date,'yyyymmdd'),TO_DATE(SUBSTR(IF(a.order_type = '早截单','${today+1}','${today}'),1,8),'yyyymmdd'),'dd'),0))
        AS sales_days,final_date
        from (
SELECT shopid,store_code,material_code,
REPLACE(SUBSTR(GETDATE(),1,10),'-','') as ds
,NVL(GET_JSON_OBJECT(calc_log,'$.order_type'),"") AS order_type
,NVL(GET_JSON_OBJECT(calc_log,'$.tgt_inv.next_order_date'),0) AS next_order_date
,IF (GET_JSON_OBJECT(calc_log,'$.tgt_inv.order_forbid_date_list') 
 LIKE IF(NVL(GET_JSON_OBJECT(calc_log,'$.order_type'),"") = '早截单','%${today+1}%','%${today}%'),'否','是') AS is_order_day,
 GET_JSON_OBJECT(calc_log,'$.tgt_inv.final_date') as final_date
from alg_prd.ads_material_recommend_num_di
where ds='result') a)
,day_diff as (
    select pos_store_id,material_code,day_diff from argo_2.dws_algo_day_diff_df
    where ds = MAX_PT('argo_2.dws_algo_day_diff_df')
)
--计算今天对应的实际可用日下的备货天数的参考订货合计
,today_stock as (
select shopid,store_code,t1.material_code,order_type,sales_days,final_date,day_diff
from today_stock1 t1 
left join day_diff t2
on t1.shopid=t2.pos_store_id
and t1.material_code=t2.material_code
)

,today_final_date_list as (
    SELECT 
    t.shopid,
    t.material_code,
    t.store_code,
    t.order_type,
    t.sales_days,
    t.day_diff,
    t.final_date,
    replace(SUBSTR(exploded_date,1,10),'-','') as today_final_date_list
FROM 
    today_stock t
LATERAL VIEW explode(
    sequence(
        TO_DATE(t.final_date, 'yyyymmdd'),
        DATEADD(TO_DATE(t.final_date, 'yyyymmdd'), cast(t.day_diff as int) - 1, 'dd'),
        interval 1 DAY
    )
) exploded_table AS exploded_date
WHERE 
    t.day_diff > 0

)
--计算今天对应的实际可用日下的备货天数的参考订货合计
,today_refer_order as (
    select a.shopid,a.material_code,a.store_code,a.final_date,a.day_diff,
    sum(b.t_one_refer_order) as today_refer_order_sum
from today_final_date_list a
left join cankao_order b
on a.shopid=b.pos_store_id
and a.material_code=b.material_code
and a.today_final_date_list=b.date1
group by a.shopid,a.material_code,a.store_code,a.final_date,a.day_diff)

,group_refer as (
    select shopid,material_code,store_code,today_refer_order_sum
from today_refer_order

GROUP BY shopid,material_code,store_code,today_refer_order_sum

)


INSERT OVERWRITE TABLE argo_2.ads_frozen_under_logic_order_df PARTITION (ds = '${todayhh}')  
--计算推荐量：计算推荐量：参考订货-期初库存
select a.shopid,a.material_code,a.store_code,a.today_refer_order_sum,
--b.two_real_order,b.refer_order_sum,b.difference,
    CASE 
        WHEN (a.today_refer_order_sum - b.difference) > 0 THEN (a.today_refer_order_sum - b.difference)
        ELSE 0
    END AS recommendnum,
    b.hecha_group
from group_refer a
left join begin_inventory b
on a.store_code = b.store_code
and a.material_code = b.material_code
GROUP BY a.shopid,a.material_code,a.store_code,a.today_refer_order_sum,recommendnum,b.hecha_group

;
-- CREATE TABLE IF NOT EXISTS argo_2_dev.ads_frozen_under_logic_order_df(
-- 	shopid STRING COMMENT '门店id',
-- 	 material_code STRING COMMENT '物料编码',
-- 	 store_code STRING COMMENT '门店编码',
-- 	 today_refer_order_sum STRING COMMENT '今天对应的实际可用日下的备货天数的参考订货合计',
-- 	 recommendnum STRING COMMENT '推荐订货量',
-- 	 hecha_group STRING COMMENT '分组'
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='核查兜底逻辑计算推荐订货数');



