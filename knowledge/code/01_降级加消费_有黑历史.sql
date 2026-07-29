--odps sql 
--********************************************************************--
--创建时间:2025-05-06 16:55:48
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH mbr AS (
    SELECT 
        t1.member_id,t1.level_old mbr_level_name,nvl(t2.is_stu,0) is_stu,leveldown_time
    FROM 
    (
        SELECT member_id,TO_CHAR(leveldown_time,'yyyymmdd') leveldown_time,
        case when level_siebel=1 then '红海'
                when level_siebel=2 then '银海'
                when level_siebel=3 then '金海'
                when level_siebel=4 then '黑海' END level_old
        FROM udi.ods_mbr_level_df
        WHERE ds='${bizdate}' AND 
            TO_CHAR(leveldown_time,'yyyymm')='202501' AND 
            level_siebel in (1,2,3,4) AND level_siebel>level 
    )t1
    LEFT JOIN 
    (
        select mbr_id
        ,GET_JSON_OBJECT(pos_feature,'$.is_stu') is_stu
        from
        alg_prd.ads_alg_user_profile
        WHERE ds='${bizdate}' AND mbr_status_name = '有效'
    )t2 ON t1.member_id=t2.mbr_id
    INNER JOIN (  
        select member_id
        from udi.src_crm_black_record_df 
        where ds='${bizdate}'  
            and TO_CHAR(gmt_create, 'yyyymmdd')>='20240101'
        AND TO_CHAR(gmt_create, 'yyyymmdd')<'20250101'
        GROUP BY member_id
    )t3 ON t1.member_id=t3.member_id 
),
black_record_agg_90 as (
    select member_id,
        sum(not_use) not_use_90
    from (
        select member_id,ds,
            max(if(ds>=TO_CHAR(gmt_create, 'yyyymmdd') and ds < TO_CHAR(expire_time, 'yyyymmdd'),1,0)) not_use
        from udi.src_crm_black_record_df
        where ds>=TO_CHAR(DATE_SUB(TO_DATE('20250101', 'yyyymmdd'), 90), 'yyyymmdd') and 
            ds<'20250101' 
            and type in (1,7)
        group by member_id,ds)t1
    group by member_id
),
black_record_agg_30 as (
    select member_id,
        sum(not_use) not_use_30
    from (
        select member_id,ds,
            max(if(ds>=TO_CHAR(gmt_create, 'yyyymmdd') and ds < TO_CHAR(expire_time, 'yyyymmdd'),1,0)) not_use
        from udi.src_crm_black_record_df
        where ds>=TO_CHAR(DATE_SUB(TO_DATE('20250101', 'yyyymmdd'), 30), 'yyyymmdd') and 
            ds<'20250101' 
            and type in (1,7)
        group by member_id,ds)t1
    group by member_id
),
base AS (
    SELECT 
    a.member_id,a.mbr_level_name,a.is_stu,b.pos_30_cnt,pos_90_cnt,pos_account_money_30_cnt,pos_account_money_90_cnt,
    if(not_use_30 IS NULL,30,30-not_use_30) use_30,
    if(not_use_90 IS NULL,90,90-not_use_90) use_90
    FROM mbr a 
    LEFT JOIN 
    (
        select 
            mbr_id
            ,GET_JSON_OBJECT(pos_feature,'$.pos_30_cnt') pos_30_cnt
            ,GET_JSON_OBJECT(pos_feature,'$.pos_90_cnt') pos_90_cnt
            ,GET_JSON_OBJECT(pos_feature,'$.pos_account_money_30_cnt') pos_account_money_30_cnt
            ,GET_JSON_OBJECT(pos_feature,'$.pos_account_money_90_cnt') pos_account_money_90_cnt
        from
        alg_prd.ads_alg_user_profile
        where ds='20250101'
    )b ON a.member_id=b.mbr_id
    LEFT JOIN 
    black_record_agg_90 c ON a.member_id=c.member_id
    LEFT JOIN 
    black_record_agg_30 d ON a.member_id=d.member_id
)
SELECT mbr_level_name,is_stu,
    sum(pos_30_cnt)/sum(use_30),
    sum(pos_90_cnt)/sum(use_90),
    sum(pos_account_money_30_cnt),
    sum(pos_account_money_90_cnt)
