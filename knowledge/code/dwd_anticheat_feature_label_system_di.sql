--@exclude_input=uds.ads_mbr_shop_lbs_emp_bluetooth_intercept_pos_bill_mf
--@exclude_input=udi.src_emr_events_di
--@exclude_input=udi.ods_emr_events_di
--@exclude_input=alg_prd.dws_anticheat_blackwhite_list_hi
set odps.sql.type.system.odps2 = true;
--@exclude_input=alg_prd.dws_anticheat_rule_hi
--@exclude_input=udi.src_crm_black_record_df
--@exclude_input=alg_prd.dws_anticheat_rule_model_di
--@exclude_input=alg_prd.dws_anticheat_rule_status_hf
--odps sql 
--********************************************************************--
--创建时间:2024-10-25 16:57:24
--创建者:王旭-数据 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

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
  ,nvl(feature[12],0) as login_city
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
  ,nvl(feature[15],0) 7day_after_sale_orders
,nvl(feature[13],0) is_valid_phone
,nvl(feature[16],0) is_xuni_phone
,nvl(feature[17],0) is_black_address
  ,nvl(feature[10],0) as is_sentorder 
  ,nvl(feature[11],0) as no_sent_entity_order 
  ,nvl(feature[8],0) as order_entity_saleafter_counts 
  ,nvl(feature[7],0) as entityorder_saleafter_present 
  ,nvl(feature[5],0) as vail_address_cout 
  ,nvl(feature[1],0) as after_sale_orders 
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
 WHERE ds >= "${bizdate}"
 AND type = 'supervised_model' 
)

