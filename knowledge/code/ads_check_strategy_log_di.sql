--@exclude_input=argo_2.dwd_consume_material_change_df
--odps sql 
--********************************************************************--
--创建时间:2026-01-09 14:41:31
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE table argo_2.ads_check_strategy_log_di PARTITION(ds='${todayhh}')
SELECT 
'400001' AS entity_type --'400001',
,t1.data_id AS entity_id --'data_id',
,'1' AS op_type --'1',
,'算法计算核查' AS op_remark --'算法计算核查',
,'算法系统推送' AS operator --'算法系统推送',
,'400' AS application_id --'400',
,'算法' AS application_name --'算法',
,GETDATE() AS op_time --'操作时间',
,t1.version     --跑数版本
,t1.store_code  --门店编码
,t1.store_name  --门店名称
,t1.material_code --物料编码
,t1.material_name   --物料名称
,t1.parent_category_name  --物料分类
,GET_JSON_OBJECT(t2.calc_log,'$.route_categories') AS route_categories --策略路由物料分类
,t2.currentdate    --计算时间
,t1.status  --状态码
,t1.order_type  --订货方式
,t1.data_status --数据状态码
,cast(GET_JSON_OBJECT(t2.calc_log,'$.tgt_inv.fc_list') as string) AS dish_list    --菜品信息及预测
,t1.real_order_num  --最终定货量
,t1.spec_proportion --开货规格
,t1.surplus_available_stock --计算时库存
,t1.trans_inventory_all --计算时在途库存
,t1.real_inventory      --实时库存
,t1.trans_inventory_all_real    --实时在途
,t1.change_amount_last1 --t-1日盘差
,t1.change_amount       --今日盘差
,t1.real_calc_sell      --今日实际出库
,t1.receive             --今日领用
,t1.trans_inventory_today   --今日在途
,t1.trans_inventory_tomorrow    --今日已开
,t1.sell_num_low        --低峰日均销量
,t1.sell_num_hight      --高峰日均销量
,t1.material_base_unit_code --基本单位编码
,t1.material_base_unit_name --基本单位
,t1.max_qty             --近30天最大出库
,t1.open_num_low        --低峰日均开货量
,t1.open_num_high       --高峰日均开货量
,t1.one_low_goods_arrived   --单物料低峰到货
,t1.one_tall_goods_arrived  --单物料高峰到货
,t1.recent_ship_num     --最近一次开货的交货数
,t1.recent_delivery_date1   --最近一次开货的交货日期
,t1.safe_day --安全天数
,GET_JSON_OBJECT(t2.calc_log,'$.tgt_inv.param_std') AS param_std    --标准差倍数
,t1.deliver_date   --交货日期
,t1.final_date     --实际可用日
,t1.recent_order_forbid_date_cnt --备货天数
,t1.onthewaynum     --非日配目标库存(基本单位)
,t1.day_diff        --非日配备货天数
,NVL(GET_JSON_OBJECT(t2.calc_log,'$.hood.avg_hight_dailysales'),'') AS avg_hight_dailysales	--平均高销 
,NVL(GET_JSON_OBJECT(t2.calc_log,'$.hood.avg_low_dailysales'),'') AS avg_low_dailysales 	--平均低销 
,NVL(GET_JSON_OBJECT(t2.calc_log,'$.hood.date_type_list'),'""') AS date_type_list		--日期类型 
,NVL(t1.leading_time,'') AS leading_time			--备货周期 
,NVL(t1.max_target_inventory,'') AS max_target_inventory	--最大目标库存 
,NVL(t1.min_target_inventory,'') AS min_target_inventory	--最小目标库存 
,NVL(GET_JSON_OBJECT(calc_log,'$.fc_inv.target_inventory'),'') AS fc_inv_target_inventory	--目标库存 
,NVL(is_weekend,'') AS is_weekend					--日期性质 
,NVL(GET_JSON_OBJECT(calc_log,'$.tgt_inv.divides'),'') AS divides	--ABC品 
,NVL(GET_JSON_OBJECT(calc_log,'$.fc_inv.param_std'),'') AS param_std	--标准差
,NVL(GET_JSON_OBJECT(t2.calc_log,'$.tgt_inv.dish_status'),'') AS dish_status	--菜品状态 
,NVL(GET_JSON_OBJECT(t2.calc_log,'$.tgt_inv.next_order_date'),'') AS next_order_date	--下一订单日 
,NVL(GET_JSON_OBJECT(t2.calc_log,'$.tgt_inv.recent_order_forbid_date_cnt'),'') AS tgt_inv_recent_order_forbid_date_cnt	--最近订单日期 
,NVL(GET_JSON_OBJECT(t2.calc_log,'$.tgt_inv.order_forbid_date_list'),'') AS order_forbid_date_list		--禁止开货日期列表 
,NVL(GET_JSON_OBJECT(calc_log,'$.fc_inv.beginning_inventory'),'') AS fc_inv_beginning_inventory	--期初库存 
,NVL(GET_JSON_OBJECT(calc_log,'$.real_inventory'),'') AS log_real_inventory	--真实库存 
,NVL(GET_JSON_OBJECT(calc_log,'$.fc_inv.residue'),'') AS residue	--剩余库存 
,NVL(GET_JSON_OBJECT(calc_log,'$.fc_inv.trans_inventory_all'),'') AS trans_inventory_all	--在途库存 
,NVL(GET_JSON_OBJECT(calc_log,'$.fc_inv.trans_inventory'),'') AS trans_inventory		--在途库存明细 
,NVL(GET_JSON_OBJECT(calc_log,'$.fc_inv.expiration_date'),'') AS expiration_date		--截止日期 
,NVL(GET_JSON_OBJECT(calc_log,'$.fc_inv.real_calc_sell'),'') AS real_calc_sell		--今日已出库 
,NVL(GET_JSON_OBJECT(calc_log,'$.deduct.target_inventory'),'') AS target_inventory		--目标库存 
,NVL(GET_JSON_OBJECT(calc_log,'$.deduct.beginning_inventory'),'') AS deduct_beginning_inventory	--期初库存 
,NVL(GET_JSON_OBJECT(calc_log,'$.deduct.category_name'),'') AS category_name			--品类名称 
,NVL(GET_JSON_OBJECT(calc_log,'$.deduct.parent_category_name'),'') AS parent_category_name	--父类名称 
,NVL(GET_JSON_OBJECT(calc_log,'$.deduct.safe_inventory'),'') AS safe_inventory		--安全库存 
,NVL(GET_JSON_OBJECT(calc_log,'$.deduct.deduct_last'),'') AS deduct_last			--原始扣减 
,NVL(GET_JSON_OBJECT(calc_log,'$.deduct.deduct'),'') AS deduct	--最终扣减 
,NVL(t3.unit_no,'""') AS unit_no		--原始规格 
,NVL(GET_JSON_OBJECT(calc_log,'$.rslt_spec.order_unit_code'),'') AS order_unit_code	--推荐规格 
,NVL(GET_JSON_OBJECT(calc_log,'$.rslt_spec.order_result_with_spec'),'') AS order_result_with_spec		--规格数量 
,NVL(GET_JSON_OBJECT(calc_log,'$.rslt_spec.order_result_with_begin_after'),'') AS order_result_with_begin_after	--获取期初库存 
,NVL(GET_JSON_OBJECT(calc_log,'$.rslt_spec.transfer_dic'),'') AS transfer_dic		--单位详情 
,NVL(GET_JSON_OBJECT(calc_log,'$.rslt_spec.source_code'),'') AS source_code		--规格编码 
,NVL(GET_JSON_OBJECT(calc_log,'$.rslt_spec.business_type'),'') AS business_type		--业务类型 
,NVL(GET_JSON_OBJECT(t2.calc_log,'$.hood.old_recommend_num'),'') AS old_recommend_num	--最近订单日期 
,NVL(GET_JSON_OBJECT(calc_log,'$.hood.recommend_num_with_tran'),'') AS recommend_num_with_tran	--推荐量 
,NVL(GET_JSON_OBJECT(calc_log,'$.hood.new_recommend_num'),'') AS new_recommend_num		--修正订货数 
,NVL(GET_JSON_OBJECT(calc_log,'$.hood.new_beginning_inventory'),'') AS new_beginning_inventory	--转换目标库存 
,NVL(GET_JSON_OBJECT(calc_log,'$.hood.method_reson'),'') AS method_reson			--修正类型 
,NVL(GET_JSON_OBJECT(calc_log,'$.hood.hood_flag'),'') AS hood_flag				--标识 
,NVL(GET_JSON_OBJECT(calc_log,'$.hood.max_qty'),'') AS max_qty					--30天最高销量 
,NVL(t4.max_qty_in,'') AS max_qty_in		--30天日配最大开货量 
,NVL(GET_JSON_OBJECT(calc_log,'$.hood.open_num_today'),'') AS open_num_today	--昨日销量
,NVL(GET_JSON_OBJECT(calc_log,'$.hood.today_out'),'') AS today_out	--T日参考销量 
,NVL(GET_JSON_OBJECT(calc_log,'$.hood.tommorrow_out'),'') AS tommorrow_out	--T+1日参考销量 
,NVL(t1.sell_num_avg_today,'') AS sell_num_avg_today	--T日高低峰参考均销量 
,NVL(t1.sell_num_avg_tomorrow,'') AS sell_num_avg_tomorrow	--T+1日高低峰参考均销量 
,NVL(t1.sell_num_avg_after_tomorrow,'') AS sell_num_avg_after_tomorrow	--T+2日高低峰参考均销量 
,NVL(t1.sell_num_avg_yesterday,'') AS sell_num_avg_yesterday	--T-1日高低峰参考均销量 
,NVL(GET_JSON_OBJECT(calc_log,'$.hood.min_cot'),'') AS min_cot	--海豹配置系数min_cot
,NVL(GET_JSON_OBJECT(calc_log,'$.hood.max_cot'),'') AS max_cot	--海豹配置系数max_cot
,NVL(GET_JSON_OBJECT(calc_log,'$.hood.data_flag'),'') AS data_flag	--销售日类型
,NVL(GET_JSON_OBJECT(calc_log,'$.hood.calc_date_sale_log'),'') AS calc_date_sale_log	--未来销售预测 
,NVL(GET_JSON_OBJECT(calc_log,'$.hood.hood_order_type'),'') AS hood_order_type	--订货方式
,NVL(GET_JSON_OBJECT(calc_log,'$.hood.new_hood_type_low_apply'),'') AS new_hood_type_low_apply	--采纳类型 
,NVL(GET_JSON_OBJECT(calc_log,'$.hood.order_real_rate'),'') AS order_real_rate	--偏好比例  NVL(t4. order_real_rate,'')
,NVL(GET_JSON_OBJECT(calc_log,'$.hood.order_date_real_order'),'') AS order_date_real_order	--偏好下单数  NVL(t4.order_date_real_order,'')
,NVL(GET_JSON_OBJECT(calc_log,'$.hood.order_real_json'),'') AS order_real_json 	--近2周下单习惯 NVL(t4.order_real_json,'')
,NVL(t4.inventory_y,'') AS inventory_y  --库存是否可信
,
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
||'","消耗品期初盘点时间(消耗量智能判断)":"'||NVL(t5.t1,'')
||'","消耗品期末盘点时间(消耗量智能判断)":"'||NVL(t5.t2,'')
||'"},"目标库存模块":{"近30天最大出库":"'||NVL(t1.max_qty,'')
||'","基本单位编码":"'||NVL(t1.material_base_unit_code,'')
||'","基本单位名称":"'||NVL(t1.material_base_unit_name,'')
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
||'","禁止开货日期列表":'||NVL(GET_JSON_OBJECT(t2.calc_log,'$.tgt_inv.order_forbid_date_list'),'""')
||',"实时库存":"'||NVL(t1.real_inventory,'')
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
||'","30天日配最大开货量":'||NVL(t4.max_qty_in,'""')
||',"昨日销量":"'||NVL(GET_JSON_OBJECT(calc_log,'$.hood.open_num_today'),'')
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
||'","未来销售预测":'||NVL(GET_JSON_OBJECT(calc_log,'$.hood.calc_date_sale_log'),'0')
||',"策略昨日销量":'||NVL(t1.strategy_his_sales,'0')
||',"订货方式":"'||NVL(GET_JSON_OBJECT(calc_log,'$.hood.hood_order_type'),'')
||'","采纳类型":"'||NVL(GET_JSON_OBJECT(calc_log,'$.hood.new_hood_type_low_apply'),'')
||'","偏好比例":'||NVL(t4. order_real_rate,'""')
||',"偏好下单数":'||NVL(t4.order_date_real_order,'""')
||',"近2周下单习惯":'||NVL(t4.order_real_json,'""') 
||',"库存是否可信":"'||NVL(t4.inventory_y,'') 
||'"}'
||'}' AS log_content
FROM argo_2.ads_algo_material_recommend_check_df AS t1
LEFT JOIN (SELECT *
        FROM (SELECT *,row_number() OVER (PARTITION BY store_code, material_code,version ORDER BY version ASC) AS rn
            FROM argo_2.ads_material_recommend_num_di
            WHERE ds='${today}')
        WHERE rn=1) AS t2 
   ON t1.store_code = t2.store_code 
  AND t1.material_code = t2.material_code
  AND t1.version = t2.version
LEFT JOIN argo_2.dwd_strategy_inputdata_merge_hf AS t3 
   ON t3.ds='${todayhh}'
  AND t1.shop_id = t3.pos_store_id
  AND t1.material_code = t3.material_code
LEFT JOIN argo_2.dwd_algo_material_inspec_hood_df AS t4
   ON t4.ds='${today}'
  AND t1.shop_id = t4.pos_store_id
  AND t1.material_code = t4.material_code
LEFT JOIN argo_2.dwd_consume_material_change_df AS t5
   ON t5.ds= MAX_PT('argo_2.dwd_consume_material_change_df')
  AND t1.shop_id = t5.shop_id
  AND t1.material_code = t5.material_code
WHERE t1.ds='${todayhh}'
; 


INSERT OVERWRITE table argo_2.ads_check_strategy_log_di_error PARTITION(ds='${todayhh}')
SELECT 
    store_code,
  store_name,
  material_code,
  material_name
FROM argo_2.ads_check_strategy_log_di
WHERE ds='${todayhh}'
  AND GET_JSON_OBJECT(log_content, '$') IS NULL
  AND status = 0 
;