from base
GROUP BY mbr_level_name,is_stu
;

with mbr AS (
    SELECT 
        t1.member_id,t1.level_old mbr_level_name,nvl(t2.is_stu,0) is_stu,leveldown_time
    FROM 
    (
        SELECT member_id,TO_CHAR(leveldown_time,'yyyymmdd') leveldown_time,
        case when level_siebel=1 then '红海'
                when level_siebel=2 then '银海'
                when level_siebel=3 then '金海'
                when level_siebel=4 then '黑海' END level_old
        FROM udi.ods_mbr_level_df
        WHERE ds='${bizdate}' AND 
            TO_CHAR(leveldown_time,'yyyymm')='202502' AND 
            level_siebel in (1,2,3,4) AND level_siebel>level 
    )t1
    LEFT JOIN 
    (
        select mbr_id
        ,GET_JSON_OBJECT(pos_feature,'$.is_stu') is_stu
        from
        alg_prd.ads_alg_user_profile
        WHERE ds='${bizdate}' AND mbr_status_name = '有效'
    )t2 ON t1.member_id=t2.mbr_id
    INNER JOIN (  
        select member_id
        from udi.src_crm_black_record_df 
        where ds='${bizdate}'  
            and TO_CHAR(gmt_create, 'yyyymmdd')>='20240201'
        AND TO_CHAR(gmt_create, 'yyyymmdd')<'20250201'
        GROUP BY member_id
    )t3 ON t1.member_id=t3.member_id 
),
black_record_agg_90 as (
    select member_id,
        sum(not_use) not_use_90
    from (
        select member_id,ds,
            max(if(ds>=TO_CHAR(gmt_create, 'yyyymmdd') and ds < TO_CHAR(expire_time, 'yyyymmdd'),1,0)) not_use
        from udi.src_crm_black_record_df
        where ds>=TO_CHAR(DATE_SUB(TO_DATE('20250201', 'yyyymmdd'), 90), 'yyyymmdd') and 
            ds<'20250201' 
            and type in (1,7)
        group by member_id,ds)t1
    group by member_id
),
black_record_agg_30 as (
    select member_id,
        sum(not_use) not_use_30
    from (
        select member_id,ds,
            max(if(ds>=TO_CHAR(gmt_create, 'yyyymmdd') and ds < TO_CHAR(expire_time, 'yyyymmdd'),1,0)) not_use
        from udi.src_crm_black_record_df
        where ds>=TO_CHAR(DATE_SUB(TO_DATE('20250201', 'yyyymmdd'), 30), 'yyyymmdd') and 
            ds<'20250201' 
            and type in (1,7)
        group by member_id,ds)t1
    group by member_id
),
base AS (
    SELECT 
    a.member_id,a.mbr_level_name,a.is_stu,b.pos_30_cnt,pos_90_cnt,pos_account_money_30_cnt,pos_account_money_90_cnt,
    if(not_use_30 IS NULL,30,30-not_use_30) use_30,
    if(not_use_90 IS NULL,90,90-not_use_90) use_90
    FROM mbr a 
    LEFT JOIN 
    (
        select 
            mbr_id
            ,GET_JSON_OBJECT(pos_feature,'$.pos_30_cnt') pos_30_cnt
            ,GET_JSON_OBJECT(pos_feature,'$.pos_90_cnt') pos_90_cnt
            ,GET_JSON_OBJECT(pos_feature,'$.pos_account_money_30_cnt') pos_account_money_30_cnt
            ,GET_JSON_OBJECT(pos_feature,'$.pos_account_money_90_cnt') pos_account_money_90_cnt
        from
        alg_prd.ads_alg_user_profile
        where ds='20250201'
    )b ON a.member_id=b.mbr_id
    LEFT JOIN 
    black_record_agg_90 c ON a.member_id=c.member_id
    LEFT JOIN 
    black_record_agg_30 d ON a.member_id=d.member_id
)
SELECT mbr_level_name,is_stu,
    sum(pos_30_cnt)/sum(use_30),
    sum(pos_90_cnt)/sum(use_90),
    sum(pos_account_money_30_cnt),
    sum(pos_account_money_90_cnt)
