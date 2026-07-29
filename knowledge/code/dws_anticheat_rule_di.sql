--@exclude_input=alg_prd.dws_anticheat_blackwhite_list_hi
--@exclude_input=alg_prd.dws_anticheat_rule_model_di
--@exclude_input=alg_prd.dws_anticheat_rule_status_hf
--@exclude_output=alg_prd.dws_anticheat_rule_hi
--@exclude_input=alg_prd.dws_anticheat_monitor_result_v2_hi
--@exclude_input=alg_prd.dws_anticheat_monitor_result_hi
--@exclude_output=alg_prd.dws_anticheat_monitor_result_hi
--@exclude_input=alg_prd.dwd_anticheat_feature_di
--odps sql 
--********************************************************************--
--author:康乐
--create time:2022-08-12 16:10:38
--********************************************************************--
set odps.sql.type.system.odps2 = true;
set odps.sql.session.resources=anticheat_rule_di.py,feature_di.conf;
--测试
-- set odps.sql.session.resources=anticheat_rule_di_copy.py,feature_di_copy.conf;

WITH data_30day AS (
  select
  ds,
  mbr_id
  ,nvl(feature[0],"") as mbr_level
  ,feature[1] as mbr_mobile
  ,nvl(feature[3],0) as pos_cnt
  ,nvl(feature[4],0.0) as bill_money
  ,nvl(feature[5],0.0) as coupon_money
  ,nvl(feature[6],"") as consume_store
  ,nvl(feature[7],"") as consume_city
  ,ARRAY_REMOVE(SPLIT(nvl(feature[9],""),","),"") as time_span
  ,nvl(feature[10],0) as login_cnt
  ,nvl(feature[13],0) as score_cnt
  ,nvl(feature[14],0) as score_amt
  ,nvl(feature[17],1) as mobile_mbr_cnt
  ,nvl(feature[18],0) as mobile_cnt
  ,nvl(feature[19],"") as last_logoff_time
  ,nvl(feature[20],0) as head_score_cnt
  ,nvl(feature[21],0) as head_score_cmt
  ,nvl(feature[22],"") as last_score_time
  ,nvl(feature[42],0) as mobile_banned_cnt
  ,nvl(feature[43],0) as mobile_reg_cnt
  ,nvl(feature[44],0) as in_whitelist
  ,ARRAY_REMOVE(SPLIT(nvl(feature[45],""),","),"") as time_span_city
  ,row_number() over (partition by mbr_id order by ds desc) as rn
  from
  (
    select
    key as mbr_id
    ,split(feature,'\\|') as feature
    ,ds
    from alg_prd.dwd_anticheat_feature_di
    where ds <= "${bizdate}"
    and ds >= "${ds_30}"
    and type="mbr"
  ) a
),
history_rule_stat AS (
    select 
        mbr_id,
        history_rules
    FROM
    alg_prd.dws_anticheat_rule_status_hf where ds = MAX_PT("alg_prd.dws_anticheat_rule_status_hf")
    and expire_time <= "${bizdate} 23:59:59" and rule_status in ("fr")
)
,mall_new AS (
  select
  ds,
  mbr_id
  ,nvl(feature[6],0) as order_lend_cnt 
  ,nvl(feature[0],0) as mall_orders_90  
  ,nvl(feature[14],0) as is_valid_address 
   ,nvl(feature[13],0) as is_valid_mobile 
   ,nvl(feature[4],0) as address_cout

  ,nvl(feature[10],0) as is_sentorder 
  ,nvl(feature[11],0) as no_sent_entity_order 
  ,nvl(feature[8],0) as order_entity_saleafter_counts 
  ,nvl(feature[7],0) as entityorder_saleafter_present 
  ,nvl(feature[5],0) as vail_address_cout 
  ,nvl(feature[1],0) as after_sale_orders 
  ,nvl(feature[17],0) as not_valid_phone_number 
  from
  (
    select
    mbr_id as mbr_id
    ,split(feature,'\\|') as feature
    ,ds
    from alg_prd.dwd_anticheat_feature_mall_new_di
    where ds = "${bizdate}"
    and type="mall_new"
  ) a
)
,model_key as 
(
    SELECT
  key mbr_id,
  feature,
  rule_code model_code,
  split(feature,'\\\|')[42]  pos城市数7,
  rule_text,
  rule_feature,
  execute_code,
  execute_msg,
  ds,
  type
 FROM alg_prd.dws_anticheat_rule_model_di
 WHERE ds = MAX_PT('alg_prd.dws_anticheat_rule_model_di')
 AND type = 'supervised_model' 
),
rule_code_set as 
(
    SELECT
    member_id,
    concat_ws(",",COLLECT_SET(case when gmt_create_dt>=TO_CHAR(DATEADD(TO_DATE('${bizdate}',"yyyymmdd"),-30,'dd'),"yyyymmdd") then rule_code end)) code7,
    concat_ws(",",COLLECT_SET( rule_code )) code30
       FROM    alg_prd.ads_alg_anticheat_crm_black_record_df  a
       WHERE   ds = ${bizdate} 
       and gmt_create_dt>=TO_CHAR(DATEADD(TO_DATE('${bizdate}',"yyyymmdd"),-30,'dd'),"yyyymmdd")
    --    AND (code LIKE '%ht%' )
    group BY member_id
)

