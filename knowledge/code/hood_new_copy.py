#!/usr/bin/env python
# coding: utf-8
"""当前统一 Hood 代码与最原始 hood.py 的内联教学对照版。

展示规则：每个部分先放最原始代码，再在其下方放当前新代码。
原代码全部带最初行号并已注释；新代码保持可执行。
为保证别名执行时 ShortNew 已定义，展示顺序先从 strategyHoodShortNew 开始。
"""

# 【原文件头用途】声明原脚本解释器和 UTF-8 编码。
# [最原始 hood.py L0001] #!/usr/bin/env python
# [最原始 hood.py L0002] # coding: utf-8
# 【原依赖用途】最原始文件导入 json/datetime/math、strategyBase、builtins 和 pandas，供六套分类逻辑使用。
# [最原始 hood.py L0003] # 兜底策略，根据运营hood同学的经验总结的策略
# [最原始 hood.py L0004] import json, datetime, math
# [最原始 hood.py L0005] from strategyBase import strategyBase
# [最原始 hood.py L0006] import builtins
# [最原始 hood.py L0007] import pandas as pd
# 【新依赖用途】统一版本只需要 JSON、日期、数学运算和策略父类；已删除逻辑对应的 builtins、pandas 不再导入。
import json, datetime, math
from strategyBase import strategyBase

