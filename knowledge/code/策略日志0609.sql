



--t1.version     --跑数版本
--      ,t1.store_code  --门店编码
--      ,t1.store_name  --门店名称
--      ,t1.material_code --物料编码
--      ,t1.material_name   --物料名称
--      ,t1.parent_category_name  --物料分类
--      ,GET_JSON_OBJECT(t2.calc_log,'$.route_categories') AS route_categories --策略路由物料分类
--      ,t2.order_type   --计算日 
--      ,t1.status  --状态码
--      ,t1.order_type  --订货方式
--      ,t1.data_status --数据状态码
--      ,cast(GET_JSON_OBJECT(t2.calc_log,'$.tgt_inv.fc_list') as string) AS dish_list
--,t1.real_order_num  --最终定货量
--,t1.spec_proportion --开货规格
--,t1.surplus_available_stock --计算时库存
--,t1.trans_inventory_all --计算时在途库存
--,t1.real_inventory      --实时库存
--,t1.trans_inventory_all_real    --实时在途
--,t1.change_amount_last1 --t-1日盘差
--,t1.change_amount       --今日盘差
--,t1.real_calc_sell      --今日实际出库
--,t1.receive             --今日领用
--,t1.trans_inventory_today   --今日在途
--,t1.trans_inventory_tomorrow    --今日已开
--,t1.sell_num_low        --低峰日均销量
--,t1.sell_num_hight      --高峰日均销量
--,t1.material_base_unit_code --基本单位编码
--,t1.material_base_unit_name --基本单位
--,t1.max_qty             --近30天最大出库
--,t1.open_num_low        --低峰日均开货量
--,t1.open_num_high       --高峰日均开货量
--,t1.one_low_goods_arrived   --单物料低峰到货
--,t1.one_tall_goods_arrived  --单物料高峰到货
--,t1.recent_ship_num     --最近一次开货的交货数
--,t1.recent_delivery_date1   --最近一次开货的交货日期
--,t1.safe_day --安全天数
--,GET_JSON_OBJECT(t2.calc_log,'$.tgt_inv.param_std') AS param_std    --标准差倍数
--,t1.deliver_date   --交货日期
--,t1.final_date     --实际可用日
--,t1.recent_order_forbid_date_cnt --备货天数
--,t1.onthewaynum     --非日配目标库存(基本单位)
--,t1.day_diff        --非日配备货天数
--,
SELECT 
'{"物料基础信息":'
||'{"跑数版本":"'|| t1.version
||'","门店编码":"' || t1.store_code
||'","门店名称":"' || t1.store_name
||'","物料编码":"' || t1.material_code 
||'","物料名称":"' || t1.material_name   
||'","物料分类":"' || t1.parent_category_name  
||'","策略路由物料分类":"' || GET_JSON_OBJECT(t2.calc_log,'$.route_categories')
||'","计算时间":"' || t2.currentdate   
||'","状态码":"' || t1.status  
||'","订货方式":"' || t1.order_type  
||'","数据状态码":"' || t1.data_status 
||'"},"菜品信息及预测":' || cast(GET_JSON_OBJECT(t2.calc_log,'$.tgt_inv.fc_list') as string)
||',"库存及销量信息":{"最终定货量":"'||NVL(t1.real_order_num,'')
||'","开货规格":"'||NVL(t1.spec_proportion,'')
||'","计算时库存":"'||NVL(t1.surplus_available_stock,'')
||'","计算时在途库存":"'||NVL(t1.trans_inventory_all,'')
||'","实时库存":"'||NVL(t1.real_inventory,'')
||'","实时在途":"'||NVL(t1.trans_inventory_all_real,'')
||'","t-1日盘差":"'||NVL(t1.change_amount_last1,'')
||'","今日盘差":"'||NVL(t1.change_amount,'')
||'","今日实际出库":"'||NVL(t1.real_calc_sell,'')
||'","今日领用":"'||NVL(t1.receive,'')
||'","今日在途":"'||NVL(t1.trans_inventory_today,'')
||'","今日已开":"'||NVL(t1.trans_inventory_tomorrow,'')
||'","低峰日均销量":"'||NVL(t1.sell_num_low,'')
||'","高峰日均销量":"'||NVL(t1.sell_num_hight,'')  
||'","基本单位编码":"'||NVL(t1.material_base_unit_code,'')
||'","基本单位":"'||NVL(t1.material_base_unit_name,'')
||'","近30天最大出库":"'||NVL(t1.max_qty,'')
||'","低峰日均开货量":"'||NVL(t1.open_num_low,'')
||'","高峰日均开货量":"'||NVL(t1.open_num_high,'')
||'","单物料低峰到货":"'||NVL(t1.one_low_goods_arrived,'')
||'","单物料高峰到货":"'||NVL(t1.one_tall_goods_arrived,'')
||'","最近一次开货的交货数":"'||NVL(t1.recent_ship_num,'')
||'","最近一次开货的交货日期":"'||NVL(t1.recent_delivery_date1,'')
||'"},"目标库存计算":{"订货方式":"'||NVL(t1.order_type,'')
||'","安全天数":"' || NVL(t1.safe_day,'')  
||'","标准差倍数":"'||NVL(GET_JSON_OBJECT(t2.calc_log,'$.tgt_inv.param_std'),'')
||'","交货日期":"'||NVL(t1.deliver_date,'')
||'","实际可用日":"'||NVL(t1.final_date,'')
||'","备货天数":"'||NVL(t1.recent_order_forbid_date_cnt,'')
||'","非日配目标库存(基本单位)":"'||NVL(t1.onthewaynum,'')
||'","非日配备货天数":"'||NVL(t1.day_diff,'')
||'"},"目标库存模块":{"近30天最大出库":"'||NVL(t1.max_qty,'')
||'","基本单位编码":"'||NVL(material_base_unit_code,'')
||'","基本单位名称":"'||NVL(material_base_unit_name,'')
||'","平均高销":"'||NVL(GET_JSON_OBJECT(t2.calc_log,'$.hood.avg_hight_dailysales'),'')
||'","平均低销":"'||NVL(GET_JSON_OBJECT(t2.calc_log,'$.hood.avg_low_dailysales'),'')
||'","日期类型":'||NVL(GET_JSON_OBJECT(t2.calc_log,'$.hood.date_type_list'),'""')
||',"备货周期":"'||NVL(t1.leading_time,'')
||'","最大目标库存":"'||NVL(t1.max_target_inventory,'')
||'","最小目标库存":"'||NVL(t1.min_target_inventory,'')
||'","目标库存":"'||NVL(GET_JSON_OBJECT(calc_log,'$.fc_inv.target_inventory'),'')
||'","日期性质":"'||NVL(is_weekend,'')
||'","ABC品":"'||NVL(GET_JSON_OBJECT(calc_log,'$.tgt_inv.divides'),'')
||'","标准差":"'||NVL(GET_JSON_OBJECT(calc_log,'$.fc_inv.param_std'),'')
||'","实际可用日":"'||NVL(t1.final_date,'')
||'","安全天数":"'||NVL(t1.safe_day,'')
||'","菜品状态":'||NVL(GET_JSON_OBJECT(t2.calc_log,'$.tgt_inv.dish_status'),'')
||',"下一订单日":"'||NVL(GET_JSON_OBJECT(t2.calc_log,'$.tgt_inv.next_order_date'),'')
||'","最近订单日期":"'||NVL(GET_JSON_OBJECT(t2.calc_log,'$.tgt_inv.recent_order_forbid_date_cnt'),'')
||'","禁止开货日期列表":"'||NVL(GET_JSON_OBJECT(t2.calc_log,'$.tgt_inv.order_forbid_date_list'),'')
||'","实时库存":"'||NVL(t1.real_inventory,'')
||'","交货日期":"'||NVL(deliver_date,'')
||'"},"期初库存模块":{"期初库存":"'||NVL(GET_JSON_OBJECT(calc_log,'$.fc_inv.beginning_inventory'),'')
||'","真实库存":"'||NVL(GET_JSON_OBJECT(calc_log,'$.real_inventory'),'')
||'","剩余库存":"'||NVL(GET_JSON_OBJECT(calc_log,'$.fc_inv.residue'),'')
||'","在途库存":"'||NVL(GET_JSON_OBJECT(calc_log,'$.fc_inv.trans_inventory_all'),'')
||'","在途库存明细":'||NVL(GET_JSON_OBJECT(calc_log,'$.fc_inv.trans_inventory'),'')
||',"截止日期":"'||NVL(GET_JSON_OBJECT(calc_log,'$.fc_inv.expiration_date'),'')
||'","今日已出库":"'||NVL(GET_JSON_OBJECT(calc_log,'$.fc_inv.real_calc_sell'),'')
||'"},"扣减&安全库存模块":{"目标库存":"'||NVL(GET_JSON_OBJECT(calc_log,'$.deduct.target_inventory'),'')
||'","期初库存":"'||NVL(GET_JSON_OBJECT(calc_log,'$.deduct.beginning_inventory'),'')
||'","品类名称":"'||NVL(GET_JSON_OBJECT(calc_log,'$.deduct.category_name'),'')
||'","父类名称":"'||NVL(GET_JSON_OBJECT(calc_log,'$.deduct.parent_category_name'),'')
||'","安全库存":"'||NVL(GET_JSON_OBJECT(calc_log,'$.deduct.safe_inventory'),'')
||'","原始扣减":"'||NVL(GET_JSON_OBJECT(calc_log,'$.deduct.deduct_last'),'')
||'","最终扣减":"'||NVL(GET_JSON_OBJECT(calc_log,'$.deduct.deduct'),'')
||'"},"规格模块":{"原始规格":'||NVL(t3.unit_no,'""')
||',"推荐规格":"'||NVL(GET_JSON_OBJECT(calc_log,'$.rslt_spec.order_unit_code'),'')
||'","规格数量":"'||NVL(GET_JSON_OBJECT(calc_log,'$.rslt_spec.order_result_with_spec'),'')
||'","获取期初库存":"'||NVL(GET_JSON_OBJECT(calc_log,'$.rslt_spec.order_result_with_begin_after'),'')
||'","单位详情":'||NVL(GET_JSON_OBJECT(calc_log,'$.rslt_spec.transfer_dic'),'')
||',"规格编码":"'||NVL(GET_JSON_OBJECT(calc_log,'$.rslt_spec.source_code'),'')
||'","业务类型":"'||NVL(GET_JSON_OBJECT(calc_log,'$.rslt_spec.business_type'),'')
||'"},"兜底模块":{"最近订单日期":"'||NVL(GET_JSON_OBJECT(t2.calc_log,'$.hood.old_recommend_num'),'')
||'","备货天数":"'||NVL(t1.recent_order_forbid_date_cnt,'')
||'","推荐量":"'||NVL(GET_JSON_OBJECT(calc_log,'$.hood.recommend_num_with_tran'),'')
||'","修正订货数":"'||NVL(GET_JSON_OBJECT(calc_log,'$.hood.new_recommend_num'),'')
||'","转换目标库存":"'||NVL(GET_JSON_OBJECT(calc_log,'$.hood.new_beginning_inventory'),'')
||'","修正类型":"'||NVL(GET_JSON_OBJECT(calc_log,'$.hood.method_reson'),'')
||'","标识":"'||NVL(GET_JSON_OBJECT(calc_log,'$.hood.hood_flag'),'')
||'","平均高销":"'||NVL(GET_JSON_OBJECT(calc_log,'$.hood.avg_hight_dailysales'),'')
||'","平均低销":"'||NVL(GET_JSON_OBJECT(calc_log,'$.hood.avg_low_dailysales'),'')
||'","30天最高销量":"'||NVL(GET_JSON_OBJECT(calc_log,'$.hood.max_qty'),'')
||'","30天日配最大开货量":"'||NVL(t3.max_qty,'')
||'","昨日销量":"'||NVL(GET_JSON_OBJECT(calc_log,'$.hood.open_num_today'),'')
||'","日期类型":'||NVL(GET_JSON_OBJECT(t2.calc_log,'$.hood.date_type_list'),'""')
||',"T日参考销量":"'||NVL(GET_JSON_OBJECT(calc_log,'$.hood.today_out'),'')
||'","T+1日参考销量":"'||NVL(GET_JSON_OBJECT(calc_log,'$.hood.tommorrow_out'),'')
||'","T日高低峰参考均销量":"'||NVL(t1.sell_num_avg_today,'')
||'","T+1日高低峰参考均销量":"'||NVL(t1.sell_num_avg_tomorrow,'')
||'","T+2日高低峰参考均销量":"'||NVL(t1.sell_num_avg_after_tomorrow,'')
||'","T-1日高低峰参考均销量":"'||NVL(t1.sell_num_avg_yesterday,'')
||'","海豹配置系数min_cot":"'||NVL(GET_JSON_OBJECT(calc_log,'$.hood.min_cot'),'')
||'","海豹配置系数max_cot":"'||NVL(GET_JSON_OBJECT(calc_log,'$.hood.max_cot'),'')
||'","销售日类型":"'||NVL(GET_JSON_OBJECT(calc_log,'$.hood.data_flag'),'')
||'","未来销售预测":'||NVL(GET_JSON_OBJECT(calc_log,'$.hood.calc_date_sale_log'),'')
||'","订货方式":"'||NVL(GET_JSON_OBJECT(calc_log,'$.hood.hood_order_type'),'')
||'","采纳类型":"'||NVL(GET_JSON_OBJECT(calc_log,'$.hood.new_hood_type_low_apply'),'')
||'","偏好比例":"'||NVL(GET_JSON_OBJECT(calc_log,'$.hood.order_real_rate'),'')
||'","偏好下单数":"'||NVL(GET_JSON_OBJECT(calc_log,'$.hood.order_date_real_order'),'')
||'","近2周下单习惯":"'||NVL(GET_JSON_OBJECT(calc_log,'$.hood.order_real_json'),'') 
||'}'
||'}'
FROM alg_prd.ads_algo_material_recommend_check_df AS t1
 JOIN alg_prd.ads_algo_material_recommend_num_di AS t2 
   ON t1.store_code = t2.store_code 
  AND t1.material_code = t2.material_code
  AND t1.version = t2.version
  AND t2.ds=20250609
 JOIN alg_prd.dwd_strategy_inputdata_remake AS t3 
   ON t3.ds=2025060911
  AND t1.shop_id = t3.pos_store_id
  AND t1.material_code = t3.material_code
