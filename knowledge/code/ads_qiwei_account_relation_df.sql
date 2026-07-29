--@exclude_input=udi_dev.manual_mbr_discount_comments_df
--@exclude_input=alg_prd.dim_qiwei_account_df
--odps sql 
--********************************************************************--
--创建时间:2023-07-03 17:02:44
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
            ,t1.mbr_mobile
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
    AND     t2.ds = '${bizdate}'
    LEFT OUTER JOIN edw_prd.dws_mbr_score_growth_df t3
    ON      t1.mbr_id = t3.mbr_id
    AND     t3.ds = '${bizdate}'
    LEFT OUTER JOIN uds.ads_cdp_mbr_rfm_df t4
    ON      t1.mbr_id = t4.mbr_id
    AND     t4.ds = '${bizdate}'
    LEFT OUTER JOIN edw_prd.dws_mbr_belong_df t5
    ON      t1.mbr_id = t5.mbr_id
    AND     t5.ds = '${bizdate}'
    LEFT OUTER JOIN udi_dev.manual_mbr_discount_comments_df t6
    ON      t1.mbr_id = t6.mbr_id
    AND     t6.ds = "20230517"
    WHERE   t1.ds = '${bizdate}'
)
,qiwei_account AS(
-- (
--     SELECT  *
--     FROM    alg_prd.dim_qiwei_account_df
--     WHERE   ds = MAX_PT("alg_prd.dim_qiwei_account_df")
    SELECT dept_user_id AS user_id
            ,dept_store_deptname AS store_name
            ,dept_user_name AS user_name
    FROM udi.src_mbr_ope_qiwei_dept_df
    WHERE ds = '${bizdate}'
)
,qiwei_relation AS 
(
    SELECT  dept_userid
            ,wx_ext_userid
            ,unionid
            ,add_time
            ,add_way
    FROM    udi.src_mbr_ope_qiwei_member_all_df
    WHERE   ds = MAX_PT("udi.src_mbr_ope_qiwei_member_all_df")
    AND     dept_userid IS NOT NULL
)
,qiwei_member AS 
(
    SELECT  *
    FROM    (
                SELECT  wx_userid
                        ,member_id
                        ,ROW_NUMBER() OVER (PARTITION BY wx_userid,member_id ORDER BY create_time DESC ) rn
                FROM    udi.ods_mbr_ope_qiwei_member_join_df
                WHERE   ds = MAX_PT("udi.ods_mbr_ope_qiwei_member_join_df")
                AND     member_id IS NOT NULL
            ) a
    WHERE   rn = 1
)
INSERT OVERWRITE TABLE alg_prd.ads_qiwei_account_relation_df PARTITION (ds = '${bizdate}')
SELECT  UUID() AS data_id
        ,dept_userid
        ,NULL AS user_name
        ,NULL AS mobile
        ,store_name
        ,wx_ext_userid
        ,unionid
        ,member_id
        ,add_time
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
        ,TO_CHAR(TO_DATE(add_time,'yyyy-mm-dd hh:mi:ss'),"yyyymmdd") AS adb_time
        ,TO_DATE('${bizdate}','yyyymmdd') AS data_time
        ,GETDATE() AS etl_time
        ,cast(add_way as bigint) as add_way
FROM    qiwei_relation t1
LEFT JOIN qiwei_member t2
ON      t1.wx_ext_userid = t2.wx_userid
LEFT JOIN mbr_info t4
ON      t2.member_id = t4.mbr_id
JOIN    qiwei_account t3
ON      t1.dept_userid = t3.user_id
;
