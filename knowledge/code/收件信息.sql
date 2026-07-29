--odps sql 
--********************************************************************--
--创建时间:2025-06-24 13:39:51
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


SELECT *
FROM udi.ods_ldhh_ret_order_delivery_df
WHERE ds=MAX_PT('udi.ods_ldhh_ret_order_delivery_df')
mbr_id in (
    'n-138286985080128',
    'n-138464628661664',
    'n-138468966728032',
    'n-138469015525728',
    'n-138647588864320',
    'n-139351060428096',
    'n-139527278798464',
    'n-139527355875648',
    'n-140326236522304',
    'n-140326286220672',
    'n-140326337351968',
    'n-140504074340736',
    'n-141033360678176',
    'n-141033406653856',
    'n-141033455205760',
    'n-141033501196096',
    'n-141033563018080',
    'n-141201752302432',
    'n-141201800982848',
    'n-141318835110208',
    'n-14136466',
    'n-143155423032960',
    'n-143157818755392',
    'n-143510502941280'
)

SELECT *
from udi.ods_himall_order_df
where ds=MAX_PT('udi.ods_himall_order_df')
AND customer_id='n-143510502941280'

SELECT *
from uds.ads_himall_order_goods_df 
where ds=MAX_PT('uds.ads_himall_order_goods_df')
 and mbr_id='n-143510502941280'

SELECT *
FROM udi.ods_ldhh_ret_order_delivery_df
WHERE ds=MAX_PT('udi.ods_ldhh_ret_order_delivery_df')
 and order_id='E794A3FE43C7486BAFEEDCC1EAFBB76E'


SELECT mbr_id,mbr_mobile_,t0.order_bill_time,goods_name,receive_name,receive_mobile,receive_address
FROM 
(
    SELECT a.*,ENCRYPT_DECRYPT(b.mbr_mobile, 'decrypt') AS mbr_mobile_
    from uds.ads_himall_order_goods_df a
    LEFT JOIN cmdm.dim_mbr_basic b
    ON b.ds = MAX_PT('cmdm.dim_mbr_basic') AND b.mbr_id = a.mbr_id
    where a.ds=MAX_PT('uds.ads_himall_order_goods_df')
    and TO_CHAR(order_bill_time,'yyyyMMdd')>='20250501'
)t0
INNER  JOIN 
(
    SELECT customer_id,id,order_no
    from  
    udi.ods_himall_order_df 
    where ds=MAX_PT('udi.ods_himall_order_df ')
)t1 ON t0.order_no=t1.order_no and t0.mbr_id=t1.customer_id
INNER JOIN 
(
    SELECT order_id,receive_name,receive_mobile,receive_address,tydc_encrypt_decrypt(phone_encrypt, 'decrypt')
    FROM udi.ods_ldhh_ret_order_delivery_df
    WHERE ds=MAX_PT('udi.ods_ldhh_ret_order_delivery_df')
        and receive_address LIKE '%建业春天里%'
        
)t2 ON t1.id=t2.order_id

