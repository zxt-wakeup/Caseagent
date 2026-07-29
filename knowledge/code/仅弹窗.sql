--odps sql 
--********************************************************************--
--创建时间:2025-05-06 13:46:49
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
-- 红海=1,银海=2,金海=3,黑海=4,潜在=0

WITH mbr AS (
    SELECT 
        t1.member_id,t1.level_old mbr_level_name,nvl(t2.is_stu,0) is_stu
    FROM 
    (
        SELECT member_id,TO_CHAR(gmt_modified,'yyyymmdd') gmt_modified,
        case when level_siebel=1 then '红海'
                when level_siebel=2 then '银海'
                when level_siebel=3 then '金海'
                when level_siebel=4 then '黑海' END level_old
        FROM udi.ods_mbr_level_df
        WHERE ds='${bizdate}' AND 
            TO_CHAR(leveldown_time,'yyyymm')='202501' AND 
            level_siebel>0 AND level_siebel>level
    )t1
    LEFT JOIN 
    (
        select mbr_id,GET_JSON_OBJECT(pos_feature,'$.is_stu') is_stu
        from
        alg_prd.ads_alg_user_profile
        WHERE ds='${bizdate}' AND mbr_status_name = '有效'
    )t2 ON t1.member_id=t2.mbr_id
)
SELECT 
mbr_level_name,is_stu,
COUNT(DISTINCT b.member_id)
FROM mbr a 
LEFT JOIN (
    select member_id,concat_ws(',',collect_set(cast(type as string))) type_set
    from udi.src_crm_black_record_df 
    where ds='${bizdate}' 
    and TO_CHAR(gmt_create, 'yyyymmdd')>='20240101'
    AND TO_CHAR(gmt_create, 'yyyymmdd')<'20250101'
    GROUP BY member_id
    HAVING type_set='8'
)b ON a.member_id=b.member_id
GROUP BY mbr_level_name,is_stu;


WITH mbr AS (
    SELECT 
        t1.member_id,t1.level_old mbr_level_name,nvl(t2.is_stu,0) is_stu
    FROM 
    (
        SELECT member_id,TO_CHAR(gmt_modified,'yyyymmdd') gmt_modified,
        case when level_siebel=1 then '红海'
                when level_siebel=2 then '银海'
                when level_siebel=3 then '金海'
                when level_siebel=4 then '黑海' END level_old
        FROM udi.ods_mbr_level_df
        WHERE ds='${bizdate}' AND 
            TO_CHAR(leveldown_time,'yyyymm')='202502' AND 
            level_siebel>0 AND level_siebel>level
    )t1
    LEFT JOIN 
    (
        select mbr_id,GET_JSON_OBJECT(pos_feature,'$.is_stu') is_stu
        from
        alg_prd.ads_alg_user_profile
        WHERE ds='${bizdate}' AND mbr_status_name = '有效'
    )t2 ON t1.member_id=t2.mbr_id
)
SELECT 
mbr_level_name,is_stu,
COUNT(DISTINCT b.member_id)
FROM mbr a 
LEFT JOIN (
    select member_id,concat_ws(',',collect_set(cast(type as string))) type_set
    from udi.src_crm_black_record_df 
    where ds='${bizdate}' 
    and TO_CHAR(gmt_create, 'yyyymmdd')>='20240201'
    AND TO_CHAR(gmt_create, 'yyyymmdd')<'20250201'
    GROUP BY member_id
    HAVING type_set='8'
)b ON a.member_id=b.member_id
GROUP BY mbr_level_name,is_stu;