WHERE t1.ds=2025060911 
  AND t1.store_name = '南京一店'
limit 10
;



SELECT 
'","是否直送":"'||NVL(GET_JSON_OBJECT(calc_log,'$.rslt_spec.business_type'),'')
--||',"备货周期":"'||NVL(t1.leading_time,'')
,'","期初库存":"'||NVL(GET_JSON_OBJECT(calc_log,'$.fc_inv.beginning_inventory'),'')
,'","真实库存":"'||NVL(GET_JSON_OBJECT(calc_log,'$.real_inventory'),'')
,'","在途库存":"'||NVL(GET_JSON_OBJECT(calc_log,'$.fc_inv.trans_inventory_all'),'')
,'","在途库存":"'||NVL(GET_JSON_OBJECT(calc_log,'$.fc_inv.trans_inventory'),'')
,'","截止日期":"'||NVL(GET_JSON_OBJECT(calc_log,'$.fc_inv.expiration_date'),'')
,'","今日已出库":"'||NVL(GET_JSON_OBJECT(calc_log,'$.fc_inv.real_calc_sell'),'')
FROM alg_prd.ads_algo_material_recommend_num_di AS t2  
WHERE t2.ds=20250609
  AND t2.shopname = '南京一店'
  limit 100

SELECT *
FROM alg_prd.ads_algo_material_recommend_check_df AS t1 
WHERE t1.ds=2025060911 
  AND t1.store_name = '南京一店'
limit 100
--targetInventory.py 目标库存
--beginningInventory.py 期初库存
--deduct.py  扣减
--safeInventory.py 安全库存
--spec.py 规格
--hood.py 兜底
--postOrProcess.py 后处理 运筹 暂不考虑


SELECT *
FROM alg_prd.ads_algo_material_recommend_num_di AS t2  
WHERE t2.ds=20250609
AND t2.shopname = '南京一店'
limit 100
;

SELECT pos_store_id,material_code,COUNT(*)
FROM alg_prd.dwd_strategy_inputdata_remake AS t2  
WHERE t2.ds=2025061110
GROUP BY pos_store_id,material_code HAVING COUNT(*)>1
;


