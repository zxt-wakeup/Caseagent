--odps sql 
--********************************************************************--
--创建时间:2023-06-25 10:49:48
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
--满足条件的会员
WITH mbr AS (
            SELECT 
            a.mbr_id
            ,b.mbr_level_name
            ,a.bill_time
            ,b.reg_time
            FROM 
            (
            SELECT 
            mbr_id
            ,bill_time
            FROM 
            (
            SELECT  
            mbr_id
            ,pos_id
            ,bill_time
            ,ROW_NUMBER() OVER(PARTITION BY mbr_id ORDER BY bill_time) AS rn  
            FROM    edw_prd.dwd_trd_pos_bill_di
            WHERE   
            SUBSTR(ds,1,6) BETWEEN '202301' AND '202306'
            AND pay_status = '2'
            AND store_type = '大陆'
            AND mbr_id IS NOT NULL
            ) 
            WHERE rn = 1
            ) a 
            JOIN
            (
            SELECT  mbr_id
                    ,mbr_level_name
                    ,reg_time
            FROM    cmdm.dim_mbr_basic
            WHERE   ds = '20230624'
            and     mbr_status_code = '0'
            ) b  
            ON a.mbr_id = b.mbr_id
            WHERE DATEDIFF(a.bill_time,b.reg_time,'mm')>=6

)
--使用抖音优惠券的
, quan AS 
(
        SELECT  
        a.mbr_id
        ,a.check_code
        FROM 
        (
SELECT 
mbr_id,check_code,activity_id,remark,benefit_type,is_hx,verifi_time
FROM    edw_prd.dwd_mbr_coupon_record_df  --券核销明细（一单一会员使用多个优惠券，只留下这一订单这一会员）去重逻辑，同一订单，同一mbr_id，是否使用优惠券, 不为空的就使用优惠券
WHERE   ds = MAX_PT("edw_prd.dwd_mbr_coupon_record_df")
) a
LEFT JOIN 
(
    select 
    id,right_channel
    FROM 
    udi.ods_marketing_activity_df
    WHERE ds = MAX_PT("udi.ods_marketing_activity_df")
)  b  
ON a.activity_id = b.id
WHERE 
(a.remark like '%抖音%' or b.right_channel = 159)
AND     a.benefit_type = '0'
AND     a.is_hx = 'Y'
AND     cast(verifi_time AS STRING ) BETWEEN '2023-01-01 00:00:00' AND '2023-06-31 23:59:59' 
)



--1未优惠订单数
SELECT 
mbr_level_name,COUNT (a.mbr_id )/COUNT (DISTINCT a.mbr_id) AS pos_cnt
FROM    (
            SELECT  
            mbr_id
            ,pos_id
            ,bill_time
            ,SUBSTR(ds,1,6) AS ds 
            FROM   edw_prd.dwd_trd_pos_bill_di
            WHERE   
            SUBSTR(ds,1,6) BETWEEN '202301' AND '202306'
            AND pay_status = '2'
            AND store_type = '大陆'
            AND mbr_id IS NOT NULL
        ) a
JOIN    (
            SELECT  mbr_id
                    ,mbr_level_name
            FROM    cmdm.dim_mbr_basic
            WHERE   ds = '20230624'
            and     mbr_status_code = '0'
        ) b
ON      a.mbr_id = b.mbr_id
LEFT JOIN   quan c 
ON      a.mbr_id = c.mbr_id
AND     a.pos_id = c.check_code
WHERE c.mbr_id IS NULL AND c.check_code IS NULL
AND a.mbr_id IN  ( SELECT mbr_id  FROM mbr)
GROUP BY mbr_level_name
ORDER BY mbr_level_name




