--odps sql 
--********************************************************************--
--创建时间:2023-06-29 10:18:25
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


-- 康乐
edw_prd.dwd_trd_pos_bill_di:订单表
edw_prd.dwd_trd_pos_paybill_di:支付方式表[pos_id]
edw_prd.dwd_trd_order_di:点餐下单表[pos_id]
cmdm.dim_pub_store_basic:门店基本信息表[store_code]
cmdm.dim_mbr_basic:会员基本信息表[mbr_id]
edw_prd.dwd_mbr_score_detail_di:会员捞币明细表

udi.src_cust_info_collection_di:顾客到店记录表[customer_key=mbr_id]
edw_prd.dws_mbr_belong_df:会员归属门店表p[mbr_id,store_code]
edw_prd.dws_mbr_bill_df:会员消费汇总表
udi.ods_pos_pro_voucher_operate_df:优惠券发放及核销表
udi.ods_marketing_activity_df:活动信息表
udi.ods_marketing_benefit_record_df:活动权益放发明细表
udi.ods_marketing_coupon_df:券核销原始表
edw_prd.dwd_mbr_coupon_record_df:券核销明细表[宽表]
udi.ods_marketing_coupon_template_df 优惠券模板表



销售类
edw_prd.dwd_trd_pos_bill_di 账单表，主要营业数据
edw_prd.dwd_trd_pos_paybill_di，支付方式表，根据pos_id跟账单表关联
edw_prd.dwd_trd_order_di 菜品消费表，根据pos_id跟账单表关联
cmdm.dim_itm_dish 店品字典表 mdm_dish_id 唯一键
udi.src_pos_pro_table_bill_hi 账单表，小时级别



菜品类
ikms_dish_standard_rel 成品菜门店
ods_ikms_dish_standard_rel_df 成品菜列表
udi.ods_ckms_shop_factory_relation_df 成品菜门店-工厂映射关系
udi.ods_aidish_tb_dish_bom_di 菜品bom表
udi.ods_aidish_tb_dish_bom_detail_di 菜品bom明细表
udi.ods_ipms_wf_task_record_df菜品上架任务
ods_ipms_wf_task_record_detail_df菜品上架任务明细

门店类
cmdm.dim_pub_store_basic 门店字典表 
alg_prd.ods_store_around_poi_mf 门店周边poi信息

会员
cmdm.dim_mbr_basic 会员信息表
dwd_mbr_score_detail_di 积分流水表
udi.src_cust_info_collection_di 会员登录表 

进销存废
udi.ods_chain_scm_outbound_detail_di 开货表，从蜀海同步而来
udi.ods_chain_scm_open_cargo_detail_df 出库表，从进销存系统来，销售出库是从pos系统的菜品订单数据推算而来的

udi.ods_supply_scm_material_unit_conversion_view_df 蜀海和进销存系统的原料品转换
ads_itm_sell_out_increase_di 沽清表
udi.ods_chain_scm_inventory_count_details_df 盘点数据

人效
uat_fin_store_salary_mi  门店员工月薪表
udi.ods_zhyy_wisdom_shop_ic_data_di 计件打卡表
ods_zhyy_wisdom_position_hand_device_df 打卡设备关联表
ods_zhyy_wisdom_hand_device_data_df 上下班打卡表

营销
uds.ads_mbr_coupon_record_di 账单用券表
udi.ods_pos_pro_voucher_operate_df 发券及核销表
udi.ods_marketing_activity_df
udi.ods_marketing_benefit_record_df
udi.ods_marketing_coupon_df 券核销原始表
edw_prd.dwd_mbr_coupon_record_df 券核销
ods_marketing_coupon_template_df 券


公共
alg_prd.ods_future_weather_info_di 天气数据
udi.ods_kunlun_epidemic_effect_df 疫情信息
