--odps sql 
--********************************************************************--
--创建时间:2026-01-05 10:34:07
--创建者:冯毅-杜娅丽组 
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
--创建时间:2025-11-10 09:47:59
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

select count(1) from fy_003

SELECT *
FROM udi.ods_ldhh_ret_order_delivery_df
WHERE ds=MAX_PT('udi.ods_ldhh_ret_order_delivery_df');

SELECT 
    a.*,
    b.*
FROM (
    SELECT  mbr_id,
        store_name 门店名称,
        bill_no 订单号,
        table_no 桌台号,
        bill_time 结账时间,
        bill_origin_money 账单原始金额,	
        actual_bill_money 实际收入, --实际收入实际收入_账单应付款-赠卡金额-积分抵现金-现金券金额),
        reduce_money 优惠金额
    FROM    edw_prd.dwd_trd_pos_bill_di
    WHERE   ds >= 20230101
    AND     mbr_id in (
        'n-157477432342688',
        'n-152712936475584',
        'n-150234385469568',
        'n-141208785496480',
        'n-127496573709600',
        'n-153647632077312',
        'n-93691652180672',
        'n-157397918718784',
        'n-150134748514688'
    )
)a 
LEFT JOIN 
(
    select 
    customer_key,login_time,login_terminal,bill_no,store_name
    from
    alg_prd.ads_anticheat_cust_info_collection_di
    where ds>'20230101'
    GROUP BY customer_key,login_time,login_terminal,bill_no,store_name
)b on a.门店名称=b.store_name and a.订单号=b.bill_no 




SELECT mbr_id 会员ID,
    t0.order_bill_time 下单日期,
    t0.order_no 订单号,
    receive_name 收货人,
    receive_mobile 收货手机号,
    receive_address 收货地址
FROM 
(
    SELECT a.*,mbr_mobile_
    from fy_003 b
    LEFT JOIN uds.ads_himall_order_goods_df a
    ON b.mbr_id = a.mbr_id
    where a.ds=MAX_PT('uds.ads_himall_order_goods_df')
     
)t0
INNER  JOIN 
(
    SELECT customer_id,id,order_no
    from  
    udi.ods_himall_order_df 
    where ds=MAX_PT('udi.ods_himall_order_df')
)t1 ON t0.order_no=t1.order_no and t0.mbr_id=t1.customer_id
INNER JOIN 
(
    SELECT order_id,receive_name,receive_address,
    tydc_encrypt_decrypt(phone_encrypt, 'decrypt') receive_mobile
    FROM udi.ods_ldhh_ret_order_delivery_df
    WHERE ds=MAX_PT('udi.ods_ldhh_ret_order_delivery_df')
        
)t2 ON t1.id=t2.order_id

