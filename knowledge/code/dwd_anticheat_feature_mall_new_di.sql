--@exclude_input=edw_prd.dwd_mbr_score_detail_di
--@exclude_input=edw_prd.dwd_himall_order_df
--@exclude_input=cmdm.dim_pub_store_basic
--@exclude_input=edw_prd.dwd_trd_pos_bill_di
--@exclude_output=alg_prd.dwd_anticheat_feature_mall_new_di

--odps sql 
--********************************************************************--
--创建时间:2024-07-16 17:30:45
--创建者:王旭-数据 

--********************************************************************--
set odps.sql.type.system.odps2 = true;

----不同会员相同地址

with recive_detail as  
(
SELECT
      distinct 
      customer_id,CONCAT(province_name,"_",city_name,"_",address,"_",receiver) address_totall,receiver,
      province_name,city_name,address,
      longitude,latitude,mobile
      FROM
      udi.ods_himall_per_customer_receive_di
      WHERE ds>=20221228 and ds<='${bizdate}' 
      and dr='N'
    --   and  customer_id='0100000056698494'   有的会员缺失
    --   and length(mobile)=11 and length(address)>=5
      and mobile  not like '%***%'
     
)
-----经纬度信息不对的
--https://www.amap.com/?p=B0FFK4MXNM,36.188384,120.469208,   0100000054678515山东省_青岛市_汉川路卓越皇后道二期千山外15号楼一单元2902_姣姐

