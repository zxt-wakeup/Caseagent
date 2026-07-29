--odps sql 
--********************************************************************--
--创建时间:2023-07-03 13:50:50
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

-- 源表
ads_mbr_tripartite_coupon_di
uds.ads_mbr_tripartite_coupon_di



-- 美团接口返回数据存表（有问题就是这张表）：
pro_pay_detail
udi.ods_pos_pro_pay_detail_df

-- select * from udi.ods_pos_pro_pay_detail_df where ds=20230619 and pay_type='mtPay' limit 10;

-- #从ODPS读取从美团接口返回的数据
SELECT pos_id,store_name,bill_time
FROM edw_prd.dwd_trd_pos_bill_di 
WHERE ds=20230618
;



select bill.busi_date               --订单日期
     , bill.store_name              --门店名称
     , bill.pos_id                  --账单ID
     , b.dealId                     --券模版id
     , b.dealValue AS actual_price  --原价
     , b.dealPrice AS account_money --售价
     , b.pay_way_name               --支付渠道
     , bill.mbr_id                  --会员id
     , bill.busi_table_cou          --核销桌数
     , bill.actual_bill_money       --实际收入
     , b.sum_quan                   --核销券
     , b.typee                      --券名称
FROM (SELECT *
      FROM edw_prd.dwd_trd_pos_bill_di
      WHERE ds = '20230715'
        AND pay_status = '2') bill
         inner JOIN (SELECT table_bill_id
                          , SIZE(SPLIT(GET_JSON_OBJECT(resp_msg, "$.content.dealCouponAmountDetailList"),
                                       '},{'))                                                         AS sum_quan  --核销券数量
                          , GET_JSON_OBJECT(resp_msg, "$.content.dealCouponAmountDetailList.[0].type") AS typee     --券名称
                          , GET_JSON_OBJECT(resp_msg, "$.content.dealCouponList.[0].dealId")           AS dealId    --券模版id
                          , GET_JSON_OBJECT(resp_msg, "$.content.dealCouponList.[0].dealPrice")        AS dealPrice --售价
                          , GET_JSON_OBJECT(resp_msg, "$.content.dealCouponList.[0].dealValue")        AS dealValue --原价
                          , "美团"                                                                     AS pay_way_name
                     FROM udi.ods_pos_pro_pay_detail_df
                     WHERE ds = '20230715'
                       AND dr = 'N') b
                    ON bill.pos_id = b.table_bill_id
group by bill.busi_date  --订单日期
       , bill.store_name --门店名称
       , bill.pos_id     --账单ID
       , b.dealId        --券模版id
       , b.dealValue AS actual_price --原价
            ,b.dealPrice AS account_money --售价
            ,b.pay_way_name --支付渠道
            ,bill.mbr_id --会员id
            ,bill.busi_table_cou --核销桌数
            ,bill.actual_bill_money --实际收入
            ,b.sum_quan --核销券
            ,b.typee --券名称
;
