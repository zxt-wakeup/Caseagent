--odps sql 
--********************************************************************--
--创建时间:2023-12-11 17:28:14
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--近30天消费次数
WITH data_30day AS (
 SELECT
  mbr_id
--   ,cast(sum(login_cnt) as int) as login_cnt_30day
  ,SIZE(ARRAY_DISTINCT(ARRAY_REMOVE(SPLIT(CONCAT_WS(',',COLLECT_LIST(consume_city)),","),""))) as pos_citycnt_30day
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
  HAVING SIZE(ARRAY_DISTINCT(ARRAY_REMOVE(SPLIT(CONCAT_WS(',',COLLECT_LIST(consume_city)),","),"")))>=5
)
,today_device AS (
    select a.mbr_id,
    concat_ws(",",collect_set(rule_code)) as today_device_rule_code
    ,max(last_hour) as last_hour
from
    (
        SELECT  CONCAT(model,"_",track_signup_original_id) AS device_id
                ,login_id AS mbr_id
                ,max(hour(time)) as last_hour
        FROM    udi.ods_emr_events_di
        WHERE   (ds = ${today} OR ds= TO_CHAR(DATEADD(TO_DATE(${today},"yyyymmdd"),1,'dd'),"yyyymmdd")) 
        AND     to_char(CAST (time AS DATETIME),"yyyymmdd") = "${today}"
        AND     login_id IS NOT NULL AND login_id != '' AND model IS NOT NULL 
        AND     track_signup_original_id IS NOT NULL
        AND     all_platform <> 'Kpad'
        AND login_id = 'n-11467472'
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
        AND key = 'iPad12,1_7337581029667897614'

        AND rule_code IN ('bl000503','bl000603','bl000703')
    ) b on a.device_id = b.device_id
    group by a.mbr_id
    HAVING concat_ws(",",collect_set(rule_code)) IS NOT NULL 
)
SELECT 
*
FROM
data_30day a
JOIN 
today_device b 
ON 
a.mbr_id = b.mbr_id
WHERE 
a.mbr_id = '1-10231642284'


--平台
SELECT  DISTINCT all_platform
FROM    udi.ods_emr_events_di
WHERE   (ds = ${today} OR ds= TO_CHAR(DATEADD(TO_DATE(${today},"yyyymmdd"),1,'dd'),"yyyymmdd")) 
AND     to_char(CAST (time AS DATETIME),"yyyymmdd") = "${today}"
AND     login_id IS NOT NULL AND login_id != '' AND model IS NOT NULL 
AND     track_signup_original_id IS NOT NULL





--会员登录设备
SELECT  CONCAT(model,"_",track_signup_original_id) AS device_id
        ,login_id AS mbr_id
        -- ,max(hour(time)) as last_hour
FROM    udi.ods_emr_events_di
WHERE   (ds = ${today} OR ds= TO_CHAR(DATEADD(TO_DATE(${today},"yyyymmdd"),1,'dd'),"yyyymmdd")) 
AND     to_char(CAST (time AS DATETIME),"yyyymmdd") = "${today}"
AND     login_id IS NOT NULL AND login_id != '' AND model IS NOT NULL 
AND     track_signup_original_id IS NOT NULL
AND     all_platform <> 'Kpad' AND all_platform <> '门店点餐系统'
AND login_id = 'n-82906972160416'
GROUP BY CONCAT(model,"_",track_signup_original_id)
         ,login_id












--黑设备排查
SELECT
key as device_id
,ds
,rule_code
FROM
alg_prd.dws_anticheat_rule_hi
WHERE hh = '24' and ds ='${today}' and type = 'device_today' 
AND key = 'M2102J2SC_7252203281756257032'
AND rule_code IN ('bl000503','bl000603','bl000703')



SELECT  *
FROM    udi.ods_emr_events_di
WHERE   (ds = ${today} OR ds= TO_CHAR(DATEADD(TO_DATE(${today},"yyyymmdd"),1,'dd'),"yyyymmdd")) 
AND     to_char(CAST (time AS DATETIME),"yyyymmdd") = "${today}"
AND     login_id IS NOT NULL AND login_id != '' AND model IS NOT NULL 
AND     track_signup_original_id IS NOT NULL
AND     all_platform <> 'Kpad' 
AND     login_id = 'n-55727237'

SELECT  *
FROM    udi.ods_emr_events_di
WHERE   (ds = ${today} OR ds= TO_CHAR(DATEADD(TO_DATE(${today},"yyyymmdd"),1,'dd'),"yyyymmdd")) 
AND     to_char(CAST (time AS DATETIME),"yyyymmdd") = "${today}"
AND     login_id IS NOT NULL AND login_id != '' AND model IS NOT NULL 
AND     track_signup_original_id IS NOT NULL
AND     all_platform <> 'Kpad' and all_platform <> '门店点餐系统'
AND login_id = 'n-55727237'





 

























--查会员登陆次数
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
        AND customer_key = 'n-11467472'
    ) a JOIN (
        SELECT store_no,store_code,city_name
        FROM cmdm.dim_pub_store_basic
        WHERE ds=MAX_PT("cmdm.dim_pub_store_basic")
    ) b on a.store_id = b.store_no
GROUP BY mbr_id