--@exclude_input=edw_prd.dwt_mbr_rfm_tag_feature_info_v1_df
--@exclude_input=alg_prd.ads_alg_anticheat_mbr_unblock_df
--odps sql 
--********************************************************************--
--创建时间:2025-03-25 16:30:11
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH base as (
    SELECT 
    *,
    case when age BETWEEN  0 AND 17 THEN 1
        when age BETWEEN  18 AND 39 THEN 2
        when age BETWEEN  40 AND 64 THEN 4
        when age>64 THEN 4
    ELSE 0 END age_stage
    FROM (
        SELECT
        mbr_id,mbr_level_name,reg_time
        ,ENCRYPT_DECRYPT(mbr_mobile,'decrypt') AS mbr_mobile  
        ,mbr_status_name,mbr_discnt_name,DATEDIFF(TO_DATE('${bizdate}', 'yyyymmdd'), birthday_solar, 'yyyy') age,mbr_sex_name
        ,personal_needs,mbr_level_code,mbr_sex_code,nick_name
        ,ROW_NUMBER() OVER(PARTITION BY mbr_mobile ORDER BY reg_time desc) AS reg_rn 
        FROM cmdm.dim_mbr_basic  a 
        WHERE ds='${bizdate}'  
    )t 
    -- where reg_rn=1  
),
--- 近60天修改手机号
mobile_change as 
(
    SELECT
    member_id
    ,sum(if(replace(substr(gmt_create,1,10),'-','')>TO_CHAR(DATEADD(TO_DATE('${bizdate}',"yyyymmdd"),-90,'dd'),"yyyymmdd"),1,0)) change_mobile_cnt_90
    ,sum(if(replace(substr(gmt_create,1,10),'-','')>TO_CHAR(DATEADD(TO_DATE('${bizdate}',"yyyymmdd"),-60,'dd'),"yyyymmdd"),1,0)) change_mobile_cnt_60
    ,sum(if(replace(substr(gmt_create,1,10),'-','')>TO_CHAR(DATEADD(TO_DATE('${bizdate}',"yyyymmdd"),-30,'dd'),"yyyymmdd"),1,0)) change_mobile_cnt_30
    ,count(1) change_mobile_cnt
    FROM udi.ods_mbr_member_opt_log_df
    WHERE ds = '${bizdate}'
    and subject='PHONE' 
    and status=0
    GROUP BY member_id 
),
pos_feature as (
    SELECT 
        mbr_id
        ,count(DISTINCT if(ds>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 1), 'yyyymmdd'),pos_id,null)) as pos_1_cnt
        ,count(DISTINCT if(ds>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 7), 'yyyymmdd'),pos_id,null)) as pos_7_cnt
        ,count(DISTINCT if(ds>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 15), 'yyyymmdd'),pos_id,null)) as pos_15_cnt
        ,count(DISTINCT if(ds>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 30), 'yyyymmdd'),pos_id,null)) as pos_30_cnt
        ,count(DISTINCT if(ds>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 60), 'yyyymmdd'),pos_id,null)) as pos_60_cnt
        ,count(DISTINCT if(ds>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 90), 'yyyymmdd'),pos_id,null)) as pos_90_cnt
        ,count(DISTINCT if(ds>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 180), 'yyyymmdd'),pos_id,null)) as pos_180_cnt
        ,count(DISTINCT pos_id) as pos_365_cnt
        ,SUM(if(ds>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 1), 'yyyymmdd'),account_money,null)) as pos_account_money_1_cnt
        ,SUM(if(ds>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 7), 'yyyymmdd'),account_money,null)) as pos_account_money_7_cnt
        ,SUM(if(ds>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 15), 'yyyymmdd'),account_money,null)) as pos_account_money_15_cnt
        ,SUM(if(ds>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 30), 'yyyymmdd'),account_money,null)) as pos_account_money_30_cnt
        ,SUM(if(ds>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 60), 'yyyymmdd'),account_money,null)) as pos_account_money_60_cnt
        ,SUM(if(ds>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 90), 'yyyymmdd'),account_money,null)) as pos_account_money_90_cnt
        ,SUM(if(ds>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 180), 'yyyymmdd'),account_money,null)) as pos_account_money_180_cnt
        ,SUM(account_money) as pos_account_money_365_cnt
        ,count(DISTINCT if(ds>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 1), 'yyyymmdd'),a.store_code,null)) as pos_store_1_cnt
        ,count(DISTINCT if(ds>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 7), 'yyyymmdd'),a.store_code,null)) as pos_store_7_cnt
        ,count(DISTINCT if(ds>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 15), 'yyyymmdd'),a.store_code,null)) as pos_store_15_cnt
        ,count(DISTINCT if(ds>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 30), 'yyyymmdd'),a.store_code,null)) as pos_store_30_cnt
        ,count(DISTINCT if(ds>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 60), 'yyyymmdd'),a.store_code,null)) as pos_store_60_cnt
        ,count(DISTINCT if(ds>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 90), 'yyyymmdd'),a.store_code,null)) as pos_store_90_cnt
        ,count(DISTINCT if(ds>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 180), 'yyyymmdd'),a.store_code,null)) as pos_store_180_cnt
        ,count(DISTINCT a.store_code) as pos_store_365_cnt
        ,count(DISTINCT if(ds>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 1), 'yyyymmdd'),city_name,null)) as pos_city_1_cnt
        ,count(DISTINCT if(ds>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 7), 'yyyymmdd'),city_name,null)) as pos_city_7_cnt
        ,count(DISTINCT if(ds>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 15), 'yyyymmdd'),city_name,null)) as pos_city_15_cnt
        ,count(DISTINCT if(ds>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 30), 'yyyymmdd'),city_name,null)) as pos_city_30_cnt
        ,count(DISTINCT if(ds>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 60), 'yyyymmdd'),city_name,null)) as pos_city_60_cnt
        ,count(DISTINCT if(ds>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 90), 'yyyymmdd'),city_name,null)) as pos_city_90_cnt
        ,count(DISTINCT if(ds>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 180), 'yyyymmdd'),city_name,null)) as pos_city_180_cnt
        ,count(DISTINCT city_name) as pos_city_365_cnt

        ,count(DISTINCT if(sales_mode=1 and busi_table_cou>0 and ds>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 1), 'yyyymmdd'),pos_id,null)) as pos_1_cnt_table
        ,count(DISTINCT if(sales_mode=1 and busi_table_cou>0 and ds>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 7), 'yyyymmdd'),pos_id,null)) as pos_7_cnt_table
        ,count(DISTINCT if(sales_mode=1 and busi_table_cou>0 and ds>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 15), 'yyyymmdd'),pos_id,null)) as pos_15_cnt_table
        ,count(DISTINCT if(sales_mode=1 and busi_table_cou>0 and ds>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 30), 'yyyymmdd'),pos_id,null)) as pos_30_cnt_table
        ,count(DISTINCT if(sales_mode=1 and busi_table_cou>0 and ds>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 60), 'yyyymmdd'),pos_id,null)) as pos_60_cnt_table
        ,count(DISTINCT if(sales_mode=1 and busi_table_cou>0 and ds>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 90), 'yyyymmdd'),pos_id,null)) as pos_90_cnt_table
        ,count(DISTINCT if(sales_mode=1 and busi_table_cou>0 and ds>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 180), 'yyyymmdd'),pos_id,null)) as pos_180_cnt_table
        ,count(DISTINCT if(sales_mode=1 and busi_table_cou>0 ,pos_id,null)) as pos_365_cnt_table
        ,SUM(if(sales_mode=1 and busi_table_cou>0 and ds>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 1), 'yyyymmdd'),account_money,null)) as pos_account_money_1_cnt_table
        ,SUM(if(sales_mode=1 and busi_table_cou>0 and ds>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 7), 'yyyymmdd'),account_money,null)) as pos_account_money_7_cnt_table
        ,SUM(if(sales_mode=1 and busi_table_cou>0 and ds>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 15), 'yyyymmdd'),account_money,null)) as pos_account_money_15_cnt_table
        ,SUM(if(sales_mode=1 and busi_table_cou>0 and ds>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 30), 'yyyymmdd'),account_money,null)) as pos_account_money_30_cnt_table
        ,SUM(if(sales_mode=1 and busi_table_cou>0 and ds>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 60), 'yyyymmdd'),account_money,null)) as pos_account_money_60_cnt_table
        ,SUM(if(sales_mode=1 and busi_table_cou>0 and ds>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 90), 'yyyymmdd'),account_money,null)) as pos_account_money_90_cnt_table
        ,SUM(if(sales_mode=1 and busi_table_cou>0 and ds>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 180), 'yyyymmdd'),account_money,null)) as pos_account_money_180_cnt_table
        ,SUM(if(sales_mode=1 and busi_table_cou>0 ,account_money,0)) as pos_account_money_365_cnt_table
        ,count(DISTINCT if(sales_mode=1 and busi_table_cou>0 and ds>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 1), 'yyyymmdd'),a.store_code,null)) as pos_store_1_cnt_table
        ,count(DISTINCT if(sales_mode=1 and busi_table_cou>0 and ds>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 7), 'yyyymmdd'),a.store_code,null)) as pos_store_7_cnt_table
        ,count(DISTINCT if(sales_mode=1 and busi_table_cou>0 and ds>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 15), 'yyyymmdd'),a.store_code,null)) as pos_store_15_cnt_table
        ,count(DISTINCT if(sales_mode=1 and busi_table_cou>0 and ds>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 30), 'yyyymmdd'),a.store_code,null)) as pos_store_30_cnt_table
        ,count(DISTINCT if(sales_mode=1 and busi_table_cou>0 and ds>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 60), 'yyyymmdd'),a.store_code,null)) as pos_store_60_cnt_table
        ,count(DISTINCT if(sales_mode=1 and busi_table_cou>0 and ds>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 90), 'yyyymmdd'),a.store_code,null)) as pos_store_90_cnt_table
        ,count(DISTINCT if(sales_mode=1 and busi_table_cou>0 and ds>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 180), 'yyyymmdd'),a.store_code,null)) as pos_store_180_cnt_table
        ,count(DISTINCT if(sales_mode=1 and busi_table_cou>0 ,a.store_code,null)) as pos_store_365_cnt_table
        ,count(DISTINCT if(sales_mode=1 and busi_table_cou>0 and ds>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 1), 'yyyymmdd'),city_name,null)) as pos_city_1_cnt_table
        ,count(DISTINCT if(sales_mode=1 and busi_table_cou>0 and ds>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 7), 'yyyymmdd'),city_name,null)) as pos_city_7_cnt_table
        ,count(DISTINCT if(sales_mode=1 and busi_table_cou>0 and ds>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 15), 'yyyymmdd'),city_name,null)) as pos_city_15_cnt_table
        ,count(DISTINCT if(sales_mode=1 and busi_table_cou>0 and ds>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 30), 'yyyymmdd'),city_name,null)) as pos_city_30_cnt_table
        ,count(DISTINCT if(sales_mode=1 and busi_table_cou>0 and ds>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 60), 'yyyymmdd'),city_name,null)) as pos_city_60_cnt_table
        ,count(DISTINCT if(sales_mode=1 and busi_table_cou>0 and ds>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 90), 'yyyymmdd'),city_name,null)) as pos_city_90_cnt_table
        ,count(DISTINCT if(sales_mode=1 and busi_table_cou>0 and ds>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 180), 'yyyymmdd'),city_name,null)) as pos_city_180_cnt_table
        ,count(DISTINCT if(sales_mode=1 and busi_table_cou>0 ,city_name,null)) as pos_city_365_cnt_table

        ,max(CASE WHEN a.is_empl_dining = '1'
            AND a.is_ustu_discount != '1'
            AND a.discount_rate <= 50 THEN 0
        WHEN a.is_empl_dining = '1'
            AND a.is_ustu_discount != '1'
            AND a.discount_rate <= 80
            AND a.discount_rate > 50 THEN 0
        WHEN a.is_ustu_discount = '1'
            AND a.discount_rate <= 69 THEN 1
        WHEN a.is_ustu_discount = '1'
            AND a.discount_rate <= 88
            AND a.discount_rate > 69 THEN 1
        ELSE 0 END) AS is_stu
        ,AVG(person_cou) person_cou_avg
    FROM edw_prd.dwd_trd_pos_bill_di a
    JOIN (
        SELECT store_code,city_name
        FROM cmdm.dim_pub_store_basic
        WHERE ds=${bizdate}
    ) b on a.store_code = b.store_code
    WHERE ds<='${bizdate}'
    and ds>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 365), 'yyyymmdd')
    GROUP BY mbr_id
),
black_1 as (
    select 
        member_id
        ,type
        ,type_name
        ,rule_code
        ,case when ('${bizdate}'>=gmt_create_dt and '${bizdate}'<expire_time_dt) and type=1 then '被封禁'
            when ('${bizdate}'>=gmt_create_dt and '${bizdate}'<expire_time_dt) and type=7 then '被冻结'
            ELSE '正常' END black_status
        ,if('${bizdate}'>=gmt_create_dt 
            and '${bizdate}'<expire_time_dt,1,0) is_black
        ,if('${bizdate}'>=gmt_create_dt 
            and '${bizdate}'<expire_time_dt,
            DATEDIFF(TO_DATE(expire_time_dt, 'yyyymmdd'), TO_DATE(gmt_create_dt, 'yyyymmdd')),0 ) black_time
        ,gmt_create_dt gmt_create
        ,expire_time_dt expire_time
    from 
        (select *, 
            ROW_NUMBER() OVER(PARTITION BY member_id ORDER BY expire_time desc) AS rn 
         from 
            alg_prd.dwd_alg_anticheat_crm_black_record_df
            where ds='${bizdate}' and valid=1
         ) t1
    where rn=1
),
black_2 as (
    select 
    member_id
    ,concat_ws(',',collect_set(cast(type as string))) type_set
    ,concat_ws(',',collect_set(cast(rule_code as string))) code_set
    ,count(1) black_cnt_total
    ,sum(if(type=1,1,0)) black_cnt_bn
    ,sum(if(type=7,1,0)) black_cnt_fr
    ,sum(if(type=8,1,0)) black_cnt_ht
    ,sum(if(gmt_create_dt>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 30) ,'yyyymmdd') and type=1 ,1,0)) as black_cnt_bn_30
    ,sum(if(gmt_create_dt>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 30) ,'yyyymmdd') and type=8,1,0)) as black_cnt_ht_30
    ,sum(if(gmt_create_dt>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 30) ,'yyyymmdd') and type=7,1,0)) as black_cnt_fr_30
    ,sum(if(gmt_create_dt>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 60) ,'yyyymmdd') and type=1 ,1,0)) as black_cnt_bn_60
    ,sum(if(gmt_create_dt>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 60) ,'yyyymmdd') and type=8,1,0)) as black_cnt_ht_60
    ,sum(if(gmt_create_dt>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 60) ,'yyyymmdd') and type=7,1,0)) as black_cnt_fr_60
    ,sum(if(gmt_create_dt>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 90) ,'yyyymmdd') and type=1 ,1,0)) as black_cnt_bn_90
    ,sum(if(gmt_create_dt>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 90) ,'yyyymmdd') and type=8,1,0)) as black_cnt_ht_90
    ,sum(if(gmt_create_dt>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 90) ,'yyyymmdd') and type=7,1,0)) as black_cnt_fr_90
    ,sum(if(gmt_create_dt>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 180) ,'yyyymmdd') and type=1 ,1,0)) as black_cnt_bn_180
    ,sum(if(gmt_create_dt>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 180) ,'yyyymmdd') and type=8,1,0)) as black_cnt_ht_180
    ,sum(if(gmt_create_dt>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 180) ,'yyyymmdd') and type=7,1,0)) as black_cnt_fr_180

    ,sum(if(gmt_create_dt>'20250101'  and type=1 ,1,0)) as black_cnt_bn_2025
    ,sum(if(gmt_create_dt>'20250101'  and type=8,1,0)) as black_cnt_ht_2025
    ,sum(if(gmt_create_dt>'20250101'  and type=7,1,0)) as black_cnt_fr_2025
    from 
    alg_prd.dwd_alg_anticheat_crm_black_record_df
    where ds='${bizdate}' and valid=1
    GROUP BY member_id
),
mbr_leveldown as (
    SELECT member_id,max(TO_CHAR(leveldown_time,'yyyymmdd')) leveldown_time,
    max(case when level_siebel=1 then '红海'
            when level_siebel=2 then '银海'
            when level_siebel=3 then '金海'
            when level_siebel=4 then '黑海' END) level_old
    FROM udi.ods_mbr_level_df
    WHERE ds='${bizdate}' AND 
        TO_CHAR(leveldown_time,'yyyymmdd')='${bizdate}' AND 
        level_siebel>0 AND level_siebel>level
    GROUP BY member_id
),
mbr_belong as (
    select belong_store_code,belong_store_name,mbr_id,belong_province_name,
        belong_city_name,last_bill_time,bill_cou,area_city_id,pro_id,area_level
    FROM edw_prd.dws_mbr_belong_df a --会员归属门店
    JOIN (
        SELECT store_code,area_city_id,pro_id,area_level
        FROM cmdm.dim_pub_store_basic
        WHERE ds=${bizdate}
    ) b on a.belong_store_code = b.store_code
    WHERE ds ='${bizdate}'
),
member_opt as ( --注销
    SELECT  member_id,operater_id,comments,TO_CHAR(gmt_create,'yyyymmdd') logoff_gmt_create
    FROM    udi.ods_mbr_member_opt_log_df
    WHERE   ds = '${bizdate}'
    AND     subject = 'STATUS'
    AND     value_after in (1,2)
    AND     status = 0
),
mbr_mobile_current_id AS 
(
    SELECT
    ENCRYPT_DECRYPT(mbr_mobile,'decrypt') AS mbr_mobile  
    ,CONCAT_WS(',',COLLECT_SET(mbr_id)) mbr_id_list
    FROM cmdm.dim_mbr_basic  a 
    WHERE ds='${bizdate}'  AND mbr_status_name='有效'
    GROUP BY ENCRYPT_DECRYPT(mbr_mobile,'decrypt')
)
,black_history as 
(
 SELECT
   mbr_id,
  split(feature,'\\\|')[1]  fr_count,
  split(feature,'\\\|')[2]  ht_count,
  split(feature,'\\\|')[5] today_ht_count,
  split(feature,'\\\|')[4] is_black_device
 
 FROM alg_prd.dwd_anticheat_feature_black_di
 WHERE ds = "${bizdate}"
 AND type = 'black_history' 
)
,device as (
    SELECT 
        mbr_id
        ,count(DISTINCT if(ds>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 30), 'yyyymmdd'),track_signup_original_id,null)) as dev_cnt_30
        ,count(DISTINCT if(ds>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 60), 'yyyymmdd'),track_signup_original_id,null)) as dev_cnt_60
        ,count(DISTINCT if(ds>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 90), 'yyyymmdd'),track_signup_original_id,null)) as dev_cnt_90
    FROM 
        alg_prd.ads_mbr_login_device_ip_di 
    WHERE ds>TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 90), 'yyyymmdd')
    GROUP BY mbr_id
)

