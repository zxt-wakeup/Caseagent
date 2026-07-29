#!/usr/bin/env python
# coding: utf-8
# 兜底策略，根据运营hood同学的经验总结的策略
import json, datetime, math
from strategyBase import strategyBase
import builtins
import pandas as pd
class strategyHood(strategyBase):
    def __init__(self, ds):
        super(strategyHood, self).__init__(ds)


    def run(self, x):
        im_data = json.loads(x["calc_log"])
        err_data = json.loads(x["err_log"])

        x["calc_log"] = json.dumps(im_data)
        x["err_log"] = json.dumps(err_data)
        return x[["calc_log", "err_log"]]

    def fixData(self, x):
        pass



class strategyHoodShortNew(strategyBase):
    def __init__(self, ds):
        super(strategyHoodShortNew, self).__init__(ds)
        self.ds = ds

    def calDeltaDate(self, ds, delta):
        # 销售日=订货日+leading time+1(晚上到货)；如果leading time ==0,则默认为1
        strTime = datetime.datetime.strptime(str(ds), "%Y%m%d")
        saledate = strTime + datetime.timedelta(days=delta)
        new_ds = saledate.strftime("%Y%m%d")
        return new_ds

    def fixData(self, x):
        err_log = {}
        im_data = json.loads(x["calc_log"])
        spec_status = im_data["rslt_spec"]["status"]

        if (len(x["spec"]) == 2 or len(x["bom"]) == 2 or spec_status == 1) and float(x["if_clutter"]) != 1:
            err_log["status"] = 1
            err_log["spec"] = x["spec"]
            err_log["bom"] = x["bom"]
            status = 1
        else:
            status = 0
        return status, err_log

    def spec(self, x, new_recommend_num, transfer_dic, order_unit_code, hood_flag):
        order_result = float(new_recommend_num)
        unit_denominator = float(transfer_dic['unit_denominator']) if 'unit_denominator' in transfer_dic else 1.0
        unit_molecule = float(transfer_dic['unit_molecule']) if 'unit_molecule' in transfer_dic else 1.0
        round_unit_code = x['round_unit_code']
        round_safe = float(x['round_safe'])
        round_threshold = float(x['round_threshold'])

        order_result_with_spec = (order_result * unit_denominator) / unit_molecule

        #### 空值处理
        #### 增加逻辑 二舍三入
        try:
            order_result_with_spec_floor = math.floor(order_result_with_spec)
        except Exception:
            order_result_with_spec_floor = 0

        order_result_with_spec_dec = round(order_result_with_spec - order_result_with_spec_floor, 2)

        if x['material_code'] in (
                '4016895', '4032828', '4700095', '4732881', '1002112', '4003303') or hood_flag == 'min':
            order_result_with_spec = math.ceil(order_result_with_spec)
        else:
            if order_result_with_spec_dec < 0.4:
                order_result_with_spec = order_result_with_spec_floor
            else:
                order_result_with_spec = math.ceil(order_result_with_spec)

        # 处理订货数按门店期望适配更高规格标准，10包=1件，当订货数达到阈值，定10包
        order_round = order_result_with_spec / round_safe
        order_round_floor = math.floor(order_round)
        order_round_dec = round(order_round - order_round_floor, 2)
        old_order_result_with_spec = 0
        if round_unit_code == order_unit_code and order_round_dec > round_threshold:
            old_order_result_with_spec = order_result_with_spec
            order_result_with_spec = math.ceil(order_round) * round_safe

        return order_result_with_spec

    def countDateSale(self, x, date, yesterday):
        bizDate = datetime.datetime.strptime(str(date), "%Y%m%d")
        dtommorrow = bizDate + datetime.timedelta(days=1)
        tommorrow = dtommorrow.strftime("%Y%m%d")
        dtyesterday = datetime.datetime.strptime(str(yesterday), "%Y%m%d")
        dttoday = dtyesterday + datetime.timedelta(days=1)
        today = dttoday.strftime("%Y%m%d")
        date_type_list = json.loads(x['date_type_list'])  # 日期类型
        yesterday_out = x['open_num_today']  # 昨天销量
        avg_hight_dailysales = x['avg_hight_dailysales']
        avg_low_dailysales = x['avg_low_dailysales']
        json_fc_list = json.loads(x["fc_list"])
        fc_list = json.loads(json_fc_list[date]) if date in json_fc_list else {"fc_table": 0.0}
        fc_table = float(fc_list['fc_table']) if fc_list['fc_table'] == fc_list['fc_table'] else 0.0
        json_special_material_dosage = json.loads(x["special_material_dosage_json"])
        tab_num = float(json_special_material_dosage['tab_num']) if 'tab_num' in json_special_material_dosage else 0.0
        material_dosage = float(json_special_material_dosage[
                                    'material_dosage']) if 'material_dosage' in json_special_material_dosage else 0.0
        dosage_unit_code = json_special_material_dosage[
            'dosage_unit_code'] if 'dosage_unit_code' in json_special_material_dosage else 'X1X'
        date_flag = json.loads(date_type_list[date]) if date in date_type_list else [1, 1]
        yesterday_flag = json.loads(date_type_list[yesterday]) if yesterday in date_type_list else [1, 1]
        tommorrow_flag = json.loads(date_type_list[tommorrow]) if tommorrow in date_type_list else [1, 1]
        today_flag = json.loads(date_type_list[today]) if today in date_type_list else [1, 1]
        max_sales = x['max_sales']
        low_hist_sales = x['low_hist_sales']

        if str(date_flag[1]) == '1':
            try:
                fore = json.loads(json.loads(x['fc_list'])[date])['forecast_qty']
            except:
                fore = avg_hight_dailysales
            date_sale = fore
        elif str(date_flag[0]) == '1' and str(date_flag[1]) == '0':
            date_sale = avg_hight_dailysales if avg_hight_dailysales > max_sales else max_sales
        elif str(date_flag[0]) == '0':
            date_sale = avg_low_dailysales if avg_low_dailysales > low_hist_sales else low_hist_sales
        
        # 增加特殊品用量
        special_material_dosage_num = fc_table / tab_num * material_dosage if dosage_unit_code == x[
            'material_base_unit_code'] else 0.0
        date_sale += special_material_dosage_num
        return date_sale

    def deal_log(self, x):
        im_data = json.loads(x["calc_log"])
        logistic = json.loads(x['logistic'])
        leading_time = im_data['fc_inv']['leading_time'] if 'leading_time' in im_data['fc_inv'] else 1
        recent_order_forbid_date_cnt = im_data["tgt_inv"][
            "recent_order_forbid_date_cnt"] if 'recent_order_forbid_date_cnt' in im_data['tgt_inv'] else 1
        yesterday = self.calDeltaDate(self.ds, -1)
        calc_date = self.calDeltaDate(self.ds, 0)
        tomorrow = self.calDeltaDate(self.ds, 1)
        after_tomorrow = self.calDeltaDate(self.ds, 2)
        calc_date_4 = self.calDeltaDate(self.ds, 3)
        calc_date_5 = self.calDeltaDate(self.ds, 4)
        calc_date_6 = self.calDeltaDate(self.ds, 5)
        calc_date_7 = self.calDeltaDate(self.ds, 6)

        # 计算是否当天到当天用 1016 海南仓限定
        is_deal_busi_day = x["is_deal_busi_day"]
        day_nums = int(x["day_nums"])
        if is_deal_busi_day == '是':
            leading_time_new = leading_time + day_nums
        else:
            leading_time_new = leading_time + 1

        sale_date = self.calDeltaDate(self.ds, leading_time_new)

        yesterday_sale = self.countDateSale(x, yesterday, yesterday)
        calc_date_sale = self.countDateSale(x, calc_date, yesterday)
        tomorrow_sale = self.countDateSale(x, tomorrow, yesterday)
        after_tomorrow_sale = self.countDateSale(x, after_tomorrow, yesterday)
        calc_date_4_sale = self.countDateSale(x, calc_date_4, yesterday)
        calc_date_5_sale = self.countDateSale(x, calc_date_5, yesterday)
        calc_date_6_sale = self.countDateSale(x, calc_date_6, yesterday)
        calc_date_7_sale = self.countDateSale(x, calc_date_7, yesterday)
        sale_date_sale = 0.001
        for i in range(0, recent_order_forbid_date_cnt):
            sale_date_tmp = self.calDeltaDate(sale_date, i)
            sale_date_sale_tmp = self.countDateSale(x, sale_date_tmp, yesterday)
            sale_date_sale += sale_date_sale_tmp
        return calc_date_sale, yesterday_sale, tomorrow_sale, after_tomorrow_sale, sale_date_sale, calc_date_4_sale, calc_date_5_sale, calc_date_6_sale, calc_date_7_sale

    def run(self, x):
        # print("进行兜底",x["store_code"])
        # print('进入hoodshortnew')
        status, err_log = self.fixData(x)
        im_log = {}
        hood_sign = False
        method_reason = "没有进行兜底修正"
        new_recommend_num = 0
        new_recommend_num_spec = 0

        im_data = json.loads(x["calc_log"])
        err_data = json.loads(x["err_log"])

        fc_inv = im_data['fc_inv']
        tgt_inv = im_data['tgt_inv']
        deduct = im_data['deduct']
        trans_inventory = fc_inv['trans_inventory']
        fc_list = fc_inv['fc_list']
        divides = im_data['tgt_inv']['divides'] if 'divides' in im_data['tgt_inv'] else 'N'
        trans_inventory_today = float(trans_inventory[self.ds][
                                          'unsigned_inventory']) if self.ds in trans_inventory and 'unsigned_inventory' in \
                                                                    trans_inventory[
                                                                        self.ds] else 0
        trans_inventory_all = fc_inv["trans_inventory_all"] if 'trans_inventory_all' in fc_inv else 0
        recent_order_forbid_date_cnt = tgt_inv[
            "recent_order_forbid_date_cnt"] if "recent_order_forbid_date_cnt" in tgt_inv else 1
        real_inventory = builtins.max(im_data['real_inventory'], 0) if 'real_inventory' in im_data else 0
        inventory = float(x["inventory"])
        order_base = builtins.max(deduct['deduct'], 0) if 'deduct' in deduct else 0
        recommend_num = im_data["rslt_spec"]["order_result_with_spec"]
        order_unit_code = im_data["rslt_spec"]["order_unit_code"]
        transfer_dic = im_data["rslt_spec"]["transfer_dic"]
        unit_denominator = float(transfer_dic['unit_denominator']) if 'unit_denominator' in transfer_dic else 1.0
        unit_molecule = float(transfer_dic['unit_molecule']) if 'unit_molecule' in transfer_dic else 1.0
        recent_order_forbid_date_cnt = im_data["tgt_inv"][
            "recent_order_forbid_date_cnt"] if 'recent_order_forbid_date_cnt' in im_data['tgt_inv'] else 0
        logistic = json.loads(x['logistic'])
        leading_time = im_data['fc_inv']['leading_time'] if 'leading_time' in im_data['fc_inv'] else 1
        avg_hight_dailysales = x['avg_hight_dailysales']
        avg_low_dailysales = x['avg_low_dailysales']
        max_target_inventory = x['max_target_inventory'] if 'max_target_inventory' in x and x[
            'max_target_inventory'] != -1 or recent_order_forbid_date_cnt > 1 else 9999
        min_target_inventory = x['min_target_inventory'] if 'min_target_inventory' in x and x[
            'min_target_inventory'] != -1 else 0
        max_qty = x['max_qty']
        max_30_in = json.loads(x['max_30_in'])
        recommend_abnormal_flag = x['recommend_abnormal_flag']
        recommend_diff_json = json.loads(x['recommend_diff'])
        learning_about_humanity = json.loads(x['learning_about_humanity'])
        order_real_rate = json.loads(x['order_real_rate'])
        order_date_real_order = json.loads(x['order_date_real_order'])
        open_num_today = x['open_num_today']  # 昨天销量
        date_type_list = json.loads(x['date_type_list'])  # 日期类型
        recommend_list = json.loads(x['recommend_list'])  # 近几天开货量
        sale_out_list = json.loads(x['sale_out_list'])  # 近几天销量
        json_fc_list = json.loads(x["fc_list"]) if x['fc_list'] == x['fc_list'] else {}
        material_code = x['material_code']
        json_ti = json.loads(x["trans_inventory"])

        calc_date_sale, yesterday_sale, tomorrow_sale, after_tomorrow_sale, sale_date_sale, calc_date_4_sale, calc_date_5_sale, calc_date_6_sale, calc_date_7_sale = self.deal_log(
            x)
        calc_date_sale_log = {}
        calc_date_sale_log["calc_date_1_sale"] = calc_date_sale
        calc_date_sale_log["calc_date_2_sale"] = tomorrow_sale
        calc_date_sale_log["calc_date_3_sale"] = after_tomorrow_sale
        calc_date_sale_log["calc_date_4_sale"] = calc_date_4_sale
        calc_date_sale_log["calc_date_5_sale"] = calc_date_5_sale
        calc_date_sale_log["calc_date_6_sale"] = calc_date_6_sale
        calc_date_sale_log["calc_date_7_sale"] = calc_date_7_sale
        t_4_date = self.calDeltaDate(self.ds, -4)
        t_3_date = self.calDeltaDate(self.ds, -3)
        t_2_date = self.calDeltaDate(self.ds, -2)
        t_1_date = self.calDeltaDate(self.ds, -1)

        t_4_num = float(recommend_list[t_4_date]) if t_4_date in recommend_list else 0
        t_3_num = float(recommend_list[t_3_date]) if t_3_date in recommend_list else 0
        t_2_num = float(recommend_list[t_2_date]) if t_2_date in recommend_list else 0
        t_2_sale = float(sale_out_list[t_2_date]) if t_2_date in sale_out_list else 0
        t_1_sale = float(sale_out_list[t_1_date]) if t_1_date in sale_out_list else 0

        if t_4_num == 0.0:
            t_2_sale = 0
        if t_3_num == 0.0:
            open_num_today = 0

        recommend_base = recommend_num / float(unit_denominator) * float(unit_molecule)
        if len(x["spec"]) == 2 or len(x["bom"]) == 2 or status == 1 or status == 2 or len(
                date_type_list) == 0 or avg_hight_dailysales == 0.1 or avg_low_dailysales == 0.1:
            # 除两款鲜切肉，其余暂时不走兜底
            im_log['recent_order_forbid_date_cnt'] = recent_order_forbid_date_cnt
            im_log['old_recommend_num'] = recommend_num
            im_log['recommend_num_with_tran'] = recommend_base
            im_log['new_recommend_num_tmp'] = recommend_num
            im_log['new_recommend_num'] = recommend_num
            im_log['method_reson'] = method_reason
            im_log['hood_sign'] = hood_sign
            im_log['avg_hight_dailysales'] = avg_hight_dailysales
            im_log['avg_low_dailysales'] = avg_low_dailysales
            im_log['new_beginning_inventory'] = 0
            im_log['max_qty'] = max_qty
            im_log['open_num_today'] = open_num_today
            im_log['date_type_list'] = date_type_list
            im_log['beginning_inventory'] = 0
            im_log['real_inventory'] = 0
            im_log['trans_inventory_today'] = trans_inventory_today
            im_log['sale_date_sale'] = sale_date_sale
            im_log['calc_date_sale'] = calc_date_sale
            im_log['tomorrow_sale'] = tomorrow_sale
            im_log['after_tomorrow_sale'] = after_tomorrow_sale
            im_log['yesterday_sale'] = yesterday_sale
            im_log['calc_date_sale_log'] = calc_date_sale_log
            im_log['special_material_dosage_json'] = x['special_material_dosage_json']
            im_data["hood"] = im_log
            x["calc_log"] = json.dumps(im_data)
            err_data["hood"] = err_log
            x["err_log"] = json.dumps(err_data)
            return x[["calc_log", "err_log"]]

        today = self.calDeltaDate(self.ds, 0)
        yesterday = self.calDeltaDate(self.ds, -1)
        tomorrow = self.calDeltaDate(self.ds, 1)
        after_tomorrow = self.calDeltaDate(self.ds, 2)

        spec_order_unit = x['spec_order_unit']  #大小单位订货
        base_recommend1 = x['base_recommend1']  # 推荐订货数(包括历史推荐数)
        base_recommend_count = x['base_recommend_count']  #历史推荐数次数

        # 计算是否当天到当天用 1016 海南仓限定
        is_deal_busi_day = x["is_deal_busi_day"]
        day_nums = int(x["day_nums"])
        if is_deal_busi_day == '是':
            leading_time_new = leading_time + day_nums
        else:
            leading_time_new = leading_time + 1
        # 明天
        sale_date_m1 = self.calDeltaDate(self.ds, 1)
        sale_date = self.calDeltaDate(self.ds, leading_time_new)
        sale_date_1 = self.calDeltaDate(self.ds, leading_time_new + 1)
        sale_date_flag = json.loads(date_type_list[sale_date]) if sale_date in date_type_list else [1, 1]
        sale_date_1_flag = json.loads(date_type_list[sale_date_1]) if sale_date_1 in date_type_list else [1, 1]
        # 判断销售日是工作日还是非工作日
        data_flag = '非工作日' if str(sale_date_flag[0]) == '1' or str(sale_date_flag[1]) == '1' or str(
            sale_date_1_flag[0]) == '1' or str(sale_date_1_flag[1]) == '1' else '工作日'
        order_real_rate_num = float(
            order_real_rate[data_flag]) if data_flag in order_real_rate and data_flag in order_date_real_order else 0.0
        order_date_real_order_num = float(order_date_real_order[
                                              data_flag]) if data_flag in order_real_rate and data_flag in order_date_real_order else 0.0
        # 明天
        fc_list_m1 = json.loads(json_fc_list[sale_date_m1]) if sale_date_m1 in json_fc_list else {"forecast_qty": 0,
                                                                                                  "new_std": 0,
                                                                                                  "divides": "N",
                                                                                                  "claim_loss_ratio": 0.0}
        # 销售日
        fc_list = json.loads(json_fc_list[sale_date]) if sale_date in json_fc_list else {"forecast_qty": 0,
                                                                                         "new_std": 0, "divides": "N",
                                                                                         "claim_loss_ratio": 0.0}
        forecast_qty = float(fc_list["forecast_qty"])
        trans_inventory_today = float(json_ti[today][
                                          "unsigned_inventory"]) if today in json_ti and "unsigned_inventory" in \
                                                                    json_ti[
                                                                        today] else 0
        today_out = self.countDateSale(x, today, yesterday)
        tommorrow_out = self.countDateSale(x, tomorrow, yesterday)
        # 目标库存=实时库存+今日到货-max(昨日销量，今日参考日均销）-max(昨日销量，明日参考日均销）+建议基本单位开货量
        new_begin_inventory = max(inventory, 0)
        trans_inventory_all = 0
        for i in range(-7, leading_time_new):
            str_biz_date = self.calDeltaDate(self.ds, i)
            biz_date_sale = self.countDateSale(x, str_biz_date, yesterday) if i >= 0 else 0
            trans_inventory = float(json_ti[str_biz_date][
                                        "unsigned_inventory"]) if str_biz_date in json_ti and "unsigned_inventory" in \
                                                                  json_ti[
                                                                      str_biz_date] else 0
            trans_inventory_all += trans_inventory
            new_begin_inventory -= biz_date_sale
            new_begin_inventory = max(new_begin_inventory, 0) + trans_inventory
        new_target_inventory = new_begin_inventory + recommend_base

        min_cot, max_cot, sales_volume = 0, 0, 0
        sale_date_volume = sale_date
        for i in range(0, recent_order_forbid_date_cnt):
            out = self.countDateSale(x, sale_date_volume, yesterday)
            sales_volume += out
            sale_date_volume = self.calDeltaDate(sale_date_volume, 1)
        if material_code in (
                '4016895', '4032828', '4700095', '4732881', '1002112', '4003303', '4001184', '4001249', '1000649',
                '4046282'):
            min_cot, max_cot = 1.0, 1.2
        elif material_code in (
                '1012399', '1000198', '4000629', '4700046', '1000154', '4025029', '1012397', '4026382', '4700060',
                '4701371',
                '4000353', '1013148', '4043451'):
            min_cot, max_cot = 1.6, 2.0
        elif material_code in ('3001899', '1000649', '4016895', '4700095', '1002112', '4003303') or '净' in x[
            "material_name"] or '去皮' in x["material_name"]:
            min_cot, max_cot = 1.0, 1.0
        elif x["route_categories"] in ('冷藏', '常温'):
            min_cot, max_cot = 1.6, 2.0
        else:
            min_cot, max_cot = 1.4, 1.8
        # 当系数有附值时，采用海豹配置的赋值
        if float(x['safe_min_cot']) == -1 or float(x['safe_max_cot']) == -1:
            pass
        else:
            min_cot = float(x['safe_min_cot'])
            max_cot = float(x['safe_max_cot'])
        # 判断订货方式
        if order_real_rate_num > 0.5:
            recommend_base = order_date_real_order_num
            hood_order_type = '常用订货量'
            hood_flag = 'normal'
            if trans_inventory_today > 2 * avg_hight_dailysales and trans_inventory_today > 2 * forecast_qty:
                recommend_base = 0
                hood_order_type = '昨日囤货'
        # 鲜切羊肉 按预测开
        elif material_code in ('4034009'):
            recommend_base = forecast_qty
            hood_order_type = '鲜切肉'
            hood_flag = 'min'
        elif float(x["inventory_y"]) == 1:
            hood_order_type = '库存可信'
            # 增加阈值判定标识，标记是被最大/最小拦住，透传到规格转换
            hood_flag = 'normal'
            # 判断订货量是否在兜底逻辑范围区间内
            if new_target_inventory < min_cot * sales_volume:
                recommend_base += min_cot * sales_volume - new_target_inventory
                hood_flag = 'min'
                method_reason = '兜底加量'
            elif new_target_inventory > max_cot * sales_volume:
                recommend_base -= new_target_inventory - (max_cot * sales_volume)
                hood_flag = 'max'
                method_reason = '兜底减量'
            else:
                pass
            recommend_base = min(recommend_base, sale_date_sale)
            ####库存可信下的订货量对比昨天订货量是否是参考日均销量，如果是，今天也最低定参考日均销
            sale_date_sale_spec = (sale_date_sale * unit_denominator) / unit_molecule
            sale_date_sale_spec_base = math.ceil(sale_date_sale_spec) / unit_denominator * unit_molecule
            if trans_inventory_all == sale_date_sale_spec_base:
                recommend_base = max(recommend_base, sale_date_sale)
        else:
            recommend_base = sales_volume
            hood_order_type = '库存不可信'
            hood_flag = 'min'
            if trans_inventory_today > 2 * avg_hight_dailysales and trans_inventory_today > 2 * forecast_qty:
                recommend_base = 0
                hood_order_type = '昨日囤货'
            ####当库存不可信时，如果按正常计算不需要开货，且昨天没开，今天不开货
            elif recommend_num == 0 and trans_inventory_all == 0:
                recommend_base = 0
                hood_order_type = '正常计算不需要开货，且昨天没开'
            else:
                pass

            # if x['is_short_article'] == 1: # 短保质期
            #     """
            #     昨日是否囤货
            #     """
            #     if tunh:  # 定1天
            #         recommend_num = min(recommend_num[1] - recommend_num[0], recommend_num[0])
            #     else:  # 定2天
            #         recommend_num = recommend_num[1]
            # if x['是公斤物料']:
            #     pass
            # if x['物料常用单位']:
            #     pass
        # 学习订货水平高的门店的周转水平,优秀门店维持的周转比最小目标大，比最大目标小
        learning_humanity_log = {}
        if data_flag in learning_about_humanity:
            learning_flag = 'false'
            learning_cot = float(learning_about_humanity[data_flag])
            learning_humanity_log['learning_flag'] = learning_flag
            learning_humanity_log['learning_cot'] = learning_cot
            learning_humanity_log['learning_about_humanity_json'] = learning_about_humanity
            if learning_cot > min_cot and learning_cot < max_cot and new_target_inventory > learning_cot * sales_volume:
                order_base_learning_before = float(recommend_base)
                order_base_learning_before = builtins.max(0, order_base_learning_before)
                recommend_base = (learning_cot * sales_volume) - new_begin_inventory
                learning_flag = 'true'
                method_reason = '学习门店周转水平'
                recommend_learning_before = self.spec(x, order_base_learning_before, transfer_dic, order_unit_code,
                                                      hood_flag)

                learning_humanity_log['learning_flag'] = learning_flag
                learning_humanity_log['order_base_learning_before'] = order_base_learning_before
                learning_humanity_log['recommend_learning_before'] = recommend_learning_before

        hood_sign = True
        recommend_base = max(0, recommend_base)




        new_hood_type_low_apply = '高采纳'
        recommend_base_old_recoder = recommend_base

        try:
            # print('低采纳模块')
            if x['is_rate_30'] < 0.9:
                t_fore = fc_list_m1['forecast_qty']
                # tunh = trans_inventory_toda_y > 2 * avg_hight_dailysales and trans_inventory_today > 2 * forecast_qty
                tunh = trans_inventory_today > 2 * avg_hight_dailysales and trans_inventory_today > 2 * forecast_qty and trans_inventory_today > forecast_qty + t_fore
                new_hood_type_low_apply = '低采纳'
                if int(x["is_inventory_trust"]) == 0:
                    new_hood_type_low_apply = new_hood_type_low_apply + '-库存不可信'
                    # 库存不可信
                    if 'recommend_if_inventory_false' in tgt_inv:
                        recommend_f_n = tgt_inv['recommend_if_inventory_false']
                        # 昨日囤货
                        if tunh:
                            recommend_base = max(recommend_f_n[1] - recommend_f_n[0], recommend_f_n[0])  # 订一天 或者定减去第一天。
                        else:  # 未囤货
                            recommend_base = recommend_f_n[1]
                    else:
                        # print('recommend_if_inventory_false 不在 key中')
                        # print(x)
                        new_hood_type_low_apply = new_hood_type_low_apply + '-库存不可信但没有替换'
                elif int(x["is_inventory_trust"]) == 1:
                    new_hood_type_low_apply = new_hood_type_low_apply + '-库存可信'

                    pass  # 不处理
                # 当前日期 及 备货天数 转为与文润约定的统一类型。
                # 可以把短保质期物品及公斤物料转为同一类型
                use_date = im_data['tgt_inv']['final_date']
                order_cnt = im_data['tgt_inv']['recent_order_forbid_date_cnt']
                order_count = x['order_count']  # 高频下单量
                order_details = x['order_details']  # 下单明细
                date_range = pd.date_range(start=use_date, periods=order_cnt)
                # 初始化高峰和低峰的计数器
                high_peak_days = 0
                low_peak_days = 0
                # 遍历日期范围
                for date in date_range:
                    # 确定每天是周几
                    day_of_week = date.day_name()
                    # 检查是否是高峰天
                    if day_of_week in ['Friday', 'Saturday', 'Sunday']:
                        high_peak_days += 1
                    else:
                        low_peak_days += 1
                key_concat = f'{high_peak_days},{low_peak_days}'
                # if x['存在常用开货习惯']:
                if x['order_details'] is not None:
                    new_hood_type_low_apply = new_hood_type_low_apply + '-历史开货值修正'
                    order_count = eval(x['order_count'])
                    order_details = eval(x['order_details'])
                    order_details = order_details.get(key_concat, None)
                    if order_details is None:
                        pass
                    else:
                        data_list = order_details.split(',')
                        # 使用集合去除重复元素
                        unique_set = set(data_list)
                        # 将集合转换回列表
                        unique_list = list(unique_set)
                        # greater_numbers = [float(num) for num in unique_list if float(num) > recommend_base]
                        greater_numbers = [float(num) for num in unique_list]

                        # 如果列表不为空，找出与order最近的数字
                        if greater_numbers:
                            closest_number = min(greater_numbers, key=lambda x: abs(x - recommend_base))
                        else:
                            closest_number = max(greater_numbers)  # 或者可以设置为一个特定的值，比如float('inf')表示没
                        
                        if recommend_base != 0 and abs(
                                closest_number - recommend_base) / recommend_base < 3:  # 如果差距不大就赋予该值。
                            # print('差距不大修改推荐值', recommend_base, '-', closest_number)
                            recommend_base = closest_number
                        elif recommend_base < 4:
                            # print('基础值修改推荐值', recommend_base, '-', closest_number)
                            recommend_base = closest_number
        except Exception as e:
            # 捕获其他所有类型的异常，并打印错误信息
            print(f"发生了异常：{e}")
            new_hood_type_low_apply = '出错'





        new_recommend_num_spec = self.spec(x, recommend_base, transfer_dic, order_unit_code, hood_flag)
        # 异常值修正逻辑
        abnormal_fix_log = {}
        if recommend_abnormal_flag == '1' and recent_order_forbid_date_cnt == 1:
            abnormal_fix = 'true'
            # 修正值，1.昨日偏差，2.近期平均偏差，3.平均偏差和订货量20%取小
            recommend_diff1 = float(recommend_diff_json[yesterday]) if yesterday in recommend_diff_json else 0
            recommend_diff_max, recommend_diff_min, recommend_diff = 0, 0, 0
            n = 0
            for i in range(-7, 0):
                recommend_diff_date = self.calDeltaDate(self.ds, i)
                recommend_diff_sinple = recommend_diff_json[
                    recommend_diff_date] if recommend_diff_date in recommend_diff_json else 0
                recommend_diff += recommend_diff_sinple
                recommend_diff_max = recommend_diff_sinple if recommend_diff_sinple > recommend_diff_max else recommend_diff_max
                recommend_diff_min = recommend_diff_sinple if recommend_diff_sinple < recommend_diff_min else recommend_diff_min
                n += 1
            recommend_diff2 = (recommend_diff - recommend_diff_max - recommend_diff_min) / (
                    n - 2) if n > 2 else recommend_diff1
            recommend_diff3 = 0 - min(abs(recommend_diff2), recommend_base * 0.2) if recommend_diff2 < 0 else min(
                recommend_diff2, recommend_base * 0.2)
            # 近期最大最小订货量
            real_order_max, real_order_min = 0, 0
            for i in range(-30, 0):
                real_order_date = self.calDeltaDate(self.ds, i)
                real_order_sinple = max_30_in[real_order_date] if real_order_date in max_30_in else 0
                real_order_max = real_order_sinple if real_order_sinple > real_order_max else real_order_max
                real_order_min = real_order_sinple if real_order_sinple < real_order_min else real_order_min
            # 修正订货数
            new_order_base = (new_recommend_num_spec * unit_molecule) / unit_denominator
            new_order_base1 = min(max(new_order_base + recommend_diff1, real_order_min), real_order_max)
            new_order_base2 = min(max(new_order_base + recommend_diff2, real_order_min), real_order_max)
            new_order_base3 = min(max(new_order_base + recommend_diff3, real_order_min), real_order_max)
            new_recommend_num_spec1 = self.spec(x, new_order_base1, transfer_dic, order_unit_code, hood_flag)
            new_recommend_num_spec2 = self.spec(x, new_order_base2, transfer_dic, order_unit_code, hood_flag)
            new_recommend_num_spec3 = self.spec(x, new_order_base3, transfer_dic, order_unit_code, hood_flag)
            # 用第一种修正方式下单
            new_recommend_num_spec_old = new_recommend_num_spec
            new_recommend_num_spec = new_recommend_num_spec1
            # 修正日志
            abnormal_fix_log['max_30_in'] = max_30_in
            abnormal_fix_log['recommend_abnormal_flag'] = recommend_abnormal_flag
            abnormal_fix_log['recommend_diff_json'] = recommend_diff_json
            abnormal_fix_log['abnormal_fix'] = abnormal_fix
            abnormal_fix_log['new_recommend_num_spec_old'] = new_recommend_num_spec_old
            abnormal_fix_log['new_recommend_num_spec2'] = new_recommend_num_spec2
            abnormal_fix_log['new_recommend_num_spec3'] = new_recommend_num_spec3
            abnormal_fix_log['recommend_diff1'] = recommend_diff1
            abnormal_fix_log['recommend_diff2'] = recommend_diff2
            abnormal_fix_log['recommend_diff3'] = recommend_diff3
            abnormal_fix_log['real_order_min'] = real_order_min
            abnormal_fix_log['real_order_max'] = real_order_max
        
        if spec_order_unit == '大单位订货':
            hood_order_type = '果蔬保鲜大单位订货'
            hood_flag = 'normal'
            recommend_num_spec4 = self.spec(x, base_recommend1, transfer_dic, order_unit_code, hood_flag)
            new_recommend_num_spec = recommend_num_spec4
            hood_sign = 'True'
        elif spec_order_unit == '小单位订货':
            hood_order_type = '果蔬保鲜小单位订货'
            hood_flag = 'normal'
            recommend_num_spec5 = self.spec(x, base_recommend1, transfer_dic, order_unit_code, hood_flag)
            new_recommend_num_spec = recommend_num_spec5
            hood_sign = 'True'
        else:
            hood_order_type = '无订货单位'
        

        # 日志填充
        im_log['old_recommend_num'] = recommend_num
        im_log['recent_order_forbid_date_cnt'] = recent_order_forbid_date_cnt
        im_log['recommend_num_with_tran'] = recommend_base
        im_log['new_recommend_num_tmp'] = new_recommend_num
        im_log['new_recommend_num'] = new_recommend_num_spec
        if float(x["if_clutter"]) == 1:            
            im_log['new_recommend_num'] = recommend_num
        im_log['new_beginning_inventory'] = new_begin_inventory
        im_log['method_reson'] = method_reason
        im_log['hood_sign'] = hood_sign
        im_log['hood_flag'] = hood_flag
        im_log['avg_hight_dailysales'] = avg_hight_dailysales
        im_log['avg_low_dailysales'] = avg_low_dailysales
        im_log['max_qty'] = max_qty
        im_log['open_num_today'] = open_num_today
        im_log['date_type_list'] = date_type_list
        im_log['new_target_inventory'] = new_target_inventory
        im_log['today_out'] = today_out
        im_log['tommorrow_out'] = tommorrow_out
        im_log['order_base'] = order_base
        im_log['min_cot'] = min_cot
        im_log['max_cot'] = max_cot
        im_log['data_flag'] = data_flag
        im_log['sale_date_sale'] = sale_date_sale
        im_log['calc_date_sale'] = calc_date_sale
        im_log['tomorrow_sale'] = tomorrow_sale
        im_log['after_tomorrow_sale'] = after_tomorrow_sale
        im_log['yesterday_sale'] = yesterday_sale
        im_log['sales_volume'] = sales_volume
        im_log['calc_date_sale_log'] = calc_date_sale_log
        im_log['safe_min_cot'] = x['safe_min_cot']
        im_log['safe_max_cot'] = x['safe_max_cot']
        im_log['special_material_dosage_json'] = x['special_material_dosage_json']
        im_log['abnormal_fix_log'] = abnormal_fix_log
        im_log['learning_humanity_log'] = learning_humanity_log
        im_log['hood_order_type'] = hood_order_type
        im_log['new_hood_type_low_apply'] = new_hood_type_low_apply  # 新增日志指标
        im_log['recommend_base_old_recoder'] = recommend_base_old_recoder  # 新增类型

        im_log['order_real_rate'] = x['order_real_rate']
        im_log['order_date_real_order'] = x['order_date_real_order']
        im_log['order_real_json'] = x['order_real_json']
        im_log['inventory_y'] = x['inventory_y']
        im_log['base_recommend1'] = base_recommend1
        im_log['base_recommend_count'] = base_recommend_count
        im_log['his_recommend']=x['his_recommend']
        im_log['his_recommend_count']=x['his_recommend_count']  
        im_data["hood"] = im_log

        x["calc_log"] = json.dumps(im_data)
        err_data["hood"] = err_log
        x["err_log"] = json.dumps(err_data)

        return x[["calc_log", "err_log"]]


        
