--odps sql 
--********************************************************************--
--创建时间:2025-05-27 14:54:01
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

SELECT * FROM 
alg_prd.dws_alg_anticheat_monitor_alarm_di 
WHERE ds=MAX_PT('alg_prd.dws_alg_anticheat_monitor_alarm_di')

SELECT * from
alg_prd.ads_alg_anticheat_monitor_alarm_result_di
WHERE ds=MAX_PT('alg_prd.ads_alg_anticheat_monitor_alarm_result_di')


WITH base as (
    SELECT 
        a.contact_mobile_prefix3,a.cnt_now,b.cnt_old
        ,rate_now,rate_old
        ,(a.rate_now-b.rate_old)/b.rate_old AS cnt_rate
        ,if(((a.rate_now-b.rate_old)/b.rate_old )>0.2,1,0) AS is_warning
    FROM 
    (
        
        select contact_mobile_prefix3,count(1) as cnt_now
            ,count(1) / max(total_cnt) AS rate_now
        from (
            select 
                contact_mobile_prefix3,
                COUNT(*) OVER () AS total_cnt
            from 
            alg_prd.dwd_alg_anticheat_tydc_order_maininfo_hf
            where ds=MAX_PT('alg_prd.dwd_alg_anticheat_tydc_order_maininfo_hf')
            AND TO_CHAR(gmt_create,'yyyymmdd')='${today}'
            AND contact_mobile_prefix3 IS NOT NULL
        )t
        GROUP BY contact_mobile_prefix3
    )a
    LEFT JOIN 
    (
        SELECT 
            contact_mobile_prefix3,count(1) as cnt_old,
            count(1) / max(total_cnt) AS rate_old
        FROM 
        (
            SELECT id,contact_phone_encrypt,order_id,
                SUBSTR(tydc_encrypt_decrypt(contact_phone_encrypt,'decrypt'),1,3) AS contact_mobile_prefix3,
                COUNT(*) OVER () AS total_cnt
            FROM 
            udi.src_tydc_order_maininfo_di
            WHERE ds>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 90), 'yyyymmdd')
            GROUP BY id,contact_phone_encrypt,order_id,contact_phone_encrypt
        )t 
        GROUP BY contact_mobile_prefix3
    )b ON a.contact_mobile_prefix3=b.contact_mobile_prefix3
)

SELECT 
    '当天订单预留手机号段占比范围超过历史0.2%' type_name,
    '号段:'|| contact_mobile_prefix3 || ' 今日订单数:' || cnt_now || '历史订单数' ||cnt_old || ' 今日订单数占比:' || rate_now || ' 历史订单数占比:' || rate_old || ' 今日订单占比超过历史订单占比:' || cnt_rate AS content,
    TO_JSON(named_struct(
        '号段', contact_mobile_prefix3,
        '今日订单数', cnt_now,
        '历史订单数',cnt_old,
        '今日订单数占比', rate_now,
        '历史订单数占比',rate_old,
        '今日订单占比超过历史订单占比', cnt_rate
    )) feature,
    contact_mobile_prefix3 key,
    0 execute_msg
FROM base 
WHERE is_warning=1 AND cnt_now>50
;





INSERT OVERWRITE alg_prd.dwd_alg_anticheat_tydc_order_maininfo_di PARTITION (ds='20250524')
SELECT 
    id,order_id,store_id,store_name,customer_key,contact_name,contact_phone,
    backup_phone,gender,dinning_number,dinning_time,dinning_time_long,channel,
    status,order_type,market_type,reserved_time,dinning_type,paihao_id,queue_qr,
    cust_memo,agent_memo,memo,is_payment,is_park_message,is_sms,is_audit,is_issued,
    has_dish,pay_fee,is_refund,refund_fee,is_pull,gmt_order,gmt_create,creator_id,
    gmt_modify,modifier_id,total_fee,table_shape_id,diversion,is_notify,notify_mark,
    tripartite_id,etl_flag,etl_date,etl_time,is_exclusive,peak_id,phone_location,
    contact_phone_encrypt,
    tydc_encrypt_decrypt(contact_phone_encrypt,'decrypt') contact_phone_decrypt,
    nick_name,mbr_name,mbr_mobile,
    SUBSTR(tydc_encrypt_decrypt(contact_phone_encrypt,'decrypt'),1,3) AS contact_mobile_prefix3,
    SUBSTR(tydc_encrypt_decrypt(contact_phone_encrypt,'decrypt'),1,9) AS contact_mobile_prefix9,
    SUBSTR(tydc_encrypt_decrypt(contact_phone_encrypt,'decrypt'),
        LENGTH(tydc_encrypt_decrypt(contact_phone_encrypt,'decrypt'))-1,2) AS contact_mobile_post2,
    '' ip
FROM udi.src_tydc_order_maininfo_hf a 
LEFT JOIN (
    SELECT mbr_id
        ,ENCRYPT_DECRYPT(mbr_mobile,'decrypt') AS mbr_mobile 
        ,nick_name,mbr_name
    FROM cmdm.dim_mbr_basic  
    WHERE ds=MAX_PT('cmdm.dim_mbr_basic')
)b ON a.customer_key=b.mbr_id
WHERE a.ds='20250524'