,black_history as 
(
 SELECT
   mbr_id,
  feature,
  split(feature,'\\\|')[2]  ht_count
 
 FROM alg_prd.dwd_anticheat_feature_black_di
 WHERE ds = "${bizdate}"
 AND type = 'black_history' 
 and  split(feature,'\\\|')[3]>=1
 and split(feature,'\\\|')[2]>10
)
,day_feature AS (
    SELECT  a.*,
  nvl(order_lend_cnt,0) as order_lend_cnt  --20240718-新增商城特征-近3个月出借账号次数
  ,nvl(mall_orders_90,0) as mall_orders_90  --20240718-新增商城特征-近3个月商城订单次数
  ,case when is_black_address=1 or  nvl(is_valid_address,0)=1 then 1 else 0 end as is_valid_address --20240718-新增商城特征-收货地址是否虚假
  ,nvl(model_code,"无") as model_code  --20240726-新增模型特征-模型预测结果

  ,nvl(is_sentorder,0) as is_sentorder  --20240812-新增商城特征-近3个月是否无实物发货单
  ,nvl(no_sent_entity_order,0) as no_sent_entity_order --20240812-新增商城特征-近3个月无实物发货单数量
  ,nvl(order_entity_saleafter_counts,0) as order_entity_saleafter_counts --20240812-新增商城特征-近3个月实物订单退款关闭的数量
  ,nvl(entityorder_saleafter_present,0) as entityorder_saleafter_present --20240812-新增商城特征-近3个月实物订单退款关闭的占比
  ,nvl(vail_address_cout,0) as vail_address_cout --20240812-新增商城特征-会员有效收货地址数
  ,nvl(after_sale_orders,0) as after_sale_orders --20240812-新增商城特征-售后订单数
  ,nvl(7day_after_sale_orders,0) as 7day_after_sale_orders 
  ,nvl(is_valid_phone,0) as is_valid_phone 
  ,nvl(is_xuni_phone,0) as is_xuni_phone
  ,nvl(history_rules,"") as history_rules
    FROM (
      SELECT
      mbr_id --1
    --   ,MAX(if(ds='${bizdate}',mbr_level,'0')) as mbr_level
    --   ,MAX(if(ds='${bizdate}',mbr_mobile,'')) as mbr_mobile
      ,INT(SUM(if(ds='${bizdate}',score_cnt,0))) as score_cnt_1day
      ,INT(SUM(if(ds>='${ds_7}',score_cnt,0))) as score_cnt_7day
    --   ,SUM(if(ds>='${ds_7}',score_amt,0)) as score_amt_7day
    --   ,INT(SUM(score_cnt)) as score_cnt_30day
    --   ,SUM(score_amt) as score_amt_30day
    --   ,MAX(last_score_time) as last_score_time
    --   ,MAX(last_logoff_time) as last_logoff_time
    --   ,INT(SUM(if(ds>='${ds_7}',login_cnt,0))) as login_cnt_7day
      ,INT(MAX(if(ds='${bizdate}',login_cnt,0))) as login_cnt_1day
      ,INT(SUM(if(ds='${bizdate}',pos_cnt,0))) as 近一天pos消费次数
      ,INT(SUM(if(ds>='${ds_7}' and pos_cnt>0,1,0))) as 近7天pos消费天数
      ,SIZE(ARRAY_DISTINCT(ARRAY_REMOVE(SPLIT(CONCAT_WS(',',COLLECT_LIST(if(ds>='${ds_7}',consume_store,""))),","),""))) as 近七天消费门店数
      ,INT(SUM(pos_cnt)) as 近30天pos消费次数
      ,SIZE(ARRAY_DISTINCT(ARRAY_REMOVE(SPLIT(CONCAT_WS(',',COLLECT_LIST(consume_store)),","),""))) as 近30天消费门店数
      ,SIZE(ARRAY_DISTINCT(ARRAY_REMOVE(SPLIT(CONCAT_WS(',',COLLECT_LIST(if(ds='${bizdate}',consume_city,""))),","),""))) as 近一天pos消费城市数
      ,SIZE(ARRAY_DISTINCT(ARRAY_REMOVE(SPLIT(CONCAT_WS(',',COLLECT_LIST(if(ds='${bizdate}',login_city,""))),","),""))) as 近一天登陆城市数
      ,MIN(IF(ds='${bizdate}',IF(SIZE(time_span) = 0,99999,ARRAY_MIN(time_span)),99999)) AS min_pos_time_span_1day
      ,SIZE(ARRAY_DISTINCT(ARRAY_REMOVE(SPLIT(CONCAT_WS(',',COLLECT_LIST(if(ds>='${ds_7}',consume_city,""))),","),""))) as 近7天pos消费城市数
      ,SIZE(ARRAY_DISTINCT(ARRAY_REMOVE(SPLIT(CONCAT_WS(',',COLLECT_LIST(consume_city)),","),""))) as 近30天pos消费城市数
      ,MAX(if(ds='${bizdate}',mobile_cnt,'0')) as mobile_cnt
      ,MAX(if(ds='${bizdate}',mobile_banned_cnt,'0')) as mobile_banned_cnt
      ,MAX(if(ds='${bizdate}',mobile_reg_cnt,'0')) as mobile_reg_cnt
      ,MAX(if(ds='${bizdate}',in_whitelist,'0')) as in_whitelist
      ,INT(SUM(if(ds>='${ds_7}',pos_cnt,0))) as 近7天pos消费次数 --20230402-新增特征-近7天消费次数 26
    FROM
      data_30day
      GROUP BY mbr_id
    ) a 
    left join history_rule_stat ON a.mbr_id = history_rule_stat.mbr_id
    left join mall_new  on a.mbr_id=mall_new.mbr_id
    left join model_key  on a.mbr_id=model_key.mbr_id
  

    -- WHERE login_cnt_1day>0 OR score_cnt_1day>0 OR 近一天pos消费次数>0
    
)
,
mobile_change as 
(
SELECT
member_id,
count(1) mobile_change_time
FROM udi.ods_mbr_member_opt_log_df
WHERE ds = '${bizdate}'
and subject='PHONE' 
and status=0
and  replace(substr(gmt_create,1,10),'-','')>=TO_CHAR(DATEADD(TO_DATE('${bizdate}',"yyyymmdd"),-60,'dd'),"yyyymmdd")
GROUP BY member_id
)
,
rule_detail as 
(  select * from 
    alg_prd.dws_anticheat_rule_hi
     where  type='mbr'and  ds='${bizdate}' and hh='24'
     and rule_code  like '%fr%'
     and rule_code in ('fr100113','fr100114','fr100115','fr100116')
)
-------------------------------------
,ht_count  as 
 (

  SELECT
      a.member_id mbr_id,
      sum(case when type='8' then  1 else 0 end ) htcount,
      sum(case when type='7' and b.member_id is null  and  DATEDIFF(to_date(substr(expire_time,1,10),'YYYY-MM-dd'),to_date(substr(a.gmt_create,1,10),'YYYY-MM-dd')) >10000  then  1 else 0 end ) frcount_fever,
      sum(case when type='7' and b.member_id is null  and  DATEDIFF(to_date(substr(expire_time,1,10),'YYYY-MM-dd'),to_date(substr(a.gmt_create,1,10),'YYYY-MM-dd')) <10000  then  1 else 0 end ) frcount,
    --   concat_ws('_',COLLECT_list(case when code LIKE '%fr%' then cast(datediff(expire_time,gmt_create,'dd')+1 as varchar(255))end )) set_frday ,
      sum(case when type='8' then DATEDIFF(to_date(substr(expire_time,1,10),'YYYY-MM-dd'),to_date(substr(a.gmt_create,1,10),'YYYY-MM-dd'))+1 end) dr_days
    --   sum( case when  datediff(expire_time,gmt_create,'dd')+1>300 and  datediff(expire_time,gmt_create,'dd')+1<400 then 1 else 0 end  ) 360time
    
       FROM    alg_prd.ads_alg_anticheat_crm_black_record_df  a
       left join  
       (
            SELECT
                data_id,
                adb_time,
                data_time,
                member_id,
                mobile,
                mbr_level,
                mbr_discnt,
                belong_store,
                score,
                remain,
                opt_name,
                gmt_create,
                comments,
                status,
                etl_time,
                ds
                FROM uds.ads_mbr_unblock_di
                WHERE ds >= TO_CHAR(DATEADD(TO_DATE('${bizdate}',"yyyymmdd"),-360,'dd'),"yyyymmdd")
                and  comments<>'测试'
       ) b
       on a.member_id=b.member_id
       WHERE   a.ds = ${bizdate} 
       and    replace(substr(a.gmt_create,1,10),'-','')>=TO_CHAR(DATEADD(TO_DATE('${bizdate}',"yyyymmdd"),-360,'dd'),"yyyymmdd")

    --    AND (code LIKE '%ht%' )
       group by a.member_id 
    --    order by  sum(case when code LIKE '%ht%' then  1 else 0 end ) desc

 ) ,
 ---剔除解封数据