class strategyHoodShort(strategyBase):
    def __init__(self, ds):
        super(strategyHoodShort, self).__init__(ds)
        self.ds = ds

    def calDeltaDate(self, ds, delta):
        # 销售日=订货日+leading time+1(晚上到货)；如果leading time ==0,则默认为1
        strTime = datetime.datetime.strptime(str(ds), "%Y%m%d")
        saledate = strTime + datetime.timedelta(days=delta)
        new_ds = saledate.strftime("%Y%m%d")
        return new_ds

    def fixData(self, x):
        err_log = {}
        im_data = json.loads(x["calc_log"])
        spec_status = im_data["rslt_spec"]["status"]

        if (len(x["spec"]) == 2 or len(x["bom"]) == 2 or spec_status == 1)and float(x["if_clutter"]) != 1:
            err_log["status"] = 1
            err_log["spec"] = x["spec"]
            err_log["bom"] = x["bom"]
            status = 1
        else:
            status = 0
        return status, err_log

    def spec(self, x, new_recommend_num,transfer_dic,order_unit_code,hood_flag):
        order_result = float(new_recommend_num)
        unit_denominator = float(transfer_dic['unit_denominator']) if 'unit_denominator' in transfer_dic else 1.0
        unit_molecule = float(transfer_dic['unit_molecule']) if 'unit_molecule' in transfer_dic else 1.0
        round_unit_code = x['round_unit_code']
        round_safe = float(x['round_safe'])
        round_threshold = float(x['round_threshold'])

        order_result_with_spec = (order_result * unit_denominator) / unit_molecule


        #### 空值处理
        #### 增加逻辑 二舍三入
        try:
            order_result_with_spec_floor = math.floor(order_result_with_spec)
        except Exception:
            order_result_with_spec_floor = 0

        order_result_with_spec_dec = round(order_result_with_spec - order_result_with_spec_floor, 2)
        
        if x['material_code'] in ('4016895','4032828','4700095','4732881','1002112','4003303') or hood_flag == 'min':
            order_result_with_spec = math.ceil(order_result_with_spec)
        else:
            if order_result_with_spec_dec < 0.3:
                order_result_with_spec = order_result_with_spec_floor
            else:
                order_result_with_spec = math.ceil(order_result_with_spec)


        #处理订货数按门店期望适配更高规格标准，10包=1件，当订货数达到阈值，定10包
        order_round = order_result_with_spec / round_safe
        order_round_floor = math.floor(order_round)
        order_round_dec = round(order_round - order_round_floor, 2)
        old_order_result_with_spec = 0
        if round_unit_code == order_unit_code and order_round_dec > round_threshold:
            old_order_result_with_spec = order_result_with_spec
            order_result_with_spec = math.ceil(order_round) * round_safe

        return order_result_with_spec

    def countDateSale(self,x,date,yesterday):
        bizDate = datetime.datetime.strptime(str(date), "%Y%m%d")
        dtommorrow = bizDate + datetime.timedelta(days=1)
        tommorrow = dtommorrow.strftime("%Y%m%d")
        dtyesterday = datetime.datetime.strptime(str(yesterday), "%Y%m%d")
        dttoday = dtyesterday + datetime.timedelta(days=1)
        today = dttoday.strftime("%Y%m%d")
        date_type_list = json.loads(x['date_type_list']) # 日期类型
        yesterday_out = x['open_num_today']  # 昨天销量
        avg_hight_dailysales = x['avg_hight_dailysales']
        avg_low_dailysales = x['avg_low_dailysales']
        json_fc_list = json.loads(x["fc_list"]) 
        fc_list = json.loads(json_fc_list[date]) if date in json_fc_list else {"fc_table":0.0}
        fc_table = float(fc_list['fc_table']) if fc_list['fc_table']==fc_list['fc_table'] else 0.0
        json_special_material_dosage = json.loads(x["special_material_dosage_json"])
        tab_num = float(json_special_material_dosage['tab_num']) if 'tab_num' in json_special_material_dosage else 0.0
        material_dosage = float(json_special_material_dosage['material_dosage']) if 'material_dosage' in json_special_material_dosage else 0.0
        dosage_unit_code = json_special_material_dosage['dosage_unit_code'] if 'dosage_unit_code' in json_special_material_dosage else 'X1X'
        date_flag = json.loads(date_type_list[date]) if date in date_type_list else [1,1]
        yesterday_flag = json.loads(date_type_list[yesterday]) if yesterday in date_type_list else [1,1]
        tommorrow_flag = json.loads(date_type_list[tommorrow]) if tommorrow in date_type_list else [1,1]
        today_flag = json.loads(date_type_list[today]) if today in date_type_list else [1,1]
        max_sales = x['max_sales']
        low_hist_sales = x['low_hist_sales']

        if str(date_flag[1]) == '1':
            try:
                fore = json.loads(json.loads(x['fc_list'])[date])['forecast_qty']
            except:
                fore = avg_hight_dailysales
            date_sale = fore
        elif str(date_flag[0]) == '1' and str(date_flag[1]) == '0':
            date_sale = avg_hight_dailysales if avg_hight_dailysales > max_sales else max_sales
        elif str(date_flag[0]) == '0':
            date_sale = avg_low_dailysales if avg_low_dailysales > low_hist_sales else low_hist_sales

        #增加特殊品用量
        special_material_dosage_num = fc_table / tab_num * material_dosage if dosage_unit_code == x['material_base_unit_code'] else 0.0
        date_sale += special_material_dosage_num
        return date_sale
    def deal_log(self,x):
        im_data = json.loads(x["calc_log"])
        logistic = json.loads(x['logistic'])
        leading_time = im_data['fc_inv']['leading_time'] if 'leading_time' in im_data['fc_inv'] else 1
        recent_order_forbid_date_cnt = im_data["tgt_inv"]["recent_order_forbid_date_cnt"] if 'recent_order_forbid_date_cnt' in im_data['tgt_inv'] else 1
        yesterday = self.calDeltaDate(self.ds, -1)
        calc_date = self.calDeltaDate(self.ds, 0)
        tomorrow = self.calDeltaDate(self.ds, 1)
        after_tomorrow = self.calDeltaDate(self.ds, 2)
        calc_date_4 = self.calDeltaDate(self.ds, 3)
        calc_date_5 = self.calDeltaDate(self.ds, 4)
        calc_date_6 = self.calDeltaDate(self.ds, 5)
        calc_date_7 = self.calDeltaDate(self.ds, 6)
        
        #计算是否当天到当天用 1016 海南仓限定
        is_deal_busi_day = x["is_deal_busi_day"]
        day_nums = int(x["day_nums"])
        if is_deal_busi_day == '是':
            leading_time_new = leading_time + day_nums
        else:
            leading_time_new = leading_time + 1

        sale_date = self.calDeltaDate(self.ds, leading_time_new)

        yesterday_sale = self.countDateSale(x,yesterday,yesterday)
        calc_date_sale = self.countDateSale(x,calc_date,yesterday)
        tomorrow_sale = self.countDateSale(x,tomorrow,yesterday)
        after_tomorrow_sale = self.countDateSale(x,after_tomorrow,yesterday)
        calc_date_4_sale = self.countDateSale(x,calc_date_4,yesterday)
        calc_date_5_sale = self.countDateSale(x,calc_date_5,yesterday)
        calc_date_6_sale = self.countDateSale(x,calc_date_6,yesterday)
        calc_date_7_sale = self.countDateSale(x,calc_date_7,yesterday)
        sale_date_sale = 0.001
        for i in range(0,recent_order_forbid_date_cnt):
            sale_date_tmp = self.calDeltaDate(sale_date, i)
            sale_date_sale_tmp = self.countDateSale(x,sale_date_tmp,yesterday)
            sale_date_sale += sale_date_sale_tmp
        return calc_date_sale,yesterday_sale,tomorrow_sale,after_tomorrow_sale,sale_date_sale,calc_date_4_sale,calc_date_5_sale,calc_date_6_sale,calc_date_7_sale

    def run(self, x):
        # print("进行兜底",x["store_code"])
        status, err_log = self.fixData(x)
        im_log = {}
        hood_sign = False
        method_reason = "没有进行兜底修正"
        new_recommend_num = 0
        new_recommend_num_spec = 0

        im_data = json.loads(x["calc_log"])
        err_data = json.loads(x["err_log"])

        fc_inv = im_data['fc_inv']
        tgt_inv = im_data['tgt_inv']
        deduct = im_data['deduct']
        trans_inventory = fc_inv['trans_inventory']
        fc_list = fc_inv['fc_list']
        divides = im_data['tgt_inv']['divides'] if 'divides' in im_data['tgt_inv'] else 'N'
        trans_inventory_today = float(trans_inventory[self.ds][
            'unsigned_inventory']) if self.ds in trans_inventory and 'unsigned_inventory' in trans_inventory[
            self.ds] else 0
        trans_inventory_all = fc_inv["trans_inventory_all"] if 'trans_inventory_all' in fc_inv else 0
        recent_order_forbid_date_cnt = tgt_inv["recent_order_forbid_date_cnt"] if "recent_order_forbid_date_cnt" in tgt_inv else 1
        real_inventory = builtins.max(im_data['real_inventory'], 0) if 'real_inventory' in im_data else 0
        inventory = float(x["inventory"])
        order_base = builtins.max(deduct['deduct'], 0) if 'deduct' in deduct else 0
        recommend_num = im_data["rslt_spec"]["order_result_with_spec"]
        order_unit_code = im_data["rslt_spec"]["order_unit_code"]
        transfer_dic = im_data["rslt_spec"]["transfer_dic"]
        unit_denominator = float(transfer_dic['unit_denominator']) if 'unit_denominator' in transfer_dic else 1.0
        unit_molecule = float(transfer_dic['unit_molecule']) if 'unit_molecule' in transfer_dic else 1.0
        recent_order_forbid_date_cnt = im_data["tgt_inv"]["recent_order_forbid_date_cnt"] if 'recent_order_forbid_date_cnt' in im_data['tgt_inv'] else 0
        logistic = json.loads(x['logistic'])
        leading_time = im_data['fc_inv']['leading_time'] if 'leading_time' in im_data['fc_inv'] else 1
        avg_hight_dailysales = x['avg_hight_dailysales']
        avg_low_dailysales = x['avg_low_dailysales']
        max_target_inventory = x['max_target_inventory'] if 'max_target_inventory' in x and x[
            'max_target_inventory'] != -1 or recent_order_forbid_date_cnt > 1 else 9999
        min_target_inventory = x['min_target_inventory'] if 'min_target_inventory' in x and x[
            'min_target_inventory'] != -1 else 0
        max_qty = x['max_qty']
        max_30_in = json.loads(x['max_30_in'])
        recommend_abnormal_flag = x['recommend_abnormal_flag']
        recommend_diff_json = json.loads(x['recommend_diff'])
        learning_about_humanity = json.loads(x['learning_about_humanity'])
        order_real_rate = json.loads(x['order_real_rate'])
        order_date_real_order = json.loads(x['order_date_real_order'])
        open_num_today = x['open_num_today']  # 昨天销量
        date_type_list = json.loads(x['date_type_list']) # 日期类型
        recommend_list = json.loads(x['recommend_list']) # 近几天开货量
        sale_out_list = json.loads(x['sale_out_list']) # 近几天销量
        json_fc_list = json.loads(x["fc_list"]) if x['fc_list'] == x['fc_list'] else {}
        material_code = x['material_code']
        json_ti = json.loads(x["trans_inventory"])

        calc_date_sale,yesterday_sale,tomorrow_sale,after_tomorrow_sale,sale_date_sale,calc_date_4_sale,calc_date_5_sale,calc_date_6_sale,calc_date_7_sale = self.deal_log(x)
        calc_date_sale_log = {}
        calc_date_sale_log["calc_date_1_sale"] = calc_date_sale
        calc_date_sale_log["calc_date_2_sale"] = tomorrow_sale
        calc_date_sale_log["calc_date_3_sale"] = after_tomorrow_sale
        calc_date_sale_log["calc_date_4_sale"] = calc_date_4_sale
        calc_date_sale_log["calc_date_5_sale"] = calc_date_5_sale
        calc_date_sale_log["calc_date_6_sale"] = calc_date_6_sale
        calc_date_sale_log["calc_date_7_sale"] = calc_date_7_sale
        t_4_date = self.calDeltaDate(self.ds, -4)
        t_3_date = self.calDeltaDate(self.ds, -3)
        t_2_date = self.calDeltaDate(self.ds, -2)
        t_1_date = self.calDeltaDate(self.ds, -1)

        t_4_num =  float(recommend_list[t_4_date]) if t_4_date in recommend_list else 0
        t_3_num =  float(recommend_list[t_3_date]) if t_3_date in recommend_list else 0
        t_2_num =  float(recommend_list[t_2_date]) if t_2_date in recommend_list else 0
        t_2_sale =  float(sale_out_list[t_2_date]) if t_2_date in sale_out_list else 0
        t_1_sale =  float(sale_out_list[t_1_date]) if t_1_date in sale_out_list else 0

        if t_4_num == 0.0:
            t_2_sale = 0
        if t_3_num == 0.0:
            open_num_today = 0        

        recommend_base = recommend_num / float(unit_denominator) * float(unit_molecule)

        if len(x["spec"]) == 2 or len(x["bom"]) == 2 or status == 1 or status == 2 or len(date_type_list) == 0 or avg_hight_dailysales == 0.1 or avg_low_dailysales == 0.1:
            # 除两款鲜切肉，其余暂时不走兜底
            im_log['recent_order_forbid_date_cnt'] = recent_order_forbid_date_cnt
            im_log['old_recommend_num'] = recommend_num
            im_log['recommend_num_with_tran'] = recommend_base
            im_log['new_recommend_num_tmp'] = recommend_num
            im_log['new_recommend_num'] = recommend_num
            if float(x["if_clutter"]) == 1:            
                im_log['new_recommend_num'] = recommend_num
            im_log['method_reson'] = method_reason
            im_log['hood_sign'] = hood_sign
            im_log['avg_hight_dailysales'] = avg_hight_dailysales
            im_log['avg_low_dailysales'] = avg_low_dailysales
            im_log['new_beginning_inventory'] = 0
            im_log['max_qty'] = max_qty
            im_log['open_num_today'] = open_num_today
            im_log['date_type_list'] = date_type_list
            im_log['beginning_inventory'] = 0
            im_log['real_inventory'] = 0
            im_log['trans_inventory_today'] = trans_inventory_today
            im_log['sale_date_sale'] = sale_date_sale
            im_log['calc_date_sale'] = calc_date_sale
            im_log['tomorrow_sale'] = tomorrow_sale
            im_log['after_tomorrow_sale'] = after_tomorrow_sale
            im_log['yesterday_sale'] = yesterday_sale
            im_log['calc_date_sale_log'] = calc_date_sale_log
            im_log['special_material_dosage_json'] = x['special_material_dosage_json']
            im_data["hood"] = im_log
            x["calc_log"] = json.dumps(im_data)
            err_data["hood"] = err_log
            x["err_log"] = json.dumps(err_data)
            return x[["calc_log", "err_log"]]
       

        today = self.calDeltaDate(self.ds, 0)
        yesterday = self.calDeltaDate(self.ds, -1)
        tomorrow = self.calDeltaDate(self.ds, 1)
        after_tomorrow = self.calDeltaDate(self.ds, 2)

        #计算是否当天到当天用 1016 海南仓限定
        is_deal_busi_day = x["is_deal_busi_day"]
        day_nums = int(x["day_nums"])
        if is_deal_busi_day == '是':
            leading_time_new = leading_time + day_nums
        else:
            leading_time_new = leading_time + 1
        sale_date = self.calDeltaDate(self.ds, leading_time_new)
        sale_date_1 = self.calDeltaDate(self.ds, leading_time_new + 1)
        sale_date_flag = json.loads(date_type_list[sale_date]) if sale_date in date_type_list else [1,1]
        sale_date_1_flag = json.loads(date_type_list[sale_date_1]) if sale_date_1 in date_type_list else [1,1]
        #判断销售日是工作日还是非工作日
        data_flag = '非工作日' if str(sale_date_flag[0]) == '1' or str(sale_date_flag[1]) == '1' or str(sale_date_1_flag[0]) == '1' or str(sale_date_1_flag[1]) == '1' else '工作日'
        order_real_rate_num = float(order_real_rate[data_flag]) if data_flag in order_real_rate and data_flag in order_date_real_order else 0.0
        order_date_real_order_num = float(order_date_real_order[data_flag]) if data_flag in order_real_rate and data_flag in order_date_real_order else 0.0
        fc_list = json.loads(json_fc_list[sale_date]) if sale_date in json_fc_list else {"forecast_qty":0, "new_std":0,"divides":"N","claim_loss_ratio":0.0}
        forecast_qty = float(fc_list["forecast_qty"])
        trans_inventory_today = float(json_ti[today][
                "unsigned_inventory"]) if today in json_ti and "unsigned_inventory" in json_ti[
                today] else 0
        today_out = self.countDateSale(x,today,yesterday)
        tommorrow_out = self.countDateSale(x,tomorrow,yesterday)
        #目标库存=实时库存+今日到货-max(昨日销量，今日参考日均销）-max(昨日销量，明日参考日均销）+建议基本单位开货量
        new_begin_inventory = max(inventory,0)
        trans_inventory_all = 0
        for i in range(-7,leading_time_new):
            str_biz_date = self.calDeltaDate(self.ds,i)
            biz_date_sale = self.countDateSale(x,str_biz_date,yesterday) if i >= 0 else 0
            trans_inventory = float(json_ti[str_biz_date][
                "unsigned_inventory"]) if str_biz_date in json_ti and "unsigned_inventory" in json_ti[
                str_biz_date] else 0
            trans_inventory_all += trans_inventory
            new_begin_inventory -= biz_date_sale
            new_begin_inventory = max(new_begin_inventory,0) + trans_inventory
        new_target_inventory = new_begin_inventory + recommend_base

        min_cot,max_cot,sales_volume = 0,0,0
        sale_date_volume = sale_date
        for i in range(0,recent_order_forbid_date_cnt):
            out = self.countDateSale(x,sale_date_volume,yesterday)
            sales_volume += out
            sale_date_volume = self.calDeltaDate(sale_date_volume, 1)
        if material_code in ('4016895','4032828','4700095','4732881','1002112','4003303','4001184','4001249','1000649','4046282'):
            min_cot,max_cot = 1.0,1.2
        elif material_code in ('1012399','1000198','4000629','4700046','1000154','4025029','1012397','4026382','4700060','4701371','4000353','1013148','4043451'):
            min_cot,max_cot = 1.6,2.0
        elif material_code in ('3001899','1000649','4016895','4700095','1002112','4003303') or '净' in x["material_name"] or '去皮' in x["material_name"]:
            min_cot,max_cot = 1.0,1.0
        elif x["route_categories"] in ('冷藏','常温'):
            min_cot,max_cot = 1.6,2.0
        else :
            min_cot,max_cot = 1.4,1.8
        #当系数有附值时，采用海豹配置的赋值
        if float(x['safe_min_cot']) == -1 or float(x['safe_max_cot'])== -1:
            pass 
        else:
            min_cot = float(x['safe_min_cot'])
            max_cot = float(x['safe_max_cot'])
        #判断订货方式
        if order_real_rate_num > 0.5:
            recommend_base = order_date_real_order_num
            hood_order_type = '常用订货量'
            hood_flag = 'normal'
            if trans_inventory_today > 2 * avg_hight_dailysales and trans_inventory_today > 2 * forecast_qty:
                recommend_base = 0
                hood_order_type = '昨日囤货'
        #鲜切羊肉 按预测开
        elif material_code in ('4034009'):
            recommend_base = forecast_qty
            hood_order_type = '鲜切肉'
            hood_flag = 'min'
        elif float(x["inventory_y"]) == 1 :
            hood_order_type = '库存可信'
            # 增加阈值判定标识，标记是被最大/最小拦住，透传到规格转换
            hood_flag = 'normal'
            # 判断订货量是否在兜底逻辑范围区间内
            if new_target_inventory < min_cot * sales_volume:
                recommend_base += min_cot * sales_volume - new_target_inventory
                hood_flag = 'min'
                method_reason = '兜底加量'
            elif new_target_inventory > max_cot * sales_volume:
                recommend_base -= new_target_inventory - (max_cot * sales_volume) 
                hood_flag = 'max'
                method_reason = '兜底减量'
            else:
                pass 
            recommend_base = min(recommend_base,sale_date_sale)
            ####库存可信下的订货量对比昨天订货量是否是参考日均销量，如果是，今天也最低定参考日均销
            sale_date_sale_spec = (sale_date_sale * unit_denominator) / unit_molecule
            sale_date_sale_spec_base = math.ceil(sale_date_sale_spec) / unit_denominator * unit_molecule
            if trans_inventory_all == sale_date_sale_spec_base:
                recommend_base = max(recommend_base,sale_date_sale)
        else:
            recommend_base = sales_volume
            hood_order_type = '库存不可信'
            hood_flag = 'min'
            if trans_inventory_today > 2 * avg_hight_dailysales and trans_inventory_today > 2 * forecast_qty:
                recommend_base = 0
                hood_order_type = '昨日囤货'
            ####当库存不可信时，如果按正常计算不需要开货，且昨天没开，今天不开货
            elif recommend_num == 0 and trans_inventory_all == 0:
                recommend_base = 0
                hood_order_type = '正常计算不需要开货，且昨天没开'
            else:
                pass
        #学习订货水平高的门店的周转水平,优秀门店维持的周转比最小目标大，比最大目标小
        learning_humanity_log = {}
        if data_flag in learning_about_humanity :
            learning_flag = 'false'
            learning_cot = float(learning_about_humanity[data_flag])
            learning_humanity_log['learning_flag'] = learning_flag
            learning_humanity_log['learning_cot'] = learning_cot
            learning_humanity_log['learning_about_humanity_json'] = learning_about_humanity
            if learning_cot > min_cot and learning_cot < max_cot and new_target_inventory > learning_cot * sales_volume:
                order_base_learning_before = float(recommend_base)
                order_base_learning_before = builtins.max(0,order_base_learning_before)
                recommend_base = (learning_cot * sales_volume) - new_begin_inventory
                learning_flag = 'true'
                method_reason = '学习门店周转水平'
                recommend_learning_before = self.spec(x, order_base_learning_before,transfer_dic,order_unit_code,hood_flag)

                learning_humanity_log['learning_flag'] = learning_flag
                learning_humanity_log['order_base_learning_before'] = order_base_learning_before
                learning_humanity_log['recommend_learning_before'] = recommend_learning_before

        hood_sign = True
        recommend_base = max(0,recommend_base)
        new_recommend_num_spec = self.spec(x,recommend_base,transfer_dic,order_unit_code,hood_flag)
        #异常值修正逻辑
        abnormal_fix_log = {}
        if recommend_abnormal_flag == '1' and recent_order_forbid_date_cnt == 1:
            abnormal_fix = 'true'
            #修正值，1.昨日偏差，2.近期平均偏差，3.平均偏差和订货量20%取小
            recommend_diff1 = float(recommend_diff_json[yesterday]) if yesterday in recommend_diff_json else 0
            recommend_diff_max,recommend_diff_min,recommend_diff = 0,0,0
            n = 0
            for i in range(-7,0):
                recommend_diff_date = self.calDeltaDate(self.ds, i)
                recommend_diff_sinple = recommend_diff_json[recommend_diff_date] if recommend_diff_date in recommend_diff_json else 0
                recommend_diff+=recommend_diff_sinple
                recommend_diff_max = recommend_diff_sinple if recommend_diff_sinple > recommend_diff_max else recommend_diff_max
                recommend_diff_min = recommend_diff_sinple if recommend_diff_sinple < recommend_diff_min else recommend_diff_min
                n+=1
            recommend_diff2 = (recommend_diff - recommend_diff_max - recommend_diff_min) / (n-2) if n > 2 else recommend_diff1
            recommend_diff3 = 0 - min(abs(recommend_diff2),recommend_base * 0.2) if recommend_diff2 < 0 else min(recommend_diff2,recommend_base * 0.2)
            #近期最大最小订货量
            real_order_max,real_order_min = 0,0
            for i in range(-30,0):
                real_order_date = self.calDeltaDate(self.ds, i)
                real_order_sinple = max_30_in[real_order_date] if real_order_date in max_30_in else 0
                real_order_max = real_order_sinple if real_order_sinple > real_order_max else real_order_max
                real_order_min = real_order_sinple if real_order_sinple < real_order_min else real_order_min
            #修正订货数
            new_order_base = (new_recommend_num_spec  * unit_molecule) / unit_denominator
            new_order_base1  = min(max(new_order_base + recommend_diff1,real_order_min),real_order_max)
            new_order_base2  = min(max(new_order_base + recommend_diff2,real_order_min),real_order_max)
            new_order_base3  = min(max(new_order_base + recommend_diff3,real_order_min),real_order_max)
            new_recommend_num_spec1 = self.spec(x, new_order_base1,transfer_dic,order_unit_code,hood_flag)
            new_recommend_num_spec2 = self.spec(x, new_order_base2,transfer_dic,order_unit_code,hood_flag)
            new_recommend_num_spec3 = self.spec(x, new_order_base3,transfer_dic,order_unit_code,hood_flag)
            #用第一种修正方式下单
            new_recommend_num_spec_old = new_recommend_num_spec
            new_recommend_num_spec = new_recommend_num_spec1
            #修正日志
            abnormal_fix_log['max_30_in'] = max_30_in
            abnormal_fix_log['recommend_abnormal_flag'] = recommend_abnormal_flag
            abnormal_fix_log['recommend_diff_json'] = recommend_diff_json
            abnormal_fix_log['abnormal_fix'] = abnormal_fix
            abnormal_fix_log['new_recommend_num_spec_old'] = new_recommend_num_spec_old
            abnormal_fix_log['new_recommend_num_spec2'] = new_recommend_num_spec2
            abnormal_fix_log['new_recommend_num_spec3'] = new_recommend_num_spec3
            abnormal_fix_log['recommend_diff1'] = recommend_diff1
            abnormal_fix_log['recommend_diff2'] = recommend_diff2
            abnormal_fix_log['recommend_diff3'] = recommend_diff3
            abnormal_fix_log['real_order_min'] = real_order_min
            abnormal_fix_log['real_order_max'] = real_order_max
        
        # 日志填充
        im_log['old_recommend_num'] = recommend_num
        im_log['recent_order_forbid_date_cnt'] = recent_order_forbid_date_cnt
        im_log['recommend_num_with_tran'] = recommend_base
        im_log['new_recommend_num_tmp'] = new_recommend_num
        im_log['new_recommend_num'] = new_recommend_num_spec
        if float(x["if_clutter"]) == 1:            
            im_log['new_recommend_num'] = recommend_num
        im_log['new_beginning_inventory'] = new_begin_inventory
        im_log['method_reson'] = method_reason
        im_log['hood_sign'] = hood_sign
        im_log['hood_flag'] = hood_flag
        im_log['avg_hight_dailysales'] = avg_hight_dailysales
        im_log['avg_low_dailysales'] = avg_low_dailysales
        im_log['max_qty'] = max_qty
        im_log['open_num_today'] = open_num_today
        im_log['date_type_list'] = date_type_list
        im_log['new_target_inventory'] = new_target_inventory
        im_log['today_out'] = today_out
        im_log['tommorrow_out'] = tommorrow_out
        im_log['order_base'] = order_base
        im_log['min_cot'] = min_cot 
        im_log['max_cot'] = max_cot 
        im_log['data_flag'] = data_flag
        im_log['sale_date_sale'] = sale_date_sale
        im_log['calc_date_sale'] = calc_date_sale
        im_log['tomorrow_sale'] = tomorrow_sale
        im_log['after_tomorrow_sale'] = after_tomorrow_sale
        im_log['yesterday_sale'] = yesterday_sale
        im_log['sales_volume'] = sales_volume
        im_log['calc_date_sale_log'] = calc_date_sale_log
        im_log['safe_min_cot'] = x['safe_min_cot']
        im_log['safe_max_cot'] = x['safe_max_cot']
        im_log['special_material_dosage_json'] = x['special_material_dosage_json']
        im_log['abnormal_fix_log'] = abnormal_fix_log 
        im_log['learning_humanity_log'] = learning_humanity_log
        im_log['hood_order_type'] = hood_order_type
        im_log['order_real_rate'] = x['order_real_rate']
        im_log['order_date_real_order'] = x['order_date_real_order']
        im_log['order_real_json'] = x['order_real_json']
        im_log['inventory_y'] = x['inventory_y']
        im_data["hood"] = im_log

        x["calc_log"] = json.dumps(im_data)
        err_data["hood"] = err_log
        x["err_log"] = json.dumps(err_data)

        return x[["calc_log", "err_log"]]



