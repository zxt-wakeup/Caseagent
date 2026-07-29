--@exclude_input=udi.ods_pos_pro_pay_detail_df_mid
--odps sql 
--********************************************************************--
--创建时间:2023-09-21 20:14:27
--创建者:赵春玲-数据组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE TABLE alg_prd.ads_pos_order_reduce_money_ms PARTITION (ms='${this_month}')

    SELECT 
        t_bill.ds
        ,t_bill.busi_date                   AS busi_date            --业务日期                        
        ,t_bill.store_code                  AS store_code           --门店编码
        ,t_bill.pos_id                                              --账单主键ID
        ,t_bill.bill_no                                             --账单编号
        ,t_basic.mbr_name                   AS mbr_name             --会员名称
        ,t_basic.mbr_level_name             AS mbr_level_name       --会员等级
        ,t_bill.account_emp_name            AS account_emp_name     --结账服务员姓名
        ,t_bill.bill_time                   AS bill_time            --结账时间
        ,SUM(t_bill.bill_origin_money) AS bill_origin_money         --账单应付款
        ,SUM(actual_bill_money) AS  actual_bill_money               --实付款
        ,SUM(
            --优惠前营业收入(含税)【账单原始金额】-营业收入(含税)【账单应付款-现金券金额-积分抵现-赠卡金额】
            NVL(t_bill.bill_origin_money,0) - NVL(t_bill.actual_bill_money,0)
        )                                   AS total_discount       --优惠总金额(含税)
        ,SUM(t_bill.points_money)           AS points_money         --积分抵现金额(含税)
        ,SUM(CASE
            WHEN t_bill.is_empl_dining = 1 AND t_bill.is_ustu_discount != 1 AND t_bill.discount_rate <= 80 
                THEN NVL(t_bill.discount_money,0)
            ELSE 0
        END)                                AS staff_discount       --员工餐折扣(含税)
        ,SUM(CASE
            WHEN t_bill.is_ustu_discount = 1 AND t_bill.discount_rate <= 88 
                THEN NVL(t_bill.discount_money,0) + NVL(t_colg_stu.money,0)
            ELSE 0
        END)                                AS colg_stu_discount    --支付宝折扣(含税)
        ,SUM(t_hicard.reduce_money)         AS hicard_discount      --嗨卡优惠(含税)
        ,SUM(t_bill.free_charge_money)      AS free_charge_money    --免单金额(含税)
        ,SUM(t_bill.ignore_money)           AS ignore_money         --抹零金额(含税)
        ,SUM(t_bill.gift_card_money)        AS gift_card_money      --赠卡金额(含税)
        ,SUM(t_bill.gift_dish_money)        AS gift_dish_money      --赠菜金额(含税)
        ,SUM(
            NVL(CASE
                --是员工餐或大学生支付宝折扣账单
                WHEN (t_bill.is_empl_dining = 1 AND t_bill.is_ustu_discount != 1 AND t_bill.discount_rate <= 80)
                    OR (t_bill.is_ustu_discount = 1 AND t_bill.discount_rate <= 88)
                    THEN 0
                --不是员工餐或大学生支付宝折扣账单
                ELSE t_bill.discount_money
            END,0) + NVL(t_bill.allowance_money,0)
        )                                   AS other_discount       --折扣及转让(含税)
        ,sum(t_code.verify_reduce_money_1)  AS verify_reduce_money_1   --会员权益优惠
        ,sum(t_code.verify_reduce_money_2)  AS verify_reduce_money_2   --商城兑换优惠
        ,sum(t_code.verify_reduce_money_3)  AS verify_reduce_money_3   --嗨捞卡优惠
        ,sum(t_code.verify_reduce_money_4)  AS verify_reduce_money_4   --夜宵卡优惠
        ,sum(t_code.verify_reduce_money_5)  AS verify_reduce_money_5   --抖音优惠
        ,sum(t_code.verify_reduce_money_6)  AS verify_reduce_money_6   --私域优惠
        ,sum(t_code.verify_reduce_money_7)  AS verify_reduce_money_7   --精准投放优惠
        ,sum(t_code.verify_reduce_money_8)  AS verify_reduce_money_8   --门店优惠
        ,sum(t_code.verify_reduce_money_9)  AS verify_reduce_money_9   --有核销券其他优惠
        ,sum(t_meituan.meituan_money)       AS meituan_money        --美团优惠
    FROM (
        SELECT 
            pos_id                                                  --桌台账单ID
            ,mbr_id
            ,store_code                                             --门店编码
            ,store_name                                             --门店名称
            ,busi_date                                              --业务日期(8-8)
            ,bill_no                                                --账单编号
            ,bill_time                                              --结账时间
            ,account_emp_id                                         --结账服务员ID
            ,account_emp_name                                       --结账服务员姓名
            ,stand_emp_id                                           --开台服务员ID
            ,stand_emp_name                                         --开台服务员姓名
            ,is_empl_dining                                         --是否员工餐(1是 0否)
            ,is_ustu_discount                                       --是否大学生优惠支付(1是 0否)
            ,is_free_charge                                         --是否免单
            ,discount_rate                                          --账单折扣率         
            ,busi_table_cou                                         --营业桌数
            ,person_cou                                             --就餐人数
            ,bill_origin_money                                      --优惠前营业收入(含税)，账单原始金额(pos系统营业汇总表的应收金额)
            ,actual_bill_money                                      --营业收入(含税)(账单应付款-赠卡金额-积分抵现金-现金券金额)(pos系统营业汇总表的销售收入)
            ,allowance_money                                        --折让金额
            ,coupon_money                                           --现金券金额(内部券)
            ,discount_money                                         --折扣金额
            ,free_charge_money                                      --免单金额
            ,gift_card_money                                        --赠卡金额
            ,gift_dish_money                                        --赠菜金额
            ,ignore_money                                           --抹零金额
            ,points_money                                           --积分抵现金额
            ,reduce_money                                           --优惠金额(折扣+折让+抹零+赠菜+大学生优惠等三方券优惠+嗨卡)
            ,goods_money                                            --销售商品收入(含税)
            ,NVL(actual_bill_money,0) 
                - NVL(goods_money,0)        AS actual_dish          --菜品收入(含税)
            ,NVL(bill_origin_money,0) 
                - NVL(goods_money,0)        AS origin_dish 	        --原始菜品收入(含税)
            ,ds
        FROM edw_prd.dwd_trd_pos_bill_di
        WHERE substr(ds,1,6) = '${this_month}'
            --账单支付状态为已支付
            AND pay_status = '2'
            AND bill_origin_money <> actual_bill_money
    ) t_bill
    LEFT JOIN (
        SELECT 
            table_bill_id
            ,SUM(money)                     AS money                --折扣金额
        FROM udi.ods_pos_pro_coupon_log_df 
        -- 获取最新分区的全量数据
        WHERE ds = MAX_PT('udi.ods_pos_pro_coupon_log_df')
            --未删除的有效数据
            AND dr = 'N'
            --限制为大学生支付宝优惠券
            AND (
                upper(batch_no) = 'YHYY' 
                OR (
                    name RLIKE '69折|6.9折|8.8折' 
                    AND small_type IN ('ALIPAY_BIZ_VOUCHER','ALIPAY_DISCOUNT_VOUCHER')
                ) 
                OR MEMO IN ('3','4')
            )
        GROUP BY 
            table_bill_id
    ) t_colg_stu 
    ON t_bill.pos_id = t_colg_stu.table_bill_id
     --嗨卡优惠
    LEFT JOIN (
        SELECT
            table_bill_id                                           --桌台账单ID
            ,SUM(reduce_money)              AS reduce_money         --优惠金额
        FROM udi.ods_pos_pro_reduce_log_df
        --获取最新分区的全量数据
        WHERE ds = MAX_PT('udi.ods_pos_pro_reduce_log_df')
            --未删除的有效数据
            AND dr = 'N'
            --嗨卡之前这个字段是空，最近版本不为空，时间节点大概为2023年1月中旬
            -- AND bill_detail_id IS NOT NULL
            --嗨卡消费中包含的赠送金额（即将下线）和赠送优惠券优惠金额
            AND reduce_type = 'hicard_reduce'
        GROUP BY table_bill_id
    ) t_hicard
    ON t_bill.pos_id = t_hicard.table_bill_id
    --会员信息
    LEFT JOIN 
    (select mbr_id
           ,ds 
           ,mbr_level_name
           ,mbr_name
    from cmdm.dim_mbr_basic  --会员信息表
    WHERE  substr(ds,1,6) = '${this_month}'
    )as t_basic  
    ON t_bill.mbr_id = t_basic.mbr_id and t_bill.ds = t_basic.ds
    left join 
    --用券渠道
    (SELECT  check_code AS pos_id
             ,sum(if(activity_parent_type = '会员权益',verify_reduce_money,0)) as verify_reduce_money_1
             ,sum(if(activity_parent_type = '商城兑换',verify_reduce_money,0)) as verify_reduce_money_2
             ,sum(if(activity_parent_type = '嗨捞卡',verify_reduce_money,0)) as verify_reduce_money_3
             ,sum(if(activity_parent_type = '夜宵卡',verify_reduce_money,0)) as verify_reduce_money_4
             ,sum(if(activity_parent_type = '抖音',verify_reduce_money,0)) as verify_reduce_money_5
             ,sum(if(activity_parent_type = '私域',verify_reduce_money,0)) as verify_reduce_money_6
             ,sum(if(activity_parent_type = '精准投放',verify_reduce_money,0)) as verify_reduce_money_7
             ,sum(if(activity_parent_type = '门店',verify_reduce_money,0)) as verify_reduce_money_8
             ,sum(if(activity_parent_type is null or activity_parent_type= '' 
          or activity_parent_type not in ('会员权益','商城兑换','嗨捞卡','夜宵卡','抖音','私域','精准投放','门店'),verify_reduce_money,0)) as verify_reduce_money_9
     FROM    edw_prd.dwd_mbr_new_coupon_record_df
     WHERE   ds = MAX_PT('edw_prd.dwd_mbr_new_coupon_record_df')
     AND     is_hx = 'Y'
     AND     check_code IS NOT NULL
    GROUP BY check_code) as t_code
    ON t_bill.pos_id = t_code.pos_id 
    left join 
     (SELECT  table_bill_id
            ,SUM(couponamount - couponbuyprice) meituan_money -- 优惠金额
      FROM    (
                  SELECT  table_bill_id
                          ,dealid
                          ,dealtype
                          ,couponamount
                          ,couponbuyprice
                          ,ROW_NUMBER() OVER (PARTITION BY table_bill_id ORDER BY ds DESC ) AS rk1
                  FROM    udi.ods_pos_pro_pay_detail_df_mid
                  WHERE   substr(ds,1,6) = '${this_month}'
              ) t
      WHERE   rk1 = 1
      GROUP BY table_bill_id
     ) as t_meituan 
    ON t_bill.pos_id = t_meituan.table_bill_id                
    GROUP BY 
        t_bill.ds
        ,t_bill.busi_date
        ,t_bill.store_code                 
        ,t_bill.pos_id 
        ,t_bill.bill_no
        ,t_basic.mbr_name         
        ,t_basic.mbr_level_name  
        ,t_bill.account_emp_name
        ,t_bill.bill_time
