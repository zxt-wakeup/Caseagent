#!/usr/bin/env python
# coding: utf-8
import json, datetime
from strategyBase import strategyBase


class strategyBeginningInventory(strategyBase):
    def __init__(self, ds):
        super(strategyBeginningInventory, self).__init__(ds)

    def run(self, x):
        im_data = json.loads(x["calc_log"])
        err_data = json.loads(x["err_log"])
        data_logistic = json.loads(x["logistic"])
        leading_time = data_logistic["leading_time"]
        json_ti = json.loads(x["trans_inventory"])
        # 添加近1周 未签收的在途
        trans_inventory_all = 0
        str_calc_date = self.calc_date
        calc_date = datetime.datetime.strptime(str_calc_date, "%Y%m%d")

        data_spec = json.loads(x["spec"])
        is_deal_busi_day = x["is_deal_busi_day"]
        day_nums = int(x["day_nums"])
        ZS_flag = 'false'
        if len(x["spec"]) > 2:
            for data_spec_a in data_spec["spec"]:
                if data_spec_a["business_type"] == 'ZS':
                    ZS_flag = 'true'
                else:
                    pass
        #直送品固定当天用，有配置的按配置使用，默认明天使用
        if ZS_flag ==  'true':
            leading_time_new = leading_time + 0
        elif is_deal_busi_day == '是':
            leading_time_new = leading_time + int(day_nums)
        else:
            leading_time_new = leading_time + 1


        for i in range(-7, leading_time_new):
            biz_date = calc_date + datetime.timedelta(days=i)
            str_biz_date = datetime.datetime.strftime(biz_date, "%Y%m%d")
            trans_inventory = json_ti[str_biz_date][
                "unsigned_inventory"] if str_biz_date in json_ti and "unsigned_inventory" in json_ti[
                str_biz_date] else 0
            trans_inventory_all += trans_inventory

        err_log = {}
        im_log = {}

        im_log["status"] = 1
        im_log["beginning_inventory"] = 0
        im_log["trans_inventory"] = json_ti
        im_log["trans_inventory_all"] = trans_inventory_all
        im_data["fc_inv"] = im_log

        err_log["status"] = 1
        err_data["fc_inv"] = err_log

        x["calc_log"] = json.dumps(im_data)
        x["err_log"] = json.dumps(err_data)

        return x[["calc_log", "err_log"]]

        print("strategyBeginningInventory")

    def fixData(self, x):
        pass


class strategyBeginningInventoryInvLevel(strategyBase):
    def __init__(self, ds):
        super(strategyBeginningInventoryInvLevel, self).__init__(ds)

    def fixData(self, x):
        err_log = {}
        if len(str(x["fc_list"])) == 2:
            err_log["status"] = 1
            err_log["fc_list"] = x["fc_list"]
            status = 1
        else:
            status = 0
        return status, err_log

    def run(self, x):
        status, err_log = self.fixData(x)
        im_data = json.loads(x["calc_log"])
        err_data = json.loads(x["err_log"])
        data_logistic = json.loads(x["logistic"])
        data_spec = json.loads(x["spec"])

        # json_f = json.loads(x["forecast"])
        json_fc_list = json.loads(x["fc_list"]) if x['fc_list'] == x['fc_list'] else {}
        json_ti = json.loads(x["trans_inventory"])
        im_log = {}
        str_calc_date = self.calc_date
        calc_date = datetime.datetime.strptime(str_calc_date, "%Y%m%d")
        order_type = '水位线法'

        ####增加ZS品交期提前的逻辑，所有直送品定为：今天定，明天到
        leading_time = data_logistic["leading_time"]
        leading_time_fc = leading_time
        #leading_time_tr = leading_time

        #计算是否当天到当天用 1016 海南仓限定
        is_deal_busi_day = x["is_deal_busi_day"]
        day_nums = int(x["day_nums"])
        ZS_flag = 'false'
        if len(x["spec"]) > 2:
            for data_spec_a in data_spec["spec"]:
                if data_spec_a["business_type"] == 'ZS':
                    ZS_flag = 'true'
                else:
                    pass
        #直送品固定当天用，有配置的按配置使用，默认明天使用
        if ZS_flag ==  'true':
            leading_time_new = leading_time + 0
        elif is_deal_busi_day == '是':
            leading_time_new = leading_time + int(day_nums)
        else:
            leading_time_new = leading_time + 1

        forecast_inventory = x["real_inventory"]
        trans_inventory_all = 0
        trans_inventory_all_real_8 = 0
        # 添加近1周 未签收的在途
        for i in range(-7, leading_time_new):
            biz_date = calc_date + datetime.timedelta(days=i)
            str_biz_date = datetime.datetime.strftime(biz_date, "%Y%m%d")
            trans_inventory = json_ti[str_biz_date][
                "unsigne_inventory_signfor"] if str_biz_date in json_ti and "unsigne_inventory_signfor" in json_ti[
                str_biz_date] else 0
            trans_inventory_real = float(json_ti[str_biz_date][
                                    "unsigned_inventory"]) if str_biz_date in json_ti and "unsigned_inventory" in \
                                                                    json_ti[
                                                                        str_biz_date] else 0
            trans_inventory_all_real_8 += trans_inventory_real
            trans_inventory_all += trans_inventory
            forecast_inventory += trans_inventory
        #消耗品
        if float(x["if_clutter"]) == 1:
            forecast_inventory = float(x["sales_inventory"])

        if status == 1:
            im_log["status"] = 1
            im_log["beginning_inventory"] = 0
            im_log["inventory"] = x["inventory"]
            im_log["real_inventory"] = x["real_inventory"]
            im_log["trans_inventory"] = json_ti
            im_log["trans_inventory_all"] = trans_inventory_all_real_8
            im_log["leading_time"] = data_logistic["leading_time"]
            # im_log["forecast"] = json_f
            im_log["fc_list"] = json_fc_list
            im_log["real_calc_sell"] = float(x["sell"])
            im_data["fc_inv"] = im_log
            im_data['order_type'] = order_type
            x["calc_log"] = json.dumps(im_data)
            err_data["fc_inv"] = err_log
            x["err_log"] = json.dumps(err_data)
            return x[["calc_log", "err_log"]]

        

        # 不预估到货周期的销量
        im_log["status"] = 0
        im_log["beginning_inventory"] = forecast_inventory
        im_log["inventory"] = x["inventory"]
        im_log["real_inventory"] = x["real_inventory"]
        im_log["trans_inventory"] = json_ti
        im_log["trans_inventory_all"] = trans_inventory_all_real_8
        im_log["leading_time"] = leading_time
        # im_log["forecast"] = json_f
        im_log["fc_list"] = json_fc_list
        im_log["real_calc_sell"] = float(x["sell"])
        im_data["fc_inv"] = im_log
        im_data['order_type'] = order_type
        x["calc_log"] = json.dumps(im_data)
        x["err_log"] = json.dumps(err_data)
        return x[["calc_log", "err_log"]]