# 【最原始 strategyHoodShortNew 前置行】保留原文件中该类前面的空行或业务说明。
# [最原始 hood.py L0023]
# [最原始 hood.py L0024]
# [最原始 hood.py L0025]
# ============================================================================
# 【原类 strategyHoodShortNew】
# 【原类用途】最原始的新版短保兜底类，也是当前统一逻辑的来源。
# 【原类处理内容】原类除库存主链路外还包含物料编码、历史学习、异常修正等大量特例；新类只保留通用库存兜底。
# 【说明】以下内容来自最原始 hood.py，仅增加行号注释前缀，不参与执行。
# ============================================================================
# [最原始 hood.py L0026] class strategyHoodShortNew(strategyBase):
# 【原方法 strategyHoodShortNew.__init__ 用途】初始化策略对象。
# 【原方法 strategyHoodShortNew.__init__ 处理内容】调用父类初始化，并在需要时保存业务日期供后续日期计算。
# [最原始 hood.py L0027]     def __init__(self, ds):
# [最原始 hood.py L0028]         super(strategyHoodShortNew, self).__init__(ds)
# [最原始 hood.py L0029]         self.ds = ds
# [最原始 hood.py L0030]
# 【原方法 strategyHoodShortNew.calDeltaDate 用途】计算日期偏移。
# 【原方法 strategyHoodShortNew.calDeltaDate 处理内容】把 YYYYMMDD 转成日期对象，增加或减少天数后再格式化返回。
# [最原始 hood.py L0031]     def calDeltaDate(self, ds, delta):
# [最原始 hood.py L0032]         # 销售日=订货日+leading time+1(晚上到货)；如果leading time ==0,则默认为1
# [最原始 hood.py L0033]         strTime = datetime.datetime.strptime(str(ds), "%Y%m%d")
# [最原始 hood.py L0034]         saledate = strTime + datetime.timedelta(days=delta)
# [最原始 hood.py L0035]         new_ds = saledate.strftime("%Y%m%d")
# [最原始 hood.py L0036]         return new_ds
# [最原始 hood.py L0037]
# 【原方法 strategyHoodShortNew.fixData 用途】检查兜底所需基础数据。
# 【原方法 strategyHoodShortNew.fixData 处理内容】读取规格、BOM 和上游规格状态；原逻辑部分分类还允许散货绕过校验。
# [最原始 hood.py L0038]     def fixData(self, x):
# [最原始 hood.py L0039]         err_log = {}
# [最原始 hood.py L0040]         im_data = json.loads(x["calc_log"])
# [最原始 hood.py L0041]         spec_status = im_data["rslt_spec"]["status"]
# [最原始 hood.py L0042]
# [最原始 hood.py L0043]         if (len(x["spec"]) == 2 or len(x["bom"]) == 2 or spec_status == 1) and float(x["if_clutter"]) != 1:
# [最原始 hood.py L0044]             err_log["status"] = 1
# [最原始 hood.py L0045]             err_log["spec"] = x["spec"]
# [最原始 hood.py L0046]             err_log["bom"] = x["bom"]
# [最原始 hood.py L0047]             status = 1
# [最原始 hood.py L0048]         else:
# [最原始 hood.py L0049]             status = 0
# [最原始 hood.py L0050]         return status, err_log
# [最原始 hood.py L0051]
# 【原方法 strategyHoodShortNew.spec 用途】完成单位换算和订货规格取整。
# 【原方法 strategyHoodShortNew.spec 处理内容】按换算分子分母转换数量，再结合分类阈值、物料标志或包装配置向上/向下取整。
# [最原始 hood.py L0052]     def spec(self, x, new_recommend_num, transfer_dic, order_unit_code, hood_flag):
# [最原始 hood.py L0053]         order_result = float(new_recommend_num)
# [最原始 hood.py L0054]         unit_denominator = float(transfer_dic['unit_denominator']) if 'unit_denominator' in transfer_dic else 1.0
# [最原始 hood.py L0055]         unit_molecule = float(transfer_dic['unit_molecule']) if 'unit_molecule' in transfer_dic else 1.0
# [最原始 hood.py L0056]         round_unit_code = x['round_unit_code']
# [最原始 hood.py L0057]         round_safe = float(x['round_safe'])
# [最原始 hood.py L0058]         round_threshold = float(x['round_threshold'])
# [最原始 hood.py L0059]
# [最原始 hood.py L0060]         order_result_with_spec = (order_result * unit_denominator) / unit_molecule
# [最原始 hood.py L0061]
# [最原始 hood.py L0062]         #### 空值处理
# [最原始 hood.py L0063]         #### 增加逻辑 二舍三入
# [最原始 hood.py L0064]         try:
# [最原始 hood.py L0065]             order_result_with_spec_floor = math.floor(order_result_with_spec)
# [最原始 hood.py L0066]         except Exception:
# [最原始 hood.py L0067]             order_result_with_spec_floor = 0
# [最原始 hood.py L0068]
# [最原始 hood.py L0069]         order_result_with_spec_dec = round(order_result_with_spec - order_result_with_spec_floor, 2)
# [最原始 hood.py L0070]
# [最原始 hood.py L0071]         if x['material_code'] in (
# [最原始 hood.py L0072]                 '4016895', '4032828', '4700095', '4732881', '1002112', '4003303') or hood_flag == 'min':
# [最原始 hood.py L0073]             order_result_with_spec = math.ceil(order_result_with_spec)
# [最原始 hood.py L0074]         else:
# [最原始 hood.py L0075]             if order_result_with_spec_dec < 0.4:
# [最原始 hood.py L0076]                 order_result_with_spec = order_result_with_spec_floor
# [最原始 hood.py L0077]             else:
# [最原始 hood.py L0078]                 order_result_with_spec = math.ceil(order_result_with_spec)
# [最原始 hood.py L0079]
# [最原始 hood.py L0080]         # 处理订货数按门店期望适配更高规格标准，10包=1件，当订货数达到阈值，定10包
# [最原始 hood.py L0081]         order_round = order_result_with_spec / round_safe
# [最原始 hood.py L0082]         order_round_floor = math.floor(order_round)
# [最原始 hood.py L0083]         order_round_dec = round(order_round - order_round_floor, 2)
# [最原始 hood.py L0084]         old_order_result_with_spec = 0
# [最原始 hood.py L0085]         if round_unit_code == order_unit_code and order_round_dec > round_threshold:
# [最原始 hood.py L0086]             old_order_result_with_spec = order_result_with_spec
# [最原始 hood.py L0087]             order_result_with_spec = math.ceil(order_round) * round_safe
# [最原始 hood.py L0088]
# [最原始 hood.py L0089]         return order_result_with_spec
# [最原始 hood.py L0090]
# 【原方法 strategyHoodShortNew.countDateSale 用途】计算指定日期参考销量。
# 【原方法 strategyHoodShortNew.countDateSale 处理内容】根据日期类型选择预测、高峰或低峰销量；部分原分类还叠加特殊用量或开包量。
# [最原始 hood.py L0091]     def countDateSale(self, x, date, yesterday):
# [最原始 hood.py L0092]         bizDate = datetime.datetime.strptime(str(date), "%Y%m%d")
# [最原始 hood.py L0093]         dtommorrow = bizDate + datetime.timedelta(days=1)
# [最原始 hood.py L0094]         tommorrow = dtommorrow.strftime("%Y%m%d")
# [最原始 hood.py L0095]         dtyesterday = datetime.datetime.strptime(str(yesterday), "%Y%m%d")
# [最原始 hood.py L0096]         dttoday = dtyesterday + datetime.timedelta(days=1)
# [最原始 hood.py L0097]         today = dttoday.strftime("%Y%m%d")
# [最原始 hood.py L0098]         date_type_list = json.loads(x['date_type_list'])  # 日期类型
# [最原始 hood.py L0099]         yesterday_out = x['open_num_today']  # 昨天销量
# [最原始 hood.py L0100]         avg_hight_dailysales = x['avg_hight_dailysales']
# [最原始 hood.py L0101]         avg_low_dailysales = x['avg_low_dailysales']
# [最原始 hood.py L0102]         json_fc_list = json.loads(x["fc_list"])
# [最原始 hood.py L0103]         fc_list = json.loads(json_fc_list[date]) if date in json_fc_list else {"fc_table": 0.0}
# [最原始 hood.py L0104]         fc_table = float(fc_list['fc_table']) if fc_list['fc_table'] == fc_list['fc_table'] else 0.0
# [最原始 hood.py L0105]         json_special_material_dosage = json.loads(x["special_material_dosage_json"])
# [最原始 hood.py L0106]         tab_num = float(json_special_material_dosage['tab_num']) if 'tab_num' in json_special_material_dosage else 0.0
# [最原始 hood.py L0107]         material_dosage = float(json_special_material_dosage[
# [最原始 hood.py L0108]                                     'material_dosage']) if 'material_dosage' in json_special_material_dosage else 0.0
# [最原始 hood.py L0109]         dosage_unit_code = json_special_material_dosage[
# [最原始 hood.py L0110]             'dosage_unit_code'] if 'dosage_unit_code' in json_special_material_dosage else 'X1X'
# [最原始 hood.py L0111]         date_flag = json.loads(date_type_list[date]) if date in date_type_list else [1, 1]
# [最原始 hood.py L0112]         yesterday_flag = json.loads(date_type_list[yesterday]) if yesterday in date_type_list else [1, 1]
# [最原始 hood.py L0113]         tommorrow_flag = json.loads(date_type_list[tommorrow]) if tommorrow in date_type_list else [1, 1]
# [最原始 hood.py L0114]         today_flag = json.loads(date_type_list[today]) if today in date_type_list else [1, 1]
# [最原始 hood.py L0115]         max_sales = x['max_sales']
# [最原始 hood.py L0116]         low_hist_sales = x['low_hist_sales']
# [最原始 hood.py L0117]
# [最原始 hood.py L0118]         if str(date_flag[1]) == '1':
# [最原始 hood.py L0119]             try:
# [最原始 hood.py L0120]                 fore = json.loads(json.loads(x['fc_list'])[date])['forecast_qty']
# [最原始 hood.py L0121]             except:
# [最原始 hood.py L0122]                 fore = avg_hight_dailysales
# [最原始 hood.py L0123]             date_sale = fore
# [最原始 hood.py L0124]         elif str(date_flag[0]) == '1' and str(date_flag[1]) == '0':
# [最原始 hood.py L0125]             date_sale = avg_hight_dailysales if avg_hight_dailysales > max_sales else max_sales
# [最原始 hood.py L0126]         elif str(date_flag[0]) == '0':
# [最原始 hood.py L0127]             date_sale = avg_low_dailysales if avg_low_dailysales > low_hist_sales else low_hist_sales
# [最原始 hood.py L0128]         
# [最原始 hood.py L0129]         # 增加特殊品用量
# [最原始 hood.py L0130]         special_material_dosage_num = fc_table / tab_num * material_dosage if dosage_unit_code == x[
# [最原始 hood.py L0131]             'material_base_unit_code'] else 0.0
# [最原始 hood.py L0132]         date_sale += special_material_dosage_num
# [最原始 hood.py L0133]         return date_sale
# [最原始 hood.py L0134]
# 【原方法 strategyHoodShortNew.deal_log 用途】汇总多日参考销量。
# 【原方法 strategyHoodShortNew.deal_log 处理内容】计算昨天、未来七天和备货周期销量，为原主流程及日志提供数据。
# [最原始 hood.py L0135]     def deal_log(self, x):
# [最原始 hood.py L0136]         im_data = json.loads(x["calc_log"])
# [最原始 hood.py L0137]         logistic = json.loads(x['logistic'])
# [最原始 hood.py L0138]         leading_time = im_data['fc_inv']['leading_time'] if 'leading_time' in im_data['fc_inv'] else 1
# [最原始 hood.py L0139]         recent_order_forbid_date_cnt = im_data["tgt_inv"][
# [最原始 hood.py L0140]             "recent_order_forbid_date_cnt"] if 'recent_order_forbid_date_cnt' in im_data['tgt_inv'] else 1
# [最原始 hood.py L0141]         yesterday = self.calDeltaDate(self.ds, -1)
# [最原始 hood.py L0142]         calc_date = self.calDeltaDate(self.ds, 0)
# [最原始 hood.py L0143]         tomorrow = self.calDeltaDate(self.ds, 1)
# [最原始 hood.py L0144]         after_tomorrow = self.calDeltaDate(self.ds, 2)
# [最原始 hood.py L0145]         calc_date_4 = self.calDeltaDate(self.ds, 3)
# [最原始 hood.py L0146]         calc_date_5 = self.calDeltaDate(self.ds, 4)
# [最原始 hood.py L0147]         calc_date_6 = self.calDeltaDate(self.ds, 5)
# [最原始 hood.py L0148]         calc_date_7 = self.calDeltaDate(self.ds, 6)
# [最原始 hood.py L0149]
# [最原始 hood.py L0150]         # 计算是否当天到当天用 1016 海南仓限定
# [最原始 hood.py L0151]         is_deal_busi_day = x["is_deal_busi_day"]
# [最原始 hood.py L0152]         day_nums = int(x["day_nums"])
# [最原始 hood.py L0153]         if is_deal_busi_day == '是':
# [最原始 hood.py L0154]             leading_time_new = leading_time + day_nums
# [最原始 hood.py L0155]         else:
# [最原始 hood.py L0156]             leading_time_new = leading_time + 1
# [最原始 hood.py L0157]
# [最原始 hood.py L0158]         sale_date = self.calDeltaDate(self.ds, leading_time_new)
# [最原始 hood.py L0159]
# [最原始 hood.py L0160]         yesterday_sale = self.countDateSale(x, yesterday, yesterday)
# [最原始 hood.py L0161]         calc_date_sale = self.countDateSale(x, calc_date, yesterday)
# [最原始 hood.py L0162]         tomorrow_sale = self.countDateSale(x, tomorrow, yesterday)
# [最原始 hood.py L0163]         after_tomorrow_sale = self.countDateSale(x, after_tomorrow, yesterday)
# [最原始 hood.py L0164]         calc_date_4_sale = self.countDateSale(x, calc_date_4, yesterday)
# [最原始 hood.py L0165]         calc_date_5_sale = self.countDateSale(x, calc_date_5, yesterday)
# [最原始 hood.py L0166]         calc_date_6_sale = self.countDateSale(x, calc_date_6, yesterday)
# [最原始 hood.py L0167]         calc_date_7_sale = self.countDateSale(x, calc_date_7, yesterday)
# [最原始 hood.py L0168]         sale_date_sale = 0.001
# [最原始 hood.py L0169]         for i in range(0, recent_order_forbid_date_cnt):
# [最原始 hood.py L0170]             sale_date_tmp = self.calDeltaDate(sale_date, i)
# [最原始 hood.py L0171]             sale_date_sale_tmp = self.countDateSale(x, sale_date_tmp, yesterday)
# [最原始 hood.py L0172]             sale_date_sale += sale_date_sale_tmp
# [最原始 hood.py L0173]         return calc_date_sale, yesterday_sale, tomorrow_sale, after_tomorrow_sale, sale_date_sale, calc_date_4_sale, calc_date_5_sale, calc_date_6_sale, calc_date_7_sale
# [最原始 hood.py L0174]
# 【原方法 strategyHoodShortNew.run 用途】执行最原始 ShortNew 主流程。
# 【原方法 strategyHoodShortNew.run 处理内容】计算库存和销量后，还执行物料特例、历史学习、低采纳、异常偏差及人工覆盖。
# [最原始 hood.py L0175]     def run(self, x):
# [最原始 hood.py L0176]         # print("进行兜底",x["store_code"])
# [最原始 hood.py L0177]         # print('进入hoodshortnew')
# [最原始 hood.py L0178]         status, err_log = self.fixData(x)
# [最原始 hood.py L0179]         im_log = {}
# [最原始 hood.py L0180]         hood_sign = False
# [最原始 hood.py L0181]         method_reason = "没有进行兜底修正"
# [最原始 hood.py L0182]         new_recommend_num = 0
# [最原始 hood.py L0183]         new_recommend_num_spec = 0
# [最原始 hood.py L0184]
# [最原始 hood.py L0185]         im_data = json.loads(x["calc_log"])
# [最原始 hood.py L0186]         err_data = json.loads(x["err_log"])
# [最原始 hood.py L0187]
# [最原始 hood.py L0188]         fc_inv = im_data['fc_inv']
# [最原始 hood.py L0189]         tgt_inv = im_data['tgt_inv']
# [最原始 hood.py L0190]         deduct = im_data['deduct']
# [最原始 hood.py L0191]         trans_inventory = fc_inv['trans_inventory']
# [最原始 hood.py L0192]         fc_list = fc_inv['fc_list']
# [最原始 hood.py L0193]         divides = im_data['tgt_inv']['divides'] if 'divides' in im_data['tgt_inv'] else 'N'
# [最原始 hood.py L0194]         trans_inventory_today = float(trans_inventory[self.ds][
# [最原始 hood.py L0195]                                           'unsigned_inventory']) if self.ds in trans_inventory and 'unsigned_inventory' in \
# [最原始 hood.py L0196]                                                                     trans_inventory[
# [最原始 hood.py L0197]                                                                         self.ds] else 0
# [最原始 hood.py L0198]         trans_inventory_all = fc_inv["trans_inventory_all"] if 'trans_inventory_all' in fc_inv else 0
# [最原始 hood.py L0199]         recent_order_forbid_date_cnt = tgt_inv[
# [最原始 hood.py L0200]             "recent_order_forbid_date_cnt"] if "recent_order_forbid_date_cnt" in tgt_inv else 1
# [最原始 hood.py L0201]         real_inventory = builtins.max(im_data['real_inventory'], 0) if 'real_inventory' in im_data else 0
# [最原始 hood.py L0202]         inventory = float(x["inventory"])
# [最原始 hood.py L0203]         order_base = builtins.max(deduct['deduct'], 0) if 'deduct' in deduct else 0
# [最原始 hood.py L0204]         recommend_num = im_data["rslt_spec"]["order_result_with_spec"]
# [最原始 hood.py L0205]         order_unit_code = im_data["rslt_spec"]["order_unit_code"]
# [最原始 hood.py L0206]         transfer_dic = im_data["rslt_spec"]["transfer_dic"]
# [最原始 hood.py L0207]         unit_denominator = float(transfer_dic['unit_denominator']) if 'unit_denominator' in transfer_dic else 1.0
# [最原始 hood.py L0208]         unit_molecule = float(transfer_dic['unit_molecule']) if 'unit_molecule' in transfer_dic else 1.0
# [最原始 hood.py L0209]         recent_order_forbid_date_cnt = im_data["tgt_inv"][
# [最原始 hood.py L0210]             "recent_order_forbid_date_cnt"] if 'recent_order_forbid_date_cnt' in im_data['tgt_inv'] else 0
# [最原始 hood.py L0211]         logistic = json.loads(x['logistic'])
# [最原始 hood.py L0212]         leading_time = im_data['fc_inv']['leading_time'] if 'leading_time' in im_data['fc_inv'] else 1
# [最原始 hood.py L0213]         avg_hight_dailysales = x['avg_hight_dailysales']
# [最原始 hood.py L0214]         avg_low_dailysales = x['avg_low_dailysales']
# [最原始 hood.py L0215]         max_target_inventory = x['max_target_inventory'] if 'max_target_inventory' in x and x[
# [最原始 hood.py L0216]             'max_target_inventory'] != -1 or recent_order_forbid_date_cnt > 1 else 9999
# [最原始 hood.py L0217]         min_target_inventory = x['min_target_inventory'] if 'min_target_inventory' in x and x[
# [最原始 hood.py L0218]             'min_target_inventory'] != -1 else 0
# [最原始 hood.py L0219]         max_qty = x['max_qty']
# [最原始 hood.py L0220]         max_30_in = json.loads(x['max_30_in'])
# [最原始 hood.py L0221]         recommend_abnormal_flag = x['recommend_abnormal_flag']
# [最原始 hood.py L0222]         recommend_diff_json = json.loads(x['recommend_diff'])
# [最原始 hood.py L0223]         learning_about_humanity = json.loads(x['learning_about_humanity'])
# [最原始 hood.py L0224]         order_real_rate = json.loads(x['order_real_rate'])
# [最原始 hood.py L0225]         order_date_real_order = json.loads(x['order_date_real_order'])
# [最原始 hood.py L0226]         open_num_today = x['open_num_today']  # 昨天销量
# [最原始 hood.py L0227]         date_type_list = json.loads(x['date_type_list'])  # 日期类型
# [最原始 hood.py L0228]         recommend_list = json.loads(x['recommend_list'])  # 近几天开货量
# [最原始 hood.py L0229]         sale_out_list = json.loads(x['sale_out_list'])  # 近几天销量
# [最原始 hood.py L0230]         json_fc_list = json.loads(x["fc_list"]) if x['fc_list'] == x['fc_list'] else {}
# [最原始 hood.py L0231]         material_code = x['material_code']
# [最原始 hood.py L0232]         json_ti = json.loads(x["trans_inventory"])
# [最原始 hood.py L0233]
# [最原始 hood.py L0234]         calc_date_sale, yesterday_sale, tomorrow_sale, after_tomorrow_sale, sale_date_sale, calc_date_4_sale, calc_date_5_sale, calc_date_6_sale, calc_date_7_sale = self.deal_log(
# [最原始 hood.py L0235]             x)
# [最原始 hood.py L0236]         calc_date_sale_log = {}
# [最原始 hood.py L0237]         calc_date_sale_log["calc_date_1_sale"] = calc_date_sale
# [最原始 hood.py L0238]         calc_date_sale_log["calc_date_2_sale"] = tomorrow_sale
# [最原始 hood.py L0239]         calc_date_sale_log["calc_date_3_sale"] = after_tomorrow_sale
# [最原始 hood.py L0240]         calc_date_sale_log["calc_date_4_sale"] = calc_date_4_sale
# [最原始 hood.py L0241]         calc_date_sale_log["calc_date_5_sale"] = calc_date_5_sale
# [最原始 hood.py L0242]         calc_date_sale_log["calc_date_6_sale"] = calc_date_6_sale
# [最原始 hood.py L0243]         calc_date_sale_log["calc_date_7_sale"] = calc_date_7_sale
# [最原始 hood.py L0244]         t_4_date = self.calDeltaDate(self.ds, -4)
# [最原始 hood.py L0245]         t_3_date = self.calDeltaDate(self.ds, -3)
# [最原始 hood.py L0246]         t_2_date = self.calDeltaDate(self.ds, -2)
# [最原始 hood.py L0247]         t_1_date = self.calDeltaDate(self.ds, -1)
# [最原始 hood.py L0248]
# [最原始 hood.py L0249]         t_4_num = float(recommend_list[t_4_date]) if t_4_date in recommend_list else 0
# [最原始 hood.py L0250]         t_3_num = float(recommend_list[t_3_date]) if t_3_date in recommend_list else 0
# [最原始 hood.py L0251]         t_2_num = float(recommend_list[t_2_date]) if t_2_date in recommend_list else 0
# [最原始 hood.py L0252]         t_2_sale = float(sale_out_list[t_2_date]) if t_2_date in sale_out_list else 0
# [最原始 hood.py L0253]         t_1_sale = float(sale_out_list[t_1_date]) if t_1_date in sale_out_list else 0
# [最原始 hood.py L0254]
# [最原始 hood.py L0255]         if t_4_num == 0.0:
# [最原始 hood.py L0256]             t_2_sale = 0
# [最原始 hood.py L0257]         if t_3_num == 0.0:
# [最原始 hood.py L0258]             open_num_today = 0
# [最原始 hood.py L0259]
# [最原始 hood.py L0260]         recommend_base = recommend_num / float(unit_denominator) * float(unit_molecule)
# [最原始 hood.py L0261]         if len(x["spec"]) == 2 or len(x["bom"]) == 2 or status == 1 or status == 2 or len(
# [最原始 hood.py L0262]                 date_type_list) == 0 or avg_hight_dailysales == 0.1 or avg_low_dailysales == 0.1:
# [最原始 hood.py L0263]             # 除两款鲜切肉，其余暂时不走兜底
# [最原始 hood.py L0264]             im_log['recent_order_forbid_date_cnt'] = recent_order_forbid_date_cnt
# [最原始 hood.py L0265]             im_log['old_recommend_num'] = recommend_num
# [最原始 hood.py L0266]             im_log['recommend_num_with_tran'] = recommend_base
# [最原始 hood.py L0267]             im_log['new_recommend_num_tmp'] = recommend_num
# [最原始 hood.py L0268]             im_log['new_recommend_num'] = recommend_num
# [最原始 hood.py L0269]             im_log['method_reson'] = method_reason
# [最原始 hood.py L0270]             im_log['hood_sign'] = hood_sign
# [最原始 hood.py L0271]             im_log['avg_hight_dailysales'] = avg_hight_dailysales
# [最原始 hood.py L0272]             im_log['avg_low_dailysales'] = avg_low_dailysales
# [最原始 hood.py L0273]             im_log['new_beginning_inventory'] = 0
# [最原始 hood.py L0274]             im_log['max_qty'] = max_qty
# [最原始 hood.py L0275]             im_log['open_num_today'] = open_num_today
# [最原始 hood.py L0276]             im_log['date_type_list'] = date_type_list
# [最原始 hood.py L0277]             im_log['beginning_inventory'] = 0
# [最原始 hood.py L0278]             im_log['real_inventory'] = 0
# [最原始 hood.py L0279]             im_log['trans_inventory_today'] = trans_inventory_today
# [最原始 hood.py L0280]             im_log['sale_date_sale'] = sale_date_sale
# [最原始 hood.py L0281]             im_log['calc_date_sale'] = calc_date_sale
# [最原始 hood.py L0282]             im_log['tomorrow_sale'] = tomorrow_sale
# [最原始 hood.py L0283]             im_log['after_tomorrow_sale'] = after_tomorrow_sale
# [最原始 hood.py L0284]             im_log['yesterday_sale'] = yesterday_sale
# [最原始 hood.py L0285]             im_log['calc_date_sale_log'] = calc_date_sale_log
# [最原始 hood.py L0286]             im_log['special_material_dosage_json'] = x['special_material_dosage_json']
# [最原始 hood.py L0287]             im_data["hood"] = im_log
# [最原始 hood.py L0288]             x["calc_log"] = json.dumps(im_data)
# [最原始 hood.py L0289]             err_data["hood"] = err_log
# [最原始 hood.py L0290]             x["err_log"] = json.dumps(err_data)
# [最原始 hood.py L0291]             return x[["calc_log", "err_log"]]
# [最原始 hood.py L0292]
# [最原始 hood.py L0293]         today = self.calDeltaDate(self.ds, 0)
# [最原始 hood.py L0294]         yesterday = self.calDeltaDate(self.ds, -1)
# [最原始 hood.py L0295]         tomorrow = self.calDeltaDate(self.ds, 1)
# [最原始 hood.py L0296]         after_tomorrow = self.calDeltaDate(self.ds, 2)
# [最原始 hood.py L0297]
# [最原始 hood.py L0298]         spec_order_unit = x['spec_order_unit']  #大小单位订货
# [最原始 hood.py L0299]         base_recommend1 = x['base_recommend1']  # 推荐订货数(包括历史推荐数)
# [最原始 hood.py L0300]         base_recommend_count = x['base_recommend_count']  #历史推荐数次数
# [最原始 hood.py L0301]
# [最原始 hood.py L0302]         # 计算是否当天到当天用 1016 海南仓限定
# [最原始 hood.py L0303]         is_deal_busi_day = x["is_deal_busi_day"]
# [最原始 hood.py L0304]         day_nums = int(x["day_nums"])
# [最原始 hood.py L0305]         if is_deal_busi_day == '是':
# [最原始 hood.py L0306]             leading_time_new = leading_time + day_nums
# [最原始 hood.py L0307]         else:
# [最原始 hood.py L0308]             leading_time_new = leading_time + 1
# [最原始 hood.py L0309]         # 明天
# [最原始 hood.py L0310]         sale_date_m1 = self.calDeltaDate(self.ds, 1)
# [最原始 hood.py L0311]         sale_date = self.calDeltaDate(self.ds, leading_time_new)
# [最原始 hood.py L0312]         sale_date_1 = self.calDeltaDate(self.ds, leading_time_new + 1)
# [最原始 hood.py L0313]         sale_date_flag = json.loads(date_type_list[sale_date]) if sale_date in date_type_list else [1, 1]
# [最原始 hood.py L0314]         sale_date_1_flag = json.loads(date_type_list[sale_date_1]) if sale_date_1 in date_type_list else [1, 1]
# [最原始 hood.py L0315]         # 判断销售日是工作日还是非工作日
# [最原始 hood.py L0316]         data_flag = '非工作日' if str(sale_date_flag[0]) == '1' or str(sale_date_flag[1]) == '1' or str(
# [最原始 hood.py L0317]             sale_date_1_flag[0]) == '1' or str(sale_date_1_flag[1]) == '1' else '工作日'
# [最原始 hood.py L0318]         order_real_rate_num = float(
# [最原始 hood.py L0319]             order_real_rate[data_flag]) if data_flag in order_real_rate and data_flag in order_date_real_order else 0.0
# [最原始 hood.py L0320]         order_date_real_order_num = float(order_date_real_order[
# [最原始 hood.py L0321]                                               data_flag]) if data_flag in order_real_rate and data_flag in order_date_real_order else 0.0
# [最原始 hood.py L0322]         # 明天
# [最原始 hood.py L0323]         fc_list_m1 = json.loads(json_fc_list[sale_date_m1]) if sale_date_m1 in json_fc_list else {"forecast_qty": 0,
# [最原始 hood.py L0324]                                                                                                   "new_std": 0,
# [最原始 hood.py L0325]                                                                                                   "divides": "N",
# [最原始 hood.py L0326]                                                                                                   "claim_loss_ratio": 0.0}
# [最原始 hood.py L0327]         # 销售日
# [最原始 hood.py L0328]         fc_list = json.loads(json_fc_list[sale_date]) if sale_date in json_fc_list else {"forecast_qty": 0,
# [最原始 hood.py L0329]                                                                                          "new_std": 0, "divides": "N",
# [最原始 hood.py L0330]                                                                                          "claim_loss_ratio": 0.0}
# [最原始 hood.py L0331]         forecast_qty = float(fc_list["forecast_qty"])
# [最原始 hood.py L0332]         trans_inventory_today = float(json_ti[today][
# [最原始 hood.py L0333]                                           "unsigned_inventory"]) if today in json_ti and "unsigned_inventory" in \
# [最原始 hood.py L0334]                                                                     json_ti[
# [最原始 hood.py L0335]                                                                         today] else 0
# [最原始 hood.py L0336]         today_out = self.countDateSale(x, today, yesterday)
# [最原始 hood.py L0337]         tommorrow_out = self.countDateSale(x, tomorrow, yesterday)
# [最原始 hood.py L0338]         # 目标库存=实时库存+今日到货-max(昨日销量，今日参考日均销）-max(昨日销量，明日参考日均销）+建议基本单位开货量
# [最原始 hood.py L0339]         new_begin_inventory = max(inventory, 0)
# [最原始 hood.py L0340]         trans_inventory_all = 0
# [最原始 hood.py L0341]         for i in range(-7, leading_time_new):
# [最原始 hood.py L0342]             str_biz_date = self.calDeltaDate(self.ds, i)
# [最原始 hood.py L0343]             biz_date_sale = self.countDateSale(x, str_biz_date, yesterday) if i >= 0 else 0
# [最原始 hood.py L0344]             trans_inventory = float(json_ti[str_biz_date][
# [最原始 hood.py L0345]                                         "unsigned_inventory"]) if str_biz_date in json_ti and "unsigned_inventory" in \
# [最原始 hood.py L0346]                                                                   json_ti[
# [最原始 hood.py L0347]                                                                       str_biz_date] else 0
# [最原始 hood.py L0348]             trans_inventory_all += trans_inventory
# [最原始 hood.py L0349]             new_begin_inventory -= biz_date_sale
# [最原始 hood.py L0350]             new_begin_inventory = max(new_begin_inventory, 0) + trans_inventory
# [最原始 hood.py L0351]         new_target_inventory = new_begin_inventory + recommend_base
# [最原始 hood.py L0352]
# [最原始 hood.py L0353]         min_cot, max_cot, sales_volume = 0, 0, 0
# [最原始 hood.py L0354]         sale_date_volume = sale_date
# [最原始 hood.py L0355]         for i in range(0, recent_order_forbid_date_cnt):
# [最原始 hood.py L0356]             out = self.countDateSale(x, sale_date_volume, yesterday)
# [最原始 hood.py L0357]             sales_volume += out
# [最原始 hood.py L0358]             sale_date_volume = self.calDeltaDate(sale_date_volume, 1)
# [最原始 hood.py L0359]         if material_code in (
# [最原始 hood.py L0360]                 '4016895', '4032828', '4700095', '4732881', '1002112', '4003303', '4001184', '4001249', '1000649',
# [最原始 hood.py L0361]                 '4046282'):
# [最原始 hood.py L0362]             min_cot, max_cot = 1.0, 1.2
# [最原始 hood.py L0363]         elif material_code in (
# [最原始 hood.py L0364]                 '1012399', '1000198', '4000629', '4700046', '1000154', '4025029', '1012397', '4026382', '4700060',
# [最原始 hood.py L0365]                 '4701371',
# [最原始 hood.py L0366]                 '4000353', '1013148', '4043451'):
# [最原始 hood.py L0367]             min_cot, max_cot = 1.6, 2.0
# [最原始 hood.py L0368]         elif material_code in ('3001899', '1000649', '4016895', '4700095', '1002112', '4003303') or '净' in x[
# [最原始 hood.py L0369]             "material_name"] or '去皮' in x["material_name"]:
# [最原始 hood.py L0370]             min_cot, max_cot = 1.0, 1.0
# [最原始 hood.py L0371]         elif x["route_categories"] in ('冷藏', '常温'):
# [最原始 hood.py L0372]             min_cot, max_cot = 1.6, 2.0
# [最原始 hood.py L0373]         else:
# [最原始 hood.py L0374]             min_cot, max_cot = 1.4, 1.8
# [最原始 hood.py L0375]         # 当系数有附值时，采用海豹配置的赋值
# [最原始 hood.py L0376]         if float(x['safe_min_cot']) == -1 or float(x['safe_max_cot']) == -1:
# [最原始 hood.py L0377]             pass
# [最原始 hood.py L0378]         else:
# [最原始 hood.py L0379]             min_cot = float(x['safe_min_cot'])
# [最原始 hood.py L0380]             max_cot = float(x['safe_max_cot'])
# [最原始 hood.py L0381]         # 判断订货方式
# [最原始 hood.py L0382]         if order_real_rate_num > 0.5:
# [最原始 hood.py L0383]             recommend_base = order_date_real_order_num
# [最原始 hood.py L0384]             hood_order_type = '常用订货量'
# [最原始 hood.py L0385]             hood_flag = 'normal'
# [最原始 hood.py L0386]             if trans_inventory_today > 2 * avg_hight_dailysales and trans_inventory_today > 2 * forecast_qty:
# [最原始 hood.py L0387]                 recommend_base = 0
# [最原始 hood.py L0388]                 hood_order_type = '昨日囤货'
# [最原始 hood.py L0389]         # 鲜切羊肉 按预测开
# [最原始 hood.py L0390]         elif material_code in ('4034009'):
# [最原始 hood.py L0391]             recommend_base = forecast_qty
# [最原始 hood.py L0392]             hood_order_type = '鲜切肉'
# [最原始 hood.py L0393]             hood_flag = 'min'
# [最原始 hood.py L0394]         elif float(x["inventory_y"]) == 1:
# [最原始 hood.py L0395]             hood_order_type = '库存可信'
# [最原始 hood.py L0396]             # 增加阈值判定标识，标记是被最大/最小拦住，透传到规格转换
# [最原始 hood.py L0397]             hood_flag = 'normal'
# [最原始 hood.py L0398]             # 判断订货量是否在兜底逻辑范围区间内
# [最原始 hood.py L0399]             if new_target_inventory < min_cot * sales_volume:
# [最原始 hood.py L0400]                 recommend_base += min_cot * sales_volume - new_target_inventory
# [最原始 hood.py L0401]                 hood_flag = 'min'
# [最原始 hood.py L0402]                 method_reason = '兜底加量'
# [最原始 hood.py L0403]             elif new_target_inventory > max_cot * sales_volume:
# [最原始 hood.py L0404]                 recommend_base -= new_target_inventory - (max_cot * sales_volume)
# [最原始 hood.py L0405]                 hood_flag = 'max'
# [最原始 hood.py L0406]                 method_reason = '兜底减量'
# [最原始 hood.py L0407]             else:
# [最原始 hood.py L0408]                 pass
# [最原始 hood.py L0409]             recommend_base = min(recommend_base, sale_date_sale)
# [最原始 hood.py L0410]             ####库存可信下的订货量对比昨天订货量是否是参考日均销量，如果是，今天也最低定参考日均销
# [最原始 hood.py L0411]             sale_date_sale_spec = (sale_date_sale * unit_denominator) / unit_molecule
# [最原始 hood.py L0412]             sale_date_sale_spec_base = math.ceil(sale_date_sale_spec) / unit_denominator * unit_molecule
# [最原始 hood.py L0413]             if trans_inventory_all == sale_date_sale_spec_base:
# [最原始 hood.py L0414]                 recommend_base = max(recommend_base, sale_date_sale)
# [最原始 hood.py L0415]         else:
# [最原始 hood.py L0416]             recommend_base = sales_volume
# [最原始 hood.py L0417]             hood_order_type = '库存不可信'
# [最原始 hood.py L0418]             hood_flag = 'min'
# [最原始 hood.py L0419]             if trans_inventory_today > 2 * avg_hight_dailysales and trans_inventory_today > 2 * forecast_qty:
# [最原始 hood.py L0420]                 recommend_base = 0
# [最原始 hood.py L0421]                 hood_order_type = '昨日囤货'
# [最原始 hood.py L0422]             ####当库存不可信时，如果按正常计算不需要开货，且昨天没开，今天不开货
# [最原始 hood.py L0423]             elif recommend_num == 0 and trans_inventory_all == 0:
# [最原始 hood.py L0424]                 recommend_base = 0
# [最原始 hood.py L0425]                 hood_order_type = '正常计算不需要开货，且昨天没开'
# [最原始 hood.py L0426]             else:
# [最原始 hood.py L0427]                 pass
# [最原始 hood.py L0428]
# [最原始 hood.py L0429]             # if x['is_short_article'] == 1: # 短保质期
# [最原始 hood.py L0430]             #     """
# [最原始 hood.py L0431]             #     昨日是否囤货
# [最原始 hood.py L0432]             #     """
# [最原始 hood.py L0433]             #     if tunh:  # 定1天
# [最原始 hood.py L0434]             #         recommend_num = min(recommend_num[1] - recommend_num[0], recommend_num[0])
# [最原始 hood.py L0435]             #     else:  # 定2天
# [最原始 hood.py L0436]             #         recommend_num = recommend_num[1]
# [最原始 hood.py L0437]             # if x['是公斤物料']:
# [最原始 hood.py L0438]             #     pass
# [最原始 hood.py L0439]             # if x['物料常用单位']:
# [最原始 hood.py L0440]             #     pass
# [最原始 hood.py L0441]         # 学习订货水平高的门店的周转水平,优秀门店维持的周转比最小目标大，比最大目标小
# [最原始 hood.py L0442]         learning_humanity_log = {}
# [最原始 hood.py L0443]         if data_flag in learning_about_humanity:
# [最原始 hood.py L0444]             learning_flag = 'false'
# [最原始 hood.py L0445]             learning_cot = float(learning_about_humanity[data_flag])
# [最原始 hood.py L0446]             learning_humanity_log['learning_flag'] = learning_flag
# [最原始 hood.py L0447]             learning_humanity_log['learning_cot'] = learning_cot
# [最原始 hood.py L0448]             learning_humanity_log['learning_about_humanity_json'] = learning_about_humanity
# [最原始 hood.py L0449]             if learning_cot > min_cot and learning_cot < max_cot and new_target_inventory > learning_cot * sales_volume:
# [最原始 hood.py L0450]                 order_base_learning_before = float(recommend_base)
# [最原始 hood.py L0451]                 order_base_learning_before = builtins.max(0, order_base_learning_before)
# [最原始 hood.py L0452]                 recommend_base = (learning_cot * sales_volume) - new_begin_inventory
# [最原始 hood.py L0453]                 learning_flag = 'true'
# [最原始 hood.py L0454]                 method_reason = '学习门店周转水平'
# [最原始 hood.py L0455]                 recommend_learning_before = self.spec(x, order_base_learning_before, transfer_dic, order_unit_code,
# [最原始 hood.py L0456]                                                       hood_flag)
# [最原始 hood.py L0457]
# [最原始 hood.py L0458]                 learning_humanity_log['learning_flag'] = learning_flag
# [最原始 hood.py L0459]                 learning_humanity_log['order_base_learning_before'] = order_base_learning_before
# [最原始 hood.py L0460]                 learning_humanity_log['recommend_learning_before'] = recommend_learning_before
# [最原始 hood.py L0461]
# [最原始 hood.py L0462]         hood_sign = True
# [最原始 hood.py L0463]         recommend_base = max(0, recommend_base)
# [最原始 hood.py L0464]
# [最原始 hood.py L0465]
# [最原始 hood.py L0466]
# [最原始 hood.py L0467]
# [最原始 hood.py L0468]         new_hood_type_low_apply = '高采纳'
# [最原始 hood.py L0469]         recommend_base_old_recoder = recommend_base
# [最原始 hood.py L0470]
# [最原始 hood.py L0471]         try:
# [最原始 hood.py L0472]             # print('低采纳模块')
# [最原始 hood.py L0473]             if x['is_rate_30'] < 0.9:
# [最原始 hood.py L0474]                 t_fore = fc_list_m1['forecast_qty']
# [最原始 hood.py L0475]                 # tunh = trans_inventory_toda_y > 2 * avg_hight_dailysales and trans_inventory_today > 2 * forecast_qty
# [最原始 hood.py L0476]                 tunh = trans_inventory_today > 2 * avg_hight_dailysales and trans_inventory_today > 2 * forecast_qty and trans_inventory_today > forecast_qty + t_fore
# [最原始 hood.py L0477]                 new_hood_type_low_apply = '低采纳'
# [最原始 hood.py L0478]                 if int(x["is_inventory_trust"]) == 0:
# [最原始 hood.py L0479]                     new_hood_type_low_apply = new_hood_type_low_apply + '-库存不可信'
# [最原始 hood.py L0480]                     # 库存不可信
# [最原始 hood.py L0481]                     if 'recommend_if_inventory_false' in tgt_inv:
# [最原始 hood.py L0482]                         recommend_f_n = tgt_inv['recommend_if_inventory_false']
# [最原始 hood.py L0483]                         # 昨日囤货
# [最原始 hood.py L0484]                         if tunh:
# [最原始 hood.py L0485]                             recommend_base = max(recommend_f_n[1] - recommend_f_n[0], recommend_f_n[0])  # 订一天 或者定减去第一天。
# [最原始 hood.py L0486]                         else:  # 未囤货
# [最原始 hood.py L0487]                             recommend_base = recommend_f_n[1]
# [最原始 hood.py L0488]                     else:
# [最原始 hood.py L0489]                         # print('recommend_if_inventory_false 不在 key中')
# [最原始 hood.py L0490]                         # print(x)
# [最原始 hood.py L0491]                         new_hood_type_low_apply = new_hood_type_low_apply + '-库存不可信但没有替换'
# [最原始 hood.py L0492]                 elif int(x["is_inventory_trust"]) == 1:
# [最原始 hood.py L0493]                     new_hood_type_low_apply = new_hood_type_low_apply + '-库存可信'
# [最原始 hood.py L0494]
# [最原始 hood.py L0495]                     pass  # 不处理
# [最原始 hood.py L0496]                 # 当前日期 及 备货天数 转为与文润约定的统一类型。
# [最原始 hood.py L0497]                 # 可以把短保质期物品及公斤物料转为同一类型
# [最原始 hood.py L0498]                 use_date = im_data['tgt_inv']['final_date']
# [最原始 hood.py L0499]                 order_cnt = im_data['tgt_inv']['recent_order_forbid_date_cnt']
# [最原始 hood.py L0500]                 order_count = x['order_count']  # 高频下单量
# [最原始 hood.py L0501]                 order_details = x['order_details']  # 下单明细
# [最原始 hood.py L0502]                 date_range = pd.date_range(start=use_date, periods=order_cnt)
# [最原始 hood.py L0503]                 # 初始化高峰和低峰的计数器
# [最原始 hood.py L0504]                 high_peak_days = 0
# [最原始 hood.py L0505]                 low_peak_days = 0
# [最原始 hood.py L0506]                 # 遍历日期范围
# [最原始 hood.py L0507]                 for date in date_range:
# [最原始 hood.py L0508]                     # 确定每天是周几
# [最原始 hood.py L0509]                     day_of_week = date.day_name()
# [最原始 hood.py L0510]                     # 检查是否是高峰天
# [最原始 hood.py L0511]                     if day_of_week in ['Friday', 'Saturday', 'Sunday']:
# [最原始 hood.py L0512]                         high_peak_days += 1
# [最原始 hood.py L0513]                     else:
# [最原始 hood.py L0514]                         low_peak_days += 1
# [最原始 hood.py L0515]                 key_concat = f'{high_peak_days},{low_peak_days}'
# [最原始 hood.py L0516]                 # if x['存在常用开货习惯']:
# [最原始 hood.py L0517]                 if x['order_details'] is not None:
# [最原始 hood.py L0518]                     new_hood_type_low_apply = new_hood_type_low_apply + '-历史开货值修正'
# [最原始 hood.py L0519]                     order_count = eval(x['order_count'])
# [最原始 hood.py L0520]                     order_details = eval(x['order_details'])
# [最原始 hood.py L0521]                     order_details = order_details.get(key_concat, None)
# [最原始 hood.py L0522]                     if order_details is None:
# [最原始 hood.py L0523]                         pass
# [最原始 hood.py L0524]                     else:
# [最原始 hood.py L0525]                         data_list = order_details.split(',')
# [最原始 hood.py L0526]                         # 使用集合去除重复元素
# [最原始 hood.py L0527]                         unique_set = set(data_list)
# [最原始 hood.py L0528]                         # 将集合转换回列表
# [最原始 hood.py L0529]                         unique_list = list(unique_set)
# [最原始 hood.py L0530]                         # greater_numbers = [float(num) for num in unique_list if float(num) > recommend_base]
# [最原始 hood.py L0531]                         greater_numbers = [float(num) for num in unique_list]
# [最原始 hood.py L0532]
# [最原始 hood.py L0533]                         # 如果列表不为空，找出与order最近的数字
# [最原始 hood.py L0534]                         if greater_numbers:
# [最原始 hood.py L0535]                             closest_number = min(greater_numbers, key=lambda x: abs(x - recommend_base))
# [最原始 hood.py L0536]                         else:
# [最原始 hood.py L0537]                             closest_number = max(greater_numbers)  # 或者可以设置为一个特定的值，比如float('inf')表示没
# [最原始 hood.py L0538]                         
# [最原始 hood.py L0539]                         if recommend_base != 0 and abs(
# [最原始 hood.py L0540]                                 closest_number - recommend_base) / recommend_base < 3:  # 如果差距不大就赋予该值。
# [最原始 hood.py L0541]                             # print('差距不大修改推荐值', recommend_base, '-', closest_number)
# [最原始 hood.py L0542]                             recommend_base = closest_number
# [最原始 hood.py L0543]                         elif recommend_base < 4:
# [最原始 hood.py L0544]                             # print('基础值修改推荐值', recommend_base, '-', closest_number)
# [最原始 hood.py L0545]                             recommend_base = closest_number
# [最原始 hood.py L0546]         except Exception as e:
# [最原始 hood.py L0547]             # 捕获其他所有类型的异常，并打印错误信息
# [最原始 hood.py L0548]             print(f"发生了异常：{e}")
# [最原始 hood.py L0549]             new_hood_type_low_apply = '出错'
# [最原始 hood.py L0550]
# [最原始 hood.py L0551]
# [最原始 hood.py L0552]
# [最原始 hood.py L0553]
# [最原始 hood.py L0554]
# [最原始 hood.py L0555]         new_recommend_num_spec = self.spec(x, recommend_base, transfer_dic, order_unit_code, hood_flag)
# [最原始 hood.py L0556]         # 异常值修正逻辑
# [最原始 hood.py L0557]         abnormal_fix_log = {}
# [最原始 hood.py L0558]         if recommend_abnormal_flag == '1' and recent_order_forbid_date_cnt == 1:
# [最原始 hood.py L0559]             abnormal_fix = 'true'
# [最原始 hood.py L0560]             # 修正值，1.昨日偏差，2.近期平均偏差，3.平均偏差和订货量20%取小
# [最原始 hood.py L0561]             recommend_diff1 = float(recommend_diff_json[yesterday]) if yesterday in recommend_diff_json else 0
# [最原始 hood.py L0562]             recommend_diff_max, recommend_diff_min, recommend_diff = 0, 0, 0
# [最原始 hood.py L0563]             n = 0
# [最原始 hood.py L0564]             for i in range(-7, 0):
# [最原始 hood.py L0565]                 recommend_diff_date = self.calDeltaDate(self.ds, i)
# [最原始 hood.py L0566]                 recommend_diff_sinple = recommend_diff_json[
# [最原始 hood.py L0567]                     recommend_diff_date] if recommend_diff_date in recommend_diff_json else 0
# [最原始 hood.py L0568]                 recommend_diff += recommend_diff_sinple
# [最原始 hood.py L0569]                 recommend_diff_max = recommend_diff_sinple if recommend_diff_sinple > recommend_diff_max else recommend_diff_max
# [最原始 hood.py L0570]                 recommend_diff_min = recommend_diff_sinple if recommend_diff_sinple < recommend_diff_min else recommend_diff_min
# [最原始 hood.py L0571]                 n += 1
# [最原始 hood.py L0572]             recommend_diff2 = (recommend_diff - recommend_diff_max - recommend_diff_min) / (
# [最原始 hood.py L0573]                     n - 2) if n > 2 else recommend_diff1
# [最原始 hood.py L0574]             recommend_diff3 = 0 - min(abs(recommend_diff2), recommend_base * 0.2) if recommend_diff2 < 0 else min(
# [最原始 hood.py L0575]                 recommend_diff2, recommend_base * 0.2)
# [最原始 hood.py L0576]             # 近期最大最小订货量
# [最原始 hood.py L0577]             real_order_max, real_order_min = 0, 0
# [最原始 hood.py L0578]             for i in range(-30, 0):
# [最原始 hood.py L0579]                 real_order_date = self.calDeltaDate(self.ds, i)
# [最原始 hood.py L0580]                 real_order_sinple = max_30_in[real_order_date] if real_order_date in max_30_in else 0
# [最原始 hood.py L0581]                 real_order_max = real_order_sinple if real_order_sinple > real_order_max else real_order_max
# [最原始 hood.py L0582]                 real_order_min = real_order_sinple if real_order_sinple < real_order_min else real_order_min
# [最原始 hood.py L0583]             # 修正订货数
# [最原始 hood.py L0584]             new_order_base = (new_recommend_num_spec * unit_molecule) / unit_denominator
# [最原始 hood.py L0585]             new_order_base1 = min(max(new_order_base + recommend_diff1, real_order_min), real_order_max)
# [最原始 hood.py L0586]             new_order_base2 = min(max(new_order_base + recommend_diff2, real_order_min), real_order_max)
# [最原始 hood.py L0587]             new_order_base3 = min(max(new_order_base + recommend_diff3, real_order_min), real_order_max)
# [最原始 hood.py L0588]             new_recommend_num_spec1 = self.spec(x, new_order_base1, transfer_dic, order_unit_code, hood_flag)
# [最原始 hood.py L0589]             new_recommend_num_spec2 = self.spec(x, new_order_base2, transfer_dic, order_unit_code, hood_flag)
# [最原始 hood.py L0590]             new_recommend_num_spec3 = self.spec(x, new_order_base3, transfer_dic, order_unit_code, hood_flag)
# [最原始 hood.py L0591]             # 用第一种修正方式下单
# [最原始 hood.py L0592]             new_recommend_num_spec_old = new_recommend_num_spec
# [最原始 hood.py L0593]             new_recommend_num_spec = new_recommend_num_spec1
# [最原始 hood.py L0594]             # 修正日志
# [最原始 hood.py L0595]             abnormal_fix_log['max_30_in'] = max_30_in
# [最原始 hood.py L0596]             abnormal_fix_log['recommend_abnormal_flag'] = recommend_abnormal_flag
# [最原始 hood.py L0597]             abnormal_fix_log['recommend_diff_json'] = recommend_diff_json
# [最原始 hood.py L0598]             abnormal_fix_log['abnormal_fix'] = abnormal_fix
# [最原始 hood.py L0599]             abnormal_fix_log['new_recommend_num_spec_old'] = new_recommend_num_spec_old
# [最原始 hood.py L0600]             abnormal_fix_log['new_recommend_num_spec2'] = new_recommend_num_spec2
# [最原始 hood.py L0601]             abnormal_fix_log['new_recommend_num_spec3'] = new_recommend_num_spec3
# [最原始 hood.py L0602]             abnormal_fix_log['recommend_diff1'] = recommend_diff1
# [最原始 hood.py L0603]             abnormal_fix_log['recommend_diff2'] = recommend_diff2
# [最原始 hood.py L0604]             abnormal_fix_log['recommend_diff3'] = recommend_diff3
# [最原始 hood.py L0605]             abnormal_fix_log['real_order_min'] = real_order_min
# [最原始 hood.py L0606]             abnormal_fix_log['real_order_max'] = real_order_max
# [最原始 hood.py L0607]         
# [最原始 hood.py L0608]         if spec_order_unit == '大单位订货':
# [最原始 hood.py L0609]             hood_order_type = '果蔬保鲜大单位订货'
# [最原始 hood.py L0610]             hood_flag = 'normal'
# [最原始 hood.py L0611]             recommend_num_spec4 = self.spec(x, base_recommend1, transfer_dic, order_unit_code, hood_flag)
# [最原始 hood.py L0612]             new_recommend_num_spec = recommend_num_spec4
# [最原始 hood.py L0613]             hood_sign = 'True'
# [最原始 hood.py L0614]         elif spec_order_unit == '小单位订货':
# [最原始 hood.py L0615]             hood_order_type = '果蔬保鲜小单位订货'
# [最原始 hood.py L0616]             hood_flag = 'normal'
# [最原始 hood.py L0617]             recommend_num_spec5 = self.spec(x, base_recommend1, transfer_dic, order_unit_code, hood_flag)
# [最原始 hood.py L0618]             new_recommend_num_spec = recommend_num_spec5
# [最原始 hood.py L0619]             hood_sign = 'True'
# [最原始 hood.py L0620]         else:
# [最原始 hood.py L0621]             hood_order_type = '无订货单位'
# [最原始 hood.py L0622]         
# [最原始 hood.py L0623]
# [最原始 hood.py L0624]         # 日志填充
# [最原始 hood.py L0625]         im_log['old_recommend_num'] = recommend_num
# [最原始 hood.py L0626]         im_log['recent_order_forbid_date_cnt'] = recent_order_forbid_date_cnt
# [最原始 hood.py L0627]         im_log['recommend_num_with_tran'] = recommend_base
# [最原始 hood.py L0628]         im_log['new_recommend_num_tmp'] = new_recommend_num
# [最原始 hood.py L0629]         im_log['new_recommend_num'] = new_recommend_num_spec
# [最原始 hood.py L0630]         if float(x["if_clutter"]) == 1:            
# [最原始 hood.py L0631]             im_log['new_recommend_num'] = recommend_num
# [最原始 hood.py L0632]         im_log['new_beginning_inventory'] = new_begin_inventory
# [最原始 hood.py L0633]         im_log['method_reson'] = method_reason
# [最原始 hood.py L0634]         im_log['hood_sign'] = hood_sign
# [最原始 hood.py L0635]         im_log['hood_flag'] = hood_flag
# [最原始 hood.py L0636]         im_log['avg_hight_dailysales'] = avg_hight_dailysales
# [最原始 hood.py L0637]         im_log['avg_low_dailysales'] = avg_low_dailysales
# [最原始 hood.py L0638]         im_log['max_qty'] = max_qty
# [最原始 hood.py L0639]         im_log['open_num_today'] = open_num_today
# [最原始 hood.py L0640]         im_log['date_type_list'] = date_type_list
# [最原始 hood.py L0641]         im_log['new_target_inventory'] = new_target_inventory
# [最原始 hood.py L0642]         im_log['today_out'] = today_out
# [最原始 hood.py L0643]         im_log['tommorrow_out'] = tommorrow_out
# [最原始 hood.py L0644]         im_log['order_base'] = order_base
# [最原始 hood.py L0645]         im_log['min_cot'] = min_cot
# [最原始 hood.py L0646]         im_log['max_cot'] = max_cot
# [最原始 hood.py L0647]         im_log['data_flag'] = data_flag
# [最原始 hood.py L0648]         im_log['sale_date_sale'] = sale_date_sale
# [最原始 hood.py L0649]         im_log['calc_date_sale'] = calc_date_sale
# [最原始 hood.py L0650]         im_log['tomorrow_sale'] = tomorrow_sale
# [最原始 hood.py L0651]         im_log['after_tomorrow_sale'] = after_tomorrow_sale
# [最原始 hood.py L0652]         im_log['yesterday_sale'] = yesterday_sale
# [最原始 hood.py L0653]         im_log['sales_volume'] = sales_volume
# [最原始 hood.py L0654]         im_log['calc_date_sale_log'] = calc_date_sale_log
# [最原始 hood.py L0655]         im_log['safe_min_cot'] = x['safe_min_cot']
# [最原始 hood.py L0656]         im_log['safe_max_cot'] = x['safe_max_cot']
# [最原始 hood.py L0657]         im_log['special_material_dosage_json'] = x['special_material_dosage_json']
# [最原始 hood.py L0658]         im_log['abnormal_fix_log'] = abnormal_fix_log
# [最原始 hood.py L0659]         im_log['learning_humanity_log'] = learning_humanity_log
# [最原始 hood.py L0660]         im_log['hood_order_type'] = hood_order_type
# [最原始 hood.py L0661]         im_log['new_hood_type_low_apply'] = new_hood_type_low_apply  # 新增日志指标
# [最原始 hood.py L0662]         im_log['recommend_base_old_recoder'] = recommend_base_old_recoder  # 新增类型
# [最原始 hood.py L0663]
# [最原始 hood.py L0664]         im_log['order_real_rate'] = x['order_real_rate']
# [最原始 hood.py L0665]         im_log['order_date_real_order'] = x['order_date_real_order']
# [最原始 hood.py L0666]         im_log['order_real_json'] = x['order_real_json']
# [最原始 hood.py L0667]         im_log['inventory_y'] = x['inventory_y']
# [最原始 hood.py L0668]         im_log['base_recommend1'] = base_recommend1
# [最原始 hood.py L0669]         im_log['base_recommend_count'] = base_recommend_count
# [最原始 hood.py L0670]         im_log['his_recommend']=x['his_recommend']
# [最原始 hood.py L0671]         im_log['his_recommend_count']=x['his_recommend_count']  
# [最原始 hood.py L0672]         im_data["hood"] = im_log
# [最原始 hood.py L0673]
# [最原始 hood.py L0674]         x["calc_log"] = json.dumps(im_data)
# [最原始 hood.py L0675]         err_data["hood"] = err_log
# [最原始 hood.py L0676]         x["err_log"] = json.dumps(err_data)
# [最原始 hood.py L0677]
# [最原始 hood.py L0678]         return x[["calc_log", "err_log"]]