from base
GROUP BY mbr_level_name,is_stu
;

with mbr AS (
    SELECT 
        t1.member_id,t1.level_old mbr_level_name,nvl(t2.is_stu,0) is_stu,leveldown_time
    FROM 
    (
        SELECT member_id,TO_CHAR(leveldown_time,'yyyymmdd') leveldown_time,
        case when level_siebel=1 then '红海'
                when level_siebel=2 then '银海'
                when level_siebel=3 then '金海'
                when level_siebel=4 then '黑海' END level_old
        FROM udi.ods_mbr_level_df
        WHERE ds='${bizdate}' AND 
            TO_CHAR(leveldown_time,'yyyymm')='202503' AND 
            level_siebel in (1,2,3,4) AND level_siebel>level 
    )t1
    LEFT JOIN 
    (
        select mbr_id
        ,GET_JSON_OBJECT(pos_feature,'$.is_stu') is_stu
        from
        alg_prd.ads_alg_user_profile
        WHERE ds='${bizdate}' AND mbr_status_name = '有效'
    )t2 ON t1.member_id=t2.mbr_id
    INNER JOIN (  
        select member_id
        from udi.src_crm_black_record_df 
        where ds='${bizdate}'  
            and TO_CHAR(gmt_create, 'yyyymmdd')>='20240301'
        AND TO_CHAR(gmt_create, 'yyyymmdd')<'20250301'
        GROUP BY member_id
    )t3 ON t1.member_id=t3.member_id 
),
black_record_agg_90 as (
    select member_id,
        sum(not_use) not_use_90
    from (
        select member_id,ds,
            max(if(ds>=TO_CHAR(gmt_create, 'yyyymmdd') and ds < TO_CHAR(expire_time, 'yyyymmdd'),1,0)) not_use
        from udi.src_crm_black_record_df
        where ds>=TO_CHAR(DATE_SUB(TO_DATE('20250301', 'yyyymmdd'), 90), 'yyyymmdd') and 
            ds<'20250301' 
            and type in (1,7)
        group by member_id,ds)t1
    group by member_id
),
black_record_agg_30 as (
    select member_id,
        sum(not_use) not_use_30
    from (
        select member_id,ds,
            max(if(ds>=TO_CHAR(gmt_create, 'yyyymmdd') and ds < TO_CHAR(expire_time, 'yyyymmdd'),1,0)) not_use
        from udi.src_crm_black_record_df
        where ds>=TO_CHAR(DATE_SUB(TO_DATE('20250301', 'yyyymmdd'), 30), 'yyyymmdd') and 
            ds<'20250301' 
            and type in (1,7)
        group by member_id,ds)t1
    group by member_id
),
base AS (
    SELECT 
    a.member_id,a.mbr_level_name,a.is_stu,b.pos_30_cnt,pos_90_cnt,pos_account_money_30_cnt,pos_account_money_90_cnt,
    if(not_use_30 IS NULL,30,30-not_use_30) use_30,
    if(not_use_90 IS NULL,90,90-not_use_90) use_90
    FROM mbr a 
    LEFT JOIN 
    (
        select 
            mbr_id
            ,GET_JSON_OBJECT(pos_feature,'$.pos_30_cnt') pos_30_cnt
            ,GET_JSON_OBJECT(pos_feature,'$.pos_90_cnt') pos_90_cnt
            ,GET_JSON_OBJECT(pos_feature,'$.pos_account_money_30_cnt') pos_account_money_30_cnt
            ,GET_JSON_OBJECT(pos_feature,'$.pos_account_money_90_cnt') pos_account_money_90_cnt
        from
        alg_prd.ads_alg_user_profile
        where ds='20250301'
    )b ON a.member_id=b.mbr_id
    LEFT JOIN 
    black_record_agg_90 c ON a.member_id=c.member_id
    LEFT JOIN 
    black_record_agg_30 d ON a.member_id=d.member_id
)
SELECT mbr_level_name,is_stu,
    sum(pos_30_cnt)/sum(use_30),
    sum(pos_90_cnt)/sum(use_90),
    sum(pos_account_money_30_cnt),
    sum(pos_account_money_90_cnt)
