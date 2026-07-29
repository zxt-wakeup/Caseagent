--odps sql 
--********************************************************************--
--创建时间:2025-02-25 17:15:58
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

with black_history as 
(
 SELECT
   mbr_id,
  split(feature,'\\\|')[1]  fr_count,
  split(feature,'\\\|')[2]  ht_count,
  split(feature,'\\\|')[5] today_ht_count,
  split(feature,'\\\|')[4] is_black_device
 
 FROM alg_prd.dwd_anticheat_feature_black_di
 WHERE ds = "${bizdate}"
 AND type = 'black_history' 
),
data_30day AS (
    SELECT 
        mbr_id
        ,MAX(mbr_mobile) as mbr_mobile
        ,INT(SUM(pos_cnt)) as pos_cnt_30day
        ,INT(SUM(if(ds>='${ds_7}' and pos_cnt>0,1,0))) as pos_daycnt_7day
        ,SIZE(ARRAY_DISTINCT(ARRAY_REMOVE(SPLIT(CONCAT_WS(',',COLLECT_LIST(consume_store)),","),""))) as pos_storecnt_30day
        ,SIZE(ARRAY_DISTINCT(ARRAY_REMOVE(SPLIT(CONCAT_WS(',',COLLECT_LIST(consume_city)),","),""))) as pos_citycnt_30day
        ,MAX(if(ds='${bizdate}',in_whitelist,'0')) as in_whitelist
    FROM 
    (
        select
        ds,
        mbr_id,
        ENCRYPT_DECRYPT(feature[1],'decrypt') as mbr_mobile
        ,nvl(feature[3],0) as pos_cnt
        ,nvl(feature[6],"") as consume_store
        ,nvl(feature[7],"") as consume_city
        ,ARRAY_REMOVE(SPLIT(nvl(feature[9],""),","),"") as time_span
        ,nvl(feature[44],0) as in_whitelist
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
    )t GROUP BY mbr_id
),
goods_score as (
    SELECT 
        mbr_id,
        count(distinct order_no) order_no_cnt,
        sum(goods_score) goods_score_sum
    from uds.ads_himall_order_goods_df 
    where ds = '${bizdate}' and DATE_FORMAT(CAST(order_bill_time AS TIMESTAMP), 'yyyyMMdd') >= '${ds_30}'
        AND (UNIX_TIMESTAMP(order_modify_time) - UNIX_TIMESTAMP(order_bill_time)) / 3600 >= 2
        and pay_score>0 and goods_type_name='虚拟卡券' 
        and pay_money=0 and goods_status='已退款' and goods_name like '%车点点%'
    GROUP BY mbr_id
    HAVING goods_score_sum>500
)

SELECT 
    t1.mbr_id,t1.order_no_cnt,t1.goods_score_sum,
    t2.mbr_mobile,t2.pos_cnt_30day,t2.pos_storecnt_30day,t2.pos_citycnt_30day,t2.pos_daycnt_7day,
    t2.in_whitelist,t3.fr_count,t3.ht_count,t3.today_ht_count,t3.is_black_device
FROM  goods_score t1
LEFT JOIN data_30day t2 on t1.mbr_id=t2.mbr_id
LEFT JOIN black_history t3 on t1.mbr_id=t3.mbr_id
WHERE （order_no_cnt>5 and pos_storecnt_30day >=9 and pos_cnt_30day >=9）or (order_no_cnt>3 and pos_storecnt_30day >=9 and pos_cnt_30day >=9 and is_black_device>0)
;

select * 
from udi.ods_himall_order_df
where ds='20250304' 
and TO_CHAR(FROM_UNIXTIME(CAST(create_time / 1000 AS BIGINT)), 'yyyymmdd')>='20250205'
and order_status=5 and pay_status=1 and points_money>0;


SELECT * from uds.ads_himall_order_goods_df where ds = '${bizdate}' ;

SELECT 
    mbr_id,mbr_level_code,reg_time,ENCRYPT_DECRYPT(mbr_mobile,'decrypt') as mbr_mobile,reg_channel
FROM
    cmdm.dim_mbr_basic 
WHERE ds=${bizdate} and ENCRYPT_DECRYPT(mbr_mobile,'decrypt')='18904808678'

SELECT 
    *,(UNIX_TIMESTAMP(order_modify_time) - UNIX_TIMESTAMP(order_bill_time)) time_interval
from uds.ads_himall_order_goods_df 
where ds = '${bizdate}' and DATE_FORMAT(CAST(order_bill_time AS TIMESTAMP), 'yyyyMMdd') >= '${ds_30}'
    AND (UNIX_TIMESTAMP(order_modify_time) - UNIX_TIMESTAMP(order_bill_time)) / 3600 >= 2
    and pay_score>0 and goods_type_name='虚拟卡券' 
    and pay_money=0 and goods_status='已退款' and goods_name like '%车点点%'
ORDER BY goods_score DESC
;

SELECT 
goods_type_name,goods_name,sum(goods_score) goods_score_sum
FROM 
uds.ads_himall_order_goods_df 
where ds = '${bizdate}'
GROUP BY goods_type_name,goods_name

SELECT 
    mbr_id,
    count(distinct order_no) order_no_cnt,
    sum(goods_score) goods_score_sum
from uds.ads_himall_order_goods_df 
where ds = '${bizdate}' and DATE_FORMAT(CAST(order_bill_time AS TIMESTAMP), 'yyyyMMdd') >= '${ds_30}'
    AND (UNIX_TIMESTAMP(order_modify_time) - UNIX_TIMESTAMP(order_bill_time)) / 3600 >= 2
    and pay_score>0 and goods_type_name='虚拟卡券' 
    and pay_money=0 and goods_status='已退款' and goods_name not like '%车点点%'
GROUP BY mbr_id
HAVING goods_score_sum>500;


SELECT 
    mbr_id,
    count(distinct order_no) order_no_cnt,
    sum(goods_score) goods_score_sum
from uds.ads_himall_order_goods_df 
where ds = '${bizdate}' and DATE_FORMAT(CAST(order_bill_time AS TIMESTAMP), 'yyyyMMdd') >= '${ds_30}'
    AND (UNIX_TIMESTAMP(order_modify_time) - UNIX_TIMESTAMP(order_bill_time)) / 3600 >= 2
    and pay_score>0 and goods_type_name='虚拟卡券' 
    and pay_money=0 and goods_status='已退款' and goods_name like '%焰请%'
GROUP BY mbr_id;

select TO_CHAR(DATE_SUB(TO_DATE('20240730', 'yyyymmdd'), 90), 'yyyymmdd')