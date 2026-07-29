--odps sql 
--********************************************************************--
--创建时间:2025-10-28 10:43:17
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

with hika AS
(
SELECT
distinct 
  member_id,
  face_id,
  bill_no,
  ds,
  expense_id,
  customer_key
 FROM udi.src_mbr_hic_main_record_detail_df a 
 left join  
 (
SELECT
  customer_key,
  expense_id
 FROM udi.src_trade_order_main_di
 WHERE ds >= ${ds_7}
 ) b 
 on a.bill_no=b.expense_id
 WHERE ds = ${bizdate}
 and trade_type=1
 and trade_status=2
 and expense_id is not null
),
haika_tuanhuo  as 
(select  

a.*,b.customer_key
from  
(
select 
member_id,count(distinct customer_key) AS cnt
,count(distinct face_id) 卡数
from  hika
group by member_id
) a  
left join hika b 
on a.member_id=b.member_id
where cnt>20
 )

SELECT *
FROM hika
WHERE customer_key='1-24980571147'



SELECT *
FROM udi.src_mbr_hic_main_record_detail_df a 
WHERE ds >= 20251020 and customer_key='1-24980571147'


SELECT *
FROM udi.src_mbr_hic_main_record_detail_df a 
WHERE ds >= 20251020 and customer_key='1-24980571147'

SELECT *
customer_key,
  expense_id
 FROM udi.src_trade_order_main_di
 WHERE ds >= ${ds_7} and expense_id='1-24980571147'

SELECT *
FROM alg_prd.dws_anticheat_rule_hi
WHERE ds>20250901 and type="mbr" and rule_code='ss000101'

SELECT *
FROM alg_prd.dwd_alg_anticheat_crm_black_record_df
WHERE ds=20251027 and rule_code='ss000101'


SELECT *
FROM 
udi.src_crm_black_record_df 
WHERE ds=20251027 and code='ss000101' and member_id='n-150830208526752'

select * from alg_prd.ads_alg_anticheat_rule_df where ds = '${bizdate}' and rule_id='ss000101'
;


SELECT 
        a.member_id
        ,code rule_code
        ,cast(type as STRING ) type
        ,case when type=7 then '冻结'
            when type=1 then '封禁'
            when SUBSTR(code,1,2)='ht' OR type=8 then '弹窗'
            when SUBSTR(code,1,2)='cp' then '滑块'
            else '其他' END type_name
        ,b.rule_desc rule_desc
        ,a.gmt_create
        ,a.gmt_create_dt
        ,a.expire_time
        ,a.expire_time_dt 
        ,extra_info
        ,rule_score score
        ,case when type in (7)
            then DATEDIFF(TO_DATE(expire_time_dt, 'yyyymmdd'), TO_DATE(gmt_create_dt, 'yyyymmdd')) 
            when type in (1) then 9999 
         else 0 end black_days
        ,prompt
        ,'' status
        ,'hdl_data' source_type
        ,'{}' risk_info
        ,'{}' rule_feature
        ,'{}' handle_process
        ,'{}' extra_data
        ,'1' valid
        ,'1' is_rule_valid
    FROM 
    (
        select member_id,type,code,gmt_create,expire_time,prompt,priority,extra_info
            ,TO_CHAR(gmt_create, 'yyyymmdd') AS gmt_create_dt  
            ,TO_CHAR(expire_time, 'yyyymmdd') AS expire_time_dt
        from udi.src_crm_black_record_df 
        WHERE ds = '${bizdate}' and member_id='n-126948552454848'
        -- WHERE ds >= '20240101'
        GROUP BY member_id,type,code,gmt_create,expire_time,prompt,priority,extra_info
    )a 
    LEFT JOIN (
        select * from alg_prd.ads_alg_anticheat_rule_df where ds = '${bizdate}'
    ) b ON a.code = b.rule_id 