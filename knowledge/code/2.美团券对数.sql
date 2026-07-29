--odps sql 
--********************************************************************--
--创建时间:2023-07-18 14:56:30
--创建者:临时账户-13 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
SET odps.sql.type.system.odps2 = true
;

SELECT  a.*
        ,b.resp_msg
FROM    (
            SELECT  pos_id
                    ,store_name
                    ,bill_time
            FROM    edw_prd.dwd_trd_pos_bill_di
            WHERE   ds = '20230715'
        ) a
JOIN    (
            SELECT  table_bill_id
                    ,resp_msg
            FROM    udi.ods_pos_pro_pay_detail_df
            WHERE   ds = '20230715'
            AND     pay_type = 'mtPay'
        ) b
ON      a.pos_id = b.table_bill_id
AND     GET_JSON_OBJECT(b.resp_msg,'$.content.dealCouponList') IS NOT NULL
;

SELECT  a.*
        ,b.resp_msg
FROM    (
            SELECT  pos_id
                    ,store_name
                    ,bill_time
            FROM    edw_prd.dwd_trd_pos_bill_di
            WHERE   ds = '20230715'
        ) a
JOIN    (
            SELECT  table_bill_id
                    ,resp_msg
            FROM    udi.ods_pos_pro_pay_detail_df
            WHERE   ds = '20230715'
            AND     pay_type = 'mtPay'
        ) b
ON      a.pos_id = b.table_bill_id
AND     GET_JSON_OBJECT(b.resp_msg,'$.content.dealCouponList') IS NOT NULL
;

SELECT  a.*
        ,b.resp_msg
FROM    (
            SELECT  pos_id
                    ,store_name
                    ,bill_time
            FROM    edw_prd.dwd_trd_pos_bill_di
            WHERE   ds = '20230715'
        ) a
JOIN    (
            SELECT  table_bill_id
                    ,resp_msg
            FROM    udi.ods_pos_pro_pay_detail_df
            WHERE   ds = '20230715'
            AND     pay_type = 'mtPay'
        ) b
ON      a.pos_id = b.table_bill_id
AND     GET_JSON_OBJECT(b.resp_msg,'$.content.dealCouponList') IS NOT NULL
;

SELECT  table_bill_id
        ,ds
        ,resp_msg
FROM    udi.ods_pos_pro_pay_detail_df
WHERE   SUBSTR(ds,1,6) = '202307'
AND     pay_type = 'mtPay'
AND     GET_JSON_OBJECT(resp_msg,'$.content.dealCouponList') IS NOT NULL
;





SELECT  *
FROM    edw_prd.dwd_trd_pos_bill_di
WHERE   ds = '20230715'
AND     store_name LIKE '%上海七十一店%'
AND     SUBSTR(clear_time,1,13) = '2023-07-15 20'
;

-- 5D44556E54874D1D020040FFA6A90000

SELECT  table_bill_id
        ,resp_msg
FROM    udi.ods_pos_pro_pay_detail_df
WHERE   ds >= '20230101'
AND     pay_type = 'mtPay'
AND     table_bill_id LIKE '%5D44556E54874D1D020040FFA6A90000%'
;