# 订货锅底兜底策略
class strategyHoodPrimers(strategyBase):
    def __init__(self, ds):
        super(strategyHoodPrimers, self).__init__(ds)
        self.ds = ds

    def method_1(self, recent_order_forbid_date_cnt,sale_date_sale,forecast_inventory):
        '''
        通用情况：期初库存<1.6参考日均销===兜底至 2倍参考日均销
        存在不可开货日时，有1天，则阈值各增加1，变成2.6*参考日均销，3*参考日均销。每多一天不可开货日，增加1天阈值
        '''
        new_order_base = ((1+recent_order_forbid_date_cnt) * sale_date_sale) - forecast_inventory
        hood_flag = 'min'
        hood_sign = True
        method_reason = '通用兜底修正'
        return new_order_base,hood_flag,hood_sign,method_reason

    def method_2(self,sale_date_sale,forecast_inventory,primers_hood_json,transfer_dic):
        '''
        库存正常情况下（期初库存（高低峰替换预测计算消耗计算的期初）不包含开货量，期初天数（期初库存/参考销量）0.67-2.5天），高低峰销量替换为新的订货量，向上取整订货
        库存偏少的情况下，（期初0-0.67天，每0.33（配置）天加1规格，最多加3规格，同时也封顶1.5（这个看配置）*高低峰销量）高低峰销量+n规格替换为新的目标库存，取整订货
        库存比较高的情况下（2.5天(含）以上每0.5（看配置）天减1个规格订货量）高低峰销量-n规格替换为新的目标库存，取整订货
        '''
        strategy_branch = primers_hood_json["strategy_branch"] if "strategy_branch" in primers_hood_json else '默认'
        is_parameter = primers_hood_json["is_parameter"] if "is_parameter" in primers_hood_json else '否'
        inv_normal_min_zz = float(primers_hood_json["inv_normal_min_zz"]) if "inv_normal_min_zz" in primers_hood_json else 0.0
        inv_normal_max_zz = float(primers_hood_json["inv_normal_max_zz"]) if "inv_normal_max_zz" in primers_hood_json else 0.0
        inv_high_grade = float(primers_hood_json["inv_high_grade"]) if "inv_high_grade" in primers_hood_json else 0.0
        inv_high_num = float(primers_hood_json["inv_high_num"]) if "inv_high_num" in primers_hood_json else 0.0
        inv_low_grade = float(primers_hood_json["inv_low_grade"]) if "inv_low_grade" in primers_hood_json else 0.0
        inv_low_num = float(primers_hood_json["inv_low_num"]) if "inv_low_num" in primers_hood_json else 0.0
        unit_denominator = float(transfer_dic['unit_denominator']) if 'unit_denominator' in transfer_dic else 1.0
        unit_molecule = float(transfer_dic['unit_molecule']) if 'unit_molecule' in transfer_dic else 1.0
        turn_day = forecast_inventory / sale_date_sale
        if turn_day > inv_normal_max_zz:
            spec_nums = 0 - math.floor((turn_day - inv_normal_max_zz) / inv_high_grade)
        elif turn_day < inv_normal_min_zz:
            spec_nums = math.ceil((inv_normal_min_zz - turn_day) / inv_low_grade)
            spec_nums = spec_nums if spec_nums <= 3 else 3
        else :
            spec_nums = 0
        add_order_base = spec_nums * unit_molecule / unit_denominator
        hood_flag = 'min'
        hood_sign = True
        method_reason = '日配订货修正'
        return add_order_base,hood_flag,hood_sign,method_reason

    def method_3(self,forecast_inventory,order_base,sale_date_sale,recommend_num,transfer_dic):
        '''
        1.5<（期初+订货）/高低峰销量<1.8,且订货=0，补一规格
        '''
        unit_denominator = float(transfer_dic['unit_denominator']) if 'unit_denominator' in transfer_dic else 1.0
        unit_molecule = float(transfer_dic['unit_molecule']) if 'unit_molecule' in transfer_dic else 1.0
        new_order_base = 0
        hood_sign = False
        method_reason = '期初周转低未修正'
        if (forecast_inventory + order_base) < 1.8 * sale_date_sale and recommend_num == 0:
            new_order_base = unit_molecule / unit_denominator
            hood_sign = True
            method_reason = '期初周转低修正'
        return new_order_base,hood_sign,method_reason

    def method_4(self,forecast_inventory,sale_date_sale,unit_denominator,unit_molecule,recommend_num,transfer_dic):
        '''
        策略订货为0的情况下，用高低峰替换销量计算期初，期初库存不足一规格，且期初库存/高低峰销量<3时，订1规格
        '''
        unit_denominator = float(transfer_dic['unit_denominator']) if 'unit_denominator' in transfer_dic else 1.0
        unit_molecule = float(transfer_dic['unit_molecule']) if 'unit_molecule' in transfer_dic else 1.0
        new_order_base = 0
        hood_sign = False
        method_reason = '期初不足整规格未修正'
        if forecast_inventory < (1 / float(unit_denominator) * float(unit_molecule)) and forecast_inventory / sale_date_sale < 3 and recommend_num == 0:
            new_order_base = unit_molecule / unit_denominator
            hood_sign = True
            method_reason = '期初不足整规格修正'
        return new_order_base,hood_sign,method_reason
    
    def method_5(self,real_inventory,trans_inventory_all,transfer_dic):
        '''
        实时库存+在途库存=0,则订货一规格。（加麻加辣是50包，已配置整规格订货），实时库存+在途库存>=0,不订货
        '''
        unit_denominator = float(transfer_dic['unit_denominator']) if 'unit_denominator' in transfer_dic else 1.0
        unit_molecule = float(transfer_dic['unit_molecule']) if 'unit_molecule' in transfer_dic else 1.0
        new_order_base = 0
        hood_sign = True
        hood_flag = 'min'
        method_reason = '口味物料修正'
        if real_inventory + trans_inventory_all <= 0:
            new_order_base = unit_molecule / unit_denominator
        return new_order_base,hood_flag,hood_sign,method_reason

    def method_6(self,x,forecast_inventory,order_base,sale_date_sale,recommend_num,transfer_dic,order_unit_code):
        '''
        清油无渣底料：用高低峰替换销量计算期初，（期初+订货）/高低峰销量<2.5不干预。>2.5的情况:
        ①订1件，期初+订货>25KG,则1改为0    
        ②订2件，订货改为1件
        ③订3件及以上，高低峰销量替换为新的订货量，取整订货。
        '''
        hood_sign = False
        hood_flag = 'min'
        method_reason = '清油无渣未修正'
        new_recommend_num = recommend_num
        if (forecast_inventory + order_base) / sale_date_sale > 2.5:
            if recommend_num == 1 and (forecast_inventory + order_base) > 25:
                new_recommend_num = 0
            elif recommend_num == 2 :
                new_recommend_num = 1
            elif recommend_num >= 3 :
                new_recommend_num = self.spec(x,sale_date_sale,transfer_dic,order_unit_code,hood_flag)
            else :
                new_recommend_num = recommend_num
            hood_sign = True
            method_reason = '清油无渣修正'
        return new_recommend_num,hood_sign,method_reason

    def calDeltaDate(self, ds, delta):
        # 销售日=订货日+leading time+1(晚上到货)；如果leading time ==0,则默认为1
        strTime = datetime.datetime.strptime(str(ds), "%Y%m%d")
        saledate = strTime + datetime.timedelta(days=delta)
        new_ds = saledate.strftime("%Y%m%d")
        return new_ds

    def fixData(self, x):
        err_log = {}
        im_data = json.loads(x["calc_log"])
        spec_status = im_data["rslt_spec"]["status"]

        if (len(x["spec"]) == 2 or len(x["bom"]) == 2 or spec_status == 1)and float(x["if_clutter"]) != 1:
            err_log["status"] = 1
            err_log["spec"] = x["spec"]
            err_log["bom"] = x["bom"]
            status = 1
        else:
            status = 0
        return status, err_log

    def countDateSale(self,x,date,yesterday):
        bizDate = datetime.datetime.strptime(str(date), "%Y%m%d")
        dtommorrow = bizDate + datetime.timedelta(days=1)
        tommorrow = dtommorrow.strftime("%Y%m%d")
        dtyesterday = datetime.datetime.strptime(str(yesterday), "%Y%m%d")
        dttoday = dtyesterday + datetime.timedelta(days=1)
        today = dttoday.strftime("%Y%m%d")
        date_type_list = json.loads(x['date_type_list']) # 日期类型
        yesterday_out = x['open_num_today']  # 昨天销量
        avg_hight_dailysales = x['avg_hight_dailysales']
        avg_low_dailysales = x['avg_low_dailysales']
        date_flag = json.loads(date_type_list[date]) if date in date_type_list else [1,1]
        yesterday_flag = json.loads(date_type_list[yesterday]) if yesterday in date_type_list else [1,1]
        tommorrow_flag = json.loads(date_type_list[tommorrow]) if tommorrow in date_type_list else [1,1]
        today_flag = json.loads(date_type_list[today]) if today in date_type_list else [1,1]
        max_sales = x['max_sales']
        low_hist_sales = x['low_hist_sales']

        if str(date_flag[1]) == '1':
            try:
                fore = json.loads(json.loads(x['fc_list'])[date])['forecast_qty']
            except:
                fore = avg_hight_dailysales
            date_sale = fore
        elif str(date_flag[0]) == '1' and str(date_flag[1]) == '0':
            date_sale = avg_hight_dailysales if avg_hight_dailysales > max_sales else max_sales
        elif str(date_flag[0]) == '0':
            date_sale = avg_low_dailysales if avg_low_dailysales > low_hist_sales else low_hist_sales

        #判定是否需要废弃
        if x["material_base_unit_code"] == x["base_unit_code"] and float(x["shelf_life"]) == 1:
            date_sale = math.ceil(date_sale / float(x["open_quantity"])) * float(x["open_quantity"])
        return date_sale

    def deal_log(self,x):
        im_data = json.loads(x["calc_log"])
        logistic = json.loads(x['logistic'])
        leading_time = im_data['fc_inv']['leading_time'] if 'leading_time' in im_data['fc_inv'] else 1
        recent_order_forbid_date_cnt = im_data["tgt_inv"]["recent_order_forbid_date_cnt"] if 'recent_order_forbid_date_cnt' in im_data['tgt_inv'] else 1
        yesterday = self.calDeltaDate(self.ds, -1)
        calc_date = self.calDeltaDate(self.ds, 0)
        tomorrow = self.calDeltaDate(self.ds, 1)
        after_tomorrow = self.calDeltaDate(self.ds, 2)
        calc_date_4 = self.calDeltaDate(self.ds, 3)
        calc_date_5 = self.calDeltaDate(self.ds, 4)
        calc_date_6 = self.calDeltaDate(self.ds, 5)
        calc_date_7 = self.calDeltaDate(self.ds, 6)
        
        #计算是否当天到当天用 1016 海南仓限定
        is_deal_busi_day = x["is_deal_busi_day"]
        day_nums = int(x["day_nums"])
        if is_deal_busi_day == '是':
            leading_time_new = leading_time + day_nums
        else:
            leading_time_new = leading_time + 1
        sale_date = self.calDeltaDate(self.ds, leading_time_new)

        yesterday_sale = self.countDateSale(x,yesterday,yesterday)
        calc_date_sale = self.countDateSale(x,calc_date,yesterday)
        tomorrow_sale = self.countDateSale(x,tomorrow,yesterday)
        after_tomorrow_sale = self.countDateSale(x,after_tomorrow,yesterday)
        calc_date_4_sale = self.countDateSale(x,calc_date_4,yesterday)
        calc_date_5_sale = self.countDateSale(x,calc_date_5,yesterday)
        calc_date_6_sale = self.countDateSale(x,calc_date_6,yesterday)
        calc_date_7_sale = self.countDateSale(x,calc_date_7,yesterday)
        sale_date_sale = 0.001
        for i in range(0,recent_order_forbid_date_cnt):
            sale_date_tmp = self.calDeltaDate(sale_date, i)
            sale_date_sale_tmp = self.countDateSale(x,sale_date_tmp,yesterday)
            sale_date_sale += sale_date_sale_tmp
        return calc_date_sale,yesterday_sale,tomorrow_sale,after_tomorrow_sale,sale_date_sale,calc_date_4_sale,calc_date_5_sale,calc_date_6_sale,calc_date_7_sale

    def spec(self, x, new_recommend_num,transfer_dic,order_unit_code,hood_flag):
        order_result = float(new_recommend_num)
        unit_denominator = float(transfer_dic['unit_denominator']) if 'unit_denominator' in transfer_dic else 1.0
        unit_molecule = float(transfer_dic['unit_molecule']) if 'unit_molecule' in transfer_dic else 1.0
        round_unit_code = x['round_unit_code']
        round_safe = float(x['round_safe'])
        round_threshold = float(x['round_threshold'])

        order_result_with_spec = (order_result * unit_denominator) / unit_molecule

        try:
            order_result_with_spec_floor = math.floor(order_result_with_spec)
        except Exception:
            order_result_with_spec_floor = 0
            print(x)


        order_result_with_spec_dec = round(order_result_with_spec - order_result_with_spec_floor, 2)  
        # if hood_flag == 'min':
        #     order_result_with_spec = math.ceil(order_result_with_spec)
        # else:
        #     if order_result_with_spec_dec < 0.5:
        #         order_result_with_spec = order_result_with_spec_floor
        #     else:
        #         order_result_with_spec = math.ceil(order_result_with_spec)
        if order_result_with_spec_dec < 0.5:
            order_result_with_spec = order_result_with_spec_floor
        else:
            order_result_with_spec = math.ceil(order_result_with_spec)


        #处理订货数按门店期望适配更高规格标准，10包=1件，当订货数达到阈值，定10包
        order_round = order_result_with_spec / round_safe
        order_round_floor = math.floor(order_round)
        order_round_dec = round(order_round - order_round_floor, 2)
        old_order_result_with_spec = 0
        if round_unit_code == order_unit_code and order_round_dec > round_threshold:
            old_order_result_with_spec = order_result_with_spec
            order_result_with_spec = math.ceil(order_round) * round_safe

        return order_result_with_spec

    def run(self, x):
        status, err_log = self.fixData(x)
        im_log = {}
        im_data = json.loads(x["calc_log"])
        err_data = json.loads(x["err_log"])
        fc_inv = im_data['fc_inv']
        json_ti = json.loads(x["trans_inventory"])
        real_inventory = max(im_data['real_inventory'], 0) if 'real_inventory' in im_data else 0
        transfer_dic = im_data["rslt_spec"]["transfer_dic"]
        order_unit_code = im_data["rslt_spec"]["order_unit_code"]
        unit_denominator = float(transfer_dic['unit_denominator']) if 'unit_denominator' in transfer_dic else 1.0
        unit_molecule = float(transfer_dic['unit_molecule']) if 'unit_molecule' in transfer_dic else 1.0
        recent_order_forbid_date_cnt = im_data["tgt_inv"]["recent_order_forbid_date_cnt"] if 'recent_order_forbid_date_cnt' in im_data['tgt_inv'] else 1
        logistic = json.loads(x['logistic'])
        leading_time = im_data['fc_inv']['leading_time'] if 'leading_time' in im_data['fc_inv'] else 1
        avg_hight_dailysales = x['avg_hight_dailysales']
        avg_low_dailysales = x['avg_low_dailysales']
        yesterday_out = x['open_num_today']  # 昨天销量
        date_type_list = json.loads(x['date_type_list'])
        material_code = x['material_code']
        recommendnum = x['recommendnum']
        hecha_group = x['hecha_group']
        yesterday = self.calDeltaDate(self.ds, -1)
        
        #计算是否当天到当天用 1016 海南仓限定
        is_deal_busi_day = x["is_deal_busi_day"]
        day_nums = int(x["day_nums"])
        if is_deal_busi_day == '是':
            leading_time_new = leading_time + day_nums
        else:
            leading_time_new = leading_time + 1
        sale_date = self.calDeltaDate(self.ds, leading_time_new)
        str_sale_date = self.calDeltaDate(self.ds, leading_time_new)
        primers_hood_json = json.loads(x['primers_hood_json'])
        learning_about_humanity = json.loads(x['learning_about_humanity'])
        strategy_branch = primers_hood_json["strategy_branch"] if "strategy_branch" in primers_hood_json else '默认'
        is_parameter = primers_hood_json["is_parameter"] if "is_parameter" in primers_hood_json else '否'
        inv_normal_min_zz = primers_hood_json["inv_normal_min_zz"] if "inv_normal_min_zz" in primers_hood_json else 0.0
        inv_normal_max_zz = primers_hood_json["inv_normal_max_zz"] if "inv_normal_max_zz" in primers_hood_json else 0.0
        inv_high_grade = primers_hood_json["inv_high_grade"] if "inv_high_grade" in primers_hood_json else 0.0
        inv_high_num = primers_hood_json["inv_high_num"] if "inv_high_num" in primers_hood_json else 0.0
        inv_low_grade = primers_hood_json["inv_low_grade"] if "inv_low_grade" in primers_hood_json else 0.0
        inv_low_num = primers_hood_json["inv_low_num"] if "inv_low_num" in primers_hood_json else 0.0
        calc_date_sale,yesterday_sale,tomorrow_sale,after_tomorrow_sale,sale_date_sale,calc_date_4_sale,calc_date_5_sale,calc_date_6_sale,calc_date_7_sale = self.deal_log(x)
        sale_date_sale_avg = sale_date_sale/recent_order_forbid_date_cnt
        recommend_num = im_data["rslt_spec"]["order_result_with_spec"]
        max_30_in = json.loads(x['max_30_in'])
        recommend_abnormal_flag = x['recommend_abnormal_flag']
        recommend_diff_json = json.loads(x['recommend_diff'])
        calc_date_sale_log = {}
        calc_date_sale_log["calc_date_1_sale"] = calc_date_sale
        calc_date_sale_log["calc_date_2_sale"] = tomorrow_sale
        calc_date_sale_log["calc_date_3_sale"] = after_tomorrow_sale
        calc_date_sale_log["calc_date_4_sale"] = calc_date_4_sale
        calc_date_sale_log["calc_date_5_sale"] = calc_date_5_sale
        calc_date_sale_log["calc_date_6_sale"] = calc_date_6_sale
        calc_date_sale_log["calc_date_7_sale"] = calc_date_7_sale
        order_base = recommend_num / float(unit_denominator) * float(unit_molecule)
        new_recommend_num = recommend_num
        new_order_base = order_base
        hood_sign = False
        hood_flag = 'normal'
        method_reason = "没有进行兜底修正"
        
        #计算是否当天到当天用 1016 海南仓限定
        is_deal_busi_day = x["is_deal_busi_day"]
        day_nums = int(x["day_nums"])
        if is_deal_busi_day == '是':
            leading_time_new = leading_time + day_nums
        else:
            leading_time_new = leading_time + 1
        sale_date = self.calDeltaDate(self.ds, leading_time_new)
        sale_date_1 = self.calDeltaDate(self.ds, leading_time_new + 1)
        sale_date_flag = json.loads(date_type_list[sale_date]) if sale_date in date_type_list else [1,1]
        sale_date_1_flag = json.loads(date_type_list[sale_date_1]) if sale_date_1 in date_type_list else [1,1]
        if len(x["spec"]) == 2 or len(x["bom"]) == 2 or status == 1 or len(date_type_list) == 0 or material_code in ('4034560','4026545') or avg_hight_dailysales <= 0.1 or avg_low_dailysales <= 0.1:
            im_log['old_recommend_num'] = recommend_num
            im_log['old_order_base'] = order_base
            im_log['new_recommend_num'] = new_recommend_num
            if float(x["if_clutter"]) == 1:            
                im_log['new_recommend_num'] = recommend_num
            im_log['new_order_base'] = new_order_base
            im_log['method_reson'] = method_reason
            im_log['hood_sign'] = hood_sign
            im_log['recent_order_forbid_date_cnt'] = recent_order_forbid_date_cnt
            im_log['avg_hight_dailysales'] = avg_hight_dailysales
            im_log['avg_low_dailysales'] = avg_low_dailysales
            im_log['max_qty'] = x['max_qty']
            im_log['yesterday_out'] = yesterday_out
            im_log['date_type_list'] = date_type_list
            im_log['beginning_inventory'] = 0
            im_log['real_inventory'] = real_inventory
            im_log['sale_date_sale'] = sale_date_sale
            im_log['sale_date_sale_avg'] = sale_date_sale_avg
            im_log['calc_date_sale'] = calc_date_sale
            im_log['tomorrow_sale'] = tomorrow_sale
            im_log['after_tomorrow_sale'] = after_tomorrow_sale
            im_log['yesterday_sale'] = yesterday_sale
            im_log['calc_date_sale_log'] = calc_date_sale_log
            im_data["hood"] = im_log
            x["calc_log"] = json.dumps(im_data)
            err_data["hood"] = err_log
            x["err_log"] = json.dumps(err_data)
            return x[["calc_log", "err_log"]]

        #计算期初库存
        forecast_inventory = real_inventory
        trans_inventory_all = 0
        for i in range(-7, leading_time_new):
            str_biz_date = self.calDeltaDate(self.ds, i)
            biz_date_sale = self.countDateSale(x,str_biz_date,yesterday) if i >= 0 else 0
            trans_inventory = float(json_ti[str_biz_date][
                "unsigne_inventory_signfor"]) if str_biz_date in json_ti and "unsigne_inventory_signfor" in json_ti[
                str_biz_date] else 0
            trans_inventory_all += trans_inventory
            forecast_inventory -= biz_date_sale
            forecast_inventory = max(forecast_inventory,0) + trans_inventory 
        #判断兜底分支 
         #默认兜底分支
        if (forecast_inventory + order_base) <= (0.6+recent_order_forbid_date_cnt) * sale_date_sale_avg:
            new_order_base,hood_flag,hood_sign,method_reason = self.method_1(recent_order_forbid_date_cnt,sale_date_sale_avg,forecast_inventory)
            new_recommend_num = self.spec(x,new_order_base,transfer_dic,order_unit_code,hood_flag)
        elif order_base > (0.5+recent_order_forbid_date_cnt) * sale_date_sale_avg and (order_base - unit_molecule / unit_denominator) > (0.2+recent_order_forbid_date_cnt) * sale_date_sale_avg:
            new_order_base = (0.5+recent_order_forbid_date_cnt) * sale_date_sale_avg
            new_recommend_num = self.spec(x,new_order_base,transfer_dic,order_unit_code,hood_flag)
            method_reason = '通用兜底修正'
            hood_sign = True
        #判断销售日是工作日还是非工作日
        data_flag = '非工作日' if str(sale_date_flag[0]) == '1' or str(sale_date_flag[1]) == '1' or str(sale_date_1_flag[0]) == '1' or str(sale_date_1_flag[1]) == '1' else '工作日'
        #学习订货水平高的门店的周转水平,优秀门店维持的周转比最小目标大，比最大目标小
        learning_humanity_log = {}
        if data_flag in learning_about_humanity :
            learning_flag = 'false'
            learning_cot = float(learning_about_humanity[data_flag])
            learning_humanity_log['learning_flag'] = learning_flag
            learning_humanity_log['learning_cot'] = learning_cot
            learning_humanity_log['learning_about_humanity_json'] = learning_about_humanity
            if learning_cot > 1.6 and (forecast_inventory + order_base) > learning_cot * sale_date_sale:
                order_base_learning_before = float(order_base)
                order_base_learning_before = builtins.max(0,order_base_learning_before)
                new_order_base = (learning_cot * sale_date_sale) - forecast_inventory
                new_recommend_num = self.spec(x,max(new_order_base,0),transfer_dic,order_unit_code,hood_flag)
                learning_flag = 'true'
                method_reason = '学习门店周转水平'
                recommend_learning_before = self.spec(x, order_base_learning_before,transfer_dic,order_unit_code,hood_flag)
                hood_sign = True
                learning_humanity_log['learning_flag'] = learning_flag
                learning_humanity_log['order_base_learning_before'] = order_base_learning_before
                learning_humanity_log['recommend_learning_before'] = recommend_learning_before
         
         #各个分支
        if recent_order_forbid_date_cnt > 1 and strategy_branch not in ('期初不足整规格','口味'):
        #备货天数大于1天的时候只对 期初不足整规格 的场景生效
            pass
        elif strategy_branch == '日配订货' and is_parameter == '是':
            add_order_base,hood_flag,hood_sign,method_reason = self.method_2(sale_date_sale_avg,forecast_inventory,primers_hood_json,transfer_dic)
            new_recommend_num = self.spec(x,max(sale_date_sale_avg+add_order_base,0),transfer_dic,order_unit_code,hood_flag)
            new_recommend_num_max = self.spec(x,1.5*sale_date_sale_avg,transfer_dic,order_unit_code,hood_flag)
            new_recommend_num = min(new_recommend_num,new_recommend_num_max)
            new_order_base = -1
            learning_humanity_log['learning_flag'] = 'false'
        elif strategy_branch == '日配高峰' and is_parameter == '是':
            add_order_base,hood_flag,hood_sign,method_reason = self.method_2(max(avg_hight_dailysales,yesterday_out),forecast_inventory,primers_hood_json,transfer_dic)
            new_recommend_num = self.spec(x,max(max(avg_hight_dailysales,yesterday_out)+add_order_base,0),transfer_dic,order_unit_code,hood_flag)
            new_recommend_num_max = self.spec(x,1.5*max(avg_hight_dailysales,yesterday_out),transfer_dic,order_unit_code,hood_flag)
            new_recommend_num = min(new_recommend_num,new_recommend_num_max)
            new_order_base = -1
            learning_humanity_log['learning_flag'] = 'false'
        elif strategy_branch == '期初周转低':
            new_order_base,hood_sign,method_reason = self.method_3(forecast_inventory,order_base,sale_date_sale_avg,recommend_num,transfer_dic)
            new_recommend_num = self.spec(x,new_order_base,transfer_dic,order_unit_code,hood_flag)
            learning_humanity_log['learning_flag'] = 'false'
        elif strategy_branch == '期初不足整规格':
            new_order_base,hood_sign,method_reason = self.method_4(forecast_inventory,sale_date_sale_avg,unit_denominator,unit_molecule,recommend_num,transfer_dic)
            new_recommend_num = self.spec(x,new_order_base,transfer_dic,order_unit_code,hood_flag)
            learning_humanity_log['learning_flag'] = 'false'
        elif strategy_branch == '口味':
            new_order_base,hood_flag,hood_sign,method_reason = self.method_5(real_inventory,trans_inventory_all,transfer_dic)
            new_recommend_num = self.spec(x,new_order_base,transfer_dic,order_unit_code,hood_flag)
            learning_humanity_log['learning_flag'] = 'false'
        elif strategy_branch == '清油无渣':
            new_recommend_num,hood_sign,method_reason = self.method_6(x,forecast_inventory,order_base,sale_date_sale_avg,recommend_num,transfer_dic,order_unit_code)
            new_order_base = -1
            learning_humanity_log['learning_flag'] = 'false'
        else :
            pass
        #异常值修正逻辑
        abnormal_fix_log = {}
        if recommend_abnormal_flag == '1' and recent_order_forbid_date_cnt == 1:
            abnormal_fix = 'true'
            #修正值，1.昨日偏差，2.近期平均偏差，3.平均偏差和订货量20%取小
            recommend_diff1 = float(recommend_diff_json[yesterday]) if yesterday in recommend_diff_json else 0
            recommend_diff_max,recommend_diff_min,recommend_diff = 0,0,0
            n = 0
            for i in range(-7,0):
                recommend_diff_date = self.calDeltaDate(self.ds, i)
                recommend_diff_sinple = recommend_diff_json[recommend_diff_date] if recommend_diff_date in recommend_diff_json else 0
                recommend_diff+=recommend_diff_sinple
                recommend_diff_max = recommend_diff_sinple if recommend_diff_sinple > recommend_diff_max else recommend_diff_max
                recommend_diff_min = recommend_diff_sinple if recommend_diff_sinple < recommend_diff_min else recommend_diff_min
                n+=1
            recommend_diff2 = (recommend_diff - recommend_diff_max - recommend_diff_min) / (n-2) if n > 2 else recommend_diff1
            recommend_diff3 = 0 - min(abs(recommend_diff2),order_base * 0.2) if recommend_diff2 < 0 else min(recommend_diff2,order_base * 0.2)
            #近期最大最小订货量
            real_order_max,real_order_min = 0,0
            for i in range(-30,0):
                real_order_date = self.calDeltaDate(self.ds, i)
                real_order_sinple = max_30_in[real_order_date] if real_order_date in max_30_in else 0
                real_order_max = real_order_sinple if real_order_sinple > real_order_max else real_order_max
                real_order_min = real_order_sinple if real_order_sinple < real_order_min else real_order_min
            #修正订货数
            new_order_base = (new_recommend_num  * unit_molecule) / unit_denominator
            new_order_base1  = min(max(new_order_base + recommend_diff1,real_order_min),real_order_max)
            new_order_base2  = min(max(new_order_base + recommend_diff2,real_order_min),real_order_max)
            new_order_base3  = min(max(new_order_base + recommend_diff3,real_order_min),real_order_max)
            new_recommend_num_spec1 = self.spec(x, new_order_base1,transfer_dic,order_unit_code,hood_flag)
            new_recommend_num_spec2 = self.spec(x, new_order_base2,transfer_dic,order_unit_code,hood_flag)
            new_recommend_num_spec3 = self.spec(x, new_order_base3,transfer_dic,order_unit_code,hood_flag)
            #用第一种修正方式下单
            new_recommend_num_spec_old = new_recommend_num
            new_recommend_num = new_recommend_num_spec1
            #修正日志
            abnormal_fix_log['max_30_in'] = max_30_in
            abnormal_fix_log['recommend_abnormal_flag'] = recommend_abnormal_flag
            abnormal_fix_log['recommend_diff_json'] = recommend_diff_json
            abnormal_fix_log['abnormal_fix'] = abnormal_fix
            abnormal_fix_log['new_recommend_num_spec_old'] = new_recommend_num_spec_old
            abnormal_fix_log['new_recommend_num_spec2'] = new_recommend_num_spec2
            abnormal_fix_log['new_recommend_num_spec3'] = new_recommend_num_spec3
            abnormal_fix_log['recommend_diff1'] = recommend_diff1
            abnormal_fix_log['recommend_diff2'] = recommend_diff2
            abnormal_fix_log['recommend_diff3'] = recommend_diff3
            abnormal_fix_log['real_order_min'] = real_order_min
            abnormal_fix_log['real_order_max'] = real_order_max
        if hecha_group == 'A':
            hood_order_type = '库存不可信，门店减量'
            hood_flag = 'normal'
            recommend_num_spec4 = self.spec(x, recommendnum, transfer_dic, order_unit_code, hood_flag)
            new_recommend_num = recommend_num_spec4
            hood_sign = 'True'
        elif hecha_group == 'B':
            hood_order_type = '库存不可信，门店加量'
            hood_flag = 'normal'
            recommend_num_spec5 = self.spec(x, recommendnum, transfer_dic, order_unit_code, hood_flag)
            new_recommend_num = recommend_num_spec5
            hood_sign = 'True'
        else:
            pass 
        # 日志填充
        im_log['old_recommend_num'] = recommend_num
        im_log['old_order_base'] = order_base
        im_log['new_recommend_num'] = new_recommend_num
        if float(x["if_clutter"]) == 1:            
            im_log['new_recommend_num'] = recommend_num
        im_log['new_order_base'] = new_order_base
        im_log['method_reson'] = method_reason
        im_log['hood_sign'] = hood_sign
        im_log['hood_flag'] = hood_flag
        im_log['primers_hood_json'] = primers_hood_json
        im_log['recent_order_forbid_date_cnt'] = recent_order_forbid_date_cnt
        im_log['avg_hight_dailysales'] = avg_hight_dailysales
        im_log['avg_low_dailysales'] = avg_low_dailysales
        im_log['max_qty'] = x['max_qty']
        im_log['yesterday_out'] = yesterday_out
        im_log['date_type_list'] = date_type_list
        im_log['beginning_inventory'] = forecast_inventory
        im_log['real_inventory'] = real_inventory
        im_log['sale_date_sale'] = sale_date_sale
        im_log['sale_date_sale_avg'] = sale_date_sale_avg
        im_log['calc_date_sale'] = calc_date_sale
        im_log['tomorrow_sale'] = tomorrow_sale
        im_log['after_tomorrow_sale'] = after_tomorrow_sale
        im_log['yesterday_sale'] = yesterday_sale
        im_log['base_unit_code'] = x["base_unit_code"]
        im_log['data_flag'] = data_flag
        im_log['abnormal_fix_log'] = abnormal_fix_log
        im_log['learning_humanity_log'] = learning_humanity_log
        im_log['calc_date_sale_log'] = calc_date_sale_log
        im_data["hood"] = im_log
        x["calc_log"] = json.dumps(im_data)
        err_data["hood"] = err_log
        x["err_log"] = json.dumps(err_data)

        return x[["calc_log", "err_log"]]