,mbr_belong_bill as (
    select mbr_id,store_last_365_day_bill_count,belong_store_code,ds,last_365_day_bill_count
    from uds.ads_mbr_belong_store_bill_analysis_df a 
    where a.ds='${bizdate}'
    GROUP BY mbr_id,store_last_365_day_bill_count,belong_store_code,ds,last_365_day_bill_count
)
,rfm_tag as (
    SELECT 
        *
    FROM 
    edw_prd.dwt_mbr_rfm_tag_feature_info_v1_df
    WHERE ds='${bizdate}'
)


INSERT OVERWRITE TABLE alg_prd.ads_alg_user_profile PARTITION (ds='${bizdate}')
SELECT 
    t1.mbr_id
    ,mbr_level_name
    ,TO_CHAR(t1.reg_time, 'yyyymmdd')
    ,t1.mbr_mobile
    ,mbr_status_name
    ,mbr_discnt_name
    ,TO_JSON(named_struct(
        'pos_1_cnt', nvl(t2.pos_1_cnt,0),
        'pos_7_cnt', nvl(t2.pos_7_cnt,0),
        'pos_15_cnt', nvl(t2.pos_15_cnt,0),
        'pos_30_cnt', nvl(t2.pos_30_cnt,0),
        'pos_60_cnt', nvl(t2.pos_60_cnt,0),
        'pos_90_cnt', nvl(t2.pos_90_cnt,0),
        'pos_180_cnt', nvl(t2.pos_180_cnt,0),
        'pos_365_cnt', nvl(t2.pos_365_cnt,0),
        'pos_account_money_1_cnt', nvl(t2.pos_account_money_1_cnt,0) ,
        'pos_account_money_7_cnt', nvl(t2.pos_account_money_7_cnt,0),
        'pos_account_money_15_cnt', nvl(t2.pos_account_money_15_cnt,0),
        'pos_account_money_30_cnt', nvl(t2.pos_account_money_30_cnt,0) ,
        'pos_account_money_60_cnt', nvl(t2.pos_account_money_60_cnt,0),
        'pos_account_money_90_cnt', nvl(t2.pos_account_money_90_cnt,0) ,
        'pos_account_money_180_cnt', nvl(t2.pos_account_money_180_cnt,0) ,
        'pos_account_money_365_cnt', nvl(t2.pos_account_money_365_cnt,0),
        'pos_store_1_cnt', nvl(t2.pos_store_1_cnt,0),
        'pos_store_7_cnt', nvl(t2.pos_store_7_cnt,0),
        'pos_store_15_cnt', nvl(t2.pos_store_15_cnt,0),
        'pos_store_30_cnt', nvl(t2.pos_store_30_cnt,0),
        'pos_store_60_cnt', nvl(t2.pos_store_60_cnt,0),
        'pos_store_90_cnt', nvl(t2.pos_store_90_cnt,0),
        'pos_store_180_cnt', nvl(t2.pos_store_180_cnt,0),
        'pos_store_365_cnt', nvl(t2.pos_store_365_cnt,0),
        'pos_city_1_cnt', nvl(t2.pos_city_1_cnt,0),
        'pos_city_7_cnt', nvl(t2.pos_city_7_cnt,0),
        'pos_city_15_cnt', nvl(t2.pos_city_15_cnt,0),
        'pos_city_30_cnt', nvl(t2.pos_city_30_cnt,0),
        'pos_city_60_cnt', nvl(t2.pos_city_60_cnt,0),
        'pos_city_90_cnt', nvl(t2.pos_city_90_cnt,0),
        'pos_city_180_cnt', nvl(t2.pos_city_180_cnt,0),
        'pos_city_365_cnt', nvl(t2.pos_city_365_cnt,0),

        'pos_1_cnt_table', nvl(t2.pos_1_cnt_table,0),
        'pos_7_cnt_table', nvl(t2.pos_7_cnt_table,0),
        'pos_15_cnt_table', nvl(t2.pos_15_cnt_table,0),
        'pos_30_cnt_table', nvl(t2.pos_30_cnt_table,0),
        'pos_60_cnt_table', nvl(t2.pos_60_cnt_table,0),
        'pos_90_cnt_table', nvl(t2.pos_90_cnt_table,0),
        'pos_180_cnt_table', nvl(t2.pos_180_cnt_table,0),
        'pos_365_cnt_table', nvl(t2.pos_365_cnt_table,0),
        'pos_account_money_1_cnt_table', nvl(t2.pos_account_money_1_cnt_table,0) ,
        'pos_account_money_7_cnt_table', nvl(t2.pos_account_money_7_cnt_table,0),
        'pos_account_money_15_cnt_table', nvl(t2.pos_account_money_15_cnt_table,0),
        'pos_account_money_30_cnt_table', nvl(t2.pos_account_money_30_cnt_table,0) ,
        'pos_account_money_60_cnt_table', nvl(t2.pos_account_money_60_cnt_table,0),
        'pos_account_money_90_cnt_table', nvl(t2.pos_account_money_90_cnt_table,0) ,
        'pos_account_money_180_cnt_table', nvl(t2.pos_account_money_180_cnt_table,0) ,
        'pos_account_money_365_cnt_table', nvl(t2.pos_account_money_365_cnt_table,0),
        'pos_store_1_cnt_table', nvl(t2.pos_store_1_cnt_table,0),
        'pos_store_7_cnt_table', nvl(t2.pos_store_7_cnt_table,0),
        'pos_store_15_cnt_table', nvl(t2.pos_store_15_cnt_table,0),
        'pos_store_30_cnt_table', nvl(t2.pos_store_30_cnt_table,0),
        'pos_store_60_cnt_table', nvl(t2.pos_store_60_cnt_table,0),
        'pos_store_90_cnt_table', nvl(t2.pos_store_90_cnt_table,0),
        'pos_store_180_cnt_table', nvl(t2.pos_store_180_cnt_table,0),
        'pos_store_365_cnt_table', nvl(t2.pos_store_365_cnt_table,0),
        'pos_city_1_cnt_table', nvl(t2.pos_city_1_cnt_table,0),
        'pos_city_7_cnt_table', nvl(t2.pos_city_7_cnt_table,0),
        'pos_city_15_cnt_table', nvl(t2.pos_city_15_cnt_table,0),
        'pos_city_30_cnt_table', nvl(t2.pos_city_30_cnt_table,0),
        'pos_city_60_cnt_table', nvl(t2.pos_city_60_cnt_table,0),
        'pos_city_90_cnt_table', nvl(t2.pos_city_90_cnt_table,0),
        'pos_city_180_cnt_table', nvl(t2.pos_city_180_cnt_table,0),
        'pos_city_365_cnt_table', nvl(t2.pos_city_365_cnt_table,0),
        'is_stu', nvl(t2.is_stu,0),
        'person_cou_avg', nvl(t2.person_cou_avg,0)

    )) as pos_feature 
    ,TO_JSON(named_struct(
        'black_type', t4.type,
        'black_type_name',t4.type_name,
        'black_code', t4.rule_code,
        'is_black', t4.is_black,
        'black_time', t4.black_time, --冻结封禁时间
        'black_gmt_create', t4.gmt_create,
        'black_expire_time', t4.expire_time,
        'black_type_set', t5.type_set,
        'black_code_set', t5.code_set,
        'black_cnt_total', t5.black_cnt_total,
        'black_cnt_bn', t5.black_cnt_bn,
        'black_cnt_fr', t5.black_cnt_fr,
        'black_cnt_ht', t5.black_cnt_ht,
        'black_cnt_bn_30', t5.black_cnt_bn_30,
        'black_cnt_ht_30', t5.black_cnt_ht_30,
        'black_cnt_fr_30', t5.black_cnt_fr_30,
        'black_cnt_bn_60', t5.black_cnt_bn_60,
        'black_cnt_ht_60', t5.black_cnt_ht_60,
        'black_cnt_fr_60', t5.black_cnt_fr_60,
        'black_cnt_bn_90', t5.black_cnt_bn_90,
        'black_cnt_ht_90', t5.black_cnt_ht_90,
        'black_cnt_fr_90', t5.black_cnt_fr_90,
        'black_cnt_bn_180', t5.black_cnt_bn_180,
        'black_cnt_ht_180', t5.black_cnt_ht_180,
        'black_cnt_fr_180', t5.black_cnt_fr_180,
        'is_black_device', if(t9.is_black_device is not null, '是', '否'),

        'black_cnt_bn_2025', t5.black_cnt_bn_2025,
        'black_cnt_ht_2025', t5.black_cnt_ht_2025,
        'black_cnt_fr_2025', t5.black_cnt_fr_2025,
        'black_status', t4.black_status,
        'black_history', if(t4.is_black>0 or t5.black_cnt_bn_30>0 or t5.black_cnt_fr_30>0 or t5.black_cnt_ht_30>3,1,0)


    )) AS black_feature
    ,TO_JSON(named_struct(
        'logoff_operater_id', t8.operater_id,
        'logoff_comments', t8.comments,
        'logoff_gmt_create', t8.logoff_gmt_create
    )) other_feature,
    TO_JSON(named_struct(
        'mbr_level_code', t1.mbr_level_code,
        'age_stage', t1.age_stage,
        'age', t1.age,
        'nick_name',nick_name,
        'mbr_sex_name', t1.mbr_sex_name,
        'mbr_sex_code', t1.mbr_sex_code,
        'personal_needs', t1.personal_needs,
        'store_bill_ratio', ROUND(t11.store_last_365_day_bill_count/t11.last_365_day_bill_count,4),
        'if_leveldown', if(t6.leveldown_time is not null, '是', '否'),
        'leveldown_time', t6.leveldown_time,
        'level_old', t6.level_old,
        'belong_store_code', t7.belong_store_code,
        'belong_store_name', t7.belong_store_name,
        'belong_city_name', t7.belong_city_name,
        'belong_province_name', t7.belong_province_name,
        'area_city_id' , t7.area_city_id,
        'pro_id' , t7.pro_id,
        'area_level' , t7.area_level,
        'belong_last_bill_time', t7.last_bill_time,
        'mobile_current_mbr_id_list', t10.mbr_id_list,
        'change_mobile_cnt', t3.change_mobile_cnt,
        'change_mobile_cnt_30', t3.change_mobile_cnt_30,
        'change_mobile_cnt_60', t3.change_mobile_cnt_60,
        'dev_cnt_30', t12.dev_cnt_30,
        'dev_cnt_60', t12.dev_cnt_60,
        'dev_cnt_90', t12.dev_cnt_90,
        'store_last_30_day_bill_count', t13.store_last_30_day_bill_count,
        'store_last_60_day_bill_count', t13.store_last_60_day_bill_count,
        'store_last_90_day_bill_count', t13.store_last_90_day_bill_count,
        'store_last_180_day_bill_count', t13.store_last_180_day_bill_count,
        'store_last_365_day_bill_count', t11.store_last_365_day_bill_count,
        'store_last_30_day_bill_money', t13.store_last_30_day_bill_money,
        'store_last_60_day_bill_money', t13.store_last_60_day_bill_money,
        'store_last_90_day_bill_money', t13.store_last_90_day_bill_money,
        'store_last_180_day_bill_money', t13.store_last_180_day_bill_money,
        'store_last_365_day_bill_money', t13.store_last_365_day_bill_money,
        'last_365_day_bill_count', t11.last_365_day_bill_count,
        'overall_sleeping_days', t13.overall_sleeping_days, --全门店沉睡天数
        'last_365_day_children_bill_count' ,t13.last_365_day_children_bill_count, --过去365天亲子消费次数
        'last_365_day_team_building_bill_count' ,t13.last_365_day_team_building_bill_count, --过去365天团建消费次数
        'last_365_bill_avg_interval_days' ,t13.last_365_bill_avg_interval_days, --一年内海底捞消费间隔
        'avg_table_income' ,t13.avg_table_income --门店桌均实收金额标准
    )) mbr_feature
