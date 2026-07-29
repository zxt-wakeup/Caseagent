--@exclude_output=alg_prd.dwd_anticheat_feature_di
--odps sql 
--********************************************************************--
--author:康乐
--create time:2022-08-12 12:46:07
--********************************************************************--
with mobile_mbr AS (
    SELECT 
        mbr_mobile,count(1) as mobile_mbr_cnt
        ,sum(if(reg_time>'${date1year} 00:00:00' and mbr_status_code in (1,2,4),1,0)) as mobile_logoff_cnt_1year
        ,sum(if(mbr_status_code = 3,1,0)) as mobile_banned_cnt
    FROM 
        cmdm.dim_mbr_basic 
    WHERE 
        ds=${bizdate} AND mbr_mobile IS NOT NULL 
    GROUP BY mbr_mobile
),
mobile_reg AS (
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
            ) 
    WHERE   gmt_create >= "${date1year} 00:00:00"
    GROUP BY phone
),
change_mobile AS (
    SELECT mbr_mobile,count(distinct member_id) as change_mbr_cnt
    FROM
    (
        SELECT 
            cipher_value_after as mbr_mobile,member_id
        FROM
            udi.ods_mbr_opt_log_mobile_df
        WHERE 
            ds=${bizdate}
    ) a group by mbr_mobile
),
complaint AS (
    select member_phone AS mbr_mobile,count(1) as complaint_cnt,count(distinct member_id) as complaint_mbr_cnt
    ,count(distinct store_message) as complaint_store_cnt
    FROM udi.ods_trd_ticket_basic_message_df
    WHERE ds = '${bizdate}' and ticket_type like '投诉%' and ticket_content IS NOT NULL
    group by member_phone
)
INSERT OVERWRITE TABLE alg_prd.dwd_anticheat_feature_di
PARTITION (ds='${bizdate}',type='mobile')
SELECT 
    mobile_mbr.mbr_mobile
    ,concat_ws('|',mobile_mbr.mobile_mbr_cnt -- 1
    ,nvl(change_mobile.change_mbr_cnt,0) -- 2
    ,mobile_logoff_cnt_1year -- 3
    ,nvl(complaint_cnt,0) -- 4
    ,nvl(complaint_mbr_cnt,0) -- 5
    ,nvl(complaint_store_cnt,0) -- 6
    ,mobile_mbr.mobile_banned_cnt -- 7 
    ,nvl(mobile_reg.mobile_reg_cnt,0) -- 8
    ) AS feature
    ,'0' AS code
    ,'' AS rule_code
FROM mobile_mbr
LEFT OUTER JOIN change_mobile
ON mobile_mbr.mbr_mobile = change_mobile.mbr_mobile
LEFT OUTER JOIN complaint
on mobile_mbr.mbr_mobile =  complaint.mbr_mobile
LEFT OUTER JOIN mobile_reg
ON mobile_mbr.mbr_mobile = mobile_reg.mbr_mobile
WHERE (mobile_mbr.mobile_mbr_cnt>1 OR mobile_reg.mobile_reg_cnt>1 OR change_mobile.mbr_mobile IS NOT NULL OR complaint.mbr_mobile IS NOT NULL )
-- and length(mobile_mbr.mbr_mobile)>=11












