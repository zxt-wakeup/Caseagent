--odps sql 
--********************************************************************--
--创建时间:2025-03-13 16:54:12
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

SELECT b.mbr_id, ENCRYPT_DECRYPT(b.mbr_mobile, 'decrypt') AS mbr_mobile
FROM alg_prd_dev.houmh_mbr a
LEFT JOIN cmdm.dim_mbr_basic b
    ON b.ds = MAX_PT('cmdm.dim_mbr_basic')
   AND b.mbr_id = a.mbr_id
where a.ds = '20250328'


SELECT *
FROM alg_prd_dev.houmh_mbr a
LEFT JOIN udi.src_crm_black_record_df b
   ON b.member_id = a.mbr_id
where 
b.ds = MAX_PT('udi.src_crm_black_record_df') and 
a.ds = '20250328' and


SELECT 
*
FROM 
(
   select * from alg_prd_dev.houmh_mbr where ds = '20250328'
)t1
LEFT JOIN 
(
    SELECT
    mbr_id,mbr_level_name,reg_time
    ,ENCRYPT_DECRYPT(mbr_mobile,'decrypt') AS mbr_mobile  
    ,mbr_status_name,mbr_discnt_name,
    ROW_NUMBER() OVER(PARTITION BY mbr_mobile ORDER BY reg_time desc) AS reg_rn 
    FROM cmdm.dim_mbr_basic  a 
    WHERE ds='${bizdate}'
)t2 ON t1.mbr_id = t2.mbr_id

SELECT
mbr_id,mbr_level_name,reg_time
,ENCRYPT_DECRYPT(mbr_mobile,'decrypt') AS mbr_mobile  
,mbr_status_name,mbr_discnt_name,
ROW_NUMBER() OVER(PARTITION BY mbr_mobile ORDER BY reg_time desc) AS reg_rn 
FROM cmdm.dim_mbr_basic  a 
WHERE ds='${bizdate}' and ENCRYPT_DECRYPT(mbr_mobile,'decrypt')='13057899228'



SELECT * FROM alg_prd.dws_anticheat_rule_hi
WHERE type='mbr' and ds=${bizdate} and hh='24'


SELECT * FROM alg_prd_dev.houmh_mbr WHERE ds = '20250317';

SELECT b.mbr_id, ENCRYPT_DECRYPT(b.mbr_mobile, 'decrypt') AS mbr_mobile
FROM alg_prd_dev.houmh_mbr a
LEFT  JOIN cmdm.dim_mbr_basic b
    ON b.ds = MAX_PT('cmdm.dim_mbr_basic')
   AND b.mbr_id = a.mbr_id
where a.ds = '20250317';


SELECT b.mbr_id, ENCRYPT_DECRYPT(b.mbr_mobile, 'decrypt') AS mbr_mobile
FROM alg_prd_dev.houmh_mbr a
LEFT JOIN cmdm.dim_mbr_basic b
    ON b.ds = MAX_PT('cmdm.dim_mbr_basic')
   AND b.mbr_id = a.mbr_id
where a.ds = '20250326'