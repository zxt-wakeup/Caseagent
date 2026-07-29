--@exclude_input=udi.ods_emr_events_di
--@exclude_input=alg_prd.dws_anticheat_rule_status_hf
--@exclude_input=alg_prd.dws_anticheat_blackwhite_list_hi
--@exclude_input=alg_prd.pos_sum
--@exclude_input=alg_prd.login
--@exclude_input=alg_prd.score
--@exclude_input=alg_prd.pos
--@exclude_input=alg_prd.cur_score
--@exclude_input=alg_prd.hour_rslt
--@exclude_input=alg_prd.mobile
--@exclude_input=alg_prd.mbr_belong
--@exclude_input=alg_prd.whitelist
--@exclude_input=alg_prd.base_data
--@exclude_input=alg_prd.logoff
--@exclude_input=alg_prd.mbr_login_type
--@exclude_input=alg_prd.complaint
--@exclude_input=alg_prd.mbr_yesterday
--@exclude_input=alg_prd.mobile_mbr
--@exclude_input=alg_prd.mbr
--@exclude_input=alg_prd.device
--@exclude_input=udi.ods_shence_events_hi
--@exclude_input=alg_prd.dws_anticheat_rule_hi
--odps sql 
--********************************************************************--
--author:康乐
--create time:2022-08-12 12:45:06
--********************************************************************--
WITH mbr AS (
    SELECT 
        mbr_id,mbr_level_code,reg_time,mbr_mobile,reg_channel
    FROM
        cmdm.dim_mbr_basic 
    WHERE ds=${bizdate}
    and mbr_id in ('n-167663942087008','n-172628774538880','n-169608424926816','n-172781693999200','n-165167155601696'
    ,'n-166933904562624','n-173207102090368','n-170674839316960','n-171294378044160'
    ,'n-173484916861472','n-167570827360288','n-167925336460992','n-171905670074368')
),
mbr_yesterday AS (
    SELECT 
        mbr_id,mbr_level_code,mbr_mobile
    FROM
        cmdm.dim_mbr_basic 
    WHERE ds=${yesterday}
),
-- 统一复用 dwd_trd_pos_bill_di 既有过滤范围，避免多处 where 口径不一致
pos_bill AS (
    SELECT
        mbr_id,
        bill_time,
        store_code,
        bill_money,
        coupon_money,
        pos_id,
        open_time
    FROM
        edw_prd.dwd_trd_pos_bill_di
    WHERE
        ((ds=${bizdate} and bill_time<='${fbizdate} 23:59:59') or (ds=${yesterday} and bill_time>='${fbizdate} 00:00:00'))
    and mbr_id IS NOT NULL
),
mobile_mbr AS (
    SELECT 
        key AS mbr_mobile,
        split(feature,'\\|')[0] AS mobile_mbr_cnt
        ,split(feature,'\\|')[1] AS change_mbr_cnt
        ,split(feature,'\\|')[2] AS mobile_complaint_cnt
        ,split(feature,'\\|')[3] AS mobile_complaint_mbr_cnt
        ,split(feature,'\\|')[4] AS mobile_complaint_store_cnt
        ,split(feature,'\\|')[6] AS mobile_banned_cnt
        ,split(feature,'\\|')[7] AS mobile_reg_cnt
    FROM 
        alg_prd.dwd_anticheat_feature_di 
    WHERE 
        ds=${bizdate}
    AND 
        type="mobile"
),
mobile AS (
    SELECT 
        member_id AS mbr_id,
        count(1) AS mobile_cnt
    FROM
        udi.ods_mbr_opt_log_mobile_df
    WHERE 
        ds=${bizdate}
    GROUP BY member_id
),
pos AS (
    SELECT
        a.*
        ,b.city_name
        ,LAG(a.bill_time,1) OVER (PARTITION BY a.mbr_id ORDER BY bill_time) as last_bill_time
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
        pos_bill
    ) a JOIN (
        SELECT store_code,city_name
        FROM cmdm.dim_pub_store_basic
        WHERE ds=${bizdate}
    ) b on a.store_code = b.store_code
),
pos_sum AS (
    SELECT
        mbr_id
        ,COUNT(1) AS pos_num
        ,SUM(bill_money) AS bill_money
        ,SUM(coupon_money) AS coupon_money
        ,CONCAT_WS(",",COLLECT_SET(store_code))  AS stores
        ,CONCAT_WS(",",COLLECT_SET(city_name))  AS citys
        ,CONCAT_WS(",",COLLECT_SET(cast(dining_time AS STRING))) AS dining_time
        ,CONCAT_WS(",",COLLECT_LIST(cast(time_span AS STRING))) AS time_span
    FROM
    (SELECT 
        pos.*
        ,IF(ISDATE(bill_time,"yyyy-mm-dd hh:mi:ss") AND ISDATE(last_bill_time,"yyyy-mm-dd hh:mi:ss"),DATEDIFF(TO_DATE(bill_time,"yyyy-mm-dd hh:mi:ss"),TO_DATE(last_bill_time,"yyyy-mm-dd hh:mi:ss"),"mi"),99999 ) as time_span
    FROM
        pos
    ) a 
    GROUP BY mbr_id 
),
-- 归属门店消费次数：按“账单门店=当前归属门店”统计去重 pos_id 次数
belong_store_pos_cnt AS (
    SELECT
        b.mbr_id,
        b.belong_store_code,
        COUNT(DISTINCT p.pos_id) AS belong_store_pos_cnt
    FROM (
        SELECT
            mbr_id,
            belong_store_code
        FROM uds.ads_mbr_belong_store_bill_analysis_df
        WHERE ds = ${bizdate}
    --     and mbr_id in ('n-167663942087008','n-172628774538880','n-169608424926816','n-172781693999200','n-165167155601696'
    -- ,'n-166933904562624','n-173207102090368','n-170674839316960','n-171294378044160'
    -- ,'n-173484916861472','n-167570827360288','n-167925336460992','n-171905670074368')
    ) b
    LEFT JOIN pos_bill p
      ON b.mbr_id = p.mbr_id
     AND b.belong_store_code = p.store_code
    GROUP BY
        b.mbr_id,
        b.belong_store_code
),
login AS (
    SELECT 
        mbr_id
        ,count(1) AS login_cnt
        ,CONCAT_WS(",",COLLECT_SET(b.store_code))  AS login_stores
        ,CONCAT_WS(",",COLLECT_SET(b.city_name))  AS login_citys
    FROM
    (
        SELECT customer_key AS mbr_id,store_id
        FROM udi.src_cust_info_collection_di 
        WHERE ds=${bizdate}
        AND login_terminal=1 --1为手机
    ) a JOIN (
        SELECT store_no,store_code,city_name
        FROM cmdm.dim_pub_store_basic
        WHERE ds=${bizdate}
    ) b on a.store_id = b.store_no
    GROUP BY mbr_id
),
logoff AS (
    SELECT 
        member_id AS mbr_id,
        max(gmt_modified) AS logoff_time
    FROM 
        udi.src_mbr_member_opt_log_di
    where ds=${bizdate}
    AND subject = 'STATUS'
    AND value_before = '0' and value_after in ('2', '4')
    GROUP BY member_id
),
hour_rslt AS (
    SELECT 
        key AS mbr_id
    FROM 
        alg_prd.dws_anticheat_rule_hi 
    where ds=${bizdate} and hh<24
    GROUP BY key
),
score AS (
    select mbr_id
    ,COUNT(1) AS score_cnt
    ,SUM(score_num) AS score_amt
    ,SUM(if(c.store_name = '海底捞总部',1,0)) AS head_score_cnt
    ,SUM(if(c.store_name = '海底捞总部',score_num,0)) AS head_score_amt
    ,CONCAT_WS(",",COLLECT_SET(d.store_code))  AS score_stores
    ,CONCAT_WS(",",COLLECT_SET(city_name))  AS score_citys
    ,MAX(gmt_create) as last_score_time
    FROM
    (
        SELECT member_id as mbr_id,store_id,score as score_num,operator_id,gmt_create
        FROM udi.src_mbr_score_record_di
        WHERE ds = ${bizdate}
        AND source = 14
    ) a JOIN (
        SELECT
        out_code    AS  store_code
        ,shop_no    AS  shop_no
        ,out_name   AS  store_name
        FROM    (
        SELECT  out_code
            ,shop_no
            ,out_name
            ,ROW_NUMBER() OVER(PARTITION BY out_code ORDER BY ts DESC ) rn
        FROM    udi.ods_pos_pro_shop_df
        WHERE   ds = ${bizdate}
        AND  remark = '门店'
        AND     dr = 'N'
        ) a
        WHERE   rn = 1
    ) d  ON      a.store_id = d.shop_no
    JOIN (
        SELECT store_code,city_name
        FROM cmdm.dim_pub_store_basic
        WHERE ds=${bizdate} and store_status_code=0
    ) b on d.store_code = b.store_code
    JOIN (
        SELECT id,store_name
        FROM udi.src_mbr_oauth_user_df
        WHERE ds = ${bizdate}
    ) c ON a.operator_id = c.id
    GROUP BY mbr_id
),
complaint AS (
    select member_id AS mbr_id,count(1) as complaint_cnt
    ,count(distinct store_message) as complaint_store_cnt
    FROM udi.ods_trd_ticket_basic_message_df
    WHERE ds = '${bizdate}' and ticket_type like '投诉%' and ticket_content IS NOT NULL
    group by member_id
),
device AS (
 select a.mbr_id
    ,count(distinct a.device_id) as black_device_cnt
    ,concat_ws(",",collect_set(rule_code)) as black_device_rule_code
from
    (
        select
        login_id as mbr_id
        ,concat(model,"_",track_signup_original_id) as device_id
        FROM
        udi.ods_emr_events_di
        WHERE   (ds = ${bizdate} OR ds= TO_CHAR(DATEADD(TO_DATE(${bizdate},"yyyymmdd"),1,'dd'),"yyyymmdd")) 
        AND     to_char(CAST (time AS DATETIME),"yyyymmdd") = "${bizdate}"
        AND     login_id IS NOT NULL AND login_id != '' AND model IS NOT NULL 
        AND     track_signup_original_id IS NOT NULL
        group by concat(model,"_",track_signup_original_id),login_id
    ) a join (
        SELECT
        key as device_id
        ,ds
        ,rule_code
        FROM
        alg_prd.dws_anticheat_rule_hi
        WHERE hh = '24' and ds ='${bizdate}' and type = 'device'
    ) b on a.device_id = b.device_id
    group by a.mbr_id
),
cur_score AS (
  SELECT 
    mbr_id
    ,gain_score_total
    ,pay_score_total
    ,loss_score_total
    ,current_score
    ,gain_coupon_total
    ,pay_coupon_total
    ,loss_coupon_total
    ,current_coupon
    ,score_coupon_total
    ,pay_score_coupon_total
    ,current_score_coupon
  FROM
    alg_prd.dwd_anticheat_mbr_score_coupon_df 
  WHERE 
    ds = ${bizdate}
),
mbr_belong AS(
    select mbr_id, belong_city_name from edw_prd.dws_mbr_belong_df 
        where ds = ${bizdate}
),
mbr_login_type AS(
    select member_id as mbr_id, 
    case when login_type=1 then '免密'
    when login_type=2 then '账号密码'
    when login_type=3 then '验证码'
    else '其它' end as login_type
    ,gmt_modified as login_type_modify_time
    from udi.ods_mbr_member_login_type_df
    where ds = ${bizdate}
),
whitelist AS (
    select ENCRYPT_DECRYPT(mbr_mobile ,'encrypt') AS mbr_mobile
    from alg_prd.dws_anticheat_blackwhite_list_hi 
    where type='white' and hh in ('white_list', 'white_list_highpro') and ds ='${today}'
    group by ENCRYPT_DECRYPT(mbr_mobile ,'encrypt')
    union 
    select 
    ENCRYPT_DECRYPT(mbr_mobile ,'encrypt') AS mbr_mobile
    from  alg_prd.dws_anticheat_blackwhite_list_hi
    where type = "white" 
    and  ds = '${today}'
    and  hh = "white_list_temporary"
    and expire_time>=CURRENT_TIMESTAMP()
    group by ENCRYPT_DECRYPT(mbr_mobile ,'encrypt')
)
-- ,base_data AS (
    SELECT 
        mbr.*
        ,nvl(pos_num,0) AS pos_num
        ,nvl(bill_money,0.0) AS bill_money
        ,nvl(coupon_money,0.0) AS coupon_money
        ,nvl(stores,"") AS stores
        ,nvl(citys,"") AS citys
        ,nvl(dining_time,"") AS dining_time
        ,nvl(time_span,"") AS time_span
        ,nvl(login_cnt,0) AS login_cnt
        ,nvl(login_stores,"") AS login_stores
        ,nvl(login_citys,"") AS login_citys
        ,nvl(score_cnt,0) AS score_cnt
        ,nvl(score_amt,0) AS score_amt
        ,nvl(head_score_cnt,0) AS head_score_cnt
        ,nvl(head_score_amt,0) AS head_score_amt
        ,nvl(score_stores,0) AS score_stores
        ,nvl(score_citys,0) AS score_citys
        ,nvl(mobile_mbr_cnt,1) AS mobile_mbr_cnt
        ,nvl(mobile_cnt,0) AS mobile_cnt
        ,nvl(logoff.logoff_time,"") AS last_logoff_time
        ,nvl(score.last_score_time,"") as last_score_time
        ,nvl(change_mbr_cnt,0) AS mobile_change_mbr_cnt
        ,nvl(complaint_cnt,0) AS complaint_cnt
        ,nvl(complaint_store_cnt,0) AS complaint_store_cnt
        ,nvl(current_score,0) AS current_score
        ,nvl(gain_score_total,0) AS gain_score_total
        ,nvl(pay_score_total,0) AS pay_score_total
        ,nvl(loss_score_total,0) AS loss_score_total
        ,nvl(gain_coupon_total,0) AS gain_coupon_total
        ,nvl(pay_coupon_total,0) AS pay_coupon_total
        ,nvl(loss_coupon_total,0) AS loss_coupon_total
        ,nvl(current_coupon,0) AS current_coupon
        ,nvl(score_coupon_total,0) AS score_coupon_total
        ,nvl(pay_score_coupon_total,0) AS pay_score_coupon_total
        ,nvl(current_score_coupon,0) AS current_score_coupon
        ,nvl(black_device_cnt,0) AS black_device_cnt
        ,nvl(black_device_rule_code,"") AS black_device_rule_code
        ,nvl(mbr_belong.belong_city_name,"") AS belong_city_name
        ,nvl(mbr_login_type.login_type,"") AS login_type
        ,nvl(mobile_banned_cnt,0) AS mobile_banned_cnt
        ,nvl(mobile_reg_cnt,0) AS mobile_reg_cnt
        ,if(whitelist.mbr_mobile IS NOT NULL,1,0) AS in_whitelist
        -- 归属门店编码与归属门店消费次数（新增特征）
        -- 注意：这两个字段来自 left join，可能为空；必须在此处兜底，避免后续 CONCAT_WS 产出空 feature
        ,nvl(belong_store_pos_cnt.belong_store_code,'') AS belong_store_code
        ,nvl(belong_store_pos_cnt.belong_store_pos_cnt,0) AS belong_store_pos_cnt
        ,pos_sum.mbr_id -- IS NOT NULL 
    ,login.mbr_id -- IS NOT NULL 
    ,score.mbr_id -- IS NOT NULL 
    -- ,(mbr_yesterday.mbr_id IS NULL OR mbr_yesterday.mbr_level_code != mbr.mbr_level_code OR mbr_yesterday.mbr_mobile != mbr.mbr_mobile)
    ,logoff.mbr_id -- IS NOT NULL
    ,complaint.mbr_id -- IS NOT NULL
    ,hour_rslt.mbr_id -- IS NOT NULL
    ,device.mbr_id -- IS NOT NULL
    ,mbr_login_type.mbr_id -- IS NOT NULL AND 
    ,mbr_login_type.login_type_modify_time
    FROM mbr
    LEFT OUTER JOIN pos_sum on mbr.mbr_id = pos_sum.mbr_id
    LEFT OUTER JOIN mobile_mbr on mbr.mbr_mobile = mobile_mbr.mbr_mobile
    LEFT OUTER JOIN mobile on mbr.mbr_id = mobile.mbr_id
    LEFT OUTER JOIN login on mbr.mbr_id = login.mbr_id
    LEFT OUTER JOIN score on mbr.mbr_id = score.mbr_id
    LEFT OUTER JOIN mbr_yesterday on mbr.mbr_id = mbr_yesterday.mbr_id
    LEFT OUTER JOIN logoff on mbr.mbr_id = logoff.mbr_id
    LEFT OUTER JOIN complaint on mbr.mbr_id = complaint.mbr_id
    LEFT OUTER JOIN cur_score on mbr.mbr_id = cur_score.mbr_id
    LEFT OUTER JOIN hour_rslt on mbr.mbr_id = hour_rslt.mbr_id
    LEFT OUTER JOIN device on mbr.mbr_id = device.mbr_id
    LEFT OUTER JOIN mbr_belong on mbr.mbr_id = mbr_belong.mbr_id
    LEFT OUTER JOIN mbr_login_type on mbr.mbr_id = mbr_login_type.mbr_id
    LEFT OUTER JOIN whitelist on mbr.mbr_mobile = whitelist.mbr_mobile
    LEFT OUTER JOIN belong_store_pos_cnt
    on mbr.mbr_id = belong_store_pos_cnt.mbr_id
    -- WHERE 
    --     pos_sum.mbr_id IS NOT NULL 
    -- OR 
    --     login.mbr_id IS NOT NULL 
    -- OR 
    --     score.mbr_id IS NOT NULL 
    -- OR 
    --     (mbr_yesterday.mbr_id IS NULL OR mbr_yesterday.mbr_level_code != mbr.mbr_level_code OR mbr_yesterday.mbr_mobile != mbr.mbr_mobile)
    -- OR 
    --     logoff.mbr_id IS NOT NULL
    -- OR
    --     complaint.mbr_id IS NOT NULL
    -- OR 
    --     hour_rslt.mbr_id IS NOT NULL
    -- OR 
    --     device.mbr_id IS NOT NULL
    -- OR (
    --     mbr_login_type.mbr_id IS NOT NULL AND mbr_login_type.login_type_modify_time >='${fbizdate} 00:00:00'
    -- )
-- )
-- INSERT OVERWRITE TABLE alg_prd_dev.dwd_anticheat_feature_di
-- PARTITION (ds='${bizdate}',type='mbr')
-- SELECT 
--     mbr_id,
--     CONCAT_WS("|",mbr_level_code --1
--                 ,mbr_mobile --2
--                 ,reg_channel --3
--                 ,pos_num --4
--                 ,bill_money --5
--                 ,coupon_money --6
--                 ,stores --7
--                 ,citys --8
--                 ,dining_time --9
--                 ,time_span --10
--                 ,login_cnt --11
--                 ,login_stores --12
--                 ,login_citys --13
--                 ,score_cnt --14
--                 ,score_amt --15
--                 ,score_stores --16
--                 ,score_citys --17
--                 ,mobile_mbr_cnt --18
--                 ,mobile_cnt --19
--                 ,last_logoff_time --20
--                 ,head_score_cnt --21
--                 ,head_score_amt --22
--                 ,last_score_time --23
--                 ,mobile_change_mbr_cnt --24
--                 ,complaint_cnt --25
--                 ,complaint_store_cnt --26
--                 ,current_score --27
--                 ,gain_score_total --28
--                 ,pay_score_total --29
--                 ,loss_score_total --30
--                 ,gain_coupon_total --31
--                 ,pay_coupon_total --32
--                 ,loss_coupon_total --33
--                 ,current_coupon --34
--                 ,score_coupon_total --35
--                 ,pay_score_coupon_total --36
--                 ,current_score_coupon --37
--                 ,black_device_cnt --38
--                 ,black_device_rule_code --39
--                 ,reg_time -- 40
--                 ,belong_city_name --41
--                 ,login_type --42
--                 ,mobile_banned_cnt -- 43
--                 ,mobile_reg_cnt -- 44
--                 ,in_whitelist --45
--                 ,belong_store_code --46 归属门店编码
--                 ,belong_store_pos_cnt --47 归属门店消费次数(去重pos_id)
--                 ) AS feature
--             ,"0" AS code
--             ,"" AS rule_code
-- from base_data