,black_history as 
(
 SELECT
   mbr_id,
  feature,
  split(feature,'\\\|')[1]  fr_count,
  split(feature,'\\\|')[2]  ht_count,
  split(feature,'\\\|')[5] today_ht_count,
  split(feature,'\\\|')[4] is_black_device
 
 FROM alg_prd.dwd_anticheat_feature_black_di
 WHERE ds = "${bizdate}"
 AND type = 'black_history' 
--  and  split(feature,'\\\|')[5]>=1
--  and split(feature,'\\\|')[2]>10
)
, paihao as  
(
select 
key mbr_id,
split(feature,'\\\|')[11] blacksea_counts_30day,
split(feature,'\\\|')[4] count_1days,
split(feature,'\\\|')[7] count_7days,
split(feature,'\\\|')[8] countday_7days,
split(feature,'\\\|')[10] countcity_7days
from 
alg_prd.dwd_anticheat_feature_queue_number_di
where  ds='${bizdate}' and  type='queue_number'
)
,
mobile_change as 
(
SELECT
member_id mbr_id
FROM udi.ods_mbr_member_opt_log_df
WHERE ds = '${bizdate}'
and subject='PHONE' 
and status=0
and  replace(substr(gmt_create,1,10),'-','')>=TO_CHAR(DATEADD(TO_DATE('${bizdate}',"yyyymmdd"),-30,'dd'),"yyyymmdd")
GROUP BY member_id
)
, hika AS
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
 ),
whitelist AS (
    select ENCRYPT_DECRYPT(mbr_mobile ,'encrypt') AS mbr_mobile
    from alg_prd.dws_anticheat_blackwhite_list_hi 
    where type='white' and hh in ('white_list', 'white_list_highpro') 
        and ds=${today}
    group by ENCRYPT_DECRYPT(mbr_mobile ,'encrypt')
    union 
    select 
    ENCRYPT_DECRYPT(mbr_mobile ,'encrypt') AS mbr_mobile
    from  alg_prd.dws_anticheat_blackwhite_list_hi
    where type = "white" 
    and ds=${today}
    and  hh = "white_list_temporary"
    and expire_time>=CURRENT_TIMESTAMP()
    group by ENCRYPT_DECRYPT(mbr_mobile ,'encrypt')
)