mbr_basic  as 
(                   
    SELECT
                         
                        a.mbr_id,
                        mbr_level_name,ENCRYPT_DECRYPT(mbr_mobile,'decrypt')  mbr_mobile,
                        case when substr(ENCRYPT_DECRYPT(mbr_mobile,'decrypt') ,1,3) in ("162","165","167","170","171") then '异常号段'  else '非异常' end 是否异常号段,
                        case when substr(ENCRYPT_DECRYPT(mbr_mobile,'decrypt') ,1,3) in ("175","176","174","140","141","144","146","148") 
                        or substr(ENCRYPT_DECRYPT(mbr_mobile,'decrypt') ,1,4) in ("1349")  then 1  else 0 end 是否虚拟号段,
                        -- 175、176、1349、174、140、141、144、146、148
                        reg_time
                        ,app_pnp_name
                        ,mbr_discnt_name
                        ,case when app_pnp_name like '捞粉儿%' or app_pnp_name like 'AUTO%' then '会员昵称未修改' else '修改' end  是否修改昵称
                        ,min(DATEDIFF(gmt_create,reg_time,'dd')) 养成黑产的天数
                        FROM cmdm.dim_mbr_basic  a 
                        left join   
                        (
                            SELECT
                            member_id,
                            gmt_create
                            FROM udi.ods_mbr_member_opt_log_df
                            WHERE ds = ${bizdate} and subject='LEVEL' 
                            and value_before=3 
                            and value_after=4
                            and status=0
                            )b 
                            on a.mbr_id=b.member_id
                        WHERE ds = ${bizdate}
                        and  mbr_status_code =0
--                         and ENCRYPT_DECRYPT(mbr_mobile,'decrypt')  in(
--                                 '15174977860',
-- '15677775156'


--                             )
                        -- and  mbr_level_name='黑海'
                        group by    a.mbr_id,
                        mbr_level_name,ENCRYPT_DECRYPT(mbr_mobile,'decrypt') ,
                        reg_time
                        ,app_pnp_name ,mbr_discnt_name
                        ,case when app_pnp_name like '捞粉儿%' or app_pnp_name like 'AUTO%' then '会员昵称未修改' else '修改' end
        ) 

