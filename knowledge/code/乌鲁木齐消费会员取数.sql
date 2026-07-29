--odps sql 
--********************************************************************--
--创建时间:2024-12-09 14:00:46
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
--author:王旭-数据
--create time:2024-10-12 16:21:38
--********************************************************************--
---------------------使用黑产权益得--------
with paihao as  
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
 WHERE ds >= 20241001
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
      mbr_id --1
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
    left join history_rule_stat ON a.mbr_id = history_rule_stat.mbr_id
    left join mall_new  on a.mbr_id=mall_new.mbr_id
    left join model_key  on a.mbr_id=model_key.mbr_id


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
--                         and ENCRYPT_DECRYPT(mbr_mobile,'decrypt')  in(
--                              '18651988932',
-- '18305187635',
-- '15680250506',
-- '15951800906',
-- '15735214027'

--                             )
                        -- and  mbr_level_name='黑海'
                        group by    a.mbr_id,
                        mbr_level_name,ENCRYPT_DECRYPT(mbr_mobile,'decrypt') ,
                        reg_time
                        ,app_pnp_name ,mbr_discnt_name
                        ,case when app_pnp_name like '捞粉儿%' or app_pnp_name like 'AUTO%' then '会员昵称未修改' else '修改' end
        ) 

, pos_detail as 
(
SELECT  a.mbr_id 
        -- ,IF(ISDATE(open_time,"yyyy-mm-dd hh:mi:ss")AND ISDATE(bill_time,"yyyy-mm-dd hh:mi:ss"),
        --    DATEDIFF(TO_DATE(bill_time,"yyyy-mm-dd hh:mi:ss"),TO_DATE(open_time,"yyyy-mm-dd hh:mi:ss"),"mi"),-1) AS dining_time
FROM    edw_prd.dwd_trd_pos_bill_di a
LEFT JOIN cmdm.dim_mbr_basic b
ON      a.mbr_id = b.mbr_id
AND     b.ds = MAX_PT('cmdm.dim_mbr_basic')
inner join
 (
     select  
     store_code
    from 
    cmdm.dim_pub_store_basic
    where ds =MAX_PT('cmdm.dim_pub_store_basic')
    and store_type='大陆'
) c 
on a.store_code=c.store_code

-- 改时间
WHERE   a.ds >= 20241206
-- AND     a.ds <= 20240430
-- AND     busi_date <= '2024-04-30 23:59:59'
-- AND     busi_date >= '2024-04-24 00:00:00'
AND     a.mbr_id IS NOT NULL
and store_name='乌鲁木齐一店'
group by  a.mbr_id 
-- and  pos_id='62F9A3028D02B41503448EDF9B680000'
-- LIMIT   100
)  

select 
a.*,
f.*,
htcount 历史弹窗次数,
frcount 历史冻结次数,
 case when htcount>=3 or frcount>=1 then '有黑历史封禁一次或者弹窗3次' else '其他' end  是否黑历史 ,
 case when  c.member_id is null then '未换绑手机号' else '近一个月换绑手机' end 是否换绑,
case when  d.member_id is null then '未冻结' else '冻结中' end 是否冻结中
,是否黑手机
, 是否黑设备
,case when  k.mbr_id is null then '无' else '命中模型' end  是否命中模型
from 
mbr_basic a 
left join       
day_feature  f 

on a.mbr_id=f.mbr_id
join  pos_detail 
on a.mbr_id=pos_detail.mbr_id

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