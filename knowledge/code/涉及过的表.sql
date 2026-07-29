--odps sql 
--********************************************************************--
--创建时间:2023-05-12 09:34:18
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--进销存

ads_itm_dish_sale_task_shop_mi--

edw_prd.dwd_trd_order_di--点餐下单表

udi.ods_chain_scm_collect_df--员工领用明细

udi.ods_chain_scm_material_category_rel_df --物料分类表

udi.ods_chain_scm_material_change_record_df --库存流水明细表

udi.ods_chain_scm_inventory_count_details_df --库存盘点明细

udi.ods_chain_scm_material_category_rel_df --物料分类表

udi.ods_supply_scm_material_unit_conversion_view_df --物料单位换算表

udi.ods_supply_scm_unit_view_df --单位码表

dim_pub_store_basic--店铺基本信息维度表模型表

--会员数据:
uds.ads_mbr_tripartite_coupon_di --抖音美团优惠券营销数据

cmdm.dim_mbr_basic --会员维表（udi.ods_mbr_basic_df -- ods会员）

edw_prd.dws_mbr_belong_df --全量归属门店数据

edw_prd.dws_mbr_score_growth_df --会员捞币成长值日表(会员日表)

edw_prd.dwd_mbr_growth_detail_di --会员成长值明细表(捞币扣减)

edw_prd.dwd_trd_pos_bill_di --pos账单表

cmdm.dim_pub_store_basic --门店轻度汇聚表

edw_prd.dws_mbr_bill_df --会员消费汇总表

--埋点数据
src_himall_order_di --商城订单

dwd_trd_ldhh_order_hi --外卖订单

src_emr_events_di --火山埋点

--商城核销

edw_prd.dwd_mbr_card_detail_df --夜宵卡（嗨捞卡明细表）

uds.ads_himall_order_goods_df --会员商城兑换购买表

edw_prd.dwd_mbr_coupon_record_df --券核销明细

dws_mbr_consume_info_mf--会员消费轻度汇总表(三个月总消费频次、最后一次消费门店...)

uds.ads_itm_oversea_score_exchange_di --海外会员积分兑换表

edw_prd.dwd_trd_score_exchg_abroad_di --海外积分兑换详情表

--黑产
udi.src_mbr_black_record_hf --黑产记录

ads_mbr_abnormal_operator_mi --疑似员工积分表
ads_pub_grant_store_df --最新店铺基本信息表
uds.ads_pub_store_basic_df --店铺基本信息维度表模型表

udi.src_cust_info_collection_hi --会员到店

--BI
ads_trd_pos_bill_alldiscount_di --BI上的pos表

--排号
ads_trd_store_row_number_di--排号