,
 fengjin as
(
        SELECT
        member_id
        FROM    alg_prd.ads_alg_anticheat_crm_black_record_df  a--冻结
        inner join   
                (
                SELECT
                distinct 
                mbr_id,
                mbr_level_name
                FROM cmdm.dim_mbr_basic
                WHERE ds = ${bizdate}
                and  mbr_status_code =0
                -- and  mbr_level_name='黑海'
                ) b  
        on a.member_id=b.mbr_id
        WHERE   ds = ${bizdate}
        AND type='7'   --先看系统封禁  好查找对应的特征的时间
        --and code <>'crm_freeze'
        -- and gmt_create>='2024-01-01 00:00:00'
        AND expire_time >= GETDATE()
        GROUP  by  member_id  
)  
,model_key_his as 
(
SELECT
distinct 


  key mbr_id
 
 FROM alg_prd.dws_anticheat_rule_model_di
 WHERE ds >='${ds_30}'
 AND type = 'supervised_model' 
)
,
paihao  as 
(
SELECT 
 key member_id ,
split(feature,"\\\|")[0] count_30days,--1
split(feature,"\\\|")[1] countday_30days, --2
split(feature,"\\\|")[2] countstore_30days,--3
split(feature,"\\\|")[3] countcity_30days, --4
split(feature,"\\\|")[4] count_1days, --5
split(feature,"\\\|")[5] countstore_1days,--6
split(feature,"\\\|")[6] countcity_1days,--7
split(feature,"\\\|")[7]  count_7days,--8
split(feature,"\\\|")[8] countday_7days, --9
split(feature,"\\\|")[9] countstore_7days,--10
split(feature,"\\\|")[10]  countcity_7days, --11
split(feature,"\\\|")[11]  count_30days_blacksea,--12
split(feature,"\\\|")[12] store_30days_blacksea,--13
split(feature,"\\\|")[13] count_1days_blacksea,--14
split(feature,"\\\|")[14]   store_1days_blacksea,--15
split(feature,"\\\|")[15] count_7days_blacksea,--16
split(feature,"\\\|")[16]   store_7days_blacksea--17
FROM 
alg_prd.dwd_anticheat_feature_queue_number_di
where ds='${bizdate}' 
and type='queue_number'
 )

