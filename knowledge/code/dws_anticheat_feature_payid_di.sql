--@exclude_input=udi.src_emr_events_di
--@exclude_input=udi.src_crm_black_record_df
--odps sql 
--********************************************************************--
--创建时间:2024-11-18 14:34:32
--创建者:王旭-数据 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

-- 不同会员相同地址
WITH payid_detail AS
 (SELECT FROM_UNIXTIME(a.create_time) AS create_time,
         a.member_id,
         a.buyer_user_id
    FROM udi.ods_pos_pro_pay_order_df a
   WHERE a.ds = ${bizdate}
     AND a.buyer_user_id IS NOT NULL),
black_payid AS
 (SELECT /*+ mapjoin(a) */
   b.buyer_user_id, a.member_id
    FROM (SELECT a.member_id
            FROM alg_prd.ads_alg_anticheat_crm_black_record_df a
           WHERE a.ds = '${bizdate}'
             AND TO_DATE(a.gmt_create) >=
                 DATE_SUB(TO_DATE('${bizdate}', 'yyyymmdd'), 30)
             AND type='7'
           GROUP BY a.member_id) a
    LEFT JOIN payid_detail b
      ON b.member_id = a.member_id
     AND REPLACE(SUBSTR(b.create_time, 1, 10), '-', '') >= '${bizdate60}'
   GROUP BY b.buyer_user_id, a.member_id),
device_payid_count AS
 (SELECT t.open_id, COUNT(DISTINCT t.device_id) AS device_payid_count
  FROM (SELECT CONCAT(a.model, '_', a.track_signup_original_id) AS device_id,
               a.login_id,
               a.all_platform,
               a.open_id,
               a.track_signup_original_id,
               a.city,
               a.session_id,
               a.event_name
          FROM alg_prd.ods_emr_events_di a
         WHERE a.ds >=
               TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -60, 'dd'),
                       'yyyymmdd')
           AND a.track_signup_original_id IS NOT NULL
           AND a.login_id IS NOT NULL
           AND a.all_platform = '海底捞小程序'
           AND a.event_name LIKE '%xcx_pay_result_page%') t
 GROUP BY t.open_id),
rslt  as 
(
select 
a.buyer_user_id,
nvl(device_payid_count,0) device_payid_count,
max(case when b.member_id is not null then 1 else 0 end) is_black_payid,
count(distinct a.member_id) pay_mbr_cnt
from payid_detail  a 
left join black_payid b 
on a.member_id=b.member_id 
left join  device_payid_count c
ON a.buyer_user_id=c.open_id
group by a.buyer_user_id,device_payid_count
)


-- -- ------------------------构建特征表-------------------------------------------------------------------------------
INSERT OVERWRITE TABLE alg_prd.dwd_anticheat_feature_payid_di

PARTITION (ds='${bizdate}',type='ali_pay')

  SELECT 
    buyer_user_id
,CONCAT_WS("|",is_black_payid -- 1
,pay_mbr_cnt  -- 2
,device_payid_count--3
)
,"0" AS code
,"" AS rule_code
FROM 
rslt
where is_black_payid>0 or pay_mbr_cnt>2
;