# 酒水订货策略, 冷藏品
class strategyBeginningInventoryWine(strategyBase):
    def __init__(self, ds):
        super(strategyBeginningInventoryWine, self).__init__(ds)

    def fixData(self, x):
        err_log = {}
        rount_categories = x["route_categories"]
        if len(str(x["fc_list"])) == 2:
            err_log["status"] = 1
            err_log["fc_list"] = x["fc_list"]
            status = 1
        elif rount_categories == 'default':
            status = 1
        else:
            status = 0
        return status, err_log

    def run(self, x):
        status, err_log = self.fixData(x)
        im_data = json.loads(x["calc_log"])
        err_data = json.loads(x["err_log"])
        data_logistic = json.loads(x["logistic"])
        data_spec = json.loads(x["spec"])
        # json_f = json.loads(x["forecast"])
        json_fc_list = json.loads(x["fc_list"]) if x['fc_list'] == x['fc_list'] else {}
        json_ti = json.loads(x["trans_inventory"])
        residue = x["residue"]
        work_time = x["work_time"]
        im_log = {}
        str_calc_date = self.calc_date
        calc_date = datetime.datetime.strptime(str_calc_date, "%Y%m%d")
        rount_categories = x["route_categories"]

        leading_time = data_logistic["leading_time"]
        is_deal_busi_day = x["is_deal_busi_day"]
        day_nums = int(x["day_nums"])
        ZS_flag = 'false'
        if len(x["spec"]) > 2:
            for data_spec_a in data_spec["spec"]:
                if data_spec_a["business_type"] == 'ZS' and data_spec_a["new_business_type"] != '物流':
                    ZS_flag = 'true'
                else:
                    pass
        #直送品固定当天用，有配置的按配置使用，默认明天使用
        if ZS_flag ==  'true':
            leading_time_new = leading_time + 0
        elif is_deal_busi_day == '是':
            leading_time_new = leading_time + int(day_nums)
        else:
            leading_time_new = leading_time + 1

        forecast_inventory = x["inventory"]
        trans_inventory_all = 0
        # 添加近1周 未签收的在途
        for i in range(-7, leading_time_new):
            biz_date = calc_date + datetime.timedelta(days=i)
            str_biz_date = datetime.datetime.strftime(biz_date, "%Y%m%d")
            trans_inventory = float(json_ti[str_biz_date][
                "unsigned_inventory"]) if str_biz_date in json_ti and "unsigned_inventory" in json_ti[
                str_biz_date] else 0
            trans_inventory_all += trans_inventory
            forecast_inventory += trans_inventory

        if status == 1 and rount_categories != 'default':
            im_log["status"] = 1
            im_log["beginning_inventory"] = 0
            im_log["inventory"] = x["inventory"]
            im_log["real_inventory"] = x["real_inventory"]
            im_log["trans_inventory"] = json_ti
            im_log["trans_inventory_all"] = trans_inventory_all
            im_log["leading_time"] = data_logistic["leading_time"]
            # im_log["forecast"] = json_f
            im_log["fc_list"] = json_fc_list
            im_log["real_calc_sell"] = float(x["sell"])
            im_data["fc_inv"] = im_log
            x["calc_log"] = json.dumps(im_data)
            err_data["fc_inv"] = err_log
            x["err_log"] = json.dumps(err_data)
            return x[["calc_log", "err_log"]]

        

        # 计算到货周期的销量
        for i in range(0, leading_time_new):
            biz_date = calc_date + datetime.timedelta(days=i)
            str_biz_date = datetime.datetime.strftime(biz_date, "%Y%m%d")
            fc_list = json.loads(json_fc_list[str_biz_date]) if str_biz_date in json_fc_list else {
                "forecast_qty": 0.0}
            forecast_qty = float(fc_list["forecast_qty"])

            forecast_inventory -= forecast_qty

        # 判断今日已出库是否大于今日预测
        fc_list = json.loads(json_fc_list[str_calc_date]) if str_calc_date in json_fc_list else {
            "forecast_qty": 0.0}
        fc_calc_sell = float(fc_list["forecast_qty"])
        real_calc_sell = float(x["sell"])
        if real_calc_sell > fc_calc_sell:
            busi_sell_buff = real_calc_sell - fc_calc_sell
        else:
            busi_sell_buff = 0
        forecast_inventory = forecast_inventory - busi_sell_buff

        forecast_inventory = max(0, forecast_inventory)
        #消耗品
        if float(x["if_clutter"]) == 1:
            forecast_inventory = float(x["sales_inventory"])

        im_log["status"] = 0
        im_log["beginning_inventory"] = forecast_inventory
        im_log["inventory"] = x["inventory"]
        im_log["real_inventory"] = x["real_inventory"]
        im_log["trans_inventory"] = json_ti
        im_log["trans_inventory_all"] = trans_inventory_all
        im_log["leading_time"] = leading_time
        # im_log["non_daily_leading_time"] = x['non_daily_leading_time']
        # im_log["forecast"] = json_f
        im_log["fc_list"] = json_fc_list
        im_log["real_calc_sell"] = float(x["sell"])
        im_data["fc_inv"] = im_log
        x["calc_log"] = json.dumps(im_data)
        x["err_log"] = json.dumps(err_data)
        return x[["calc_log", "err_log"]]


