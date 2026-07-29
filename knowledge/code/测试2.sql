--odps sql 
--********************************************************************--
--创建时间:2023-08-17 11:23:09
--创建者:赵春玲-数据组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
SET odps.sql.type.system.odps2 = TRUE;
with a as --订单表
    (select mbr_id
        ,bill_time
        ,pos_id
        ,bill_origin_money
        ,actual_bill_money
        ,ds
        ,sales_mode
    from edw_prd.dwd_trd_pos_bill_di
    where ds <= '${bizdate}'
    and pay_status = '2'),

b as --用户日期
(select mbr_id
       ,min_bill_time
       ,old_bill_time
       ,datediff(DATETRUNC(to_date('${bizdate}','yyyymmdd'),'mm'),old_bill_time,'dd') as dif_day
from 
    (select mbr_id
        ,min(bill_time)as min_bill_time
        ,max(if(to_char(bill_time,'yyyymmdd') < to_char(DATETRUNC(to_date('${bizdate}','yyyymmdd'),'mm'),'yyyymmdd'),bill_time,null)) as old_bill_time
    from a
    where  sales_mode =1 --1:堂食
    group by mbr_id)as b1 
),

user_type as --判断新用户
    (select '新用户' as usertype,mbr_id
    from b 
    where to_char(min_bill_time,'yyyymm') = substr('${bizdate}',1,6)

    union all 
    select '半年流失召回' as usertype,mbr_id
    from b 
    where dif_day >180 and dif_day<=365

    union all 
    select '1年流失召回' as usertype,mbr_id
    from b 
    where dif_day >365),

pos as --订单核销
(select c.send_time,c.mbr_id,c.coupon_code,c.activity_parent_type,c.remark,c.is_hx,c.verify_reduce_money,c.verifi_time,c.check_code,a.bill_origin_money,a.actual_bill_money
      ,if(datediff(c.verifi_time,c.send_time,"hh")>=3,'Y','N') as h3 
from 
    (select send_time,mbr_id,coupon_code,activity_parent_type,remark,is_hx,verify_reduce_money,verifi_time,check_code
    from edw_prd.dwd_mbr_new_coupon_record_df 
    where ds = '${bizdate}'
    and activity_parent_type in ('会员权益','商城兑换','私域','门店')
    )as c 
inner join a 
on a.pos_id = c.check_code)

																																																																											

