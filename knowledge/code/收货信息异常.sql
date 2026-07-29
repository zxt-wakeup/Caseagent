--@exclude_output=alg_prd.dws_anticheat_rule_hi
--@exclude_input=udi.ods_ldhh_ret_order_delivery_df
--@exclude_input=alg_prd.dws_anticheat_blackwhite_list_hi
--@exclude_output=alg_prd.dwd_anticheat_rule_hit_di
--@exclude_input=alg_prd.ads_report_feature_di
--odps sql 
--********************************************************************--
--创建时间:2025-04-23 17:41:18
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
base as (
        
    SELECT t0.mbr_id,mbr_mobile_,t0.order_bill_time,goods_name,receive_name,receive_mobile,receive_address
    FROM 
    (
        SELECT a.*,ENCRYPT_DECRYPT(b.mbr_mobile, 'decrypt') AS mbr_mobile_
            ,TO_CHAR(DATEADD(order_bill_time,-30,'dd'),"yyyymmdd") order_bill_time_30
        from uds.ads_himall_order_goods_df a
        LEFT JOIN cmdm.dim_mbr_basic b
        ON b.ds = MAX_PT('cmdm.dim_mbr_basic') AND b.mbr_id = a.mbr_id
        where a.ds=MAX_PT('uds.ads_himall_order_goods_df')
        and TO_CHAR(order_bill_time,'yyyyMMdd')>= "${ds_30}"
    )t0
    INNER  JOIN 
    (
        SELECT customer_id,id,order_no
        from  
        udi.ods_himall_order_df 
        where ds='${bizdate}'
    )t1 ON t0.order_no=t1.order_no and t0.mbr_id=t1.customer_id
    INNER JOIN 
    (
        SELECT order_id,receive_name,receive_mobile,receive_address
        FROM udi.ods_ldhh_ret_order_delivery_df
        WHERE ds=MAX_PT('udi.ods_ldhh_ret_order_delivery_df')
            and REGEXP_COUNT(receive_address, '1[3-9][0-9]{9}')>0
            and not REGEXP_CONTAINS(receive_address, SUBSTR(receive_mobile,8,4))
            AND case when regexp_extract(receive_address, '1[3-9][0-9]{9}-(\\d{3,5})', 1)!='' then regexp_extract(receive_address, '1[3-9][0-9]{9}-(\\d{3,5})', 1)
                when regexp_extract(receive_address, '分机号\\[?(\\d{3,5})\\]?', 1)!='' then regexp_extract(receive_address, '分机号\\[?(\\d{3,5})\\]?', 1)
                when regexp_extract(receive_address, '\\[(\\d{3,5})\\]', 1)!='' then regexp_extract(receive_address, '\\[(\\d{3,5})\\]', 1)
                when regexp_extract(receive_address, '1[3-9][0-9]{9}转(\\d{3,5})', 1)!='' then regexp_extract(receive_address, '1[3-9][0-9]{9}转(\\d{3,5})', 1)
                when regexp_extract(receive_address, '1[3-9][0-9]{9}转 (\\d{3,5})', 1)!='' then regexp_extract(receive_address, '1[3-9][0-9]{9}转 (\\d{3,5})', 1)
                when regexp_extract(receive_address, '1[3-9][0-9]{9} 转(\\d{3,5})', 1)!='' then regexp_extract(receive_address, '1[3-9][0-9]{9} 转(\\d{3,5})', 1)
                when regexp_extract(receive_address, '1[3-9][0-9]{9}－(\\d{3,5})', 1)!='' then regexp_extract(receive_address, '1[3-9][0-9]{9}－(\\d{3,5})', 1)
                when regexp_extract(receive_address, '\\[配送拨打(\\d{3,5})\\]', 1)!='' then regexp_extract(receive_address, '\\[配送拨打(\\d{3,5})\\]', 1)
                when regexp_extract(receive_address, '【配送拨打(\\d{3,5})\\]', 1)!='' then regexp_extract(receive_address, '【配送拨打(\\d{3,5})\\]', 1)
                when regexp_extract(receive_address, '【(\\d{3,5})\\]', 1)!='' then regexp_extract(receive_address, '【(\\d{3,5})\\]', 1)
                --   when regexp_extract(receive_address, '1[3-9][0-9]{9}\\(\\d+\\)', 1)!='' then regexp_extract(receive_address, '1[3-9][0-9]{9}\\(\\d+\\)', 1)
                when regexp_extract(receive_address, '1[3-9][0-9]{9}（(\\d{2,6})）', 1)!='' then regexp_extract(receive_address, '1[3-9][0-9]{9}（(\\d{2,6})）', 1)
       end is not null
    )t2 ON t1.id=t2.order_id
    LEFT JOIN (
        SELECT
        member_id,
        replace(substr(gmt_create,1,10),'-','') gmt_create_dt
        FROM udi.ods_mbr_member_opt_log_df
        WHERE ds = MAX_PT('udi.ods_mbr_member_opt_log_df')
        and subject='PHONE' 
        and status=0 
        GROUP BY member_id,gmt_create
    )t3 ON t0.mbr_id=t3.member_id and t3.gmt_create_dt>=t0.order_bill_time_30
    INNER JOIN 
    (
        select * from cmdm.dim_mbr_basic
        where ds=MAX_PT('cmdm.dim_mbr_basic') AND mbr_status_code=0
    )t4 ON t0.mbr_id=t4.mbr_id
    WHERE  SUBSTR(mbr_mobile_,8,4)!= SUBSTR(receive_mobile,8,4) and t3.member_id is null
    GROUP BY t0.mbr_id,mbr_mobile_,t0.order_bill_time,goods_name,receive_name,receive_mobile,receive_address
)

INSERT INTO TABLE alg_prd.dws_anticheat_rule_hi PARTITION (type='mbr',ds=${bizdate},hh='24') 
SELECT 
    t1.mbr_id as key,
    '{}' feature,
    'fr100144' as rule_code,
    '收货信息异常' as rule_text,
    TO_JSON(named_struct('mbr_mobile', t2.mbr_mobile,
        'pos_storecnt_30day', pos_storecnt_30day,
        'pos_cnt_30day', pos_cnt_30day, 
        'pos_citycnt_30day',pos_citycnt_30day,
        'is_black_device', is_black_device,
        'goods_name', goods_name,
        'receive_address', receive_address,
        'receive_mobile', receive_mobile,
        'order_bill_time', order_bill_time
        )) rule_feature,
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
WHERE in_whitelist=0 
;