---加一个临时白名单
,white_temp as  
(
select * from alg_prd.dws_anticheat_blackwhite_list_hi 
where hh = 'white_list_temporary'
and ds='${today}' 
)
,
device_mbr AS (
  select
  login_id as mbr_id,
  count(distinct concat(model,"_",track_signup_original_id)) device_cnt
  FROM
  udi.ods_emr_events_di
  WHERE    ds>= TO_CHAR(DATEADD(TO_DATE(${bizdate},"yyyymmdd"),-60,'dd'),"yyyymmdd")
  AND     to_char(CAST (time AS DATETIME),"yyyymmdd") = ${bizdate}
  AND     login_id IS NOT NULL AND login_id != '' AND model IS NOT NULL 
  AND     track_signup_original_id IS NOT NULL
  AND     all_platform IN ('海底捞app','海底捞小程序','海底捞App','会员商城')
  group by login_id
)
, payid_detail as 
(
SELECT
  member_id,
  max(split(feature,'\\\|')[0]) is_black_payid,
  max(case when split(feature,'\\\|')[1]>=3 then 1 else 0 end) ispay_mbr_cnt3

 FROM udi.ods_pos_pro_pay_order_df a
 left join  alg_prd.dwd_anticheat_feature_payid_di b
 on a.buyer_user_id=b.pay_id
 and b.ds=${bizdate}

 WHERE     a.ds >= TO_CHAR(DATEADD(TO_DATE(${bizdate},"yyyymmdd"),-7,'dd'),"yyyymmdd")
 and a.buyer_user_id is not null
 GROUP BY member_id
)
, university_stu1 as
(  
    select  mbr_id 
   from 
  (  SELECT mbr_id,SUBSTR(ds,1,6) AS adb_month,discount_rate,COUNT(1) FROM edw_prd.dwd_trd_pos_bill_di 
        WHERE SUBSTR(ds,1,6) BETWEEN '202401' AND substr(${bizdate},1,6)  AND pay_status = '2' 
        AND store_type = '大陆' AND mbr_id IS NOT NULL AND discount_rate IN(69,88) 
        and is_ustu_discount =1
        GROUP BY mbr_id,SUBSTR(ds,1,6),discount_rate HAVING COUNT(1) > 2 )a 
        group by mbr_id
)

