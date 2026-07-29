
----------part one:会员数量--------------
select substr(ds,1,6),
mbr_level_name,
count(mbr_id) 
from cmdm.dim_mbr_basic
where ds = '${end}' ----改分区ds
group by substr(ds,1,6),mbr_level_name
order by mbr_level_name ;

----------part two:会员消费额占比--------------
select
t1.mbr_level_name,sum(t2.money),t3.money2
from
(select mbr_id,
ds,
mbr_level_name,mbr_level_code
from cmdm.dim_mbr_basic
where ds = '${end}' ----改DS
)t1
join
(select
ds,
mbr_id,
sum(nvl(account_money,0)-nvl(gift_card_money,0)-nvl(points_money,0)-nvl(coupon_money,0)) money
from
edw_prd.dwd_trd_pos_bill_di
where ds like '202306%' ----改DS
and store_type = '大陆'
and nvl(mbr_id,'') <>''
AND TRIM(mbr_id) <> 'CUSTOMER-USE-FANS-MEMBER_PAY' 
AND mbr_id IS NOT NULL
group by ds, mbr_id) t2
on t1.mbr_id = t2.mbr_id
left join
(select
sum(nvl(account_money,0)-nvl(gift_card_money,0)-nvl(points_money,0)-nvl(coupon_money,0)) money2
from
edw_prd.dwd_trd_pos_bill_di
where ds like '202306%' ----改DS
and store_type = '大陆'
) t3
group by 
t3.money2,mbr_level_name;   

----------part three:会员就餐人数--------------
select
t1.mbr_level_name,count(distinct t1.mbr_id)
from
(select mbr_id,
ds, mbr_level_name
from cmdm.dim_mbr_basic
where ds >= '${start}'
and ds <= '${end}' ----改DS
)t1
join
(select
distinct ds,
mbr_id
from
edw_prd.dwd_trd_pos_bill_di
where ds >= '${start}'
and ds <= '${end}' ----改DS
and store_type = '大陆'
and nvl(mbr_id,'') <>''
AND TRIM(mbr_id) <> 'CUSTOMER-USE-FANS-MEMBER_PAY' 
AND mbr_id IS NOT NULL
) t2
on t1.mbr_id = t2.mbr_id
and t1.ds=t2.ds
group by 
t1.mbr_level_name ;


-----part five: 就餐人数&消费桌数

select
sum(person_cou) 当月就餐人数,
sum(busi_table_cou) 当月就餐桌数
from
edw_prd.dwd_trd_pos_bill_di
where ds >= '${start}' and ds <='${end}' ----改DS
and store_type = '大陆'
and nvl(mbr_id,'') <>''
AND TRIM(mbr_id) <> 'CUSTOMER-USE-FANS-MEMBER_PAY' 
AND mbr_id IS NOT NULL;


--------------part four:会员复购人数---------------------
SELECT  a.mbr_level_name
        ,COUNT(DISTINCT a.mbr_id)
FROM    (
            SELECT  mbr_id
                    ,ds
                    ,mbr_level_name
            FROM    cmdm.dim_mbr_basic
            WHERE   ds = '${last_end}'
            --ds in ('${last_end}','${end}')
        ) a
JOIN    (
            SELECT  DISTINCT
                    ds
                    ,mbr_id
            FROM    edw_prd.dwd_trd_pos_bill_di
            WHERE   ds >= '${last_start}'
            AND     ds <= '${last_end}' ----改DS
            AND     store_type = '大陆'
            AND     mbr_id IS NOT NULL
        ) b --上月
ON      
    a.mbr_id = b.mbr_id
JOIN    (
            SELECT  DISTINCT ds
                    ,mbr_id
            FROM    edw_prd.dwd_trd_pos_bill_di
            WHERE   ds >= '${last_end}'
            AND     ds <= '${end}' ----改DS
            AND     store_type = '大陆'
            AND     mbr_id IS NOT NULL
        ) c --本月
ON      b.mbr_id = c.mbr_id

GROUP BY a.mbr_level_name
;



