--@exclude_input=udi.ods_ldhh_ret_order_delivery_df
--odps sql 
--********************************************************************--
--创建时间:2026-01-21 17:45:54
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE TABLE alg_prd.ads_alg_anticheat_himall_order_goods_df PARTITION(ds='${bizdate}')
SELECT 
    t0.mbr_id,mbr_mobile_,t0.order_bill_time,
    t0.order_no,
    goods_name,receive_name,receive_mobile,receive_address
    ,concat_ws(',',collect_set(cast(t2.mbr_id  as string))) AS receive_mbr_id
FROM 
(
    SELECT a.*,ENCRYPT_DECRYPT(b.mbr_mobile, 'decrypt') AS mbr_mobile_
    from uds.ads_himall_order_goods_df a
    LEFT JOIN cmdm.dim_mbr_basic b
    ON b.ds = MAX_PT('cmdm.dim_mbr_basic') AND b.mbr_id = a.mbr_id
    where a.ds=MAX_PT('uds.ads_himall_order_goods_df')
     
)t0
INNER JOIN 
(
    SELECT customer_id,id,order_no
    from  
    udi.ods_himall_order_df 
    where ds=MAX_PT('udi.ods_himall_order_df')
)t1 ON t0.order_no=t1.order_no and t0.mbr_id=t1.customer_id
INNER JOIN 
(
    SELECT order_id,receive_name,receive_address,tydc_encrypt_decrypt(phone_encrypt, 'decrypt') receive_mobile,b.mbr_id
    FROM udi.ods_ldhh_ret_order_delivery_df a
    LEFT JOIN cmdm.dim_mbr_basic b
    ON b.ds = MAX_PT('cmdm.dim_mbr_basic') AND b.mbr_status_code=0 AND  ENCRYPT_DECRYPT(b.mbr_mobile, 'decrypt') = tydc_encrypt_decrypt(a.phone_encrypt, 'decrypt')
    WHERE a.ds=MAX_PT('udi.ods_ldhh_ret_order_delivery_df')
)t2 ON t1.id=t2.order_id
GROUP BY t0.mbr_id,mbr_mobile_,t0.order_bill_time,
    t0.order_no,
    goods_name,receive_name,receive_mobile,receive_address
;

-- DROP TABLE ads_alg_anticheat_himall_order_goods_df;
-- CREATE TABLE IF NOT EXISTS ads_alg_anticheat_himall_order_goods_df (
--     mbr_id                  STRING COMMENT '会员ID',
--     mbr_mobile              STRING COMMENT '会员手机号',
--     order_bill_time         DATETIME COMMENT '订单时间',
--     order_id                STRING COMMENT '订单ID',
--     goods_name              STRING COMMENT '商品名称',
--     receive_name            STRING COMMENT '收货人名称',
--     receive_mobile          STRING COMMENT '收货人手机号',
--     receive_address         STRING COMMENT '收货地址',
--     receive_mbr_id          STRING COMMENT '收货人会员id'
-- )
-- COMMENT '商城兑换'
-- PARTITIONED BY (ds STRING COMMENT '日期分区'); 
