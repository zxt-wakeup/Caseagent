--odps sql 
--********************************************************************--
--创建时间:2023-09-25 15:00:12
--创建者:赵春玲-数据组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE TABLE alg_prd.ads_pos_order_reduce_money_mi PARTITION (ms='${this_month}')
 SELECT  t.busi_date                               -- 业务日期
       ,t_bill.store_type                          -- 门店类型
       ,t.store_code                               -- 门店编码
       ,t.pos_id                                   -- 账单主键ID
       ,t.bill_no                                  -- 账单编号
       ,t_basic.mbr_name                           -- 会员名称
       ,t_basic.mbr_level_name                     -- 会员等级
       ,t.sales_mode                               -- 销售模式
       ,t.table_no                                 -- 桌位名称
       ,t.busi_table_cou                           -- 营业桌数
       ,t_code.table_num_assess_before             -- 营业桌数(考核折合前)
       ,t_code.table_num_assess                    -- 营业桌数(考核)
       ,t.account_emp_name                         -- 结账服务员姓名
       ,t.bill_time                                -- 结账时间
       ,t.bill_origin_money                        -- 账单应付款
       ,t.actual_bill_money                        -- 实付款
       ,SUM(NVL(t.bill_origin_money,0) - NVL(t.actual_bill_money,0))   AS total_discount       --优惠总金额(含税)
       ,0 as points_money                     --积分抵现金额
       ,sum(t_code.staff_discount_ti) as staff_discount                 --员工餐折扣
       ,sum(t_code.colg_stu_discount_ti) as colg_stu_discount           --支付宝折扣
       ,sum(t_code.hicard_discount_ti) as hicard_discount               --嗨卡优惠
       ,sum(t_bill.free_charge_money_ti) as free_charge_money           --免单金额
       ,sum(t_bill.ignore_money_ti) as ignore_money                     --抹零金额
       ,sum(t_bill.gift_card_money_ti) as gift_card_money               --赠卡金额
       ,sum(t_bill.gift_dish_money_ti) as gift_dish_money               --赠菜金额
       ,sum(t_bill.other_discount_ti) as other_discount                 --折扣及转让
       ,sum(t_code.verify_reduce_money_1) as verify_reduce_money_1   --会员权益
       ,sum(t_code.verify_reduce_money_2) as verify_reduce_money_2   --捞币兑换
       ,sum(t_code.verify_reduce_money_3) as verify_reduce_money_3   --权益卡
       ,sum(t_code.verify_reduce_money_4) as verify_reduce_money_4   --快手
       ,sum(t_code.verify_reduce_money_5) as verify_reduce_money_5   --抖音
       ,sum(t_code.verify_reduce_money_6) as verify_reduce_money_6   --私域
       ,sum(t_code.verify_reduce_money_7) as verify_reduce_money_7   --精准投放
       ,sum(t_code.verify_reduce_money_8) as verify_reduce_money_8   --美团
       ,SUM(NVL(t.bill_origin_money,0) - NVL(t.actual_bill_money,0)-NVL(t_code.staff_discount_ti,0)-NVL(t_code.colg_stu_discount_ti,0)-NVL(t_code.hicard_discount_ti,0)
       -NVL(t_bill.free_charge_money_ti,0)-NVL(t_bill.ignore_money_ti,0)-NVL(t_bill.gift_card_money_ti,0)-NVL(t_bill.gift_dish_money_ti,0)-NVL(t_bill.other_discount_ti,0)
       -NVL(t_code.verify_reduce_money_1,0)-NVL(t_code.verify_reduce_money_2,0)-NVL(t_code.verify_reduce_money_3,0)-NVL(t_code.verify_reduce_money_4,0)
       -NVL(t_code.verify_reduce_money_5,0)-NVL(t_code.verify_reduce_money_6,0)-NVL(t_code.verify_reduce_money_7,0)-NVL(t_code.verify_reduce_money_8,0)
       ) as verify_reduce_money_9   --有核销券其他优惠
