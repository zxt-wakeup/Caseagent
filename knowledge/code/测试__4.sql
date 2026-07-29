--odps sql 
--********************************************************************--
--创建时间:2023-08-10 18:19:19
--创建者:康乐 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


with mbr as
(select  *
from cmdm.dim_mbr_basic
WHERE  ds = '20230808'
and mbr_status_code = 0
AND  mbr_mobile  = '15010585097'）
,bill as 
(select pos_id  --桌台账单ID
      ,store_code --店铺ID
      ,store_name --店铺名称
      ,open_time --开台时间
      ,bill_time   --结账时间
      ,busi_date  --营业日期
      ,bill_no --账单编号
      ,mbr_id --会员ID
      ,pay_status --账单支付状态
      ,sales_mode --销售模式（1=堂吃，2=外卖，3=外送）
      ,table_no --桌位名称
      ,parent_id --父桌台
      ,account_emp_id  --结账服务员ID
      ,stand_emp_id  --看台服务员ID
      ,time_region --开台时间四个时段
      ,time_slot   --分24小时
      ,is_empl_dining  --是否员工餐(1是 0否)
      ,is_ustu_discount   --是否大学生优惠支付(1是 0否)
      ,discount_rate --账单折扣率
      ,person_cou  --就餐人数
      ,store_type   --门店类别（大陆、非大陆）
      ,receivable_money  --应收
      ,actual_bill_money  --实际收入
      ,taxation_money --税金
from edw_prd.dwd_trd_pos_bill_di  --账单表
WHERE ds = '20230808'
and store_type= '大陆')


select *
FROM udi.src_cust_info_collection_di
WHERE  ds = '20230808'
AND customer_key = 'n-33623546'

SELECT 
        company_id  --商户ID
        ,shop_id  --门店ID
        ,voucher_code  --优惠券编码
        ,discount_price  --优惠金额
        ,voucher_name  --优惠券名称
        ,shop_code  --菜品编码
        ,enable_bi  --菜品是否使用优惠券:Y是，N否
        ,member_id  --会员id
        ,create_time  
        ,modifier_id  
        ,modify_time  
        ,ts  --时间戳
        ,dr  --删除标志
        ,check_code  --账单id
        ,state  --0=核销，1=冲正
        ,voucher_type  --优惠卷类型
FROM udi.ods_pos_pro_voucher_operate_df
WHERE ds = '20230808'