# ----------------------------------------------------------------------------
# 【新类 strategyHoodShortNew：从下一行开始执行】
# 【新类用途】作为所有 Hood 路由共享的唯一实际策略类。
# 【新类处理内容】统一执行基础校验、销量计算、库存推演、安全上下限修正、规格取整和日志回写。
# ----------------------------------------------------------------------------
class strategyHoodShortNew(strategyBase):
    """新版通用兜底：保留不区分物料身份的库存上下限主链路。"""

    # 【方法用途】创建策略对象并完成父类初始化。
    # 【方法处理内容】把调用方传入的业务日期保存到 self.ds，供日期偏移、销量计算和主流程使用。
    def __init__(self, ds):
        super(strategyHoodShortNew, self).__init__(ds)
        self.ds = ds

    # 【方法用途】根据指定日期和天数偏移计算另一个业务日期。
    # 【方法处理内容】把 YYYYMMDD 转为日期对象，增加或减少 delta 天，再格式化为 YYYYMMDD 字符串返回。
    def calDeltaDate(self, ds, delta):
        # 销售日=订货日+leading time+1(晚上到货)；如果leading time ==0,则默认为1
        strTime = datetime.datetime.strptime(str(ds), "%Y%m%d")
        saledate = strTime + datetime.timedelta(days=delta)
        new_ds = saledate.strftime("%Y%m%d")
        return new_ds

    # 【方法用途】判断当前物料的基础数据是否允许继续执行兜底。
    # 【方法处理内容】读取上游规格状态，检查 spec、bom 是否为空壳；异常时返回状态 1 和错误详情，正常时返回状态 0。
    def fixData(self, x):
        # 统一执行基础数据校验，不再对散货或指定物料放行。
        err_log = {}
        im_data = json.loads(x["calc_log"])
        spec_status = im_data["rslt_spec"]["status"]
        invalid = len(x["spec"]) == 2 or len(x["bom"]) == 2 or spec_status == 1
        if invalid:
            err_log["status"] = 1
            err_log["spec"] = x["spec"]
            err_log["bom"] = x["bom"]
            return 1, err_log
        return 0, err_log

    # 【方法用途】把基本单位推荐量换算成订货单位数量。
    # 【方法处理内容】按单位换算分子分母转换，结果小数部分低于 0.4 时向下取整，否则向上取整；不识别物料编码和特殊标志。
    def spec(self, x, new_recommend_num, transfer_dic, order_unit_code, hood_flag):
        # 执行基础规格换算和普通取整，不判断物料身份。
        order_result = max(float(new_recommend_num), 0.0)
        unit_denominator = float(transfer_dic.get("unit_denominator", 1.0)) or 1.0
        unit_molecule = float(transfer_dic.get("unit_molecule", 1.0)) or 1.0
        order_result_with_spec = order_result * unit_denominator / unit_molecule
        order_result_floor = math.floor(order_result_with_spec)
        decimal_part = round(order_result_with_spec - order_result_floor, 2)
        if decimal_part < 0.4:
            return order_result_floor
        return math.ceil(order_result_with_spec)

    # 【方法用途】计算一个指定日期应采用的参考销量。
    # 【方法处理内容】预测日优先使用 forecast_qty；高峰日取高峰均销与历史高值的较大值；低峰日取低峰均销与历史低值的较大值。
    def countDateSale(self, x, date, yesterday):
        # 按日期类型计算通用参考销量，不叠加任何物料专用用量。
        # 【逻辑块】检查日期类型和高低峰销量是否满足继续计算的条件。
        date_type_list = json.loads(x["date_type_list"])
        date_flag = json.loads(date_type_list[date]) if date in date_type_list else [1, 1]
        avg_high_sales = float(x["avg_hight_dailysales"])
        avg_low_sales = float(x["avg_low_dailysales"])
        max_sales = float(x["max_sales"])
        low_hist_sales = float(x["low_hist_sales"])
        if str(date_flag[1]) == "1":
            try:
                return float(json.loads(json.loads(x["fc_list"])[date])["forecast_qty"])
            except (KeyError, TypeError, ValueError, json.JSONDecodeError):
                return avg_high_sales
        if str(date_flag[0]) == "1":
            return max(avg_high_sales, max_sales)
        return max(avg_low_sales, low_hist_sales)


    # 【方法用途】执行新版短保的最小通用库存兜底主流程。
    # 【方法处理内容】校验数据、还原基本单位推荐量、推演预计库存、累计备货需求、按 1.4～1.8 默认安全区间修正数量、换算规格并回写日志。
    def run(self, x):
        # 执行本类内部的最小通用库存兜底，不调用其他策略类。
        # 【逻辑块】读取并校验输入，同时把上游订货单位推荐量还原为基本单位数量。
        status, hood_error = self.fixData(x)
        im_data = json.loads(x["calc_log"])
        err_data = json.loads(x["err_log"])
        rslt_spec = im_data["rslt_spec"]
        transfer_dic = rslt_spec["transfer_dic"]
        old_recommend_num = float(rslt_spec["order_result_with_spec"])
        unit_denominator = float(transfer_dic.get("unit_denominator", 1.0)) or 1.0
        unit_molecule = float(transfer_dic.get("unit_molecule", 1.0)) or 1.0
        recommend_base = old_recommend_num / unit_denominator * unit_molecule

        # 【逻辑块】检查日期类型和高低峰销量是否满足继续计算的条件。
        date_type_list = json.loads(x["date_type_list"])
        skip_reason = None
        if status == 1:
            skip_reason = "规格、BOM 或上游规格结果异常"
        elif not date_type_list:
            skip_reason = "缺少日期类型"
        elif float(x["avg_hight_dailysales"]) <= 0.1 or float(x["avg_low_dailysales"]) <= 0.1:
            skip_reason = "缺少有效高峰或低峰销量"

        # 【逻辑块】基础数据不足时不修正推荐量，记录原因后提前返回。
        if skip_reason is not None:
            im_data["hood"] = {
                "hood_sign": False,
                "method_reason": skip_reason,
                "old_recommend_num": old_recommend_num,
                "new_recommend_num": old_recommend_num,
            }
            err_data["hood"] = hood_error
            x["calc_log"] = json.dumps(im_data)
            x["err_log"] = json.dumps(err_data)
            return x[["calc_log", "err_log"]]

        # 【逻辑块】结合提前期和当天到当天用配置，计算预计销售日期。
        leading_time = int(im_data["fc_inv"].get("leading_time", 1))
        if x["is_deal_busi_day"] == "是":
            leading_time += int(x["day_nums"])
        else:
            leading_time += 1
        yesterday = self.calDeltaDate(self.ds, -1)
        sale_date = self.calDeltaDate(self.ds, leading_time)

        # 【逻辑块】逐日扣减参考销量并叠加未签收在途，推演到货日前库存。
        trans_inventory = x["trans_inventory"]
        if isinstance(trans_inventory, str):
            trans_inventory = json.loads(trans_inventory)
        forecast_inventory = max(float(x["inventory"]), 0.0)
        for offset in range(leading_time):
            current_date = self.calDeltaDate(self.ds, offset)
            forecast_inventory -= self.countDateSale(x, current_date, yesterday)
            unsigned_inventory = 0.0
            if current_date in trans_inventory:
                unsigned_inventory = float(trans_inventory[current_date].get("unsigned_inventory", 0.0))
            forecast_inventory = max(forecast_inventory, 0.0) + unsigned_inventory

        # 【逻辑块】累计预计销售日起整个备货周期需要覆盖的参考销量。
        replenish_days = max(int(im_data["tgt_inv"].get("recent_order_forbid_date_cnt", 1)), 1)
        sale_date_sale = 0.0
        for offset in range(replenish_days):
            current_date = self.calDeltaDate(sale_date, offset)
            sale_date_sale += self.countDateSale(x, current_date, yesterday)

        # 【逻辑块】读取安全库存上下限，并根据预计库存决定补货、减量或保持原推荐量。
        safe_min = float(x["safe_min_cot"])
        safe_max = float(x["safe_max_cot"])
        if safe_min == -1 or safe_max == -1:
            safe_min, safe_max = 1.4, 1.8
        target_inventory = forecast_inventory + recommend_base
        hood_sign = False
        method_reason = "库存处于通用安全区间，保留原推荐量"
        if target_inventory < safe_min * sale_date_sale:
            recommend_base += safe_min * sale_date_sale - target_inventory
            hood_sign = True
            method_reason = "预计库存低于通用下限，补足缺口"
        elif target_inventory > safe_max * sale_date_sale:
            recommend_base -= target_inventory - safe_max * sale_date_sale
            hood_sign = True
            method_reason = "预计库存高于通用上限，扣减超出量"

        # 【逻辑块】执行非负保护、规格换算和普通取整，然后回写 hood 计算日志。
        recommend_base = max(recommend_base, 0.0)
        new_recommend_num = self.spec(
            x, recommend_base, transfer_dic, rslt_spec["order_unit_code"], "normal"
        )
        im_data["hood"] = {
            "hood_sign": hood_sign,
            "method_reason": method_reason,
            "old_recommend_num": old_recommend_num,
            "new_recommend_num": new_recommend_num,
            "forecast_inventory": forecast_inventory,
            "sale_date_sale": sale_date_sale,
            "safe_min": safe_min,
            "safe_max": safe_max,
        }
        err_data["hood"] = hood_error
        x["calc_log"] = json.dumps(im_data)
        x["err_log"] = json.dumps(err_data)
        return x[["calc_log", "err_log"]]


# ============================================================================
# 【原类 strategyHood】
# 【原类用途】最原始的默认 Hood 入口。
# 【原类处理内容】只解析并回写 calc_log、err_log，不计算新推荐量；新版用别名把该路由转入统一 ShortNew。
# 【说明】以下内容来自最原始 hood.py，仅增加行号注释前缀，不参与执行。
# ============================================================================
# [最原始 hood.py L0008] class strategyHood(strategyBase):
# 【原方法 strategyHood.__init__ 用途】初始化策略对象。
# 【原方法 strategyHood.__init__ 处理内容】调用父类初始化，并在需要时保存业务日期供后续日期计算。
# [最原始 hood.py L0009]     def __init__(self, ds):
# [最原始 hood.py L0010]         super(strategyHood, self).__init__(ds)
# [最原始 hood.py L0011]
# [最原始 hood.py L0012]
# 【原方法 strategyHood.run 用途】执行默认透传入口。
# 【原方法 strategyHood.run 处理内容】解析并重新写回日志，不修改推荐订货量。
# [最原始 hood.py L0013]     def run(self, x):
# [最原始 hood.py L0014]         im_data = json.loads(x["calc_log"])
# [最原始 hood.py L0015]         err_data = json.loads(x["err_log"])
# [最原始 hood.py L0016]
# [最原始 hood.py L0017]         x["calc_log"] = json.dumps(im_data)
# [最原始 hood.py L0018]         x["err_log"] = json.dumps(err_data)
# [最原始 hood.py L0019]         return x[["calc_log", "err_log"]]
# [最原始 hood.py L0020]
# 【原方法 strategyHood.fixData 用途】检查兜底所需基础数据。
# 【原方法 strategyHood.fixData 处理内容】读取规格、BOM 和上游规格状态；原逻辑部分分类还允许散货绕过校验。
# [最原始 hood.py L0021]     def fixData(self, x):
# [最原始 hood.py L0022]         pass

# ----------------------------------------------------------------------------
# 【新代码 strategyHood：从下一行开始执行】
# 【新代码用途】默认 hood 路由兼容入口。
# 【新代码处理内容】不再执行原透传类，直接使用 strategyHoodShortNew 的通用库存兜底。
# 【实现说明】这是类对象别名，不复制、不继承也不委托另一套实现。
strategyHood = strategyHoodShortNew
# ----------------------------------------------------------------------------


