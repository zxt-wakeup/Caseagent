--@exclude_input=edw_prd.dwd_mbr_score_detail_di
--@exclude_input=udi.src_cust_info_collection_di
--@exclude_input=cmdm.dim_pub_store_basic
--@exclude_input=edw_prd.dwd_trd_pos_bill_di
--@exclude_input=udi.ods_mbr_opt_log_mobile_df
--@exclude_input=cmdm.dim_mbr_basic
--odps sql 
--********************************************************************--
--author:康乐
--create time:2022-08-12 12:45:06
--********************************************************************--

WITH yesterday_mbr AS (
  SELECT
           mbr_id,mbr_level_code,reg_time,mbr_mobile,reg_channel,nvl(mbr_discnt_name,"") AS mbr_discnt_name
        --    ,ENCRYPT_DECRYPT(mbr_mobile,'decrypt')
  FROM
  cmdm.dim_mbr_basic
  WHERE ds=MAX_PT("cmdm.dim_mbr_basic")
),
today_mbr AS (
    select a.mbr_id,level as mbr_level_code,reg_time,
    mbr_mobile
    ,reg_channel,mbr_discnt_name
    from
    (SELECT
    id as mbr_id , cipher_mobile as mbr_mobile,'' as reg_channel,
    gmt_create AS reg_time,
    if(discnt IS NULL OR discnt =0,"无",concat(cast(discnt as STRING),"折")) as mbr_discnt_name
    FROM
    udi.src_mbr_basic_hi --改手机
    WHERE
    ds = ${today} and to_char(gmt_create,'YYYYmmdd') = '${today}'
) a join (
        select
        member_id as mbr_id,level
        from
        udi.src_mbr_level_hi
        WHERE
        ds = ${today}
    ) b on a.mbr_id=b.mbr_id
left join (select mbr_id from yesterday_mbr) c  on a.mbr_id = c.mbr_id
WHERE c.mbr_id IS NULL
),
mbr AS (
    SELECT *
    FROM 
        yesterday_mbr
    UNION ALL 
    SELECT *
    FROM today_mbr
),
mobile_mbr AS (
    SELECT
        key AS mbr_mobile
        ,split(feature,'\\|')[0] AS mobile_mbr_cnt
        ,split(feature,'\\|')[1] AS change_mbr_cnt
        ,split(feature,'\\|')[2] AS mobile_logoff_cnt_1year
        ,split(feature,'\\|')[7] AS mobile_reg_cnt
        ,ds
    FROM
    alg_prd.dwd_anticheat_feature_di 
    WHERE
    ds=MAX_PT("alg_prd.dwd_anticheat_feature_di")
    AND type="mobile"
),
data_30day AS (
    SELECT
  mbr_id
  ,cast(sum(login_cnt) as int) as login_cnt_30day
  ,SIZE(ARRAY_DISTINCT(ARRAY_REMOVE(SPLIT(CONCAT_WS(',',COLLECT_LIST(consume_city)),","),""))) as pos_citycnt_30day
  ,cast(sum(pos_cnt) as int) as pos_cnt_30day
  from
  (
    select
    mbr_id
    ,nvl(feature[0],"") as mbr_level
    ,feature[1] as mbr_mobile
    ,nvl(feature[3],0) as pos_cnt
    ,nvl(feature[4],0.0) as bill_money
    ,nvl(feature[5],0.0) as coupon_money
    ,nvl(feature[6],"") as consume_store
    ,nvl(feature[7],"") as consume_city
    ,nvl(feature[9],"") as time_span
    ,nvl(feature[10],0) as login_cnt
    ,nvl(feature[13],0) as score_cnt
    ,nvl(feature[14],0) as score_amt
    ,nvl(feature[17],1) as mobile_mbr_cnt
    ,nvl(feature[18],0) as mobile_cnt
    ,row_number() over (partition by mbr_id order by ds desc) as rn
    from
    (
      select
      key as mbr_id
      ,split(feature,'\\|') as feature
      ,ds
      from alg_prd.dwd_anticheat_feature_di
      where ds <= "${bizdate}"
      and ds >= "${ds_30}"
      and type="mbr"
    ) a
  ) b group by mbr_id
),
pos AS (
    SELECT
    mbr_id
    ,count(1) as pos_cnt
    ,count(distinct store_code) as pos_store_cnt
    ,count(distinct city_name) as pos_city_cnt
    ,max(bill_time) as last_pos_time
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
    group by mbr_id
),
score AS (
    select mbr_id
    ,COUNT(1) AS score_cnt
    ,SUM(score_num) AS score_amt
    ,SUM(if(c.store_name = '海底捞总部',1,0)) AS head_score_cnt
    ,SUM(if(c.store_name = '海底捞总部',score_num,0)) AS head_score_amt
    ,COUNT(distinct d.store_code)  AS score_stores
    ,COUNT(distinct city_name)  AS score_citys
    ,MAX(gmt_create) as last_score_time
    FROM
    (
      SELECT member_id as mbr_id,store_id,score as score_num,operator_id,gmt_create
      FROM udi.src_mbr_score_detail_hi
      WHERE ds = ${today}
    AND source = 14
    AND gmt_create<="${ftoday} ${lasthour}:59:59"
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
        WHERE   ds = MAX_PT("udi.ods_pos_pro_shop_df")
        AND  remark = '门店'
        AND     dr = 'N'
    ) a
WHERE   rn = 1
) d  ON      a.store_id = d.shop_no
JOIN (
        SELECT store_code,city_name
        FROM cmdm.dim_pub_store_basic
        WHERE ds=MAX_PT("cmdm.dim_pub_store_basic") and store_status_code=0
    ) b on d.store_code = b.store_code