class strategyHoodForzen(strategyBase):
    def __init__(self, ds):
        super(strategyHoodForzen, self).__init__(ds)
        self.ds = ds

    def calDeltaDate(self, ds, delta):
        # 销售日=订货日+leading time+1(晚上到货)；如果leading time ==0,则默认为1
        strTime = datetime.datetime.strptime(str(ds), "%Y%m%d")
        saledate = strTime + datetime.timedelta(days=delta)
        new_ds = saledate.strftime("%Y%m%d")
        return new_ds

    def fixData(self, x):
        err_log = {}
        im_data = json.loads(x["calc_log"])
        spec_status = im_data["rslt_spec"]["status"]

        if (len(x["spec"]) == 2 or len(x["bom"]) == 2 or spec_status == 1)and float(x["if_clutter"]) != 1:
            err_log["status"] = 1
            err_log["spec"] = x["spec"]
            err_log["bom"] = x["bom"]
            status = 1
        else:
            status = 0
        return status, err_log

    def spec(self, x, new_recommend_num,transfer_dic,order_unit_code,hood_flag):
        order_result = float(new_recommend_num)
        unit_denominator = float(transfer_dic['unit_denominator']) if 'unit_denominator' in transfer_dic else 1.0
        unit_molecule = float(transfer_dic['unit_molecule']) if 'unit_molecule' in transfer_dic else 1.0
        round_unit_code = x['round_unit_code']
        round_safe = float(x['round_safe'])
        round_threshold = float(x['round_threshold'])

        order_result_with_spec = (order_result * unit_denominator) / unit_molecule


        #### 空值处理
        #### 增加逻辑 二舍三入
        try:
            order_result_with_spec_floor = math.floor(order_result_with_spec)
        except Exception:
            order_result_with_spec_floor = 0
            print(x)


        order_result_with_spec_dec = round(order_result_with_spec - order_result_with_spec_floor, 2)
        
        #冻品默认低于1件向上取，大于1件时二舍三入。特殊标识的向上取
        if hood_flag == 'min2' or order_result_with_spec < 1:
            order_result_with_spec = math.ceil(order_result_with_spec)
        elif hood_flag == 'min1':
            if order_result_with_spec_dec < 0.2:
                order_result_with_spec = order_result_with_spec_floor
            else:
                order_result_with_spec = math.ceil(order_result_with_spec)
        else :
            if order_result_with_spec_dec < 0.3:
                order_result_with_spec = order_result_with_spec_floor
            else:
                order_result_with_spec = math.ceil(order_result_with_spec)

        #处理订货数按门店期望适配更高规格标准，10包=1件，当订货数达到阈值，定10包
        order_round = order_result_with_spec / round_safe
        order_round_floor = math.floor(order_round)
        order_round_dec = round(order_round - order_round_floor, 2)
        old_order_result_with_spec = 0
        if hood_flag == 'normal':
            if round_unit_code == order_unit_code and order_round_dec > round_threshold:
                old_order_result_with_spec = order_result_with_spec
                order_result_with_spec = math.ceil(order_round) * round_safe
        elif hood_flag == 'min1' and order_round >= 1 :
            if round_unit_code == order_unit_code and order_round_dec >= 0.2:
                old_order_result_with_spec = order_result_with_spec
                order_result_with_spec = math.ceil(order_round) * round_safe
            elif round_unit_code == order_unit_code and order_round_dec < 0.2:
                order_result_with_spec = math.floor(order_round) * round_safe
            else:
                pass
        else:
            if round_unit_code == order_unit_code:
                order_result_with_spec = math.ceil(order_round) * round_safe
        return order_result_with_spec

    def countDateSale(self,x,date,yesterday):
        bizDate = datetime.datetime.strptime(str(date), "%Y%m%d")
        dtommorrow = bizDate + datetime.timedelta(days=1)
        tommorrow = dtommorrow.strftime("%Y%m%d")
        dtyesterday = datetime.datetime.strptime(str(yesterday), "%Y%m%d")
        dttoday = dtyesterday + datetime.timedelta(days=1)
        today = dttoday.strftime("%Y%m%d")
        date_type_list = json.loads(x['date_type_list']) # 日期类型
        yesterday_out = x['open_num_today']  # 昨天销量
        avg_hight_dailysales = x['avg_hight_dailysales']
        avg_low_dailysales = x['avg_low_dailysales']
        date_flag = json.loads(date_type_list[date]) if date in date_type_list else [1,1]
        yesterday_flag = json.loads(date_type_list[yesterday]) if yesterday in date_type_list else [1,1]
        tommorrow_flag = json.loads(date_type_list[tommorrow]) if tommorrow in date_type_list else [1,1]
        today_flag = json.loads(date_type_list[today]) if today in date_type_list else [1,1]
        max_sales = x['max_sales']
        low_hist_sales = x['low_hist_sales']

        if str(date_flag[1]) == '1':
            try:
                fore = json.loads(json.loads(x['fc_list'])[date])['forecast_qty']
            except:
                fore = avg_hight_dailysales
            date_sale = fore
        elif str(date_flag[0]) == '1' and str(date_flag[1]) == '0':
            date_sale = avg_hight_dailysales if avg_hight_dailysales > max_sales else max_sales
        elif str(date_flag[0]) == '0':
            date_sale = avg_low_dailysales if avg_low_dailysales > low_hist_sales else low_hist_sales
        
        return date_sale

    def deal_log(self,x):
        im_data = json.loads(x["calc_log"])
        logistic = json.loads(x['logistic'])
        leading_time = im_data['fc_inv']['leading_time'] if 'leading_time' in im_data['fc_inv'] else 1
        recent_order_forbid_date_cnt = im_data["tgt_inv"]["recent_order_forbid_date_cnt"] if 'recent_order_forbid_date_cnt' in im_data['tgt_inv'] else 1
        yesterday = self.calDeltaDate(self.ds, -1)
        calc_date = self.calDeltaDate(self.ds, 0)
        tomorrow = self.calDeltaDate(self.ds, 1)
        after_tomorrow = self.calDeltaDate(self.ds, 2)
        calc_date_4 = self.calDeltaDate(self.ds, 3)
        calc_date_5 = self.calDeltaDate(self.ds, 4)
        calc_date_6 = self.calDeltaDate(self.ds, 5)
        calc_date_7 = self.calDeltaDate(self.ds, 6)

        #计算是否当天到当天用 1016 海南仓限定
        is_deal_busi_day = x["is_deal_busi_day"]
        day_nums = int(x["day_nums"])
        if is_deal_busi_day == '是':
            leading_time_new = leading_time + day_nums
        else:
            leading_time_new = leading_time + 1
        sale_date = self.calDeltaDate(self.ds, leading_time_new)

        yesterday_sale = self.countDateSale(x,yesterday,yesterday)
        calc_date_sale = self.countDateSale(x,calc_date,yesterday)
        tomorrow_sale = self.countDateSale(x,tomorrow,yesterday)
        after_tomorrow_sale = self.countDateSale(x,after_tomorrow,yesterday)
        calc_date_4_sale = self.countDateSale(x,calc_date_4,yesterday)
        calc_date_5_sale = self.countDateSale(x,calc_date_5,yesterday)
        calc_date_6_sale = self.countDateSale(x,calc_date_6,yesterday)
        calc_date_7_sale = self.countDateSale(x,calc_date_7,yesterday)
        sale_date_sale = 0.001
        for i in range(0,recent_order_forbid_date_cnt):
            sale_date_tmp = self.calDeltaDate(sale_date, i)
            sale_date_sale_tmp = self.countDateSale(x,sale_date_tmp,yesterday)
            sale_date_sale += sale_date_sale_tmp
        return calc_date_sale,yesterday_sale,tomorrow_sale,after_tomorrow_sale,sale_date_sale,calc_date_4_sale,calc_date_5_sale,calc_date_6_sale,calc_date_7_sale
    
    def calDeltaDate(self, ds, delta):
        date = datetime.datetime.strptime(str(ds), "%Y%m%d")
        biz_date = date + datetime.timedelta(days=delta)
        str_biz_date = biz_date.strftime("%Y%m%d")
        return str_biz_date

    def run(self, x):
        status, err_log = self.fixData(x)
        im_log = {}
        hood_sign = False
        method_reason = "没有进行兜底修正"
        new_recommend_num = 0
        new_recommend_num_spec = 0

        im_data = json.loads(x["calc_log"])
        err_data = json.loads(x["err_log"])
        fc_inv = im_data['fc_inv']
        tgt_inv = im_data['tgt_inv']
        deduct = im_data['deduct']
        trans_inventory = fc_inv['trans_inventory']
        trans_inventory_all = fc_inv["trans_inventory_all"] if 'trans_inventory_all' in fc_inv else 0
        recent_order_forbid_date_cnt = tgt_inv["recent_order_forbid_date_cnt"] if "recent_order_forbid_date_cnt" in tgt_inv else 1
        real_inventory = builtins.max(im_data['real_inventory'], 0) if 'real_inventory' in im_data else 0
        inventory = x["inventory"]
        json_ti = json.loads(x["trans_inventory"])
        order_base = builtins.max(deduct['deduct'], 0) if 'deduct' in deduct else 0
        recommend_num = im_data["rslt_spec"]["order_result_with_spec"]
        transfer_dic = im_data["rslt_spec"]["transfer_dic"]
        order_unit_code = im_data["rslt_spec"]["order_unit_code"]
        unit_denominator = float(transfer_dic['unit_denominator']) if 'unit_denominator' in transfer_dic else 1.0
        unit_molecule = float(transfer_dic['unit_molecule']) if 'unit_molecule' in transfer_dic else 1.0
        logistic = json.loads(x['logistic'])
        leading_time = im_data['fc_inv']['leading_time'] if 'leading_time' in im_data['fc_inv'] else 1
        avg_hight_dailysales = x['avg_hight_dailysales']
        avg_low_dailysales = x['avg_low_dailysales']
        max_target_inventory = x['max_target_inventory'] if 'max_target_inventory' in x and x[
            'max_target_inventory'] != -1 or recent_order_forbid_date_cnt > 1 else 9999
        min_target_inventory = x['min_target_inventory'] if 'min_target_inventory' in x and x[
            'min_target_inventory'] != -1 else 0
        open_num_today = x['open_num_today']  # 昨天销量
        date_type_list = json.loads(x['date_type_list']) # 日期类型
        learning_about_humanity = json.loads(x['learning_about_humanity'])
        yesterday = self.calDeltaDate(self.ds, -1)
        max_30_in = json.loads(x['max_30_in'])
        recommend_abnormal_flag = x['recommend_abnormal_flag']
        recommend_diff_json = json.loads(x['recommend_diff'])
        recommendnum = x['recommendnum']
        hecha_group = x['hecha_group']
        work_time = int(x["work_time"])
        calc_date_sale,yesterday_sale,tomorrow_sale,after_tomorrow_sale,sale_date_sale,calc_date_4_sale,calc_date_5_sale,calc_date_6_sale,calc_date_7_sale = self.deal_log(x)
        calc_date_sale_log = {}
        calc_date_sale_log["calc_date_1_sale"] = calc_date_sale
        calc_date_sale_log["calc_date_2_sale"] = tomorrow_sale
        calc_date_sale_log["calc_date_3_sale"] = after_tomorrow_sale
        calc_date_sale_log["calc_date_4_sale"] = calc_date_4_sale
        calc_date_sale_log["calc_date_5_sale"] = calc_date_5_sale
        calc_date_sale_log["calc_date_6_sale"] = calc_date_6_sale
        calc_date_sale_log["calc_date_7_sale"] = calc_date_7_sale
        old_order_base = order_base
        old_recommend_num = recommend_num

        #计算是否当天到当天用 1016 海南仓限定
        is_deal_busi_day = x["is_deal_busi_day"]
        day_nums = int(x["day_nums"])
        if is_deal_busi_day == '是':
            leading_time_new = leading_time + day_nums
        else:
            leading_time_new = leading_time + 1
        sale_date = self.calDeltaDate(self.ds, leading_time_new)
        sale_date_1 = self.calDeltaDate(self.ds, leading_time_new + 1)
        sale_date_flag = json.loads(date_type_list[sale_date]) if sale_date in date_type_list else [1,1]
        sale_date_1_flag = json.loads(date_type_list[sale_date_1]) if sale_date_1 in date_type_list else [1,1]

        if len(x["spec"]) == 2 or len(x["bom"]) == 2 or status == 1 or len(date_type_list) == 0 :
            # 除两款鲜切肉，其余暂时不走兜底
            im_log['old_recommend_num'] = recommend_num
            im_log['recent_order_forbid_date_cnt'] = recent_order_forbid_date_cnt
            im_log['trans_inventory_all'] = trans_inventory_all
            im_log['new_recommend_num'] = recommend_num
            if float(x["if_clutter"]) == 1:            
                im_log['new_recommend_num'] = recommend_num

            im_log['avg_hight_dailysales'] = avg_hight_dailysales
            im_log['avg_low_dailysales'] = avg_low_dailysales

            im_log['hood_sign'] = hood_sign
            im_log['method_reason'] = method_reason
            im_log['order_base'] = order_base
            im_log['sale_date_sale'] = sale_date_sale
            im_log['calc_date_sale'] = calc_date_sale
            im_log['tomorrow_sale'] = tomorrow_sale
            im_log['after_tomorrow_sale'] = after_tomorrow_sale
            im_log['yesterday_sale'] = yesterday_sale
            im_log['calc_date_sale_log'] = calc_date_sale_log
            im_data["hood"] = im_log
            x["calc_log"] = json.dumps(im_data)
            err_data["hood"] = err_log
            x["err_log"] = json.dumps(err_data)
            return x[["calc_log", "err_log"]]
    
        forecast_inventory = inventory
        trans_inventory_all = 0
        for i in range(-7,leading_time_new):
            str_biz_date = self.calDeltaDate(self.ds,i)
            biz_date_sale = self.countDateSale(x,str_biz_date,yesterday) if i >= 0 else 0
            trans_inventory = float(json_ti[str_biz_date][
                "unsigned_inventory"]) if str_biz_date in json_ti and "unsigned_inventory" in json_ti[
                str_biz_date] else 0
            trans_inventory_all += trans_inventory
            forecast_inventory -= biz_date_sale
            forecast_inventory = max(forecast_inventory,0) + trans_inventory

        # #计算兜底上下阈值
        # 兜底目标库存：备货天数第1天参考日均销*1.5+备货天数第2天参考日均销*1.3+备货天数第3天参考日均销*1+......+备货天数第N天参考日均销*1（1.5>=系数>=1）
        # 兜高目标库存：备货天数第1天参考日均销*2.4+备货天数第2天参考日均销*1.5+备货天数第3天参考日均销*1+......+备货天数第N天参考日均销*1（2.4>=系数>=1）
        # 第1天 有解冻时间 1-1.5，无解冻时间 1.5-2.4
        # 期初为0，第1天 有解冻时间的，1-1.2，无解冻时间1-1.2
        #当系数有附值时，采用海豹配置的赋值

        max_cot,min_cot = 1,1
        max_tar_inventory,min_tar_inventory = 0,0
        for i in range(0,recent_order_forbid_date_cnt):
            if i == 0 : 
                if forecast_inventory == 0:
                    max_cot,min_cot = 1.2,1
                elif work_time > 0 :
                    max_cot,min_cot = 1.5,1
                else:
                    max_cot = 2.4 if float(x['lower_coefficient_1']) == -1  else float(x['upper_coefficient_1'])
                    min_cot = 1.5 if float(x['lower_coefficient_1']) == -1  else float(x['lower_coefficient_1'])
            elif i == 1 :
                max_cot = 1.5 if float(x['lower_coefficient_1']) == -1  else float(x['upper_coefficient_2'])
                min_cot = 1.3 if float(x['lower_coefficient_1']) == -1  else float(x['lower_coefficient_2'])
                # max_cot,min_cot = 2,1.8
            elif i == 2 :
                max_cot = 1 if float(x['lower_coefficient_1']) == -1  else float(x['upper_coefficient_3'])
                min_cot = 1 if float(x['lower_coefficient_1']) == -1  else float(x['lower_coefficient_3'])
            else:
                max_cot = 1 if float(x['lower_coefficient_1']) == -1  else float(x['upper_coefficients'])
                min_cot = 1 if float(x['lower_coefficient_1']) == -1  else float(x['lower_coefficients'])
            str_biz_date = self.calDeltaDate(self.ds,leading_time_new+i)   
            biz_date_sale = self.countDateSale(x,str_biz_date,yesterday)
            max_tar_inventory += biz_date_sale * max_cot
            min_tar_inventory += biz_date_sale * min_cot
        hood_flag = 'normal'
        # 计算订货数是否需要处理
        # ①当期初库存+基本单位推荐开货数量<兜底目标库存时，补足缺口
        # ②当期初库存>兜高目标库存时，不开货
        # ③当期初库存+基本单位推荐开货数量>兜高目标库存时，将目标期初库存调整至【兜底目标库存，兜高目标库存】，剔除调整后开货量=0的场景
        if forecast_inventory + old_order_base < min_tar_inventory:
            hood_sign = 'True'
            method_reason = '兜底加量'
            order_base = min_tar_inventory - forecast_inventory 
        elif forecast_inventory + old_order_base > max_tar_inventory:
            hood_sign = 'True'
            method_reason = '兜底减量'
            order_base = max(max_tar_inventory - forecast_inventory,0)
        else :
            order_base = old_order_base
        #判断销售日是工作日还是非工作日
        data_flag = '非工作日' if str(sale_date_flag[0]) == '1' or str(sale_date_flag[1]) == '1' or str(sale_date_1_flag[0]) == '1' or str(sale_date_1_flag[1]) == '1' else '工作日'
        #学习订货水平高的门店的周转水平,优秀门店维持的周转比最小目标大，比最大目标小
        learning_humanity_log = {}
        if data_flag in learning_about_humanity :
            learning_flag = 'false'
            learning_cot = float(learning_about_humanity[data_flag])
            learning_humanity_log['learning_flag'] = learning_flag
            learning_humanity_log['learning_cot'] = learning_cot
            learning_humanity_log['learning_about_humanity_json'] = learning_about_humanity
            if learning_cot * sale_date_sale > min_tar_inventory and learning_cot * sale_date_sale < max_tar_inventory and (forecast_inventory + order_base) > learning_cot * sale_date_sale:
                order_base_learning_before = float(order_base)
                order_base_learning_before = builtins.max(0,order_base_learning_before)
                order_base = (learning_cot * sale_date_sale) - forecast_inventory
                learning_flag = 'true'
                method_reason = '学习门店周转水平'
                recommend_learning_before = self.spec(x, order_base_learning_before,transfer_dic,order_unit_code,hood_flag)
                hood_sign = True
                learning_humanity_log['learning_flag'] = learning_flag
                learning_humanity_log['order_base_learning_before'] = order_base_learning_before
                learning_humanity_log['recommend_learning_before'] = recommend_learning_before
        order_base = max(order_base,0)
        recommend_num = self.spec(x, order_base,transfer_dic,order_unit_code,hood_flag)
        # 推荐开货>1个整规格单位时：
        # 1)当期初>0 且 期初+推荐≥2倍参考日均销时，开货量减量至1倍参考日均销(订货大于1时2舍3入)
        # 2)当期初=0 且 期初+推荐≥2倍参考日均销时，开货量减量至1倍参考日均销(不舍弃)
        # 3)当解冻=1时，期初≥0.5*参考日均销时，开货量减量至1倍参考日均销(订货大于1时2舍3入)
        if recommend_num >1:
            order_base_tmp = recommend_num * unit_molecule / unit_denominator
            if forecast_inventory > 0 and ((forecast_inventory + order_base_tmp) >= 2 * sale_date_sale) and order_base > sale_date_sale:
                hood_sign = 'True'
                hood_flag = 'min1'
                method_reason = '当期初>0 且 期初+推荐≥2倍参考日均销时，开货量减量至1倍参考日均销(订货大于1时2舍3入)'
                order_base = sale_date_sale
                recommend_num = self.spec(x, order_base,transfer_dic,order_unit_code,hood_flag)
            elif forecast_inventory == 0 and ((forecast_inventory + order_base_tmp) >= 2 * sale_date_sale) and order_base > sale_date_sale:
                order_base = sale_date_sale
                hood_sign = 'True'
                hood_flag = 'min2'
                method_reason = '期初=0 且 期初+推荐≥2倍参考日均销时，开货量减量至1倍参考日均销(不舍弃)'
                recommend_num = self.spec(x, order_base,transfer_dic,order_unit_code,hood_flag)
            elif int(leading_time) == 1 and (forecast_inventory >= 0.5 * sale_date_sale) and order_base > sale_date_sale:
                hood_sign = 'True'
                hood_flag = 'min1'
                method_reason = '解冻=1时，期初≥0.5*参考日均销时，开货量减量至1倍参考日均销(订货大于1时2舍3入)'
                order_base = sale_date_sale
                recommend_num = self.spec(x, order_base,transfer_dic,order_unit_code,hood_flag)
            else:
                pass 
        else:
            pass
        #异常值修正逻辑
        abnormal_fix_log = {}
        if recommend_abnormal_flag == '1' and recent_order_forbid_date_cnt == 1:
            abnormal_fix = 'true'
            #修正值，1.昨日偏差，2.近期平均偏差，3.平均偏差和订货量20%取小
            recommend_diff1 = float(recommend_diff_json[yesterday]) if yesterday in recommend_diff_json else 0
            recommend_diff_max,recommend_diff_min,recommend_diff = 0,0,0
            n = 0
            for i in range(-7,0):
                recommend_diff_date = self.calDeltaDate(self.ds, i)
                recommend_diff_sinple = recommend_diff_json[recommend_diff_date] if recommend_diff_date in recommend_diff_json else 0
                recommend_diff+=recommend_diff_sinple
                recommend_diff_max = recommend_diff_sinple if recommend_diff_sinple > recommend_diff_max else recommend_diff_max
                recommend_diff_min = recommend_diff_sinple if recommend_diff_sinple < recommend_diff_min else recommend_diff_min
                n+=1
            recommend_diff2 = (recommend_diff - recommend_diff_max - recommend_diff_min) / (n-2) if n > 2 else recommend_diff1
            recommend_diff3 = 0 - min(abs(recommend_diff2),order_base * 0.2) if recommend_diff2 < 0 else min(recommend_diff2,order_base * 0.2)
            #近期最大最小订货量
            real_order_max,real_order_min = 0,0
            for i in range(-30,0):
                real_order_date = self.calDeltaDate(self.ds, i)
                real_order_sinple = max_30_in[real_order_date] if real_order_date in max_30_in else 0
                real_order_max = real_order_sinple if real_order_sinple > real_order_max else real_order_max
                real_order_min = real_order_sinple if real_order_sinple < real_order_min else real_order_min
            #修正订货数
            new_order_base = (recommend_num  * unit_molecule) / unit_denominator
            new_order_base1  = min(max(new_order_base + recommend_diff1,real_order_min),real_order_max)
            new_order_base2  = min(max(new_order_base + recommend_diff2,real_order_min),real_order_max)
            new_order_base3  = min(max(new_order_base + recommend_diff3,real_order_min),real_order_max)
            new_recommend_num_spec1 = self.spec(x, new_order_base1,transfer_dic,order_unit_code,hood_flag)
            new_recommend_num_spec2 = self.spec(x, new_order_base2,transfer_dic,order_unit_code,hood_flag)
            new_recommend_num_spec3 = self.spec(x, new_order_base3,transfer_dic,order_unit_code,hood_flag)
            #用第一种修正方式下单
            new_recommend_num_spec_old = recommend_num
            recommend_num = new_recommend_num_spec1

            #修正日志
            abnormal_fix_log['max_30_in'] = max_30_in
            abnormal_fix_log['recommend_abnormal_flag'] = recommend_abnormal_flag
            abnormal_fix_log['recommend_diff_json'] = recommend_diff_json
            abnormal_fix_log['abnormal_fix'] = abnormal_fix
            abnormal_fix_log['new_recommend_num_spec_old'] = new_recommend_num_spec_old
            abnormal_fix_log['new_recommend_num_spec2'] = new_recommend_num_spec2
            abnormal_fix_log['new_recommend_num_spec3'] = new_recommend_num_spec3
            abnormal_fix_log['recommend_diff1'] = recommend_diff1
            abnormal_fix_log['recommend_diff2'] = recommend_diff2
            abnormal_fix_log['recommend_diff3'] = recommend_diff3
            abnormal_fix_log['real_order_min'] = real_order_min
            abnormal_fix_log['real_order_max'] = real_order_max

        if hecha_group == 'A':
            hood_order_type = '库存不可信，门店减量'
            hood_flag = 'normal'
            recommend_num_spec4 = self.spec(x, recommendnum, transfer_dic, order_unit_code, hood_flag)
            recommend_num = recommend_num_spec4
            hood_sign = 'True'
        elif hecha_group == 'B':
            hood_order_type = '库存不可信，门店加量'
            hood_flag = 'normal'
            recommend_num_spec5 = self.spec(x, recommendnum, transfer_dic, order_unit_code, hood_flag)
            recommend_num = recommend_num_spec5
            hood_sign = 'True'
        else:
            pass 
        # 日志填充
        im_log['hood_sign'] = hood_sign
        im_log['hood_flag'] = hood_flag
        im_log['method_reason'] = method_reason
        # 使用转换后的值进行判断
        if float(x["onthewaynum"]) > 0 or float(x["final_inventory"]) > 0:
            im_log['old_recommend_num'] = old_recommend_num
            im_log['new_recommend_num'] = old_recommend_num
        else:
            im_log['old_recommend_num'] = old_recommend_num
            im_log['new_recommend_num'] = recommend_num
        im_log['old_order_base'] = old_order_base
        im_log['order_base'] = order_base
        im_log['max_tar_inventory'] = max_tar_inventory
        im_log['min_tar_inventory'] = min_tar_inventory
        im_log['recent_order_forbid_date_cnt'] = recent_order_forbid_date_cnt
        im_log['trans_inventory_all'] = trans_inventory_all
        im_log['real_inventory'] = real_inventory
        im_log['new_begin_inventory'] = forecast_inventory
        im_log['avg_hight_dailysales'] = avg_hight_dailysales
        im_log['avg_low_dailysales'] = avg_low_dailysales
        im_log['calc_date_sale'] = calc_date_sale
        im_log['sale_date_sale'] = sale_date_sale
        im_log['tomorrow_sale'] = tomorrow_sale
        im_log['after_tomorrow_sale'] = after_tomorrow_sale
        im_log['yesterday_sale'] = yesterday_sale
        im_log['data_flag'] = data_flag
        im_log['abnormal_fix_log'] = abnormal_fix_log
        im_log['learning_humanity_log'] = learning_humanity_log
        im_log['calc_date_sale_log'] = calc_date_sale_log
        im_data["hood"] = im_log
        x["calc_log"] = json.dumps(im_data)
        err_data["hood"] = err_log
        x["err_log"] = json.dumps(err_data)

        return x[["calc_log", "err_log"]]