# 冻品订货策略
class strategyBeginningInventoryFrozen(strategyBase):
    def __init__(self, ds):
        super(strategyBeginningInventoryFrozen, self).__init__(ds)

    def fixData(self, x):
        err_log = {}
        rount_categories = x["route_categories"]
        if len(str(x["fc_list"])) == 2:
            err_log["status"] = 1
            err_log["fc_list"] = x["fc_list"]
            status = 1
        elif rount_categories == 'default':
            status = 1
        else:
            status = 0
        return status, err_log

    def run(self, x):
        status, err_log = self.fixData(x)
        im_data = json.loads(x["calc_log"])
        err_data = json.loads(x["err_log"])
        data_logistic = json.loads(x["logistic"])
        data_spec = json.loads(x["spec"])
        # json_f = json.loads(x["forecast"])
        json_fc_list = json.loads(x["fc_list"]) if x['fc_list'] == x['fc_list'] else {}
        json_ti = json.loads(x["trans_inventory"])
        work_time = x["work_time"]
        im_log = {}
        rount_categories = x["route_categories"]

        str_calc_date = self.calc_date
        calc_date = datetime.datetime.strptime(str_calc_date, "%Y%m%d")

        # 冻品的交期需要+1，解冻时间
        leading_time = data_logistic["leading_time"] + int(work_time)
        ####增加ZS品交期提前的逻辑，所有直送品定为：今天定，明天到
        # if len(x["spec"]) > 2:
        #     for data_spec_a in data_spec["spec"]:
        #         if data_spec_a["business_type"] == 'ZS':
        #             leading_time = 0
        #         else:
        #             pass

        #计算是否当天到当天用 1016 海南仓限定
        is_deal_busi_day = x["is_deal_busi_day"]
        day_nums = int(x["day_nums"])
        ZS_flag = 'false'
        if len(x["spec"]) > 2:
            for data_spec_a in data_spec["spec"]:
                if data_spec_a["business_type"] == 'ZS':
                    ZS_flag = 'true'
                else:
                    pass
        #直送品固定当天用，有配置的按配置使用，默认明天使用
        if ZS_flag ==  'true':
            leading_time_new = leading_time + 0
        elif is_deal_busi_day == '是':
            leading_time_new = leading_time + int(day_nums)
        else:
            leading_time_new = leading_time + 1

        forecast_inventory = x["inventory"]
        trans_inventory_all = 0
        trans_inventory_all_real = 0
        for i in range(-7, leading_time_new):
            biz_date = calc_date + datetime.timedelta(days=i)
            str_biz_date = datetime.datetime.strftime(biz_date, "%Y%m%d")
            fc_list = json.loads(json_fc_list[str_biz_date]) if str_biz_date in json_fc_list else {
                "forecast_qty": 0.0}
            forecast_qty = float(fc_list["forecast_qty"])
            trans_inventory = float(json_ti[str_biz_date][
                "unsigned_inventory"]) if str_biz_date in json_ti and "unsigned_inventory" in json_ti[
                str_biz_date] else 0
            trans_inventory_real = float(json_ti[str_biz_date][
                "unsigne_inventory_signfor"]) if str_biz_date in json_ti and "unsigne_inventory_signfor" in json_ti[
                str_biz_date] else 0
            trans_inventory_all += trans_inventory
            trans_inventory_all_real += trans_inventory_real
            forecast_inventory += trans_inventory - forecast_qty

        if status == 1 and rount_categories != 'default':
            im_log["status"] = 1
            im_log["beginning_inventory"] = 0
            im_log["inventory"] = x["inventory"]
            im_log["real_inventory"] = x["real_inventory"]
            im_log["trans_inventory"] = json_ti
            im_log["trans_inventory_all"] = trans_inventory_all
            im_log["leading_time"] = data_logistic["leading_time"]
            # im_log["forecast"] = json_f
            im_log["fc_list"] = json_fc_list
            im_log["real_calc_sell"] = float(x["sell"])
            im_data["fc_inv"] = im_log
            x["calc_log"] = json.dumps(im_data)
            err_data["tgt_inv"] = err_log
            x["err_log"] = json.dumps(err_data)
            return x[["calc_log", "err_log"]]
        

        # 判断今日已出库是否大于今日预测
        fc_list = json.loads(json_fc_list[str_calc_date]) if str_calc_date in json_fc_list else {
            "forecast_qty": 0.0}
        fc_calc_sell = float(fc_list["forecast_qty"])
        real_calc_sell = float(x["sell"])
        if real_calc_sell > fc_calc_sell:
            busi_sell_buff = real_calc_sell - fc_calc_sell
        else:
            busi_sell_buff = 0
        forecast_inventory = forecast_inventory - busi_sell_buff

        forecast_inventory = max(0, forecast_inventory)
        #消耗品
        if float(x["if_clutter"]) == 1:
            forecast_inventory = float(x["sales_inventory"])

        im_log["status"] = 0 if rount_categories != 'default' else 1
        im_log["beginning_inventory"] = forecast_inventory
        im_log["inventory"] = x["inventory"]
        im_log["real_inventory"] = x["real_inventory"]
        im_log["trans_inventory"] = json_ti
        im_log["trans_inventory_all"] = trans_inventory_all
        im_log["trans_inventory_real"] = trans_inventory_real
        im_log["leading_time"] = leading_time
        # im_log["forecast"] = json_f
        im_log["fc_list"] = json_fc_list
        im_log["real_calc_sell"] = float(x["sell"])
        im_data["fc_inv"] = im_log
        x["calc_log"] = json.dumps(im_data)
        x["err_log"] = json.dumps(err_data)
        return x[["calc_log", "err_log"]]


