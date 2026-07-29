--@exclude_output=alg_prd.dwd_anticheat_feature_di
--@exclude_input=alg_prd.device_pos
--@exclude_input=alg_prd.login
--@exclude_input=alg_prd.device_login
--@exclude_input=alg_prd.pos
--@exclude_input=alg_prd.device_mbr
--@exclude_input=alg_prd.dws_anticheat_rule_hi
--odps sql 
--********************************************************************--
--author:康乐
--create time:2022-08-12 12:45:06
--********************************************************************--
WITH device_mbr AS (
  select
  concat(model,"_",track_signup_original_id) as device_id,login_id as mbr_id
  FROM
  udi.ods_emr_events_di
  WHERE   (ds = ${bizdate} OR ds= TO_CHAR(DATEADD(TO_DATE(${bizdate},"yyyymmdd"),1,'dd'),"yyyymmdd")) 
  AND     to_char(CAST (time AS DATETIME),"yyyymmdd") = ${bizdate}
  AND     login_id IS NOT NULL AND login_id != '' AND model IS NOT NULL 
  AND     track_signup_original_id IS NOT NULL
  AND     all_platform IN ('海底捞app','海底捞小程序','海底捞App','会员商城')
  group by concat(model,"_",track_signup_original_id),login_id
),
  pos AS (
    SELECT
    a.mbr_id
    ,a.store_code
    ,bill_money
    ,coupon_money
    ,city_name
    FROM
    (
      SELECT
      mbr_id
      ,bill_time
      ,store_code
      ,bill_money
      ,coupon_money
      ,IF(ISDATE(open_time,"yyyy-mm-dd hh:mi:ss") AND ISDATE(bill_time,"yyyy-mm-dd hh:mi:ss"), DATEDIFF(TO_DATE(bill_time,"yyyy-mm-dd hh:mi:ss"),TO_DATE(open_time,"yyyy-mm-dd hh:mi:ss"),"mi"),-1) AS dining_time
      FROM
      edw_prd.dwd_trd_pos_bill_di
      WHERE ((ds=${bizdate} and bill_time<='${fbizdate} 23:59:59') or (ds=${yesterday} and bill_time>='${fbizdate} 00:00:00')) and mbr_id IS NOT NULL
) a JOIN (
        SELECT store_code,city_name
        FROM cmdm.dim_pub_store_basic
        WHERE ds=${bizdate}
    ) b on a.store_code = b.store_code

),
login AS (
    SELECT 
        mbr_id
        ,table_id
        ,store_code
        ,city_name
    FROM
    (
        SELECT customer_key AS mbr_id,store_id,table_id
        FROM udi.src_cust_info_collection_di
        WHERE ds=${bizdate}
    ) a JOIN (
        SELECT store_no,store_code,city_name
        FROM cmdm.dim_pub_store_basic
        WHERE ds=${bizdate}
    ) b on a.store_id = b.store_no
),
device_pos AS (
  select
    device_mbr.device_id
    ,count(1) as pos_cnt
    ,count(distinct device_mbr.mbr_id) as pos_mbr_cnt
    ,count(distinct pos.store_code) as pos_store_cnt
    ,count(distinct pos.city_name) as pos_city_cnt
    ,sum(bill_money) as bill_money
    ,sum(coupon_money) as coupon_money
    ,sum(if(coupon_money>0,1,0)) as coupon_pos_cnt
  from device_mbr
  join pos on device_mbr.mbr_id = pos.mbr_id
  group by device_mbr.device_id
),
device_login AS (
  select
    device_mbr.device_id
    ,count(1) as login_cnt
    ,count(distinct device_mbr.mbr_id) as login_mbr_cnt
    ,count(distinct concat(login.store_code,"_",login.table_id)) as login_table_cnt
    ,count(distinct login.store_code) as login_store_cnt
    ,count(distinct login.city_name) as login_city_cnt
  from device_mbr
  join login on device_mbr.mbr_id = login.mbr_id
  group by device_mbr.device_id
)
,
device_black  as 
(
  select
  concat(model,"_",track_signup_original_id) as device_id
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
  left join  udi.ods_emr_events_di  b  
  on a.member_id=b.login_id

  WHERE  ds >= TO_CHAR(DATEADD(TO_DATE('${bizdate}',"yyyymmdd"),-60,'dd'),"yyyymmdd")
  AND     to_char(CAST (time AS DATETIME),"yyyymmdd") >= TO_CHAR(DATEADD(TO_DATE('${bizdate}',"yyyymmdd"),-60,'dd'),"yyyymmdd")
  AND     login_id IS NOT NULL AND login_id != '' AND model IS NOT NULL 
  AND     track_signup_original_id IS NOT NULL
  AND     all_platform IN ('海底捞app','海底捞小程序','海底捞App','会员商城')
  group by concat(model,"_",track_signup_original_id)
--   ,login_id
)

INSERT OVERWRITE TABLE alg_prd.dwd_anticheat_feature_di
PARTITION (ds='${bizdate}',type='device')
select
a.device_id
,CONCAT_WS("|",a.mbr_cnt -- 1
,nvl(device_pos.pos_cnt,0)  -- 2
,nvl(device_pos.pos_mbr_cnt,0) -- 3
,nvl(device_pos.pos_store_cnt,0)  -- 4
,nvl(device_pos.pos_city_cnt,0) -- 5
,nvl(device_pos.bill_money,0) -- 6
,nvl(device_pos.coupon_money,0) -- 7
,nvl(device_pos.coupon_pos_cnt,0) -- 8
,nvl(device_login.login_cnt,0) -- 9
,nvl(device_login.login_mbr_cnt,0) -- 10
,nvl(device_login.login_table_cnt,0) --11
,nvl(device_login.login_store_cnt,0) --12
,nvl(device_login.login_city_cnt,0) --13
,case when  device_black.device_id is null then 0 else 1 end  --14
,case when  a.mbr_cnt>2 then 1 else 0 end  --14
),"0" AS code
,"" AS rule_code
from (
  select device_id,count(distinct mbr_id) as mbr_cnt
  from device_mbr
  group by device_id
) a
left outer join device_pos on a.device_id = device_pos.device_id
left outer join device_login on a.device_id = device_login.device_id
left outer join device_black on a.device_id = device_black.device_id
where a.device_id is not null