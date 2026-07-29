#!/usr/bin/env python
# coding: utf-8
"""所有物料统一执行 strategyHoodShortNew 的 hood 策略。

无论动态路由原来使用 hood、hood_short、hood_short_new、hood_primers、hood_forzen 或 hood_wine，
最终都会实例化同一个 strategyHoodShortNew 类并执行同一套通用库存兜底。

统一处理链路：
基础数据校验 -> 日期参考销量 -> 到货日前库存推演 -> 备货周期需求
-> 安全库存上下限修正 -> 普通规格换算与取整 -> hood 日志回写。
"""

import json, datetime, math
from strategyBase import strategyBase

# ============================================================================
# 【类用途】新版短保通用兜底策略，负责在不识别具体物料身份的前提下修正推荐订货量。
# 【类处理内容】统一校验基础数据，计算日期参考销量，推演到货日前库存，按安全库存上下限增减推荐量，完成规格换算并记录日志。
# ============================================================================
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
        status, hood_error = self.fixData(x)
        im_data = json.loads(x["calc_log"])
        err_data = json.loads(x["err_log"])
        rslt_spec = im_data["rslt_spec"]
        transfer_dic = rslt_spec["transfer_dic"]
        old_recommend_num = float(rslt_spec["order_result_with_spec"])
        unit_denominator = float(transfer_dic.get("unit_denominator", 1.0)) or 1.0
        unit_molecule = float(transfer_dic.get("unit_molecule", 1.0)) or 1.0
        recommend_base = old_recommend_num / unit_denominator * unit_molecule

        date_type_list = json.loads(x["date_type_list"])
        skip_reason = None
        if status == 1:
            skip_reason = "规格、BOM 或上游规格结果异常"
        elif not date_type_list:
            skip_reason = "缺少日期类型"
        elif float(x["avg_hight_dailysales"]) <= 0.1 or float(x["avg_low_dailysales"]) <= 0.1:
            skip_reason = "缺少有效高峰或低峰销量"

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

        leading_time = int(im_data["fc_inv"].get("leading_time", 1))
        if x["is_deal_busi_day"] == "是":
            leading_time += int(x["day_nums"])
        else:
            leading_time += 1
        yesterday = self.calDeltaDate(self.ds, -1)
        sale_date = self.calDeltaDate(self.ds, leading_time)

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

        replenish_days = max(int(im_data["tgt_inv"].get("recent_order_forbid_date_cnt", 1)), 1)
        sale_date_sale = 0.0
        for offset in range(replenish_days):
            current_date = self.calDeltaDate(sale_date, offset)
            sale_date_sale += self.countDateSale(x, current_date, yesterday)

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
        
# 默认 hood 路由统一进入新版通用兜底。
strategyHood = strategyHoodShortNew

# 旧版短保路由统一进入新版通用兜底，不恢复旧版短保实现。
strategyHoodShort = strategyHoodShortNew

# 锅底路由统一进入新版通用兜底。
strategyHoodPrimers = strategyHoodShortNew

# 冻品路由统一进入新版通用兜底；保留原项目 Forzen 拼写以兼容配置。
strategyHoodForzen = strategyHoodShortNew

# 果蔬、酒水、早截单等 wine 路由统一进入新版通用兜底。
strategyHoodWine = strategyHoodShortNew