CREATE TABLE fy_003 LIFECYCLE 10 AS 
SELECT a.mbr_id,ENCRYPT_DECRYPT(a.mbr_mobile, 'decrypt') AS mbr_mobile_
from cmdm.dim_mbr_basic a
WHERE  a.ds = MAX_PT('cmdm.dim_mbr_basic') and a.mbr_id in
        ('n-66197695777184',
    'n-104823373840000',
    'n-73539468899680',
    'n-103065832897152',
    'n-70938062990720',
    'n-158283563513824',
    'n-158625069135456',
    'n-157302134408672',
    'n-71040139019680',
    'n-157580534081120',
    'n-158109459259520',
    'n-70423345025696',
    'n-69620505517184',
    'n-157397918718784',
    'n-157477432342688',
    'n-71337863100064',
    'n-69623910145664',
    'n-90405326089920',
    'n-103934255070624',
    'n-74050257606048',
    'n-158283686939680',
    'n-73517027284800',
    'n-81642970167136',
    'n-70880203015520',
    'n-157299433695712',
    'n-74071651700096',
    'n-132633554351808',
    'n-151084161134240',
    'n-146609891132832',
    'n-153940342804608',
    'n-111122461323104',
    'n-150839668595040',
    'n-146873630299808',
    'n-149791119689984',
    'n-151461156514080',
    'n-71051347101024',
    'n-145455073594784',
    'n-150323902744992',
    'n-151471832400864',
    'n-152981699505728',
    'n-153057921067808',
    'n-151905606970688',
    'n-150144376873984',
    'n-149992130883296',
    'n-75096179352192',
    'n-151910791729088',
    'n-151041675027968',
    'n-73973207250240',
    'n-152435310227776',
    'n-151474429852832',
    'n-152075298668064',
    'n-74057578909056',
    'n-72259388448384',
    'n-152706924591776',
    'n-84101916079072',
    'n-152981880990176',
    'n-71337778557760',
    'n-150934894202816',
    'n-71112206587296',
    'n-152075528167520',
    'n-72369086322048',
    'n-149877173540864',
    'n-146074155336352',
    'n-151471945586048',
    'n-101875274342080',
    'n-149880625212480',
    'n-150686803680000',
    'n-151197885805312',
    'n-72369032762976',
    'n-150686915123264',
    'n-145015094043232',
    'n-151041525296864',
    'n-150578739504096',
    'n-150578034217120',
    'n-150578856935968',
    'n-132691315153312',
    'n-150134748514688',
    'n-150134683499136',
    'n-75035214033536',
    'n-104206793436544',
    'n-66092025963200',
    'n-145893579701984',
    'n-146561951399552',
    'n-85281810345664',
    'n-149019477222464',
    'n-146436486328672',
    'n-148818085221664',
    'n-145360679305024',
    'n-112357461929824',
    'n-70331482204000',
    'n-81994473728864',
    'n-82024637738656',
    'n-84041868546720',
    'n-65676113917568',
    'n-147491067125024',
    'n-145455085591168',
    'n-149019256935424',
    'n-149098365411520',
    'n-146264761158304',
    'n-70331609201952',
    'n-144388903551392',
    'n-69622235249984',
    'n-84033706544416',
    'n-66795735494272',
    'n-146875430096576',
    'n-146074018790688',
    'n-73800882795168',
    'n-146605209973408',
    'n-144388660040512',
    'n-143510502941280',
    'n-138724132309376',
    'n-134487703949632',
    'n-140138706226816',
    'n-66895243',
    'n-141208785496480',
    'n-142527328723296',
    'n-109433210927424',
    'n-141284914378016',
    'n-138646086656480',
    'n-140328218661824',
    'n-132265624198464',
    'n-93691652180672',
    'n-128217251720032',
    'n-127496573709600',
    'n-126687902912160',
    'n-124864082462336',
    'n-124863891964608',
    'n-52161037',
    'n-75982854312224',
    'n-78038427456896',
    'n-98296580496064',
    '1-18626296393'
    )



SELECT mbr_id,mbr_mobile_,t0.order_bill_time,goods_name,receive_name,receive_mobile,receive_address
FROM 
(
    SELECT a.*,ENCRYPT_DECRYPT(b.mbr_mobile, 'decrypt') AS mbr_mobile_
    from uds.ads_himall_order_goods_df a
    LEFT JOIN cmdm.dim_mbr_basic b
    ON b.ds = MAX_PT('cmdm.dim_mbr_basic') AND b.mbr_id = a.mbr_id
    where a.ds=MAX_PT('uds.ads_himall_order_goods_df')
     
)t0
INNER  JOIN 
(
    SELECT customer_id,id,order_no
    from  
    udi.ods_himall_order_df 
    where ds=MAX_PT('udi.ods_himall_order_df')
)t1 ON t0.order_no=t1.order_no and t0.mbr_id=t1.customer_id
INNER JOIN 
(
    SELECT order_id,receive_name,receive_address,tydc_encrypt_decrypt(phone_encrypt, 'decrypt') receive_mobile
    FROM udi.ods_ldhh_ret_order_delivery_df
    WHERE ds=MAX_PT('udi.ods_ldhh_ret_order_delivery_df')
        
)t2 ON t1.id=t2.order_id
WHERE mbr_mobile_ in (
        '18377328530',
        '13737331923',
        '19580790235',
        '16544603980',
        '18169695512',
        '18172687209',
        '18276631917',
        '16752326628',
        '16747318601',
        '16675831232',
        '18207739242'
    ) OR receive_mobile in (
        '18377328530',
        '13737331923',
        '19580790235',
        '16544603980',
        '18169695512',
        '18172687209',
        '18276631917',
        '16752326628',
        '16747318601',
        '16675831232',
        '18207739242'
    )