WITH mbr AS (
    SELECT 
        t1.member_id,t1.level_old mbr_level_name,nvl(t2.is_stu,0) is_stu
    FROM 
    (
        SELECT member_id,TO_CHAR(gmt_modified,'yyyymmdd') gmt_modified,
        case when level_siebel=1 then '红海'
                when level_siebel=2 then '银海'
                when level_siebel=3 then '金海'
                when level_siebel=4 then '黑海' END level_old
        FROM udi.ods_mbr_level_df
        WHERE ds='${bizdate}' AND 
            TO_CHAR(leveldown_time,'yyyymm')='202503' AND 
            level_siebel>0 AND level_siebel>level
    )t1
    LEFT JOIN 
    (
        select mbr_id,GET_JSON_OBJECT(pos_feature,'$.is_stu') is_stu
        from
        alg_prd.ads_alg_user_profile
        WHERE ds='${bizdate}' AND mbr_status_name = '有效'
    )t2 ON t1.member_id=t2.mbr_id
)
SELECT 
mbr_level_name,is_stu,
COUNT(DISTINCT b.member_id)
FROM mbr a 
LEFT JOIN (
    select member_id,concat_ws(',',collect_set(cast(type as string))) type_set
    from udi.src_crm_black_record_df 
    where ds='${bizdate}' 
    and TO_CHAR(gmt_create, 'yyyymmdd')>='20240301'
    AND TO_CHAR(gmt_create, 'yyyymmdd')<'20250301'
    GROUP BY member_id
    HAVING type_set='8'
)b ON a.member_id=b.member_id
GROUP BY mbr_level_name,is_stu;


WITH mbr AS (
    SELECT 
        t1.member_id,t1.level_old mbr_level_name,nvl(t2.is_stu,0) is_stu
    FROM 
    (
        SELECT member_id,TO_CHAR(gmt_modified,'yyyymmdd') gmt_modified,
        case when level_siebel=1 then '红海'
                when level_siebel=2 then '银海'
                when level_siebel=3 then '金海'
                when level_siebel=4 then '黑海' END level_old
        FROM udi.ods_mbr_level_df
        WHERE ds='${bizdate}' AND 
            TO_CHAR(leveldown_time,'yyyymm')='202504' AND 
            level_siebel>0 AND level_siebel>level
    )t1
    LEFT JOIN 
    (
        select mbr_id,GET_JSON_OBJECT(pos_feature,'$.is_stu') is_stu
        from
        alg_prd.ads_alg_user_profile
        WHERE ds='${bizdate}' AND mbr_status_name = '有效'
    )t2 ON t1.member_id=t2.mbr_id
)
SELECT 
mbr_level_name,is_stu,
COUNT(DISTINCT b.member_id)
FROM mbr a 
LEFT JOIN (
    select member_id,concat_ws(',',collect_set(cast(type as string))) type_set
    from udi.src_crm_black_record_df 
    where ds='${bizdate}' 
    and TO_CHAR(gmt_create, 'yyyymmdd')>='20240401'
    AND TO_CHAR(gmt_create, 'yyyymmdd')<'20250401'
    GROUP BY member_id
    HAVING type_set='8'
)b ON a.member_id=b.member_id
GROUP BY mbr_level_name,is_stu;


WITH mbr AS (
    SELECT 
        t1.member_id,t1.level_old mbr_level_name,nvl(t2.is_stu,0) is_stu
    FROM 
    (
        SELECT member_id,TO_CHAR(gmt_modified,'yyyymmdd') gmt_modified,
        case when level_siebel=1 then '红海'
                when level_siebel=2 then '银海'
                when level_siebel=3 then '金海'
                when level_siebel=4 then '黑海' END level_old
        FROM udi.ods_mbr_level_df
        WHERE ds='${bizdate}' AND 
            TO_CHAR(leveldown_time,'yyyymm')='202505' AND 
            level_siebel>0 AND level_siebel>level
    )t1
    LEFT JOIN 
    (
        select mbr_id,GET_JSON_OBJECT(pos_feature,'$.is_stu') is_stu
        from
        alg_prd.ads_alg_user_profile
        WHERE ds='${bizdate}' AND mbr_status_name = '有效'
    )t2 ON t1.member_id=t2.mbr_id
)
SELECT 
mbr_level_name,is_stu,
COUNT(DISTINCT b.member_id)
FROM mbr a 
LEFT JOIN (
    select member_id,concat_ws(',',collect_set(cast(type as string))) type_set
    from udi.src_crm_black_record_df 
    where ds='${bizdate}' 
    and TO_CHAR(gmt_create, 'yyyymmdd')>='20240501'
    AND TO_CHAR(gmt_create, 'yyyymmdd')<'20250501'
    GROUP BY member_id
    HAVING type_set='8'
)b ON a.member_id=b.member_id
GROUP BY mbr_level_name,is_stu;