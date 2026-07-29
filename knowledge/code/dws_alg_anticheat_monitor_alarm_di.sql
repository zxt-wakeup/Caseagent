--@exclude_input=udi.src_tydc_order_maininfo_di
--odps sql 
--********************************************************************--
--创建时间:2025-05-27 17:15:57
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

------------------1. 订餐_当天订单预留手机号段占比范围超过历史阈值------------------
WITH base as (
    SELECT 
        a.contact_mobile_prefix3
        ,cnt_now,cnt_old
        ,round(rate_now,4) rate_now,round(rate_old,4) rate_old
        ,round((a.rate_now-b.rate_old)/b.rate_old,4) AS cnt_rate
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
            alg_prd.dwd_alg_anticheat_tydc_order_maininfo_di
            where ds=MAX_PT('alg_prd.dwd_alg_anticheat_tydc_order_maininfo_di')
            AND TO_CHAR(gmt_create,'yyyymmdd')='${today}'
            AND contact_mobile_prefix3 IS NOT NULL
            AND status in (0,2) AND SUBSTR(order_id,1,1)!='Z'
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

INSERT INTO alg_prd.dws_alg_anticheat_monitor_alarm_di PARTITION (ds='${today}')
SELECT 
    '订餐-今日创建订单预留手机号段占比异常告警' type_name,
    contact_mobile_prefix3 || '       ' || cnt_now ||  '            ' || round(rate_now*100,2) || '%' || '         ' || round(rate_old*100，2) || '%' || '     ' || round(cnt_rate*100,2) || '%' AS content,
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
FROM base a
LEFT ANTI JOIN 
(
   select * from alg_prd.dws_alg_anticheat_monitor_alarm_di
   where ds=MAX_PT('alg_prd.dws_alg_anticheat_monitor_alarm_di') 
    and type_name='订餐-今日创建订单预留手机号段占比异常告警'
) b 
on a.contact_mobile_prefix3=b.type_key
WHERE is_warning=1 AND cnt_now>20
;

------------------1. 订餐_当天订单预留手机号段占比范围超过历史阈值 预定时间------------------
WITH base as (
    SELECT 
        a.contact_mobile_prefix3
        ,cnt_now,cnt_old
        ,round(rate_now,4) rate_now,round(rate_old,4) rate_old
        ,round((a.rate_now-b.rate_old)/b.rate_old,4) AS cnt_rate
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
            alg_prd.dwd_alg_anticheat_tydc_order_maininfo_di
            where ds=MAX_PT('alg_prd.dwd_alg_anticheat_tydc_order_maininfo_di')
            AND TO_CHAR(dinning_time,'yyyymmdd')='${today}'
            AND contact_mobile_prefix3 IS NOT NULL
            AND status in (0,2) AND SUBSTR(order_id,1,1)!='Z'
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

INSERT INTO alg_prd.dws_alg_anticheat_monitor_alarm_di PARTITION (ds='${today}')
SELECT 
    '订餐-预定今日到店订单预留手机号段占比异常告警' type_name,
    contact_mobile_prefix3 || '       ' || cnt_now ||  '            ' || round(rate_now*100,2) || '%' || '         ' || round(rate_old*100，2) || '%' || '     ' || round(cnt_rate*100,2) || '%' AS content,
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
FROM base a
LEFT ANTI JOIN 
(
   select * from alg_prd.dws_alg_anticheat_monitor_alarm_di
   where ds=MAX_PT('alg_prd.dws_alg_anticheat_monitor_alarm_di') 
    and type_name='订餐-预定今日到店订单预留手机号段占比异常告警'
) b 
on a.contact_mobile_prefix3=b.type_key
WHERE is_warning=1 AND cnt_now>20
;
--------------2. 订餐_连续号累计达到阈值报警(创建时间)----------------------
WITH base AS (
    SELECT 
        a.contact_mobile_prefix9,max(diff_cnt) diff_cnt,max(contact_mobile_post2_set) contact_mobile_post2_set
    FROM 
    (
        SELECT 
            contact_mobile_prefix9,diff,COUNT(1) diff_cnt
        FROM 
        (
            select 
                contact_mobile_prefix3,contact_mobile_prefix9,contact_mobile_post2,next_contact_mobile_post2,
                nvl(next_contact_mobile_post2,9999)-contact_mobile_post2 diff
            from (
                SELECT 
                    contact_mobile_prefix3,contact_mobile_prefix9,contact_mobile_post2,
                    LEAD(contact_mobile_post2) OVER (PARTITION BY contact_mobile_prefix9 ORDER BY contact_mobile_post2) AS next_contact_mobile_post2
                FROM alg_prd.dwd_alg_anticheat_tydc_order_maininfo_di a 
                WHERE a.ds=MAX_PT('alg_prd.dwd_alg_anticheat_tydc_order_maininfo_di')
                    AND contact_mobile_prefix9 IS NOT NULL AND contact_mobile_prefix9 not in ('111111111')
                    AND TO_CHAR(gmt_create,'yyyymmdd')=${today} 
                    AND status in (0,2) 
                GROUP BY contact_mobile_prefix3,contact_mobile_prefix9,contact_mobile_post2
            )t
        )t
        WHERE diff<8999
        GROUP BY contact_mobile_prefix9,diff
        HAVING diff_cnt>3
    )a 
    LEFT JOIN 
    (
        SELECT 
            contact_mobile_prefix9,CONCAT_WS(',',COLLECT_SET(contact_mobile_post2)) contact_mobile_post2_set
        FROM alg_prd.dwd_alg_anticheat_tydc_order_maininfo_di a 
        WHERE a.ds=MAX_PT('alg_prd.dwd_alg_anticheat_tydc_order_maininfo_di') 
            AND contact_mobile_prefix9 IS NOT NULL AND contact_mobile_prefix9 not in ('111111111')
            AND TO_CHAR(gmt_create,'yyyymmdd')=${today}
            AND status in (0,2) AND SUBSTR(order_id,1,1)!='Z'
        GROUP BY contact_mobile_prefix9
    )b ON a.contact_mobile_prefix9=b.contact_mobile_prefix9
    GROUP BY a.contact_mobile_prefix9
)

INSERT INTO alg_prd.dws_alg_anticheat_monitor_alarm_di PARTITION (ds='${today}')
SELECT 
    '订餐-今日创建订单存在连续手机号告警' type_name,
    '\n* 号段:'|| contact_mobile_prefix9 || '       \n      连续号列表:' || contact_mobile_post2_set AS content,
    TO_JSON(named_struct(
        '手机号前9位', contact_mobile_prefix9,
        '连续号段数量', diff_cnt,
        '手机号后2位列表', contact_mobile_post2_set
    )) feature,
    contact_mobile_prefix9 type_key,
    0 execute_msg
FROM base a
LEFT ANTI JOIN 
(
   select * from alg_prd.dws_alg_anticheat_monitor_alarm_di
   where ds=MAX_PT('alg_prd.dws_alg_anticheat_monitor_alarm_di') 
    and type_name='订餐-今日创建订单存在连续手机号告警'
) b
ON a.contact_mobile_prefix9=b.type_key;

--------------3. 订餐_连续号累计达到阈值报警(订餐时间)----------------------
WITH base AS (
    SELECT 
        a.contact_mobile_prefix9,max(diff_cnt) diff_cnt,max(contact_mobile_post2_set) contact_mobile_post2_set
    FROM 
    (
        SELECT 
            contact_mobile_prefix9,diff,COUNT(1) diff_cnt
        FROM 
        (
            select 
                contact_mobile_prefix3,contact_mobile_prefix9,contact_mobile_post2,next_contact_mobile_post2,
                nvl(next_contact_mobile_post2,9999)-contact_mobile_post2 diff
            from (
                SELECT 
                    contact_mobile_prefix3,contact_mobile_prefix9,contact_mobile_post2,
                    LEAD(contact_mobile_post2) OVER (PARTITION BY contact_mobile_prefix9 ORDER BY contact_mobile_post2) AS next_contact_mobile_post2
                FROM alg_prd.dwd_alg_anticheat_tydc_order_maininfo_di a 
                WHERE a.ds=MAX_PT('alg_prd.dwd_alg_anticheat_tydc_order_maininfo_di')
                    AND contact_mobile_prefix9 IS NOT NULL AND contact_mobile_prefix9 not in ('111111111')
                     AND TO_CHAR(dinning_time,'yyyymmdd')=${today}
                     AND status in (0,2) AND SUBSTR(order_id,1,1)!='Z'
                GROUP BY contact_mobile_prefix3,contact_mobile_prefix9,contact_mobile_post2
            )t
        )t
        WHERE diff<8999
        GROUP BY contact_mobile_prefix9,diff
        HAVING diff_cnt>3
    )a 
    LEFT JOIN 
    (
        SELECT 
            contact_mobile_prefix9,CONCAT_WS(',',COLLECT_SET(contact_mobile_post2)) contact_mobile_post2_set
        FROM alg_prd.dwd_alg_anticheat_tydc_order_maininfo_di a 
        WHERE a.ds=MAX_PT('alg_prd.dwd_alg_anticheat_tydc_order_maininfo_di') 
            AND contact_mobile_prefix9 IS NOT NULL AND contact_mobile_prefix9 not in ('111111111')
            AND TO_CHAR(dinning_time,'yyyymmdd')=${today}
            AND status in (0,2) AND SUBSTR(order_id,1,1)!='Z'
        GROUP BY contact_mobile_prefix9
    )b ON a.contact_mobile_prefix9=b.contact_mobile_prefix9
    GROUP BY a.contact_mobile_prefix9
)

INSERT INTO alg_prd.dws_alg_anticheat_monitor_alarm_di PARTITION (ds='${today}')
SELECT 
    '订餐-预定今日到店订单存在连续手机号告警' type_name,
    '\n* 号段:'|| contact_mobile_prefix9 || '       \n      连续号列表:' || contact_mobile_post2_set AS content,
    TO_JSON(named_struct(
        '手机号前9位', contact_mobile_prefix9,
        '连续号段数量', diff_cnt,
        '手机号后2位列表', contact_mobile_post2_set
    )) feature,
    contact_mobile_prefix9 type_key,
    0 execute_msg
FROM base a
LEFT ANTI JOIN 
(
   select * from alg_prd.dws_alg_anticheat_monitor_alarm_di
   where ds=MAX_PT('alg_prd.dws_alg_anticheat_monitor_alarm_di') 
    and type_name='订餐-预定今日到店订单存在连续手机号告警'
) b
ON a.contact_mobile_prefix9=b.type_key;

--------------4. 订餐_单IP当天订单量超过阈值报警(创建时间) ----------------------
WITH base AS (
    SELECT real_client_ip,COUNT(1) AS order_cnt
    FROM udi.src_tydc_cater_order_from_waf_hf
    WHERE ds = MAX_PT('udi.src_tydc_cater_order_from_waf_hf')
    AND TO_CHAR(create_time,'yyyymmdd')=${today}
    GROUP BY real_client_ip
    HAVING order_cnt>30
)

INSERT INTO alg_prd.dws_alg_anticheat_monitor_alarm_di PARTITION (ds='${today}')
SELECT 
    '订餐-今日创建订单某IP订单数异常告警' type_name,
    'ip:'|| real_client_ip || ' 订单数量:' || order_cnt AS content,
    TO_JSON(named_struct(
        'ip', real_client_ip,
        '订单数量', order_cnt
    )) feature,
    real_client_ip type_key,
    0 execute_msg
FROM base a
LEFT ANTI JOIN 
(
   select * from alg_prd.dws_alg_anticheat_monitor_alarm_di
   where ds=MAX_PT('alg_prd.dws_alg_anticheat_monitor_alarm_di') 
    and type_name='订餐-今日创建订单某IP订单数异常告警'
) b
ON a.real_client_ip=b.type_key;

--------------5. 订餐_单IP当天订单量超过阈值报警(订餐时间)----------------------
WITH base AS (
    SELECT real_client_ip,COUNT(1) AS order_cnt
    FROM udi.src_tydc_cater_order_from_waf_hf
    WHERE ds = MAX_PT('udi.src_tydc_cater_order_from_waf_hf')
    AND TO_CHAR(dinningtime,'yyyymmdd')=${today}
    GROUP BY real_client_ip
    HAVING order_cnt>30
)

INSERT INTO alg_prd.dws_alg_anticheat_monitor_alarm_di PARTITION (ds='${today}')
SELECT 
    '订餐-预定今日到店订单某IP订单数异常告警' type_name,
    'ip:'|| real_client_ip || ' 订单数量:' || order_cnt AS content,
    TO_JSON(named_struct(
        'ip', real_client_ip,
        '订单数量', order_cnt
    )) feature,
    real_client_ip type_key,
    0 execute_msg
FROM base a
LEFT ANTI JOIN 
(
   select * from alg_prd.dws_alg_anticheat_monitor_alarm_di
   where ds=MAX_PT('alg_prd.dws_alg_anticheat_monitor_alarm_di') 
    and type_name='订餐-预定今日到店订单某IP订单数异常告警'
) b
ON a.real_client_ip=b.type_key;

--------------6. 订餐_uid订单量超过阈值报警(创建时间)----------------------
WITH base AS (
    SELECT customer_key,COUNT(1) AS order_cnt
    FROM alg_prd.dwd_alg_anticheat_tydc_order_maininfo_di
    WHERE ds=MAX_PT('alg_prd.dwd_alg_anticheat_tydc_order_maininfo_di')
        AND NVL(customer_key,'')!=''
        AND TO_CHAR(gmt_create,'yyyymmdd')=${today}
        AND status in (0,2) AND SUBSTR(order_id,1,1)!='Z'
    GROUP BY customer_key
    HAVING order_cnt>3
)

INSERT INTO alg_prd.dws_alg_anticheat_monitor_alarm_di PARTITION (ds='${today}')
SELECT 
    '订餐-今日创建订单某uid订单数异常告警' type_name,
    'UID:'|| customer_key || '  订单数量:' || order_cnt AS content,
    TO_JSON(named_struct(
        'UID', customer_key,
        '订单数量', order_cnt
    )) feature,
    customer_key type_key,
    0 execute_msg
FROM base a
LEFT ANTI JOIN 
(
   select * from alg_prd.dws_alg_anticheat_monitor_alarm_di
   where ds=MAX_PT('alg_prd.dws_alg_anticheat_monitor_alarm_di') 
    and type_name='订餐-今日创建订单某uid订单数异常告警'
) b
ON a.customer_key=b.type_key;



--------------7. 订餐_uid订单量超过阈值报警(订餐时间)----------------------
WITH base AS (
    SELECT customer_key,COUNT(1) AS order_cnt
    FROM alg_prd.dwd_alg_anticheat_tydc_order_maininfo_di
    WHERE ds=MAX_PT('alg_prd.dwd_alg_anticheat_tydc_order_maininfo_di')
        AND NVL(customer_key,'')!=''
        AND TO_CHAR(dinning_time,'yyyymmdd')=${today}
        AND status in (0,2) AND SUBSTR(order_id,1,1)!='Z'
    GROUP BY customer_key
    HAVING order_cnt>3
)

INSERT INTO alg_prd.dws_alg_anticheat_monitor_alarm_di PARTITION (ds='${today}')
SELECT 
    '订餐-预定今日到店订单某uid订单数异常告警' type_name,
    'UID:'|| customer_key || '  订单数量:' || order_cnt AS content,
    TO_JSON(named_struct(
        'UID', customer_key,
        '订单数量', order_cnt
    )) feature,
    customer_key type_key,
    0 execute_msg
FROM base a
LEFT ANTI JOIN 
(
   select * from alg_prd.dws_alg_anticheat_monitor_alarm_di
   where ds=MAX_PT('alg_prd.dws_alg_anticheat_monitor_alarm_di') 
    and type_name='订餐-预定今日到店订单某uid订单数异常告警'
) b
ON a.customer_key=b.type_key;


--------------8. 订餐-今日创建订单预留手机号订单数异常告警----------------------
WITH base AS (
    SELECT contact_phone_decrypt,COUNT(1) AS order_cnt
    FROM alg_prd.dwd_alg_anticheat_tydc_order_maininfo_di
    WHERE ds=MAX_PT('alg_prd.dwd_alg_anticheat_tydc_order_maininfo_di')
        AND NVL(contact_phone_decrypt,'')!=''
        AND TO_CHAR(gmt_create,'yyyymmdd')=${today}
        AND status in (0,2) AND SUBSTR(order_id,1,1)!='Z'
    GROUP BY contact_phone_decrypt
    HAVING order_cnt>3
)

INSERT INTO alg_prd.dws_alg_anticheat_monitor_alarm_di PARTITION (ds='${today}')
SELECT 
    '订餐-今日创建订单预留手机号订单数异常告警' type_name,
    '预留手机号:'|| contact_phone_decrypt || '  订单数量:' || order_cnt AS content,
    TO_JSON(named_struct(
        '预留手机号', contact_phone_decrypt,
        '订单数量', order_cnt
    )) feature,
    contact_phone_decrypt type_key,
    0 execute_msg
FROM base a
LEFT ANTI JOIN 
(
   select * from alg_prd.dws_alg_anticheat_monitor_alarm_di
   where ds=MAX_PT('alg_prd.dws_alg_anticheat_monitor_alarm_di') 
    and type_name='订餐-今日创建订单预留手机号订单数异常告警'
) b
ON a.contact_phone_decrypt=b.type_key;

--------------9. 订餐-今日到店订单预留手机号订单数异常告警----------------------
WITH base AS (
    SELECT contact_phone_decrypt,COUNT(1) AS order_cnt
    FROM alg_prd.dwd_alg_anticheat_tydc_order_maininfo_di
    WHERE ds=MAX_PT('alg_prd.dwd_alg_anticheat_tydc_order_maininfo_di')
        AND NVL(contact_phone_decrypt,'')!=''
        AND TO_CHAR(dinning_time,'yyyymmdd')=${today}
        AND status in (0,2) AND SUBSTR(order_id,1,1)!='Z'
    GROUP BY contact_phone_decrypt
    HAVING order_cnt>3
)

INSERT INTO alg_prd.dws_alg_anticheat_monitor_alarm_di PARTITION (ds='${today}')
SELECT 
    '订餐-今日到店订单预留手机号订单数异常告警' type_name,
    '预留手机号:'|| contact_phone_decrypt || '  订单数量:' || order_cnt AS content,
    TO_JSON(named_struct(
        '预留手机号', contact_phone_decrypt,
        '订单数量', order_cnt
    )) feature,
    contact_phone_decrypt type_key,
    0 execute_msg
FROM base a
LEFT ANTI JOIN 
(
   select * from alg_prd.dws_alg_anticheat_monitor_alarm_di
   where ds=MAX_PT('alg_prd.dws_alg_anticheat_monitor_alarm_di') 
    and type_name='订餐-今日到店订单预留手机号订单数异常告警'
) b
ON a.contact_phone_decrypt=b.type_key;


--------------10. 订餐-预定明天到店某uid订单数异常告警----------------------
WITH base AS (
    SELECT customer_key,COUNT(1) AS order_cnt
    FROM alg_prd.dwd_alg_anticheat_tydc_order_maininfo_di
    WHERE ds=MAX_PT('alg_prd.dwd_alg_anticheat_tydc_order_maininfo_di')
        AND NVL(customer_key,'')!=''
        AND TO_CHAR(dinning_time,'yyyymmdd')=${today_add1}
        AND status in (0,2) AND SUBSTR(order_id,1,1)!='Z'
    GROUP BY customer_key
    HAVING order_cnt>3
)

INSERT INTO alg_prd.dws_alg_anticheat_monitor_alarm_di PARTITION (ds='${today}')
SELECT 
    '订餐-预定明天到店某uid订单数异常告警' type_name,
    'UID:'|| customer_key || '  订单数量:' || order_cnt AS content,
    TO_JSON(named_struct(
        'UID', customer_key,
        '订单数量', order_cnt
    )) feature,
    customer_key type_key,
    0 execute_msg
FROM base a
LEFT ANTI JOIN 
(
   select * from alg_prd.dws_alg_anticheat_monitor_alarm_di
   where ds=MAX_PT('alg_prd.dws_alg_anticheat_monitor_alarm_di') 
    and type_name='订餐-预定明天到店某uid订单数异常告警'
) b
ON a.customer_key=b.type_key;

--------------11. 订餐-预定明天到店预留手机号订单数异常告警----------------------
WITH base AS (
    SELECT contact_phone_decrypt,COUNT(1) AS order_cnt
    FROM alg_prd.dwd_alg_anticheat_tydc_order_maininfo_di
    WHERE ds=MAX_PT('alg_prd.dwd_alg_anticheat_tydc_order_maininfo_di')
        AND NVL(contact_phone_decrypt,'')!=''
        AND TO_CHAR(dinning_time,'yyyymmdd')=${today_add1}
        AND status in (0,2) AND SUBSTR(order_id,1,1)!='Z'
    GROUP BY contact_phone_decrypt
    HAVING order_cnt>3
)

INSERT INTO alg_prd.dws_alg_anticheat_monitor_alarm_di PARTITION (ds='${today}')
SELECT 
    '订餐-预定明天到店预留手机号订单数异常告警' type_name,
    '预留手机号:'|| contact_phone_decrypt || '  订单数量:' || order_cnt AS content,
    TO_JSON(named_struct(
        '预留手机号', contact_phone_decrypt,
        '订单数量', order_cnt
    )) feature,
    contact_phone_decrypt type_key,
    0 execute_msg
FROM base a
LEFT ANTI JOIN 
(
   select * from alg_prd.dws_alg_anticheat_monitor_alarm_di
   where ds=MAX_PT('alg_prd.dws_alg_anticheat_monitor_alarm_di') 
    and type_name='订餐-预定明天到店预留手机号订单数异常告警'
) b
ON a.contact_phone_decrypt=b.type_key;

--------------8. 订餐_用户名订单量超过阈值报警(创建时间)----------------------
-- WITH base AS (
--     SELECT mbr_name,COUNT(1) AS order_cnt
--     FROM alg_prd.dwd_alg_anticheat_tydc_order_maininfo_di
--     WHERE ds=MAX_PT('alg_prd.dwd_alg_anticheat_tydc_order_maininfo_di')
--       AND TO_CHAR(gmt_create,'yyyymmdd')=${today}
--       AND nvl(mbr_name,'')!='' and LENGTH(mbr_name)>3 AND status in (0,2)
--     GROUP BY mbr_name
--     HAVING order_cnt>10
-- )

-- INSERT INTO alg_prd.dws_alg_anticheat_monitor_alarm_di PARTITION (ds='${today}')
-- SELECT 
--     '订餐-今日创建订单某用户名订单数异常告警' type_name,
--     '用户名:'|| mbr_name || ' 订单数量:' || order_cnt AS content,
--     TO_JSON(named_struct(
--         '用户名', mbr_name,
--         '订单数量', order_cnt
--     )) feature,
--     mbr_name type_key,
--     0 execute_msg
-- FROM base a
-- LEFT ANTI JOIN 
-- (
--    select * from alg_prd.dws_alg_anticheat_monitor_alarm_di
--    where ds=MAX_PT('alg_prd.dws_alg_anticheat_monitor_alarm_di') 
--     and type_name='订餐_用户名订单量超过阈值报警(创建时间)'
-- ) b
-- ON a.mbr_name=b.type_key;

--------------9. 订餐_用户名订单量超过阈值报警(订餐时间)----------------------
-- WITH base AS (
--     SELECT mbr_name,COUNT(1) AS order_cnt
--     FROM alg_prd.dwd_alg_anticheat_tydc_order_maininfo_di
--     WHERE ds=MAX_PT('alg_prd.dwd_alg_anticheat_tydc_order_maininfo_di')
--       AND TO_CHAR(dinning_time,'yyyymmdd')=${today}
--       AND nvl(mbr_name,'')!=''  and LENGTH(mbr_name)>3 AND status in (0,2)
--     GROUP BY mbr_name
--     HAVING order_cnt>10
-- )

-- INSERT INTO alg_prd.dws_alg_anticheat_monitor_alarm_di PARTITION (ds='${today}')
-- SELECT 
--     '订餐-预定今日到店订单某用户名订单数异常告警' type_name,
--     '用户名:'|| mbr_name || ' 订单数量:' || order_cnt AS content,
--     TO_JSON(named_struct(
--         '用户名', mbr_name,
--         '订单数量', order_cnt
--     )) feature,
--     mbr_name type_key,
--     0 execute_msg
-- FROM base a
-- LEFT ANTI JOIN 
-- (
--    select * from alg_prd.dws_alg_anticheat_monitor_alarm_di
--    where ds=MAX_PT('alg_prd.dws_alg_anticheat_monitor_alarm_di') 
--     and type_name='订餐-预定今日到店订单某用户名订单数异常告警'
-- ) b
-- ON a.mbr_name=b.type_key;


--------------10. 订餐_昵称订单量超过阈值报警(创建时间)----------------------
-- WITH base AS (
--     SELECT nick_name,COUNT(1) AS order_cnt
--     FROM alg_prd.dwd_alg_anticheat_tydc_order_maininfo_di
--     WHERE ds=MAX_PT('alg_prd.dwd_alg_anticheat_tydc_order_maininfo_di')
--       AND TO_CHAR(gmt_create,'yyyymmdd')=${today}
--       AND nvl(nick_name,'')!=''  and LENGTH(nick_name)>3 AND status in (0,2)
--     GROUP BY nick_name
--     HAVING order_cnt>10
-- )

-- INSERT INTO alg_prd.dws_alg_anticheat_monitor_alarm_di PARTITION (ds='${today}')
-- SELECT 
--     '订餐-今日创建订单某用户昵称订单数异常告警' type_name,
--     '昵称:'|| nick_name || ' 订单数量:' || order_cnt AS content,
--     TO_JSON(named_struct(
--         '昵称', nick_name,
--         '订单数量', order_cnt
--     )) feature,
--     nick_name type_key,
--     0 execute_msg
-- FROM base a
-- LEFT ANTI JOIN 
-- (
--    select * from alg_prd.dws_alg_anticheat_monitor_alarm_di
--    where ds=MAX_PT('alg_prd.dws_alg_anticheat_monitor_alarm_di') 
--     and type_name='订餐-今日创建订单某用户昵称订单数异常告警'
-- ) b
-- ON a.nick_name=b.type_key;


--------------11. 订餐_昵称订单量超过阈值报警(订餐时间)----------------------
-- WITH base AS (
--     SELECT nick_name,COUNT(1) AS order_cnt
--     FROM alg_prd.dwd_alg_anticheat_paihao_q_number_list_di
--     WHERE ds=MAX_PT('alg_prd.dwd_alg_anticheat_paihao_q_number_list_di')
--       AND TO_CHAR(q_data_create_time,'yyyymmdd')=${today}
--       AND nvl(nick_name,'')!=''  and LENGTH(nick_name)>3
--     GROUP BY nick_name
--     HAVING order_cnt>10
-- )

-- INSERT INTO alg_prd.dws_alg_anticheat_monitor_alarm_di PARTITION (ds='${today}')
-- SELECT 
--     '订餐-预定今日到店订单某用户昵称订单数异常告警' type_name,
--     '昵称:'|| nick_name || ' 订单数量:' || order_cnt AS content,
--     TO_JSON(named_struct(
--         '昵称', nick_name,
--         '订单数量', order_cnt
--     )) feature,
--     nick_name type_key,
--     0 execute_msg
-- FROM base a
-- LEFT ANTI JOIN 
-- (
--    select * from alg_prd.dws_alg_anticheat_monitor_alarm_di
--    where ds=MAX_PT('alg_prd.dws_alg_anticheat_monitor_alarm_di') 
--     and type_name='订餐-预定今日到店订单某用户昵称订单数异常告警'
-- ) b
-- ON a.nick_name=b.type_key;

--------------12. 排号_单IP当天订单量超过阈值报警----------------------
WITH base AS (
    SELECT real_client_ip,COUNT(1) AS order_cnt
    FROM udi.src_tydc_qcenter_order_from_waf_hf 
    WHERE ds = MAX_PT('udi.src_tydc_qcenter_order_from_waf_hf')
    AND TO_CHAR(create_time,'yyyymmdd')=${today}
    GROUP BY real_client_ip
    HAVING order_cnt>100
)

INSERT INTO alg_prd.dws_alg_anticheat_monitor_alarm_di PARTITION (ds='${today}')
SELECT 
    '排号-今日创建订单某IP订单数异常告警' type_name,
    'ip:'|| real_client_ip || ' 订单数量:' || order_cnt AS content,
    TO_JSON(named_struct(
        'ip', real_client_ip,
        '订单数量', order_cnt
    )) feature,
    real_client_ip type_key,
    0 execute_msg
FROM base a
LEFT ANTI JOIN 
(
   select * from alg_prd.dws_alg_anticheat_monitor_alarm_di
   where ds=MAX_PT('alg_prd.dws_alg_anticheat_monitor_alarm_di') 
    and type_name='排号-今日创建订单某IP订单数异常告警'
) b
ON a.real_client_ip=b.type_key;

--------------13. 排号_uid订单量超过阈值报警(创建时间)----------------------
WITH base AS (
    SELECT q_customer_key,COUNT(1) AS order_cnt
    FROM alg_prd.dwd_alg_anticheat_paihao_q_number_list_di
    WHERE ds=MAX_PT('alg_prd.dwd_alg_anticheat_paihao_q_number_list_di')
     AND TO_CHAR(q_data_create_time,'yyyymmdd')=${today}
      AND nvl(q_customer_key,'')!=''
    GROUP BY q_customer_key
    HAVING order_cnt>30
)

INSERT INTO alg_prd.dws_alg_anticheat_monitor_alarm_di PARTITION (ds='${today}')
SELECT 
    '排号-今日创建订单某uid订单数异常告警' type_name,
    'UID:'|| q_customer_key || '    订单数量:' || order_cnt AS content,
    TO_JSON(named_struct(
        'UID', q_customer_key,
        '订单数量', order_cnt
    )) feature,
    q_customer_key type_key,
    0 execute_msg
FROM base a
LEFT ANTI JOIN 
(
   select * from alg_prd.dws_alg_anticheat_monitor_alarm_di
   where ds=MAX_PT('alg_prd.dws_alg_anticheat_monitor_alarm_di') 
    and type_name='排号-今日创建订单某uid订单数异常告警'
) b
ON a.q_customer_key=b.type_key;

-- --------------14. 排号_用户名订单量超过阈值报警(创建时间)----------------------
-- WITH base AS (
--     SELECT mbr_name,COUNT(1) AS order_cnt
--     FROM alg_prd.dwd_alg_anticheat_paihao_q_number_list_di
--     WHERE ds=MAX_PT('alg_prd.dwd_alg_anticheat_paihao_q_number_list_di')
--       AND TO_CHAR(q_data_create_time,'yyyymmdd')=${today}
--       AND nvl(mbr_name,'')!=''  and LENGTH(mbr_name)>3
--     GROUP BY mbr_name
--     HAVING order_cnt>10
-- )

-- INSERT INTO alg_prd.dws_alg_anticheat_monitor_alarm_di PARTITION (ds='${today}')
-- SELECT 
--     '排号_用户名订单量超过阈值报警(创建时间)' type_name,
--     '用户名:'|| mbr_name || '   订单数量:' || order_cnt AS content,
--     TO_JSON(named_struct(
--         '用户名', mbr_name,
--         '订单数量', order_cnt
--     )) feature,
--     mbr_name type_key,
--     0 execute_msg
-- FROM base a
-- LEFT ANTI JOIN 
-- (
--    select * from alg_prd.dws_alg_anticheat_monitor_alarm_di
--    where ds=MAX_PT('alg_prd.dws_alg_anticheat_monitor_alarm_di') 
--     and type_name='排号_用户名订单量超过阈值报警(创建时间)'
-- ) b
-- ON a.mbr_name=b.type_key;

--------------15. 排号_昵称订单量超过阈值报警(创建时间)----------------------
-- WITH base AS (
--     SELECT nick_name,COUNT(1) AS order_cnt
--     FROM alg_prd.dwd_alg_anticheat_paihao_q_number_list_di
--     WHERE ds=MAX_PT('alg_prd.dwd_alg_anticheat_paihao_q_number_list_di')
--         AND TO_CHAR(q_data_create_time,'yyyymmdd')=${today}
--     AND nvl(nick_name,'')!='' and LENGTH(nick_name)>3
--     GROUP BY nick_name
--     HAVING order_cnt>10
-- )

-- INSERT INTO alg_prd.dws_alg_anticheat_monitor_alarm_di PARTITION (ds='${today}')
-- SELECT 
--     '排号_昵称订单量超过阈值报警(创建时间)' type_name,
--     '昵称:'|| nick_name || ' 订单数量:' || order_cnt AS content,
--     TO_JSON(named_struct(
--         '昵称', nick_name,
--         '订单数量', order_cnt
--     )) feature,
--     nick_name type_key,
--     0 execute_msg
-- FROM base a
-- LEFT ANTI JOIN 
-- (
--    select * from alg_prd.dws_alg_anticheat_monitor_alarm_di
--    where ds=MAX_PT('alg_prd.dws_alg_anticheat_monitor_alarm_di') 
--     and type_name='排号_昵称订单量超过阈值报警(创建时间)'
-- ) b
-- ON a.nick_name=b.type_key;

-- SELECT * from alg_prd.dws_alg_anticheat_monitor_alarm_di
--    where ds=MAX_PT('alg_prd.dws_alg_anticheat_monitor_alarm_di') 