# 【最原始 strategyHoodShort 前置行】保留原文件中该类前面的空行或业务说明。
# [最原始 hood.py L0679]
# [最原始 hood.py L0680]
# [最原始 hood.py L0681]         
# ============================================================================
# 【原类 strategyHoodShort】
# 【原类用途】最原始的旧版短保兜底类。
# 【原类处理内容】与 ShortNew 存在大量重复并包含旧物料特例；新版不恢复该类，旧路由名称直接指向 ShortNew。
# 【说明】以下内容来自最原始 hood.py，仅增加行号注释前缀，不参与执行。
# ============================================================================
# [最原始 hood.py L0682] class strategyHoodShort(strategyBase):
# 【原方法 strategyHoodShort.__init__ 用途】初始化策略对象。
# 【原方法 strategyHoodShort.__init__ 处理内容】调用父类初始化，并在需要时保存业务日期供后续日期计算。
# [最原始 hood.py L0683]     def __init__(self, ds):
# [最原始 hood.py L0684]         super(strategyHoodShort, self).__init__(ds)
# [最原始 hood.py L0685]         self.ds = ds
# [最原始 hood.py L0686]
# 【原方法 strategyHoodShort.calDeltaDate 用途】计算日期偏移。
# 【原方法 strategyHoodShort.calDeltaDate 处理内容】把 YYYYMMDD 转成日期对象，增加或减少天数后再格式化返回。
# [最原始 hood.py L0687]     def calDeltaDate(self, ds, delta):
# [最原始 hood.py L0688]         # 销售日=订货日+leading time+1(晚上到货)；如果leading time ==0,则默认为1
# [最原始 hood.py L0689]         strTime = datetime.datetime.strptime(str(ds), "%Y%m%d")
# [最原始 hood.py L0690]         saledate = strTime + datetime.timedelta(days=delta)
# [最原始 hood.py L0691]         new_ds = saledate.strftime("%Y%m%d")
# [最原始 hood.py L0692]         return new_ds
# [最原始 hood.py L0693]
# 【原方法 strategyHoodShort.fixData 用途】检查兜底所需基础数据。
# 【原方法 strategyHoodShort.fixData 处理内容】读取规格、BOM 和上游规格状态；原逻辑部分分类还允许散货绕过校验。
# [最原始 hood.py L0694]     def fixData(self, x):
# [最原始 hood.py L0695]         err_log = {}
# [最原始 hood.py L0696]         im_data = json.loads(x["calc_log"])
# [最原始 hood.py L0697]         spec_status = im_data["rslt_spec"]["status"]
# [最原始 hood.py L0698]
# [最原始 hood.py L0699]         if (len(x["spec"]) == 2 or len(x["bom"]) == 2 or spec_status == 1)and float(x["if_clutter"]) != 1:
# [最原始 hood.py L0700]             err_log["status"] = 1
# [最原始 hood.py L0701]             err_log["spec"] = x["spec"]
# [最原始 hood.py L0702]             err_log["bom"] = x["bom"]
# [最原始 hood.py L0703]             status = 1
# [最原始 hood.py L0704]         else:
# [最原始 hood.py L0705]             status = 0
# [最原始 hood.py L0706]         return status, err_log
# [最原始 hood.py L0707]
# 【原方法 strategyHoodShort.spec 用途】完成单位换算和订货规格取整。
# 【原方法 strategyHoodShort.spec 处理内容】按换算分子分母转换数量，再结合分类阈值、物料标志或包装配置向上/向下取整。
# [最原始 hood.py L0708]     def spec(self, x, new_recommend_num,transfer_dic,order_unit_code,hood_flag):
# [最原始 hood.py L0709]         order_result = float(new_recommend_num)
# [最原始 hood.py L0710]         unit_denominator = float(transfer_dic['unit_denominator']) if 'unit_denominator' in transfer_dic else 1.0
# [最原始 hood.py L0711]         unit_molecule = float(transfer_dic['unit_molecule']) if 'unit_molecule' in transfer_dic else 1.0
# [最原始 hood.py L0712]         round_unit_code = x['round_unit_code']
# [最原始 hood.py L0713]         round_safe = float(x['round_safe'])
# [最原始 hood.py L0714]         round_threshold = float(x['round_threshold'])
# [最原始 hood.py L0715]
# [最原始 hood.py L0716]         order_result_with_spec = (order_result * unit_denominator) / unit_molecule
# [最原始 hood.py L0717]
# [最原始 hood.py L0718]
# [最原始 hood.py L0719]         #### 空值处理
# [最原始 hood.py L0720]         #### 增加逻辑 二舍三入
# [最原始 hood.py L0721]         try:
# [最原始 hood.py L0722]             order_result_with_spec_floor = math.floor(order_result_with_spec)
# [最原始 hood.py L0723]         except Exception:
# [最原始 hood.py L0724]             order_result_with_spec_floor = 0
# [最原始 hood.py L0725]
# [最原始 hood.py L0726]         order_result_with_spec_dec = round(order_result_with_spec - order_result_with_spec_floor, 2)
# [最原始 hood.py L0727]         
# [最原始 hood.py L0728]         if x['material_code'] in ('4016895','4032828','4700095','4732881','1002112','4003303') or hood_flag == 'min':
# [最原始 hood.py L0729]             order_result_with_spec = math.ceil(order_result_with_spec)
# [最原始 hood.py L0730]         else:
# [最原始 hood.py L0731]             if order_result_with_spec_dec < 0.3:
# [最原始 hood.py L0732]                 order_result_with_spec = order_result_with_spec_floor
# [最原始 hood.py L0733]             else:
# [最原始 hood.py L0734]                 order_result_with_spec = math.ceil(order_result_with_spec)
# [最原始 hood.py L0735]
# [最原始 hood.py L0736]
# [最原始 hood.py L0737]         #处理订货数按门店期望适配更高规格标准，10包=1件，当订货数达到阈值，定10包
# [最原始 hood.py L0738]         order_round = order_result_with_spec / round_safe
# [最原始 hood.py L0739]         order_round_floor = math.floor(order_round)
# [最原始 hood.py L0740]         order_round_dec = round(order_round - order_round_floor, 2)
# [最原始 hood.py L0741]         old_order_result_with_spec = 0
# [最原始 hood.py L0742]         if round_unit_code == order_unit_code and order_round_dec > round_threshold:
# [最原始 hood.py L0743]             old_order_result_with_spec = order_result_with_spec
# [最原始 hood.py L0744]             order_result_with_spec = math.ceil(order_round) * round_safe
# [最原始 hood.py L0745]
# [最原始 hood.py L0746]         return order_result_with_spec
# [最原始 hood.py L0747]
# 【原方法 strategyHoodShort.countDateSale 用途】计算指定日期参考销量。
# 【原方法 strategyHoodShort.countDateSale 处理内容】根据日期类型选择预测、高峰或低峰销量；部分原分类还叠加特殊用量或开包量。
# [最原始 hood.py L0748]     def countDateSale(self,x,date,yesterday):
# [最原始 hood.py L0749]         bizDate = datetime.datetime.strptime(str(date), "%Y%m%d")
# [最原始 hood.py L0750]         dtommorrow = bizDate + datetime.timedelta(days=1)
# [最原始 hood.py L0751]         tommorrow = dtommorrow.strftime("%Y%m%d")
# [最原始 hood.py L0752]         dtyesterday = datetime.datetime.strptime(str(yesterday), "%Y%m%d")
# [最原始 hood.py L0753]         dttoday = dtyesterday + datetime.timedelta(days=1)
# [最原始 hood.py L0754]         today = dttoday.strftime("%Y%m%d")
# [最原始 hood.py L0755]         date_type_list = json.loads(x['date_type_list']) # 日期类型
# [最原始 hood.py L0756]         yesterday_out = x['open_num_today']  # 昨天销量
# [最原始 hood.py L0757]         avg_hight_dailysales = x['avg_hight_dailysales']
# [最原始 hood.py L0758]         avg_low_dailysales = x['avg_low_dailysales']
# [最原始 hood.py L0759]         json_fc_list = json.loads(x["fc_list"]) 
# [最原始 hood.py L0760]         fc_list = json.loads(json_fc_list[date]) if date in json_fc_list else {"fc_table":0.0}
# [最原始 hood.py L0761]         fc_table = float(fc_list['fc_table']) if fc_list['fc_table']==fc_list['fc_table'] else 0.0
# [最原始 hood.py L0762]         json_special_material_dosage = json.loads(x["special_material_dosage_json"])
# [最原始 hood.py L0763]         tab_num = float(json_special_material_dosage['tab_num']) if 'tab_num' in json_special_material_dosage else 0.0
# [最原始 hood.py L0764]         material_dosage = float(json_special_material_dosage['material_dosage']) if 'material_dosage' in json_special_material_dosage else 0.0
# [最原始 hood.py L0765]         dosage_unit_code = json_special_material_dosage['dosage_unit_code'] if 'dosage_unit_code' in json_special_material_dosage else 'X1X'
# [最原始 hood.py L0766]         date_flag = json.loads(date_type_list[date]) if date in date_type_list else [1,1]
# [最原始 hood.py L0767]         yesterday_flag = json.loads(date_type_list[yesterday]) if yesterday in date_type_list else [1,1]
# [最原始 hood.py L0768]         tommorrow_flag = json.loads(date_type_list[tommorrow]) if tommorrow in date_type_list else [1,1]
# [最原始 hood.py L0769]         today_flag = json.loads(date_type_list[today]) if today in date_type_list else [1,1]
# [最原始 hood.py L0770]         max_sales = x['max_sales']
# [最原始 hood.py L0771]         low_hist_sales = x['low_hist_sales']
# [最原始 hood.py L0772]
# [最原始 hood.py L0773]         if str(date_flag[1]) == '1':
# [最原始 hood.py L0774]             try:
# [最原始 hood.py L0775]                 fore = json.loads(json.loads(x['fc_list'])[date])['forecast_qty']
# [最原始 hood.py L0776]             except:
# [最原始 hood.py L0777]                 fore = avg_hight_dailysales
# [最原始 hood.py L0778]             date_sale = fore
# [最原始 hood.py L0779]         elif str(date_flag[0]) == '1' and str(date_flag[1]) == '0':
# [最原始 hood.py L0780]             date_sale = avg_hight_dailysales if avg_hight_dailysales > max_sales else max_sales
# [最原始 hood.py L0781]         elif str(date_flag[0]) == '0':
# [最原始 hood.py L0782]             date_sale = avg_low_dailysales if avg_low_dailysales > low_hist_sales else low_hist_sales
# [最原始 hood.py L0783]
# [最原始 hood.py L0784]         #增加特殊品用量
# [最原始 hood.py L0785]         special_material_dosage_num = fc_table / tab_num * material_dosage if dosage_unit_code == x['material_base_unit_code'] else 0.0
# [最原始 hood.py L0786]         date_sale += special_material_dosage_num
# [最原始 hood.py L0787]         return date_sale
# 【原方法 strategyHoodShort.deal_log 用途】汇总多日参考销量。
# 【原方法 strategyHoodShort.deal_log 处理内容】计算昨天、未来七天和备货周期销量，为原主流程及日志提供数据。
# [最原始 hood.py L0788]     def deal_log(self,x):
# [最原始 hood.py L0789]         im_data = json.loads(x["calc_log"])
# [最原始 hood.py L0790]         logistic = json.loads(x['logistic'])
# [最原始 hood.py L0791]         leading_time = im_data['fc_inv']['leading_time'] if 'leading_time' in im_data['fc_inv'] else 1
# [最原始 hood.py L0792]         recent_order_forbid_date_cnt = im_data["tgt_inv"]["recent_order_forbid_date_cnt"] if 'recent_order_forbid_date_cnt' in im_data['tgt_inv'] else 1
# [最原始 hood.py L0793]         yesterday = self.calDeltaDate(self.ds, -1)
# [最原始 hood.py L0794]         calc_date = self.calDeltaDate(self.ds, 0)
# [最原始 hood.py L0795]         tomorrow = self.calDeltaDate(self.ds, 1)
# [最原始 hood.py L0796]         after_tomorrow = self.calDeltaDate(self.ds, 2)
# [最原始 hood.py L0797]         calc_date_4 = self.calDeltaDate(self.ds, 3)
# [最原始 hood.py L0798]         calc_date_5 = self.calDeltaDate(self.ds, 4)
# [最原始 hood.py L0799]         calc_date_6 = self.calDeltaDate(self.ds, 5)
# [最原始 hood.py L0800]         calc_date_7 = self.calDeltaDate(self.ds, 6)
# [最原始 hood.py L0801]         
# [最原始 hood.py L0802]         #计算是否当天到当天用 1016 海南仓限定
# [最原始 hood.py L0803]         is_deal_busi_day = x["is_deal_busi_day"]
# [最原始 hood.py L0804]         day_nums = int(x["day_nums"])
# [最原始 hood.py L0805]         if is_deal_busi_day == '是':
# [最原始 hood.py L0806]             leading_time_new = leading_time + day_nums
# [最原始 hood.py L0807]         else:
# [最原始 hood.py L0808]             leading_time_new = leading_time + 1
# [最原始 hood.py L0809]
# [最原始 hood.py L0810]         sale_date = self.calDeltaDate(self.ds, leading_time_new)
# [最原始 hood.py L0811]
# [最原始 hood.py L0812]         yesterday_sale = self.countDateSale(x,yesterday,yesterday)
# [最原始 hood.py L0813]         calc_date_sale = self.countDateSale(x,calc_date,yesterday)
# [最原始 hood.py L0814]         tomorrow_sale = self.countDateSale(x,tomorrow,yesterday)
# [最原始 hood.py L0815]         after_tomorrow_sale = self.countDateSale(x,after_tomorrow,yesterday)
# [最原始 hood.py L0816]         calc_date_4_sale = self.countDateSale(x,calc_date_4,yesterday)
# [最原始 hood.py L0817]         calc_date_5_sale = self.countDateSale(x,calc_date_5,yesterday)
# [最原始 hood.py L0818]         calc_date_6_sale = self.countDateSale(x,calc_date_6,yesterday)
# [最原始 hood.py L0819]         calc_date_7_sale = self.countDateSale(x,calc_date_7,yesterday)
# [最原始 hood.py L0820]         sale_date_sale = 0.001
# [最原始 hood.py L0821]         for i in range(0,recent_order_forbid_date_cnt):
# [最原始 hood.py L0822]             sale_date_tmp = self.calDeltaDate(sale_date, i)
# [最原始 hood.py L0823]             sale_date_sale_tmp = self.countDateSale(x,sale_date_tmp,yesterday)
# [最原始 hood.py L0824]             sale_date_sale += sale_date_sale_tmp
# [最原始 hood.py L0825]         return calc_date_sale,yesterday_sale,tomorrow_sale,after_tomorrow_sale,sale_date_sale,calc_date_4_sale,calc_date_5_sale,calc_date_6_sale,calc_date_7_sale
# [最原始 hood.py L0826]
# 【原方法 strategyHoodShort.run 用途】执行最原始旧版短保主流程。
# 【原方法 strategyHoodShort.run 处理内容】使用旧版短保库存计算和多组物料后置修正规则生成结果。
# [最原始 hood.py L0827]     def run(self, x):
# [最原始 hood.py L0828]         # print("进行兜底",x["store_code"])
# [最原始 hood.py L0829]         status, err_log = self.fixData(x)
# [最原始 hood.py L0830]         im_log = {}
# [最原始 hood.py L0831]         hood_sign = False
# [最原始 hood.py L0832]         method_reason = "没有进行兜底修正"
# [最原始 hood.py L0833]         new_recommend_num = 0
# [最原始 hood.py L0834]         new_recommend_num_spec = 0
# [最原始 hood.py L0835]
# [最原始 hood.py L0836]         im_data = json.loads(x["calc_log"])
# [最原始 hood.py L0837]         err_data = json.loads(x["err_log"])
# [最原始 hood.py L0838]
# [最原始 hood.py L0839]         fc_inv = im_data['fc_inv']
# [最原始 hood.py L0840]         tgt_inv = im_data['tgt_inv']
# [最原始 hood.py L0841]         deduct = im_data['deduct']
# [最原始 hood.py L0842]         trans_inventory = fc_inv['trans_inventory']
# [最原始 hood.py L0843]         fc_list = fc_inv['fc_list']
# [最原始 hood.py L0844]         divides = im_data['tgt_inv']['divides'] if 'divides' in im_data['tgt_inv'] else 'N'
# [最原始 hood.py L0845]         trans_inventory_today = float(trans_inventory[self.ds][
# [最原始 hood.py L0846]             'unsigned_inventory']) if self.ds in trans_inventory and 'unsigned_inventory' in trans_inventory[
# [最原始 hood.py L0847]             self.ds] else 0
# [最原始 hood.py L0848]         trans_inventory_all = fc_inv["trans_inventory_all"] if 'trans_inventory_all' in fc_inv else 0
# [最原始 hood.py L0849]         recent_order_forbid_date_cnt = tgt_inv["recent_order_forbid_date_cnt"] if "recent_order_forbid_date_cnt" in tgt_inv else 1
# [最原始 hood.py L0850]         real_inventory = builtins.max(im_data['real_inventory'], 0) if 'real_inventory' in im_data else 0
# [最原始 hood.py L0851]         inventory = float(x["inventory"])
# [最原始 hood.py L0852]         order_base = builtins.max(deduct['deduct'], 0) if 'deduct' in deduct else 0
# [最原始 hood.py L0853]         recommend_num = im_data["rslt_spec"]["order_result_with_spec"]
# [最原始 hood.py L0854]         order_unit_code = im_data["rslt_spec"]["order_unit_code"]
# [最原始 hood.py L0855]         transfer_dic = im_data["rslt_spec"]["transfer_dic"]
# [最原始 hood.py L0856]         unit_denominator = float(transfer_dic['unit_denominator']) if 'unit_denominator' in transfer_dic else 1.0
# [最原始 hood.py L0857]         unit_molecule = float(transfer_dic['unit_molecule']) if 'unit_molecule' in transfer_dic else 1.0
# [最原始 hood.py L0858]         recent_order_forbid_date_cnt = im_data["tgt_inv"]["recent_order_forbid_date_cnt"] if 'recent_order_forbid_date_cnt' in im_data['tgt_inv'] else 0
# [最原始 hood.py L0859]         logistic = json.loads(x['logistic'])
# [最原始 hood.py L0860]         leading_time = im_data['fc_inv']['leading_time'] if 'leading_time' in im_data['fc_inv'] else 1
# [最原始 hood.py L0861]         avg_hight_dailysales = x['avg_hight_dailysales']
# [最原始 hood.py L0862]         avg_low_dailysales = x['avg_low_dailysales']
# [最原始 hood.py L0863]         max_target_inventory = x['max_target_inventory'] if 'max_target_inventory' in x and x[
# [最原始 hood.py L0864]             'max_target_inventory'] != -1 or recent_order_forbid_date_cnt > 1 else 9999
# [最原始 hood.py L0865]         min_target_inventory = x['min_target_inventory'] if 'min_target_inventory' in x and x[
# [最原始 hood.py L0866]             'min_target_inventory'] != -1 else 0
# [最原始 hood.py L0867]         max_qty = x['max_qty']
# [最原始 hood.py L0868]         max_30_in = json.loads(x['max_30_in'])
# [最原始 hood.py L0869]         recommend_abnormal_flag = x['recommend_abnormal_flag']
# [最原始 hood.py L0870]         recommend_diff_json = json.loads(x['recommend_diff'])
# [最原始 hood.py L0871]         learning_about_humanity = json.loads(x['learning_about_humanity'])
# [最原始 hood.py L0872]         order_real_rate = json.loads(x['order_real_rate'])
# [最原始 hood.py L0873]         order_date_real_order = json.loads(x['order_date_real_order'])
# [最原始 hood.py L0874]         open_num_today = x['open_num_today']  # 昨天销量
# [最原始 hood.py L0875]         date_type_list = json.loads(x['date_type_list']) # 日期类型
# [最原始 hood.py L0876]         recommend_list = json.loads(x['recommend_list']) # 近几天开货量
# [最原始 hood.py L0877]         sale_out_list = json.loads(x['sale_out_list']) # 近几天销量
# [最原始 hood.py L0878]         json_fc_list = json.loads(x["fc_list"]) if x['fc_list'] == x['fc_list'] else {}
# [最原始 hood.py L0879]         material_code = x['material_code']
# [最原始 hood.py L0880]         json_ti = json.loads(x["trans_inventory"])
# [最原始 hood.py L0881]
# [最原始 hood.py L0882]         calc_date_sale,yesterday_sale,tomorrow_sale,after_tomorrow_sale,sale_date_sale,calc_date_4_sale,calc_date_5_sale,calc_date_6_sale,calc_date_7_sale = self.deal_log(x)
# [最原始 hood.py L0883]         calc_date_sale_log = {}
# [最原始 hood.py L0884]         calc_date_sale_log["calc_date_1_sale"] = calc_date_sale
# [最原始 hood.py L0885]         calc_date_sale_log["calc_date_2_sale"] = tomorrow_sale
# [最原始 hood.py L0886]         calc_date_sale_log["calc_date_3_sale"] = after_tomorrow_sale
# [最原始 hood.py L0887]         calc_date_sale_log["calc_date_4_sale"] = calc_date_4_sale
# [最原始 hood.py L0888]         calc_date_sale_log["calc_date_5_sale"] = calc_date_5_sale
# [最原始 hood.py L0889]         calc_date_sale_log["calc_date_6_sale"] = calc_date_6_sale
# [最原始 hood.py L0890]         calc_date_sale_log["calc_date_7_sale"] = calc_date_7_sale
# [最原始 hood.py L0891]         t_4_date = self.calDeltaDate(self.ds, -4)
# [最原始 hood.py L0892]         t_3_date = self.calDeltaDate(self.ds, -3)
# [最原始 hood.py L0893]         t_2_date = self.calDeltaDate(self.ds, -2)
# [最原始 hood.py L0894]         t_1_date = self.calDeltaDate(self.ds, -1)
# [最原始 hood.py L0895]
# [最原始 hood.py L0896]         t_4_num =  float(recommend_list[t_4_date]) if t_4_date in recommend_list else 0
# [最原始 hood.py L0897]         t_3_num =  float(recommend_list[t_3_date]) if t_3_date in recommend_list else 0
# [最原始 hood.py L0898]         t_2_num =  float(recommend_list[t_2_date]) if t_2_date in recommend_list else 0
# [最原始 hood.py L0899]         t_2_sale =  float(sale_out_list[t_2_date]) if t_2_date in sale_out_list else 0
# [最原始 hood.py L0900]         t_1_sale =  float(sale_out_list[t_1_date]) if t_1_date in sale_out_list else 0
# [最原始 hood.py L0901]
# [最原始 hood.py L0902]         if t_4_num == 0.0:
# [最原始 hood.py L0903]             t_2_sale = 0
# [最原始 hood.py L0904]         if t_3_num == 0.0:
# [最原始 hood.py L0905]             open_num_today = 0        
# [最原始 hood.py L0906]
# [最原始 hood.py L0907]         recommend_base = recommend_num / float(unit_denominator) * float(unit_molecule)
# [最原始 hood.py L0908]
# [最原始 hood.py L0909]         if len(x["spec"]) == 2 or len(x["bom"]) == 2 or status == 1 or status == 2 or len(date_type_list) == 0 or avg_hight_dailysales == 0.1 or avg_low_dailysales == 0.1:
# [最原始 hood.py L0910]             # 除两款鲜切肉，其余暂时不走兜底
# [最原始 hood.py L0911]             im_log['recent_order_forbid_date_cnt'] = recent_order_forbid_date_cnt
# [最原始 hood.py L0912]             im_log['old_recommend_num'] = recommend_num
# [最原始 hood.py L0913]             im_log['recommend_num_with_tran'] = recommend_base
# [最原始 hood.py L0914]             im_log['new_recommend_num_tmp'] = recommend_num
# [最原始 hood.py L0915]             im_log['new_recommend_num'] = recommend_num
# [最原始 hood.py L0916]             if float(x["if_clutter"]) == 1:            
# [最原始 hood.py L0917]                 im_log['new_recommend_num'] = recommend_num
# [最原始 hood.py L0918]             im_log['method_reson'] = method_reason
# [最原始 hood.py L0919]             im_log['hood_sign'] = hood_sign
# [最原始 hood.py L0920]             im_log['avg_hight_dailysales'] = avg_hight_dailysales
# [最原始 hood.py L0921]             im_log['avg_low_dailysales'] = avg_low_dailysales
# [最原始 hood.py L0922]             im_log['new_beginning_inventory'] = 0
# [最原始 hood.py L0923]             im_log['max_qty'] = max_qty
# [最原始 hood.py L0924]             im_log['open_num_today'] = open_num_today
# [最原始 hood.py L0925]             im_log['date_type_list'] = date_type_list
# [最原始 hood.py L0926]             im_log['beginning_inventory'] = 0
# [最原始 hood.py L0927]             im_log['real_inventory'] = 0
# [最原始 hood.py L0928]             im_log['trans_inventory_today'] = trans_inventory_today
# [最原始 hood.py L0929]             im_log['sale_date_sale'] = sale_date_sale
# [最原始 hood.py L0930]             im_log['calc_date_sale'] = calc_date_sale
# [最原始 hood.py L0931]             im_log['tomorrow_sale'] = tomorrow_sale
# [最原始 hood.py L0932]             im_log['after_tomorrow_sale'] = after_tomorrow_sale
# [最原始 hood.py L0933]             im_log['yesterday_sale'] = yesterday_sale
# [最原始 hood.py L0934]             im_log['calc_date_sale_log'] = calc_date_sale_log
# [最原始 hood.py L0935]             im_log['special_material_dosage_json'] = x['special_material_dosage_json']
# [最原始 hood.py L0936]             im_data["hood"] = im_log
# [最原始 hood.py L0937]             x["calc_log"] = json.dumps(im_data)
# [最原始 hood.py L0938]             err_data["hood"] = err_log
# [最原始 hood.py L0939]             x["err_log"] = json.dumps(err_data)
# [最原始 hood.py L0940]             return x[["calc_log", "err_log"]]
# [最原始 hood.py L0941]        
# [最原始 hood.py L0942]
# [最原始 hood.py L0943]         today = self.calDeltaDate(self.ds, 0)
# [最原始 hood.py L0944]         yesterday = self.calDeltaDate(self.ds, -1)
# [最原始 hood.py L0945]         tomorrow = self.calDeltaDate(self.ds, 1)
# [最原始 hood.py L0946]         after_tomorrow = self.calDeltaDate(self.ds, 2)
# [最原始 hood.py L0947]
# [最原始 hood.py L0948]         #计算是否当天到当天用 1016 海南仓限定
# [最原始 hood.py L0949]         is_deal_busi_day = x["is_deal_busi_day"]
# [最原始 hood.py L0950]         day_nums = int(x["day_nums"])
# [最原始 hood.py L0951]         if is_deal_busi_day == '是':
# [最原始 hood.py L0952]             leading_time_new = leading_time + day_nums
# [最原始 hood.py L0953]         else:
# [最原始 hood.py L0954]             leading_time_new = leading_time + 1
# [最原始 hood.py L0955]         sale_date = self.calDeltaDate(self.ds, leading_time_new)
# [最原始 hood.py L0956]         sale_date_1 = self.calDeltaDate(self.ds, leading_time_new + 1)
# [最原始 hood.py L0957]         sale_date_flag = json.loads(date_type_list[sale_date]) if sale_date in date_type_list else [1,1]
# [最原始 hood.py L0958]         sale_date_1_flag = json.loads(date_type_list[sale_date_1]) if sale_date_1 in date_type_list else [1,1]
# [最原始 hood.py L0959]         #判断销售日是工作日还是非工作日
# [最原始 hood.py L0960]         data_flag = '非工作日' if str(sale_date_flag[0]) == '1' or str(sale_date_flag[1]) == '1' or str(sale_date_1_flag[0]) == '1' or str(sale_date_1_flag[1]) == '1' else '工作日'
# [最原始 hood.py L0961]         order_real_rate_num = float(order_real_rate[data_flag]) if data_flag in order_real_rate and data_flag in order_date_real_order else 0.0
# [最原始 hood.py L0962]         order_date_real_order_num = float(order_date_real_order[data_flag]) if data_flag in order_real_rate and data_flag in order_date_real_order else 0.0
# [最原始 hood.py L0963]         fc_list = json.loads(json_fc_list[sale_date]) if sale_date in json_fc_list else {"forecast_qty":0, "new_std":0,"divides":"N","claim_loss_ratio":0.0}
# [最原始 hood.py L0964]         forecast_qty = float(fc_list["forecast_qty"])
# [最原始 hood.py L0965]         trans_inventory_today = float(json_ti[today][
# [最原始 hood.py L0966]                 "unsigned_inventory"]) if today in json_ti and "unsigned_inventory" in json_ti[
# [最原始 hood.py L0967]                 today] else 0
# [最原始 hood.py L0968]         today_out = self.countDateSale(x,today,yesterday)
# [最原始 hood.py L0969]         tommorrow_out = self.countDateSale(x,tomorrow,yesterday)
# [最原始 hood.py L0970]         #目标库存=实时库存+今日到货-max(昨日销量，今日参考日均销）-max(昨日销量，明日参考日均销）+建议基本单位开货量
# [最原始 hood.py L0971]         new_begin_inventory = max(inventory,0)
# [最原始 hood.py L0972]         trans_inventory_all = 0
# [最原始 hood.py L0973]         for i in range(-7,leading_time_new):
# [最原始 hood.py L0974]             str_biz_date = self.calDeltaDate(self.ds,i)
# [最原始 hood.py L0975]             biz_date_sale = self.countDateSale(x,str_biz_date,yesterday) if i >= 0 else 0
# [最原始 hood.py L0976]             trans_inventory = float(json_ti[str_biz_date][
# [最原始 hood.py L0977]                 "unsigned_inventory"]) if str_biz_date in json_ti and "unsigned_inventory" in json_ti[
# [最原始 hood.py L0978]                 str_biz_date] else 0
# [最原始 hood.py L0979]             trans_inventory_all += trans_inventory
# [最原始 hood.py L0980]             new_begin_inventory -= biz_date_sale
# [最原始 hood.py L0981]             new_begin_inventory = max(new_begin_inventory,0) + trans_inventory
# [最原始 hood.py L0982]         new_target_inventory = new_begin_inventory + recommend_base
# [最原始 hood.py L0983]
# [最原始 hood.py L0984]         min_cot,max_cot,sales_volume = 0,0,0
# [最原始 hood.py L0985]         sale_date_volume = sale_date
# [最原始 hood.py L0986]         for i in range(0,recent_order_forbid_date_cnt):
# [最原始 hood.py L0987]             out = self.countDateSale(x,sale_date_volume,yesterday)
# [最原始 hood.py L0988]             sales_volume += out
# [最原始 hood.py L0989]             sale_date_volume = self.calDeltaDate(sale_date_volume, 1)
# [最原始 hood.py L0990]         if material_code in ('4016895','4032828','4700095','4732881','1002112','4003303','4001184','4001249','1000649','4046282'):
# [最原始 hood.py L0991]             min_cot,max_cot = 1.0,1.2
# [最原始 hood.py L0992]         elif material_code in ('1012399','1000198','4000629','4700046','1000154','4025029','1012397','4026382','4700060','4701371','4000353','1013148','4043451'):
# [最原始 hood.py L0993]             min_cot,max_cot = 1.6,2.0
# [最原始 hood.py L0994]         elif material_code in ('3001899','1000649','4016895','4700095','1002112','4003303') or '净' in x["material_name"] or '去皮' in x["material_name"]:
# [最原始 hood.py L0995]             min_cot,max_cot = 1.0,1.0
# [最原始 hood.py L0996]         elif x["route_categories"] in ('冷藏','常温'):
# [最原始 hood.py L0997]             min_cot,max_cot = 1.6,2.0
# [最原始 hood.py L0998]         else :
# [最原始 hood.py L0999]             min_cot,max_cot = 1.4,1.8
# [最原始 hood.py L1000]         #当系数有附值时，采用海豹配置的赋值
# [最原始 hood.py L1001]         if float(x['safe_min_cot']) == -1 or float(x['safe_max_cot'])== -1:
# [最原始 hood.py L1002]             pass 
# [最原始 hood.py L1003]         else:
# [最原始 hood.py L1004]             min_cot = float(x['safe_min_cot'])
# [最原始 hood.py L1005]             max_cot = float(x['safe_max_cot'])
# [最原始 hood.py L1006]         #判断订货方式
# [最原始 hood.py L1007]         if order_real_rate_num > 0.5:
# [最原始 hood.py L1008]             recommend_base = order_date_real_order_num
# [最原始 hood.py L1009]             hood_order_type = '常用订货量'
# [最原始 hood.py L1010]             hood_flag = 'normal'
# [最原始 hood.py L1011]             if trans_inventory_today > 2 * avg_hight_dailysales and trans_inventory_today > 2 * forecast_qty:
# [最原始 hood.py L1012]                 recommend_base = 0
# [最原始 hood.py L1013]                 hood_order_type = '昨日囤货'
# [最原始 hood.py L1014]         #鲜切羊肉 按预测开
# [最原始 hood.py L1015]         elif material_code in ('4034009'):
# [最原始 hood.py L1016]             recommend_base = forecast_qty
# [最原始 hood.py L1017]             hood_order_type = '鲜切肉'
# [最原始 hood.py L1018]             hood_flag = 'min'
# [最原始 hood.py L1019]         elif float(x["inventory_y"]) == 1 :
# [最原始 hood.py L1020]             hood_order_type = '库存可信'
# [最原始 hood.py L1021]             # 增加阈值判定标识，标记是被最大/最小拦住，透传到规格转换
# [最原始 hood.py L1022]             hood_flag = 'normal'
# [最原始 hood.py L1023]             # 判断订货量是否在兜底逻辑范围区间内
# [最原始 hood.py L1024]             if new_target_inventory < min_cot * sales_volume:
# [最原始 hood.py L1025]                 recommend_base += min_cot * sales_volume - new_target_inventory
# [最原始 hood.py L1026]                 hood_flag = 'min'
# [最原始 hood.py L1027]                 method_reason = '兜底加量'
# [最原始 hood.py L1028]             elif new_target_inventory > max_cot * sales_volume:
# [最原始 hood.py L1029]                 recommend_base -= new_target_inventory - (max_cot * sales_volume) 
# [最原始 hood.py L1030]                 hood_flag = 'max'
# [最原始 hood.py L1031]                 method_reason = '兜底减量'
# [最原始 hood.py L1032]             else:
# [最原始 hood.py L1033]                 pass 
# [最原始 hood.py L1034]             recommend_base = min(recommend_base,sale_date_sale)
# [最原始 hood.py L1035]             ####库存可信下的订货量对比昨天订货量是否是参考日均销量，如果是，今天也最低定参考日均销
# [最原始 hood.py L1036]             sale_date_sale_spec = (sale_date_sale * unit_denominator) / unit_molecule
# [最原始 hood.py L1037]             sale_date_sale_spec_base = math.ceil(sale_date_sale_spec) / unit_denominator * unit_molecule
# [最原始 hood.py L1038]             if trans_inventory_all == sale_date_sale_spec_base:
# [最原始 hood.py L1039]                 recommend_base = max(recommend_base,sale_date_sale)
# [最原始 hood.py L1040]         else:
# [最原始 hood.py L1041]             recommend_base = sales_volume
# [最原始 hood.py L1042]             hood_order_type = '库存不可信'
# [最原始 hood.py L1043]             hood_flag = 'min'
# [最原始 hood.py L1044]             if trans_inventory_today > 2 * avg_hight_dailysales and trans_inventory_today > 2 * forecast_qty:
# [最原始 hood.py L1045]                 recommend_base = 0
# [最原始 hood.py L1046]                 hood_order_type = '昨日囤货'
# [最原始 hood.py L1047]             ####当库存不可信时，如果按正常计算不需要开货，且昨天没开，今天不开货
# [最原始 hood.py L1048]             elif recommend_num == 0 and trans_inventory_all == 0:
# [最原始 hood.py L1049]                 recommend_base = 0
# [最原始 hood.py L1050]                 hood_order_type = '正常计算不需要开货，且昨天没开'
# [最原始 hood.py L1051]             else:
# [最原始 hood.py L1052]                 pass
# [最原始 hood.py L1053]         #学习订货水平高的门店的周转水平,优秀门店维持的周转比最小目标大，比最大目标小
# [最原始 hood.py L1054]         learning_humanity_log = {}
# [最原始 hood.py L1055]         if data_flag in learning_about_humanity :
# [最原始 hood.py L1056]             learning_flag = 'false'
# [最原始 hood.py L1057]             learning_cot = float(learning_about_humanity[data_flag])
# [最原始 hood.py L1058]             learning_humanity_log['learning_flag'] = learning_flag
# [最原始 hood.py L1059]             learning_humanity_log['learning_cot'] = learning_cot
# [最原始 hood.py L1060]             learning_humanity_log['learning_about_humanity_json'] = learning_about_humanity
# [最原始 hood.py L1061]             if learning_cot > min_cot and learning_cot < max_cot and new_target_inventory > learning_cot * sales_volume:
# [最原始 hood.py L1062]                 order_base_learning_before = float(recommend_base)
# [最原始 hood.py L1063]                 order_base_learning_before = builtins.max(0,order_base_learning_before)
# [最原始 hood.py L1064]                 recommend_base = (learning_cot * sales_volume) - new_begin_inventory
# [最原始 hood.py L1065]                 learning_flag = 'true'
# [最原始 hood.py L1066]                 method_reason = '学习门店周转水平'
# [最原始 hood.py L1067]                 recommend_learning_before = self.spec(x, order_base_learning_before,transfer_dic,order_unit_code,hood_flag)
# [最原始 hood.py L1068]
# [最原始 hood.py L1069]                 learning_humanity_log['learning_flag'] = learning_flag
# [最原始 hood.py L1070]                 learning_humanity_log['order_base_learning_before'] = order_base_learning_before
# [最原始 hood.py L1071]                 learning_humanity_log['recommend_learning_before'] = recommend_learning_before
# [最原始 hood.py L1072]
# [最原始 hood.py L1073]         hood_sign = True
# [最原始 hood.py L1074]         recommend_base = max(0,recommend_base)
# [最原始 hood.py L1075]         new_recommend_num_spec = self.spec(x,recommend_base,transfer_dic,order_unit_code,hood_flag)
# [最原始 hood.py L1076]         #异常值修正逻辑
# [最原始 hood.py L1077]         abnormal_fix_log = {}
# [最原始 hood.py L1078]         if recommend_abnormal_flag == '1' and recent_order_forbid_date_cnt == 1:
# [最原始 hood.py L1079]             abnormal_fix = 'true'
# [最原始 hood.py L1080]             #修正值，1.昨日偏差，2.近期平均偏差，3.平均偏差和订货量20%取小
# [最原始 hood.py L1081]             recommend_diff1 = float(recommend_diff_json[yesterday]) if yesterday in recommend_diff_json else 0
# [最原始 hood.py L1082]             recommend_diff_max,recommend_diff_min,recommend_diff = 0,0,0
# [最原始 hood.py L1083]             n = 0
# [最原始 hood.py L1084]             for i in range(-7,0):
# [最原始 hood.py L1085]                 recommend_diff_date = self.calDeltaDate(self.ds, i)
# [最原始 hood.py L1086]                 recommend_diff_sinple = recommend_diff_json[recommend_diff_date] if recommend_diff_date in recommend_diff_json else 0
# [最原始 hood.py L1087]                 recommend_diff+=recommend_diff_sinple
# [最原始 hood.py L1088]                 recommend_diff_max = recommend_diff_sinple if recommend_diff_sinple > recommend_diff_max else recommend_diff_max
# [最原始 hood.py L1089]                 recommend_diff_min = recommend_diff_sinple if recommend_diff_sinple < recommend_diff_min else recommend_diff_min
# [最原始 hood.py L1090]                 n+=1
# [最原始 hood.py L1091]             recommend_diff2 = (recommend_diff - recommend_diff_max - recommend_diff_min) / (n-2) if n > 2 else recommend_diff1
# [最原始 hood.py L1092]             recommend_diff3 = 0 - min(abs(recommend_diff2),recommend_base * 0.2) if recommend_diff2 < 0 else min(recommend_diff2,recommend_base * 0.2)
# [最原始 hood.py L1093]             #近期最大最小订货量
# [最原始 hood.py L1094]             real_order_max,real_order_min = 0,0
# [最原始 hood.py L1095]             for i in range(-30,0):
# [最原始 hood.py L1096]                 real_order_date = self.calDeltaDate(self.ds, i)
# [最原始 hood.py L1097]                 real_order_sinple = max_30_in[real_order_date] if real_order_date in max_30_in else 0
# [最原始 hood.py L1098]                 real_order_max = real_order_sinple if real_order_sinple > real_order_max else real_order_max
# [最原始 hood.py L1099]                 real_order_min = real_order_sinple if real_order_sinple < real_order_min else real_order_min
# [最原始 hood.py L1100]             #修正订货数
# [最原始 hood.py L1101]             new_order_base = (new_recommend_num_spec  * unit_molecule) / unit_denominator
# [最原始 hood.py L1102]             new_order_base1  = min(max(new_order_base + recommend_diff1,real_order_min),real_order_max)
# [最原始 hood.py L1103]             new_order_base2  = min(max(new_order_base + recommend_diff2,real_order_min),real_order_max)
# [最原始 hood.py L1104]             new_order_base3  = min(max(new_order_base + recommend_diff3,real_order_min),real_order_max)
# [最原始 hood.py L1105]             new_recommend_num_spec1 = self.spec(x, new_order_base1,transfer_dic,order_unit_code,hood_flag)
# [最原始 hood.py L1106]             new_recommend_num_spec2 = self.spec(x, new_order_base2,transfer_dic,order_unit_code,hood_flag)
# [最原始 hood.py L1107]             new_recommend_num_spec3 = self.spec(x, new_order_base3,transfer_dic,order_unit_code,hood_flag)
# [最原始 hood.py L1108]             #用第一种修正方式下单
# [最原始 hood.py L1109]             new_recommend_num_spec_old = new_recommend_num_spec
# [最原始 hood.py L1110]             new_recommend_num_spec = new_recommend_num_spec1
# [最原始 hood.py L1111]             #修正日志
# [最原始 hood.py L1112]             abnormal_fix_log['max_30_in'] = max_30_in
# [最原始 hood.py L1113]             abnormal_fix_log['recommend_abnormal_flag'] = recommend_abnormal_flag
# [最原始 hood.py L1114]             abnormal_fix_log['recommend_diff_json'] = recommend_diff_json
# [最原始 hood.py L1115]             abnormal_fix_log['abnormal_fix'] = abnormal_fix
# [最原始 hood.py L1116]             abnormal_fix_log['new_recommend_num_spec_old'] = new_recommend_num_spec_old
# [最原始 hood.py L1117]             abnormal_fix_log['new_recommend_num_spec2'] = new_recommend_num_spec2
# [最原始 hood.py L1118]             abnormal_fix_log['new_recommend_num_spec3'] = new_recommend_num_spec3
# [最原始 hood.py L1119]             abnormal_fix_log['recommend_diff1'] = recommend_diff1
# [最原始 hood.py L1120]             abnormal_fix_log['recommend_diff2'] = recommend_diff2
# [最原始 hood.py L1121]             abnormal_fix_log['recommend_diff3'] = recommend_diff3
# [最原始 hood.py L1122]             abnormal_fix_log['real_order_min'] = real_order_min
# [最原始 hood.py L1123]             abnormal_fix_log['real_order_max'] = real_order_max
# [最原始 hood.py L1124]         
# [最原始 hood.py L1125]         # 日志填充
# [最原始 hood.py L1126]         im_log['old_recommend_num'] = recommend_num
# [最原始 hood.py L1127]         im_log['recent_order_forbid_date_cnt'] = recent_order_forbid_date_cnt
# [最原始 hood.py L1128]         im_log['recommend_num_with_tran'] = recommend_base
# [最原始 hood.py L1129]         im_log['new_recommend_num_tmp'] = new_recommend_num
# [最原始 hood.py L1130]         im_log['new_recommend_num'] = new_recommend_num_spec
# [最原始 hood.py L1131]         if float(x["if_clutter"]) == 1:            
# [最原始 hood.py L1132]             im_log['new_recommend_num'] = recommend_num
# [最原始 hood.py L1133]         im_log['new_beginning_inventory'] = new_begin_inventory
# [最原始 hood.py L1134]         im_log['method_reson'] = method_reason
# [最原始 hood.py L1135]         im_log['hood_sign'] = hood_sign
# [最原始 hood.py L1136]         im_log['hood_flag'] = hood_flag
# [最原始 hood.py L1137]         im_log['avg_hight_dailysales'] = avg_hight_dailysales
# [最原始 hood.py L1138]         im_log['avg_low_dailysales'] = avg_low_dailysales
# [最原始 hood.py L1139]         im_log['max_qty'] = max_qty
# [最原始 hood.py L1140]         im_log['open_num_today'] = open_num_today
# [最原始 hood.py L1141]         im_log['date_type_list'] = date_type_list
# [最原始 hood.py L1142]         im_log['new_target_inventory'] = new_target_inventory
# [最原始 hood.py L1143]         im_log['today_out'] = today_out
# [最原始 hood.py L1144]         im_log['tommorrow_out'] = tommorrow_out
# [最原始 hood.py L1145]         im_log['order_base'] = order_base
# [最原始 hood.py L1146]         im_log['min_cot'] = min_cot 
# [最原始 hood.py L1147]         im_log['max_cot'] = max_cot 
# [最原始 hood.py L1148]         im_log['data_flag'] = data_flag
# [最原始 hood.py L1149]         im_log['sale_date_sale'] = sale_date_sale
# [最原始 hood.py L1150]         im_log['calc_date_sale'] = calc_date_sale
# [最原始 hood.py L1151]         im_log['tomorrow_sale'] = tomorrow_sale
# [最原始 hood.py L1152]         im_log['after_tomorrow_sale'] = after_tomorrow_sale
# [最原始 hood.py L1153]         im_log['yesterday_sale'] = yesterday_sale
# [最原始 hood.py L1154]         im_log['sales_volume'] = sales_volume
# [最原始 hood.py L1155]         im_log['calc_date_sale_log'] = calc_date_sale_log
# [最原始 hood.py L1156]         im_log['safe_min_cot'] = x['safe_min_cot']
# [最原始 hood.py L1157]         im_log['safe_max_cot'] = x['safe_max_cot']
# [最原始 hood.py L1158]         im_log['special_material_dosage_json'] = x['special_material_dosage_json']
# [最原始 hood.py L1159]         im_log['abnormal_fix_log'] = abnormal_fix_log 
# [最原始 hood.py L1160]         im_log['learning_humanity_log'] = learning_humanity_log
# [最原始 hood.py L1161]         im_log['hood_order_type'] = hood_order_type
# [最原始 hood.py L1162]         im_log['order_real_rate'] = x['order_real_rate']
# [最原始 hood.py L1163]         im_log['order_date_real_order'] = x['order_date_real_order']
# [最原始 hood.py L1164]         im_log['order_real_json'] = x['order_real_json']
# [最原始 hood.py L1165]         im_log['inventory_y'] = x['inventory_y']
# [最原始 hood.py L1166]         im_data["hood"] = im_log
# [最原始 hood.py L1167]
# [最原始 hood.py L1168]         x["calc_log"] = json.dumps(im_data)
# [最原始 hood.py L1169]         err_data["hood"] = err_log
# [最原始 hood.py L1170]         x["err_log"] = json.dumps(err_data)
# [最原始 hood.py L1171]
# [最原始 hood.py L1172]         return x[["calc_log", "err_log"]]

# ----------------------------------------------------------------------------
# 【新代码 strategyHoodShort：从下一行开始执行】
# 【新代码用途】旧版短保路由兼容入口。
# 【新代码处理内容】不恢复旧版短保实现，直接使用 strategyHoodShortNew。
# 【实现说明】这是类对象别名，不复制、不继承也不委托另一套实现。
strategyHoodShort = strategyHoodShortNew
# ----------------------------------------------------------------------------


