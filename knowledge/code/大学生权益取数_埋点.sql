--odps sql 
--********************************************************************--
--创建时间:2024-12-11 17:05:18
--创建者:李泰航-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--odps sql 
--********************************************************************--
--创建时间:2024-12-02 14:50:15
--创建者:王旭-数据 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
with  paihao as  
(SELECT
  member_id,
  count(1) cishu,
  count(distinct store_name)
 FROM uds.ads_trd_store_blacksea_row_num_details_di
 WHERE ds >= '${ds_30}'
 group by  member_id)
--  and store_name like '%乌鲁木齐%' 
,
 data_30day AS (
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
 ,nvl(feature[13],0) as is_valid_phone 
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
 WHERE ds = "${bizdate}"
 AND type = 'supervised_model' 
)

,model_key_his as 
(
    SELECT
    distinct 
  key mbr_id

 FROM alg_prd.dws_anticheat_rule_model_di
 WHERE ds >= '${ds_30}'
 AND type = 'supervised_model' 
)

,
 fengjin as
(
                SELECT
                member_id

                FROM    udi.src_crm_black_record_df  a--冻结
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
                AND code LIKE '%fr%'   --先看系统封禁  好查找对应的特征的时间
                --and code <>'crm_freeze'
                -- and gmt_create>='2024-01-01 00:00:00'
                AND expire_time >= GETDATE()
                GROUP  by  member_id  
)  



