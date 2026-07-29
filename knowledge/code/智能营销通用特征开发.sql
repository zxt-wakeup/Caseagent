--odps sql 
--********************************************************************--
--创建时间:2025-03-12 15:13:15
--创建者:黄泽艺-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：20250312构造智能营销的相关特征数据
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
SELECT  activity_parent_type,coupon_name,remark,benefit_name
                FROM    edw_prd.dwd_mbr_new_coupon_record_df
                WHERE   ds = 20250301 
                and REPLACE(SUBSTR(send_time,1,10),'-','') >= '20241101' 
GROUP BY activity_parent_type,coupon_name,remark,benefit_name;

--- 1年内各种券类型的次数 及 核销概率，核销次数
with table1 as (
SELECT  mbr_id,
        sum(if(activity_parent_type in ('抖音','天猫','支付宝','捞币兑换','权益卡'),1,0)) as zd_times,
        sum(if(activity_parent_type in ('抖音','天猫','支付宝','捞币兑换','权益卡') and is_hx='Y',1,0))/sum(if(activity_parent_type in ('抖音','天猫','支付宝','捞币兑换','权益卡'),1,0)) as zd_rate,
        sum(if(activity_parent_type in ('抖音','天猫','支付宝','捞币兑换','权益卡') and is_hx='Y',1,0)) as zd_hx_times,
        sum(if(activity_parent_type in ('精准投放','私域','会员权益'),1,0)) as bd_times,
        sum(if(activity_parent_type in ('精准投放','私域','会员权益') and is_hx='Y',1,0))/sum(if(activity_parent_type in ('精准投放','私域','会员权益'),1,0)) as bd_rate,
        sum(if(activity_parent_type in ('精准投放','私域','会员权益') and is_hx='Y',1,0)) as bd_hx_times
                FROM    edw_prd.dwd_mbr_new_coupon_record_df
                WHERE   ds = '${bizdate}' 
                and REPLACE(SUBSTR(send_time,1,10),'-','') >= '${oneyear}' and REPLACE(SUBSTR(send_time,1,10),'-','') <='${bizdate}'
GROUP BY mbr_id),
---- 3个月内
--- 各种券类型的次数 及 核销概率，核销次数
table2 as(
SELECT  mbr_id,
        sum(if(activity_parent_type in ('抖音','天猫','支付宝','捞币兑换','权益卡'),1,0)) as 3zd_times,
        sum(if(activity_parent_type in ('抖音','天猫','支付宝','捞币兑换','权益卡') and is_hx='Y',1,0))/sum(if(activity_parent_type in ('抖音','天猫','支付宝','捞币兑换','权益卡'),1,0)) as 3zd_rate,
        sum(if(activity_parent_type in ('抖音','天猫','支付宝','捞币兑换','权益卡') and is_hx='Y',1,0)) as 3zd_hx_times,
        sum(if(activity_parent_type in ('精准投放','私域','会员权益'),1,0)) as 3bd_times,
        sum(if(activity_parent_type in ('精准投放','私域','会员权益') and is_hx='Y',1,0))/sum(if(activity_parent_type in ('精准投放','私域','会员权益'),1,0)) as 3bd_rate,
        sum(if(activity_parent_type in ('精准投放','私域','会员权益') and is_hx='Y',1,0)) as 3bd_hx_times
                FROM    edw_prd.dwd_mbr_new_coupon_record_df
                WHERE   ds = '${bizdate}' 
                and REPLACE(SUBSTR(send_time,1,10),'-','') >= '${threemonth}' and REPLACE(SUBSTR(send_time,1,10),'-','') <='${bizdate}'
GROUP BY mbr_id),
---- 6个月内
--- 各种券类型的次数 及 核销概率，核销次数
table3 as(
SELECT  mbr_id,
        sum(if(activity_parent_type in ('抖音','天猫','支付宝','捞币兑换','权益卡'),1,0)) as 6zd_times,
        sum(if(activity_parent_type in ('抖音','天猫','支付宝','捞币兑换','权益卡') and is_hx='Y',1,0))/sum(if(activity_parent_type in ('抖音','天猫','支付宝','捞币兑换','权益卡'),1,0)) as 6zd_rate,
        sum(if(activity_parent_type in ('抖音','天猫','支付宝','捞币兑换','权益卡') and is_hx='Y',1,0)) as 6zd_hx_times,
        sum(if(activity_parent_type in ('精准投放','私域','会员权益'),1,0)) as 6bd_times,
        sum(if(activity_parent_type in ('精准投放','私域','会员权益') and is_hx='Y',1,0))/sum(if(activity_parent_type in ('精准投放','私域','会员权益'),1,0)) as 6bd_rate,
        sum(if(activity_parent_type in ('精准投放','私域','会员权益') and is_hx='Y',1,0)) as 6bd_hx_times
                FROM    edw_prd.dwd_mbr_new_coupon_record_df
                WHERE   ds = '${bizdate}' 
                and REPLACE(SUBSTR(send_time,1,10),'-','') >= '${sixmonth}' and REPLACE(SUBSTR(send_time,1,10),'-','') <='${bizdate}'
GROUP BY mbr_id),
---
--- 1 年内 核销次数最高的券类型
table11 as (
SELECT  mbr_id,coupon_type,sum(if(is_hx='Y',1,0))/COUNT(1) as hx_rate,sum(if(is_hx='Y',1,0)) as hx_times,COUNT(1) as have_times
                FROM    edw_prd.dwd_mbr_new_coupon_record_df
                WHERE   ds = '${bizdate}' 
                and REPLACE(SUBSTR(send_time,1,10),'-','') >= '${oneyear}' and REPLACE(SUBSTR(send_time,1,10),'-','') <='${bizdate}'
                and activity_parent_type in ('精准投放','私域','会员权益')
GROUP BY mbr_id,coupon_type),
table4 as(
select *,ROW_NUMBER() over(partition by mbr_id order by hx_times desc) as rn from table11)
,table5 as(
select mbr_id,coupon_type as max_times_type,hx_times as max_hx_times,have_times,hx_rate from table4 where rn=1)

select COALESCE(a.mbr_id,b.mbr_id,c.mbr_id,e.mbr_id) as mbr_id,
    a.zd_times,a.zd_rate,a.zd_hx_times,a.bd_times,a.bd_rate,a.bd_hx_times,
    b.3zd_times,b.3zd_rate,b.3zd_hx_times,b.3bd_times,b.3bd_rate,b.3bd_hx_times,
    c.6zd_times,c.6zd_rate,c.6zd_hx_times,c.6bd_times,c.6bd_rate,c.6bd_hx_times,
    e.max_times_type,e.max_hx_times,e.have_times,e.hx_rate
 from table1 a 
full OUTER join table2 b on a.mbr_id = b.mbr_id
full OUTER  join table3 c on a.mbr_id = c.mbr_id
full OUTER  join table5 e on a.mbr_id = e.mbr_id
;
----


----