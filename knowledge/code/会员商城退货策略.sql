--@exclude_output=alg_prd.dws_anticheat_rule_hi
--@exclude_input=alg_prd.dws_anticheat_blackwhite_list_hi
--@exclude_output=alg_prd.dwd_anticheat_rule_hit_di
--odps sql 
--********************************************************************--
--创建时间:2025-04-24 18:47:46
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--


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
base as (
    SELECT 
    mbr_id,COUNT(DISTINCT order_no) order_cnt
    from uds.ads_himall_order_goods_df 
    where ds = '${bizdate}'
    and DATE_FORMAT(CAST(order_bill_time AS TIMESTAMP), 'yyyyMMdd') >= '${ds_30}'
        and goods_status='已退款' 
    GROUP BY mbr_id
)


INSERT INTO TABLE alg_prd.dws_anticheat_rule_hi PARTITION (type='mbr',ds=${bizdate},hh='24') 
SELECT 
    t1.mbr_id as key,
    '{}' feature,
    'fr100141' as rule_code,
    '会员商城退货策略' as rule_text,
    TO_JSON(named_struct('mbr_mobile', t2.mbr_mobile,
        'pos_storecnt_30day', pos_storecnt_30day,
        'pos_cnt_30day', pos_cnt_30day, 
        'pos_citycnt_30day',pos_citycnt_30day,
        'is_black_device', is_black_device,
        'order_cnt', order_cnt)) rule_feature,
    '0' execute_code,
    '' execute_msg
   FROM  base t1
LEFT JOIN data_30day t2 on t1.mbr_id=t2.mbr_id
LEFT JOIN black_history t3 on t1.mbr_id=t3.mbr_id
left anti join (
    select mbr_mobile
    from alg_prd.dws_anticheat_blackwhite_list_hi 
    where type='white' and hh in ('white_list', 'white_list_highpro') 
        and ds=${bizdate}
    group by mbr_mobile
    union 
    select 
    mbr_mobile
    from  alg_prd.dws_anticheat_blackwhite_list_hi
    where type = "white" 
    and ds=${bizdate}
    and  hh = "white_list_temporary"
    and expire_time>=CURRENT_TIMESTAMP()
    group by mbr_mobile
)t4 on t2.mbr_mobile=t4.mbr_mobile
WHERE in_whitelist=0 and order_cnt>=8 and pos_storecnt_30day>=6 
    and pos_cnt_30day>=8 and pos_citycnt_30day>2
;