from base
GROUP BY mbr_level_name,is_stu
;

with mbr AS (
    SELECT 
        t1.member_id,t1.level_old mbr_level_name,nvl(t2.is_stu,0) is_stu,leveldown_time
    FROM 
    (
        SELECT member_id,TO_CHAR(leveldown_time,'yyyymmdd') leveldown_time,
        case when level_siebel=1 then '红海'
                when level_siebel=2 then '银海'
                when level_siebel=3 then '金海'
                when level_siebel=4 then '黑海' END level_old
        FROM udi.ods_mbr_level_df
        WHERE ds='${bizdate}' AND 
            TO_CHAR(leveldown_time,'yyyymm')='202504' AND 
            level_siebel in (1,2,3,4) AND level_siebel>level 
    )t1
    LEFT JOIN 
    (
        select mbr_id
        ,GET_JSON_OBJECT(pos_feature,'$.is_stu') is_stu
        from
        alg_prd.ads_alg_user_profile
        WHERE ds='${bizdate}' AND mbr_status_name = '有效'
    )t2 ON t1.member_id=t2.mbr_id
    INNER JOIN (  
        select member_id
        from udi.src_crm_black_record_df 
        where ds='${bizdate}'  
            and TO_CHAR(gmt_create, 'yyyymmdd')>='20240401'
        AND TO_CHAR(gmt_create, 'yyyymmdd')<'20250401'
        GROUP BY member_id
    )t3 ON t1.member_id=t3.member_id 
),
black_record_agg_90 as (
    select member_id,
        sum(not_use) not_use_90
    from (
        select member_id,ds,
            max(if(ds>=TO_CHAR(gmt_create, 'yyyymmdd') and ds < TO_CHAR(expire_time, 'yyyymmdd'),1,0)) not_use
        from udi.src_crm_black_record_df
        where ds>=TO_CHAR(DATE_SUB(TO_DATE('20250401', 'yyyymmdd'), 90), 'yyyymmdd') and 
            ds<'20250401' 
            and type in (1,7)
        group by member_id,ds)t1
    group by member_id
),
black_record_agg_30 as (
    select member_id,
        sum(not_use) not_use_30
    from (
        select member_id,ds,
            max(if(ds>=TO_CHAR(gmt_create, 'yyyymmdd') and ds < TO_CHAR(expire_time, 'yyyymmdd'),1,0)) not_use
        from udi.src_crm_black_record_df
        where ds>=TO_CHAR(DATE_SUB(TO_DATE('20250401', 'yyyymmdd'), 30), 'yyyymmdd') and 
            ds<'20250401' 
            and type in (1,7)
        group by member_id,ds)t1
    group by member_id
),
base AS (
    SELECT 
    a.member_id,a.mbr_level_name,a.is_stu,b.pos_30_cnt,pos_90_cnt,pos_account_money_30_cnt,pos_account_money_90_cnt,
    if(not_use_30 IS NULL,30,30-not_use_30) use_30,
    if(not_use_90 IS NULL,90,90-not_use_90) use_90
    FROM mbr a 
    LEFT JOIN 
    (
        select 
            mbr_id
            ,GET_JSON_OBJECT(pos_feature,'$.pos_30_cnt') pos_30_cnt
            ,GET_JSON_OBJECT(pos_feature,'$.pos_90_cnt') pos_90_cnt
            ,GET_JSON_OBJECT(pos_feature,'$.pos_account_money_30_cnt') pos_account_money_30_cnt
            ,GET_JSON_OBJECT(pos_feature,'$.pos_account_money_90_cnt') pos_account_money_90_cnt
        from
        alg_prd.ads_alg_user_profile
        where ds='20250401'
    )b ON a.member_id=b.mbr_id
    LEFT JOIN 
    black_record_agg_90 c ON a.member_id=c.member_id
    LEFT JOIN 
    black_record_agg_30 d ON a.member_id=d.member_id
)
SELECT mbr_level_name,is_stu,
    sum(pos_30_cnt)/sum(use_30),
    sum(pos_90_cnt)/sum(use_90),
    sum(pos_account_money_30_cnt),
    sum(pos_account_money_90_cnt)