select  case when t.remark like '%新人%' and t.activity_parent_type='会员权益' then '新人礼'
             when t.remark like '%常客%' and t.activity_parent_type='会员权益' then '常客礼'
             when t.remark like '%生日%' and t.activity_parent_type='会员权益' then '生日礼'
             when t.remark like '%升级%' and t.activity_parent_type='会员权益' then '升级礼'
             when t.remark like '%转赠%' and t.activity_parent_type='会员权益' then '转赠礼'
             when t.remark not like '%新人%' and t.remark not like '%常客%' and t.remark not like '%生日%' and t.remark not like '%升级%' and t.remark not like '%转赠%'
             and t.activity_parent_type='会员权益' then '会员权益-其他'
             when t.activity_parent_type = '商城兑换' then '捞币兑换'
             when t.activity_parent_type = '私域' then '私域发券'
             when t.activity_parent_type = '门店' then '门店发券'
         else '其他' end as `权益类型`
         ,substr('${bizdate}',1,6) as `月份`
         ,count(distinct if(TO_CHAR(t.send_time,'yyyymm') = substr('${bizdate}',1,6),t.mbr_id,null)) as `人群基数`
         ,count(if(TO_CHAR(t.send_time,'yyyymm') = substr('${bizdate}',1,6),t.coupon_code,null)) as `券发放数量`
         ,0 as `领取用户` 
         ,0 as `领取率`  
         ,'' as `口径描述` 
         ,count(if(TO_CHAR(t.verifi_time,'yyyymm') = substr('${bizdate}',1,6) and t.is_hx = 'Y',t.coupon_code,null)) as `核销量`
         ,0 as `核销率`
         ,count(distinct if(TO_CHAR(t.verifi_time,'yyyymm') = substr('${bizdate}',1,6) and t.is_hx = 'Y' and u.usertype = '新用户',t.mbr_id,null)) as `新用户数`
         ,count(distinct if(TO_CHAR(t.verifi_time,'yyyymm') = substr('${bizdate}',1,6) and t.is_hx = 'Y' and u.usertype = '半年流失召回',t.mbr_id,null)) as `半年流失召回用户数`
         ,count(distinct if(TO_CHAR(t.verifi_time,'yyyymm') = substr('${bizdate}',1,6) and t.is_hx = 'Y' and u.usertype = '1年流失召回',t.mbr_id,null)) as `1年流失召回用户数`
         ,count(distinct if(TO_CHAR(t.verifi_time,'yyyymm') = substr('${bizdate}',1,6) and t.is_hx = 'Y' and u.usertype is null ,t.mbr_id,null)) as `老用户数`
         ,count(if(TO_CHAR(t.verifi_time,'yyyymm') = substr('${bizdate}',1,6) and t.is_hx = 'Y',t.mbr_id,null)) as `核销用户数`
         ,sum(if(TO_CHAR(t.verifi_time,'yyyymm') = substr('${bizdate}',1,6) and t.is_hx = 'Y' and u.usertype = '新用户',t.verify_reduce_money,0)) as `新用户总成本`
         ,sum(if(TO_CHAR(t.verifi_time,'yyyymm') = substr('${bizdate}',1,6) and t.is_hx = 'Y' and u.usertype = '半年流失召回',t.verify_reduce_money,0)) as `半年流失召回用户总成本`
         ,sum(if(TO_CHAR(t.verifi_time,'yyyymm') = substr('${bizdate}',1,6) and t.is_hx = 'Y' and u.usertype = '1年流失召回',t.verify_reduce_money,0)) as `1年流失召回用户总成本`
         ,sum(if(TO_CHAR(t.verifi_time,'yyyymm') = substr('${bizdate}',1,6) and t.is_hx = 'Y' and u.usertype is null,t.verify_reduce_money,0)) as `老用户总成本`
         ,0 as `新用户人均成本`
         ,0 as `半年流失召回用户人均成本`
         ,0 as `1年召回用户人均成本`
         ,0 as `老用户人均成本`
         ,0 as `总人均成本`
         ,sum(if(TO_CHAR(t.verifi_time,'yyyymm') = substr('${bizdate}',1,6) and t.is_hx = 'Y' and u.usertype = '新用户',t.bill_origin_money,0)) as `新用户应收`
         ,sum(if(TO_CHAR(t.verifi_time,'yyyymm') = substr('${bizdate}',1,6) and t.is_hx = 'Y' and u.usertype = '半年流失召回',t.bill_origin_money,0)) as `半年流失召回用户应收`
         ,sum(if(TO_CHAR(t.verifi_time,'yyyymm') = substr('${bizdate}',1,6) and t.is_hx = 'Y' and u.usertype = '半年流失召回',t.bill_origin_money,0)) as `一年流失召回用户应收`
         ,sum(if(TO_CHAR(t.verifi_time,'yyyymm') = substr('${bizdate}',1,6) and t.is_hx = 'Y' and u.usertype = '半年流失召回',t.bill_origin_money,0)) as `老用户应收`
         ,sum(if(TO_CHAR(t.verifi_time,'yyyymm') = substr('${bizdate}',1,6) and t.is_hx = 'Y' and u.usertype = '新用户',t.actual_bill_money,0)) as `新用户实收`
         ,sum(if(TO_CHAR(t.verifi_time,'yyyymm') = substr('${bizdate}',1,6) and t.is_hx = 'Y' and u.usertype = '新用户',t.actual_bill_money,0)) as `半年流失召回用户实收`
         ,sum(if(TO_CHAR(t.verifi_time,'yyyymm') = substr('${bizdate}',1,6) and t.is_hx = 'Y' and u.usertype = '新用户',t.actual_bill_money,0)) as `一年流失召回用户实收`
         ,sum(if(TO_CHAR(t.verifi_time,'yyyymm') = substr('${bizdate}',1,6) and t.is_hx = 'Y' and u.usertype = '新用户',t.actual_bill_money,0)) as `老用户实收`
         ,'' as `空列`
         ,sum(if(TO_CHAR(t.verifi_time,'yyyymm') = substr('${bizdate}',1,6) and t.is_hx = 'Y' and t.h3 = 'Y',t.bill_origin_money,0)) as `3小时外总应收`
         ,sum(if(TO_CHAR(t.verifi_time,'yyyymm') = substr('${bizdate}',1,6) and t.is_hx = 'Y' and t.h3 = 'Y',t.actual_bill_money,0)) as `3小时外总实收`
         ,sum(if(TO_CHAR(t.verifi_time,'yyyymm') = substr('${bizdate}',1,6) and t.is_hx = 'Y' ,t.bill_origin_money,0)) as `总应收`
         ,sum(if(TO_CHAR(t.verifi_time,'yyyymm') = substr('${bizdate}',1,6) and t.is_hx = 'Y' ,t.actual_bill_money,0)) as `总实收`
from pos as t 
left join user_type as u on t.mbr_id = u.mbr_id
group by case when t.remark like '%新人%' and t.activity_parent_type='会员权益' then '新人礼'
             when t.remark like '%常客%' and t.activity_parent_type='会员权益' then '常客礼'
             when t.remark like '%生日%' and t.activity_parent_type='会员权益' then '生日礼'
             when t.remark like '%升级%' and t.activity_parent_type='会员权益' then '升级礼'
             when t.remark like '%转赠%' and t.activity_parent_type='会员权益' then '转赠礼'
             when t.remark not like '%新人%' and t.remark not like '%常客%' and t.remark not like '%生日%' and t.remark not like '%升级%' and t.remark not like '%转赠%'
             and t.activity_parent_type='会员权益' then '会员权益-其他'
             when t.activity_parent_type = '商城兑换' then '捞币兑换'
             when t.activity_parent_type = '私域' then '私域发券'
             when t.activity_parent_type = '门店' then '门店发券'
         else '其他' end
         ,substr('${bizdate}',1,6)