# 锅底订货策略
class strategyBeginningInventoryPrimers(strategyBase):
    def __init__(self, ds):
        super(strategyBeginningInventoryPrimers, self).__init__(ds)

    def fixData(self, x):
        err_log = {}
        if len(str(x["fc_list"])) == 2:
            err_log["status"] = 1
            err_log["fc_list"] = x["fc_list"]
            status = 1
        else:
            status = 0
        return status, err_log

    def run(self, x):
        status, err_log = self.fixData(x)
        im_data = json.loads(x["calc_log"])
        err_data = json.loads(x["err_log"])
        data_logistic = json.loads(x["logistic"])
        data_spec = json.loads(x["spec"])
        # json_f = json.loads(x["forecast"])
        json_fc_list = json.loads(x["fc_list"]) if x['fc_list'] == x['fc_list'] else {}
        json_ti = json.loads(x["trans_inventory"])
        im_log = {}

        str_calc_date = self.calc_date
        calc_date = datetime.datetime.strptime(str_calc_date, "%Y%m%d")

        ####增加ZS品交期提前的逻辑，所有直送品定为：今天定，明天到
        leading_time = data_logistic["leading_time"]
        # 非日配交货周期更新
        # if x['non_daily_leading_time'] != 0:
        #     leading_time = int(x['non_daily_leading_time'])
        leading_time_fc = leading_time
        #leading_time_tr = leading_time

        #计算是否当天到当天用 1016 海南仓限定
        is_deal_busi_day = x["is_deal_busi_day"]
        day_nums = int(x["day_nums"])
        ZS_flag = 'false'
        if len(x["spec"]) > 2:
            for data_spec_a in data_spec["spec"]:
                if data_spec_a["business_type"] == 'ZS':
                    ZS_flag = 'true'
                else:
                    pass
        #直送品固定当天用，有配置的按配置使用，默认明天使用
        if ZS_flag ==  'true':
            leading_time_new = leading_time + 0
        elif is_deal_busi_day == '是':
            leading_time_new = leading_time + int(day_nums)
        else:
            leading_time_new = leading_time + 1

        forecast_inventory = x["inventory"]
        trans_inventory_all = 0
        # 添加近1周 未签收的在途
        for i in range(-7, leading_time_new):
            biz_date = calc_date + datetime.timedelta(days=i)
            str_biz_date = datetime.datetime.strftime(biz_date, "%Y%m%d")
            trans_inventory = float(json_ti[str_biz_date][
                "unsigned_inventory"]) if str_biz_date in json_ti and "unsigned_inventory" in json_ti[
                str_biz_date] else 0
            trans_inventory_all += trans_inventory
            forecast_inventory += trans_inventory

        if status == 1:
            im_log["status"] = 1
            im_log["beginning_inventory"] = 0
            im_log["inventory"] = x["inventory"]
            im_log["real_inventory"] = x["real_inventory"]
            im_log["trans_inventory"] = json_ti
            im_log["trans_inventory_all"] = trans_inventory_all
            im_log["leading_time"] = data_logistic["leading_time"]
            # im_log["forecast"] = json_f
            im_log["fc_list"] = json_fc_list
            im_log["real_calc_sell"] = float(x["sell"])
            im_data["fc_inv"] = im_log
            x["calc_log"] = json.dumps(im_data)
            err_data["fc_inv"] = err_log
            x["err_log"] = json.dumps(err_data)
            return x[["calc_log", "err_log"]]

            # 计算到货周期的销量
        for i in range(0, leading_time_fc + 1):
            biz_date = calc_date + datetime.timedelta(days=i)
            str_biz_date = datetime.datetime.strftime(biz_date, "%Y%m%d")
            fc_list = json.loads(json_fc_list[str_biz_date]) if str_biz_date in json_fc_list else {
                "forecast_qty": 0.0}
            forecast_qty = float(fc_list["forecast_qty"])
            forecast_inventory -= forecast_qty

        # 判断今日已出库是否大于今日预测
        fc_list = json.loads(json_fc_list[str_calc_date]) if str_calc_date in json_fc_list else {
            "forecast_qty": 0.0}
        fc_calc_sell = float(fc_list["forecast_qty"])
        real_calc_sell = float(x["sell"])
        if real_calc_sell > fc_calc_sell:
            busi_sell_buff = real_calc_sell - fc_calc_sell
        else:
            busi_sell_buff = 0
        forecast_inventory = forecast_inventory - busi_sell_buff

        forecast_inventory = max(0, forecast_inventory)
        #消耗品
        if float(x["if_clutter"]) == 1:
            forecast_inventory = float(x["sales_inventory"])

        im_log["status"] = 0
        im_log["beginning_inventory"] = forecast_inventory
        im_log["inventory"] = x["inventory"]
        im_log["real_inventory"] = x["real_inventory"]
        im_log["trans_inventory"] = json_ti
        im_log["trans_inventory_all"] = trans_inventory_all
        im_log["leading_time"] = leading_time
        # im_log["non_daily_leading_time"] = x['non_daily_leading_time']
        # im_log["forecast"] = json_f
        im_log["fc_list"] = json_fc_list
        im_log["real_calc_sell"] = float(x["sell"])
        im_data["fc_inv"] = im_log
        x["calc_log"] = json.dumps(im_data)
        x["err_log"] = json.dumps(err_data)
        return x[["calc_log", "err_log"]]


# 成品菜订货策略
class strategyBeginningInventoryIkms(strategyBase):
    def __init__(self, ds):
        super(strategyBeginningInventoryIkms, self).__init__(ds)

    def fixData(self, x):
        err_log = {}
        if len(str(x["fc_list"])) == 2:
            err_log["status"] = 1
            err_log["fc_list"] = x["fc_list"]
            status = 1
        else:
            status = 0
        return status, err_log

    def run(self, x):
        status, err_log = self.fixData(x)
        im_data = json.loads(x["calc_log"])
        err_data = json.loads(x["err_log"])
        data_logistic = json.loads(x["logistic"])
        data_spec = json.loads(x["spec"])
        # json_f = json.loads(x["forecast"])
        json_fc_list = json.loads(x["fc_list"]) if x['fc_list'] == x['fc_list'] else {}
        json_ti = json.loads(x["trans_inventory"])
        # json_oi = json.loads(x["overdue_inventory"])
        im_log = {}

        str_calc_date = self.calc_date
        calc_date = datetime.datetime.strptime(str_calc_date, "%Y%m%d")

        ####增加ZS品交期提前的逻辑，所有直送品定为：今天定，明天到
        leading_time = data_logistic["leading_time"]
        leading_time_fc = leading_time
        #leading_time_tr = leading_time
        
        #计算是否当天到当天用 1016 海南仓限定 
        is_deal_busi_day = x["is_deal_busi_day"]
        day_nums = int(x["day_nums"])
        ZS_flag = 'false'
        if len(x["spec"]) > 2:
            for data_spec_a in data_spec["spec"]:
                if data_spec_a["business_type"] == 'ZS':
                    ZS_flag = 'true'
                else:
                    pass
        #直送品固定当天用，有配置的按配置使用，默认明天使用
        if ZS_flag ==  'true':
            leading_time_new = leading_time + 0
        elif is_deal_busi_day == '是':
            leading_time_new = leading_time + int(day_nums)
        else:
            leading_time_new = leading_time + 1

        forecast_inventory = x["real_inventory"]
        overdue_calc_all = 0
        trans_inventory_all = 0
        # 计算到货周期的销量
        for i in range(0,leading_time_new):
            biz_date = calc_date + datetime.timedelta(days=i)
            str_biz_date = datetime.datetime.strftime(biz_date, "%Y%m%d")
            # 在途
            trans_inventory = float(json_ti[str_biz_date][
                "unsigned_inventory"]) if str_biz_date in json_ti and "unsigned_inventory" in json_ti[
                str_biz_date] else 0
            # 预测
            fc_list = json.loads(json_fc_list[str_biz_date]) if str_biz_date in json_fc_list else {
                "forecast_qty": 0.0}
            forecast_qty = float(fc_list["forecast_qty"])
            # 取出今日、明日过保数量
            overdue_qty = 0
            # overdue_qty = json_oi[str_biz_date]["qty"] if str_biz_date in json_oi and "qty" in json_oi[
            #     str_biz_date] else 0

            # 计算销售日计算之后的销量：订货日预测-当天实际销量
            calc_sell = float(x["sell"]) if str_biz_date == str_calc_date else 0.0
            forecast_qty = max(forecast_qty - calc_sell, 0)

            # 当天要出库数量
            out = max(forecast_qty, overdue_qty)

            overdue_calc_all += overdue_qty
            trans_inventory_all += trans_inventory
            forecast_inventory += trans_inventory
            forecast_inventory -= out

        if status == 1:
            im_log["status"] = 1
            im_log["beginning_inventory"] = 0
            im_log["inventory"] = x["inventory"]
            im_log["trans_inventory"] = json_ti
            im_log["trans_inventory_all"] = trans_inventory_all
            im_log["leading_time"] = data_logistic["leading_time"]
            # im_log["forecast"] = json_f
            im_log["fc_list"] = json_fc_list
            im_log["real_calc_sell"] = float(x["sell"])
            im_data["fc_inv"] = im_log
            x["calc_log"] = json.dumps(im_data)
            err_data["fc_inv"] = err_log
            x["err_log"] = json.dumps(err_data)
            return x[["calc_log", "err_log"]]
        

        forecast_inventory = max(0, forecast_inventory)
        #消耗品
        if float(x["if_clutter"]) == 1:
            forecast_inventory = float(x["sales_inventory"])

        im_log["status"] = 0
        im_log["beginning_inventory"] = forecast_inventory
        im_log["inventory"] = x["real_inventory"]
        im_log["real_inventory"] = x["real_inventory"]
        im_log["overdue_calc_qty"] = overdue_calc_all
        im_log["trans_inventory"] = json_ti
        im_log["trans_inventory_all"] = trans_inventory_all
        # im_log["overdue_inventory"] = json_oi
        im_log["leading_time"] = leading_time
        im_log["fc_list"] = json_fc_list
        im_log["real_calc_sell"] = float(x["sell"])
        im_data["fc_inv"] = im_log
        x["calc_log"] = json.dumps(im_data)
        x["err_log"] = json.dumps(err_data)
        return x[["calc_log", "err_log"]]


