WITH device_mbr AS(
    SELECT  CONCAT(model,"_",track_signup_original_id) AS device_id
            ,login_id AS mbr_id
    FROM    udi.ods_emr_events_di
    WHERE   (ds = ${today} OR ds= TO_CHAR(DATEADD(TO_DATE(${today},"yyyymmdd"),1,'dd'),"yyyymmdd")) 
    AND     to_char(CAST (time AS DATETIME),"yyyymmdd") = "${today}"
    AND     login_id IS NOT NULL
    AND     login_id != ''
    AND     model IS NOT NULL
    AND     track_signup_original_id IS NOT NULL
    AND     all_platform IN ('海底捞app','海底捞小程序','海底捞App','会员商城')
    GROUP BY CONCAT(model,"_",track_signup_original_id)
             ,login_id
),
pos AS (
    SELECT
    mbr_id
    ,store_code
    ,city_name
    ,bill_time
    FROM
    (
    SELECT member_id as mbr_id,shop_id ,from_unixtime(int(bill_time/1000)) as bill_time
    FROM udi.src_pos_pro_table_bill_hi
    WHERE ds = ${yesterday} --这里有个坑，这个小时级别的账单表，当天的数据更新到了前一天的分区
    AND pay_status=2
    AND from_unixtime(int(bill_time/1000))<="${ftoday} ${lasthour}:59:59"
    AND from_unixtime(int(bill_time/1000))>="${ftoday} 00:00:00"
    ) a
    JOIN (
        SELECT pos_store_id,store_code,city_name
        FROM cmdm.dim_pub_store_basic
        WHERE ds= MAX_PT("cmdm.dim_pub_store_basic") and store_status_code=0
    ) b on a.shop_id = b.pos_store_id
),
login AS (
    SELECT 
        mbr_id
        ,store_code
        ,city_name
        ,login_time
    FROM
    (
        SELECT customer_key AS mbr_id,store_id,table_id,login_time
        FROM udi.src_cust_info_collection_hi 
        WHERE ds=${today} and login_time<="${ftoday} ${lasthour}:59:59.000"

    ) a JOIN (
        SELECT store_no,store_code,city_name
        FROM cmdm.dim_pub_store_basic
        WHERE ds=MAX_PT("cmdm.dim_pub_store_basic")
    ) b on a.store_id = b.store_no
)
INSERT OVERWRITE TABLE alg_prd.dwd_anticheat_feature_hi
PARTITION (ds='${today}',type='device_today',hh='24')
select 
device_id
,concat_ws('|',device_mbr_cnt,device_store_cnt,device_city_cnt) as feature
,'0' as code
,'' as rule_code
 from (
    select 
    device_id
    ,count(distinct mbr_id) as device_mbr_cnt
    ,count(distinct store_code) as device_store_cnt
    ,count(distinct city_name) as device_city_cnt
FROM (
select 
    device_id,device_mbr.mbr_id,store_code,city_name,login_time
FROM 
device_mbr
join login on device_mbr.mbr_id = login.mbr_id
where device_id is not null 
) a group by device_id
) b where b.device_mbr_cnt > 1