--2券明细
SELECT 
TO_CHAR(verifi_time,'yyyymm') AS ds
,'抖音' AS channl
,a.template_id
,a.benefit_name
,COUNT(*) AS sale_cnt
,b.pay_amount
FROM 
(
SELECT 
remark,benefit_type,is_hx,verifi_time,template_id,benefit_name
FROM    edw_prd.dwd_mbr_coupon_record_df  --券核销明细（一单一会员使用多个优惠券，只留下这一订单这一会员）去重逻辑，同一订单，同一mbr_id，是否使用优惠券, 不为空的就使用优惠券
WHERE   ds = MAX_PT("edw_prd.dwd_mbr_coupon_record_df")
AND     remark like '%抖音%'
AND     benefit_type = '0'
AND     is_hx = 'Y'
AND     cast(verifi_time AS STRING ) BETWEEN '2023-01-01 00:00:00' AND '2023-06-31 23:59:59' 
) a 
LEFT JOIN 
(


SELECT 
template_id,MAX(pay_amount) AS pay_amount
FROM (
            SELECT  coupon_code
                    ,coupon_name
                    ,coupon_amount --原价
                    ,pay_amount --售价
                    ,discount_amount --优惠
                    ,table_bill_id
                    ,shop_id
            FROM    udi.ods_pos_pro_gf_coupon_operation_df
            WHERE   ds = MAX_PT('udi.ods_pos_pro_gf_coupon_operation_df')
            AND     dr = 'N'
            AND     source = '159' --抖音渠道
        ) coupon_operation --这个表是非手动核销的所有券码
JOIN    (
            SELECT  code
                    ,template_id
                    ,uid
                    ,create_time AS sent_time
                    ,note
                    ,template_name
            FROM    udi.ods_marketing_coupon_df --发券表，取券发给了哪个会员
            WHERE   ds = '${bizdate}'
            AND     status <> 10
            AND     country = 'CN'
        ) coupon
ON      coupon_operation.coupon_code = coupon.code
GROUP BY template_id,pay_amount


) b  
ON a.template_id = b.template_id
GROUP BY 
TO_CHAR(verifi_time,'yyyymm')
,a.template_id
,a.benefit_name
,b.pay_amount
ORDER BY TO_CHAR(verifi_time,'yyyymm')



