,day_feature AS (
    SELECT 
    a.* 
  ,nvl(order_lend_cnt,0) as order_lend_cnt  --20240718-新增商城特征-近3个月出借账号次数
  ,nvl(mall_orders_90,0) as mall_orders_90  --20240718-新增商城特征-近3个月商城订单次数
  ,nvl(is_valid_address,0) as is_valid_address --20240718-新增商城特征-收货地址是否虚假
  ,nvl(model_code,"无") as model_code  --20240726-新增模型特征-模型预测结果

  ,nvl(is_sentorder,0) as is_sentorder  --20240812-新增商城特征-近3个月是否无实物发货单
  ,nvl(no_sent_entity_order,0) as no_sent_entity_order --20240812-新增商城特征-近3个月无实物发货单数量
  ,nvl(order_entity_saleafter_counts,0) as order_entity_saleafter_counts --20240812-新增商城特征-近3个月实物订单退款关闭的数量
  ,nvl(entityorder_saleafter_present,0) as entityorder_saleafter_present --20240812-新增商城特征-近3个月实物订单退款关闭的占比
  ,nvl(vail_address_cout,0) as vail_address_cout --20240812-新增商城特征-会员有效收货地址数
  ,nvl(after_sale_orders,0) as after_sale_orders --20240812-新增商城特征-售后订单数
  ,nvl(ht_count,0) AS ht_count  --20240924-新增多次弹窗生成封禁策略
  ,nvl(today_ht_count,0) today_ht_count--20241016 新增昨天弹窗次数
  ,case when substr(ENCRYPT_DECRYPT(mbr_mobile,'decrypt'),1,3) in ("162","165","167","170","171","192") then '异常号段'  else '否' end mbr_mobile_virtual,
  nvl(blacksea_counts_30day,0) blacksea_counts_30day, --20241016 新增黑海权益使用记录
  case when fr_count>0 or ht_count>=3 then 1 else 0 end is_blackhistory, --20241016 新增黑历史判定
  case when  mobile_change.mbr_id is null then 0 else 1 end is_changemobile,--20241016 新增黑近期是否更换手机号
  nvl(is_black_device,0) is_black_device, --20241022 新增黑设备标签
  nvl( count_1days,0) count_1days,--20241022 新增一天排号次数
  nvl(count_7days,0) count_7days,--20241022 新增七天排号次数
  nvl(countday_7days,0) countday_7days,--20241022 新增七天排号天数
  nvl(countcity_7days,0) countcity_7days,--20241022 新增七天排号城市数
  code7,
  code30,
 case when  haika_tuanhuo.customer_key is null then 0 else 1 end is_black_hika,--20241125新增 hika作弊团伙标识
  nvl(is_valid_mobile,0)  is_valid_mobile,--20241202 新增虚假商城手机号
  nvl(address_cout,0)  address_cout,--20241210 新增 同一收货地址的会员数
  nvl(not_valid_phone_number,0)  not_valid_phone_number,--20241218 新增 商城订单收货手机号虚假
 nvl(history_rules,"") as history_rules
    FROM (
      SELECT
      mbr_id --1
      ,MAX(if(ds='${bizdate}',mbr_level,'0')) as mbr_level
      ,MAX(if(ds='${bizdate}',mbr_mobile,'')) as mbr_mobile
      ,INT(SUM(if(ds='${bizdate}',score_cnt,0))) as score_cnt_1day
      ,INT(SUM(if(ds>='${ds_7}',score_cnt,0))) as score_cnt_7day
      ,SUM(if(ds>='${ds_7}',score_amt,0)) as score_amt_7day
      ,INT(SUM(score_cnt)) as score_cnt_30day
      ,SUM(score_amt) as score_amt_30day
      ,MAX(last_score_time) as last_score_time
      ,MAX(last_logoff_time) as last_logoff_time
      ,INT(SUM(if(ds>='${ds_7}',login_cnt,0))) as login_cnt_7day
      ,INT(MAX(if(ds='${bizdate}',login_cnt,0))) as login_cnt_1day
      ,INT(SUM(if(ds='${bizdate}',pos_cnt,0))) as pos_cnt_1day
      ,INT(SUM(if(ds>='${ds_7}' and pos_cnt>0,1,0))) as pos_daycnt_7day
      ,SIZE(ARRAY_DISTINCT(ARRAY_REMOVE(SPLIT(CONCAT_WS(',',COLLECT_LIST(if(ds>='${ds_7}',consume_store,""))),","),""))) as pos_storecnt_7day
      ,INT(SUM(pos_cnt)) as pos_cnt_30day
      ,SIZE(ARRAY_DISTINCT(ARRAY_REMOVE(SPLIT(CONCAT_WS(',',COLLECT_LIST(consume_store)),","),""))) as pos_storecnt_30day
      ,SIZE(ARRAY_DISTINCT(ARRAY_REMOVE(SPLIT(CONCAT_WS(',',COLLECT_LIST(if(ds='${bizdate}',consume_city,""))),","),""))) as pos_citycnt_1day
      ,MIN(IF(ds='${bizdate}',IF(SIZE(time_span) = 0,99999,ARRAY_MIN(time_span)),99999)) AS min_pos_time_span_1day
    --   ,MIN(IF(ds='${bizdate}',IF(SIZE(time_span_city) = 0,99999,ARRAY_MIN(time_span_city)),99999)) AS min_pos_time_span_1day_city--先不用上，等封禁策略再说
      ,SIZE(ARRAY_DISTINCT(ARRAY_REMOVE(SPLIT(CONCAT_WS(',',COLLECT_LIST(if(ds>='${ds_7}',consume_city,""))),","),""))) as pos_citycnt_7day
      ,SIZE(ARRAY_DISTINCT(ARRAY_REMOVE(SPLIT(CONCAT_WS(',',COLLECT_LIST(consume_city)),","),""))) as pos_citycnt_30day
      ,MAX(if(ds='${bizdate}',mobile_cnt,'0')) as mobile_cnt
      ,MAX(if(ds='${bizdate}',mobile_banned_cnt,'0')) as mobile_banned_cnt
      ,MAX(if(ds='${bizdate}',mobile_reg_cnt,'0')) as mobile_reg_cnt
      ,MAX(if(ds='${bizdate}',in_whitelist,'0')) as in_whitelist
      ,INT(SUM(if(ds>='${ds_7}',pos_cnt,0))) as pos_cnt_7day --20230402-新增特征-近7天消费次数 26
    FROM
      data_30day
      GROUP BY mbr_id
    ) a 
    left join history_rule_stat ON a.mbr_id = history_rule_stat.mbr_id
    left join mall_new  on a.mbr_id=mall_new.mbr_id
    left join model_key  on a.mbr_id=model_key.mbr_id
    left join black_history ON a.mbr_id=black_history.mbr_id
    left join paihao on a.mbr_id=paihao.mbr_id
    left join mobile_change on a.mbr_id=mobile_change.mbr_id
    left join rule_code_set on a.mbr_id=rule_code_set.member_id
    left join  haika_tuanhuo on a.mbr_id=haika_tuanhuo.customer_key
    WHERE login_cnt_1day>0 OR score_cnt_1day>0 OR pos_cnt_1day>0 or count_1days>0
    and not EXISTS (
        SELECT 1 FROM whitelist b 
        WHERE a.mbr_mobile=b.mbr_mobile
      )
)
--先把历史策略信息加载了，还没解析
,rule AS (
    SELECT TRANSFORM(*) using 'python anticheat_rule_di.py' AS 
    key,feature,rule_code,rule_text,rule_feature
    FROM day_feature
)

