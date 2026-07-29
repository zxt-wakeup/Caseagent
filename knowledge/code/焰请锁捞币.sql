--odps sql 
--********************************************************************--
--创建时间:2025-04-01 15:52:54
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
    mbr_id,SUM(goods_score) goods_score_sum
    from uds.ads_himall_order_goods_df 
    where ds = '${bizdate}'
    and DATE_FORMAT(CAST(order_bill_time AS TIMESTAMP), 'yyyyMMdd') >= '${ds_7}'
        and pay_score=4400 and goods_type_name='虚拟卡券' 
        and goods_name like '%焰请%'
    GROUP BY mbr_id
)

SELECT *
FROM  goods_score t1
LEFT JOIN data_30day t2 on t1.mbr_id=t2.mbr_id
LEFT JOIN black_history t3 on t1.mbr_id=t3.mbr_id
WHERE  pos_storecnt_30day>4 and pos_citycnt_30day>3 and pos_cnt_30day>4 and is_black_device=1
;

n-129800744244064

SELECT 
    *
    from uds.ads_himall_order_goods_df 
    where ds = '${bizdate}'
    and DATE_FORMAT(CAST(order_bill_time AS TIMESTAMP), 'yyyyMMdd') >= '${ds_7}'
        and pay_score=4400 and goods_type_name='虚拟卡券' 
        and goods_name like '%焰请%' and mbr_id='n-129800744244064'