class strategyHoodWine(strategyBase):
    def __init__(self, ds):
        super(strategyHoodWine, self).__init__(ds)
        self.ds = ds

    def calDeltaDate(self, ds, delta):
        # 销售日=订货日+leading time+1(晚上到货)；如果leading time ==0,则默认为1
        strTime = datetime.datetime.strptime(str(ds), "%Y%m%d")
        saledate = strTime + datetime.timedelta(days=delta)
        new_ds = saledate.strftime("%Y%m%d")
        return new_ds

    def countDateSale(self,x,date,yesterday):
        bizDate = datetime.datetime.strptime(str(date), "%Y%m%d")
        dtommorrow = bizDate + datetime.timedelta(days=1)
        tommorrow = dtommorrow.strftime("%Y%m%d")
        dtyesterday = datetime.datetime.strptime(str(yesterday), "%Y%m%d")
        dttoday = dtyesterday + datetime.timedelta(days=1)
        today = dttoday.strftime("%Y%m%d")
        date_type_list = json.loads(x['date_type_list']) # 日期类型
        yesterday_out = x['open_num_today']  # 昨天销量
        avg_hight_dailysales = x['avg_hight_dailysales']
        avg_low_dailysales = x['avg_low_dailysales']
        date_flag = json.loads(date_type_list[date]) if date in date_type_list else [1,1]
        yesterday_flag = json.loads(date_type_list[yesterday]) if yesterday in date_type_list else [1,1]
        tommorrow_flag = json.loads(date_type_list[tommorrow]) if tommorrow in date_type_list else [1,1]
        today_flag = json.loads(date_type_list[today]) if today in date_type_list else [1,1]
        max_sales = x['max_sales']
        low_hist_sales = x['low_hist_sales']

        if str(date_flag[1]) == '1':
            try:
                fore = json.loads(json.loads(x['fc_list'])[date])['forecast_qty']
            except:
                fore = avg_hight_dailysales
            date_sale = fore
        elif str(date_flag[0]) == '1' and str(date_flag[1]) == '0':
            date_sale = avg_hight_dailysales if avg_hight_dailysales > max_sales else max_sales
        elif str(date_flag[0]) == '0':
            date_sale = avg_low_dailysales if avg_low_dailysales > low_hist_sales else low_hist_sales
        
        return date_sale

    def deal_log(self,x):
        im_data = json.loads(x["calc_log"])
        logistic = json.loads(x['logistic'])
        leading_time = im_data['fc_inv']['leading_time'] if 'leading_time' in im_data['fc_inv'] else 1
        recent_order_forbid_date_cnt = im_data["tgt_inv"]["recent_order_forbid_date_cnt"] if 'recent_order_forbid_date_cnt' in im_data['tgt_inv'] else 1
        yesterday = self.calDeltaDate(self.ds, -1)
        calc_date = self.calDeltaDate(self.ds, 0)
        tomorrow = self.calDeltaDate(self.ds, 1)
        after_tomorrow = self.calDeltaDate(self.ds, 2)
        calc_date_4 = self.calDeltaDate(self.ds, 3)
        calc_date_5 = self.calDeltaDate(self.ds, 4)
        calc_date_6 = self.calDeltaDate(self.ds, 5)
        calc_date_7 = self.calDeltaDate(self.ds, 6)

        #计算是否当天到当天用 1016 海南仓限定
        is_deal_busi_day = x["is_deal_busi_day"]
        day_nums = int(x["day_nums"])
        if is_deal_busi_day == '是':
            leading_time_new = leading_time + day_nums
        else:
            leading_time_new = leading_time + 1
        sale_date = self.calDeltaDate(self.ds, leading_time_new)

        yesterday_sale = self.countDateSale(x,yesterday,yesterday)
        calc_date_sale = self.countDateSale(x,calc_date,yesterday)
        tomorrow_sale = self.countDateSale(x,tomorrow,yesterday)
        after_tomorrow_sale = self.countDateSale(x,after_tomorrow,yesterday)
        calc_date_4_sale = self.countDateSale(x,calc_date_4,yesterday)
        calc_date_5_sale = self.countDateSale(x,calc_date_5,yesterday)
        calc_date_6_sale = self.countDateSale(x,calc_date_6,yesterday)
        calc_date_7_sale = self.countDateSale(x,calc_date_7,yesterday)
        sale_date_sale = 0.001
        for i in range(0,recent_order_forbid_date_cnt):
            sale_date_tmp = self.calDeltaDate(sale_date, i)
            sale_date_sale_tmp = self.countDateSale(x,sale_date_tmp,yesterday)
            sale_date_sale += sale_date_sale_tmp
        return calc_date_sale,yesterday_sale,tomorrow_sale,after_tomorrow_sale,sale_date_sale,calc_date_4_sale,calc_date_5_sale,calc_date_6_sale,calc_date_7_sale
    
    def calDeltaDate(self, ds, delta):
        date = datetime.datetime.strptime(str(ds), "%Y%m%d")
        biz_date = date + datetime.timedelta(days=delta)
        str_biz_date = biz_date.strftime("%Y%m%d")
        return str_biz_date
    
    def spec(self, x, new_recommend_num, transfer_dic, order_unit_code, hood_flag):
        order_result = float(new_recommend_num)
        unit_denominator = float(transfer_dic['unit_denominator']) if 'unit_denominator' in transfer_dic else 1.0
        unit_molecule = float(transfer_dic['unit_molecule']) if 'unit_molecule' in transfer_dic else 1.0
        round_unit_code = x['round_unit_code']
        round_safe = float(x['round_safe'])
        round_threshold = float(x['round_threshold'])

        order_result_with_spec = (order_result * unit_denominator) / unit_molecule

        #### 空值处理
        #### 增加逻辑 二舍三入
        try:
            order_result_with_spec_floor = math.floor(order_result_with_spec)
        except Exception:
            order_result_with_spec_floor = 0

        order_result_with_spec_dec = round(order_result_with_spec - order_result_with_spec_floor, 2)

        if x['material_code'] in (
                '4016895', '4032828', '4700095', '4732881', '1002112', '4003303') or hood_flag == 'min':
            order_result_with_spec = math.ceil(order_result_with_spec)
        else:
            if order_result_with_spec_dec < 0.4:
                order_result_with_spec = order_result_with_spec_floor
            else:
                order_result_with_spec = math.ceil(order_result_with_spec)

        # 处理订货数按门店期望适配更高规格标准，10包=1件，当订货数达到阈值，定10包
        order_round = order_result_with_spec / round_safe
        order_round_floor = math.floor(order_round)
        order_round_dec = round(order_round - order_round_floor, 2)
        old_order_result_with_spec = 0
        if round_unit_code == order_unit_code and order_round_dec > round_threshold:
            old_order_result_with_spec = order_result_with_spec
            order_result_with_spec = math.ceil(order_round) * round_safe

        return order_result_with_spec

    def run(self, x):
        im_log = {}
        im_data = json.loads(x["calc_log"])
        hood_sign = False
        method_reason = "没有进行兜底修正"
        new_recommend_num_spec = 0
        order_unit_code = im_data["rslt_spec"]["order_unit_code"]
        transfer_dic = im_data["rslt_spec"]["transfer_dic"]
        spec_order_unit = x['spec_order_unit']  #大小单位订货
        base_recommend1 = x['base_recommend1']  # 推荐订货数(包括历史推荐数)
        base_recommend_count = x['base_recommend_count']  #历史推荐数次数
        fruit_order_type = x['fruit_order_type']
        yesterday = self.calDeltaDate(self.ds, -1)
        calc_date_sale,yesterday_sale,tomorrow_sale,after_tomorrow_sale,sale_date_sale,calc_date_4_sale,calc_date_5_sale,calc_date_6_sale,calc_date_7_sale = self.deal_log(x)
        calc_date_sale_log = {}
        calc_date_sale_log["calc_date_1_sale"] = calc_date_sale
        calc_date_sale_log["calc_date_2_sale"] = tomorrow_sale
        calc_date_sale_log["calc_date_3_sale"] = after_tomorrow_sale
        calc_date_sale_log["calc_date_4_sale"] = calc_date_4_sale
        calc_date_sale_log["calc_date_5_sale"] = calc_date_5_sale
        calc_date_sale_log["calc_date_6_sale"] = calc_date_6_sale
        calc_date_sale_log["calc_date_7_sale"] = calc_date_7_sale

        if spec_order_unit == '大单位订货' and fruit_order_type == '早截单':
            hood_order_type = '果蔬保鲜大单位订货'
            hood_flag = 'normal'
            recommend_num_spec1 = self.spec(x, base_recommend1, transfer_dic, order_unit_code, hood_flag)
            new_recommend_num_spec = recommend_num_spec1
            hood_sign = 'True'
        elif spec_order_unit == '小单位订货' and fruit_order_type == '早截单':
            hood_order_type = '果蔬保鲜小单位订货'
            hood_flag = 'normal'
            recommend_num_spec2 = self.spec(x, base_recommend1, transfer_dic, order_unit_code, hood_flag)
            new_recommend_num_spec = recommend_num_spec2
            hood_sign = 'True'
        else:
            hood_order_type = '无订货单位'
        # 日志填充
        im_log['hood_sign'] = hood_sign
        im_log['method_reason'] = method_reason
        im_log['new_recommend_num'] = new_recommend_num_spec
        im_log['sale_date_sale'] = sale_date_sale
        im_log['calc_date_sale'] = calc_date_sale
        im_log['tomorrow_sale'] = tomorrow_sale
        im_log['after_tomorrow_sale'] = after_tomorrow_sale
        im_log['yesterday_sale'] = yesterday_sale
        im_log['calc_date_sale_log'] = calc_date_sale_log
        im_log['base_recommend1'] = base_recommend1
        im_log['base_recommend_count'] = base_recommend_count
        im_log['hood_order_type'] = hood_order_type
        im_log['his_recommend']=x['his_recommend']
        im_log['his_recommend_count']=x['his_recommend_count']  
        im_data["hood"] = im_log
        x["calc_log"] = json.dumps(im_data)

        return x[["calc_log", "err_log"]]

if __name__ == '__main__':
    import pandas as pd

    # df = pd.read_csv("data/beginning_inventory_primers.csv")
    df = pd.read_csv("data/tmp.txt", sep='\t')
    ds = "20230928"
    # df["calc_log"] = "{}"
    # df["err_log"] = "{}"
    model = strategyHoodPrimers(ds)
    model.calc(df)