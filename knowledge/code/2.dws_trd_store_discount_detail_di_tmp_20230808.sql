--odps sql 
--********************************************************************--
--创建时间:2023-03-08 10:16:02
--创建者:崔媛媛 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
INSERT OVERWRITE TABLE alg_prd_dev.dws_trd_store_discount_detail_di_tmp_20230808 PARTITION (ds)
SELECT 
    t_discount.busi_date                                            --业务日期
    ,t_store.store_type                                             --地区(大陆/非大陆)
    ,t_store.country_name                                           --国家
    ,t_discount.store_code                                          --门店编码
    ,t_discount.store_name                                          --门店名称
    ,t_discount.pos_id
    -- ,t_discount.bill_no
    ,CAST(
        SUM(t_discount.total_discount) AS DOUBLE
    )                                       AS total_discount_ti    --优惠总金额(含税)
    ,CAST(
        SUM(t_discount.total_discount / (1 + COALESCE(t_rate.dish_tax_rate,t_rate_def.dish_tax_rate,0))) AS DOUBLE 
    )                                       AS total_discount       --优惠总金额(不含税)
    ,CAST(
        SUM(NVL(t_discount.free_charge_money,0) + NVL(t_discount.ignore_money,0) + NVL(t_discount.gift_card_money,0) + NVL(t_discount.gift_dish_money,0) + NVL(t_discount.other_discount,0)) AS DOUBLE 
    )                                       AS store_behavior_ti    --门店行为优惠小计(含税)(免单金额+抹零金额+赠卡金额+赠菜金额+其他折扣)
    ,CAST(
        SUM((NVL(t_discount.free_charge_money,0) + NVL(t_discount.ignore_money,0) + NVL(t_discount.gift_card_money,0) + NVL(t_discount.gift_dish_money,0) + NVL(t_discount.other_discount,0)) 
            / (1 + COALESCE(t_rate.dish_tax_rate,t_rate_def.dish_tax_rate,0))) AS DOUBLE 
    )                                       AS store_behavior       --门店行为优惠小计(不含税)(免单金额+抹零金额+赠卡金额+赠菜金额+其他折扣)
    ,CAST(
        SUM(t_discount.free_charge_money) AS DOUBLE 
    )                                       AS free_charge_money_ti --免单金额(含税)
    ,CAST(
        SUM(t_discount.free_charge_money / (1 + COALESCE(t_rate.dish_tax_rate,t_rate_def.dish_tax_rate,0))) AS DOUBLE 
    )                                       AS free_charge_money    --免单金额(不含税)
    ,CAST(
        SUM(t_discount.ignore_money) AS DOUBLE 
    )                                       AS ignore_money_ti      --抹零金额(含税)
    ,CAST(
        SUM(t_discount.ignore_money / (1 + COALESCE(t_rate.dish_tax_rate,t_rate_def.dish_tax_rate,0))) AS DOUBLE 
    )                                       AS ignore_money         --抹零金额(不含税)
    ,CAST(
        SUM(t_discount.gift_card_money) AS DOUBLE 
    )                                       AS gift_card_money_ti   --赠卡金额(含税)
    ,CAST(
        SUM(t_discount.gift_card_money / (1 + COALESCE(t_rate.dish_tax_rate,t_rate_def.dish_tax_rate,0))) AS DOUBLE 
    )                                       AS gift_card_money      --赠卡金额(不含税)
    ,CAST(
        SUM(t_discount.gift_dish_money) AS DOUBLE 
    )                                       AS gift_dish_money_ti   --赠菜金额(含税)
    ,CAST(
        SUM(t_discount.gift_dish_money / (1 + COALESCE(t_rate.dish_tax_rate,t_rate_def.dish_tax_rate,0))) AS DOUBLE 
    )                                       AS gift_dish_money      --赠菜金额(不含税)
    ,CAST(
        SUM(t_discount.other_discount) AS DOUBLE 
    )                                       AS other_discount_ti    --其他折扣(含税)
    ,CAST(
        SUM(t_discount.other_discount / (1 + COALESCE(t_rate.dish_tax_rate,t_rate_def.dish_tax_rate,0))) AS DOUBLE 
    )                                       AS other_discount       --其他折扣(不含税)
    ,CAST(
        SUM(NVL(t_discount.points_money,0) + NVL(t_discount.staff_discount,0) + NVL(t_discount.colg_stu_discount,0) + NVL(t_discount.coupon_discount,0)) AS DOUBLE 
    )                                       AS corporate_behavior_ti--公司行为优惠小计(含税)(积分抵现金额+员工餐折扣+支付宝折扣+现金券金额)
    ,CAST(
        SUM((NVL(t_discount.points_money,0) + NVL(t_discount.staff_discount,0) + NVL(t_discount.colg_stu_discount,0) + NVL(t_discount.coupon_discount,0)) 
            / (1 + COALESCE(t_rate.dish_tax_rate,t_rate_def.dish_tax_rate,0))) AS DOUBLE 
    )                                       AS corporate_behavior   --公司行为优惠小计(不含税)(积分抵现金额+员工餐折扣+支付宝折扣+现金券金额)
    ,CAST(
        SUM(t_discount.points_money) AS DOUBLE           
    )                                       AS points_money_ti      --积分抵现金额(含税)
    ,CAST(
        SUM(t_discount.points_money / (1 + COALESCE(t_rate.dish_tax_rate,t_rate_def.dish_tax_rate,0))) AS DOUBLE 
    )                                       AS points_money         --积分抵现金额(不含税)
    ,CAST(
        SUM(t_discount.staff_discount) AS DOUBLE 
    )                                       AS staff_discount_ti    --员工餐折扣(含税)
    ,CAST(
        SUM(t_discount.staff_discount / (1 + COALESCE(t_rate.dish_tax_rate,t_rate_def.dish_tax_rate,0))) AS DOUBLE 
    )                                       AS staff_discount       --员工餐折扣(不含税)
    ,CAST(
        SUM(t_discount.colg_stu_discount) AS DOUBLE 
    )                                       AS colg_stu_discount_ti --支付宝折扣(含税)
    ,CAST(
        SUM(t_discount.colg_stu_discount / (1 + COALESCE(t_rate.dish_tax_rate,t_rate_def.dish_tax_rate,0))) AS DOUBLE 
    )                                       AS colg_stu_discount    --支付宝折扣(不含税)
    ,CAST(
        SUM(t_discount.coupon_discount) AS DOUBLE 
    )                                       AS coupon_discount_ti   --现金券金额(含税)(嗨卡+套餐+营销活动) 
    ,CAST(
        SUM(t_discount.coupon_discount / (1 + COALESCE(t_rate.dish_tax_rate,t_rate_def.dish_tax_rate,0))) AS DOUBLE 
    )                                       AS coupon_discount      --现金券金额(不含税)(嗨卡+套餐+营销活动)
    ,CAST(
        SUM(t_discount.hicard_discount) AS DOUBLE 
    )                                       AS hicard_discount_ti   --嗨卡优惠(含税)
    ,CAST(
        SUM(t_discount.hicard_discount / (1 + COALESCE(t_rate.dish_tax_rate,t_rate_def.dish_tax_rate,0))) AS DOUBLE 
    )                                       AS hicard_discount      --嗨卡优惠(不含税)
    ,CAST(
        SUM(t_discount.set_meal_discount) AS DOUBLE 
    )                                       AS set_meal_discount_ti --套餐优惠(含税)
    ,CAST(
        SUM(t_discount.set_meal_discount / (1 + COALESCE(t_rate.dish_tax_rate,t_rate_def.dish_tax_rate,0))) AS DOUBLE 
    )                                       AS set_meal_discount    --套餐优惠(不含税)
    ,CAST(
        SUM(t_discount.marketing_discount) AS DOUBLE 
    )                                       AS marketing_discount_ti--营销活动折扣(含税)
    ,CAST(
        SUM(t_discount.marketing_discount / (1 + COALESCE(t_rate.dish_tax_rate,t_rate_def.dish_tax_rate,0))) AS DOUBLE 
    )                                       AS marketing_discount   --营销活动折扣(不含税)
    ,CAST(
        SUM(t_discount.staff_discount5) AS DOUBLE 
    )                                       AS staff_discount5_ti   --员工餐折扣(仅5折)(含税)
    ,CAST(
        SUM(t_discount.staff_discount5 / (1 + COALESCE(t_rate.dish_tax_rate,t_rate_def.dish_tax_rate,0))) AS DOUBLE 
    )                                       AS staff_discount5      --员工餐折扣(仅5折)(不含税)
    ,CAST(
        SUM(t_discount.colg_stu_discount69) AS DOUBLE 
    )                                       AS colg_stu_discount69_ti--支付宝折扣(仅69折)(含税)
    ,CAST(
        SUM(t_discount.colg_stu_discount69 / (1 + COALESCE(t_rate.dish_tax_rate,t_rate_def.dish_tax_rate,0))) AS DOUBLE 
    )                                       AS colg_stu_discount69  --支付宝折扣(仅69折)(不含税)
    ,CAST(
        SUM(t_discount.bill_origin_money) AS DOUBLE 
    )                                       AS bill_origin_money_ti --优惠前营业收入(含税)，账单原始金额
    ,CAST(
        SUM(t_discount.origin_dish / (1 + COALESCE(t_rate.dish_tax_rate,t_rate_def.dish_tax_rate,0))
            + t_discount.goods_money / (1 + COALESCE(t_rate.goods_tax_rate,t_rate_def.goods_tax_rate,0))) AS DOUBLE 
    )                                       AS bill_origin_money    --优惠前营业收入(不含税)(【原始菜品收入】/ (1 +【菜品税率】) +（【商品收入】/ (1 +【商品税率】)
    ,CAST(
        SUM(t_discount.busi_table_cou) AS DOUBLE 
    )                                       AS busi_table_cou       --营业桌数
    ,CAST(
        SUM(t_discount.person_cou) AS DOUBLE 
    )                                       AS person_cou           --就餐人数
    ,CAST(
        SUM(t_discount.actual_bill_money) AS DOUBLE 
    )                                       AS actual_bill_money_ti --营业收入(含税)(账单应付款-赠卡金额-积分抵现金-现金券金额)
    ,CAST(
        SUM(t_discount.actual_dish / (1 + COALESCE(t_rate.dish_tax_rate,t_rate_def.dish_tax_rate,0))
            + t_discount.goods_money / (1 + COALESCE(t_rate.goods_tax_rate,t_rate_def.goods_tax_rate,0))) AS DOUBLE 
    )                                       AS actual_bill_money    --营业收入(不含税)(【菜品收入】/ (1 +【菜品税率】) +（【商品收入】/ (1 +【商品税率】)
    ,CAST(
        SUM(t_discount.coupon_money) AS DOUBLE 
    )                                       AS coupon_money         --现金红包(含税)(内部券)
    ,CAST(
        SUM(t_discount.allowance_money) AS DOUBLE 
    )                                       AS allowance_money      --折让金额(含税)
    ,CAST(
        SUM(t_discount.discount_money) AS DOUBLE 
    )                                       AS discount_money       --折扣金额(含税)
    ,CAST(
        SUM(t_discount.reduce_money) AS DOUBLE 
    )                                       AS reduce_money         --优惠金额(含税)(折扣+折让+抹零+赠菜+大学生优惠等三方券优惠+嗨卡)
    ,CAST(
        SUM(t_discount.ali_coupon_stu) AS DOUBLE 
    )                                       AS ali_coupon_stu       --大学生支付宝券优惠(含税)
    ,GETDATE()                              AS etl_time             --数据写入时间
    ,t_discount.ds
FROM (
    SELECT 
        t_bill.ds
        ,t_bill.busi_date                   AS busi_date            --业务日期                        
        ,t_bill.store_code                  AS store_code           --门店编码
        ,t_bill.store_name                  AS store_name           --门店名称
        ,t_bill.pos_id                                              --账单主键ID
        ,t_bill.bill_no                                             --账单编号
        ,SUM(
            --优惠前营业收入(含税)【账单原始金额】-营业收入(含税)【账单应付款-现金券金额-积分抵现-赠卡金额】
            NVL(t_bill.bill_origin_money,0) - NVL(t_bill.actual_bill_money,0)
        )                                   AS total_discount       --优惠总金额(含税)
        ,SUM(t_bill.free_charge_money)      AS free_charge_money    --免单金额(含税)
        ,SUM(t_bill.ignore_money)           AS ignore_money         --抹零金额(含税)
        ,SUM(t_bill.gift_card_money)        AS gift_card_money      --赠卡金额(含税)
        ,SUM(t_bill.gift_dish_money)        AS gift_dish_money      --赠菜金额(含税)
        --非员工餐或支付宝折扣账单的折扣金额+折让金额
        ,SUM(
            NVL(CASE
                --是员工餐或大学生支付宝折扣账单
                WHEN (t_bill.is_empl_dining = 1 AND t_bill.is_ustu_discount != 1 AND t_bill.discount_rate <= 80)
                    OR (t_bill.is_ustu_discount = 1 AND t_bill.discount_rate <= 88)
                    THEN 0
                --不是员工餐或大学生支付宝折扣账单
                ELSE t_bill.discount_money
            END,0) + NVL(t_bill.allowance_money,0)
        )                                   AS other_discount       --其他折扣(含税)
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
        ,SUM(
            --嗨卡
            NVL(t_hicard.reduce_money,0)
                --海底捞所有内部优惠券，海底捞优惠的金额，含第三方抖音渠道发的内部三方券中海底捞优惠的金额
                + NVL(t_bill.coupon_money,0)
                --套餐优惠：第三方美团渠道所有外部优惠券（美团只有单品套餐券优惠），海底捞优惠的金额
                + NVL(t_set_meal_mt.reduce_money,0)
                --营销活动折扣：第三方其他渠道（支付宝ali_reduce、美团mt_marketing、嗨卡hicard_reduce以外的，如：app_reduce、招商银行cmb_reduce、vx_reduce）所有外部优惠券，海底捞优惠的金额
                + NVL(t_marketing_qt.reduce_money,0)
                --第三方支付宝（口碑商家）渠道所有外部优惠券（单品券【套餐】、折扣券【大学生优惠】、代金券），海底捞优惠的金额
                + NVL(t_discount_ali.reduce_money,0)
                --大学生支付宝优惠：第三方支付宝（口碑商家）渠道外部的折扣券，海底捞优惠的金额
                - NVL(t_colg_stu.money,0)
        )                                   AS coupon_discount      --现金券金额(含税)(嗨卡+套餐+营销活动) 
        ,SUM(t_hicard.reduce_money)         AS hicard_discount      --嗨卡优惠(含税)
        ,SUM(
            --套餐优惠：海底捞所有内部优惠券，海底捞优惠的金额，含第三方抖音渠道发的内部单品减至券【套餐】中海底捞优惠的金额
            CASE 
                WHEN NVL(t_is_set_meal.is_set_meal,0) = 1 THEN CASE 
                    WHEN NVL(t_is_set_meal.discount_price,0) >= NVL(t_bill.coupon_money,0) 
                        THEN NVL(t_bill.coupon_money,0)
                    ELSE NVL(t_is_set_meal.discount_price,0)
                END 
                ELSE 0
            END
                --套餐优惠：第三方美团渠道所有外部优惠券（美团主要是单品套餐券优惠，但其他类型券也有），海底捞优惠的金额
                + NVL(t_set_meal_mt.reduce_money,0)
                
        )                                   AS set_meal_discount    --套餐优惠(含税)
        ,SUM(
            --营销活动折扣：海底捞所有内部优惠券，海底捞优惠的金额，含第三方抖音渠道发的内部全场代金券中海底捞优惠的金额
            CASE 
                WHEN NVL(t_is_set_meal.is_set_meal,0) = 1 AND NVL(t_is_set_meal.discount_price,0) < NVL(t_bill.coupon_money,0) 
                    THEN NVL(t_bill.coupon_money,0) - NVL(t_is_set_meal.discount_price,0)
                WHEN NVL(t_is_set_meal.is_set_meal,0) = 0 
                    THEN NVL(t_bill.coupon_money,0)
                ELSE 0
            END
                --营销活动折扣：第三方其他渠道（支付宝ali_reduce、美团mt_marketing、嗨卡hicard_reduce以外的，如：app_reduce、招商银行cmb_reduce、vx_reduce）所有外部优惠券，海底捞优惠的金额
                + NVL(t_marketing_qt.reduce_money,0)
                --第三方支付宝（口碑商家）渠道所有外部优惠券（单品券【套餐】、折扣券【大学生优惠】、代金券），海底捞优惠的金额
                + NVL(t_discount_ali.reduce_money,0)
                --大学生支付宝优惠：第三方支付宝（口碑商家）渠道外部的折扣券，海底捞优惠的金额
                - NVL(t_colg_stu.money,0)
        )                                   AS marketing_discount   --营销活动折扣(含税)
        ,SUM(CASE
            WHEN t_bill.is_empl_dining = 1 AND t_bill.is_ustu_discount != 1 AND t_bill.discount_rate <= 50 
                THEN NVL(t_bill.discount_money,0)
            ELSE 0
        END)                                AS staff_discount5      --员工餐折扣(仅5折)(含税)
        ,SUM(CASE
            WHEN t_bill.is_ustu_discount = 1 AND t_bill.discount_rate <= 69 
                THEN NVL(t_bill.discount_money,0) + NVL(t_colg_stu.money,0)
            ELSE 0
        END)                                AS colg_stu_discount69  --支付宝折扣(仅69折)(含税)
        ,SUM(t_bill.bill_origin_money)      AS bill_origin_money    --优惠前营业收入(含税)，账单原始金额(pos系统营业汇总表的应收金额)
        ,SUM(t_bill.goods_money)            AS goods_money          --销售商品收入(含税)
        ,SUM(t_bill.origin_dish)            AS origin_dish          --原始菜品收入(含税)
        ,SUM(t_bill.busi_table_cou)         AS busi_table_cou       --营业桌数
        ,SUM(t_bill.person_cou)             AS person_cou           --就餐人数
        ,SUM(t_bill.actual_bill_money)      AS actual_bill_money    --营业收入(含税)(账单应付款-赠卡金额-积分抵现金-现金券金额)(pos系统营业汇总表的销售收入)
        ,SUM(t_bill.actual_dish)            AS actual_dish          --菜品收入(含税)
        ,SUM(t_bill.coupon_money)           AS coupon_money         --现金券金额(含税)(内部券)
        ,SUM(t_bill.allowance_money)        AS allowance_money      --折让金额(含税)
        ,SUM(t_bill.discount_money)         AS discount_money       --折扣金额(含税)
        ,SUM(t_bill.reduce_money)           AS reduce_money         --优惠金额(含税)(折扣+折让+抹零+赠菜+大学生优惠等三方券优惠+嗨卡)
        ,SUM(t_colg_stu.money)              AS ali_coupon_stu       --大学生支付宝券优惠(含税) 
    FROM (
        SELECT 
            pos_id                                                  --桌台账单ID
            ,store_code                                             --门店编码
            ,store_name                                             --门店名称
            ,busi_date                                              --业务日期(8-8)
            ,bill_no                                                --账单编号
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
                - NVL(goods_money,0)        AS origin_dish          --原始菜品收入(含税)
            ,ds
        FROM edw_prd.dwd_trd_pos_bill_di
        WHERE ds >= (SUBSTR('${bizdate}',1,6) || '01')
            AND ds <= '${bizdate}'
            --账单支付状态为已支付
            AND pay_status = '2'
            -- AND pos_id = '41A5B0506BDE280100894EF3700D2000'
    ) t_bill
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
    --账单中的套餐优惠，抖音等渠道发放的内部的三方券优惠金额不仅含实际优惠金额，多含了该算入营业收入的部分
    LEFT JOIN (
        SELECT
            t_dish.table_bill_id
            ,1                              AS is_set_meal
            ,SUM(
                t_coupon_cancel.discount_price
            )                               AS discount_price
        --账单中套餐明细
        FROM (
            SELECT
                id                                                  --菜品ID
                ,table_bill_id                                      --桌台账单ID
            --最新4个月数据，只需要从最新分区中获取业务数据，例如2021年3月保留202012至今数据
            FROM udi.ods_pos_pro_dish_list_detail_df
            WHERE ds = MAX_PT('udi.ods_pos_pro_dish_list_detail_df')
            -- --历史数据归档表，例如，2022年3月2日晚上8点，会切分2021年11月1日-2021年11月30日的数据归档到ms=202111分区里。
            -- FROM udi.ods_pos_pro_dish_list_detail_df_arch_mi 
            -- --当前ms=202110分区为初始化分区，存储的是20211031之前的所有历史数据。后续每月会生成一个归档分区，存储对应月份的数据。
            -- WHERE (ms = '202110' OR ms >= '202111')
                --未删除的有效数据
                AND dr = 'N'
                --剔除套餐下的菜品明细（temp_1为Y）
                AND temp_1 IS NULL
                --菜品类型：1-菜品；2-锅底(组合锅底)；3-底料(锅底);4-套餐
                AND dish_type IN (4)
                -- AND dish_type IN (1,3,4)
                --剔除菜品状态为退菜的菜品；retreat:退菜，freeCharge：免单
                AND dish_abnormal_status <> 'retreat'
        ) t_dish
        --核销单品券的菜品
        INNER JOIN (
            SELECT 
                t_all.detail_id
                ,COALESCE(
                    t_dy.discount_amount,t_all.discount_price
                )                           AS discount_price       --存在部分券优惠表中无抖音券，但pos核销明细表中有内部的三方券核销记录的情况
            FROM (
                SELECT 
                    detail_id
                    ,voucher_code
                    ,discount_price
                FROM (
                    SELECT 
                        detail_id                                   --菜品ID：使用单品券的菜品ID，否则为\N（部分锅底为空）
                        ,voucher_code                               --优惠券编码
                        ,discount_price                             --优惠金额，抖音等渠道发放的内部的三方券优惠金额会不准，不仅含实际优惠金额，多含了该算入收入的部分
                        --有重复数据
                        ,ROW_NUMBER() OVER (
                            PARTITION BY voucher_code
                            ORDER BY ts DESC,create_time DESC 
                        )                   AS rn                   
                    FROM udi.ods_pos_pro_voucher_operate_df
                    WHERE ds = MAX_PT('udi.ods_pos_pro_voucher_operate_df')
                        --未删除的有效数据
                        AND dr = 'N' 
                        --限制核销：0=核销，1=冲正
                        AND state = '0'
                        --限制使用了单品券
                        AND enable_bi = 'Y'
                        -- AND check_code = '41A5B0506BDE280100894EF3700D2000'
                        -- AND detail_id = '41A6AFB01EDE280100894EF3700D2001'
                ) t_eff
                WHERE rn = 1
            ) t_all
            LEFT JOIN (
                SELECT 
                    dish_list_detail_id
                    ,coupon_code
                    ,discount_amount
                FROM (
                    SELECT 
                        dish_list_detail_id                         --菜品ID
                        ,coupon_code                                --优惠券编码
                        --discount_amount为0，需要使用券金额-实收金额
                        ,NVL(coupon_amount,0) 
                            - NVL(pay_amount,0)
                                            AS discount_amount      --优惠金额
                        --有重复数据
                        ,ROW_NUMBER() OVER (
                            PARTITION BY coupon_code
                            ORDER BY ts DESC,create_time DESC
                        )                   AS rn
                    FROM udi.ods_pos_pro_gf_coupon_operation_df
                    --获取最新分区的全量数据
                    WHERE ds = MAX_PT('udi.ods_pos_pro_gf_coupon_operation_df')
                        --未删除的有效数据
                        AND dr = 'N'
                        --渠道编码159为抖音渠道
                        AND source = '159'
                        --优惠券类型为单品减至券
                        AND coupon_type = '8'
                        -- AND dish_list_detail_id = '565CCDF0AD0B2DFF0000000000000000'
                ) t_eff
                WHERE rn = 1
            ) t_dy
            ON t_all.detail_id = t_dy.dish_list_detail_id
                AND t_all.voucher_code = t_dy.coupon_code
        ) t_coupon_cancel
        ON t_dish.id = t_coupon_cancel.detail_id
        -- WHERE t_dish.table_bill_id = '57EBF41B1DD104B40F0D4E2EC61DC000'
        GROUP BY 
            t_dish.table_bill_id
    ) t_is_set_meal
    ON t_bill.pos_id = t_is_set_meal.table_bill_id
    --套餐优惠：第三方美团渠道所有外部优惠券（美团主要是单品套餐券优惠，但其他类型券也有），海底捞优惠的金额
    LEFT JOIN (
        SELECT  
            table_bill_id                                           --桌台账单ID
            ,SUM(reduce_money)              AS reduce_money         --优惠金额
        FROM udi.ods_pos_pro_reduce_log_df
        --获取最新分区的全量数据，TO_CHAR(DATEADD(GETDATE(),-1,'dd'),'yyyymmdd')
        WHERE ds = MAX_PT('udi.ods_pos_pro_reduce_log_df')
            --未删除的有效数据
            AND dr = 'N'
            AND bill_detail_id IS NOT NULL
            --限制优惠渠道为美团
            AND reduce_type = 'mt_marketing'
        GROUP BY table_bill_id
    ) t_set_meal_mt
    ON t_bill.pos_id = t_set_meal_mt.table_bill_id
    --营销活动折扣：第三方抖音渠道发的内部全场代金券中海底捞优惠的金额
    LEFT JOIN (
        SELECT 
            table_bill_id                                           --桌台账单ID
            ,SUM(discount_amount)           AS discount_amount      --优惠金额
        FROM udi.ods_pos_pro_gf_coupon_operation_df
        --获取最新分区的全量数据
        WHERE ds = MAX_PT('udi.ods_pos_pro_gf_coupon_operation_df')
            --未删除的有效数据
            AND dr = 'N'
            --渠道编码159为抖音渠道
            AND source = '159'
            --优惠券类型为全场代金券
            AND coupon_type = '2'
        GROUP BY table_bill_id
    ) t_marketing_dy
    ON t_bill.pos_id = t_marketing_dy.table_bill_id
    --营销活动折扣：第三方其他渠道（支付宝ali_reduce、美团mt_marketing、嗨卡hicard_reduce以外的，如：app_reduce、招商银行cmb_reduce、vx_reduce）所有外部优惠券，海底捞优惠的金额
    LEFT JOIN (
        SELECT 
            table_bill_id                                           --桌台账单ID
            ,SUM(reduce_money)              AS reduce_money         --优惠金额
        FROM udi.ods_pos_pro_reduce_log_df
        -- 获取最新分区的全量数据
        WHERE ds = MAX_PT('udi.ods_pos_pro_reduce_log_df')
            --未删除的有效数据
            AND dr = 'N'
            AND bill_detail_id IS NOT NULL 
            --限制优惠渠道不为嗨卡、美团、支付宝
            AND reduce_type NOT IN (
                'hicard_reduce'
                ,'mt_marketing'
                ,'ali_reduce'
            ) 
        GROUP BY 
            table_bill_id
    ) t_marketing_qt
    ON t_bill.pos_id = t_marketing_qt.table_bill_id
    --第三方支付宝（口碑商家）渠道所有外部优惠券（单品券【套餐】、折扣券【大学生优惠】、代金券），海底捞优惠的金额
    LEFT JOIN (
        SELECT 
            table_bill_id                                           --桌台账单ID
            ,SUM(reduce_money)              AS reduce_money         --优惠金额
        FROM udi.ods_pos_pro_reduce_log_df
        -- 获取最新分区的全量数据
        WHERE ds = MAX_PT('udi.ods_pos_pro_reduce_log_df')
            --未删除的有效数据
            AND dr = 'N'
            AND bill_detail_id IS NOT NULL
            --限制优惠渠道为支付宝
            AND reduce_type = 'ali_reduce'
        GROUP BY 
            table_bill_id
    ) t_discount_ali
    ON t_bill.pos_id = t_discount_ali.table_bill_id
    --大学生支付宝优惠：第三方支付宝（口碑商家）渠道外部的折扣券，海底捞优惠的金额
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
    GROUP BY 
        t_bill.ds
        ,t_bill.busi_date
        ,t_bill.store_code                 
        ,t_bill.store_name 
        ,t_bill.pos_id 
        ,t_bill.bill_no
) t_discount
--门店信息表
LEFT JOIN (
    SELECT 
        store_code              --门店编码
        ,store_name             --门店名称
        ,store_type             --地区
        ,country_name           --国家
        ,ds
    FROM cmdm.dim_pub_store_basic_simple
    WHERE ds >= (SUBSTR('${bizdate}',1,6) || '01')
        AND ds <= '${bizdate}'
) t_store
ON t_discount.store_code = t_store.store_code
    AND t_discount.ds = t_store.ds
--门店税率
LEFT JOIN udi.manual_tax_rate t_rate 
ON t_discount.ds = t_rate.stat_date
    AND t_store.country_name = t_rate.country_name
    AND t_discount.store_code = t_rate.store_code 
    AND t_rate.ds = '19700101'  
--默认门店税率    
LEFT JOIN udi.manual_tax_rate t_rate_def
ON t_discount.ds = t_rate_def.stat_date
    AND t_store.country_name = t_rate_def.country_name
    AND t_rate_def.store_code = '默认'
    AND t_rate_def.ds = '19700101'
-- WHERE t_discount.store_name = '忻州一店'
GROUP BY 
    t_discount.busi_date                                          
    ,t_store.store_type                                            
    ,t_store.country_name                                          
    ,t_discount.store_code                                          
    ,t_discount.store_name
    ,t_discount.pos_id
    -- ,t_discount.bill_no
    ,t_discount.ds
;