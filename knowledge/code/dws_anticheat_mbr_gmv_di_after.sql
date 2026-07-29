--@exclude_output=alg_prd.dws_anticheat_mbr_gmv_di
--@exclude_input=udi.src_crm_black_record_df
--odps sql 
--********************************************************************--
--创建时间:2025-03-18 13:31:11
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


-- 冻结封禁后90天
WITH black_record_after as
( 
    SELECT * 
    FROM alg_prd.dws_anticheat_mbr_gmv_di 
    WHERE ds>='20240501' 
    -- WHERE ds='20250209' and mbr_id='n-120708400980288'
),
t_pos_after as (
    SELECT 
    ds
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
    WHERE 
    ds>=TO_CHAR(DATE_SUB(TO_DATE('20240501', 'yyyymmdd'), 90), 'yyyymmdd')
),
detail_after as (
    SELECT t1.ds,
    t1.mbr_id,
    t1.type,
    t1.type_name,
    t1.mbr_level_code,
    t1.mbr_level_name,
    t1.gmt_create_dt,
    t1.expire_time_dt,
    t1.ago_90_account_money,
    t1.ago_90_bill_no,
    t1.is_stu ago_is_stu,
    t1.ago_use_days,
    SUM(t2.account_money) after_90_account_money,
    count(distinct t2.pos_id) after_90_bill_no,
    MAX(t2.is_stu) is_stu
    FROM  black_record_after t1
    LEFT JOIN t_pos_after t2 ON t1.mbr_id=t2.mbr_id 
        and t2.ds<=TO_CHAR(DATE_SUB(TO_DATE(t1.expire_time_dt, 'yyyymmdd'), -90), 'yyyymmdd') 
        and t2.ds>t1.expire_time_dt
    GROUP BY t1.mbr_id,
        t1.type,
        t1.type_name,
        t1.mbr_level_code,
        t1.mbr_level_name,
        t1.gmt_create_dt,
        t1.expire_time_dt,
        t1.ds,
        t1.ago_90_account_money,
        t1.ago_90_bill_no,
        t1.is_stu,
        t1.ago_use_days
),
--SELECT 
-- DATEDIFF(
--     IF(CAST(FROM_UNIXTIME(UNIX_TIMESTAMP()) AS DATE)<DATE_SUB(TO_DATE('20250301', 'yyyymmdd'), -90),
-- CAST(FROM_UNIXTIME(UNIX_TIMESTAMP()) AS DATE),DATE_SUB(TO_DATE('20250301', 'yyyymmdd'), -90)),
--     TO_DATE('20250301', 'yyyymmdd')
-- )

-- 解冻解禁后90天，正常使用天数
black_record_agg_after as (
    SELECT 
    ds,mbr_id,type,type_name,mbr_level_code,mbr_level_name,gmt_create_dt,expire_time_dt,after_not_use
    ,DATEDIFF(
        IF(CAST(FROM_UNIXTIME(UNIX_TIMESTAMP()) AS DATE)<DATE_SUB(TO_DATE(expire_time_dt, 'yyyymmdd'), -90),
            CAST(FROM_UNIXTIME(UNIX_TIMESTAMP()) AS DATE),DATE_SUB(TO_DATE(expire_time_dt, 'yyyymmdd'), -90)),
        TO_DATE(expire_time_dt, 'yyyymmdd')) - after_not_use as after_use_days
    FROM (
        SELECT a.ds,
            a.mbr_id,
            a.type,
            a.type_name,
            a.mbr_level_code,
            a.mbr_level_name,
            a.gmt_create_dt,
            a.expire_time_dt,
            sum(if(b.ds>=b.gmt_create_dt and b.ds < b.expire_time_dt,1,0)) after_not_use
            FROM black_record_after a 
        LEFT JOIN (
            select member_id,ds,
                expire_time_dt,
                gmt_create_dt
            from alg_prd.ads_alg_anticheat_crm_black_record_df
            where 
                ds>=TO_CHAR(DATE_SUB(TO_DATE('20240501', 'yyyymmdd'), 90), 'yyyymmdd')  
                and type in (1,7) 
            GROUP BY member_id,ds,
                expire_time_dt,
                gmt_create_dt
        )b on a.mbr_id=b.member_id and 
            a.expire_time_dt<=b.ds and 
            TO_CHAR(DATE_SUB(TO_DATE(a.expire_time_dt, 'yyyymmdd'), -90), 'yyyymmdd')>b.ds
        GROUP BY a.mbr_id,a.ds,
            a.type,
            a.type_name,
            a.mbr_level_code,
            a.mbr_level_name,
            a.gmt_create_dt,
            a.expire_time_dt
    )t
)

INSERT OVERWRITE TABLE alg_prd.dws_anticheat_mbr_gmv_di PARTITION (ds)
SELECT 
    t1.mbr_id,
    t1.type,
    t1.type_name,
    t1.mbr_level_code,
    t1.mbr_level_name,
    if(t1.is_stu=1 or t1.ago_is_stu=1,1,0) is_stu,
    t1.gmt_create_dt,
    t1.expire_time_dt,
    t1.ago_90_account_money,
    t1.ago_90_bill_no,
    t1.ago_use_days,
    nvl(t1.after_90_account_money,0) after_90_account_money,
    nvl(t1.after_90_bill_no,0) after_90_bill_no,
    if(t2.after_use_days<0,0,t2.after_use_days) after_90_use_days,
    t1.ds
FROM detail_after t1
LEFT JOIN black_record_agg_after t2
ON t1.mbr_id=t2.mbr_id 
and t1.type=t2.type
and t1.type_name = t2.type_name 
and t1.mbr_level_code = t2.mbr_level_code
and t1.mbr_level_name = t2.mbr_level_name
and t1.gmt_create_dt = t2.gmt_create_dt
and t1.expire_time_dt  = t2.expire_time_dt
;