from 
    (SELECT 
                pos_id                                                  --桌台账单ID
                ,bill_no
                ,busi_date
                ,sales_mode
                ,bill_time
                ,account_emp_name                                       --结账服务员姓名
                ,busi_table_cou                                         --营业桌数
                ,person_cou 
                ,store_code     
                ,mbr_id  
                ,table_no                                     
                ,bill_origin_money                                      --优惠前营业收入(含税)，账单原始金额(pos系统营业汇总表的应收金额)
                ,actual_bill_money                                      --营业收入(含税)(账单应付款-赠卡金额-积分抵现金-现金券金额)(pos系统营业汇总表的销售收入)
                ,ds
    FROM edw_prd.dwd_trd_pos_bill_di
    WHERE substr(ds,1,6) = '${this_month}'
    AND pay_status = '2' --账单支付状态为已支付
    AND bill_origin_money <> actual_bill_money
    AND store_type = '大陆'
    ) as t
 left join 
    (select  store_type
            ,store_code
            ,pos_id
            ,free_charge_money_ti
            ,ignore_money_ti
            ,gift_card_money_ti
            ,gift_dish_money_ti
            ,other_discount_ti
            ,points_money_ti
            ,staff_discount_ti
            ,colg_stu_discount_ti
            ,hicard_discount_ti
    from edw_prd.dws_trd_bill_discount_detail_di
    where substr(ds,1,6) = '${this_month}'
    )as t_bill 
    on t.pos_id = t_bill.pos_id
 left join 
    (select pos_id
          ,org_table_num as table_num_assess_before
          ,table_num_assess
          ,sum(if(one_discount_type='公司行为优惠' and two_discount_type = '支付宝',discount_money,0))  AS colg_stu_discount_ti   --支付宝
          ,sum(if(one_discount_type='公司行为优惠' and two_discount_type = '捞币兑换',discount_money,0))  AS verify_reduce_money_2   --商城兑换优惠
          ,sum(if(one_discount_type='公司行为优惠' and two_discount_type = '会员权益',discount_money,0))  AS verify_reduce_money_1   --会员权益优惠
          ,sum(if(one_discount_type='公司行为优惠' and two_discount_type = '美团',discount_money,0))  AS verify_reduce_money_8   --美团
          ,sum(if(one_discount_type='公司行为优惠' and two_discount_type = '精准投放',discount_money,0))  AS verify_reduce_money_7   --精准投放优惠
          ,sum(if(one_discount_type='公司行为优惠' and two_discount_type = '抖音',discount_money,0))  AS verify_reduce_money_5   --抖音优惠
          ,sum(if(one_discount_type='公司行为优惠' and two_discount_type = '员工餐',discount_money,0)) AS   staff_discount_ti  --员工餐
          ,sum(if(one_discount_type='公司行为优惠' and two_discount_type = '私域',discount_money,0))  AS verify_reduce_money_6   --私域优惠
          ,sum(if(one_discount_type='公司行为优惠' and two_discount_type = '权益卡',discount_money,0))  AS verify_reduce_money_3   --权益卡优惠
          ,sum(if(one_discount_type='公司行为优惠' and two_discount_type = '快手',discount_money,0))  AS verify_reduce_money_4   --快手优惠
          ,sum(if(one_discount_type='公司行为优惠' and two_discount_type = '线上欢乐卡_嗨卡',discount_money,0)) AS   hicard_discount_ti  --嗨卡
          --,sum(if(one_discount_type='公司行为优惠' and two_discount_type = '其他',discount_money,0)) as verify_reduce_money_9
    from edw_prd.dwt_mbr_discount_money_detail_mi_analysis 
    where ms = '${this_month}'
    group by pos_id
          ,org_table_num
          ,table_num_assess
    ) as t_code 
on t.pos_id = t_code.pos_id
  LEFT JOIN 
    (select mbr_id
           ,ds 
           ,mbr_level_name
           ,mbr_name
    from cmdm.dim_mbr_basic  --会员信息表
    WHERE  substr(ds,1,6) = '${this_month}'
    )as t_basic  
ON t.mbr_id = t_basic.mbr_id and t.ds = t_basic.ds
group by t.busi_date                               -- 业务日期
       ,t_bill.store_type                          -- 门店类型
       ,t.store_code                               -- 门店编码
       ,t.pos_id                                   -- 账单主键ID
       ,t.bill_no                                  -- 账单编号
       ,t_basic.mbr_name                           -- 会员名称
       ,t_basic.mbr_level_name                     -- 会员等级
       ,t.sales_mode                               -- 销售模式
       ,t.table_no                                 -- 桌位名称
       ,t.busi_table_cou                           -- 营业桌数
       ,t_code.table_num_assess_before             -- 营业桌数(考核折合前)
       ,t_code.table_num_assess                    -- 营业桌数(考核)
       ,t.account_emp_name                         -- 结账服务员姓名
       ,t.bill_time                                -- 结账时间
       ,t.bill_origin_money                        -- 账单应付款
       ,t.actual_bill_money ;


