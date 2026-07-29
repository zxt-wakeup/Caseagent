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
--odps sql 
--********************************************************************--
--author:王旭-数据
--create time:2024-10-25 17:26:15
--********************************************************************--
--odps sql 
--********************************************************************--
--author:王旭-数据
--create time:2024-10-12 19:08:27
--********************************************************************--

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
 WHERE ds =MAX_PT('alg_prd.dws_anticheat_rule_model_di')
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
      ,INT(SUM(if(ds='${bizdate}',score_cnt,0))) as score_cnt_1day
    --   ,INT(SUM(if(ds>='${ds_7}',score_cnt,0))) as score_cnt_7day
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
      sum(case when type='8' then  1 else 0 end ) htcount,
      sum(case when type='7' then  1 else 0 end ) frcount,
    --   concat_ws('_',COLLECT_list(case when code LIKE '%fr%' then cast(datediff(expire_time,gmt_create,'dd')+1 as varchar(255))end )) set_frday ,
      sum(case when type='8' then 1 end) dr_days
    --   sum( case when  datediff(expire_time,gmt_create,'dd')+1>300 and  datediff(expire_time,gmt_create,'dd')+1<400 then 1 else 0 end  ) 360time
    
       FROM    alg_prd.ads_alg_anticheat_crm_black_record_df a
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
                
                FROM   alg_prd.ads_alg_anticheat_crm_black_record_df  a--冻结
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
rlst as 
(
    select 
    a.mbr_id,
 a.mbr_mobile,
 case when a.是否异常号段='非异常' then 0 else 1 end  is_xuni_mobile,
 a.reg_time	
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
, nvl(是否黑设备,0) is_black_device
,case when  k.mbr_id is null then 0 else 1 end  is_model_30
from 
mbr_basic a 
 join       
day_feature  f 
-- join  paihao b  
on a.mbr_id=f.mbr_id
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
)

insert OVERWRITE table alg_prd.dwd_anticheat_feature_label_di
PARTITION  (ds=${bizdate},type='label_out')

select 
 mbr_id
    ,CONCAT_WS("|",
mbr_mobile,--1
is_xuni_mobile,--2
reg_time,--3
app_pnp_name,--4
mbr_discnt_name,--5
is_change_name,	--6
days_develop,	--7
pos_30,--8
is_model_1,--9
htcount,--10
frcount,--11
is_blackhistory,--12
is_change_mobile,--13
is_freeze,--14
is_black_mobile,--15
is_black_device,--16
is_model_30--17
)
,"0" AS code
,"" AS rule_code
from  rlst
where  
is_xuni_mobile>0 or
is_change_name<0 or
pos_30>0 or
is_model_1>0 or
htcount>0 or
frcount>0 or
is_blackhistory>0 or
is_change_mobile>0 or
is_freeze>0 or
is_black_mobile>0 or
is_black_device>0 or
is_model_30>0 

-- CREATE TABLE IF NOT EXISTS alg_prd_dev.dwd_anticheat_feature_label_di(
-- 	 mbr_id STRING COMMENT '会员id',
-- 	 feature STRING COMMENT '特征数据',
-- 	 code STRING COMMENT '检测结果',
-- 	 rule_code STRING COMMENT '策略码'
	 
-- )PARTITIONED BY (ds STRING,type STRING) 