# 【最原始 strategyHoodPrimers 前置行】保留原文件中该类前面的空行或业务说明。
# [最原始 hood.py L1173]
# [最原始 hood.py L1174]
# [最原始 hood.py L1175]
# [最原始 hood.py L1176] # 订货锅底兜底策略
# ============================================================================
# 【原类 strategyHoodPrimers】
# 【原类用途】最原始的锅底、口味和清油无渣兜底类。
# 【原类处理内容】通过六个专用方法和主流程执行锅底分类修正；新版将类名改为 ShortNew 的兼容别名。
# 【说明】以下内容来自最原始 hood.py，仅增加行号注释前缀，不参与执行。
# ============================================================================
# [最原始 hood.py L1177] class strategyHoodPrimers(strategyBase):
# 【原方法 strategyHoodPrimers.__init__ 用途】初始化策略对象。
# 【原方法 strategyHoodPrimers.__init__ 处理内容】调用父类初始化，并在需要时保存业务日期供后续日期计算。
# [最原始 hood.py L1178]     def __init__(self, ds):
# [最原始 hood.py L1179]         super(strategyHoodPrimers, self).__init__(ds)
# [最原始 hood.py L1180]         self.ds = ds
# [最原始 hood.py L1181]
# 【原方法 strategyHoodPrimers.method_1 用途】执行锅底通用补货。
# 【原方法 strategyHoodPrimers.method_1 处理内容】根据不可订货天数、参考销量和期初库存补足目标库存。
# [最原始 hood.py L1182]     def method_1(self, recent_order_forbid_date_cnt,sale_date_sale,forecast_inventory):
# [最原始 hood.py L1183]         '''
# [最原始 hood.py L1184]         通用情况：期初库存<1.6参考日均销===兜底至 2倍参考日均销
# [最原始 hood.py L1185]         存在不可开货日时，有1天，则阈值各增加1，变成2.6*参考日均销，3*参考日均销。每多一天不可开货日，增加1天阈值
# [最原始 hood.py L1186]         '''
# [最原始 hood.py L1187]         new_order_base = ((1+recent_order_forbid_date_cnt) * sale_date_sale) - forecast_inventory
# [最原始 hood.py L1188]         hood_flag = 'min'
# [最原始 hood.py L1189]         hood_sign = True
# [最原始 hood.py L1190]         method_reason = '通用兜底修正'
# [最原始 hood.py L1191]         return new_order_base,hood_flag,hood_sign,method_reason
# [最原始 hood.py L1192]
# 【原方法 strategyHoodPrimers.method_2 用途】执行锅底库存分档处理。
# 【原方法 strategyHoodPrimers.method_2 处理内容】根据周转天数和配置增加或减少订货规格。
# [最原始 hood.py L1193]     def method_2(self,sale_date_sale,forecast_inventory,primers_hood_json,transfer_dic):
# [最原始 hood.py L1194]         '''
# [最原始 hood.py L1195]         库存正常情况下（期初库存（高低峰替换预测计算消耗计算的期初）不包含开货量，期初天数（期初库存/参考销量）0.67-2.5天），高低峰销量替换为新的订货量，向上取整订货
# [最原始 hood.py L1196]         库存偏少的情况下，（期初0-0.67天，每0.33（配置）天加1规格，最多加3规格，同时也封顶1.5（这个看配置）*高低峰销量）高低峰销量+n规格替换为新的目标库存，取整订货
# [最原始 hood.py L1197]         库存比较高的情况下（2.5天(含）以上每0.5（看配置）天减1个规格订货量）高低峰销量-n规格替换为新的目标库存，取整订货
# [最原始 hood.py L1198]         '''
# [最原始 hood.py L1199]         strategy_branch = primers_hood_json["strategy_branch"] if "strategy_branch" in primers_hood_json else '默认'
# [最原始 hood.py L1200]         is_parameter = primers_hood_json["is_parameter"] if "is_parameter" in primers_hood_json else '否'
# [最原始 hood.py L1201]         inv_normal_min_zz = float(primers_hood_json["inv_normal_min_zz"]) if "inv_normal_min_zz" in primers_hood_json else 0.0
# [最原始 hood.py L1202]         inv_normal_max_zz = float(primers_hood_json["inv_normal_max_zz"]) if "inv_normal_max_zz" in primers_hood_json else 0.0
# [最原始 hood.py L1203]         inv_high_grade = float(primers_hood_json["inv_high_grade"]) if "inv_high_grade" in primers_hood_json else 0.0
# [最原始 hood.py L1204]         inv_high_num = float(primers_hood_json["inv_high_num"]) if "inv_high_num" in primers_hood_json else 0.0
# [最原始 hood.py L1205]         inv_low_grade = float(primers_hood_json["inv_low_grade"]) if "inv_low_grade" in primers_hood_json else 0.0
# [最原始 hood.py L1206]         inv_low_num = float(primers_hood_json["inv_low_num"]) if "inv_low_num" in primers_hood_json else 0.0
# [最原始 hood.py L1207]         unit_denominator = float(transfer_dic['unit_denominator']) if 'unit_denominator' in transfer_dic else 1.0
# [最原始 hood.py L1208]         unit_molecule = float(transfer_dic['unit_molecule']) if 'unit_molecule' in transfer_dic else 1.0
# [最原始 hood.py L1209]         turn_day = forecast_inventory / sale_date_sale
# [最原始 hood.py L1210]         if turn_day > inv_normal_max_zz:
# [最原始 hood.py L1211]             spec_nums = 0 - math.floor((turn_day - inv_normal_max_zz) / inv_high_grade)
# [最原始 hood.py L1212]         elif turn_day < inv_normal_min_zz:
# [最原始 hood.py L1213]             spec_nums = math.ceil((inv_normal_min_zz - turn_day) / inv_low_grade)
# [最原始 hood.py L1214]             spec_nums = spec_nums if spec_nums <= 3 else 3
# [最原始 hood.py L1215]         else :
# [最原始 hood.py L1216]             spec_nums = 0
# [最原始 hood.py L1217]         add_order_base = spec_nums * unit_molecule / unit_denominator
# [最原始 hood.py L1218]         hood_flag = 'min'
# [最原始 hood.py L1219]         hood_sign = True
# [最原始 hood.py L1220]         method_reason = '日配订货修正'
# [最原始 hood.py L1221]         return add_order_base,hood_flag,hood_sign,method_reason
# [最原始 hood.py L1222]
# 【原方法 strategyHoodPrimers.method_3 用途】处理锅底期初周转偏低。
# 【原方法 strategyHoodPrimers.method_3 处理内容】推荐量为零且库存不足时补一个规格。
# [最原始 hood.py L1223]     def method_3(self,forecast_inventory,order_base,sale_date_sale,recommend_num,transfer_dic):
# [最原始 hood.py L1224]         '''
# [最原始 hood.py L1225]         1.5<（期初+订货）/高低峰销量<1.8,且订货=0，补一规格
# [最原始 hood.py L1226]         '''
# [最原始 hood.py L1227]         unit_denominator = float(transfer_dic['unit_denominator']) if 'unit_denominator' in transfer_dic else 1.0
# [最原始 hood.py L1228]         unit_molecule = float(transfer_dic['unit_molecule']) if 'unit_molecule' in transfer_dic else 1.0
# [最原始 hood.py L1229]         new_order_base = 0
# [最原始 hood.py L1230]         hood_sign = False
# [最原始 hood.py L1231]         method_reason = '期初周转低未修正'
# [最原始 hood.py L1232]         if (forecast_inventory + order_base) < 1.8 * sale_date_sale and recommend_num == 0:
# [最原始 hood.py L1233]             new_order_base = unit_molecule / unit_denominator
# [最原始 hood.py L1234]             hood_sign = True
# [最原始 hood.py L1235]             method_reason = '期初周转低修正'
# [最原始 hood.py L1236]         return new_order_base,hood_sign,method_reason
# [最原始 hood.py L1237]
# 【原方法 strategyHoodPrimers.method_4 用途】处理锅底期初不足整规格。
# 【原方法 strategyHoodPrimers.method_4 处理内容】库存不足一个包装并满足周转条件时补一个规格。
# [最原始 hood.py L1238]     def method_4(self,forecast_inventory,sale_date_sale,unit_denominator,unit_molecule,recommend_num,transfer_dic):
# [最原始 hood.py L1239]         '''
# [最原始 hood.py L1240]         策略订货为0的情况下，用高低峰替换销量计算期初，期初库存不足一规格，且期初库存/高低峰销量<3时，订1规格
# [最原始 hood.py L1241]         '''
# [最原始 hood.py L1242]         unit_denominator = float(transfer_dic['unit_denominator']) if 'unit_denominator' in transfer_dic else 1.0
# [最原始 hood.py L1243]         unit_molecule = float(transfer_dic['unit_molecule']) if 'unit_molecule' in transfer_dic else 1.0
# [最原始 hood.py L1244]         new_order_base = 0
# [最原始 hood.py L1245]         hood_sign = False
# [最原始 hood.py L1246]         method_reason = '期初不足整规格未修正'
# [最原始 hood.py L1247]         if forecast_inventory < (1 / float(unit_denominator) * float(unit_molecule)) and forecast_inventory / sale_date_sale < 3 and recommend_num == 0:
# [最原始 hood.py L1248]             new_order_base = unit_molecule / unit_denominator
# [最原始 hood.py L1249]             hood_sign = True
# [最原始 hood.py L1250]             method_reason = '期初不足整规格修正'
# [最原始 hood.py L1251]         return new_order_base,hood_sign,method_reason
# [最原始 hood.py L1252]     
# 【原方法 strategyHoodPrimers.method_5 用途】处理口味物料无库存场景。
# 【原方法 strategyHoodPrimers.method_5 处理内容】实时库存与在途库存都没有时补一个完整规格。
# [最原始 hood.py L1253]     def method_5(self,real_inventory,trans_inventory_all,transfer_dic):
# [最原始 hood.py L1254]         '''
# [最原始 hood.py L1255]         实时库存+在途库存=0,则订货一规格。（加麻加辣是50包，已配置整规格订货），实时库存+在途库存>=0,不订货
# [最原始 hood.py L1256]         '''
# [最原始 hood.py L1257]         unit_denominator = float(transfer_dic['unit_denominator']) if 'unit_denominator' in transfer_dic else 1.0
# [最原始 hood.py L1258]         unit_molecule = float(transfer_dic['unit_molecule']) if 'unit_molecule' in transfer_dic else 1.0
# [最原始 hood.py L1259]         new_order_base = 0
# [最原始 hood.py L1260]         hood_sign = True
# [最原始 hood.py L1261]         hood_flag = 'min'
# [最原始 hood.py L1262]         method_reason = '口味物料修正'
# [最原始 hood.py L1263]         if real_inventory + trans_inventory_all <= 0:
# [最原始 hood.py L1264]             new_order_base = unit_molecule / unit_denominator
# [最原始 hood.py L1265]         return new_order_base,hood_flag,hood_sign,method_reason
# [最原始 hood.py L1266]
# 【原方法 strategyHoodPrimers.method_6 用途】处理清油无渣底料减量。
# 【原方法 strategyHoodPrimers.method_6 处理内容】按期初库存、参考销量和原推荐量执行专用减量或重新取整。
# [最原始 hood.py L1267]     def method_6(self,x,forecast_inventory,order_base,sale_date_sale,recommend_num,transfer_dic,order_unit_code):
# [最原始 hood.py L1268]         '''
# [最原始 hood.py L1269]         清油无渣底料：用高低峰替换销量计算期初，（期初+订货）/高低峰销量<2.5不干预。>2.5的情况:
# [最原始 hood.py L1270]         ①订1件，期初+订货>25KG,则1改为0    
# [最原始 hood.py L1271]         ②订2件，订货改为1件
# [最原始 hood.py L1272]         ③订3件及以上，高低峰销量替换为新的订货量，取整订货。
# [最原始 hood.py L1273]         '''
# [最原始 hood.py L1274]         hood_sign = False
# [最原始 hood.py L1275]         hood_flag = 'min'
# [最原始 hood.py L1276]         method_reason = '清油无渣未修正'
# [最原始 hood.py L1277]         new_recommend_num = recommend_num
# [最原始 hood.py L1278]         if (forecast_inventory + order_base) / sale_date_sale > 2.5:
# [最原始 hood.py L1279]             if recommend_num == 1 and (forecast_inventory + order_base) > 25:
# [最原始 hood.py L1280]                 new_recommend_num = 0
# [最原始 hood.py L1281]             elif recommend_num == 2 :
# [最原始 hood.py L1282]                 new_recommend_num = 1
# [最原始 hood.py L1283]             elif recommend_num >= 3 :
# [最原始 hood.py L1284]                 new_recommend_num = self.spec(x,sale_date_sale,transfer_dic,order_unit_code,hood_flag)
# [最原始 hood.py L1285]             else :
# [最原始 hood.py L1286]                 new_recommend_num = recommend_num
# [最原始 hood.py L1287]             hood_sign = True
# [最原始 hood.py L1288]             method_reason = '清油无渣修正'
# [最原始 hood.py L1289]         return new_recommend_num,hood_sign,method_reason
# [最原始 hood.py L1290]
# 【原方法 strategyHoodPrimers.calDeltaDate 用途】计算日期偏移。
# 【原方法 strategyHoodPrimers.calDeltaDate 处理内容】把 YYYYMMDD 转成日期对象，增加或减少天数后再格式化返回。
# [最原始 hood.py L1291]     def calDeltaDate(self, ds, delta):
# [最原始 hood.py L1292]         # 销售日=订货日+leading time+1(晚上到货)；如果leading time ==0,则默认为1
# [最原始 hood.py L1293]         strTime = datetime.datetime.strptime(str(ds), "%Y%m%d")
# [最原始 hood.py L1294]         saledate = strTime + datetime.timedelta(days=delta)
# [最原始 hood.py L1295]         new_ds = saledate.strftime("%Y%m%d")
# [最原始 hood.py L1296]         return new_ds
# [最原始 hood.py L1297]
# 【原方法 strategyHoodPrimers.fixData 用途】检查兜底所需基础数据。
# 【原方法 strategyHoodPrimers.fixData 处理内容】读取规格、BOM 和上游规格状态；原逻辑部分分类还允许散货绕过校验。
# [最原始 hood.py L1298]     def fixData(self, x):
# [最原始 hood.py L1299]         err_log = {}
# [最原始 hood.py L1300]         im_data = json.loads(x["calc_log"])
# [最原始 hood.py L1301]         spec_status = im_data["rslt_spec"]["status"]
# [最原始 hood.py L1302]
# [最原始 hood.py L1303]         if (len(x["spec"]) == 2 or len(x["bom"]) == 2 or spec_status == 1)and float(x["if_clutter"]) != 1:
# [最原始 hood.py L1304]             err_log["status"] = 1
# [最原始 hood.py L1305]             err_log["spec"] = x["spec"]
# [最原始 hood.py L1306]             err_log["bom"] = x["bom"]
# [最原始 hood.py L1307]             status = 1
# [最原始 hood.py L1308]         else:
# [最原始 hood.py L1309]             status = 0
# [最原始 hood.py L1310]         return status, err_log
# [最原始 hood.py L1311]
# 【原方法 strategyHoodPrimers.countDateSale 用途】计算指定日期参考销量。
# 【原方法 strategyHoodPrimers.countDateSale 处理内容】根据日期类型选择预测、高峰或低峰销量；部分原分类还叠加特殊用量或开包量。
# [最原始 hood.py L1312]     def countDateSale(self,x,date,yesterday):
# [最原始 hood.py L1313]         bizDate = datetime.datetime.strptime(str(date), "%Y%m%d")
# [最原始 hood.py L1314]         dtommorrow = bizDate + datetime.timedelta(days=1)
# [最原始 hood.py L1315]         tommorrow = dtommorrow.strftime("%Y%m%d")
# [最原始 hood.py L1316]         dtyesterday = datetime.datetime.strptime(str(yesterday), "%Y%m%d")
# [最原始 hood.py L1317]         dttoday = dtyesterday + datetime.timedelta(days=1)
# [最原始 hood.py L1318]         today = dttoday.strftime("%Y%m%d")
# [最原始 hood.py L1319]         date_type_list = json.loads(x['date_type_list']) # 日期类型
# [最原始 hood.py L1320]         yesterday_out = x['open_num_today']  # 昨天销量
# [最原始 hood.py L1321]         avg_hight_dailysales = x['avg_hight_dailysales']
# [最原始 hood.py L1322]         avg_low_dailysales = x['avg_low_dailysales']
# [最原始 hood.py L1323]         date_flag = json.loads(date_type_list[date]) if date in date_type_list else [1,1]
# [最原始 hood.py L1324]         yesterday_flag = json.loads(date_type_list[yesterday]) if yesterday in date_type_list else [1,1]
# [最原始 hood.py L1325]         tommorrow_flag = json.loads(date_type_list[tommorrow]) if tommorrow in date_type_list else [1,1]
# [最原始 hood.py L1326]         today_flag = json.loads(date_type_list[today]) if today in date_type_list else [1,1]
# [最原始 hood.py L1327]         max_sales = x['max_sales']
# [最原始 hood.py L1328]         low_hist_sales = x['low_hist_sales']
# [最原始 hood.py L1329]
# [最原始 hood.py L1330]         if str(date_flag[1]) == '1':
# [最原始 hood.py L1331]             try:
# [最原始 hood.py L1332]                 fore = json.loads(json.loads(x['fc_list'])[date])['forecast_qty']
# [最原始 hood.py L1333]             except:
# [最原始 hood.py L1334]                 fore = avg_hight_dailysales
# [最原始 hood.py L1335]             date_sale = fore
# [最原始 hood.py L1336]         elif str(date_flag[0]) == '1' and str(date_flag[1]) == '0':
# [最原始 hood.py L1337]             date_sale = avg_hight_dailysales if avg_hight_dailysales > max_sales else max_sales
# [最原始 hood.py L1338]         elif str(date_flag[0]) == '0':
# [最原始 hood.py L1339]             date_sale = avg_low_dailysales if avg_low_dailysales > low_hist_sales else low_hist_sales
# [最原始 hood.py L1340]
# [最原始 hood.py L1341]         #判定是否需要废弃
# [最原始 hood.py L1342]         if x["material_base_unit_code"] == x["base_unit_code"] and float(x["shelf_life"]) == 1:
# [最原始 hood.py L1343]             date_sale = math.ceil(date_sale / float(x["open_quantity"])) * float(x["open_quantity"])
# [最原始 hood.py L1344]         return date_sale
# [最原始 hood.py L1345]
# 【原方法 strategyHoodPrimers.deal_log 用途】汇总多日参考销量。
# 【原方法 strategyHoodPrimers.deal_log 处理内容】计算昨天、未来七天和备货周期销量，为原主流程及日志提供数据。
# [最原始 hood.py L1346]     def deal_log(self,x):
# [最原始 hood.py L1347]         im_data = json.loads(x["calc_log"])
# [最原始 hood.py L1348]         logistic = json.loads(x['logistic'])
# [最原始 hood.py L1349]         leading_time = im_data['fc_inv']['leading_time'] if 'leading_time' in im_data['fc_inv'] else 1
# [最原始 hood.py L1350]         recent_order_forbid_date_cnt = im_data["tgt_inv"]["recent_order_forbid_date_cnt"] if 'recent_order_forbid_date_cnt' in im_data['tgt_inv'] else 1
# [最原始 hood.py L1351]         yesterday = self.calDeltaDate(self.ds, -1)
# [最原始 hood.py L1352]         calc_date = self.calDeltaDate(self.ds, 0)
# [最原始 hood.py L1353]         tomorrow = self.calDeltaDate(self.ds, 1)
# [最原始 hood.py L1354]         after_tomorrow = self.calDeltaDate(self.ds, 2)
# [最原始 hood.py L1355]         calc_date_4 = self.calDeltaDate(self.ds, 3)
# [最原始 hood.py L1356]         calc_date_5 = self.calDeltaDate(self.ds, 4)
# [最原始 hood.py L1357]         calc_date_6 = self.calDeltaDate(self.ds, 5)
# [最原始 hood.py L1358]         calc_date_7 = self.calDeltaDate(self.ds, 6)
# [最原始 hood.py L1359]         
# [最原始 hood.py L1360]         #计算是否当天到当天用 1016 海南仓限定
# [最原始 hood.py L1361]         is_deal_busi_day = x["is_deal_busi_day"]
# [最原始 hood.py L1362]         day_nums = int(x["day_nums"])
# [最原始 hood.py L1363]         if is_deal_busi_day == '是':
# [最原始 hood.py L1364]             leading_time_new = leading_time + day_nums
# [最原始 hood.py L1365]         else:
# [最原始 hood.py L1366]             leading_time_new = leading_time + 1
# [最原始 hood.py L1367]         sale_date = self.calDeltaDate(self.ds, leading_time_new)
# [最原始 hood.py L1368]
# [最原始 hood.py L1369]         yesterday_sale = self.countDateSale(x,yesterday,yesterday)
# [最原始 hood.py L1370]         calc_date_sale = self.countDateSale(x,calc_date,yesterday)
# [最原始 hood.py L1371]         tomorrow_sale = self.countDateSale(x,tomorrow,yesterday)
# [最原始 hood.py L1372]         after_tomorrow_sale = self.countDateSale(x,after_tomorrow,yesterday)
# [最原始 hood.py L1373]         calc_date_4_sale = self.countDateSale(x,calc_date_4,yesterday)
# [最原始 hood.py L1374]         calc_date_5_sale = self.countDateSale(x,calc_date_5,yesterday)
# [最原始 hood.py L1375]         calc_date_6_sale = self.countDateSale(x,calc_date_6,yesterday)
# [最原始 hood.py L1376]         calc_date_7_sale = self.countDateSale(x,calc_date_7,yesterday)
# [最原始 hood.py L1377]         sale_date_sale = 0.001
# [最原始 hood.py L1378]         for i in range(0,recent_order_forbid_date_cnt):
# [最原始 hood.py L1379]             sale_date_tmp = self.calDeltaDate(sale_date, i)
# [最原始 hood.py L1380]             sale_date_sale_tmp = self.countDateSale(x,sale_date_tmp,yesterday)
# [最原始 hood.py L1381]             sale_date_sale += sale_date_sale_tmp
# [最原始 hood.py L1382]         return calc_date_sale,yesterday_sale,tomorrow_sale,after_tomorrow_sale,sale_date_sale,calc_date_4_sale,calc_date_5_sale,calc_date_6_sale,calc_date_7_sale
# [最原始 hood.py L1383]
# 【原方法 strategyHoodPrimers.spec 用途】完成单位换算和订货规格取整。
# 【原方法 strategyHoodPrimers.spec 处理内容】按换算分子分母转换数量，再结合分类阈值、物料标志或包装配置向上/向下取整。
# [最原始 hood.py L1384]     def spec(self, x, new_recommend_num,transfer_dic,order_unit_code,hood_flag):
# [最原始 hood.py L1385]         order_result = float(new_recommend_num)
# [最原始 hood.py L1386]         unit_denominator = float(transfer_dic['unit_denominator']) if 'unit_denominator' in transfer_dic else 1.0
# [最原始 hood.py L1387]         unit_molecule = float(transfer_dic['unit_molecule']) if 'unit_molecule' in transfer_dic else 1.0
# [最原始 hood.py L1388]         round_unit_code = x['round_unit_code']
# [最原始 hood.py L1389]         round_safe = float(x['round_safe'])
# [最原始 hood.py L1390]         round_threshold = float(x['round_threshold'])
# [最原始 hood.py L1391]
# [最原始 hood.py L1392]         order_result_with_spec = (order_result * unit_denominator) / unit_molecule
# [最原始 hood.py L1393]
# [最原始 hood.py L1394]         try:
# [最原始 hood.py L1395]             order_result_with_spec_floor = math.floor(order_result_with_spec)
# [最原始 hood.py L1396]         except Exception:
# [最原始 hood.py L1397]             order_result_with_spec_floor = 0
# [最原始 hood.py L1398]             print(x)
# [最原始 hood.py L1399]
# [最原始 hood.py L1400]
# [最原始 hood.py L1401]         order_result_with_spec_dec = round(order_result_with_spec - order_result_with_spec_floor, 2)  
# [最原始 hood.py L1402]         # if hood_flag == 'min':
# [最原始 hood.py L1403]         #     order_result_with_spec = math.ceil(order_result_with_spec)
# [最原始 hood.py L1404]         # else:
# [最原始 hood.py L1405]         #     if order_result_with_spec_dec < 0.5:
# [最原始 hood.py L1406]         #         order_result_with_spec = order_result_with_spec_floor
# [最原始 hood.py L1407]         #     else:
# [最原始 hood.py L1408]         #         order_result_with_spec = math.ceil(order_result_with_spec)
# [最原始 hood.py L1409]         if order_result_with_spec_dec < 0.5:
# [最原始 hood.py L1410]             order_result_with_spec = order_result_with_spec_floor
# [最原始 hood.py L1411]         else:
# [最原始 hood.py L1412]             order_result_with_spec = math.ceil(order_result_with_spec)
# [最原始 hood.py L1413]
# [最原始 hood.py L1414]
# [最原始 hood.py L1415]         #处理订货数按门店期望适配更高规格标准，10包=1件，当订货数达到阈值，定10包
# [最原始 hood.py L1416]         order_round = order_result_with_spec / round_safe
# [最原始 hood.py L1417]         order_round_floor = math.floor(order_round)
# [最原始 hood.py L1418]         order_round_dec = round(order_round - order_round_floor, 2)
# [最原始 hood.py L1419]         old_order_result_with_spec = 0
# [最原始 hood.py L1420]         if round_unit_code == order_unit_code and order_round_dec > round_threshold:
# [最原始 hood.py L1421]             old_order_result_with_spec = order_result_with_spec
# [最原始 hood.py L1422]             order_result_with_spec = math.ceil(order_round) * round_safe
# [最原始 hood.py L1423]
# [最原始 hood.py L1424]         return order_result_with_spec
# [最原始 hood.py L1425]
# 【原方法 strategyHoodPrimers.run 用途】执行最原始锅底主流程。
# 【原方法 strategyHoodPrimers.run 处理内容】按锅底分支调用 method_1～method_6，并结合历史与异常规则修正推荐量。
# [最原始 hood.py L1426]     def run(self, x):
# [最原始 hood.py L1427]         status, err_log = self.fixData(x)
# [最原始 hood.py L1428]         im_log = {}
# [最原始 hood.py L1429]         im_data = json.loads(x["calc_log"])
# [最原始 hood.py L1430]         err_data = json.loads(x["err_log"])
# [最原始 hood.py L1431]         fc_inv = im_data['fc_inv']
# [最原始 hood.py L1432]         json_ti = json.loads(x["trans_inventory"])
# [最原始 hood.py L1433]         real_inventory = max(im_data['real_inventory'], 0) if 'real_inventory' in im_data else 0
# [最原始 hood.py L1434]         transfer_dic = im_data["rslt_spec"]["transfer_dic"]
# [最原始 hood.py L1435]         order_unit_code = im_data["rslt_spec"]["order_unit_code"]
# [最原始 hood.py L1436]         unit_denominator = float(transfer_dic['unit_denominator']) if 'unit_denominator' in transfer_dic else 1.0
# [最原始 hood.py L1437]         unit_molecule = float(transfer_dic['unit_molecule']) if 'unit_molecule' in transfer_dic else 1.0
# [最原始 hood.py L1438]         recent_order_forbid_date_cnt = im_data["tgt_inv"]["recent_order_forbid_date_cnt"] if 'recent_order_forbid_date_cnt' in im_data['tgt_inv'] else 1
# [最原始 hood.py L1439]         logistic = json.loads(x['logistic'])
# [最原始 hood.py L1440]         leading_time = im_data['fc_inv']['leading_time'] if 'leading_time' in im_data['fc_inv'] else 1
# [最原始 hood.py L1441]         avg_hight_dailysales = x['avg_hight_dailysales']
# [最原始 hood.py L1442]         avg_low_dailysales = x['avg_low_dailysales']
# [最原始 hood.py L1443]         yesterday_out = x['open_num_today']  # 昨天销量
# [最原始 hood.py L1444]         date_type_list = json.loads(x['date_type_list'])
# [最原始 hood.py L1445]         material_code = x['material_code']
# [最原始 hood.py L1446]         recommendnum = x['recommendnum']
# [最原始 hood.py L1447]         hecha_group = x['hecha_group']
# [最原始 hood.py L1448]         yesterday = self.calDeltaDate(self.ds, -1)
# [最原始 hood.py L1449]         
# [最原始 hood.py L1450]         #计算是否当天到当天用 1016 海南仓限定
# [最原始 hood.py L1451]         is_deal_busi_day = x["is_deal_busi_day"]
# [最原始 hood.py L1452]         day_nums = int(x["day_nums"])
# [最原始 hood.py L1453]         if is_deal_busi_day == '是':
# [最原始 hood.py L1454]             leading_time_new = leading_time + day_nums
# [最原始 hood.py L1455]         else:
# [最原始 hood.py L1456]             leading_time_new = leading_time + 1
# [最原始 hood.py L1457]         sale_date = self.calDeltaDate(self.ds, leading_time_new)
# [最原始 hood.py L1458]         str_sale_date = self.calDeltaDate(self.ds, leading_time_new)
# [最原始 hood.py L1459]         primers_hood_json = json.loads(x['primers_hood_json'])
# [最原始 hood.py L1460]         learning_about_humanity = json.loads(x['learning_about_humanity'])
# [最原始 hood.py L1461]         strategy_branch = primers_hood_json["strategy_branch"] if "strategy_branch" in primers_hood_json else '默认'
# [最原始 hood.py L1462]         is_parameter = primers_hood_json["is_parameter"] if "is_parameter" in primers_hood_json else '否'
# [最原始 hood.py L1463]         inv_normal_min_zz = primers_hood_json["inv_normal_min_zz"] if "inv_normal_min_zz" in primers_hood_json else 0.0
# [最原始 hood.py L1464]         inv_normal_max_zz = primers_hood_json["inv_normal_max_zz"] if "inv_normal_max_zz" in primers_hood_json else 0.0
# [最原始 hood.py L1465]         inv_high_grade = primers_hood_json["inv_high_grade"] if "inv_high_grade" in primers_hood_json else 0.0
# [最原始 hood.py L1466]         inv_high_num = primers_hood_json["inv_high_num"] if "inv_high_num" in primers_hood_json else 0.0
# [最原始 hood.py L1467]         inv_low_grade = primers_hood_json["inv_low_grade"] if "inv_low_grade" in primers_hood_json else 0.0
# [最原始 hood.py L1468]         inv_low_num = primers_hood_json["inv_low_num"] if "inv_low_num" in primers_hood_json else 0.0
# [最原始 hood.py L1469]         calc_date_sale,yesterday_sale,tomorrow_sale,after_tomorrow_sale,sale_date_sale,calc_date_4_sale,calc_date_5_sale,calc_date_6_sale,calc_date_7_sale = self.deal_log(x)
# [最原始 hood.py L1470]         sale_date_sale_avg = sale_date_sale/recent_order_forbid_date_cnt
# [最原始 hood.py L1471]         recommend_num = im_data["rslt_spec"]["order_result_with_spec"]
# [最原始 hood.py L1472]         max_30_in = json.loads(x['max_30_in'])
# [最原始 hood.py L1473]         recommend_abnormal_flag = x['recommend_abnormal_flag']
# [最原始 hood.py L1474]         recommend_diff_json = json.loads(x['recommend_diff'])
# [最原始 hood.py L1475]         calc_date_sale_log = {}
# [最原始 hood.py L1476]         calc_date_sale_log["calc_date_1_sale"] = calc_date_sale
# [最原始 hood.py L1477]         calc_date_sale_log["calc_date_2_sale"] = tomorrow_sale
# [最原始 hood.py L1478]         calc_date_sale_log["calc_date_3_sale"] = after_tomorrow_sale
# [最原始 hood.py L1479]         calc_date_sale_log["calc_date_4_sale"] = calc_date_4_sale
# [最原始 hood.py L1480]         calc_date_sale_log["calc_date_5_sale"] = calc_date_5_sale
# [最原始 hood.py L1481]         calc_date_sale_log["calc_date_6_sale"] = calc_date_6_sale
# [最原始 hood.py L1482]         calc_date_sale_log["calc_date_7_sale"] = calc_date_7_sale
# [最原始 hood.py L1483]         order_base = recommend_num / float(unit_denominator) * float(unit_molecule)
# [最原始 hood.py L1484]         new_recommend_num = recommend_num
# [最原始 hood.py L1485]         new_order_base = order_base
# [最原始 hood.py L1486]         hood_sign = False
# [最原始 hood.py L1487]         hood_flag = 'normal'
# [最原始 hood.py L1488]         method_reason = "没有进行兜底修正"
# [最原始 hood.py L1489]         
# [最原始 hood.py L1490]         #计算是否当天到当天用 1016 海南仓限定
# [最原始 hood.py L1491]         is_deal_busi_day = x["is_deal_busi_day"]
# [最原始 hood.py L1492]         day_nums = int(x["day_nums"])
# [最原始 hood.py L1493]         if is_deal_busi_day == '是':
# [最原始 hood.py L1494]             leading_time_new = leading_time + day_nums
# [最原始 hood.py L1495]         else:
# [最原始 hood.py L1496]             leading_time_new = leading_time + 1
# [最原始 hood.py L1497]         sale_date = self.calDeltaDate(self.ds, leading_time_new)
# [最原始 hood.py L1498]         sale_date_1 = self.calDeltaDate(self.ds, leading_time_new + 1)
# [最原始 hood.py L1499]         sale_date_flag = json.loads(date_type_list[sale_date]) if sale_date in date_type_list else [1,1]
# [最原始 hood.py L1500]         sale_date_1_flag = json.loads(date_type_list[sale_date_1]) if sale_date_1 in date_type_list else [1,1]
# [最原始 hood.py L1501]         if len(x["spec"]) == 2 or len(x["bom"]) == 2 or status == 1 or len(date_type_list) == 0 or material_code in ('4034560','4026545') or avg_hight_dailysales <= 0.1 or avg_low_dailysales <= 0.1:
# [最原始 hood.py L1502]             im_log['old_recommend_num'] = recommend_num
# [最原始 hood.py L1503]             im_log['old_order_base'] = order_base
# [最原始 hood.py L1504]             im_log['new_recommend_num'] = new_recommend_num
# [最原始 hood.py L1505]             if float(x["if_clutter"]) == 1:            
# [最原始 hood.py L1506]                 im_log['new_recommend_num'] = recommend_num
# [最原始 hood.py L1507]             im_log['new_order_base'] = new_order_base
# [最原始 hood.py L1508]             im_log['method_reson'] = method_reason
# [最原始 hood.py L1509]             im_log['hood_sign'] = hood_sign
# [最原始 hood.py L1510]             im_log['recent_order_forbid_date_cnt'] = recent_order_forbid_date_cnt
# [最原始 hood.py L1511]             im_log['avg_hight_dailysales'] = avg_hight_dailysales
# [最原始 hood.py L1512]             im_log['avg_low_dailysales'] = avg_low_dailysales
# [最原始 hood.py L1513]             im_log['max_qty'] = x['max_qty']
# [最原始 hood.py L1514]             im_log['yesterday_out'] = yesterday_out
# [最原始 hood.py L1515]             im_log['date_type_list'] = date_type_list
# [最原始 hood.py L1516]             im_log['beginning_inventory'] = 0
# [最原始 hood.py L1517]             im_log['real_inventory'] = real_inventory
# [最原始 hood.py L1518]             im_log['sale_date_sale'] = sale_date_sale
# [最原始 hood.py L1519]             im_log['sale_date_sale_avg'] = sale_date_sale_avg
# [最原始 hood.py L1520]             im_log['calc_date_sale'] = calc_date_sale
# [最原始 hood.py L1521]             im_log['tomorrow_sale'] = tomorrow_sale
# [最原始 hood.py L1522]             im_log['after_tomorrow_sale'] = after_tomorrow_sale
# [最原始 hood.py L1523]             im_log['yesterday_sale'] = yesterday_sale
# [最原始 hood.py L1524]             im_log['calc_date_sale_log'] = calc_date_sale_log
# [最原始 hood.py L1525]             im_data["hood"] = im_log
# [最原始 hood.py L1526]             x["calc_log"] = json.dumps(im_data)
# [最原始 hood.py L1527]             err_data["hood"] = err_log
# [最原始 hood.py L1528]             x["err_log"] = json.dumps(err_data)
# [最原始 hood.py L1529]             return x[["calc_log", "err_log"]]
# [最原始 hood.py L1530]
# [最原始 hood.py L1531]         #计算期初库存
# [最原始 hood.py L1532]         forecast_inventory = real_inventory
# [最原始 hood.py L1533]         trans_inventory_all = 0
# [最原始 hood.py L1534]         for i in range(-7, leading_time_new):
# [最原始 hood.py L1535]             str_biz_date = self.calDeltaDate(self.ds, i)
# [最原始 hood.py L1536]             biz_date_sale = self.countDateSale(x,str_biz_date,yesterday) if i >= 0 else 0
# [最原始 hood.py L1537]             trans_inventory = float(json_ti[str_biz_date][
# [最原始 hood.py L1538]                 "unsigne_inventory_signfor"]) if str_biz_date in json_ti and "unsigne_inventory_signfor" in json_ti[
# [最原始 hood.py L1539]                 str_biz_date] else 0
# [最原始 hood.py L1540]             trans_inventory_all += trans_inventory
# [最原始 hood.py L1541]             forecast_inventory -= biz_date_sale
# [最原始 hood.py L1542]             forecast_inventory = max(forecast_inventory,0) + trans_inventory 
# [最原始 hood.py L1543]         #判断兜底分支 
# [最原始 hood.py L1544]          #默认兜底分支
# [最原始 hood.py L1545]         if (forecast_inventory + order_base) <= (0.6+recent_order_forbid_date_cnt) * sale_date_sale_avg:
# [最原始 hood.py L1546]             new_order_base,hood_flag,hood_sign,method_reason = self.method_1(recent_order_forbid_date_cnt,sale_date_sale_avg,forecast_inventory)
# [最原始 hood.py L1547]             new_recommend_num = self.spec(x,new_order_base,transfer_dic,order_unit_code,hood_flag)
# [最原始 hood.py L1548]         elif order_base > (0.5+recent_order_forbid_date_cnt) * sale_date_sale_avg and (order_base - unit_molecule / unit_denominator) > (0.2+recent_order_forbid_date_cnt) * sale_date_sale_avg:
# [最原始 hood.py L1549]             new_order_base = (0.5+recent_order_forbid_date_cnt) * sale_date_sale_avg
# [最原始 hood.py L1550]             new_recommend_num = self.spec(x,new_order_base,transfer_dic,order_unit_code,hood_flag)
# [最原始 hood.py L1551]             method_reason = '通用兜底修正'
# [最原始 hood.py L1552]             hood_sign = True
# [最原始 hood.py L1553]         #判断销售日是工作日还是非工作日
# [最原始 hood.py L1554]         data_flag = '非工作日' if str(sale_date_flag[0]) == '1' or str(sale_date_flag[1]) == '1' or str(sale_date_1_flag[0]) == '1' or str(sale_date_1_flag[1]) == '1' else '工作日'
# [最原始 hood.py L1555]         #学习订货水平高的门店的周转水平,优秀门店维持的周转比最小目标大，比最大目标小
# [最原始 hood.py L1556]         learning_humanity_log = {}
# [最原始 hood.py L1557]         if data_flag in learning_about_humanity :
# [最原始 hood.py L1558]             learning_flag = 'false'
# [最原始 hood.py L1559]             learning_cot = float(learning_about_humanity[data_flag])
# [最原始 hood.py L1560]             learning_humanity_log['learning_flag'] = learning_flag
# [最原始 hood.py L1561]             learning_humanity_log['learning_cot'] = learning_cot
# [最原始 hood.py L1562]             learning_humanity_log['learning_about_humanity_json'] = learning_about_humanity
# [最原始 hood.py L1563]             if learning_cot > 1.6 and (forecast_inventory + order_base) > learning_cot * sale_date_sale:
# [最原始 hood.py L1564]                 order_base_learning_before = float(order_base)
# [最原始 hood.py L1565]                 order_base_learning_before = builtins.max(0,order_base_learning_before)
# [最原始 hood.py L1566]                 new_order_base = (learning_cot * sale_date_sale) - forecast_inventory
# [最原始 hood.py L1567]                 new_recommend_num = self.spec(x,max(new_order_base,0),transfer_dic,order_unit_code,hood_flag)
# [最原始 hood.py L1568]                 learning_flag = 'true'
# [最原始 hood.py L1569]                 method_reason = '学习门店周转水平'
# [最原始 hood.py L1570]                 recommend_learning_before = self.spec(x, order_base_learning_before,transfer_dic,order_unit_code,hood_flag)
# [最原始 hood.py L1571]                 hood_sign = True
# [最原始 hood.py L1572]                 learning_humanity_log['learning_flag'] = learning_flag
# [最原始 hood.py L1573]                 learning_humanity_log['order_base_learning_before'] = order_base_learning_before
# [最原始 hood.py L1574]                 learning_humanity_log['recommend_learning_before'] = recommend_learning_before
# [最原始 hood.py L1575]          
# [最原始 hood.py L1576]          #各个分支
# [最原始 hood.py L1577]         if recent_order_forbid_date_cnt > 1 and strategy_branch not in ('期初不足整规格','口味'):
# [最原始 hood.py L1578]         #备货天数大于1天的时候只对 期初不足整规格 的场景生效
# [最原始 hood.py L1579]             pass
# [最原始 hood.py L1580]         elif strategy_branch == '日配订货' and is_parameter == '是':
# [最原始 hood.py L1581]             add_order_base,hood_flag,hood_sign,method_reason = self.method_2(sale_date_sale_avg,forecast_inventory,primers_hood_json,transfer_dic)
# [最原始 hood.py L1582]             new_recommend_num = self.spec(x,max(sale_date_sale_avg+add_order_base,0),transfer_dic,order_unit_code,hood_flag)
# [最原始 hood.py L1583]             new_recommend_num_max = self.spec(x,1.5*sale_date_sale_avg,transfer_dic,order_unit_code,hood_flag)
# [最原始 hood.py L1584]             new_recommend_num = min(new_recommend_num,new_recommend_num_max)
# [最原始 hood.py L1585]             new_order_base = -1
# [最原始 hood.py L1586]             learning_humanity_log['learning_flag'] = 'false'
# [最原始 hood.py L1587]         elif strategy_branch == '日配高峰' and is_parameter == '是':
# [最原始 hood.py L1588]             add_order_base,hood_flag,hood_sign,method_reason = self.method_2(max(avg_hight_dailysales,yesterday_out),forecast_inventory,primers_hood_json,transfer_dic)
# [最原始 hood.py L1589]             new_recommend_num = self.spec(x,max(max(avg_hight_dailysales,yesterday_out)+add_order_base,0),transfer_dic,order_unit_code,hood_flag)
# [最原始 hood.py L1590]             new_recommend_num_max = self.spec(x,1.5*max(avg_hight_dailysales,yesterday_out),transfer_dic,order_unit_code,hood_flag)
# [最原始 hood.py L1591]             new_recommend_num = min(new_recommend_num,new_recommend_num_max)
# [最原始 hood.py L1592]             new_order_base = -1
# [最原始 hood.py L1593]             learning_humanity_log['learning_flag'] = 'false'
# [最原始 hood.py L1594]         elif strategy_branch == '期初周转低':
# [最原始 hood.py L1595]             new_order_base,hood_sign,method_reason = self.method_3(forecast_inventory,order_base,sale_date_sale_avg,recommend_num,transfer_dic)
# [最原始 hood.py L1596]             new_recommend_num = self.spec(x,new_order_base,transfer_dic,order_unit_code,hood_flag)
# [最原始 hood.py L1597]             learning_humanity_log['learning_flag'] = 'false'
# [最原始 hood.py L1598]         elif strategy_branch == '期初不足整规格':
# [最原始 hood.py L1599]             new_order_base,hood_sign,method_reason = self.method_4(forecast_inventory,sale_date_sale_avg,unit_denominator,unit_molecule,recommend_num,transfer_dic)
# [最原始 hood.py L1600]             new_recommend_num = self.spec(x,new_order_base,transfer_dic,order_unit_code,hood_flag)
# [最原始 hood.py L1601]             learning_humanity_log['learning_flag'] = 'false'
# [最原始 hood.py L1602]         elif strategy_branch == '口味':
# [最原始 hood.py L1603]             new_order_base,hood_flag,hood_sign,method_reason = self.method_5(real_inventory,trans_inventory_all,transfer_dic)
# [最原始 hood.py L1604]             new_recommend_num = self.spec(x,new_order_base,transfer_dic,order_unit_code,hood_flag)
# [最原始 hood.py L1605]             learning_humanity_log['learning_flag'] = 'false'
# [最原始 hood.py L1606]         elif strategy_branch == '清油无渣':
# [最原始 hood.py L1607]             new_recommend_num,hood_sign,method_reason = self.method_6(x,forecast_inventory,order_base,sale_date_sale_avg,recommend_num,transfer_dic,order_unit_code)
# [最原始 hood.py L1608]             new_order_base = -1
# [最原始 hood.py L1609]             learning_humanity_log['learning_flag'] = 'false'
# [最原始 hood.py L1610]         else :
# [最原始 hood.py L1611]             pass
# [最原始 hood.py L1612]         #异常值修正逻辑
# [最原始 hood.py L1613]         abnormal_fix_log = {}
# [最原始 hood.py L1614]         if recommend_abnormal_flag == '1' and recent_order_forbid_date_cnt == 1:
# [最原始 hood.py L1615]             abnormal_fix = 'true'
# [最原始 hood.py L1616]             #修正值，1.昨日偏差，2.近期平均偏差，3.平均偏差和订货量20%取小
# [最原始 hood.py L1617]             recommend_diff1 = float(recommend_diff_json[yesterday]) if yesterday in recommend_diff_json else 0
# [最原始 hood.py L1618]             recommend_diff_max,recommend_diff_min,recommend_diff = 0,0,0
# [最原始 hood.py L1619]             n = 0
# [最原始 hood.py L1620]             for i in range(-7,0):
# [最原始 hood.py L1621]                 recommend_diff_date = self.calDeltaDate(self.ds, i)
# [最原始 hood.py L1622]                 recommend_diff_sinple = recommend_diff_json[recommend_diff_date] if recommend_diff_date in recommend_diff_json else 0
# [最原始 hood.py L1623]                 recommend_diff+=recommend_diff_sinple
# [最原始 hood.py L1624]                 recommend_diff_max = recommend_diff_sinple if recommend_diff_sinple > recommend_diff_max else recommend_diff_max
# [最原始 hood.py L1625]                 recommend_diff_min = recommend_diff_sinple if recommend_diff_sinple < recommend_diff_min else recommend_diff_min
# [最原始 hood.py L1626]                 n+=1
# [最原始 hood.py L1627]             recommend_diff2 = (recommend_diff - recommend_diff_max - recommend_diff_min) / (n-2) if n > 2 else recommend_diff1
# [最原始 hood.py L1628]             recommend_diff3 = 0 - min(abs(recommend_diff2),order_base * 0.2) if recommend_diff2 < 0 else min(recommend_diff2,order_base * 0.2)
# [最原始 hood.py L1629]             #近期最大最小订货量
# [最原始 hood.py L1630]             real_order_max,real_order_min = 0,0
# [最原始 hood.py L1631]             for i in range(-30,0):
# [最原始 hood.py L1632]                 real_order_date = self.calDeltaDate(self.ds, i)
# [最原始 hood.py L1633]                 real_order_sinple = max_30_in[real_order_date] if real_order_date in max_30_in else 0
# [最原始 hood.py L1634]                 real_order_max = real_order_sinple if real_order_sinple > real_order_max else real_order_max
# [最原始 hood.py L1635]                 real_order_min = real_order_sinple if real_order_sinple < real_order_min else real_order_min
# [最原始 hood.py L1636]             #修正订货数
# [最原始 hood.py L1637]             new_order_base = (new_recommend_num  * unit_molecule) / unit_denominator
# [最原始 hood.py L1638]             new_order_base1  = min(max(new_order_base + recommend_diff1,real_order_min),real_order_max)
# [最原始 hood.py L1639]             new_order_base2  = min(max(new_order_base + recommend_diff2,real_order_min),real_order_max)
# [最原始 hood.py L1640]             new_order_base3  = min(max(new_order_base + recommend_diff3,real_order_min),real_order_max)
# [最原始 hood.py L1641]             new_recommend_num_spec1 = self.spec(x, new_order_base1,transfer_dic,order_unit_code,hood_flag)
# [最原始 hood.py L1642]             new_recommend_num_spec2 = self.spec(x, new_order_base2,transfer_dic,order_unit_code,hood_flag)
# [最原始 hood.py L1643]             new_recommend_num_spec3 = self.spec(x, new_order_base3,transfer_dic,order_unit_code,hood_flag)
# [最原始 hood.py L1644]             #用第一种修正方式下单
# [最原始 hood.py L1645]             new_recommend_num_spec_old = new_recommend_num
# [最原始 hood.py L1646]             new_recommend_num = new_recommend_num_spec1
# [最原始 hood.py L1647]             #修正日志
# [最原始 hood.py L1648]             abnormal_fix_log['max_30_in'] = max_30_in
# [最原始 hood.py L1649]             abnormal_fix_log['recommend_abnormal_flag'] = recommend_abnormal_flag
# [最原始 hood.py L1650]             abnormal_fix_log['recommend_diff_json'] = recommend_diff_json
# [最原始 hood.py L1651]             abnormal_fix_log['abnormal_fix'] = abnormal_fix
# [最原始 hood.py L1652]             abnormal_fix_log['new_recommend_num_spec_old'] = new_recommend_num_spec_old
# [最原始 hood.py L1653]             abnormal_fix_log['new_recommend_num_spec2'] = new_recommend_num_spec2
# [最原始 hood.py L1654]             abnormal_fix_log['new_recommend_num_spec3'] = new_recommend_num_spec3
# [最原始 hood.py L1655]             abnormal_fix_log['recommend_diff1'] = recommend_diff1
# [最原始 hood.py L1656]             abnormal_fix_log['recommend_diff2'] = recommend_diff2
# [最原始 hood.py L1657]             abnormal_fix_log['recommend_diff3'] = recommend_diff3
# [最原始 hood.py L1658]             abnormal_fix_log['real_order_min'] = real_order_min
# [最原始 hood.py L1659]             abnormal_fix_log['real_order_max'] = real_order_max
# [最原始 hood.py L1660]         if hecha_group == 'A':
# [最原始 hood.py L1661]             hood_order_type = '库存不可信，门店减量'
# [最原始 hood.py L1662]             hood_flag = 'normal'
# [最原始 hood.py L1663]             recommend_num_spec4 = self.spec(x, recommendnum, transfer_dic, order_unit_code, hood_flag)
# [最原始 hood.py L1664]             new_recommend_num = recommend_num_spec4
# [最原始 hood.py L1665]             hood_sign = 'True'
# [最原始 hood.py L1666]         elif hecha_group == 'B':
# [最原始 hood.py L1667]             hood_order_type = '库存不可信，门店加量'
# [最原始 hood.py L1668]             hood_flag = 'normal'
# [最原始 hood.py L1669]             recommend_num_spec5 = self.spec(x, recommendnum, transfer_dic, order_unit_code, hood_flag)
# [最原始 hood.py L1670]             new_recommend_num = recommend_num_spec5
# [最原始 hood.py L1671]             hood_sign = 'True'
# [最原始 hood.py L1672]         else:
# [最原始 hood.py L1673]             pass 
# [最原始 hood.py L1674]         # 日志填充
# [最原始 hood.py L1675]         im_log['old_recommend_num'] = recommend_num
# [最原始 hood.py L1676]         im_log['old_order_base'] = order_base
# [最原始 hood.py L1677]         im_log['new_recommend_num'] = new_recommend_num
# [最原始 hood.py L1678]         if float(x["if_clutter"]) == 1:            
# [最原始 hood.py L1679]             im_log['new_recommend_num'] = recommend_num
# [最原始 hood.py L1680]         im_log['new_order_base'] = new_order_base
# [最原始 hood.py L1681]         im_log['method_reson'] = method_reason
# [最原始 hood.py L1682]         im_log['hood_sign'] = hood_sign
# [最原始 hood.py L1683]         im_log['hood_flag'] = hood_flag
# [最原始 hood.py L1684]         im_log['primers_hood_json'] = primers_hood_json
# [最原始 hood.py L1685]         im_log['recent_order_forbid_date_cnt'] = recent_order_forbid_date_cnt
# [最原始 hood.py L1686]         im_log['avg_hight_dailysales'] = avg_hight_dailysales
# [最原始 hood.py L1687]         im_log['avg_low_dailysales'] = avg_low_dailysales
# [最原始 hood.py L1688]         im_log['max_qty'] = x['max_qty']
# [最原始 hood.py L1689]         im_log['yesterday_out'] = yesterday_out
# [最原始 hood.py L1690]         im_log['date_type_list'] = date_type_list
# [最原始 hood.py L1691]         im_log['beginning_inventory'] = forecast_inventory
# [最原始 hood.py L1692]         im_log['real_inventory'] = real_inventory
# [最原始 hood.py L1693]         im_log['sale_date_sale'] = sale_date_sale
# [最原始 hood.py L1694]         im_log['sale_date_sale_avg'] = sale_date_sale_avg
# [最原始 hood.py L1695]         im_log['calc_date_sale'] = calc_date_sale
# [最原始 hood.py L1696]         im_log['tomorrow_sale'] = tomorrow_sale
# [最原始 hood.py L1697]         im_log['after_tomorrow_sale'] = after_tomorrow_sale
# [最原始 hood.py L1698]         im_log['yesterday_sale'] = yesterday_sale
# [最原始 hood.py L1699]         im_log['base_unit_code'] = x["base_unit_code"]
# [最原始 hood.py L1700]         im_log['data_flag'] = data_flag
# [最原始 hood.py L1701]         im_log['abnormal_fix_log'] = abnormal_fix_log
# [最原始 hood.py L1702]         im_log['learning_humanity_log'] = learning_humanity_log
# [最原始 hood.py L1703]         im_log['calc_date_sale_log'] = calc_date_sale_log
# [最原始 hood.py L1704]         im_data["hood"] = im_log
# [最原始 hood.py L1705]         x["calc_log"] = json.dumps(im_data)
# [最原始 hood.py L1706]         err_data["hood"] = err_log
# [最原始 hood.py L1707]         x["err_log"] = json.dumps(err_data)
# [最原始 hood.py L1708]
# [最原始 hood.py L1709]         return x[["calc_log", "err_log"]]