, university_stu2 as
( 
 select
   a.mbr_id 
-- is_stu,count(1)
from  cmdm.dim_mbr_basic  a 
join 
  (SELECT mbr_id
   FROM edw_prd.dwd_trd_pos_bill_di 
        WHERE ds>='20240101'   AND pay_status = '2' 
        AND store_type = '大陆' AND mbr_id IS NOT NULL AND discount_rate IN(69,88) 
        and is_ustu_discount =1
        GROUP BY mbr_id
         )b 
on a.mbr_id=b.mbr_id
where ds=${bizdate}
and mbr_status_code=0
and is_stu is null
group by 
a.mbr_id
-- is_stu
)
,
zhifu_lanjie as 
(
select  
adb_time,store_city_name,store_code,store_name,is_lbs_suc_bill,
zfb_open_id,COALESCE(mbr_id,logon_mbr_id) use_mbr_id,member_id ling_mbr_id
from uds.ads_mbr_shop_lbs_emp_bluetooth_jd_intercept_pos_bill_mi_mid  a 
left join  
(
select 
distinct draw_uuid,member_id
from  udi.src_marketing_ali_activity_draw_log_di a 
left join 
(select  * from 
udi.src_marketing_ali_activity_plan_detail_df
where ds=20241118
) b 
on  a.ali_activity_id = b.mark
where a.ds=20241118
) b 
ON a.zfb_open_id = b.draw_uuid
where ms='202411'
and is_lbs_suc_bill='是'
)
, colle_custer as  
(
    select  distinct use_mbr_id  mbr_id from zhifu_lanjie
)
, colle_stu as  
(
    select  distinct ling_mbr_id  mbr_id from zhifu_lanjie
)
-- , login_allplat as 
-- (
--     SELECT  
--     -- CONCAT(model,"_",track_signup_original_id) AS device_id
--     --             ,login_id AS mbr_id
--     --             ,max(hour(time)) as last_hour
--         --  all_platform,count(distinct login_id)
--         *
--         FROM    udi.ods_emr_events_di
--         WHERE   (ds = ${today} OR ds= TO_CHAR(DATEADD(TO_DATE(${today},"yyyymmdd"),1,'dd'),"yyyymmdd")) 
--         AND     to_char(CAST (time AS DATETIME),"yyyymmdd") = "${today}"
--         AND     track_signup_original_id IS NOT NULL
--         -- AND     all_platform IN ('海底捞app','海底捞小程序','海底捞App')
--         and  all_platform is not null
--         AND     model IS NOT NULL 
--         group by all_platform
--         -- GROUP BY CONCAT(model,"_",track_signup_original_id)
--         --          ,login_id
--                  )
, login_allplat as 
(
  select login_id as mbr_id,count(distinct session_id) as session_cnt,count(distinct city) as device_city_cnt
   from
    (
     SELECT  
        CONCAT(GET_JSON_OBJECT(value,'$.header.device_model'),"_",NVL(GET_JSON_OBJECT(value,'$.user.web_id'),GET_JSON_OBJECT(value,'$.user.device_id'))) as device_id
        ,GET_JSON_OBJECT(value,'$.user.user_unique_id') AS login_id 
        ,GET_JSON_OBJECT(GET_JSON_OBJECT(value,'$.header.custom'),'$.system_name') AS all_platform
        ,NVL(GET_JSON_OBJECT(value,'$.user.web_id'),GET_JSON_OBJECT(value,'$.user.device_id')) AS track_signup_original_id 
        ,GET_JSON_OBJECT(value,'$.params.loc_city_id') as city 
        ,GET_JSON_OBJECT(value,'$.session_id') as session_id 
        -- ,value
        -- *
        FROM    udi.src_emr_events_di
        WHERE   (CONCAT(ys,ms,ds) = '${bizdate}' OR CONCAT(ys,ms,ds) = TO_CHAR(DATEADD(TO_DATE(${bizdate},"yyyymmdd"),1,'dd'),"yyyymmdd"))
        AND     to_char(CAST (from_unixtime(cast(cast(GET_JSON_OBJECT(value,'$.local_time_ms') as bigint )/1000 as bigint)) AS DATETIME),"yyyymmdd") = "${bizdate}"    
        AND     NVL(GET_JSON_OBJECT(value,'$.user.web_id'),GET_JSON_OBJECT(value,'$.user.device_id')) IS NOT NULL 
        AND     GET_JSON_OBJECT(value,'$.user.user_unique_id') IS NOT NULL 
    ) 
    where all_platform is not null  and login_id is not null
    group by login_id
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
            FROM    alg_prd.ads_alg_anticheat_crm_black_record_df  a
            WHERE   ds = ${bizdate}
            and replace(substr(gmt_create,1,10),'-','')>=TO_CHAR(DATEADD(TO_DATE('${bizdate}',"yyyymmdd"),-30,'dd'),"yyyymmdd")
            and (type='7')
        group by member_id
  ) a  
  left join  udi.ods_emr_events_di  b  
  on a.member_id=b.login_id

  WHERE  ds >= TO_CHAR(DATEADD(TO_DATE('${bizdate}',"yyyymmdd"),-60,'dd'),"yyyymmdd")
  AND     to_char(CAST (time AS DATETIME),"yyyymmdd") >= TO_CHAR(DATEADD(TO_DATE('${bizdate}',"yyyymmdd"),-60,'dd'),"yyyymmdd")
  AND     login_id IS NOT NULL AND login_id != '' AND model IS NOT NULL 
  AND     track_signup_original_id IS NOT NULL
  AND     all_platform IN ('海底捞app','海底捞小程序','海底捞App','会员商城')
  group by concat(model,"_",track_signup_original_id)
--   ,login_id
)