JOIN (
        SELECT id,store_name
        FROM udi.src_mbr_oauth_user_df
        WHERE ds = MAX_PT("udi.src_mbr_oauth_user_df")
    ) c ON a.operator_id = c.id
GROUP BY mbr_id
),
login AS (
SELECT 
        mbr_id
        ,COUNT(1) AS login_cnt
        ,COUNT(distinct b.store_code)  AS login_store_cnt
        ,COUNT(distinct b.city_name)  AS login_city_cnt
        ,COUNT(distinct concat(b.store_code,"-",a.table_id))  AS login_table_cnt
        ,COUNT(distinct IF(a.login_terminal = '1' ,b.city_name, NULL )) AS login_city_cnt_notpad
        ,MAX(login_time) AS last_login_time
    FROM
    (
        SELECT customer_key AS mbr_id,store_id,table_id,login_time,login_terminal
        FROM udi.src_cust_info_collection_hi 
        WHERE ds=${today} and login_time<="${ftoday} ${lasthour}:59:59.000"
    ) a JOIN (
        SELECT store_no,store_code,city_name
        FROM cmdm.dim_pub_store_basic
        WHERE ds=MAX_PT("cmdm.dim_pub_store_basic")
    ) b on a.store_id = b.store_no
GROUP BY mbr_id
),
logoff AS (
    SELECT 
        member_id AS mbr_id,
        max(gmt_create) AS last_logoff_time
    FROM 
        udi.src_mbr_member_opt_log_hi
    WHERE ds=${today}
    AND subject = 'STATUS'
    AND value_before = '0' and value_after in ('2', '4')
    AND gmt_create<="${ftoday} ${lasthour}:59:59"
    GROUP BY member_id
),
manual_ban AS (
    SELECT 
        member_id AS mbr_id,
        max(gmt_create) AS manual_ban_time
    FROM 
        udi.src_mbr_member_opt_log_hi
    WHERE ds=${today}
    AND subject = 'STATUS'
    AND value_before = '0' and value_after = '3' and comments like '%异常%'
    AND gmt_create<="${ftoday} ${lasthour}:59:59"
    GROUP BY member_id
),
device AS (
    select a.mbr_id
    ,count(distinct a.device_id) as black_device_cnt
    ,count(distinct ds) as black_device_day_cnt
,concat_ws(",",collect_set(rule_code)) as black_device_rule_code
,max(last_hour) as last_hour
from
    (
        SELECT  CONCAT(model,"_",track_signup_original_id) AS device_id
                ,login_id AS mbr_id
                ,max(hour(time)) as last_hour
        FROM    udi.ods_emr_events_di
        WHERE   (ds = ${today} OR ds= TO_CHAR(DATEADD(TO_DATE(${today},"yyyymmdd"),1,'dd'),"yyyymmdd")) 
        AND     to_char(CAST (time AS DATETIME),"yyyymmdd") = "${today}"
        AND     track_signup_original_id IS NOT NULL
        AND     all_platform IN ('海底捞app','海底捞小程序','海底捞App')
        AND     model IS NOT NULL 
        GROUP BY CONCAT(model,"_",track_signup_original_id)
                 ,login_id
    ) a join (
        SELECT
        key as device_id
        ,ds
        ,rule_code
        FROM
        alg_prd.dws_anticheat_rule_hi
        WHERE hh = '24' and ds='${today}' and type = 'device'
    ) b on a.device_id = b.device_id
    group by a.mbr_id   
),
mbr_device AS (
    select login_id as mbr_id,count(distinct device_id) as device_cnt,count(distinct city) as device_city_cnt from
    (
SELECT  
        CONCAT(GET_JSON_OBJECT(value,'$.header.device_model'),"_",NVL(GET_JSON_OBJECT(value,'$.user.web_id'),GET_JSON_OBJECT(value,'$.user.device_id'))) as device_id
        ,GET_JSON_OBJECT(value,'$.user.user_unique_id') AS login_id 
        ,GET_JSON_OBJECT(GET_JSON_OBJECT(value,'$.header.custom'),'$.system_name') AS all_platform
        ,NVL(GET_JSON_OBJECT(value,'$.user.web_id'),GET_JSON_OBJECT(value,'$.user.device_id')) AS track_signup_original_id 
        ,GET_JSON_OBJECT(value,'$.params.loc_city_id') as city 
FROM    udi.src_emr_events_di
WHERE   (CONCAT(ys,ms,ds) = '${today}' OR CONCAT(ys,ms,ds) = TO_CHAR(DATEADD(TO_DATE(${today},"yyyymmdd"),1,'dd'),"yyyymmdd"))
AND     to_char(CAST (from_unixtime(cast(cast(GET_JSON_OBJECT(value,'$.local_time_ms') as bigint )/1000 as bigint)) AS DATETIME),"yyyymmdd") = "${today}"    
AND     NVL(GET_JSON_OBJECT(value,'$.user.web_id'),GET_JSON_OBJECT(value,'$.user.device_id')) IS NOT NULL 
AND     GET_JSON_OBJECT(value,'$.user.user_unique_id') IS NOT NULL 
    )  where city is not null 
    and all_platform IN ('海底捞app','海底捞小程序','海底捞App','会员商城')
    group by login_id
),
today_device AS (
    select a.mbr_id,
    concat_ws(",",collect_set(rule_code)) as today_device_rule_code
    ,max(last_hour) as last_hour
from
    (
        SELECT  CONCAT(model,"_",track_signup_original_id) AS device_id
                ,login_id AS mbr_id
                ,max(hour(time)) as last_hour --换了一个设备但换了之后的设备命中同一个设备策略码则该数据也出
        FROM    udi.ods_emr_events_di 
        WHERE   (ds = ${today} OR ds= TO_CHAR(DATEADD(TO_DATE(${today},"yyyymmdd"),1,'dd'),"yyyymmdd")) 
        AND     to_char(CAST (time AS DATETIME),"yyyymmdd") = "${today}"
        AND     login_id IS NOT NULL AND login_id != '' AND model IS NOT NULL 
        AND     track_signup_original_id IS NOT NULL
        AND     all_platform IN ('海底捞app','海底捞小程序','海底捞App','会员商城')
        GROUP BY CONCAT(model,"_",track_signup_original_id)
                 ,login_id
    ) a join (
        SELECT
        key as device_id
        ,ds
        ,rule_code
        FROM
        alg_prd.dws_anticheat_rule_hi
        WHERE hh = '24' and ds ='${today}' and type = 'device_today'
    ) b on a.device_id = b.device_id
    group by a.mbr_id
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
),
history_rule_stat AS (
    select 
        mbr_id,
        history_rules AS history_rule_rslt
    FROM
    alg_prd.dws_anticheat_rule_status_hf where ds = MAX_PT("alg_prd.dws_anticheat_rule_status_hf")
    and expire_time <= "${today} 00:00:00" and rule_status in ("fr")
)
,model_key as 
(
    SELECT
  key mbr_id,
  feature,
  rule_code model_code,
  split(feature,'\\\|')[42]  pos城市数7,
  rule_text,
  rule_feature,
  execute_code,
  execute_msg,
  ds,
  type
 FROM alg_prd.dws_anticheat_rule_model_di
 WHERE ds = "${bizdate}"
 AND type = 'supervised_model' 
)
,
base_data AS (
    SELECT 
        mbr.*
        ,nvl(score_cnt,0) AS score_cnt
        ,nvl(score_amt,0) AS score_amt
        ,nvl(head_score_cnt,0) AS head_score_cnt
        ,nvl(head_score_amt,0) AS head_score_amt
        ,nvl(score_stores,0) AS score_stores
        ,nvl(score_citys,0) AS score_citys
        ,nvl(mobile_mbr_cnt,0) AS mobile_mbr_cnt
        ,nvl(logoff.last_logoff_time,"") AS last_logoff_time
        ,nvl(score.last_score_time,"") AS last_score_time
        ,nvl(pos.pos_cnt,0) as pos_cnt
        ,nvl(pos.pos_store_cnt,0) as pos_store_cnt
        ,nvl(pos.pos_city_cnt,0) as pos_city_cnt
        ,nvl(pos.last_pos_time,"") as last_pos_time
        ,nvl(login.login_cnt,0) as login_cnt
        ,nvl(login.login_store_cnt,0) as login_store_cnt
        ,nvl(login.login_city_cnt,0) as login_city_cnt
        ,nvl(login.login_table_cnt,0) as login_table_cnt
        ,nvl(login.last_login_time,"") as last_login_time
        ,nvl(change_mbr_cnt,0) as change_mbr_cnt
        ,nvl(data_30day.login_cnt_30day,0)  as login_cnt_30day
        ,nvl(mobile_logoff_cnt_1year,0) as mobile_logoff_cnt_1year
        ,nvl(manual_ban_time,"") as manual_ban_time
        ,nvl(black_device_cnt,0) as black_device_cnt
        ,nvl(black_device_day_cnt,0) as black_device_day_cnt
        ,nvl(black_device_rule_code,"") as black_device_rule_code
        ,nvl(mobile_reg_cnt,0) as mobile_reg_cnt
        ,nvl(device_cnt,0) as device_cnt
        ,nvl(device_city_cnt,0) as device_city_cnt
        ,nvl(today_device_rule_code,"") as today_device_rule_code
        ,if(whitelist.mbr_mobile IS NOT NULL,1,0) AS in_whitelist
        ,nvl(history_rule_stat.history_rule_rslt,"") AS history_rule_rslt
        ,nvl(login_city_cnt_notpad,0) as login_city_cnt_notpad
        ,nvl(pos_citycnt_30day,0) AS pos_citycnt_30day --20230713新增
        ,nvl(pos_cnt_30day,0) AS pos_cnt_30day --20241127新增
        ,nvl(model_code,"无") as model_code --20241127新增
    FROM mbr 
    LEFT OUTER JOIN mobile_mbr on mbr.mbr_mobile = mobile_mbr.mbr_mobile  
    LEFT OUTER JOIN score on mbr.mbr_id = score.mbr_id
    LEFT OUTER JOIN logoff on mbr.mbr_id = logoff.mbr_id
    LEFT OUTER JOIN pos on mbr.mbr_id = pos.mbr_id
    LEFT OUTER JOIN login on mbr.mbr_id = login.mbr_id
    LEFT OUTER JOIN data_30day on mbr.mbr_id = data_30day.mbr_id
    LEFT OUTER JOIN manual_ban on mbr.mbr_id = manual_ban.mbr_id
    LEFT OUTER JOIN device on mbr.mbr_id = device.mbr_id
    LEFT OUTER JOIN mbr_device on mbr.mbr_id = mbr_device.mbr_id
    LEFT OUTER JOIN today_device on mbr.mbr_id = today_device.mbr_id
    LEFT OUTER JOIN whitelist on mbr.mbr_mobile = whitelist.mbr_mobile
    LEFT OUTER JOIN history_rule_stat on mbr.mbr_id = history_rule_stat.mbr_id
    LEFT OUTER JOIN model_key on mbr.mbr_id = model_key.mbr_id
    WHERE 
    (    
        score.mbr_id IS NOT NULL 
        and score.last_score_time BETWEEN "${ftoday} ${lasthour}:00:00" AND "${ftoday} ${lasthour}:59:59"
    )
    OR 
    (
         logoff.mbr_id IS NOT NULL  
         and logoff.last_logoff_time BETWEEN "${ftoday} ${lasthour}:00:00" AND "${ftoday} ${lasthour}:59:59"
    )
    OR
    (
        pos.mbr_id IS NOT NULL  
        and pos.last_pos_time BETWEEN "${ftoday} ${lasthour}:00:00" AND "${ftoday} ${lasthour}:59:59"
    )
    OR 
    (
        login.mbr_id IS NOT NULL  
        and login.last_login_time BETWEEN "${ftoday} ${lasthour}:00:00.000" AND "${ftoday} ${lasthour}:59:59.000"
    )
    OR 
    (
        manual_ban.mbr_id IS NOT NULL  
        and manual_ban.manual_ban_time BETWEEN "${ftoday} ${lasthour}:00:00" AND "${ftoday} ${lasthour}:59:59"
    )
    OR 
    ( 
        device.mbr_id IS NOT NULL  
        AND device.last_hour >= "${lasthour}"
    )
    OR
    (
        today_device.mbr_id IS NOT NULL and today_device.last_hour >= "${lasthour}"
    )
) 

