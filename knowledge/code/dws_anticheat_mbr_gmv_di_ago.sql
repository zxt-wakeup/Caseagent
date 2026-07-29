--@exclude_input=udi.src_crm_black_record_df
--odps sql 
--********************************************************************--
--创建时间:2025-03-18 10:08:54
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

-- 冻结封禁前90天
WITH black_record_ago as
(
    SELECT 
    *
    FROM 
    (
        SELECT 
            member_id mbr_id,
            type,
            CASE when type=1 then '封禁'
                when type=7 then '冻结'
            else 'other' end type_name,
            mbr_level_code,
            case when mbr_level_code=3 then '金海'
                when mbr_level_code=4 then '黑海'
            else 'other' end mbr_level_name,
            gmt_create_dt,
            expire_time_dt,
            ROW_NUMBER() OVER(PARTITION BY member_id,type ORDER BY gmt_create) AS rn 
        FROM alg_prd.ads_alg_anticheat_crm_black_record_df t1
        INNER JOIN 
        (select * from cmdm.dim_mbr_basic where ds='${bizdate}' and mbr_level_code in (3,4)) t2 
        ON t1.member_id=t2.mbr_id
        where t1.ds='${bizdate}' and gmt_create_dt='${bizdate}' 
        and type in (1,7) 
    )t
    WHERE rn=1
),
t_pos as (
    SELECT 
    TO_CHAR(create_time, 'yyyymmdd') create_time_dt
    ,mbr_id,pos_id,account_money,
    CASE WHEN t_pos.is_empl_dining = '1'
        AND t_pos.is_ustu_discount != '1'
        AND t_pos.discount_rate <= 50 THEN 0
    WHEN t_pos.is_empl_dining = '1'
        AND t_pos.is_ustu_discount != '1'
        AND t_pos.discount_rate <= 80
        AND t_pos.discount_rate > 50 THEN 0
    WHEN t_pos.is_ustu_discount = '1'
        AND t_pos.discount_rate <= 69 THEN 1
    WHEN t_pos.is_ustu_discount = '1'
        AND t_pos.discount_rate <= 88
        AND t_pos.discount_rate > 69 THEN 1
    ELSE 0 END AS is_stu
    FROM edw_prd.dwd_trd_pos_bill_di t_pos
    WHERE ds>=TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 90), 'yyyymmdd')
      and ds<='${bizdate}'
),
detail as (
    SELECT 
    t1.mbr_id,
    t1.type,
    t1.type_name,
    t1.mbr_level_code,
    t1.mbr_level_name,
    t1.gmt_create_dt,
    t1.expire_time_dt,
    SUM(t2.account_money) ago_90_account_money,
    count(distinct t2.pos_id) ago_90_bill_no,
    MAX(t2.is_stu) is_stu
    FROM  black_record_ago t1
    LEFT JOIN t_pos t2 ON t1.mbr_id=t2.mbr_id 
        and t2.create_time_dt>=TO_CHAR(DATE_SUB(TO_DATE(t1.gmt_create_dt, 'yyyymmdd'), 90), 'yyyymmdd')
        and t2.create_time_dt<t1.gmt_create_dt
    GROUP BY t1.mbr_id,
        t1.type,
        t1.type_name,
        t1.mbr_level_code,
        t1.mbr_level_name,
        t1.gmt_create_dt,
        t1.expire_time_dt
),
-- 冻结封禁前90天，正常使用天数
black_record_agg as (
    SELECT 
        a.mbr_id,
        nvl(not_use,0) not_use_days,
        90-nvl(not_use,0) use_days
    FROM black_record_ago a 
    LEFT JOIN (
        select member_id,
            sum(not_use) not_use
        from (select member_id,ds,
            max(if(ds>=gmt_create_dt and ds < expire_time_dt,1,0)) not_use
            from alg_prd.ads_alg_anticheat_crm_black_record_df
            where ds>=TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 90), 'yyyymmdd') and 
                ds<'${bizdate}' 
                and expire_time_dt>=TO_CHAR(DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 90), 'yyyymmdd')
                and expire_time_dt<'${bizdate}'
                and type in (1,7)
            group by member_id,ds)t
        group by member_id
    )b on a.mbr_id=b.member_id
)

INSERT OVERWRITE TABLE alg_prd.dws_anticheat_mbr_gmv_di PARTITION(ds='${bizdate}')
SELECT 
    t1.mbr_id,
    t1.type,
    t1.type_name,
    t1.mbr_level_code,
    t1.mbr_level_name,
    t1.is_stu,
    t1.gmt_create_dt,
    t1.expire_time_dt,
    t1.ago_90_account_money,
    t1.ago_90_bill_no,
    t2.use_days ago_use_days,
    0 after_90_account_money,
    0 after_90_bill_no,
    0 after_use_days
FROM detail t1
LEFT JOIN black_record_agg t2
ON t1.mbr_id=t2.mbr_id ;


-- SELECT * FROM alg_prd.dws_anticheat_mbr_gmv_di 
-- WHERE ds = '${bizdate}';

-- SELECT * FROM alg_prd_dev.dwd_anticheat_mbr_gmv_ago_di
-- WHERE ds = '${bizdate}';