--@exclude_input=udi.ods_emr_events_di
--@exclude_input=udi.ods_shence_events_di
--odps sql 
--********************************************************************--
--创建时间:2023-03-02 14:51:18
--创建者:刘杰 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE TABLE alg_prd.ads_mbr_login_device_ip_di PARTITION (ds = '${bizdate}')
SELECT
    uuid()          AS data_id
    ,'${bizdate}'   AS adb_time
    ,a.track_signup_original_id
    ,a.manufacturer
    ,a.model
    ,a.ip
    ,a.login_id     AS mbr_id
    ,c.mbr_mobile 
    ,c.mbr_level_name 
    ,d.last_bill_time
    ,c.mbr_discnt_name 
    ,NVL(d.pos_num ,0) AS pos_num
    ,NVL(e.arrange_cnt_td_mbr_arrange_time ,0) 
                    AS paihao_cnt
    ,c.mbr_status_name
    ,TO_DATE('${bizdate}', 'yyyymmdd')
                    AS etl_date
    ,GETDATE()      AS etl_time 
FROM
    (
        SELECT
        track_signup_original_id,
        manufacturer,
        model,
        login_id,
        ip
    FROM
        udi.ods_emr_events_di
    WHERE   (ds = ${bizdate} OR ds= TO_CHAR(DATEADD(TO_DATE(${bizdate},"yyyymmdd"),1,'dd'),"yyyymmdd")) 
    AND     to_char(CAST (time AS DATETIME),"yyyymmdd") = "${bizdate}"
    AND
        all_platform <> "Kpad"
    -- AND model IS NOT NULL 
    AND login_id IS NOT NULL 
    AND login_id != ''
    GROUP BY
        track_signup_original_id,
        manufacturer,
        model,
        login_id,
        ip
    ) a
LEFT JOIN 
    (SELECT
        mbr_id
        ,mbr_discnt_name
        ,mbr_level_name
        ,mbr_mobile
        ,reg_time
        ,mbr_status_name
    FROM 
        cmdm.dim_mbr_basic 
    WHERE 
        ds = '${bizdate}'
    ) c
ON  a.login_id=c.mbr_id
LEFT JOIN
    (SELECT 
        mbr_id
        ,COUNT(pos_id) pos_num
        ,MAX(bill_time) last_bill_time
    FROM 
        edw_prd.dwd_trd_pos_bill_di
    WHERE 
        ds <= '${bizdate}'
    AND pay_status = '2'
    GROUP BY 
        mbr_id
    ) d
ON  a.login_id = d.mbr_id
LEFT JOIN 
    (SELECT 
        customer_key                                  AS mbr_id
        ,COUNT(IF(order_type IN ('3','4'),id,NULL))   AS arrange_cnt_td_mbr_arrange_time
    FROM    
        udi.ods_tydc_order_maininfo_di
    WHERE   
        ds = '${bizdate}'
    AND TO_CHAR(dinning_time,'yyyymmdd') = '${bizdate}'
    GROUP BY 
        customer_key
    ) e
ON     
    a.login_id = e.mbr_id
;