SELECT 
TO_CHAR(busi_date,'yyyymm') AS ds
,channl
,a.template_id
,b.benefit_name --券描述
,SUM(oupon_num)  AS sale_cnt
,price
FROM 
(
------------------------------------------抖音逻辑
SELECT  UUID() AS data_id -- 数据ID
        ,'${bizdate}' AS adb_time
        ,GETDATE() AS etl_time
        ,coupon_t.busi_date --核销日期
        -- ,t_store.store_code              --核销门店编码
        ,coupon_t.store_name --核销门店
        ,"抖音" AS channl --渠道名称
        ,coupon_t.coupon_name --券类型
        ,coupon_t.template_name --券模版名称
        ,coupon_t.template_id --模版ID
        ,CAST(coupon_t.pay_amount AS DOUBLE) AS price --售价
        ,CAST(coupon_t.coupon_amount AS DOUBLE) AS origin_price --原价
        ,COUNT(coupon_t.coupon_code) AS coupon_num --核销量
        ,COUNT(DISTINCT coupon_t.pos_id) AS bill_num --核销桌数
        ,COUNT(DISTINCT coupon_t.mbr_id) mbr_num --核销用户数
        ,COUNT(DISTINCT CASE WHEN (mbr_bill.mbr_id IS NULL AND coupon_t.mbr_id IS NOT NULL) OR (mbr_bill.mbr_id IS NOT NULL AND dinner_num_td = '1' AND REPLACE(SUBSTR(last_bill_time,1,10),'-','') = '${bizdate}') THEN coupon_t.mbr_id ELSE NULL END) new_mbr_num -- 1.以防万一，进店消费时，没有登陆会员;2.确认会员就消费过一次且消费时间为当天 3.如果历史消费过，标志0,新会员，标志1
        ,COUNT(DISTINCT CASE WHEN mbr_bill.mbr_id IS NOT NULL AND coupon_t.mbr_id IS NOT NULL AND REPLACE(SUBSTR(last_bill_time,1,10),'-','') < TO_CHAR(DATE_ADD(TO_DATE(${bizdate},'yyyymmdd'),-90),'yyyymmdd') THEN coupon_t.mbr_id ELSE NULL END) mbr90_num --如果90天内消费过，标志0,未消费，标志1
        ,SUM(coupon_t.actual_bill_money) AS actual_bill_money --账单实付
        ,CAST(IF((SUM(coupon_t.actual_bill_money) - (
                    COUNT(coupon_t.coupon_code) * coupon_t.pay_amount
        )) < 0,0,SUM(coupon_t.actual_bill_money) - (
                    COUNT(coupon_t.coupon_code) * coupon_t.pay_amount
        )) AS DOUBLE) AS other_money --额外引流门店金额
        ,busi_date
FROM    (
            SELECT  t_store.store_code --核销门店编码
                    ,t_store.store_name --核销门店
                    -- ,t_pos.busi_date                
                    ,SUBSTR(REPLACE(t_pos.busi_date,'-',''),1,8) AS busi_date --核销日期
                    ,coupon.template_id --模版ID
                    ,coupon.template_name --券模版名称
                    ,coupon_operation.coupon_code --券码
                    ,coupon_operation.coupon_name --券类型
                    ,coupon_operation.coupon_amount --原价
                    ,coupon_operation.pay_amount --售价
                    ,coupon.uid AS mbr_id --会员ID
                    ,t_pos.id AS pos_id --pos ID
                    ,t_pos.bill_no AS bill_no --pos账单编号
                    ,CAST(NVL(t_pos.account_money,'0') AS DOUBLE) - CAST(NVL(t_pos.gift_card_money,'0') AS DOUBLE) - CAST(NVL(t_pos.points_money,'0') AS DOUBLE) - CAST(NVL(t_pos.coupon_money,'0') AS DOUBLE) AS actual_bill_money --账单实际收入
            FROM    (
                        SELECT  coupon_code
                                ,coupon_name
                                ,coupon_amount --原价
                                ,pay_amount --售价
                                ,discount_amount --优惠
                                ,table_bill_id
                                ,shop_id
                        FROM    udi.ods_pos_pro_gf_coupon_operation_df
                        WHERE   ds = MAX_PT('udi.ods_pos_pro_gf_coupon_operation_df')
                        AND     dr = 'N'
                        AND     source = '159' --抖音渠道
                    ) coupon_operation --这个表是非手动核销的所有券码
            JOIN    (
                        SELECT  code
                                ,template_id
                                ,uid
                                ,create_time AS sent_time
                                ,note
                                ,template_name
                        FROM    udi.ods_marketing_coupon_df --发券表，取券发给了哪个会员
                        WHERE   ds = '${bizdate}'
                        AND     status <> 10
                        AND     country = 'CN'
                    ) coupon
            ON      coupon_operation.coupon_code = coupon.code
            LEFT JOIN   (
                            SELECT  *
                            FROM    udi.ods_pos_pro_table_bill_df
                            WHERE   ds = MAX_PT('udi.ods_pos_pro_table_bill_df')
                            AND     (
                                        is_aa IS NULL
                                        OR      is_aa = ''
                                        OR      (
                                                    is_aa = 'Y'
                                                    AND     parent_id IS NULL
                                        )
                                        OR      (
                                                    is_aa = 'Y'
                                                    AND     parent_id = ''
                                        )
                            ) -- 对并台和AA账单进行兼容 
                            AND     ds = TO_CHAR(DATEADD(GETDATE(),-1,'dd'),'yyyymmdd') -- 获取最新分区数据
                            AND     dr = 'N'
                            AND     LENGTH(busi_date) > 0
                        ) t_pos
            ON      coupon_operation.table_bill_id = t_pos.id
            LEFT JOIN   (
                            SELECT  store_code
                                    ,store_name
                                    ,store_nickname
                                    ,pos_store_id
                                    ,store_type
                                    ,country_name
                            FROM    cmdm.dim_pub_store_basic_simple
                            WHERE   ds = '${bizdate}'
                        ) t_store
            ON      coupon_operation.shop_id = t_store.pos_store_id
            WHERE   SUBSTR(REPLACE(t_pos.busi_date,'-',''),1,8) = '${bizdate}'
        ) coupon_t
LEFT JOIN   (
                SELECT  mbr_id
                        ,last_bill_time
                        ,dinner_num_td
                FROM    edw_prd.dws_mbr_bill_df
                WHERE   ds = '${bizdate}'
            ) mbr_bill
ON      coupon_t.mbr_id = mbr_bill.mbr_id
GROUP BY coupon_t.busi_date --核销日期
-- ,t_store.store_code                      --核销门店编码
         ,coupon_t.store_name --核销门店
         ,"抖音" --渠道名称
         ,coupon_t.coupon_name --券类型
         ,coupon_t.template_name --券模版名称
         ,coupon_t.template_id --模版ID
         ,coupon_t.pay_amount --售价
         ,coupon_t.coupon_amount --原价
) a 
LEFT JOIN 
(
SELECT 
remark,benefit_type,is_hx,verifi_time,template_id,benefit_name
FROM    edw_prd.dwd_mbr_coupon_record_df  --券核销明细（一单一会员使用多个优惠券，只留下这一订单这一会员）去重逻辑，同一订单，同一mbr_id，是否使用优惠券, 不为空的就使用优惠券
WHERE   ds = MAX_PT("edw_prd.dwd_mbr_coupon_record_df")
AND     remark like '%抖音%'
AND     benefit_type = '0'
AND     is_hx = 'Y'
AND     cast(verifi_time AS STRING ) BETWEEN '2023-01-01 00:00:00' AND '2023-06-31 23:59:59' 
) b  
ON a.template_id = b.template_id
WHERE TO_CHAR(busi_date,'yyyymm') BETWEEN '202301' AND '202306'
GROUP BY 
TO_CHAR(busi_date,'yyyymm')
,channl
,a.template_id
,b.benefit_name 
,price