# 出库法订货策略
class strategyBeginningInventoryOut(strategyBase):
    def __init__(self, ds):
        super(strategyBeginningInventoryOut, self).__init__(ds)

    def fixData(self, x):
        err_log = {}
        if len(str(x["fc_list"])) == 2:
            err_log["status"] = 1
            err_log["fc_list"] = x["fc_list"]
            status = 1
        else:
            status = 0
        return status, err_log

    def run(self, x):
        status, err_log = self.fixData(x)
        im_data = json.loads(x["calc_log"])
        err_data = json.loads(x["err_log"])
        data_logistic = json.loads(x["logistic"])
        data_spec = json.loads(x["spec"])
        residue = x["residue"]
        # json_f = json.loads(x["forecast"])
        json_fc_list = json.loads(x["fc_list"]) if x['fc_list'] == x['fc_list'] else {}
        json_ti = json.loads(x["trans_inventory"])
        im_log = {}

        str_calc_date = self.calc_date
        calc_date = datetime.datetime.strptime(str_calc_date, "%Y%m%d")

        ####增加ZS品交期提前的逻辑，所有直送品定为：今天定，明天到
        leading_time = data_logistic["leading_time"]
        leading_time_fc = leading_time
        #leading_time_tr = leading_time
        
        #计算是否当天到当天用 1016 海南仓限定
        is_deal_busi_day = x["is_deal_busi_day"]
        day_nums = int(x["day_nums"])
        ZS_flag = 'false'
        if len(x["spec"]) > 2:
            for data_spec_a in data_spec["spec"]:
                if data_spec_a["business_type"] == 'ZS':
                    ZS_flag = 'true'
                else:
                    pass
        #直送品固定当天用，有配置的按配置使用，默认明天使用
        if ZS_flag ==  'true':
            leading_time_new = leading_time + 0
        elif is_deal_busi_day == '是':
            leading_time_new = leading_time + int(day_nums)
        else:
            leading_time_new = leading_time + 1

        forecast_inventory = residue
        trans_inventory_all = 0
        # 添加近1周 未签收的在途
        for i in range(0, leading_time_new):
            biz_date = calc_date + datetime.timedelta(days=i)
            str_biz_date = datetime.datetime.strftime(biz_date, "%Y%m%d")
            trans_inventory = float(json_ti[str_biz_date][
                "unsigned_inventory"]) if str_biz_date in json_ti and "unsigned_inventory" in json_ti[
                str_biz_date] else 0
            fc_list = json.loads(json_fc_list[str_biz_date]) if str_biz_date in json_fc_list else {
                "forecast_qty": 0.0}
            forecast_qty = float(fc_list["forecast_qty"])
            forecast_inventory = forecast_inventory - forecast_qty if forecast_inventory > forecast_qty else 0.0
            trans_inventory_all += trans_inventory
            forecast_inventory += trans_inventory
        #消耗品
        if float(x["if_clutter"]) == 1:
            forecast_inventory = float(x["sales_inventory"])

        if status == 1:
            im_log["status"] = 1
            im_log["beginning_inventory"] = 0
            im_log["inventory"] = x["inventory"]
            im_log["real_inventory"] = x["real_inventory"]
            im_log["trans_inventory"] = json_ti
            im_log["trans_inventory_all"] = trans_inventory_all
            im_log["leading_time"] = data_logistic["leading_time"]
            # im_log["forecast"] = json_f
            im_log["fc_list"] = json_fc_list
            im_log["real_calc_sell"] = float(x["sell"])
            im_data["fc_inv"] = im_log
            x["calc_log"] = json.dumps(im_data)
            err_data["fc_inv"] = err_log
            x["err_log"] = json.dumps(err_data)
            return x[["calc_log", "err_log"]]

        im_log["status"] = 0
        im_log["beginning_inventory"] = forecast_inventory
        im_log["inventory"] = x["inventory"]
        im_log["real_inventory"] = x["real_inventory"]
        im_log["trans_inventory"] = json_ti
        im_log["trans_inventory_all"] = trans_inventory_all
        im_log["leading_time"] = leading_time
        # im_log["forecast"] = json_f
        im_log["fc_list"] = json_fc_list
        im_log["real_calc_sell"] = float(x["sell"])
        im_data["fc_inv"] = im_log
        x["calc_log"] = json.dumps(im_data)
        x["err_log"] = json.dumps(err_data)
        return x[["calc_log", "err_log"]]