FROM 
base t1
LEFT JOIN 
pos_feature t2 ON t1.mbr_id = t2.mbr_id
LEFT JOIN 
mobile_change t3 ON t1.mbr_id = t3.member_id
LEFT JOIN black_1 t4 ON t1.mbr_id = t4.member_id
LEFT JOIN black_2 t5 ON t1.mbr_id = t5.member_id
LEFT JOIN mbr_leveldown t6 ON t1.mbr_id = t6.member_id
LEFT JOIN mbr_belong t7 ON t1.mbr_id = t7.mbr_id
LEFT JOIN member_opt t8 ON t1.mbr_id = t8.member_id
LEFT JOIN black_history t9 ON t1.mbr_id = t9.mbr_id
LEFT JOIN mbr_mobile_current_id t10 ON t1.mbr_mobile=t10.mbr_mobile AND t1.mbr_status_name!='有效'
LEFT JOIN mbr_belong_bill t11 ON t1.mbr_id=t11.mbr_id
LEFT JOIN device t12 ON t1.mbr_id=t12.mbr_id
LEFT JOIN rfm_tag t13 ON t1.mbr_id=t13.mbr_id
;

-- DROP TABLE alg_prd_dev.ads_alg_user_profile;
-- CREATE TABLE IF NOT EXISTS alg_prd_dev.ads_alg_user_profile (
--     mbr_id STRING,
--     mbr_level_name STRING,
--     reg_time STRING,
--     mbr_mobile STRING,
--     mbr_status_name STRING,
--     mbr_discnt_name STRING,
--     pos_feature STRING,
--     black_feature STRING,
--     other_feature STRING
-- )
-- COMMENT '会员特征表'
-- PARTITIONED BY (ds STRING)
-- TBLPROPERTIES ('comment'='user');
