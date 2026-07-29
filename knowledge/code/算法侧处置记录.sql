--odps sql 
--********************************************************************--
--创建时间:2026-01-05 10:46:38
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


select execute_code,COUNT(1) from alg_prd.dws_anticheat_rule_hi
where type='mbr' and ds='20250217' and hh='24'
group by execute_code
limit 100

select * from alg_prd.dws_anticheat_rule_hi
where type='mbr' and ds='20250223' and hh='24' and execute_code=0;

SELECT b.mbr_id, ENCRYPT_DECRYPT(b.mbr_mobile, 'decrypt') AS mbr_mobile
  FROM alg_prd_dev.houmh_mbr a
 INNER JOIN cmdm.dim_mbr_basic b
    ON b.ds = '20250210'
   AND b.mbr_id = a.tokenid


SELECT *
FROM alg_prd.dws_anticheat_rule_hi
where type='mbr' and ds>='20260128' 
 and key in ('n-155536943866720','n-121982693952320')


select *
from 
alg_prd.ads_alg_anticheat_crm_black_record_df
WHERE ds=max_pt('alg_prd.ads_alg_anticheat_crm_black_record_df')
    and member_id in ('n-159433778205952')

select member_id 
    from 
    alg_prd.ads_alg_anticheat_crm_black_record_df
    where ds='20260130'
    and gmt_create_dt>TO_CHAR(DATE_SUB(TO_DATE('20260130', 'yyyymmdd'), 15), 'yyyymmdd') 
    and gmt_create_dt<='20260130'
    and (type=8 or SUBSTR(rule_code,1,2)='ht') and member_id in ('n-159433778205952')
    GROUP BY member_id