# 短保品
class strategyBeginningInventoryShort(strategyBase):
    def __init__(self, ds):
        super(strategyBeginningInventoryShort, self).__init__(ds)

    def fixData(self, x):
        err_log = {}
        if len(str(x["fc_list"])) == 2:
            err_log["status"] = 1
            err_log["fc_list"] = x["fc_list"]
            status = 1
        else:
            status = 0
        return status, err_log

    def run(self, x):
        status, err_log = self.fixData(x)
        im_data = json.loads(x["calc_log"])
        err_data = json.loads(x["err_log"])
        data_logistic = json.loads(x["logistic"])
        data_spec = json.loads(x["spec"])
        # json_f = json.loads(x["forecast"])
        json_fc_list = json.loads(x["fc_list"]) if x['fc_list'] == x['fc_list'] else {}
        json_ti = json.loads(x["trans_inventory"])
        residue = x["residue"]
        work_time = x["work_time"]
        im_log = {}

        str_calc_date = self.calc_date
        calc_date = datetime.datetime.strptime(str_calc_date, "%Y%m%d")

        ####增加ZS品交期提前的逻辑，所有直送品定为：今天定，明天到
        leading_time = data_logistic["leading_time"]
        # 非日配交货周期更新
        # if x['non_daily_leading_time'] != 0:
        #     leading_time = int(x['non_daily_leading_time'])
        leading_time_fc = leading_time
        #leading_time_tr = leading_time
        
        #计算是否当天到当天用 1016 海南仓限定
        is_deal_busi_day = x["is_deal_busi_day"]
        day_nums = int(x["day_nums"])
        ZS_flag = 'false'
        if len(x["spec"]) > 2:
            for data_spec_a in data_spec["spec"]:
                if data_spec_a["business_type"] == 'ZS':
                    ZS_flag = 'true'
                else:
                    pass
        #直送品固定当天用，有配置的按配置使用，默认明天使用
        if ZS_flag ==  'true':
            leading_time_new = leading_time + 0
        elif is_deal_busi_day == '是':
            leading_time_new = leading_time + int(day_nums)
        else:
            leading_time_new = leading_time + 1

        forecast_inventory = x["inventory"]
        trans_inventory_all = 0

        # 添加近1周 未签收的在途
        for i in range(-3, leading_time_new):
            biz_date = calc_date + datetime.timedelta(days=i)
            str_biz_date = datetime.datetime.strftime(biz_date, "%Y%m%d")
            trans_inventory = float(json_ti[str_biz_date][
                "unsigned_inventory"]) if str_biz_date in json_ti and "unsigned_inventory" in json_ti[
                str_biz_date] else 0
            fc_list = json.loads(json_fc_list[str_biz_date]) if str_biz_date in json_fc_list else {
                "forecast_qty": 0.0}
            forecast_qty = float(fc_list["forecast_qty"])
            forecast_inventory -= forecast_qty
            forecast_inventory = max(forecast_inventory, 0)
            trans_inventory_all += trans_inventory
            forecast_inventory += trans_inventory
        #消耗品
        if float(x["if_clutter"]) == 1:
            forecast_inventory = float(x["sales_inventory"])

        if status == 1:
            im_log["status"] = 1
            im_log["beginning_inventory"] = 0
            im_log["inventory"] = x["inventory"]
            im_log["real_inventory"] = x["real_inventory"]
            im_log["trans_inventory"] = json_ti
            im_log["trans_inventory_all"] = trans_inventory_all
            im_log["leading_time"] = data_logistic["leading_time"]
            # im_log["forecast"] = json_f
            im_log["fc_list"] = json_fc_list
            im_log["real_calc_sell"] = float(x["sell"])
            im_data["fc_inv"] = im_log
            x["calc_log"] = json.dumps(im_data)
            err_data["fc_inv"] = err_log
            x["err_log"] = json.dumps(err_data)
            return x[["calc_log", "err_log"]]
        
        # # 给销售日预计期初加逻辑，超过预测的一半量考虑
        # str_calc_date = self.calc_date
        # calc_date = datetime.datetime.strptime(str_calc_date, "%Y%m%d")
        # leading_time += int(work_time)
        # biz_date = calc_date + datetime.timedelta(days=leading_time + 1)
        # str_biz_date = datetime.datetime.strftime(biz_date, "%Y%m%d")
        # fc_list = json.loads(json_fc_list[str_biz_date]) if str_biz_date in json_fc_list else {
        #     "forecast_qty": 0,
        #     "new_std": 0}
        # forecast_qty, forecast_std = float(fc_list["forecast_qty"]), float(fc_list["new_std"])
        # if forecast_inventory > forecast_qty * 0.5:
        #     forecast_inventory -= forecast_qty * 0.5
        # else:
        #     forecast_inventory = 0

        # if x['material_code'] in ('4034009','4034775'):
        #     forecast_inventory = 0

        im_log["is_short_sku"] = True
        im_log["status"] = 0
        im_log["beginning_inventory"] = forecast_inventory
        im_log["residue"] = residue
        im_log["inventory"] = x["inventory"]
        im_log["real_inventory"] = x["real_inventory"]
        im_log["trans_inventory"] = json_ti
        im_log["trans_inventory_all"] = trans_inventory_all
        im_log["leading_time"] = data_logistic["leading_time"]
        im_log["expiration_date"] = x["safe_day"]
        im_log["fc_list"] = json_fc_list
        im_log["real_calc_sell"] = float(x["sell"])
        im_data["fc_inv"] = im_log
        x["calc_log"] = json.dumps(im_data)
        err_data["fc_inv"] = err_log
        x["err_log"] = json.dumps(err_data)
        return x[["calc_log", "err_log"]]