,day_feature AS (
    SELECT  a.*,
  nvl(order_lend_cnt,0) as order_lend_cnt  --20240718-新增商城特征-近3个月出借账号次数
  ,nvl(mall_orders_90,0) as mall_orders_90  --20240718-新增商城特征-近3个月商城订单次数
  ,nvl(is_valid_address,0) as is_valid_address --20240718-新增商城特征-收货地址是否虚假
   ,nvl(is_valid_phone,0) as is_valid_phone --20240718-新增商城特征-收货地址是否虚假
  ,nvl(model_code,"无") as model_code  --20240726-新增模型特征-模型预测结果

  ,nvl(is_sentorder,0) as is_sentorder  --20240812-新增商城特征-近3个月是否无实物发货单
  ,nvl(no_sent_entity_order,0) as no_sent_entity_order --20240812-新增商城特征-近3个月无实物发货单数量
  ,nvl(order_entity_saleafter_counts,0) as order_entity_saleafter_counts --20240812-新增商城特征-近3个月实物订单退款关闭的数量
  ,nvl(entityorder_saleafter_present,0) as entityorder_saleafter_present --20240812-新增商城特征-近3个月实物订单退款关闭的占比
  ,nvl(vail_address_cout,0) as vail_address_cout --20240812-新增商城特征-会员有效收货地址数
  ,nvl(after_sale_orders,0) as after_sale_orders --20240812-新增商城特征-售后订单数
  ,nvl(history_rules,"") as history_rules
    FROM (
      SELECT
      mbr_id mbr_id1 --1
    --   ,MAX(if(ds='${bizdate}',mbr_level,'0')) as mbr_level
    --   ,MAX(if(ds='${bizdate}',mbr_mobile,'')) as mbr_mobile
    --   ,INT(SUM(if(ds='${bizdate}',score_cnt,0))) as score_cnt_1day
    --   ,INT(SUM(if(ds>='${ds_7}',score_cnt,0))) as score_cnt_7day
    --   ,SUM(if(ds>='${ds_7}',score_amt,0)) as score_amt_7day
    --   ,INT(SUM(score_cnt)) as score_cnt_30day
    --   ,SUM(score_amt) as score_amt_30day
    --   ,MAX(last_score_time) as last_score_time
    --   ,MAX(last_logoff_time) as last_logoff_time
    --   ,INT(SUM(if(ds>='${ds_7}',login_cnt,0))) as login_cnt_7day
    --   ,INT(MAX(if(ds='${bizdate}',login_cnt,0))) as login_cnt_1day
      ,INT(SUM(if(ds='${bizdate}',pos_cnt,0))) as 近一天pos消费次数
      ,INT(SUM(if(ds>='${ds_7}' and pos_cnt>0,1,0))) as 近7天pos消费天数
      ,SIZE(ARRAY_DISTINCT(ARRAY_REMOVE(SPLIT(CONCAT_WS(',',COLLECT_LIST(if(ds>='${ds_7}',consume_store,""))),","),""))) as 近七天消费门店数
      ,INT(SUM(pos_cnt)) as 近30天pos消费次数
      ,SIZE(ARRAY_DISTINCT(ARRAY_REMOVE(SPLIT(CONCAT_WS(',',COLLECT_LIST(consume_store)),","),""))) as 近30天消费门店数
      ,SIZE(ARRAY_DISTINCT(ARRAY_REMOVE(SPLIT(CONCAT_WS(',',COLLECT_LIST(if(ds='${bizdate}',consume_city,""))),","),""))) as 近一天pos消费城市数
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
    left join history_rule_stat ON a.mbr_id1 = history_rule_stat.mbr_id
    left join mall_new  on a.mbr_id1=mall_new.mbr_id
    left join model_key  on a.mbr_id1=model_key.mbr_id


    -- WHERE login_cnt_1day>0 OR score_cnt_1day>0 OR 近一天pos消费次数>0

)
,
mobile_change as 
(
SELECT
member_id
FROM udi.ods_mbr_member_opt_log_df
WHERE ds = '${bizdate}'
and subject='PHONE' 
and status=0
and  replace(substr(gmt_create,1,10),'-','')>=TO_CHAR(DATEADD(TO_DATE('${bizdate}',"yyyymmdd"),-30,'dd'),"yyyymmdd")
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
      member_id mbr_id,
      sum(case when code LIKE '%ht%' then  1 else 0 end ) htcount,
      sum(case when code LIKE '%fr%' then  1 else 0 end ) frcount,
    --   concat_ws('_',COLLECT_list(case when code LIKE '%fr%' then cast(datediff(expire_time,gmt_create,'dd')+1 as varchar(255))end )) set_frday ,
      sum(case when code LIKE '%ht%' then datediff(expire_time,gmt_create,'dd')+1 end) dr_days
    --   sum( case when  datediff(expire_time,gmt_create,'dd')+1>300 and  datediff(expire_time,gmt_create,'dd')+1<400 then 1 else 0 end  ) 360time

       FROM    udi.src_crm_black_record_df  a
       WHERE   ds = ${bizdate} 
       and gmt_create>='2023-09-01 00:00:00'
    --    AND (code LIKE '%ht%' )
       group by member_id 
    --    order by  sum(case when code LIKE '%ht%' then  1 else 0 end ) desc

 ) 
,

mbr_basic  as 
(                   
    SELECT

                        a.mbr_id,
                        mbr_level_name,ENCRYPT_DECRYPT(mbr_mobile,'decrypt')  mbr_mobile,
                        case when substr(ENCRYPT_DECRYPT(mbr_mobile,'decrypt') ,1,3) in ("162","165","167","170","171") then '异常号段'  else '非异常' end 是否异常号段,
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
--                         and  a.mbr_id  in  (
--                          'n-109099795882400',
-- 'n-84117306058016',
-- 'n-80438216',
-- 'n-100964634020704'
--                         )

                        -- and  mbr_level_name='黑海'
                        group by    a.mbr_id,
                        mbr_level_name,ENCRYPT_DECRYPT(mbr_mobile,'decrypt') ,
                        reg_time
                        ,app_pnp_name ,mbr_discnt_name
                        ,case when app_pnp_name like '捞粉儿%' or app_pnp_name like 'AUTO%' then '会员昵称未修改' else '修改' end
) 
,
 payid_detail as 
(
SELECT
  member_id mbr_id,
  count(distinct buyer_user_id) 对应的支付宝账户数
  ,max(device_payid_count) 支付宝对应的设备数

 FROM udi.ods_pos_pro_pay_order_df a
 left join 
 (   
select 
pay_id,split(feature,'\\\|')[2] device_payid_count
from alg_prd.dwd_anticheat_feature_payid_di
where ds='${bizdate}' and type='ali_pay'

 ) b
 on a.buyer_user_id=b.pay_id

 WHERE     a.ds = ${bizdate}
 and buyer_user_id is not null
  -- 近60天的支付宝账户数
 and  replace(substr(DATE(FROM_UNIXTIME(CAST(a.create_time/1000 AS BIGINT))),1,10),'-','')>=TO_CHAR(DATEADD(TO_DATE('${bizdate}',"yyyymmdd"),-60,'dd'),"yyyymmdd") -- 近60天的支付宝账户数
 group by member_id
 having   count(distinct buyer_user_id)>=3
)
, celue_diedai as 
(
    select *,split(feature,'\\\|')[32] 
    from  
    alg_prd.dws_anticheat_rule_hi
    where  type='mbr'and ds="${bizdate}" and hh>='00'
    -- and rule_code='ht100109'
    and ( split(feature,'\\\|')[32] like '%bl000503%' or  split(feature,'\\\|')[32] like '%bl000603%'  or split(feature,'\\\|')[32] like '%bl000703%'  )
    )
,
label_sys  as 
( 
select mbr_id,split(feature,'\\\|')[0] is_device_cnt3 from   alg_prd.dwd_anticheat_feature_label_system_di
where   ds=${bizdate} and  type='label_system'
)
,
univer_pos as 
(
    SELECT mbr_id,count(distinct pos_id) colle_count
   FROM edw_prd.dwd_trd_pos_bill_di 
        WHERE ds>=${ds_30}   AND pay_status = '2' 
        AND store_type = '大陆' AND mbr_id IS NOT NULL AND discount_rate IN(69,88) 
        and is_ustu_discount =1
        GROUP BY mbr_id
)

    -- #适用离线
    -- if "bl000503" in f["today_device_rule_code"] or "bl000603" in f["today_device_rule_code"] or "bl000703" in f["today_device_rule_code"] :
    --     if f["pos_citycnt_30day"] > 10 :
    --         ret.append(["fr002001","近30天消费城市数大于10且设备登录会员数大于5",get_feature_dtl(f,["today_device_rule_code","pos_citycnt_30day"])])
    --     elif f["pos_citycnt_30day"] > 5 and f["pos_citycnt_30day"] <= 9 :
    --         ret.append(["fr001901","近30天消费城市数大于5且设备登录会员数大于5",get_feature_dtl(f,["today_device_rule_code","pos_citycnt_30day"])])

----------------------------------------
select 
a.*,
f.*,
htcount 历史弹窗次数,
frcount 历史冻结次数,
case when htcount>=3 or frcount>=1 then '有黑历史封禁一次或者弹窗3次' else '其他' end  是否黑历史 ,
case when  c.member_id is null then '未换绑手机号' else '近一个月换绑手机' end 是否换绑,
case when  d.member_id is null then '未冻结' else '冻结中' end 是否冻结中
,是否黑手机
,是否黑设备
,case when  k.mbr_id is null then '无' else '命中模型' end  是否命中模型
,对应的支付宝账户数
,支付宝对应的设备数
,colle_count 使用大学生权益次数
from 
mbr_basic a 
left join       
day_feature  f 
-- join  paihao b  
on a.mbr_id=f.mbr_id1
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
 where ds>='${ds_30}' and type='black_history'
 and (split(feature,'\\\|')[3]>0 or split(feature,'\\\|')[4]>0 )
 group BY mbr_id
 ) h