from base
GROUP BY mbr_level_name,is_stu
;

with mbr AS (
    SELECT 
        t1.member_id,t1.level_old mbr_level_name,nvl(t2.is_stu,0) is_stu,leveldown_time
    FROM 
    (
        SELECT member_id,TO_CHAR(leveldown_time,'yyyymmdd') leveldown_time,
        case when level_siebel=1 then '红海'
                when level_siebel=2 then '银海'
                when level_siebel=3 then '金海'
                when level_siebel=4 then '黑海' END level_old
        FROM udi.ods_mbr_level_df
        WHERE ds='${bizdate}' AND 
            TO_CHAR(leveldown_time,'yyyymm')='202505' AND 
            level_siebel in (1,2,3,4) AND level_siebel>level 
    )t1
    LEFT JOIN 
    (
        select mbr_id
        ,GET_JSON_OBJECT(pos_feature,'$.is_stu') is_stu
        from
        alg_prd.ads_alg_user_profile
        WHERE ds='${bizdate}' AND mbr_status_name = '有效'
    )t2 ON t1.member_id=t2.mbr_id
    INNER JOIN (  
        select member_id
        from udi.src_crm_black_record_df 
        where ds='${bizdate}'  
            and TO_CHAR(gmt_create, 'yyyymmdd')>='20240501'
        AND TO_CHAR(gmt_create, 'yyyymmdd')<'20250501'
        GROUP BY member_id
    )t3 ON t1.member_id=t3.member_id 
),
black_record_agg_90 as (
    select member_id,
        sum(not_use) not_use_90
    from (
        select member_id,ds,
            max(if(ds>=TO_CHAR(gmt_create, 'yyyymmdd') and ds < TO_CHAR(expire_time, 'yyyymmdd'),1,0)) not_use
        from udi.src_crm_black_record_df
        where ds>=TO_CHAR(DATE_SUB(TO_DATE('20250501', 'yyyymmdd'), 90), 'yyyymmdd') and 
            ds<'20250501' 
            and type in (1,7)
        group by member_id,ds)t1
    group by member_id
),
black_record_agg_30 as (
    select member_id,
        sum(not_use) not_use_30
    from (
        select member_id,ds,
            max(if(ds>=TO_CHAR(gmt_create, 'yyyymmdd') and ds < TO_CHAR(expire_time, 'yyyymmdd'),1,0)) not_use
        from udi.src_crm_black_record_df
        where ds>=TO_CHAR(DATE_SUB(TO_DATE('20250501', 'yyyymmdd'), 30), 'yyyymmdd') and 
            ds<'20250501' 
            and type in (1,7)
        group by member_id,ds)t1
    group by member_id
),
base AS (
    SELECT 
    a.member_id,a.mbr_level_name,a.is_stu,b.pos_30_cnt,pos_90_cnt,pos_account_money_30_cnt,pos_account_money_90_cnt,
    if(not_use_30 IS NULL,30,30-not_use_30) use_30,
    if(not_use_90 IS NULL,90,90-not_use_90) use_90
    FROM mbr a 
    LEFT JOIN 
    (
        select 
            mbr_id
            ,GET_JSON_OBJECT(pos_feature,'$.pos_30_cnt') pos_30_cnt
            ,GET_JSON_OBJECT(pos_feature,'$.pos_90_cnt') pos_90_cnt
            ,GET_JSON_OBJECT(pos_feature,'$.pos_account_money_30_cnt') pos_account_money_30_cnt
            ,GET_JSON_OBJECT(pos_feature,'$.pos_account_money_90_cnt') pos_account_money_90_cnt
        from
        alg_prd.ads_alg_user_profile
        where ds='20250501'
    )b ON a.member_id=b.mbr_id
    LEFT JOIN 
    black_record_agg_90 c ON a.member_id=c.member_id
    LEFT JOIN 
    black_record_agg_30 d ON a.member_id=d.member_id
)
SELECT mbr_level_name,is_stu,
    sum(pos_30_cnt)/sum(use_30),
    sum(pos_90_cnt)/sum(use_90),
    sum(pos_account_money_30_cnt),
    sum(pos_account_money_90_cnt)
from base
GROUP BY mbr_level_name,is_stu
;