# ----------------------------------------------------------------------------
# 【新代码 strategyHoodPrimers：从下一行开始执行】
# 【新代码用途】锅底路由兼容入口。
# 【新代码处理内容】动态配置仍可使用 hood_primers，但实例化和 run 都来自 strategyHoodShortNew。
# 【实现说明】这是类对象别名，不复制、不继承也不委托另一套实现。
strategyHoodPrimers = strategyHoodShortNew
# ----------------------------------------------------------------------------


# 【最原始 strategyHoodForzen 前置行】保留原文件中该类前面的空行或业务说明。
# [最原始 hood.py L1710]
# ============================================================================
# 【原类 strategyHoodForzen】
# 【原类用途】最原始的冻品兜底类，类名沿用项目中的 Forzen 拼写。
# 【原类处理内容】处理解冻、冻品库存系数和专用取整；新版将类名改为 ShortNew 的兼容别名。
# 【说明】以下内容来自最原始 hood.py，仅增加行号注释前缀，不参与执行。
# ============================================================================
# [最原始 hood.py L1711] class strategyHoodForzen(strategyBase):
# 【原方法 strategyHoodForzen.__init__ 用途】初始化策略对象。
# 【原方法 strategyHoodForzen.__init__ 处理内容】调用父类初始化，并在需要时保存业务日期供后续日期计算。
# [最原始 hood.py L1712]     def __init__(self, ds):
# [最原始 hood.py L1713]         super(strategyHoodForzen, self).__init__(ds)
# [最原始 hood.py L1714]         self.ds = ds
# [最原始 hood.py L1715]
# 【原方法 strategyHoodForzen.calDeltaDate 用途】计算日期偏移。
# 【原方法 strategyHoodForzen.calDeltaDate 处理内容】把 YYYYMMDD 转成日期对象，增加或减少天数后再格式化返回。
# [最原始 hood.py L1716]     def calDeltaDate(self, ds, delta):
# [最原始 hood.py L1717]         # 销售日=订货日+leading time+1(晚上到货)；如果leading time ==0,则默认为1
# [最原始 hood.py L1718]         strTime = datetime.datetime.strptime(str(ds), "%Y%m%d")
# [最原始 hood.py L1719]         saledate = strTime + datetime.timedelta(days=delta)
# [最原始 hood.py L1720]         new_ds = saledate.strftime("%Y%m%d")
# [最原始 hood.py L1721]         return new_ds
# [最原始 hood.py L1722]
# 【原方法 strategyHoodForzen.fixData 用途】检查兜底所需基础数据。
# 【原方法 strategyHoodForzen.fixData 处理内容】读取规格、BOM 和上游规格状态；原逻辑部分分类还允许散货绕过校验。
# [最原始 hood.py L1723]     def fixData(self, x):
# [最原始 hood.py L1724]         err_log = {}
# [最原始 hood.py L1725]         im_data = json.loads(x["calc_log"])
# [最原始 hood.py L1726]         spec_status = im_data["rslt_spec"]["status"]
# [最原始 hood.py L1727]
# [最原始 hood.py L1728]         if (len(x["spec"]) == 2 or len(x["bom"]) == 2 or spec_status == 1)and float(x["if_clutter"]) != 1:
# [最原始 hood.py L1729]             err_log["status"] = 1
# [最原始 hood.py L1730]             err_log["spec"] = x["spec"]
# [最原始 hood.py L1731]             err_log["bom"] = x["bom"]
# [最原始 hood.py L1732]             status = 1
# [最原始 hood.py L1733]         else:
# [最原始 hood.py L1734]             status = 0
# [最原始 hood.py L1735]         return status, err_log
# [最原始 hood.py L1736]
# 【原方法 strategyHoodForzen.spec 用途】完成单位换算和订货规格取整。
# 【原方法 strategyHoodForzen.spec 处理内容】按换算分子分母转换数量，再结合分类阈值、物料标志或包装配置向上/向下取整。
# [最原始 hood.py L1737]     def spec(self, x, new_recommend_num,transfer_dic,order_unit_code,hood_flag):
# [最原始 hood.py L1738]         order_result = float(new_recommend_num)
# [最原始 hood.py L1739]         unit_denominator = float(transfer_dic['unit_denominator']) if 'unit_denominator' in transfer_dic else 1.0
# [最原始 hood.py L1740]         unit_molecule = float(transfer_dic['unit_molecule']) if 'unit_molecule' in transfer_dic else 1.0
# [最原始 hood.py L1741]         round_unit_code = x['round_unit_code']
# [最原始 hood.py L1742]         round_safe = float(x['round_safe'])
# [最原始 hood.py L1743]         round_threshold = float(x['round_threshold'])
# [最原始 hood.py L1744]
# [最原始 hood.py L1745]         order_result_with_spec = (order_result * unit_denominator) / unit_molecule
# [最原始 hood.py L1746]
# [最原始 hood.py L1747]
# [最原始 hood.py L1748]         #### 空值处理
# [最原始 hood.py L1749]         #### 增加逻辑 二舍三入
# [最原始 hood.py L1750]         try:
# [最原始 hood.py L1751]             order_result_with_spec_floor = math.floor(order_result_with_spec)
# [最原始 hood.py L1752]         except Exception:
# [最原始 hood.py L1753]             order_result_with_spec_floor = 0
# [最原始 hood.py L1754]             print(x)
# [最原始 hood.py L1755]
# [最原始 hood.py L1756]
# [最原始 hood.py L1757]         order_result_with_spec_dec = round(order_result_with_spec - order_result_with_spec_floor, 2)
# [最原始 hood.py L1758]         
# [最原始 hood.py L1759]         #冻品默认低于1件向上取，大于1件时二舍三入。特殊标识的向上取
# [最原始 hood.py L1760]         if hood_flag == 'min2' or order_result_with_spec < 1:
# [最原始 hood.py L1761]             order_result_with_spec = math.ceil(order_result_with_spec)
# [最原始 hood.py L1762]         elif hood_flag == 'min1':
# [最原始 hood.py L1763]             if order_result_with_spec_dec < 0.2:
# [最原始 hood.py L1764]                 order_result_with_spec = order_result_with_spec_floor
# [最原始 hood.py L1765]             else:
# [最原始 hood.py L1766]                 order_result_with_spec = math.ceil(order_result_with_spec)
# [最原始 hood.py L1767]         else :
# [最原始 hood.py L1768]             if order_result_with_spec_dec < 0.3:
# [最原始 hood.py L1769]                 order_result_with_spec = order_result_with_spec_floor
# [最原始 hood.py L1770]             else:
# [最原始 hood.py L1771]                 order_result_with_spec = math.ceil(order_result_with_spec)
# [最原始 hood.py L1772]
# [最原始 hood.py L1773]         #处理订货数按门店期望适配更高规格标准，10包=1件，当订货数达到阈值，定10包
# [最原始 hood.py L1774]         order_round = order_result_with_spec / round_safe
# [最原始 hood.py L1775]         order_round_floor = math.floor(order_round)
# [最原始 hood.py L1776]         order_round_dec = round(order_round - order_round_floor, 2)
# [最原始 hood.py L1777]         old_order_result_with_spec = 0
# [最原始 hood.py L1778]         if hood_flag == 'normal':
# [最原始 hood.py L1779]             if round_unit_code == order_unit_code and order_round_dec > round_threshold:
# [最原始 hood.py L1780]                 old_order_result_with_spec = order_result_with_spec
# [最原始 hood.py L1781]                 order_result_with_spec = math.ceil(order_round) * round_safe
# [最原始 hood.py L1782]         elif hood_flag == 'min1' and order_round >= 1 :
# [最原始 hood.py L1783]             if round_unit_code == order_unit_code and order_round_dec >= 0.2:
# [最原始 hood.py L1784]                 old_order_result_with_spec = order_result_with_spec
# [最原始 hood.py L1785]                 order_result_with_spec = math.ceil(order_round) * round_safe
# [最原始 hood.py L1786]             elif round_unit_code == order_unit_code and order_round_dec < 0.2:
# [最原始 hood.py L1787]                 order_result_with_spec = math.floor(order_round) * round_safe
# [最原始 hood.py L1788]             else:
# [最原始 hood.py L1789]                 pass
# [最原始 hood.py L1790]         else:
# [最原始 hood.py L1791]             if round_unit_code == order_unit_code:
# [最原始 hood.py L1792]                 order_result_with_spec = math.ceil(order_round) * round_safe
# [最原始 hood.py L1793]         return order_result_with_spec
# [最原始 hood.py L1794]
# 【原方法 strategyHoodForzen.countDateSale 用途】计算指定日期参考销量。
# 【原方法 strategyHoodForzen.countDateSale 处理内容】根据日期类型选择预测、高峰或低峰销量；部分原分类还叠加特殊用量或开包量。
# [最原始 hood.py L1795]     def countDateSale(self,x,date,yesterday):
# [最原始 hood.py L1796]         bizDate = datetime.datetime.strptime(str(date), "%Y%m%d")
# [最原始 hood.py L1797]         dtommorrow = bizDate + datetime.timedelta(days=1)
# [最原始 hood.py L1798]         tommorrow = dtommorrow.strftime("%Y%m%d")
# [最原始 hood.py L1799]         dtyesterday = datetime.datetime.strptime(str(yesterday), "%Y%m%d")
# [最原始 hood.py L1800]         dttoday = dtyesterday + datetime.timedelta(days=1)
# [最原始 hood.py L1801]         today = dttoday.strftime("%Y%m%d")
# [最原始 hood.py L1802]         date_type_list = json.loads(x['date_type_list']) # 日期类型
# [最原始 hood.py L1803]         yesterday_out = x['open_num_today']  # 昨天销量
# [最原始 hood.py L1804]         avg_hight_dailysales = x['avg_hight_dailysales']
# [最原始 hood.py L1805]         avg_low_dailysales = x['avg_low_dailysales']
# [最原始 hood.py L1806]         date_flag = json.loads(date_type_list[date]) if date in date_type_list else [1,1]
# [最原始 hood.py L1807]         yesterday_flag = json.loads(date_type_list[yesterday]) if yesterday in date_type_list else [1,1]
# [最原始 hood.py L1808]         tommorrow_flag = json.loads(date_type_list[tommorrow]) if tommorrow in date_type_list else [1,1]
# [最原始 hood.py L1809]         today_flag = json.loads(date_type_list[today]) if today in date_type_list else [1,1]
# [最原始 hood.py L1810]         max_sales = x['max_sales']
# [最原始 hood.py L1811]         low_hist_sales = x['low_hist_sales']
# [最原始 hood.py L1812]
# [最原始 hood.py L1813]         if str(date_flag[1]) == '1':
# [最原始 hood.py L1814]             try:
# [最原始 hood.py L1815]                 fore = json.loads(json.loads(x['fc_list'])[date])['forecast_qty']
# [最原始 hood.py L1816]             except:
# [最原始 hood.py L1817]                 fore = avg_hight_dailysales
# [最原始 hood.py L1818]             date_sale = fore
# [最原始 hood.py L1819]         elif str(date_flag[0]) == '1' and str(date_flag[1]) == '0':
# [最原始 hood.py L1820]             date_sale = avg_hight_dailysales if avg_hight_dailysales > max_sales else max_sales
# [最原始 hood.py L1821]         elif str(date_flag[0]) == '0':
# [最原始 hood.py L1822]             date_sale = avg_low_dailysales if avg_low_dailysales > low_hist_sales else low_hist_sales
# [最原始 hood.py L1823]         
# [最原始 hood.py L1824]         return date_sale
# [最原始 hood.py L1825]
# 【原方法 strategyHoodForzen.deal_log 用途】汇总多日参考销量。
# 【原方法 strategyHoodForzen.deal_log 处理内容】计算昨天、未来七天和备货周期销量，为原主流程及日志提供数据。
# [最原始 hood.py L1826]     def deal_log(self,x):
# [最原始 hood.py L1827]         im_data = json.loads(x["calc_log"])
# [最原始 hood.py L1828]         logistic = json.loads(x['logistic'])
# [最原始 hood.py L1829]         leading_time = im_data['fc_inv']['leading_time'] if 'leading_time' in im_data['fc_inv'] else 1
# [最原始 hood.py L1830]         recent_order_forbid_date_cnt = im_data["tgt_inv"]["recent_order_forbid_date_cnt"] if 'recent_order_forbid_date_cnt' in im_data['tgt_inv'] else 1
# [最原始 hood.py L1831]         yesterday = self.calDeltaDate(self.ds, -1)
# [最原始 hood.py L1832]         calc_date = self.calDeltaDate(self.ds, 0)
# [最原始 hood.py L1833]         tomorrow = self.calDeltaDate(self.ds, 1)
# [最原始 hood.py L1834]         after_tomorrow = self.calDeltaDate(self.ds, 2)
# [最原始 hood.py L1835]         calc_date_4 = self.calDeltaDate(self.ds, 3)
# [最原始 hood.py L1836]         calc_date_5 = self.calDeltaDate(self.ds, 4)
# [最原始 hood.py L1837]         calc_date_6 = self.calDeltaDate(self.ds, 5)
# [最原始 hood.py L1838]         calc_date_7 = self.calDeltaDate(self.ds, 6)
# [最原始 hood.py L1839]
# [最原始 hood.py L1840]         #计算是否当天到当天用 1016 海南仓限定
# [最原始 hood.py L1841]         is_deal_busi_day = x["is_deal_busi_day"]
# [最原始 hood.py L1842]         day_nums = int(x["day_nums"])
# [最原始 hood.py L1843]         if is_deal_busi_day == '是':
# [最原始 hood.py L1844]             leading_time_new = leading_time + day_nums
# [最原始 hood.py L1845]         else:
# [最原始 hood.py L1846]             leading_time_new = leading_time + 1
# [最原始 hood.py L1847]         sale_date = self.calDeltaDate(self.ds, leading_time_new)
# [最原始 hood.py L1848]
# [最原始 hood.py L1849]         yesterday_sale = self.countDateSale(x,yesterday,yesterday)
# [最原始 hood.py L1850]         calc_date_sale = self.countDateSale(x,calc_date,yesterday)
# [最原始 hood.py L1851]         tomorrow_sale = self.countDateSale(x,tomorrow,yesterday)
# [最原始 hood.py L1852]         after_tomorrow_sale = self.countDateSale(x,after_tomorrow,yesterday)
# [最原始 hood.py L1853]         calc_date_4_sale = self.countDateSale(x,calc_date_4,yesterday)
# [最原始 hood.py L1854]         calc_date_5_sale = self.countDateSale(x,calc_date_5,yesterday)
# [最原始 hood.py L1855]         calc_date_6_sale = self.countDateSale(x,calc_date_6,yesterday)
# [最原始 hood.py L1856]         calc_date_7_sale = self.countDateSale(x,calc_date_7,yesterday)
# [最原始 hood.py L1857]         sale_date_sale = 0.001
# [最原始 hood.py L1858]         for i in range(0,recent_order_forbid_date_cnt):
# [最原始 hood.py L1859]             sale_date_tmp = self.calDeltaDate(sale_date, i)
# [最原始 hood.py L1860]             sale_date_sale_tmp = self.countDateSale(x,sale_date_tmp,yesterday)
# [最原始 hood.py L1861]             sale_date_sale += sale_date_sale_tmp
# [最原始 hood.py L1862]         return calc_date_sale,yesterday_sale,tomorrow_sale,after_tomorrow_sale,sale_date_sale,calc_date_4_sale,calc_date_5_sale,calc_date_6_sale,calc_date_7_sale
# [最原始 hood.py L1863]     
# 【原方法 strategyHoodForzen.calDeltaDate 用途】计算日期偏移。
# 【原方法 strategyHoodForzen.calDeltaDate 处理内容】把 YYYYMMDD 转成日期对象，增加或减少天数后再格式化返回。
# [最原始 hood.py L1864]     def calDeltaDate(self, ds, delta):
# [最原始 hood.py L1865]         date = datetime.datetime.strptime(str(ds), "%Y%m%d")
# [最原始 hood.py L1866]         biz_date = date + datetime.timedelta(days=delta)
# [最原始 hood.py L1867]         str_biz_date = biz_date.strftime("%Y%m%d")
# [最原始 hood.py L1868]         return str_biz_date
# [最原始 hood.py L1869]
# 【原方法 strategyHoodForzen.run 用途】执行最原始冻品主流程。
# 【原方法 strategyHoodForzen.run 处理内容】结合解冻、冻品系数、库存上下限和分类取整修正推荐量。
# [最原始 hood.py L1870]     def run(self, x):
# [最原始 hood.py L1871]         status, err_log = self.fixData(x)
# [最原始 hood.py L1872]         im_log = {}
# [最原始 hood.py L1873]         hood_sign = False
# [最原始 hood.py L1874]         method_reason = "没有进行兜底修正"
# [最原始 hood.py L1875]         new_recommend_num = 0
# [最原始 hood.py L1876]         new_recommend_num_spec = 0
# [最原始 hood.py L1877]
# [最原始 hood.py L1878]         im_data = json.loads(x["calc_log"])
# [最原始 hood.py L1879]         err_data = json.loads(x["err_log"])
# [最原始 hood.py L1880]         fc_inv = im_data['fc_inv']
# [最原始 hood.py L1881]         tgt_inv = im_data['tgt_inv']
# [最原始 hood.py L1882]         deduct = im_data['deduct']
# [最原始 hood.py L1883]         trans_inventory = fc_inv['trans_inventory']
# [最原始 hood.py L1884]         trans_inventory_all = fc_inv["trans_inventory_all"] if 'trans_inventory_all' in fc_inv else 0
# [最原始 hood.py L1885]         recent_order_forbid_date_cnt = tgt_inv["recent_order_forbid_date_cnt"] if "recent_order_forbid_date_cnt" in tgt_inv else 1
# [最原始 hood.py L1886]         real_inventory = builtins.max(im_data['real_inventory'], 0) if 'real_inventory' in im_data else 0
# [最原始 hood.py L1887]         inventory = x["inventory"]
# [最原始 hood.py L1888]         json_ti = json.loads(x["trans_inventory"])
# [最原始 hood.py L1889]         order_base = builtins.max(deduct['deduct'], 0) if 'deduct' in deduct else 0
# [最原始 hood.py L1890]         recommend_num = im_data["rslt_spec"]["order_result_with_spec"]
# [最原始 hood.py L1891]         transfer_dic = im_data["rslt_spec"]["transfer_dic"]
# [最原始 hood.py L1892]         order_unit_code = im_data["rslt_spec"]["order_unit_code"]
# [最原始 hood.py L1893]         unit_denominator = float(transfer_dic['unit_denominator']) if 'unit_denominator' in transfer_dic else 1.0
# [最原始 hood.py L1894]         unit_molecule = float(transfer_dic['unit_molecule']) if 'unit_molecule' in transfer_dic else 1.0
# [最原始 hood.py L1895]         logistic = json.loads(x['logistic'])
# [最原始 hood.py L1896]         leading_time = im_data['fc_inv']['leading_time'] if 'leading_time' in im_data['fc_inv'] else 1
# [最原始 hood.py L1897]         avg_hight_dailysales = x['avg_hight_dailysales']
# [最原始 hood.py L1898]         avg_low_dailysales = x['avg_low_dailysales']
# [最原始 hood.py L1899]         max_target_inventory = x['max_target_inventory'] if 'max_target_inventory' in x and x[
# [最原始 hood.py L1900]             'max_target_inventory'] != -1 or recent_order_forbid_date_cnt > 1 else 9999
# [最原始 hood.py L1901]         min_target_inventory = x['min_target_inventory'] if 'min_target_inventory' in x and x[
# [最原始 hood.py L1902]             'min_target_inventory'] != -1 else 0
# [最原始 hood.py L1903]         open_num_today = x['open_num_today']  # 昨天销量
# [最原始 hood.py L1904]         date_type_list = json.loads(x['date_type_list']) # 日期类型
# [最原始 hood.py L1905]         learning_about_humanity = json.loads(x['learning_about_humanity'])
# [最原始 hood.py L1906]         yesterday = self.calDeltaDate(self.ds, -1)
# [最原始 hood.py L1907]         max_30_in = json.loads(x['max_30_in'])
# [最原始 hood.py L1908]         recommend_abnormal_flag = x['recommend_abnormal_flag']
# [最原始 hood.py L1909]         recommend_diff_json = json.loads(x['recommend_diff'])
# [最原始 hood.py L1910]         recommendnum = x['recommendnum']
# [最原始 hood.py L1911]         hecha_group = x['hecha_group']
# [最原始 hood.py L1912]         work_time = int(x["work_time"])
# [最原始 hood.py L1913]         calc_date_sale,yesterday_sale,tomorrow_sale,after_tomorrow_sale,sale_date_sale,calc_date_4_sale,calc_date_5_sale,calc_date_6_sale,calc_date_7_sale = self.deal_log(x)
# [最原始 hood.py L1914]         calc_date_sale_log = {}
# [最原始 hood.py L1915]         calc_date_sale_log["calc_date_1_sale"] = calc_date_sale
# [最原始 hood.py L1916]         calc_date_sale_log["calc_date_2_sale"] = tomorrow_sale
# [最原始 hood.py L1917]         calc_date_sale_log["calc_date_3_sale"] = after_tomorrow_sale
# [最原始 hood.py L1918]         calc_date_sale_log["calc_date_4_sale"] = calc_date_4_sale
# [最原始 hood.py L1919]         calc_date_sale_log["calc_date_5_sale"] = calc_date_5_sale
# [最原始 hood.py L1920]         calc_date_sale_log["calc_date_6_sale"] = calc_date_6_sale
# [最原始 hood.py L1921]         calc_date_sale_log["calc_date_7_sale"] = calc_date_7_sale
# [最原始 hood.py L1922]         old_order_base = order_base
# [最原始 hood.py L1923]         old_recommend_num = recommend_num
# [最原始 hood.py L1924]
# [最原始 hood.py L1925]         #计算是否当天到当天用 1016 海南仓限定
# [最原始 hood.py L1926]         is_deal_busi_day = x["is_deal_busi_day"]
# [最原始 hood.py L1927]         day_nums = int(x["day_nums"])
# [最原始 hood.py L1928]         if is_deal_busi_day == '是':
# [最原始 hood.py L1929]             leading_time_new = leading_time + day_nums
# [最原始 hood.py L1930]         else:
# [最原始 hood.py L1931]             leading_time_new = leading_time + 1
# [最原始 hood.py L1932]         sale_date = self.calDeltaDate(self.ds, leading_time_new)
# [最原始 hood.py L1933]         sale_date_1 = self.calDeltaDate(self.ds, leading_time_new + 1)
# [最原始 hood.py L1934]         sale_date_flag = json.loads(date_type_list[sale_date]) if sale_date in date_type_list else [1,1]
# [最原始 hood.py L1935]         sale_date_1_flag = json.loads(date_type_list[sale_date_1]) if sale_date_1 in date_type_list else [1,1]
# [最原始 hood.py L1936]
# [最原始 hood.py L1937]         if len(x["spec"]) == 2 or len(x["bom"]) == 2 or status == 1 or len(date_type_list) == 0 :
# [最原始 hood.py L1938]             # 除两款鲜切肉，其余暂时不走兜底
# [最原始 hood.py L1939]             im_log['old_recommend_num'] = recommend_num
# [最原始 hood.py L1940]             im_log['recent_order_forbid_date_cnt'] = recent_order_forbid_date_cnt
# [最原始 hood.py L1941]             im_log['trans_inventory_all'] = trans_inventory_all
# [最原始 hood.py L1942]             im_log['new_recommend_num'] = recommend_num
# [最原始 hood.py L1943]             if float(x["if_clutter"]) == 1:            
# [最原始 hood.py L1944]                 im_log['new_recommend_num'] = recommend_num
# [最原始 hood.py L1945]
# [最原始 hood.py L1946]             im_log['avg_hight_dailysales'] = avg_hight_dailysales
# [最原始 hood.py L1947]             im_log['avg_low_dailysales'] = avg_low_dailysales
# [最原始 hood.py L1948]
# [最原始 hood.py L1949]             im_log['hood_sign'] = hood_sign
# [最原始 hood.py L1950]             im_log['method_reason'] = method_reason
# [最原始 hood.py L1951]             im_log['order_base'] = order_base
# [最原始 hood.py L1952]             im_log['sale_date_sale'] = sale_date_sale
# [最原始 hood.py L1953]             im_log['calc_date_sale'] = calc_date_sale
# [最原始 hood.py L1954]             im_log['tomorrow_sale'] = tomorrow_sale
# [最原始 hood.py L1955]             im_log['after_tomorrow_sale'] = after_tomorrow_sale
# [最原始 hood.py L1956]             im_log['yesterday_sale'] = yesterday_sale
# [最原始 hood.py L1957]             im_log['calc_date_sale_log'] = calc_date_sale_log
# [最原始 hood.py L1958]             im_data["hood"] = im_log
# [最原始 hood.py L1959]             x["calc_log"] = json.dumps(im_data)
# [最原始 hood.py L1960]             err_data["hood"] = err_log
# [最原始 hood.py L1961]             x["err_log"] = json.dumps(err_data)
# [最原始 hood.py L1962]             return x[["calc_log", "err_log"]]
# [最原始 hood.py L1963]     
# [最原始 hood.py L1964]         forecast_inventory = inventory
# [最原始 hood.py L1965]         trans_inventory_all = 0
# [最原始 hood.py L1966]         for i in range(-7,leading_time_new):
# [最原始 hood.py L1967]             str_biz_date = self.calDeltaDate(self.ds,i)
# [最原始 hood.py L1968]             biz_date_sale = self.countDateSale(x,str_biz_date,yesterday) if i >= 0 else 0
# [最原始 hood.py L1969]             trans_inventory = float(json_ti[str_biz_date][
# [最原始 hood.py L1970]                 "unsigned_inventory"]) if str_biz_date in json_ti and "unsigned_inventory" in json_ti[
# [最原始 hood.py L1971]                 str_biz_date] else 0
# [最原始 hood.py L1972]             trans_inventory_all += trans_inventory
# [最原始 hood.py L1973]             forecast_inventory -= biz_date_sale
# [最原始 hood.py L1974]             forecast_inventory = max(forecast_inventory,0) + trans_inventory
# [最原始 hood.py L1975]
# [最原始 hood.py L1976]         # #计算兜底上下阈值
# [最原始 hood.py L1977]         # 兜底目标库存：备货天数第1天参考日均销*1.5+备货天数第2天参考日均销*1.3+备货天数第3天参考日均销*1+......+备货天数第N天参考日均销*1（1.5>=系数>=1）
# [最原始 hood.py L1978]         # 兜高目标库存：备货天数第1天参考日均销*2.4+备货天数第2天参考日均销*1.5+备货天数第3天参考日均销*1+......+备货天数第N天参考日均销*1（2.4>=系数>=1）
# [最原始 hood.py L1979]         # 第1天 有解冻时间 1-1.5，无解冻时间 1.5-2.4
# [最原始 hood.py L1980]         # 期初为0，第1天 有解冻时间的，1-1.2，无解冻时间1-1.2
# [最原始 hood.py L1981]         #当系数有附值时，采用海豹配置的赋值
# [最原始 hood.py L1982]
# [最原始 hood.py L1983]         max_cot,min_cot = 1,1
# [最原始 hood.py L1984]         max_tar_inventory,min_tar_inventory = 0,0
# [最原始 hood.py L1985]         for i in range(0,recent_order_forbid_date_cnt):
# [最原始 hood.py L1986]             if i == 0 : 
# [最原始 hood.py L1987]                 if forecast_inventory == 0:
# [最原始 hood.py L1988]                     max_cot,min_cot = 1.2,1
# [最原始 hood.py L1989]                 elif work_time > 0 :
# [最原始 hood.py L1990]                     max_cot,min_cot = 1.5,1
# [最原始 hood.py L1991]                 else:
# [最原始 hood.py L1992]                     max_cot = 2.4 if float(x['lower_coefficient_1']) == -1  else float(x['upper_coefficient_1'])
# [最原始 hood.py L1993]                     min_cot = 1.5 if float(x['lower_coefficient_1']) == -1  else float(x['lower_coefficient_1'])
# [最原始 hood.py L1994]             elif i == 1 :
# [最原始 hood.py L1995]                 max_cot = 1.5 if float(x['lower_coefficient_1']) == -1  else float(x['upper_coefficient_2'])
# [最原始 hood.py L1996]                 min_cot = 1.3 if float(x['lower_coefficient_1']) == -1  else float(x['lower_coefficient_2'])
# [最原始 hood.py L1997]                 # max_cot,min_cot = 2,1.8
# [最原始 hood.py L1998]             elif i == 2 :
# [最原始 hood.py L1999]                 max_cot = 1 if float(x['lower_coefficient_1']) == -1  else float(x['upper_coefficient_3'])
# [最原始 hood.py L2000]                 min_cot = 1 if float(x['lower_coefficient_1']) == -1  else float(x['lower_coefficient_3'])
# [最原始 hood.py L2001]             else:
# [最原始 hood.py L2002]                 max_cot = 1 if float(x['lower_coefficient_1']) == -1  else float(x['upper_coefficients'])
# [最原始 hood.py L2003]                 min_cot = 1 if float(x['lower_coefficient_1']) == -1  else float(x['lower_coefficients'])
# [最原始 hood.py L2004]             str_biz_date = self.calDeltaDate(self.ds,leading_time_new+i)   
# [最原始 hood.py L2005]             biz_date_sale = self.countDateSale(x,str_biz_date,yesterday)
# [最原始 hood.py L2006]             max_tar_inventory += biz_date_sale * max_cot
# [最原始 hood.py L2007]             min_tar_inventory += biz_date_sale * min_cot
# [最原始 hood.py L2008]         hood_flag = 'normal'
# [最原始 hood.py L2009]         # 计算订货数是否需要处理
# [最原始 hood.py L2010]         # ①当期初库存+基本单位推荐开货数量<兜底目标库存时，补足缺口
# [最原始 hood.py L2011]         # ②当期初库存>兜高目标库存时，不开货
# [最原始 hood.py L2012]         # ③当期初库存+基本单位推荐开货数量>兜高目标库存时，将目标期初库存调整至【兜底目标库存，兜高目标库存】，剔除调整后开货量=0的场景
# [最原始 hood.py L2013]         if forecast_inventory + old_order_base < min_tar_inventory:
# [最原始 hood.py L2014]             hood_sign = 'True'
# [最原始 hood.py L2015]             method_reason = '兜底加量'
# [最原始 hood.py L2016]             order_base = min_tar_inventory - forecast_inventory 
# [最原始 hood.py L2017]         elif forecast_inventory + old_order_base > max_tar_inventory:
# [最原始 hood.py L2018]             hood_sign = 'True'
# [最原始 hood.py L2019]             method_reason = '兜底减量'
# [最原始 hood.py L2020]             order_base = max(max_tar_inventory - forecast_inventory,0)
# [最原始 hood.py L2021]         else :
# [最原始 hood.py L2022]             order_base = old_order_base
# [最原始 hood.py L2023]         #判断销售日是工作日还是非工作日
# [最原始 hood.py L2024]         data_flag = '非工作日' if str(sale_date_flag[0]) == '1' or str(sale_date_flag[1]) == '1' or str(sale_date_1_flag[0]) == '1' or str(sale_date_1_flag[1]) == '1' else '工作日'
# [最原始 hood.py L2025]         #学习订货水平高的门店的周转水平,优秀门店维持的周转比最小目标大，比最大目标小
# [最原始 hood.py L2026]         learning_humanity_log = {}
# [最原始 hood.py L2027]         if data_flag in learning_about_humanity :
# [最原始 hood.py L2028]             learning_flag = 'false'
# [最原始 hood.py L2029]             learning_cot = float(learning_about_humanity[data_flag])
# [最原始 hood.py L2030]             learning_humanity_log['learning_flag'] = learning_flag
# [最原始 hood.py L2031]             learning_humanity_log['learning_cot'] = learning_cot
# [最原始 hood.py L2032]             learning_humanity_log['learning_about_humanity_json'] = learning_about_humanity
# [最原始 hood.py L2033]             if learning_cot * sale_date_sale > min_tar_inventory and learning_cot * sale_date_sale < max_tar_inventory and (forecast_inventory + order_base) > learning_cot * sale_date_sale:
# [最原始 hood.py L2034]                 order_base_learning_before = float(order_base)
# [最原始 hood.py L2035]                 order_base_learning_before = builtins.max(0,order_base_learning_before)
# [最原始 hood.py L2036]                 order_base = (learning_cot * sale_date_sale) - forecast_inventory
# [最原始 hood.py L2037]                 learning_flag = 'true'
# [最原始 hood.py L2038]                 method_reason = '学习门店周转水平'
# [最原始 hood.py L2039]                 recommend_learning_before = self.spec(x, order_base_learning_before,transfer_dic,order_unit_code,hood_flag)
# [最原始 hood.py L2040]                 hood_sign = True
# [最原始 hood.py L2041]                 learning_humanity_log['learning_flag'] = learning_flag
# [最原始 hood.py L2042]                 learning_humanity_log['order_base_learning_before'] = order_base_learning_before
# [最原始 hood.py L2043]                 learning_humanity_log['recommend_learning_before'] = recommend_learning_before
# [最原始 hood.py L2044]         order_base = max(order_base,0)
# [最原始 hood.py L2045]         recommend_num = self.spec(x, order_base,transfer_dic,order_unit_code,hood_flag)
# [最原始 hood.py L2046]         # 推荐开货>1个整规格单位时：
# [最原始 hood.py L2047]         # 1)当期初>0 且 期初+推荐≥2倍参考日均销时，开货量减量至1倍参考日均销(订货大于1时2舍3入)
# [最原始 hood.py L2048]         # 2)当期初=0 且 期初+推荐≥2倍参考日均销时，开货量减量至1倍参考日均销(不舍弃)
# [最原始 hood.py L2049]         # 3)当解冻=1时，期初≥0.5*参考日均销时，开货量减量至1倍参考日均销(订货大于1时2舍3入)
# [最原始 hood.py L2050]         if recommend_num >1:
# [最原始 hood.py L2051]             order_base_tmp = recommend_num * unit_molecule / unit_denominator
# [最原始 hood.py L2052]             if forecast_inventory > 0 and ((forecast_inventory + order_base_tmp) >= 2 * sale_date_sale) and order_base > sale_date_sale:
# [最原始 hood.py L2053]                 hood_sign = 'True'
# [最原始 hood.py L2054]                 hood_flag = 'min1'
# [最原始 hood.py L2055]                 method_reason = '当期初>0 且 期初+推荐≥2倍参考日均销时，开货量减量至1倍参考日均销(订货大于1时2舍3入)'
# [最原始 hood.py L2056]                 order_base = sale_date_sale
# [最原始 hood.py L2057]                 recommend_num = self.spec(x, order_base,transfer_dic,order_unit_code,hood_flag)
# [最原始 hood.py L2058]             elif forecast_inventory == 0 and ((forecast_inventory + order_base_tmp) >= 2 * sale_date_sale) and order_base > sale_date_sale:
# [最原始 hood.py L2059]                 order_base = sale_date_sale
# [最原始 hood.py L2060]                 hood_sign = 'True'
# [最原始 hood.py L2061]                 hood_flag = 'min2'
# [最原始 hood.py L2062]                 method_reason = '期初=0 且 期初+推荐≥2倍参考日均销时，开货量减量至1倍参考日均销(不舍弃)'
# [最原始 hood.py L2063]                 recommend_num = self.spec(x, order_base,transfer_dic,order_unit_code,hood_flag)
# [最原始 hood.py L2064]             elif int(leading_time) == 1 and (forecast_inventory >= 0.5 * sale_date_sale) and order_base > sale_date_sale:
# [最原始 hood.py L2065]                 hood_sign = 'True'
# [最原始 hood.py L2066]                 hood_flag = 'min1'
# [最原始 hood.py L2067]                 method_reason = '解冻=1时，期初≥0.5*参考日均销时，开货量减量至1倍参考日均销(订货大于1时2舍3入)'
# [最原始 hood.py L2068]                 order_base = sale_date_sale
# [最原始 hood.py L2069]                 recommend_num = self.spec(x, order_base,transfer_dic,order_unit_code,hood_flag)
# [最原始 hood.py L2070]             else:
# [最原始 hood.py L2071]                 pass 
# [最原始 hood.py L2072]         else:
# [最原始 hood.py L2073]             pass
# [最原始 hood.py L2074]         #异常值修正逻辑
# [最原始 hood.py L2075]         abnormal_fix_log = {}
# [最原始 hood.py L2076]         if recommend_abnormal_flag == '1' and recent_order_forbid_date_cnt == 1:
# [最原始 hood.py L2077]             abnormal_fix = 'true'
# [最原始 hood.py L2078]             #修正值，1.昨日偏差，2.近期平均偏差，3.平均偏差和订货量20%取小
# [最原始 hood.py L2079]             recommend_diff1 = float(recommend_diff_json[yesterday]) if yesterday in recommend_diff_json else 0
# [最原始 hood.py L2080]             recommend_diff_max,recommend_diff_min,recommend_diff = 0,0,0
# [最原始 hood.py L2081]             n = 0
# [最原始 hood.py L2082]             for i in range(-7,0):
# [最原始 hood.py L2083]                 recommend_diff_date = self.calDeltaDate(self.ds, i)
# [最原始 hood.py L2084]                 recommend_diff_sinple = recommend_diff_json[recommend_diff_date] if recommend_diff_date in recommend_diff_json else 0
# [最原始 hood.py L2085]                 recommend_diff+=recommend_diff_sinple
# [最原始 hood.py L2086]                 recommend_diff_max = recommend_diff_sinple if recommend_diff_sinple > recommend_diff_max else recommend_diff_max
# [最原始 hood.py L2087]                 recommend_diff_min = recommend_diff_sinple if recommend_diff_sinple < recommend_diff_min else recommend_diff_min
# [最原始 hood.py L2088]                 n+=1
# [最原始 hood.py L2089]             recommend_diff2 = (recommend_diff - recommend_diff_max - recommend_diff_min) / (n-2) if n > 2 else recommend_diff1
# [最原始 hood.py L2090]             recommend_diff3 = 0 - min(abs(recommend_diff2),order_base * 0.2) if recommend_diff2 < 0 else min(recommend_diff2,order_base * 0.2)
# [最原始 hood.py L2091]             #近期最大最小订货量
# [最原始 hood.py L2092]             real_order_max,real_order_min = 0,0
# [最原始 hood.py L2093]             for i in range(-30,0):
# [最原始 hood.py L2094]                 real_order_date = self.calDeltaDate(self.ds, i)
# [最原始 hood.py L2095]                 real_order_sinple = max_30_in[real_order_date] if real_order_date in max_30_in else 0
# [最原始 hood.py L2096]                 real_order_max = real_order_sinple if real_order_sinple > real_order_max else real_order_max
# [最原始 hood.py L2097]                 real_order_min = real_order_sinple if real_order_sinple < real_order_min else real_order_min
# [最原始 hood.py L2098]             #修正订货数
# [最原始 hood.py L2099]             new_order_base = (recommend_num  * unit_molecule) / unit_denominator
# [最原始 hood.py L2100]             new_order_base1  = min(max(new_order_base + recommend_diff1,real_order_min),real_order_max)
# [最原始 hood.py L2101]             new_order_base2  = min(max(new_order_base + recommend_diff2,real_order_min),real_order_max)
# [最原始 hood.py L2102]             new_order_base3  = min(max(new_order_base + recommend_diff3,real_order_min),real_order_max)
# [最原始 hood.py L2103]             new_recommend_num_spec1 = self.spec(x, new_order_base1,transfer_dic,order_unit_code,hood_flag)
# [最原始 hood.py L2104]             new_recommend_num_spec2 = self.spec(x, new_order_base2,transfer_dic,order_unit_code,hood_flag)
# [最原始 hood.py L2105]             new_recommend_num_spec3 = self.spec(x, new_order_base3,transfer_dic,order_unit_code,hood_flag)
# [最原始 hood.py L2106]             #用第一种修正方式下单
# [最原始 hood.py L2107]             new_recommend_num_spec_old = recommend_num
# [最原始 hood.py L2108]             recommend_num = new_recommend_num_spec1
# [最原始 hood.py L2109]
# [最原始 hood.py L2110]             #修正日志
# [最原始 hood.py L2111]             abnormal_fix_log['max_30_in'] = max_30_in
# [最原始 hood.py L2112]             abnormal_fix_log['recommend_abnormal_flag'] = recommend_abnormal_flag
# [最原始 hood.py L2113]             abnormal_fix_log['recommend_diff_json'] = recommend_diff_json
# [最原始 hood.py L2114]             abnormal_fix_log['abnormal_fix'] = abnormal_fix
# [最原始 hood.py L2115]             abnormal_fix_log['new_recommend_num_spec_old'] = new_recommend_num_spec_old
# [最原始 hood.py L2116]             abnormal_fix_log['new_recommend_num_spec2'] = new_recommend_num_spec2
# [最原始 hood.py L2117]             abnormal_fix_log['new_recommend_num_spec3'] = new_recommend_num_spec3
# [最原始 hood.py L2118]             abnormal_fix_log['recommend_diff1'] = recommend_diff1
# [最原始 hood.py L2119]             abnormal_fix_log['recommend_diff2'] = recommend_diff2
# [最原始 hood.py L2120]             abnormal_fix_log['recommend_diff3'] = recommend_diff3
# [最原始 hood.py L2121]             abnormal_fix_log['real_order_min'] = real_order_min
# [最原始 hood.py L2122]             abnormal_fix_log['real_order_max'] = real_order_max
# [最原始 hood.py L2123]
# [最原始 hood.py L2124]         if hecha_group == 'A':
# [最原始 hood.py L2125]             hood_order_type = '库存不可信，门店减量'
# [最原始 hood.py L2126]             hood_flag = 'normal'
# [最原始 hood.py L2127]             recommend_num_spec4 = self.spec(x, recommendnum, transfer_dic, order_unit_code, hood_flag)
# [最原始 hood.py L2128]             recommend_num = recommend_num_spec4
# [最原始 hood.py L2129]             hood_sign = 'True'
# [最原始 hood.py L2130]         elif hecha_group == 'B':
# [最原始 hood.py L2131]             hood_order_type = '库存不可信，门店加量'
# [最原始 hood.py L2132]             hood_flag = 'normal'
# [最原始 hood.py L2133]             recommend_num_spec5 = self.spec(x, recommendnum, transfer_dic, order_unit_code, hood_flag)
# [最原始 hood.py L2134]             recommend_num = recommend_num_spec5
# [最原始 hood.py L2135]             hood_sign = 'True'
# [最原始 hood.py L2136]         else:
# [最原始 hood.py L2137]             pass 
# [最原始 hood.py L2138]         # 日志填充
# [最原始 hood.py L2139]         im_log['hood_sign'] = hood_sign
# [最原始 hood.py L2140]         im_log['hood_flag'] = hood_flag
# [最原始 hood.py L2141]         im_log['method_reason'] = method_reason
# [最原始 hood.py L2142]         # 使用转换后的值进行判断
# [最原始 hood.py L2143]         if float(x["onthewaynum"]) > 0 or float(x["final_inventory"]) > 0:
# [最原始 hood.py L2144]             im_log['old_recommend_num'] = old_recommend_num
# [最原始 hood.py L2145]             im_log['new_recommend_num'] = old_recommend_num
# [最原始 hood.py L2146]         else:
# [最原始 hood.py L2147]             im_log['old_recommend_num'] = old_recommend_num
# [最原始 hood.py L2148]             im_log['new_recommend_num'] = recommend_num
# [最原始 hood.py L2149]         im_log['old_order_base'] = old_order_base
# [最原始 hood.py L2150]         im_log['order_base'] = order_base
# [最原始 hood.py L2151]         im_log['max_tar_inventory'] = max_tar_inventory
# [最原始 hood.py L2152]         im_log['min_tar_inventory'] = min_tar_inventory
# [最原始 hood.py L2153]         im_log['recent_order_forbid_date_cnt'] = recent_order_forbid_date_cnt
# [最原始 hood.py L2154]         im_log['trans_inventory_all'] = trans_inventory_all
# [最原始 hood.py L2155]         im_log['real_inventory'] = real_inventory
# [最原始 hood.py L2156]         im_log['new_begin_inventory'] = forecast_inventory
# [最原始 hood.py L2157]         im_log['avg_hight_dailysales'] = avg_hight_dailysales
# [最原始 hood.py L2158]         im_log['avg_low_dailysales'] = avg_low_dailysales
# [最原始 hood.py L2159]         im_log['calc_date_sale'] = calc_date_sale
# [最原始 hood.py L2160]         im_log['sale_date_sale'] = sale_date_sale
# [最原始 hood.py L2161]         im_log['tomorrow_sale'] = tomorrow_sale
# [最原始 hood.py L2162]         im_log['after_tomorrow_sale'] = after_tomorrow_sale
# [最原始 hood.py L2163]         im_log['yesterday_sale'] = yesterday_sale
# [最原始 hood.py L2164]         im_log['data_flag'] = data_flag
# [最原始 hood.py L2165]         im_log['abnormal_fix_log'] = abnormal_fix_log
# [最原始 hood.py L2166]         im_log['learning_humanity_log'] = learning_humanity_log
# [最原始 hood.py L2167]         im_log['calc_date_sale_log'] = calc_date_sale_log
# [最原始 hood.py L2168]         im_data["hood"] = im_log
# [最原始 hood.py L2169]         x["calc_log"] = json.dumps(im_data)
# [最原始 hood.py L2170]         err_data["hood"] = err_log
# [最原始 hood.py L2171]         x["err_log"] = json.dumps(err_data)
# [最原始 hood.py L2172]
# [最原始 hood.py L2173]         return x[["calc_log", "err_log"]]