,
rlst as 
(
select 
a.mbr_id,
a.mbr_mobile,
case when count_1days>=3 then 1 else 0 end is_1day_3time,
case when countstore_1days>=3 then 1 else 0 end is_1day_3store,
case when countcity_1days>=3 then 1 else 0 end is_1day_3city, 
case when count_30days_blacksea>=5 then 1 else 0 end is_30day_blacksea, 
case when a.是否异常号段='异常号段' then 1 else 0 end  is_yichang_mobile,
case when a.是否虚拟号段=1 then 1 else 0 end  is_xuni_mobile,
case when a.是否异常号段='异常号段' or a.是否虚拟号段=1 then 1 else 0 end  is_yichang_mobile_zong,
case when 近七天消费门店数>5 or 近7天pos消费次数>7 then 1 else 0 end is_pos7_time7_or_store5,
 case when 近30天pos消费城市数>=7 then 1 else 0 end  is_pos30_city7,
 case when order_lend_cnt>2 then 1 else 0 end  is_60dayorder_lend_cnt2,
 case when order_entity_saleafter_counts>=4 then 1 else 0 end  is_90dayentity_saleafter_counts4,
case when  score_cnt_7day>=3 then 1 else 0 end  is_7dayscore_cnt_3,
case when  7day_after_sale_orders>=5 then 1 else 0 end  is_7day_after_sale_orders_5,
case when   is_valid_phone=1 or is_xuni_phone=1 then 1 else 0 end is_yichang_receive_mobile,
in_whitelist,
case when white_temp.mbr_id is not null then 1 else 0 end  is_temp_white,
 case when htcount>=10 then 1 else 0 end  is_htcount10,
case when frcount_fever>=1 then 1 else 0 end  is_frcount_fever,
case when frcount>=1 then 1 else 0 end  is_frcount,
case when device_cnt>=3 then 1 else 0 end is_60day_device_cnt3,
nvl(is_valid_address,0) is_valid_address
, nvl(是否黑设备,0) is_black_device
,case when nvl(mobile_change_time,0)>=3 then 1 else 0 end  is_60day_mobile_change_time3  --v2
,nvl(is_black_payid,0) is_black_payid--v2
,nvl(ispay_mbr_cnt3,0) ispay_mbr_cnt3
,case when  university_stu1.mbr_id is not null or university_stu2.mbr_id is not null then 1 else 0 end  is_universtu_yichang
,case when colle_custer.mbr_id is not null then 1 else 0 end is_lanjie_cus,
case when colle_stu.mbr_id is not null then 1 else 0 end is_lanjie_stu
,case when nvl(login_allplat.session_cnt,0)>=10 then 1 else 0 end is_login_10time
,case when nvl(近一天登陆城市数,0)>=3 then 1 else 0 end is_login_city3
,a.reg_time	
,nvl(a.app_pnp_name,0) app_pnp_name
,nvl(a.mbr_discnt_name,0) mbr_discnt_name	
,case when a.是否修改昵称='修改' then 1 else 0 end 	is_change_name,
nvl(a.养成黑产的天数,99999) days_develop
,nvl(f.近30天pos消费次数,0) pos_30
,case when model_code='无' then 0 else 1 end is_model_1,
nvl(htcount,0) htcount,
nvl(frcount,0) frcount ,
 case when htcount>=3 or frcount>=1 then 1 else 0 end  is_blackhistory ,
 case when  c.member_id is null then 0 else 1 end is_change_mobile,
case when  d.member_id is null then 0 else 1 end is_freeze
,nvl(是否黑手机,0) is_black_mobile
,case when  k.mbr_id is null then 0 else 1 end  is_model_30
,nvl(近一天pos消费次数,0) 1day_pos_cnt
,nvl(login_allplat.session_cnt,0) 1day_session_cnt
from 
mbr_basic a 
 join       
day_feature  f 
on a.mbr_id=f.mbr_id
left join  paihao b
on    a.mbr_id=b.member_id 
left join fengjin d  
on a.mbr_id=d.member_id 
left join mobile_change c 
on a.mbr_id=c.member_id
 left join  ht_count  e 
 on a.mbr_id=e.mbr_id
 left join (
select  
mbr_id
,if(max(split(feature,'\\\|')[3])=1,1,0) 是否黑手机
,if(max(split(feature,'\\\|')[4])=1,1,0) 是否黑设备
from   alg_prd.dwd_anticheat_feature_black_di
 where ds>='20240923' and  type='black_history'
 and (split(feature,'\\\|')[3]>0 or split(feature,'\\\|')[4]>0 )
 group BY mbr_id
 ) h
on a.mbr_id=h.mbr_id
left join  model_key_his  k 
on a.mbr_id=k.mbr_id
left join white_temp
on a.mbr_id=white_temp.mbr_id
left join device_mbr 
on a.mbr_id=device_mbr.mbr_id
left join  payid_detail
on a.mbr_id=payid_detail.member_id
left join university_stu1
on a.mbr_id=university_stu1.mbr_id
left join university_stu2
on a.mbr_id=university_stu2.mbr_id
left join colle_custer
on a.mbr_id=colle_custer.mbr_id
left join colle_stu
on a.mbr_id=colle_stu.mbr_id
left join  login_allplat
on a.mbr_id=login_allplat.mbr_id
)

