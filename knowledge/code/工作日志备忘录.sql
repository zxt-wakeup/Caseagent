消耗品
理论库存 ads_small_scm_should_inventory_bi_di


日常盘点任务下发
scm_customer_product_rel_temp
scm_customer_product_rel_temp_v2
ads_small_scm_should_inventory_bi_di 理论库存


特殊品类预测白名单表 src_forecast_special_dish_type_df

铁舰 pos报警新增门店白名单
--select config_value from scm_cloud_config where  config_name = 'bomChannelWhiteList'
select config_value from scm_cloud_config where  config_name = 'posReduceNew'

铁舰 推送核查日志信息 de_jxc_ads_check_strategy_log_di

--蜀海是否可开货
select *
from scm_open_goods_shop_material
where material_code = '4031657'
  AND shop_name = '上饶二店'

盘点超24小时给库管发信息报警任务 ods_feishu_recieve_48h_reminder

近14天进销数据 kpad展示 ads_jxc_scm_shop_material_purchase_sales_df

高低峰销量 ads_algo_material_avg_dailysales_new_df

侯玉杰海外sap同步 搜索 侯玉杰_海外SAP同步_暂时

大盘门店物料任务 小时周期任务 搜索 ads_ixc_scm_stock_large_market_hi de_jxc_ads_ixc_scm_stock_large_market_hi

POS预占和退菜、出库数据不一致告警(创建时间<48小时)统计数据报警 搜索 ads_scm_bk_scm_exception_report_di

POS结账后预占未释放告警 搜索 ads_scm_monitor_pos_order_checkout_df

OS预占和退菜、出库数据不一致告警 搜索 ads_scm_monitor_pos_order_occupied_df

POS报警四则
ads_scm_monitor_pos_order_occupied_df_v1 一、历史12小时POS下单后未完成预占告警
ads_scm_monitor_pos_order_occupied_df_v2 二、历史12小时POS结账后未完成扣减告警
ads_scm_monitor_pos_order_occupied_df 三、历史72-96小时POS订单超时未完结告警
ads_scm_bk_scm_exception_report_di 四、历史72-96小时POS订单超时未完结统计

物料分类明细表 搜索 ads_jxc_material_grading_df

每月2次大盘库存同步 搜索 uds.ads_supply_sap_inentory_snapshot_df

提醒门店盘点任务 李阳 de_feishu_remind_liyang_di
提醒门店盘点任务 给库管 后堂经理发信息 ads_jxc_inventory_alarm_18_20_hf


盘点用的物料清单+版本号 搜索 uds.scm_customer_product_rel_temp 腾龙已经修改为获取最近版本号
是T+1的，如果需要一天抽取多次，目前只有src_shuhai_t_hi_order_item_di 内销订单表影响到，修改的话需要看下游是否影响
scm_customer_product_rel_temp 为每日日常盘点任务
scm_customer_product_rel_temp_2 为门店自定义盘点物料白名单任务

物料单位数据推送 搜索 
de_adb_supply_scm_material_unit_conversion_view_df
de_ads_supply_scm_material_unit_conversion_view_df
de_supply_ads_supply_scm_unit_view_df

DW2.4库存大盘（大盘任务门店物料表） 搜索 ads_ixc_scm_stock_large_market_hi 间隔2小时更新

机器人冻结/解冻任务
de_feishu_inventory_big_gap_df
de_feishu_inventory_detail_bypic_df
de_feishu_boss_inventory_detail_bypic_df
de_feishu_region_fail_check_store_df
de_feishu_boss_region_fail_check_store_df
de_feishu_region_check_inventory_df

通报机器人群url udi手动业务流程 manual_region_webhook_url

飞书群报警 需更换大区信息的任务
ads_itm_store_inventory_detail_di
ads_itm_store_inventory_detail_di_diff
ads_itm_region_inventory_log_di
de_feishu_inventory_big_gap_df
de_feishu_total_no_check_store_df

DW2.4项目 物料数据推送 搜索 ads_ixc_scm_stock_large_market_hi

月度大盘 搜索 de_supply_ads_supply_sap_inentory_snapshot_df


侯玉杰国内sap同步
src_sap_ipms_zpp027_hi
de_ads_jxc_material_new_hf


高低峰剔除节假日
ads_algo_material_avg_dailysales_fix_df
ads_algo_material_avg_dailysales_new_df
ads_algo_material_recommend_check_df

推送单位转换视图
de_ads_supply_scm_material_unit_conversion_view_df scm_material_unit_conversion_bk


蜀海商品平台测试数据
w_stored_item
w_location
w_item_master
w_warehouse
w_item_unit
t_product_storehouse_rel
t_storehouse





    SELECT split_part(txzt_text,',',2,2) AS dish_code 
        FROM (
            (SELECT REPLACE(REPLACE(REPLACE(REPLACE(txzt_text,'[',''),'\'',''),']',''),' ','') AS txzt_text
              FROM alg_prd.src_forecast_special_dish_type_df 
             WHERE ds = MAX_PT('alg_prd.src_forecast_special_dish_type_df') )
        )

SELECT *
FROM alg_prd.ads_jxc_scm_shop_material_purchase_sales_df
WHERE ds >= 20250513
  AND shop_id = '459405686DA4A795000163E06011D01C'
  and material_code = '3004563'

SELECT *
FROM cmdm.dim_pub_store_basic 
WHERE ds = 20250519
