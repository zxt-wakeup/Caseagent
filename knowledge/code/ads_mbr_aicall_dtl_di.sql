--@exclude_input=udi.src_mbr_aicall_dtl_di
--@exclude_input=cmdm.dim_mbr_basic
--@exclude_input=edw_prd.dws_mbr_score_growth_df
--@exclude_input=uds.ads_cdp_mbr_rfm_df
--@exclude_input=edw_prd.dws_mbr_belong_df
--@exclude_input=udi_dev.manual_mbr_discount_comments_df
--@exclude_input=edw_prd.dws_mbr_bill_df
--odps sql 
--********************************************************************--
--创建时间:2023-07-07 15:07:29
--创建者:康乐 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
SET odps.sql.type.system.odps2 = TRUE
;

WITH mbr_info AS 
(
    SELECT  t1.mbr_id
            ,t1.mbr_level_name
            ,t2.first_bill_time
            ,t2.last_bill_time
            ,t3.cur_growth
            ,t4.rfm_type
            ,encrypt_decrypt(t1.mbr_mobile,'decrypt') as mbr_mobile
            ,t1.reg_channel
            ,t1.reg_time
            ,t1.mbr_status_code
            ,t5.belong_province_name
            ,t5.belong_city_name
            ,t5.belong_store_name
            ,NVL((CAST(REGEXP_SUBSTR(t1.mbr_discnt_name,'[0-9]+[.]?[0-9]*|[.][0-9]+') AS DOUBLE)),10) AS discnt
            ,NVL((CAST(REGEXP_SUBSTR(mbr_discount_comments,'[0-9]+[.]?[0-9]*|[.][0-9]+') AS DOUBLE)),10) AS memo_discnt
    FROM    cmdm.dim_mbr_basic t1
    LEFT OUTER JOIN edw_prd.dws_mbr_bill_df t2
    ON      t1.mbr_id = t2.mbr_id
    AND     t2.ds = '${yesterday}'
    LEFT OUTER JOIN edw_prd.dws_mbr_score_growth_df t3
    ON      t1.mbr_id = t3.mbr_id
    AND     t3.ds = '${yesterday}'
    LEFT OUTER JOIN uds.ads_cdp_mbr_rfm_df t4
    ON      t1.mbr_id = t4.mbr_id
    AND     t4.ds = '${yesterday}'
    LEFT OUTER JOIN edw_prd.dws_mbr_belong_df t5
    ON      t1.mbr_id = t5.mbr_id
    AND     t5.ds = '${yesterday}'
    LEFT OUTER JOIN udi_dev.manual_mbr_discount_comments_df t6
    ON      t1.mbr_id = t6.mbr_id
    AND     t6.ds = "20230517"
    WHERE   t1.ds = '${yesterday}' and t1.mbr_status_code = 0
)
INSERT OVERWRITE table uds.ads_mbr_aicall_dtl_di
PARTITION (ds=${bizdate})
SELECT  
        UUID() as data_id
        ,call_instance_id
        ,call_job_id
        ,call_job_name
        ,customer_telephone as mbr_mobile
        ,customer_name
        ,finish_status
        ,finish_status_desc
        ,call_instance_status
        ,start_time
        ,end_time
        ,duration
        ,mbr_id
        ,mbr_level_name
        ,first_bill_time
        ,last_bill_time
        ,cur_growth
        ,rfm_type
        ,reg_channel
        ,reg_time
        ,mbr_status_code
        ,belong_province_name
        ,belong_city_name
        ,belong_store_name
        ,0.0 AS ltv90
        ,0.0 AS ltv180
        ,0.0 AS ltv360
        ,'${bizdate}' as adb_time
        ,TO_DATE('${bizdate}','yyyymmdd') AS data_time
        ,getdate() AS etl_time
FROM    udi.src_mbr_aicall_dtl_di t1
LEFT JOIN mbr_info t2
ON      t1.customer_telephone = t2.mbr_mobile
where t1.ds=${bizdate}