--注释之后可以跑代码测试结果
INSERT INTO TABLE alg_prd.dws_anticheat_rule_hi
PARTITION (type='mbr',ds=${bizdate},hh='24')
SELECT *,'0','' 
FROM rule;

-- INSERT INTO TABLE alg_prd_dev.dws_anticheat_rule_hi
-- PARTITION (type='mbr',ds=${bizdate},hh='24')
-- SELECT * FROM alg_prd.dws_anticheat_rule_hi
-- WHERE type='mbr' and ds=${bizdate} and hh='24'

-- where key in (
--  'n-101850406995648',
-- 'n-12083350',
-- 'n-90630218400160',
-- 'n-79540332',
-- 'n-85463915',
-- 'n-72573010320032',
-- 'n-88574588306720',
-- 'n-75302262265184',
-- 'n-84117306058016',
-- 'n-93953770522240',
-- 'n-72367537730240',
-- 'n-100964634020704',
-- 'n-105916075023680',
-- 'n-75302195900256'
-- )

-------------------------------------测试
-- ,rule AS (
--     SELECT TRANSFORM(*) using 'python anticheat_rule_di_copy.py' AS 
--     key,feature,rule_code,rule_text,rule_feature
--     FROM day_feature
-- )

-- SELECT 
-- *,'0','' 
-- FROM rule

--先注释掉，跑结果
-- select * from  day_feature
-- where is_blackhistory=1
-- and (count_1days>=2 or count_7days>=3 or countday_7days>=3 or countcity_7days>=3)
--  case when fr_count>0 or ht_count>=3 then 1 else 0 end is_blackhistory, --20241016 新增黑历史判定
--   case when  mobile_change.mbr_id is null then 0 else 1 end is_changemobile,--20241016 新增黑近期是否更换手机号
--   nvl(is_black_device,0) is_black_device, --20241022 新增黑设备标签
--   nvl( count_1days,0) count_1days,--20241022 新增一天排号次数
--   nvl(count_7days,0) count_7days,--20241022 新增七天排号次数
--   nvl(countday_7days,0) countday_7days,--20241022 新增七天排号天数
--   nvl(countcity_7days,0) countcity_7days,--20241022 新增七天排号城市数
-- where pos_citycnt_7day>=2
-- and blacksea_counts_30day>=5

-- select  * from mall_new
--  where mbr_id
--  in  ('1-8308978544',
-- 'n-38103665',
-- 'n-43910587',
-- 'n-57950442332832',
-- 'n-69620550521472',
-- 'n-72425024',
-- '1-12917483494',
-- '1-18307115687',
-- 'n-22723469',
-- 'n-25025510',
-- 'n-67617803025056',
-- 'n-67682691473824')

-- select * 
-- from alg_prd.dws_anticheat_rule_hi
-- where  type='mbr' and ds>=${bizdate} and  hh='24'
-- and rule_code like '%fr%'

-------------------------------出借次数是0  是不是索引问题
-- select
--   ds,
--   mbr_id
--   ,feature1
--   ,feature
--   ,nvl(feature[6],0) as order_lend_cnt 
--   ,nvl(feature[0],0) as mall_orders_90  
--   ,nvl(feature[14],0) as is_valid_address 
--   from
--   (
--     select
--     mbr_id as mbr_id
--     ,feature feature1
--     ,split(feature,'\\|') as feature
--     ,ds
--     from alg_prd.dwd_anticheat_feature_mall_new_di
--     where ds = "${bizdate}"
--     and type="mall_new"
--     and mbr_id
--  in  ('1-8308978544',
-- 'n-38103665',
-- 'n-43910587',
-- 'n-57950442332832',
-- 'n-69620550521472',
-- 'n-72425024',
-- '1-12917483494',
-- '1-18307115687',
-- 'n-22723469',
-- 'n-25025510',
-- 'n-67617803025056',
-- 'n-67682691473824')
--   )