on a.mbr_id=h.mbr_id
left join  model_key_his  k 
on a.mbr_id=k.mbr_id
left join payid_detail 
on a.mbr_id=payid_detail.mbr_id 
left join label_sys 
on a.mbr_id=label_sys.mbr_id  
left join  univer_pos
on  a.mbr_id=univer_pos.mbr_id 

where d.member_id is null
-- and  是否黑设备=1
and model_code='sm000001'
-- and case when htcount>=3 or frcount>=1 then '有黑历史封禁一次或者弹窗3次' else '其他' end ='有黑历史封禁一次或者弹窗3次'
-- and 近30天pos消费城市数>=2
-- and 是否异常号段<>'异常号段'
-- and 近七天消费门店数>=3
-- and cishu>=5
-- and 近7天pos消费城市数>=4
-- and is_valid_phone=1
and 近30天pos消费次数>=3
-- and is_device_cnt3=1
and 对应的支付宝账户数>=3  --这个是历史所有
and 支付宝对应的设备数>=3  --这个是近60天
and colle_count>=3 --这个是近30天

-- and  case when  c.member_id is null then '未换绑手机号' else '近一个月换绑手机' end='未换绑手机号'
-- and c.member_id is null
-- and  mbr_mobile in(
--     '18337271396',
-- '18155443685',
-- '17276445742',
-- '13773992114'
-- )



-- with
-- device_payid as
--   (SELECT  
--         CONCAT(GET_JSON_OBJECT(value,'$.header.device_model'),"_",NVL(GET_JSON_OBJECT(value,'$.user.web_id'),GET_JSON_OBJECT(value,'$.user.device_id'))) as device_id
--         ,GET_JSON_OBJECT(value,'$.user.user_unique_id') AS login_id 
--         ,GET_JSON_OBJECT(GET_JSON_OBJECT(value,'$.header.custom'),'$.system_name') AS all_platform
--         ,GET_JSON_OBJECT(GET_JSON_OBJECT(value,'$.header.custom'),'$.open_id') AS open_id
--         -- ,GET_JSON_OBJECT(GET_JSON_OBJECT(value,'$.custom'),'$.system_name') AS all_platform
--         ,NVL(GET_JSON_OBJECT(value,'$.user.web_id'),GET_JSON_OBJECT(value,'$.user.device_id')) AS track_signup_original_id 
--         ,GET_JSON_OBJECT(value,'$.params.loc_city_id') as city 
--         ,GET_JSON_OBJECT(value,'$.session_id') as session_id 
--         ,GET_JSON_OBJECT(value,'$.event_name') as event_name 
--         -- ,value
--         -- *
--         FROM    udi.src_emr_events_di
--         WHERE   CONCAT(ys,ms,ds) >= TO_CHAR(DATEADD(TO_DATE('${bizdate}',"yyyymmdd"),-60,'dd'),"yyyymmdd")
--     --    where  ys=2024 and  ms=12 and ds=02 and  hs=14
--         -- AND     to_char(CAST (from_unixtime(cast(cast(GET_JSON_OBJECT(value,'$.local_time_ms') as bigint )/1000 as bigint)) AS DATETIME),"yyyymmdd") = "${bizdate}"    
--         AND     NVL(GET_JSON_OBJECT(value,'$.user.web_id'),GET_JSON_OBJECT(value,'$.user.device_id')) IS NOT NULL 
--         AND     GET_JSON_OBJECT(value,'$.user.user_unique_id') IS NOT NULL 
--         and GET_JSON_OBJECT(GET_JSON_OBJECT(value,'$.header.custom'),'$.system_name') ='海底捞小程序'
--         and  GET_JSON_OBJECT(value,'$.event_name') like '%xcx_pay_result_page%'
--       )

--     select open_id,count(distinct device_id) device_payid_count
--     from device_payid
--     group by open_id having count(distinct device_id)>1