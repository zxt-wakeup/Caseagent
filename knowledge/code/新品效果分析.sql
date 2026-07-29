select * from  volce_cdp.ads_algo_mbr_coupon_type_p3_new_dish_coupon_df where ds='20241031';


WITH table0 as (
    select is_experiment as type,mbr_id from  volce_cdp.ads_algo_mbr_coupon_type_p3_new_dish_coupon_df where ds='20241031'
)
,
mbr_gp as (
    select type,count(1) as 总人数 from table0 GROUP BY type
),
pos_bill as (
    select a.type,c.总人数,COUNT(DISTINCT b.mbr_id) as 出单人数,sum(if(b.mbr_id is not null,1,0)) as 出单量,sum(actual_bill_money) as 总实收,
            sum(bill_origin_money - actual_bill_money) as 总优惠,
               AVG(actual_bill_money) as 桌均实收,
               avg(bill_origin_money - actual_bill_money) as 桌均优惠,
               AVG(actual_bill_money)/avg(bill_origin_money - actual_bill_money) as 桌ROI,
               null as 桌增量ROI,
               sum(actual_bill_money)/c.总人数 as 人均实收,
               sum(bill_origin_money - actual_bill_money)/c.总人数 AS 人均优惠,
               (sum(actual_bill_money)/c.总人数)/(sum(bill_origin_money - actual_bill_money)/c.总人数) AS 人ROI
                ,NULL AS 人增量ROI
                ,count(1)/c.总人数 AS 召回率
    FROM  table0 a
    INNER JOIN edw_prd.dws_mbr_pos_bill_di b on a.mbr_id=b.mbr_id
    LEFT JOIN mbr_gp c on a.type = c.type
    WHERE b.ds>='${bizday1}' and b.ds<='${bizday2}' and b.mbr_id is not NULL  GROUP BY a.type,c.总人数
)
SELECT * from pos_bill;