# ----------------------------------------------------------------------------
# 【新代码 strategyHoodForzen：从下一行开始执行】
# 【新代码用途】冻品路由兼容入口。
# 【新代码处理内容】保留 Forzen 名称兼容配置，但实例化和 run 都来自 strategyHoodShortNew。
# 【实现说明】这是类对象别名，不复制、不继承也不委托另一套实现。
strategyHoodForzen = strategyHoodShortNew
# ----------------------------------------------------------------------------


# 【最原始 strategyHoodWine 前置行】保留原文件中该类前面的空行或业务说明。
# [最原始 hood.py L2174]
# [最原始 hood.py L2175]
# ============================================================================
# 【原类 strategyHoodWine】
# 【原类用途】最原始的果蔬、酒水和早截单覆盖类。
# 【原类处理内容】根据大小单位、早截单和历史推荐量覆盖结果；新版将类名改为 ShortNew 的兼容别名。
# 【说明】以下内容来自最原始 hood.py，仅增加行号注释前缀，不参与执行。
# ============================================================================
# [最原始 hood.py L2176] class strategyHoodWine(strategyBase):
# 【原方法 strategyHoodWine.__init__ 用途】初始化策略对象。
# 【原方法 strategyHoodWine.__init__ 处理内容】调用父类初始化，并在需要时保存业务日期供后续日期计算。
# [最原始 hood.py L2177]     def __init__(self, ds):
# [最原始 hood.py L2178]         super(strategyHoodWine, self).__init__(ds)
# [最原始 hood.py L2179]         self.ds = ds
# [最原始 hood.py L2180]
# 【原方法 strategyHoodWine.calDeltaDate 用途】计算日期偏移。
# 【原方法 strategyHoodWine.calDeltaDate 处理内容】把 YYYYMMDD 转成日期对象，增加或减少天数后再格式化返回。
# [最原始 hood.py L2181]     def calDeltaDate(self, ds, delta):
# [最原始 hood.py L2182]         # 销售日=订货日+leading time+1(晚上到货)；如果leading time ==0,则默认为1
# [最原始 hood.py L2183]         strTime = datetime.datetime.strptime(str(ds), "%Y%m%d")
# [最原始 hood.py L2184]         saledate = strTime + datetime.timedelta(days=delta)
# [最原始 hood.py L2185]         new_ds = saledate.strftime("%Y%m%d")
# [最原始 hood.py L2186]         return new_ds
# [最原始 hood.py L2187]
# 【原方法 strategyHoodWine.countDateSale 用途】计算指定日期参考销量。
# 【原方法 strategyHoodWine.countDateSale 处理内容】根据日期类型选择预测、高峰或低峰销量；部分原分类还叠加特殊用量或开包量。
# [最原始 hood.py L2188]     def countDateSale(self,x,date,yesterday):
# [最原始 hood.py L2189]         bizDate = datetime.datetime.strptime(str(date), "%Y%m%d")
# [最原始 hood.py L2190]         dtommorrow = bizDate + datetime.timedelta(days=1)
# [最原始 hood.py L2191]         tommorrow = dtommorrow.strftime("%Y%m%d")
# [最原始 hood.py L2192]         dtyesterday = datetime.datetime.strptime(str(yesterday), "%Y%m%d")
# [最原始 hood.py L2193]         dttoday = dtyesterday + datetime.timedelta(days=1)
# [最原始 hood.py L2194]         today = dttoday.strftime("%Y%m%d")
# [最原始 hood.py L2195]         date_type_list = json.loads(x['date_type_list']) # 日期类型
# [最原始 hood.py L2196]         yesterday_out = x['open_num_today']  # 昨天销量
# [最原始 hood.py L2197]         avg_hight_dailysales = x['avg_hight_dailysales']
# [最原始 hood.py L2198]         avg_low_dailysales = x['avg_low_dailysales']
# [最原始 hood.py L2199]         date_flag = json.loads(date_type_list[date]) if date in date_type_list else [1,1]
# [最原始 hood.py L2200]         yesterday_flag = json.loads(date_type_list[yesterday]) if yesterday in date_type_list else [1,1]
# [最原始 hood.py L2201]         tommorrow_flag = json.loads(date_type_list[tommorrow]) if tommorrow in date_type_list else [1,1]
# [最原始 hood.py L2202]         today_flag = json.loads(date_type_list[today]) if today in date_type_list else [1,1]
# [最原始 hood.py L2203]         max_sales = x['max_sales']
# [最原始 hood.py L2204]         low_hist_sales = x['low_hist_sales']
# [最原始 hood.py L2205]
# [最原始 hood.py L2206]         if str(date_flag[1]) == '1':
# [最原始 hood.py L2207]             try:
# [最原始 hood.py L2208]                 fore = json.loads(json.loads(x['fc_list'])[date])['forecast_qty']
# [最原始 hood.py L2209]             except:
# [最原始 hood.py L2210]                 fore = avg_hight_dailysales
# [最原始 hood.py L2211]             date_sale = fore
# [最原始 hood.py L2212]         elif str(date_flag[0]) == '1' and str(date_flag[1]) == '0':
# [最原始 hood.py L2213]             date_sale = avg_hight_dailysales if avg_hight_dailysales > max_sales else max_sales
# [最原始 hood.py L2214]         elif str(date_flag[0]) == '0':
# [最原始 hood.py L2215]             date_sale = avg_low_dailysales if avg_low_dailysales > low_hist_sales else low_hist_sales
# [最原始 hood.py L2216]         
# [最原始 hood.py L2217]         return date_sale
# [最原始 hood.py L2218]
# 【原方法 strategyHoodWine.deal_log 用途】汇总多日参考销量。
# 【原方法 strategyHoodWine.deal_log 处理内容】计算昨天、未来七天和备货周期销量，为原主流程及日志提供数据。
# [最原始 hood.py L2219]     def deal_log(self,x):
# [最原始 hood.py L2220]         im_data = json.loads(x["calc_log"])
# [最原始 hood.py L2221]         logistic = json.loads(x['logistic'])
# [最原始 hood.py L2222]         leading_time = im_data['fc_inv']['leading_time'] if 'leading_time' in im_data['fc_inv'] else 1
# [最原始 hood.py L2223]         recent_order_forbid_date_cnt = im_data["tgt_inv"]["recent_order_forbid_date_cnt"] if 'recent_order_forbid_date_cnt' in im_data['tgt_inv'] else 1
# [最原始 hood.py L2224]         yesterday = self.calDeltaDate(self.ds, -1)
# [最原始 hood.py L2225]         calc_date = self.calDeltaDate(self.ds, 0)
# [最原始 hood.py L2226]         tomorrow = self.calDeltaDate(self.ds, 1)
# [最原始 hood.py L2227]         after_tomorrow = self.calDeltaDate(self.ds, 2)
# [最原始 hood.py L2228]         calc_date_4 = self.calDeltaDate(self.ds, 3)
# [最原始 hood.py L2229]         calc_date_5 = self.calDeltaDate(self.ds, 4)
# [最原始 hood.py L2230]         calc_date_6 = self.calDeltaDate(self.ds, 5)
# [最原始 hood.py L2231]         calc_date_7 = self.calDeltaDate(self.ds, 6)
# [最原始 hood.py L2232]
# [最原始 hood.py L2233]         #计算是否当天到当天用 1016 海南仓限定
# [最原始 hood.py L2234]         is_deal_busi_day = x["is_deal_busi_day"]
# [最原始 hood.py L2235]         day_nums = int(x["day_nums"])
# [最原始 hood.py L2236]         if is_deal_busi_day == '是':
# [最原始 hood.py L2237]             leading_time_new = leading_time + day_nums
# [最原始 hood.py L2238]         else:
# [最原始 hood.py L2239]             leading_time_new = leading_time + 1
# [最原始 hood.py L2240]         sale_date = self.calDeltaDate(self.ds, leading_time_new)
# [最原始 hood.py L2241]
# [最原始 hood.py L2242]         yesterday_sale = self.countDateSale(x,yesterday,yesterday)
# [最原始 hood.py L2243]         calc_date_sale = self.countDateSale(x,calc_date,yesterday)
# [最原始 hood.py L2244]         tomorrow_sale = self.countDateSale(x,tomorrow,yesterday)
# [最原始 hood.py L2245]         after_tomorrow_sale = self.countDateSale(x,after_tomorrow,yesterday)
# [最原始 hood.py L2246]         calc_date_4_sale = self.countDateSale(x,calc_date_4,yesterday)
# [最原始 hood.py L2247]         calc_date_5_sale = self.countDateSale(x,calc_date_5,yesterday)
# [最原始 hood.py L2248]         calc_date_6_sale = self.countDateSale(x,calc_date_6,yesterday)
# [最原始 hood.py L2249]         calc_date_7_sale = self.countDateSale(x,calc_date_7,yesterday)
# [最原始 hood.py L2250]         sale_date_sale = 0.001
# [最原始 hood.py L2251]         for i in range(0,recent_order_forbid_date_cnt):
# [最原始 hood.py L2252]             sale_date_tmp = self.calDeltaDate(sale_date, i)
# [最原始 hood.py L2253]             sale_date_sale_tmp = self.countDateSale(x,sale_date_tmp,yesterday)
# [最原始 hood.py L2254]             sale_date_sale += sale_date_sale_tmp
# [最原始 hood.py L2255]         return calc_date_sale,yesterday_sale,tomorrow_sale,after_tomorrow_sale,sale_date_sale,calc_date_4_sale,calc_date_5_sale,calc_date_6_sale,calc_date_7_sale
# [最原始 hood.py L2256]     
# 【原方法 strategyHoodWine.calDeltaDate 用途】计算日期偏移。
# 【原方法 strategyHoodWine.calDeltaDate 处理内容】把 YYYYMMDD 转成日期对象，增加或减少天数后再格式化返回。
# [最原始 hood.py L2257]     def calDeltaDate(self, ds, delta):
# [最原始 hood.py L2258]         date = datetime.datetime.strptime(str(ds), "%Y%m%d")
# [最原始 hood.py L2259]         biz_date = date + datetime.timedelta(days=delta)
# [最原始 hood.py L2260]         str_biz_date = biz_date.strftime("%Y%m%d")
# [最原始 hood.py L2261]         return str_biz_date
# [最原始 hood.py L2262]     
# 【原方法 strategyHoodWine.spec 用途】完成单位换算和订货规格取整。
# 【原方法 strategyHoodWine.spec 处理内容】按换算分子分母转换数量，再结合分类阈值、物料标志或包装配置向上/向下取整。
# [最原始 hood.py L2263]     def spec(self, x, new_recommend_num, transfer_dic, order_unit_code, hood_flag):
# [最原始 hood.py L2264]         order_result = float(new_recommend_num)
# [最原始 hood.py L2265]         unit_denominator = float(transfer_dic['unit_denominator']) if 'unit_denominator' in transfer_dic else 1.0
# [最原始 hood.py L2266]         unit_molecule = float(transfer_dic['unit_molecule']) if 'unit_molecule' in transfer_dic else 1.0
# [最原始 hood.py L2267]         round_unit_code = x['round_unit_code']
# [最原始 hood.py L2268]         round_safe = float(x['round_safe'])
# [最原始 hood.py L2269]         round_threshold = float(x['round_threshold'])
# [最原始 hood.py L2270]
# [最原始 hood.py L2271]         order_result_with_spec = (order_result * unit_denominator) / unit_molecule
# [最原始 hood.py L2272]
# [最原始 hood.py L2273]         #### 空值处理
# [最原始 hood.py L2274]         #### 增加逻辑 二舍三入
# [最原始 hood.py L2275]         try:
# [最原始 hood.py L2276]             order_result_with_spec_floor = math.floor(order_result_with_spec)
# [最原始 hood.py L2277]         except Exception:
# [最原始 hood.py L2278]             order_result_with_spec_floor = 0
# [最原始 hood.py L2279]
# [最原始 hood.py L2280]         order_result_with_spec_dec = round(order_result_with_spec - order_result_with_spec_floor, 2)
# [最原始 hood.py L2281]
# [最原始 hood.py L2282]         if x['material_code'] in (
# [最原始 hood.py L2283]                 '4016895', '4032828', '4700095', '4732881', '1002112', '4003303') or hood_flag == 'min':
# [最原始 hood.py L2284]             order_result_with_spec = math.ceil(order_result_with_spec)
# [最原始 hood.py L2285]         else:
# [最原始 hood.py L2286]             if order_result_with_spec_dec < 0.4:
# [最原始 hood.py L2287]                 order_result_with_spec = order_result_with_spec_floor
# [最原始 hood.py L2288]             else:
# [最原始 hood.py L2289]                 order_result_with_spec = math.ceil(order_result_with_spec)
# [最原始 hood.py L2290]
# [最原始 hood.py L2291]         # 处理订货数按门店期望适配更高规格标准，10包=1件，当订货数达到阈值，定10包
# [最原始 hood.py L2292]         order_round = order_result_with_spec / round_safe
# [最原始 hood.py L2293]         order_round_floor = math.floor(order_round)
# [最原始 hood.py L2294]         order_round_dec = round(order_round - order_round_floor, 2)
# [最原始 hood.py L2295]         old_order_result_with_spec = 0
# [最原始 hood.py L2296]         if round_unit_code == order_unit_code and order_round_dec > round_threshold:
# [最原始 hood.py L2297]             old_order_result_with_spec = order_result_with_spec
# [最原始 hood.py L2298]             order_result_with_spec = math.ceil(order_round) * round_safe
# [最原始 hood.py L2299]
# [最原始 hood.py L2300]         return order_result_with_spec
# [最原始 hood.py L2301]
# 【原方法 strategyHoodWine.run 用途】执行最原始果蔬早截单主流程。
# 【原方法 strategyHoodWine.run 处理内容】依据早截单、大小单位及历史推荐量覆盖上游结果。
# [最原始 hood.py L2302]     def run(self, x):
# [最原始 hood.py L2303]         im_log = {}
# [最原始 hood.py L2304]         im_data = json.loads(x["calc_log"])
# [最原始 hood.py L2305]         hood_sign = False
# [最原始 hood.py L2306]         method_reason = "没有进行兜底修正"
# [最原始 hood.py L2307]         new_recommend_num_spec = 0
# [最原始 hood.py L2308]         order_unit_code = im_data["rslt_spec"]["order_unit_code"]
# [最原始 hood.py L2309]         transfer_dic = im_data["rslt_spec"]["transfer_dic"]
# [最原始 hood.py L2310]         spec_order_unit = x['spec_order_unit']  #大小单位订货
# [最原始 hood.py L2311]         base_recommend1 = x['base_recommend1']  # 推荐订货数(包括历史推荐数)
# [最原始 hood.py L2312]         base_recommend_count = x['base_recommend_count']  #历史推荐数次数
# [最原始 hood.py L2313]         fruit_order_type = x['fruit_order_type']
# [最原始 hood.py L2314]         yesterday = self.calDeltaDate(self.ds, -1)
# [最原始 hood.py L2315]         calc_date_sale,yesterday_sale,tomorrow_sale,after_tomorrow_sale,sale_date_sale,calc_date_4_sale,calc_date_5_sale,calc_date_6_sale,calc_date_7_sale = self.deal_log(x)
# [最原始 hood.py L2316]         calc_date_sale_log = {}
# [最原始 hood.py L2317]         calc_date_sale_log["calc_date_1_sale"] = calc_date_sale
# [最原始 hood.py L2318]         calc_date_sale_log["calc_date_2_sale"] = tomorrow_sale
# [最原始 hood.py L2319]         calc_date_sale_log["calc_date_3_sale"] = after_tomorrow_sale
# [最原始 hood.py L2320]         calc_date_sale_log["calc_date_4_sale"] = calc_date_4_sale
# [最原始 hood.py L2321]         calc_date_sale_log["calc_date_5_sale"] = calc_date_5_sale
# [最原始 hood.py L2322]         calc_date_sale_log["calc_date_6_sale"] = calc_date_6_sale
# [最原始 hood.py L2323]         calc_date_sale_log["calc_date_7_sale"] = calc_date_7_sale
# [最原始 hood.py L2324]
# [最原始 hood.py L2325]         if spec_order_unit == '大单位订货' and fruit_order_type == '早截单':
# [最原始 hood.py L2326]             hood_order_type = '果蔬保鲜大单位订货'
# [最原始 hood.py L2327]             hood_flag = 'normal'
# [最原始 hood.py L2328]             recommend_num_spec1 = self.spec(x, base_recommend1, transfer_dic, order_unit_code, hood_flag)
# [最原始 hood.py L2329]             new_recommend_num_spec = recommend_num_spec1
# [最原始 hood.py L2330]             hood_sign = 'True'
# [最原始 hood.py L2331]         elif spec_order_unit == '小单位订货' and fruit_order_type == '早截单':
# [最原始 hood.py L2332]             hood_order_type = '果蔬保鲜小单位订货'
# [最原始 hood.py L2333]             hood_flag = 'normal'
# [最原始 hood.py L2334]             recommend_num_spec2 = self.spec(x, base_recommend1, transfer_dic, order_unit_code, hood_flag)
# [最原始 hood.py L2335]             new_recommend_num_spec = recommend_num_spec2
# [最原始 hood.py L2336]             hood_sign = 'True'
# [最原始 hood.py L2337]         else:
# [最原始 hood.py L2338]             hood_order_type = '无订货单位'
# [最原始 hood.py L2339]         # 日志填充
# [最原始 hood.py L2340]         im_log['hood_sign'] = hood_sign
# [最原始 hood.py L2341]         im_log['method_reason'] = method_reason
# [最原始 hood.py L2342]         im_log['new_recommend_num'] = new_recommend_num_spec
# [最原始 hood.py L2343]         im_log['sale_date_sale'] = sale_date_sale
# [最原始 hood.py L2344]         im_log['calc_date_sale'] = calc_date_sale
# [最原始 hood.py L2345]         im_log['tomorrow_sale'] = tomorrow_sale
# [最原始 hood.py L2346]         im_log['after_tomorrow_sale'] = after_tomorrow_sale
# [最原始 hood.py L2347]         im_log['yesterday_sale'] = yesterday_sale
# [最原始 hood.py L2348]         im_log['calc_date_sale_log'] = calc_date_sale_log
# [最原始 hood.py L2349]         im_log['base_recommend1'] = base_recommend1
# [最原始 hood.py L2350]         im_log['base_recommend_count'] = base_recommend_count
# [最原始 hood.py L2351]         im_log['hood_order_type'] = hood_order_type
# [最原始 hood.py L2352]         im_log['his_recommend']=x['his_recommend']
# [最原始 hood.py L2353]         im_log['his_recommend_count']=x['his_recommend_count']  
# [最原始 hood.py L2354]         im_data["hood"] = im_log
# [最原始 hood.py L2355]         x["calc_log"] = json.dumps(im_data)
# [最原始 hood.py L2356]
# [最原始 hood.py L2357]         return x[["calc_log", "err_log"]]