# 早截单品
class strategyBeginningInventoryCutoff(strategyBase):
    def __init__(self, ds):
        super(strategyBeginningInventoryCutoff, self).__init__(ds)

    def fixData(self, x):
        err_log = {}
        if len(str(x["fc_list"])) == 2:
            err_log["status"] = 1
            err_log["fc_list"] = x["fc_list"]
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
        date_flag = json.loads(date_type_list[date]) if date in date_type_list else [1,1,1,1]
        yesterday_flag = json.loads(date_type_list[yesterday]) if yesterday in date_type_list else [1,1,1,1]
        tommorrow_flag = json.loads(date_type_list[tommorrow]) if tommorrow in date_type_list else [1,1,1,1]
        today_flag = json.loads(date_type_list[today]) if today in date_type_list else [1,1,1,1]
        #高峰和昨日销量取高：今天或明天为周末且昨天不是节日/今天或明天是节日且昨天也是节日
        if ((str(date_flag[0]) == '1' or str(tommorrow_flag[0]) == '1') and str(yesterday_flag[1]) == '0') or (str(date_flag[1]) == '1') or (str(tommorrow_flag[1]) == '1'):
            date_sale = avg_hight_dailysales if avg_hight_dailysales > yesterday_out else yesterday_out
        #高峰：今天或明天是周末且今天明天都不是节日且昨天是节日
        elif ((str(date_flag[0]) == '1' or str(tommorrow_flag[0]) == '1') and str(date_flag[1]) == '0' and str(tommorrow_flag[1]) == '0' and str(yesterday_flag[1]) == '1') :
            date_sale = avg_hight_dailysales
        #低峰和昨日销量取高：昨天、今天、明天都是工作日非节日
        elif str(date_flag[0]) == '0' and str(tommorrow_flag[0]) == '0' and str(date_flag[1]) == '0' and str(tommorrow_flag[1]) == '0' and str(yesterday_flag[0]) == '0' and str(yesterday_flag[1]) == '0' and str(today_flag[0]) == '0' and str(today_flag[1]) == '0':
            date_sale = avg_low_dailysales if avg_low_dailysales > yesterday_out else yesterday_out
        #低峰
        else:
            date_sale = avg_low_dailysales
        
        # 今天或者明天为节假日则预测替换高销
        if (str(date_flag[1]) == '1' or str(tommorrow_flag[1]) == '1') or (date >= '20250120' and date <= '20250211'):
            # 获取当天预测值
            try:
                #print('今天or明天为节假日 预测代替 今天为',date)
                fore = json.loads(json.loads(x['fc_list'])[date])['forecast_qty']
            except:
                #print('没有当天的预测值')
                fore = avg_hight_dailysales
            date_sale = fore
        
        return date_sale

    def run(self, x):
        status, err_log = self.fixData(x)
        im_data = json.loads(x["calc_log"])
        err_data = json.loads(x["err_log"])
        data_logistic = json.loads(x["logistic"])
        data_spec = json.loads(x["spec"])
        json_fc_list = json.loads(x["fc_list"]) if x['fc_list'] == x['fc_list'] else {}
        json_ti = json.loads(x["trans_inventory"])
        residue = x["residue"]
        work_time = x["work_time"]
        leading_time = data_logistic["leading_time"]
        forecast_inventory = max(x["real_inventory"],0)
        im_log = {}
        trans_inventory_all = 0
        str_calc_date = self.calc_date
        calc_date = datetime.datetime.strptime(str_calc_date, "%Y%m%d")
        #昨天
        yesterday = calc_date + datetime.timedelta(days=-1)
        str_yesterday = datetime.datetime.strftime(yesterday, "%Y%m%d")
        #计算是否当天到当天用 1016 海南仓限定
        is_deal_busi_day = x["is_deal_busi_day"]
        day_nums = int(x["day_nums"])
        #计算是否当天到当天用 1016 海南仓限定
        if x["material_code"] in ('4034851','4001923'):
            leading_time_new = leading_time + 0
        elif is_deal_busi_day == '是':
            leading_time_new = leading_time + int(day_nums)
        else:
            leading_time_new = leading_time + 1

        # 添加近1周 未签收的在途,早接单需要多推一天
        for i in range(-3, leading_time_new + 1):
            biz_date = calc_date + datetime.timedelta(days=i)
            str_biz_date = datetime.datetime.strftime(biz_date, "%Y%m%d")
            trans_inventory = float(json_ti[str_biz_date][
                "unsigne_inventory_signfor"]) if str_biz_date in json_ti and "unsigne_inventory_signfor" in json_ti[
                str_biz_date] else 0
            biz_date_sale = self.countDateSale(x,str_biz_date,str_yesterday) if i >= 0 else 0
            #重庆直送品当天交货当天使用，非直送品隔天使用
            if x["material_code"] in ('4034851','4001923'):
                trans_inventory_all += trans_inventory
                forecast_inventory += trans_inventory
                forecast_inventory -= biz_date_sale
                forecast_inventory = max(forecast_inventory, 0)
            else:
                forecast_inventory -= biz_date_sale
                forecast_inventory = max(forecast_inventory, 0)
                trans_inventory_all += trans_inventory
                forecast_inventory += trans_inventory
        #消耗品
        if float(x["if_clutter"]) == 1:
            forecast_inventory = float(x["sales_inventory"])

        if status == 1:
            im_log["status"] = 1
            im_log["beginning_inventory"] = 0
            im_log["inventory"] = x["inventory"]
            im_log["real_inventory"] = x["real_inventory"]
            im_log["trans_inventory"] = json_ti
            im_log["trans_inventory_all"] = trans_inventory_all
            im_log["leading_time"] = data_logistic["leading_time"]
            im_log["fc_list"] = json_fc_list
            im_log["real_calc_sell"] = float(x["sell"])
            im_data["fc_inv"] = im_log
            x["calc_log"] = json.dumps(im_data)
            err_data["fc_inv"] = err_log
            x["err_log"] = json.dumps(err_data)
            return x[["calc_log", "err_log"]]

        #今日高低峰数据
        calc_date_sale = self.countDateSale(x,str_calc_date,str_yesterday)

        im_log["is_short_sku"] = True
        im_log["status"] = 0
        im_log["beginning_inventory"] = forecast_inventory
        im_log["residue"] = residue
        im_log["inventory"] = x["inventory"]
        im_log["real_inventory"] = x["real_inventory"]
        im_log["trans_inventory"] = json_ti
        im_log["trans_inventory_all"] = trans_inventory_all
        im_log["leading_time"] = data_logistic["leading_time"]
        im_log["expiration_date"] = x["safe_day"]
        im_log["fc_list"] = json_fc_list
        im_log["real_calc_sell"] = float(x["sell"])
        im_log["calc_date_sale"] = calc_date_sale
        im_data["fc_inv"] = im_log
        x["calc_log"] = json.dumps(im_data)
        err_data["fc_inv"] = err_log
        x["err_log"] = json.dumps(err_data)
        return x[["calc_log", "err_log"]]