INSERT OVERWRITE TABLE alg_prd.dwd_anticheat_feature_hi PARTITION (type='mbr',ds='${today}',hh='${lasthour}')
SELECT 
    mbr_id,
    CONCAT_WS("|",mbr_level_code -- 1
                ,mbr_mobile -- 2
                ,reg_channel -- 3
                ,score_cnt -- 4
                ,score_amt -- 5
                ,head_score_cnt -- 6
                ,head_score_amt -- 7
                ,score_stores -- 8 
                ,score_citys -- 9
                ,last_score_time -- 10
                ,mobile_mbr_cnt -- 11
                ,last_logoff_time -- 12
                ,pos_cnt -- 13
                ,pos_store_cnt -- 14
                ,pos_city_cnt --15
                ,last_pos_time --16
                ,login_cnt -- 17
                ,login_store_cnt --18
                ,login_city_cnt --19
                ,login_table_cnt --20
                ,last_login_time --21
                ,change_mbr_cnt -- 22
                ,login_cnt_30day -- 23
                ,mobile_logoff_cnt_1year --24
                ,mbr_discnt_name --25
                ,manual_ban_time --26
                ,black_device_cnt --27
                ,black_device_day_cnt --28
                ,black_device_rule_code --29
                ,mobile_reg_cnt -- 30
                ,device_cnt -- 31
                ,device_city_cnt -- 32
                ,today_device_rule_code --33
                ,in_whitelist --34
                ,history_rule_rslt --35
                ,login_city_cnt_notpad --36 
                ,pos_citycnt_30day --37 
                ,ENCRYPT_DECRYPT(mbr_mobile,'decrypt') --38  24年1111为了传明文
                ,pos_cnt_30day --39  24年1127加策略
                ,model_code --40 24年1127加策略
                ) AS feature
            ,"0" AS code
            ,"" AS rule_code
from base_data 

