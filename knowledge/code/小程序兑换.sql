--odps sql 
--********************************************************************--
--创建时间:2025-05-21 09:38:21
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
-- 条件：小程序兑换优惠券后当天立即消费+近三十天订单数≥3+近三十天门店数≥3+近三十天城市数≥3
-- +历史冻结次数≥2+历史弹窗次数≥1+黑设备，时间范围5月11日19日即可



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
        a.mbr_id
    FROM 
    (
        SELECT 
        mbr_id,order_bill_time,DATE_FORMAT(CAST(order_bill_time AS TIMESTAMP), 'yyyyMMdd') order_bill_dt
        from uds.ads_himall_order_goods_df 
        where ds=MAX_PT('uds.ads_himall_order_goods_df')
            and DATE_FORMAT(CAST(order_bill_time AS TIMESTAMP), 'yyyyMMdd') >= '20250511'
            and DATE_FORMAT(CAST(order_bill_time AS TIMESTAMP), 'yyyyMMdd') <= '20250521'
            and source='小程序' AND goods_name like '%堂食%'
            AND coupon_status='已核销'
        GROUP BY mbr_id,order_bill_time
    )a 
    -- INNER JOIN 
    -- (select mbr_id,ds from  edw_prd.dwd_trd_pos_bill_di 
    -- where ds >= '20250101' and ds <= '20250521')b 
    -- ON a.mbr_id=b.mbr_id and a.order_bill_dt=b.ds
    GROUP BY a.mbr_id
)

SELECT *
FROM  goods_score t1
LEFT JOIN data_30day t2 on t1.mbr_id=t2.mbr_id
LEFT JOIN black_history t3 on t1.mbr_id=t3.mbr_id
WHERE  pos_storecnt_30day>=3 and pos_citycnt_30day>=3 and pos_cnt_30day>=3 
    and is_black_device=1 and fr_count>2 and ht_count>=1
;

SELECT * 
 from uds.ads_himall_order_goods_df 
        where ds=MAX_PT('uds.ads_himall_order_goods_df')
            and DATE_FORMAT(CAST(order_bill_time AS TIMESTAMP), 'yyyyMMdd') >= '20250511'
            and DATE_FORMAT(CAST(order_bill_time AS TIMESTAMP), 'yyyyMMdd') <= '20250521'
            and mbr_id='n-8294712'

select * from  edw_prd.dwd_trd_pos_bill_di 
    where ds >= '20250511' and ds <= '20250521' and  mbr_id='n-8294712'

SELECT 
*
from uds.ads_himall_order_goods_df 
where ds=MAX_PT('uds.ads_himall_order_goods_df')
    and DATE_FORMAT(CAST(order_bill_time AS TIMESTAMP), 'yyyyMMdd') >= '20250511'
    and DATE_FORMAT(CAST(order_bill_time AS TIMESTAMP), 'yyyyMMdd') <= '20250521'
    and source='小程序' AND goods_name like '%券%'
    AND coupon_status='已核销'