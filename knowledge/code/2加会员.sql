--odps sql 
--********************************************************************--
--创建时间:2025-07-10 19:59:29
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
DROP TABLE fy005;
CREATE TABLE fy005 LIFECYCLE 10 AS
WITH base as (
    select mbr_id member_id,store_last_365_day_bill_count/last_365_day_bill_count store_bill_ratio,ds,store_last_365_day_bill_count
    from uds.ads_mbr_belong_store_bill_analysis_df
    where ds >= '20240101' and store_last_365_day_bill_count>=2
)
,login AS (
    SELECT customer_key AS mbr_id,ds,login_time
    FROM udi.src_cust_info_collection_di 
    WHERE ds>='20230101'
    AND login_terminal=1 --1为手机
    GROUP BY customer_key,login_time,ds
)
,device as (
    SELECT 
    mbr_id,track_signup_original_id dev_id,ds
FROM 
    alg_prd.ads_mbr_login_device_ip_di 
WHERE ds>='20230101'
)

SELECT a.member_id,store_bill_ratio,store_last_365_day_bill_count,b.code,b.gmt_create,b.expire_time
    ,sum(if(c.mbr_id is not null,1,0)) login_cnt
    ,count(distinct if(d.dev_id is not null,d.dev_id,null)) device_cnt
FROM base a
INNER JOIN 
(
    SELECT *
    FROM udi.src_crm_black_record_df
    WHERE ds = '20250710' and TO_CHAR(gmt_create,'yyyymmdd')>='20240101' and type=7
)b on a.member_id=b.member_id and a.ds=TO_CHAR(b.gmt_create,'yyyymmdd')
LEFT JOIN login c on a.member_id=c.mbr_id and TO_CHAR(DATEADD(TO_DATE(a.ds,"yyyymmdd"),-90,'dd'),"yyyymmdd")<=c.ds and a.ds<c.ds
LEFT JOIN device d on a.member_id=d.mbr_id and TO_CHAR(DATEADD(TO_DATE(a.ds,"yyyymmdd"),-90,'dd'),"yyyymmdd")<=d.ds and a.ds<d.ds
GROUP BY a.member_id,store_bill_ratio,store_last_365_day_bill_count,b.code,b.gmt_create,b.expire_time


SELECT 
    TO_CHAR(gmt_create,'yyyymm') 月份,
    count(distinct member_id) 冻结2加会员数量,
    count(distinct if(store_bill_ratio>=0.2,member_id,null)) 冻结2加会员冻结时消费占比大于百分之二十的会员数量,
    count(distinct if(store_bill_ratio>=0.3,member_id,null)) 冻结2加会员冻结时消费占比大于百分之三十的会员数量,
    count(distinct if(store_bill_ratio>=0.4,member_id,null)) 冻结2加会员冻结时消费占比大于百分之四十的会员数量,
    count(distinct if(store_bill_ratio>=0.5,member_id,null)) 冻结2加会员冻结时消费占比大于百分之五十的会员数量,
    count(distinct if(login_cnt>=10,member_id,null)) 冻结2加会员冻结时前90天登录次数大于等于10的会员数量,
    count(distinct if(device_cnt<=2,member_id,null)) 冻结2加会员冻结时前90天设备数量小于等于2的会员数量,
    count(distinct if(login_cnt>=10 and device_cnt<=2,member_id,null)) 冻结2加会员冻结时前90天登录次数大于等于10且设备数量小于等于2的会员数量
FROM 
fy005
GROUP BY TO_CHAR(gmt_create,'yyyymm')


SELECT count(1)
FROM fy005


SELECT *
FROM fy005
ORDER BY gmt_create desc