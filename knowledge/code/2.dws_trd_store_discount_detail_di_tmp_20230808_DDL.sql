DROP TABLE alg_prd_dev.dws_trd_store_discount_detail_di_tmp_20230808
;

CREATE TABLE IF NOT EXISTS alg_prd_dev.dws_trd_store_discount_detail_di_tmp_20230808
(
    busi_date               DATETIME COMMENT '业务日期'
    ,store_type             STRING COMMENT '地区(大陆/非大陆)'
    ,country_name           STRING COMMENT '国家'
    ,store_code             STRING COMMENT 'ps门店编码'
    ,store_name             STRING COMMENT 'ps门店名称'
    ,pos_id                 STRING COMMENT '订单编号'
    ,total_discount_ti      DOUBLE COMMENT '优惠总金额(含税)'
    ,total_discount         DOUBLE COMMENT '优惠总金额(不含税)'
    ,store_behavior_ti      DOUBLE COMMENT '门店行为优惠小计(含税)(免单金额+抹零金额+赠卡金额+赠菜金额+其他折扣)'
    ,store_behavior         DOUBLE COMMENT '门店行为优惠小计(不含税)(免单金额+抹零金额+赠卡金额+赠菜金额+其他折扣)'
    ,free_charge_money_ti   DOUBLE COMMENT '免单金额(含税)'
    ,free_charge_money      DOUBLE COMMENT '免单金额(不含税)'
    ,ignore_money_ti        DOUBLE COMMENT '抹零金额(含税)'
    ,ignore_money           DOUBLE COMMENT '抹零金额(不含税)'
    ,gift_card_money_ti     DOUBLE COMMENT '赠卡金额(含税)'
    ,gift_card_money        DOUBLE COMMENT '赠卡金额(不含税)'
    ,gift_dish_money_ti     DOUBLE COMMENT '赠菜金额(含税)'
    ,gift_dish_money        DOUBLE COMMENT '赠菜金额(不含税)'
    ,other_discount_ti      DOUBLE COMMENT '其他折扣(含税)'
    ,other_discount         DOUBLE COMMENT '其他折扣(不含税)'
    ,corporate_behavior_ti  DOUBLE COMMENT '公司行为优惠小计(含税)(积分抵现金额+员工餐折扣+支付宝折扣+现金券金额)'
    ,corporate_behavior     DOUBLE COMMENT '公司行为优惠小计(不含税)(积分抵现金额+员工餐折扣+支付宝折扣+现金券金额)'
    ,points_money_ti        DOUBLE COMMENT '积分抵现金额(含税)'
    ,points_money           DOUBLE COMMENT '积分抵现金额(不含税)'
    ,staff_discount_ti      DOUBLE COMMENT '员工餐折扣(含税)'
    ,staff_discount         DOUBLE COMMENT '员工餐折扣(不含税)'
    ,colg_stu_discount_ti   DOUBLE COMMENT '支付宝折扣(含税)'
    ,colg_stu_discount      DOUBLE COMMENT '支付宝折扣(不含税)'
    ,coupon_discount_ti     DOUBLE COMMENT '现金券金额(含税)(嗨卡+套餐+营销活动) '
    ,coupon_discount        DOUBLE COMMENT '现金券金额(不含税)(嗨卡+套餐+营销活动)'
    ,hicard_discount_ti     DOUBLE COMMENT '嗨卡优惠(含税)'
    ,hicard_discount        DOUBLE COMMENT '嗨卡优惠(不含税)'
    ,set_meal_discount_ti   DOUBLE COMMENT '套餐优惠(含税)'
    ,set_meal_discount      DOUBLE COMMENT '套餐优惠(不含税)'
    ,marketing_discount_ti  DOUBLE COMMENT '营销活动折扣(含税)'
    ,marketing_discount     DOUBLE COMMENT '营销活动折扣(不含税)'
    ,staff_discount5_ti     DOUBLE COMMENT '员工餐折扣(仅5折)(含税)'
    ,staff_discount5        DOUBLE COMMENT '员工餐折扣(仅5折)(不含税)'
    ,colg_stu_discount69_ti DOUBLE COMMENT '支付宝折扣(仅69折)(含税)'
    ,colg_stu_discount69    DOUBLE COMMENT '支付宝折扣(仅69折)(不含税)'
    ,bill_origin_money_ti   DOUBLE COMMENT '优惠前营业收入(含税)，账单原始金额'
    ,bill_origin_money      DOUBLE COMMENT '优惠前营业收入(不含税)(【原始菜品收入】/ (1 +【菜品税率】) +（【商品收入】/ (1 +【商品税率】)'
    ,busi_table_cou         DOUBLE COMMENT '营业桌数'
    ,person_cou             DOUBLE COMMENT '就餐人数'
    ,actual_bill_money_ti   DOUBLE COMMENT '营业收入(含税)(账单应付款-赠卡金额-积分抵现金-现金券金额)'
    ,actual_bill_money      DOUBLE COMMENT '营业收入(不含税)(【菜品收入】/ (1 +【菜品税率】) +（【商品收入】/ (1 +【商品税率】)'
    ,coupon_money           DOUBLE COMMENT '现金红包(含税)(内部券)'
    ,allowance_money        DOUBLE COMMENT '折让金额(含税)'
    ,discount_money         DOUBLE COMMENT '折扣金额(含税)'
    ,reduce_money           DOUBLE COMMENT '优惠金额(含税)(折扣+折让+抹零+赠菜+大学生优惠等三方券优惠+嗨卡)'
    ,ali_coupon_stu         DOUBLE COMMENT '大学生支付宝券优惠(含税)'
    ,etl_time               DATETIME COMMENT '数据写入时间'
)
PARTITIONED BY 
(
    ds                      STRING COMMENT '分区日期'
)
STORED AS ALIORC
TBLPROPERTIES ('comment' = '门店优惠项目表_临时')
;