#新品
class strategyBeginningInventoryNewMaterial(strategyBase):
    def __init__(self, ds):
        super(strategyBeginningInventoryNewMaterial, self).__init__(ds)

    def fixData(self, x):
        err_log = {}
        if len(str(x["fc_list"])) == 2:
            err_log["status"] = 1
            err_log["fc_list"] = x["fc_list"]
            status = 1
        else:
            status = 0
        return status, err_log

    def countDateSale(self,x,str_sale_date):
        #预测
        json_fc_list = json.loads(x["fc_list"]) 
        fc_list = json.loads(json_fc_list[str_sale_date]) if str_sale_date in json_fc_list else {"forecast_qty":0, "new_std":0,"divides":"N","claim_loss_ratio":0.0}
        forecast_qty = float(fc_list["forecast_qty"])
        #昨日出库
        new_material_json = json.loads(x["new_material_json"]) 
        real_out = new_material_json["sale_quantity"] if "sale_quantity" in new_material_json else 0
        #上升趋势，要考虑工作日和周末的场景
        trend_tmp = new_material_json["rate"] if "rate" in new_material_json else 1 
        if trend_tmp < 1.2 :
            trend = 1.2
        elif trend_tmp > 1.5:
            trend = 1.5
        else :
            trend = trend_tmp
        #判断日期类型
        str_calc_date = self.calc_date
        calc_date = datetime.datetime.strptime(str_calc_date, "%Y%m%d")
        dyesterday = calc_date + datetime.timedelta(days=-1)
        yesterday = dyesterday.strftime("%Y%m%d")
        date_type_list = json.loads(x['date_type_list']) # 日期类型
        sale_date_flag = json.loads(date_type_list[str_sale_date]) if str_sale_date in date_type_list else [1,1,1,1]
        yesterday_flag = json.loads(date_type_list[yesterday]) if yesterday in date_type_list else [1,1,1,1]
        if ((str(sale_date_flag[0]) == '1' or str(sale_date_flag[1]) == '1') and str(yesterday_flag[0]) == '0' and str(yesterday_flag[1]) == '0'):
            trend = 1.5
        elif (str(sale_date_flag[0]) == '0' and str(sale_date_flag[1]) == '0' and (str(yesterday_flag[0]) == '1' or str(yesterday_flag[1]) == '1')):
            trend = 1 
        else :
            pass

        #第一天使用预测，随后使用实际出库加趋势
        sale_date_sale = real_out * trend if real_out > 0 else forecast_qty
        return sale_date_sale

    def run(self, x):
        status, err_log = self.fixData(x)
        im_data = json.loads(x["calc_log"])
        err_data = json.loads(x["err_log"])
        data_logistic = json.loads(x["logistic"])
        data_spec = json.loads(x["spec"])
        # json_f = json.loads(x["forecast"])
        json_fc_list = json.loads(x["fc_list"]) if x['fc_list'] == x['fc_list'] else {}
        json_ti = json.loads(x["trans_inventory"])
        work_time = x["work_time"]
        im_log = {}
        # 冻品的交期需要+1，解冻时间
        leading_time = data_logistic["leading_time"] + int(work_time)
        str_calc_date = self.calc_date
        calc_date = datetime.datetime.strptime(str_calc_date, "%Y%m%d")
        #计算是否当天到当天用 1016 海南仓限定
        is_deal_busi_day = x["is_deal_busi_day"]
        day_nums = int(x["day_nums"])
        # 添加加工时间（解冻）
        leading_time += int(work_time)
        ZS_flag = 'false'
        if len(x["spec"]) > 2:
            for data_spec_a in data_spec["spec"]:
                if data_spec_a["business_type"] == 'ZS':
                    ZS_flag = 'true'
                else:
                    pass
        #计算是否当天到当天用 1016 海南仓限定
        if ZS_flag ==  'true':
            leading_time_new = leading_time + 0
        elif is_deal_busi_day == '是':
            leading_time_new = leading_time + int(day_nums)
        else:
            leading_time_new = leading_time + 1

        forecast_inventory = x["inventory"]
        trans_inventory_all = 0
        trans_inventory_all_real = 0
        for i in range(-7, leading_time_new):
            biz_date = calc_date + datetime.timedelta(days=i)
            str_biz_date = datetime.datetime.strftime(biz_date, "%Y%m%d")
            trans_inventory = float(json_ti[str_biz_date][
                "unsigned_inventory"]) if str_biz_date in json_ti and "unsigned_inventory" in json_ti[
                str_biz_date] else 0
            trans_inventory_real = float(json_ti[str_biz_date][
                "unsigne_inventory_signfor"]) if str_biz_date in json_ti and "unsigne_inventory_signfor" in json_ti[
                str_biz_date] else 0  
            biz_date_sale = self.countDateSale(x,str_biz_date) if i >= 0 else 0
            trans_inventory_all += trans_inventory
            trans_inventory_all_real += trans_inventory_real
            forecast_inventory -= biz_date_sale
            forecast_inventory = max(forecast_inventory,0) + trans_inventory

        if status == 1:
            im_log["status"] = 1
            im_log["beginning_inventory"] = 0
            im_log["inventory"] = x["inventory"]
            im_log["real_inventory"] = x["real_inventory"]
            im_log["trans_inventory"] = json_ti
            im_log["trans_inventory_all"] = trans_inventory_all
            im_log["leading_time"] = data_logistic["leading_time"]
            im_log["fc_list"] = json_fc_list
            im_log["real_calc_sell"] = float(x["sell"])
            im_data["fc_inv"] = im_log
            x["calc_log"] = json.dumps(im_data)
            err_data["tgt_inv"] = err_log
            x["err_log"] = json.dumps(err_data)
            return x[["calc_log", "err_log"]] 

        # 判断今日已出库是否大于今日预测
        calc_date_sale = self.countDateSale(x,str_calc_date)
        real_calc_sell = float(x["sell"])
        if real_calc_sell > calc_date_sale:
            busi_sell_buff = real_calc_sell - calc_date_sale
        else:
            busi_sell_buff = 0
        forecast_inventory = forecast_inventory - busi_sell_buff

        forecast_inventory = max(0, forecast_inventory)
        #消耗品
        if float(x["if_clutter"]) == 1:
            forecast_inventory = float(x["sales_inventory"])

        im_log["status"] = 0
        im_log["beginning_inventory"] = forecast_inventory
        im_log["inventory"] = x["inventory"]
        im_log["real_inventory"] = x["real_inventory"]
        im_log["trans_inventory"] = json_ti
        im_log["trans_inventory_all"] = trans_inventory_all
        im_log["trans_inventory_real"] = trans_inventory_real
        im_log["leading_time"] = leading_time
        # im_log["forecast"] = json_f
        im_log["fc_list"] = json_fc_list
        im_log["real_calc_sell"] = float(x["sell"])
        im_data["fc_inv"] = im_log
        x["calc_log"] = json.dumps(im_data)
        x["err_log"] = json.dumps(err_data)
        return x[["calc_log", "err_log"]]