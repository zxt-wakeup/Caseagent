--1.新特征是否跑通
SELECT
key
,split(feature,'\\|')[1]
,split(feature,'\\|')[33]
-- ,split(feature,'\\|')[16] AS login_cnt 
-- ,split(feature,'\\|')[32] AS today_device_rule_code
-- ,split(feature,'\\|')[36] AS pos_citycnt_30day
-- ,*
FROM 
alg_prd.dwd_anticheat_feature_hi
WHERE 
type='mbr'
AND 
ds='${today}'
AND 
hh <= '${lasthour}'
AND  split(feature,'\\|')[33] != 0

--新策略是否生效
SELECT
*
FROM       
alg_prd.dws_anticheat_rule_hi
WHERE 
type='mbr'
AND 
ds='${today}'
AND 
hh='10'
AND 
key = 'n-85809600374464'



--昨日特征
SELECT
key
,feature
,split(feature,'\\|')[13] AS pos_store_cnt
,split(feature,'\\|')[14] AS pos_city_cnt
,*
FROM 
alg_prd.dwd_anticheat_feature_hi
WHERE 
type='mbr'
AND 
ds='20231129'
AND 
hh <= 24
AND 
key = 'n-78922290'
--离线数据少一条



--pos特征
SELECT
    a.*
    FROM
(
    SELECT
    mbr_id
    ,bill_time
    ,store_code
    ,bill_money
    ,coupon_money
    ,*
    FROM
    edw_prd.dwd_trd_pos_bill_di
    where ds=${bizdate}
    AND  
    mbr_id = 'n-99538114073920'
    WHERE ((ds=${bizdate} and bill_time<='${fbizdate} 23:59:59') or (ds=${yesterday} and bill_time>='${fbizdate} 00:00:00')) and mbr_id IS NOT NULL
) a JOIN (
    SELECT store_code,city_name
    FROM cmdm.dim_pub_store_basic
    WHERE ds=${bizdate}
) b on a.store_code = b.store_code
WHERE mbr_id = 'n-99538114073920'




--pos特征
SELECT
mbr_id
,count(1) as pos_cnt
,count(distinct store_code) as pos_store_cnt
,count(distinct city_name) as pos_city_cnt
,max(bill_time) as last_pos_time
FROM
(
SELECT member_id as mbr_id,shop_id ,from_unixtime(int(bill_time/1000)) as bill_time,*
FROM udi.src_pos_pro_table_bill_hi
WHERE ds = ${yesterday} --这里有个坑，这个小时级别的账单表，当天的数据更新到了前一天的分区
AND pay_status=2
AND from_unixtime(int(bill_time/1000))<="${ftoday} ${lasthour}:59:59"
AND from_unixtime(int(bill_time/1000))>="${ftoday} 00:00:00"
AND member_id = 'n-78922290'
) a
JOIN (
    SELECT pos_store_id,store_code,city_name
    FROM cmdm.dim_pub_store_basic
    WHERE ds= MAX_PT("cmdm.dim_pub_store_basic") and store_status_code=0
) b on a.shop_id = b.pos_store_id
group by mbr_id



-------------天级别
SELECT
key
-- ,split(feature,'\\|')[1]
-- ,split(feature,'\\|')[44]
,split(feature,'\\|')[6]
-- ,split(feature,'\\|')[16] AS login_cnt 
-- ,split(feature,'\\|')[32] AS today_device_rule_code
-- ,split(feature,'\\|')[36] AS pos_citycnt_30day
-- ,*
FROM 
alg_prd.dwd_anticheat_feature_di
WHERE 
type='mbr'
AND 
ds='${today}'
AND  split(feature,'\\|')[44] != 0




SELECT *
    -- key AS mbr_mobile,
    -- split(feature,'\\|')[0] AS mobile_mbr_cnt
    -- ,split(feature,'\\|')[1] AS change_mbr_cnt
    -- ,split(feature,'\\|')[2] AS mobile_complaint_cnt
    -- ,split(feature,'\\|')[3] AS mobile_complaint_mbr_cnt
    -- ,split(feature,'\\|')[4] AS mobile_complaint_store_cnt
    -- ,split(feature,'\\|')[6] AS mobile_banned_cnt
    -- ,split(feature,'\\|')[7] AS mobile_reg_cnt
FROM 
    alg_prd.dws_anticheat_rule_hi 
WHERE 
    ds=${bizdate}
AND 
type='mbr' AND ds=${bizdate} AND hh='24'




