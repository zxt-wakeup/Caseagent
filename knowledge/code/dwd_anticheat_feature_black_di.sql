--@exclude_input=udi.ods_emr_events_di
--odps sql 
--********************************************************************--
--创建时间:2024-09-23 16:41:26
--创建者:王旭-数据 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

with  mobile_black  as 
(
 SELECT
        mbr_mobile 
    FROM alg_prd.dwd_alg_anticheat_crm_black_record_df  a
    join  
    (
        SELECT
        distinct 
        mbr_id,ENCRYPT_DECRYPT(mbr_mobile,'decrypt')  mbr_mobile,
        mbr_level_name
        FROM cmdm.dim_mbr_basic
        WHERE ds = ${bizdate}
        and  mbr_status_code =0
    ) b on a.member_id=b.mbr_id
    WHERE ds = ${bizdate}
    and gmt_create_dt>='20240101'
    and type='7' and mbr_mobile is not NULL 
group by mbr_mobile
),
mbr_black as  
(
  SELECT
 mbr_id,mbr_mobile,
  fr_count,
  ht_count,
  today_ht_count
       FROM (
             SELECT
                        distinct 
                        mbr_id,ENCRYPT_DECRYPT(mbr_mobile,'decrypt')  mbr_mobile,
                        mbr_level_name
                        FROM cmdm.dim_mbr_basic
                        WHERE ds = ${bizdate}
                        and  mbr_status_code =0
       ) b   
      left  join
       ( select member_id,
            sum(case when type='7' then 1 else 0 end) fr_count,
            sum(case when type='8' then 1 else 0 end) ht_count,
            sum(case when type='8' AND replace(substr(gmt_create,1,10),'-','')='${bizdate}'  then 1 else 0 end) today_ht_count
            from  alg_prd.dwd_alg_anticheat_crm_black_record_df
            where  ds = ${bizdate}
            and gmt_create_dt>='20240101'  --10月14号调整 23年9月调整为24年1月，为了弹窗处罚的策略
    --    and  expire_time < GETDATE()
            and (type in ('7','8'))
             group by member_id
      )  a
       
       on b.mbr_id=a.member_id
      

)
,
device_black  as 
(
  select
  concat(model,"_",track_signup_original_id) as device_id
--   ,login_id as mbr_id
  FROM  (
      SELECT
        member_id
            FROM    alg_prd.dwd_alg_anticheat_crm_black_record_df  a
            WHERE   ds = ${bizdate}
            and gmt_create_dt>=TO_CHAR(DATEADD(TO_DATE('${bizdate}',"yyyymmdd"),-30,'dd'),"yyyymmdd")
            and (type='7')
        group by member_id
  ) a  
  left join  udi.ods_emr_events_di  b  
  on a.member_id=b.login_id

  WHERE  ds >= ${bizdate60} 
  AND     to_char(CAST (time AS DATETIME),"yyyymmdd") >= ${bizdate60}
  AND     login_id IS NOT NULL AND login_id != '' AND model IS NOT NULL 
  AND     track_signup_original_id IS NOT NULL
  AND     all_platform IN ('海底捞app','海底捞小程序','海底捞App','会员商城')
  group by concat(model,"_",track_signup_original_id)
--   ,login_id
)
,
device  as 
(
  select
  concat(model,"_",track_signup_original_id) as device_id
  ,login_id as mbr_id
  FROM  
  udi.ods_emr_events_di  b   
  WHERE  ds >= ${bizdate60} 
  AND     to_char(CAST (time AS DATETIME),"yyyymmdd") >= ${bizdate60}
  AND     login_id IS NOT NULL AND login_id != '' AND model IS NOT NULL 
  AND     track_signup_original_id IS NOT NULL
  AND     all_platform IN ('海底捞app','海底捞小程序','海底捞App','会员商城')
  group by concat(model,"_",track_signup_original_id)
  ,login_id
)
--------------------------------------------
,rslt
AS
(
select  
a.mbr_id,
a.mbr_mobile,
a.fr_count,
a.ht_count,
today_ht_count,
case when  b.mbr_mobile is null  then 0 else 1 end is_black_mobile,
CONCAT_WS(";",COLLECT_SET(c.device_id)) black_device_set,
max (case when c.device_id is  null then 0 else 1 end  ) is_balck_device
from  mbr_black a 
left join mobile_black b 
ON a.mbr_mobile=b.mbr_mobile

LEFT JOIN device d 
ON a.mbr_id=d.mbr_id

LEFT JOIN device_black c 
ON d.device_id=c.device_id
group by 
a.mbr_id,
a.mbr_mobile,
a.fr_count,
a.ht_count,
today_ht_count,
case when  b.mbr_mobile is null  then 0 else 1 end 
)


-- ------------------------构建特征表-------------------------------------------------------------------------------
INSERT OVERWRITE TABLE alg_prd.dwd_anticheat_feature_black_di
PARTITION (ds='${bizdate}',type='black_history')

  SELECT 
 mbr_id
,CONCAT_WS("|",
 mbr_mobile,
fr_count,
ht_count,
 is_black_mobile,
is_balck_device,
today_ht_count,
black_device_set
)
,"0" AS code
,"" AS rule_code
FROM rslt
where fr_count>0 or ht_count>0 or is_black_mobile>0 OR is_balck_device>0
;

--测试数据
-- SELECT 
--  *
-- FROM rslt
-- where fr_count>0 or ht_count>0 or is_black_mobile>0 OR is_balck_device>0



-- select * from  alg_prd.dwd_anticheat_feature_mall_new_di
-- where ds='20240716'


-- drop table alg_prd_dev.dwd_anticheat_feature_mall_new_di

-- drop table alg_prd.dwd_anticheat_feature_mall_new_di
-- --建表


-- CREATE TABLE IF NOT EXISTS alg_prd_dev.dwd_anticheat_feature_black_di
-- (
-- 	 mbr_id STRING COMMENT '会员id',
-- 	 feature STRING COMMENT '特征数据',
-- 	 code STRING COMMENT '检测结果',
-- 	 rule_code STRING COMMENT '策略码'
	 
-- )PARTITIONED BY (ds STRING,type STRING) 








----数据重复修正
-- TRUNCATE TABLE alg_prd.ads_sellout_sealstock_index_di

-- ALTER TABLE alg_prd.ads_sellout_sealstock_index_di DROP PARTITION (ds=20240522);