insert OVERWRITE table alg_prd.dwd_anticheat_feature_label_system_di
PARTITION  (ds=${bizdate},type='label_system')

select 
 mbr_id
    ,CONCAT_WS("|",
is_60day_device_cnt3,--1
is_yichang_mobile_zong,--2
is_black_device,--3
is_frcount,--4
is_frcount_fever,--5
is_htcount10,	--6
is_1day_3time,	--7
is_1day_3store,--8
is_1day_3city,--9
is_30day_blacksea,--10
is_pos7_time7_or_store5,--11
is_pos30_city7,--12
is_7day_after_sale_orders_5,--13
is_valid_address,--14
is_yichang_receive_mobile,--15
is_60dayorder_lend_cnt2,--16
is_90dayentity_saleafter_counts4,--17
is_7dayscore_cnt_3,--18
in_whitelist,--19
is_temp_white,--20
is_60day_mobile_change_time3,--21
is_lanjie_stu,--22
is_lanjie_cus,--23
is_universtu_yichang,--24
is_login_city3,--25
is_login_10time,--26
ispay_mbr_cnt3,--27
is_black_payid--28
,1day_pos_cnt--29
,1day_session_cnt--30
)
,"0" AS code
,"" AS rule_code
from  rlst
where  
is_60day_device_cnt3>0 or
is_yichang_mobile_zong>0 or
is_black_device>0 or
is_frcount>0 or
is_frcount_fever>0 or
is_htcount10>0 or
is_1day_3time>0 or
is_1day_3store>0 or
is_1day_3city>0 or
is_30day_blacksea>0 or
is_pos7_time7_or_store5>0 or
is_pos30_city7>0 or
is_7day_after_sale_orders_5>0 or
is_valid_address>0 or
is_yichang_receive_mobile>0 or
is_60dayorder_lend_cnt2>0 or
is_90dayentity_saleafter_counts4>0 or
is_7dayscore_cnt_3>0 or
in_whitelist>0 or
is_temp_white>0 or  
is_60day_mobile_change_time3>0 or  
is_lanjie_stu>0 or  
is_lanjie_cus>0 or  
is_universtu_yichang>0 or  
is_login_city3>0 or  
is_login_10time>0 or  
ispay_mbr_cnt3>0 or  
is_black_payid>0 
or 1day_pos_cnt>0
or 1day_session_cnt>0

-- CREATE TABLE IF NOT EXISTS alg_prd_dev.dwd_anticheat_feature_label_system_di(
-- 	 mbr_id STRING COMMENT '会员id',
-- 	 feature STRING COMMENT '特征数据',
-- 	 code STRING COMMENT '检测结果',
-- 	 rule_code STRING COMMENT '策略码'
	 
-- )PARTITIONED BY (ds STRING,type STRING) 