WITH NEW AS (

--会员手机号变更特征
SELECT 
phone as mbr_mobile,
ENCRYPT_DECRYPT(phone,'decrypt') AS phone1,
count(distinct member_id) as mobile_reg_cnt
FROM
(
SELECT
ENCRYPT_DECRYPT(phone,'encrypt') AS phone
,member_id
,gmt_create
FROM  
udi.src_mbr_member_phone_id_di 
WHERE ds>='20230327' AND ds <='20231211' AND phone <> ''
UNION 
SELECT 
phone
,member_id
,gmt_create
FROM
udi.src_mbr_member_phone_id_di 
WHERE ds >= '20231212' AND phone <> ''
)
WHERE gmt_create>="${date1year} 00:00:00"
GROUP BY phone , ENCRYPT_DECRYPT(phone,'decrypt')
HAVING count(distinct member_id) >=3

),OLD AS (

--新旧校验
SELECT 
phone as mbr_mobile,
count(distinct member_id) as mobile_reg_cnt
FROM
(
SELECT
ENCRYPT_DECRYPT(phone,'decrypt') AS phone
,member_id
,gmt_create
FROM  
udi.src_mbr_member_phone_id_di 
WHERE ds >= '20231212' AND phone <> ''
UNION 
SELECT 
phone
,member_id
,gmt_create
FROM
udi.src_mbr_member_phone_id_di 
WHERE ds>='20230327' AND ds <='20231211'
)
WHERE gmt_create>="${date1year} 00:00:00" AND phone <> ''
GROUP BY phone  
HAVING count(distinct member_id) >=3

)

SELECT * FROM NEW LEFT JOIN OLD on NEW.phone1 = OLD.mbr_mobile 


SELECT ENCRYPT_DECRYPT('18966534158','encrypt')





























SELECT 
phone
FROM
udi.src_mbr_member_phone_id_di 
WHERE ds = '20231212'
AND  phone in ('WoHzRU1qBl70LmMUnP3kJA==','9xZJD3jhZMpr3X2mfLRk2Q==','oAuTuoF5QlahiEh24PHa+A==')
-- AND  phone in ('13005605860','13011122328','13030986840')



SELECT
ENCRYPT_DECRYPT('r2WK9S9GJyseHdAb2452hw==','enencrypt') 



SELECT 
phone
,member_id
,gmt_create
FROM
udi.src_mbr_member_phone_id_di 
WHERE ds >= '20231212'
AND phone in( 'ivuI6gO5cCFEtpBg6vpnig==','13921108042')








SELECT 
phone as mbr_mobile,
count(distinct member_id) as mobile_reg_cnt
FROM
(
SELECT
ENCRYPT_DECRYPT(phone,'encrypt') AS phone
,member_id
,gmt_create
FROM  
udi.src_mbr_member_phone_id_di 
WHERE ds>='20230327' AND ds <='20231211' AND phone <> ''
)
WHERE gmt_create>="${date1year} 00:00:00"
GROUP BY phone 
HAVING count(distinct member_id) >= 5











SELECT 
key,split(feature,'\\|')[1] 
FROM 
alg_prd.dwd_anticheat_feature_di 
WHERE 
ds ='20231212' AND type='mbr'
AND 
split(feature,'\\|')[1] in 
(SELECT mbr_mobile FROM (





    SELECT  phone AS mbr_mobile
            ,COUNT(DISTINCT member_id) AS mobile_reg_cnt
    FROM    (
                SELECT  ENCRYPT_DECRYPT(phone,'encrypt') AS phone
                        ,member_id
                        ,gmt_create
                FROM    udi.src_mbr_member_phone_id_di --之前的刷成密文
                WHERE   ds >= '20230327'
                AND     ds <= '20231211'
                AND     phone <> ''
                UNION
                SELECT  phone
                        ,member_id
                        ,gmt_create
                FROM    udi.src_mbr_member_phone_id_di --之后的选密文
                WHERE   ds >= '20231212'
                AND     phone <> ''
                AND     LENGTH(phone) > 11
                -- AND     LENGTH(phone) < 11
            ) 
    WHERE   gmt_create >= "${date1year} 00:00:00"
    GROUP BY phone
    -- HAVING  COUNT(DISTINCT member_id) >= 5
    HAVING  phone = '5ZWicrFbReK9CnzDlFfNsw=='





)
)
GROUP BY key,split(feature,'\\|')[1] 


    SELECT 
        mbr_id,mbr_level_code,reg_time,mbr_mobile,reg_channel
    FROM
        cmdm.dim_mbr_basic 
    WHERE ds=${bizdate}
    AND mbr_id='n-71881536'