# ----------------------------------------------------------------------------
# 【新代码 strategyHoodWine：从下一行开始执行】
# 【新代码用途】果蔬、酒水和早截单路由兼容入口。
# 【新代码处理内容】动态配置仍可使用 hood_wine，但实例化和 run 都来自 strategyHoodShortNew。
# 【实现说明】这是类对象别名，不复制、不继承也不委托另一套实现。
strategyHoodWine = strategyHoodShortNew
# ----------------------------------------------------------------------------

# ============================================================================
# 【原文件调试入口】用于本地读取 tmp.txt 并直接运行锅底策略。
# 【新版本处理】该代码依赖本地文件且不属于策略模块运行链路，因此没有新增替代代码。
# ============================================================================
# [最原始 hood.py L2358]
# [最原始 hood.py L2359] if __name__ == '__main__':
# [最原始 hood.py L2360]     import pandas as pd
# [最原始 hood.py L2361]
# [最原始 hood.py L2362]     # df = pd.read_csv("data/beginning_inventory_primers.csv")
# [最原始 hood.py L2363]     df = pd.read_csv("data/tmp.txt", sep='\t')
# [最原始 hood.py L2364]     ds = "20230928"
# [最原始 hood.py L2365]     # df["calc_log"] = "{}"
# [最原始 hood.py L2366]     # df["err_log"] = "{}"
# [最原始 hood.py L2367]     model = strategyHoodPrimers(ds)
# [最原始 hood.py L2368]     model.calc(df)

# ============================================================================
# 【对照完整性】最原始 hood.py 的六个类及文件末尾调试入口均已在对应位置注释保留。
# 【原文件 SHA-1】1f3536d162c3d50907b0cf8e3e5dce7110443add
# ============================================================================