-- https://www.amap.com/?p=B0J21CC9HO,31.375064,120.628957, 0100000054678515江苏省_苏州市_聚元街226号万悦假日酒店_丁小雨
    --------------------------------商城订单 (
, order_mbr as 
(
SELECT
  mbr_id,
  count(order_no) 订单数,
  count(case when pay_score>0 then  order_no end ) 使用积分订单数,
  count(case when is_after_sale=1 then  order_no end ) 售后订单数 ,
  count(case when is_after_sale=1 and order_bill_time> dateadd(cast(concat(concat_ws('-', substr(${bizdate},1,4),substr(${bizdate},5,2),substr(${bizdate},7,2)),' 00:00:00')as datetime),-7,'dd') then  order_no end ) 近7天售后订单数 
 FROM edw_prd.dwd_himall_order_df
 WHERE ds = ${bizdate}
--  and mbr_id='0100000056698494'
  and order_bill_time> dateadd(cast(concat(concat_ws('-', substr(${bizdate},1,4),substr(${bizdate},5,2),substr(${bizdate},7,2)),' 00:00:00')as datetime),-90,'dd')
--  and order_bill_time>'2024-03-01 00:00:00'
--  a.ds> TO_CHAR(DATEADD(TO_DATE(b.匹配日期,"yyyymmdd"),-30,'dd'),"yyyymmdd")
 group by  mbr_id
 )

-- SELECT
--   *
--  FROM edw_prd.dwd_himall_order_df
--  WHERE ds = ${bizdate}
--   and order_bill_time> dateadd(cast(concat(concat_ws('-', substr(${bizdate},1,4),substr(${bizdate},5,2),substr(${bizdate},7,2)),' 00:00:00')as datetime),-90,'dd')

, result as   
 (select  
c.customer_id,address,mobile,
longitude,latitude,订单数,使用积分订单数,售后订单数
from  order_mbr a 
inner join  recive_detail c 
on a.mbr_id=c.customer_id)

---团伙
,address_cout   as  
(
select address,count(1) address_cout
from  result
group by  address 
order by count(1) desc 
)
, mobile_count as  
(
select mobile,count(1) mobile_count
from  result
group by  mobile 
order by count(1) desc 
 )
----------团伙最大次数 不同会员同地址
,team_max as  
(
    
select  
 a.customer_id,
max(address_cout) address_cout, 
max(mobile_count) mobile_count
from  result  a  
left join  address_cout  b  
on a. address=b.address
left join mobile_count c  
on a.mobile=c.mobile   

group by  a.customer_id
)
,
address_black  as 
(
  select distinct 
  address
--   ,login_id as mbr_id
  FROM  (
      SELECT
        member_id
            FROM    alg_prd.ads_alg_anticheat_crm_black_record_df  a
            WHERE   ds = ${bizdate}
            and replace(substr(gmt_create,1,10),'-','')>=TO_CHAR(DATEADD(TO_DATE('${bizdate}',"yyyymmdd"),-30,'dd'),"yyyymmdd")
            and (type='7')
        group by member_id
  ) a  
  left join recive_detail  b  
  on a.member_id=b.customer_id
)

---虚假收货地址
,receive_info_cheat as 
---------------收货人姓名：非中文（纯数字）；
(
    select  
customer_id,
max(IF(is_all_digits='全是数字',1,0)) is_all_digits,
max(IF(is_valid_phone='无效手机号码',1,0)) is_valid_phone,
max(IF(is_valid_address='无效地址',1,0)) is_valid_address,
max(is_black_address) is_black_address
    from  (
    SELECT   
      customer_id ,
    CASE   
        WHEN receiver RLIKE '^[0-9]+$' THEN '全是数字'  
        ELSE '不是全是数字'  
    END AS is_all_digits  ,
    CASE   
        WHEN mobile RLIKE '^1[3-9]\\d{9}$' THEN '有效手机号码'  
        ELSE '无效手机号码'  
    END AS is_valid_phone  
    , case WHEN 
       length(a.address)<5 or  a.address is null
        or  a.address RLIKE '^[\\p{Punct}]+$'
        or    a.address RLIKE '^[0-9]+$' 
        then '无效地址'
        else ''  end is_valid_address
    ,case when address_black.address is null then 1 else 0 end is_black_address 
FROM   
    recive_detail  a
    left join  address_black 
    on a.address=address_black.address
    ) a
    group by customer_id

    -- where   receiver RLIKE '^[0-9]+$' 
     )

-- 商城订单主表(虚假手机号, 最近60天订单数)
, mall_order AS 
(
    select 
        customer_id, 
        -- 商城订单手机号是否虚假，1：虚假
        max(IF(not_valid_phone_number='不符合手机号规则',1,0)) not_valid_phone_number,
        count(*) as mall_order_cnt_60days 
    from
    (
        select 
            customer_id, 
            receive_mobile,CASE WHEN receive_mobile RLIKE '^1[3-9][0-9].{4}\\d{4}$' THEN '符合手机号规则'  ELSE '不符合手机号规则' END AS not_valid_phone_number, 
            replace(substr(DATE(FROM_UNIXTIME(CAST(create_time/1000 AS BIGINT))),1,10),'-','') as create_time_ds  
        from udi.ods_himall_order_df
        where ds = ${bizdate} and receive_mobile is not NULL and replace(substr(DATE(FROM_UNIXTIME(CAST(create_time/1000 AS BIGINT))),1,10),'-','')>=TO_CHAR(DATEADD(TO_DATE('${bizdate}',"yyyymmdd"),-30,'dd'),"yyyymmdd")
    )mall_order_tmp
    GROUP BY customer_id
)
 ----------出借账号
,pos_detail as 
(
    SELECT  a.mbr_id 
       -- ,mbr_mobile 手机号
       -- ,ENCRYPT_DECRYPT(mbr_mobile,'decrypt') phone
        ,sha2(ENCRYPT_DECRYPT(mbr_mobile,'decrypt'),256) phoneSha256
        ,birthday_solar 阳历生日
        ,mbr_level_code 会员等级
        ,pos_id
        -- ,bill_no 账单号
        ,bill_time 账单时间
        -- ,busi_date 账单时间
        ,a.store_code 门店编码
        ,actual_bill_money 账单实收金额
        ,bill_origin_money 账单原始金额
        -- ,account_money 账单应付款
        -- ,coupon_money 优惠金额
        ,account_emp_id 结账服务员id
        ,person_cou 就餐人数
        -- ,IF(ISDATE(open_time,"yyyy-mm-dd hh:mi:ss")AND ISDATE(bill_time,"yyyy-mm-dd hh:mi:ss"),
        --    DATEDIFF(TO_DATE(bill_time,"yyyy-mm-dd hh:mi:ss"),TO_DATE(open_time,"yyyy-mm-dd hh:mi:ss"),"mi"),-1) AS dining_time
FROM    edw_prd.dwd_trd_pos_bill_di a
LEFT JOIN cmdm.dim_mbr_basic b
ON      a.mbr_id = b.mbr_id
AND     b.ds =${bizdate}
inner join
 (
     select  
     store_code
    from 
    cmdm.dim_pub_store_basic
    where ds =${bizdate}
    and store_type='大陆'
) c 
on a.store_code=c.store_code

WHERE   a.ds >= TO_CHAR(DATEADD(TO_DATE( ${bizdate},"yyyymmdd"),-90,'dd'),"yyyymmdd")
AND     a.ds <= ${bizdate}
-- AND     busi_date <= '2024-06-30 23:59:59'
-- AND     busi_date >= '2024-04-01 00:00:00'
AND     a.mbr_id IS NOT NULL
-- and  pos_id='62F9A3028D02B41503448EDF9B680000'
-- LIMIT   100
)
,  mall_order_detail as  
(
SELECT
customer_id mbr_id,
FROM_UNIXTIME(CAST(create_time / 1000 AS BIGINT)) order_bill_time,
-- DATE_ADD(FROM_UNIXTIME(CAST(create_time / 1000 AS BIGINT)), -2),
-- substr(FROM_UNIXTIME(CAST(create_time / 1000 AS BIGINT)) ,1,10),
-- case when substr(FROM_UNIXTIME(CAST(create_time / 1000 AS BIGINT)) ,1,10)<DATE_ADD(FROM_UNIXTIME(CAST(create_time / 1000 AS BIGINT)), -2) then 1 else 0 end,
FROM_UNIXTIME(CAST(coalesce(refund_time,refund_apply_time) / 1000 AS BIGINT)) 退款时间 ,--娶不到就去 申请退款时间
*
 FROM udi.ods_himall_order_df
 WHERE ds = ${bizdate} 
 and FROM_UNIXTIME(CAST(create_time / 1000 AS BIGINT))>= dateadd(cast(concat(concat_ws('-', substr(${bizdate},1,4),substr(${bizdate},5,2),substr(${bizdate},7,2)),' 00:00:00')as datetime),-60,'dd')
 and  FROM_UNIXTIME(CAST(coalesce(refund_time,refund_apply_time) / 1000 AS BIGINT)) is not null
 )
, no_entity_order as 
 -----
 (
select
 case when is_sent=1 then  1 else 0 end  是否有成功发货实物订单,
 customer_id,orders_entity
from    
(select 
 customer_id
 ,max(case WHEN  goods_group_code='entity'
   and delivery_time is not null  then 1 ELSE  0 end ) is_sent
,count(distinct case when goods_group_code='entity' then order_no end ) orders_entity
from udi.ods_himall_order_df
where ds = ${bizdate}
and  FROM_UNIXTIME(CAST(create_time / 1000 AS BIGINT))>dateadd(cast(concat(concat_ws('-', substr(${bizdate},1,4),substr(${bizdate},5,2),substr(${bizdate},7,2)),' 00:00:00')as datetime),-90,'dd')
group BY customer_id ) a
group by case when is_sent=1 then  1 else 0 end,customer_id,orders_entity
)

,
order_counts_60 as   -- -----------------  60% 以上的订单均为退款关闭订单
(select 
  customer_id,
  count(distinct case when goods_group_code='entity' then  a.order_no end ) order_entity_counts,
count(distinct case when goods_group_code='entity' and order_status=5 and data_type= 1 then a.order_no end ) order_entity_saleafter_counts,
count(distinct case when goods_group_code='entity' and order_status=5 and data_type= 1 then a.order_no end )
/count(distinct case when goods_group_code='entity' then  a.order_no end )  zhanbi

from udi.ods_himall_order_df a
left join  
(select 
distinct 
data_type,order_no
from udi.ods_himall_order_after_sale_df a
where ds=${bizdate}
) b 
on a.order_no=b.order_no

where ds=${bizdate}
and  FROM_UNIXTIME(CAST(create_time / 1000 AS BIGINT))>dateadd(cast(concat(concat_ws('-', substr(${bizdate},1,4),substr(${bizdate},5,2),substr(${bizdate},7,2)),' 00:00:00')as datetime),-90,'dd')
group by customer_id
having count(distinct case when goods_group_code='entity' and order_status=5 and data_type= 1 then a.order_no end ) >0
and count(distinct case when goods_group_code='entity' and order_status=5 and data_type= 1 then a.order_no end )
/count(distinct case when goods_group_code='entity' then  a.order_no end ) >=0.6
)    
----------------------出借次数------------------------------------------------
,lend_times as  
(  
------------------2.1、zengjia 增加退货时间的限制 锁单后有订单，消费后退款
----244391  数据量太大 是不是要在做限制--------------------------时间范围是四月至今
--1017日修改口径 把时间范围缩短到30天，  锁单到出借限制1天间隔。
SELECT   
 a.mbr_id
 ,count(distinct order_no) order_lend_cnt
FROM   
    mall_order_detail  a
    left join pos_detail b 
    on a.mbr_id=b.mbr_id
    and  --当天或者次日有消费    
    a.order_bill_time <= b.账单时间 
    and substr(b.账单时间,1,10) <= date_add(a.order_bill_time,1)
     and 退款时间 >= b.账单时间
  
where b.mbr_id is not null --限制有消费和退款
and points_num>=2000
group BY 
a.mbr_id
)


, recive_ad as  
(
SELECT
      customer_id,count(distinct id) 有效地址数量
      FROM
      udi.ods_himall_per_customer_receive_di
      WHERE ds>=20221228 and ds<='{bizdate}'
      and length(mobile)=11 and length(address)>=5
      and  mobile not like '%***%'
      group by customer_id 
    --   having count(distinct id)>2
)


, rslt  as 
(
select  
 a.mbr_id,
 订单数 mall_orders_90,
 售后订单数 after_sale_orders,
 近7天售后订单数 7day_after_sale_orders,
 使用积分订单数 score_orders,

coalesce(mobile_count,0) mobile_count,
coalesce(address_cout,0) address_cout,
coalesce(有效地址数量,0) vail_address_cout,
coalesce(order_lend_cnt,0) order_lend_cnt,
coalesce(zhanbi,0) entityorder_saleafter_present,
coalesce(order_entity_saleafter_counts,0) order_entity_saleafter_counts,
coalesce(order_entity_counts,0) order_entity_counts,
coalesce(是否有成功发货实物订单,1) is_sentorder,
coalesce(orders_entity,0) no_sent_entity_order,

coalesce(is_all_digits,0) is_all_digits,
coalesce(is_valid_phone,0) is_valid_phone,
coalesce(is_valid_address,0) is_valid_address
,coalesce(is_black_address,0)  is_black_address
,coalesce(not_valid_phone_number,0)  not_valid_phone_number

from   order_mbr  a  

left join team_max b 
on b.customer_id=a.mbr_id

left join  recive_ad c 
on c.customer_id=a.mbr_id

left join lend_times d 
on d.mbr_id=a.mbr_id

left join order_counts_60 e 
on e.customer_id=a.mbr_id

left join  no_entity_order f 
on f.customer_id=a.mbr_id

left join  receive_info_cheat g
on g.customer_id=a.mbr_id

left join mall_order
on mall_order.customer_id = a.mbr_id
)

-- select * from rslt where order_lend_cnt>2

-- ------------------------构建特征表-------------------------------------------------------------------------------
INSERT OVERWRITE TABLE alg_prd.dwd_anticheat_feature_mall_new_di
PARTITION (ds='${bizdate}',type='mall_new')

  SELECT 
    mbr_id
    ,CONCAT_WS("|",mall_orders_90 -- 1
,after_sale_orders  -- 2
,score_orders -- 3
,mobile_count  -- 4
,address_cout -- 5
,vail_address_cout -- 6
,order_lend_cnt -- 7
, entityorder_saleafter_present-- 8
,order_entity_saleafter_counts--9
,order_entity_counts--10
,is_sentorder--11
,no_sent_entity_order--12
,is_all_digits--13
,is_valid_phone--14
,is_valid_address--15
,7day_after_sale_orders --16
,is_black_address --17
,not_valid_phone_number --18
)
,"0" AS code
,"" AS rule_code
FROM 
rslt

-- select * from  alg_prd.dwd_anticheat_feature_mall_new_di
-- where ds='20240716'


-- drop table alg_prd_dev.dwd_anticheat_feature_mall_new_di

-- drop table alg_prd.dwd_anticheat_feature_mall_new_di
-- --建表


-- CREATE TABLE IF NOT EXISTS alg_prd_dev.dwd_anticheat_feature_mall_new_di(
-- 	 mbr_id STRING COMMENT '会员id',
-- 	 feature STRING COMMENT '特征数据',
-- 	 code STRING COMMENT '检测结果',
-- 	 rule_code STRING COMMENT '策略码'
	 
-- )PARTITIONED BY (ds STRING,type STRING) 






-- CREATE TABLE IF NOT EXISTS alg_prd_dev.dwd_anticheat_feature_mall_new_di(
-- 	 mbr_id STRING COMMENT '会员id',
-- 	 mall_orders_90  STRING COMMENT '近90天商城订单数',
-- 	 after_sale_orders STRING COMMENT '售后订单数',
--      score_orders STRING COMMENT '使用积分订单数',
-- 	 mobile_count STRING COMMENT '收货手机号相同的会员数',
-- 	 address_cout STRING COMMENT '收货地址相同的会员数',
-- 	 vail_address_cout STRING COMMENT '会员有效地址数',
-- 	 order_lend_cnt STRING COMMENT '会员锁单出借次数',
-- 	 entityorder_saleafter_present STRING COMMENT '实物订单退款闭单占比',
-- 	 order_entity_saleafter_counts STRING COMMENT '实物订单退款闭单订单数',
-- 	 order_entity_counts STRING COMMENT '实物订单数',
-- 	 is_sentorder  STRING COMMENT '是否有实物发货订单1有0无',
-- 	 no_sent_entity_order STRING COMMENT '无发货实物订单数',
-- 	 is_all_digits STRING COMMENT '收货人名称是否有效',
-- 	 is_valid_phone STRING COMMENT '收货手机号是否有效',
-- 	 is_valid_address STRING COMMENT '收货地址是否有效'
	 
-- )PARTITIONED BY (ds STRING,type STRING) 


----数据重复修正
-- TRUNCATE TABLE alg_prd.ads_sellout_sealstock_index_di

-- ALTER TABLE alg_prd.ads_sellout_sealstock_index_di DROP PARTITION (ds=20240522);