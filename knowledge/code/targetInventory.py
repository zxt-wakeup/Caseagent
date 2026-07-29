#!/usr/bin/env python
# coding: utf-8

# In[1]:


import json, datetime, numpy as np
from strategyBase import strategyBase
import math


class strategyTargetInventory(strategyBase):
    def __init__(self, ds):
        super(strategyTargetInventory, self).__init__(ds)

    def run(self, x):
        im_data = json.loads(x["calc_log"])
        err_data = json.loads(x["err_log"])
        data_order_freq = json.loads(x["order_freq"])
        order_forbid_date_list = data_order_freq["no_order_date"]

        err_log = {}
        im_log = {}
        json_dish_status = json.loads(x["dish_status"])
        material_status = 0
        if len(x["dish_status"]) > 2:
            for json_dish_status_0 in json_dish_status["dish_status"]:
                is_sale = json_dish_status_0["is_sale"]
                is_delete = json_dish_status_0["is_delete"]
                material_status += 1 if is_sale == "Y" and is_delete == "N" else 0
        else:
            material_status = -1

        im_data["material_status"] = material_status
        im_log["dish_status"] = x["dish_status"]
        im_log["target_inventory"] = 0
        im_log["status"] = 1
        im_log["order_forbid_date_list"] = order_forbid_date_list
        im_data["tgt_inv"] = im_log
        im_data["route_categories"] = x["route_categories"]
        im_data["real_inventory"] = x["real_inventory"]

        err_log["status"] = 1
        err_data["tgt_inv"] = err_log

        x["calc_log"] = json.dumps(im_data)
        x["err_log"] = json.dumps(err_data)
        return x[["calc_log", "err_log"]]

        print("strategyTargetInventory")

    def fixData(self, x):
        pass


# 酒水订货策略
class strategyTargetInventoryWine(strategyBase):
    def __init__(self, ds):
        super(strategyTargetInventoryWine, self).__init__(ds)
        self.ds = ds
    def fixData(self, x):
        err_log = {}
        if len(str(x["fc_list"])) == 2 and float(x["if_clutter"]) != 1:
            err_log["status"] = 1
            err_log["fc_list"] = x["fc_list"]
            err_log["dish_status"] = x["dish_status"]
            status = 1
        else:
            status = 0
        return status, err_log

    def calDeltaDate(self, ds, delta):
        # 销售日=订货日+leading time+1(晚上到货)；如果leading time ==0,则默认为1
        strTime = datetime.datetime.strptime(str(ds), "%Y%m%d")
        saledate = strTime + datetime.timedelta(days=delta)
        new_ds = saledate.strftime("%Y%m%d")
        return new_ds
    
    def dymaic_calc_max_target(self, x,recent_order_forbid_date_cnt):
        # 必卖品：大麦拉格+德式小麦+淡爽拉格+春光椰汁
        # 近30天最大日销*系数A+高峰日均销*系数B+低峰日均销
        # 通过近30天最大日销/高峰日均销的倍数来调整""30天最大日销""及“高峰日均销”的权重
        # 1<倍数≦1.5，系数A=1，B周内1.2，非工作日和非工作日前一天1.3
        # 1.5<倍数≦3，系数A=0.8，B周内1.2，非工作日和非工作日前一天1.3
        # 3<倍数≦4，系数A=0.6，B周内1，非工作日和非工作日前一天1.1
        # 4<倍数，系数A=0.5，B周内1，非工作日和非工作日前一天1.1
        # 非必卖品：除必卖品
        # 近30天最大日销*系数A+高峰日均销*系数B
        # 通过近30天最大日销/高峰日均销的倍数来调整""30天最大日销""及“高峰日均销”的权重
        # 1<倍数≦1.5，系数A=1，B周内1.1，非工作日和非工作日前一天1.2
        # 1.5<倍数≦3，系数A=0.8，B周内1.1，非工作日和非工作日前一天1.2
        # 3<倍数≦4，系数A=0.6，B周内1，非工作日和非工作日前一天1.1
        # 4<倍数，系数A=0.5，B周内1，非工作日和非工作日前一天1.1
        # 多个订货日时，按配置的系数乘对应的参考日均销量再累加
        max_qty = float(x['max_qty']) # 30天最大销量
        avg_hight_dailysales = float(x['avg_hight_dailysales']) if float(x['avg_hight_dailysales']) > 0 else 0.1
        avg_low_dailysales = float(x['avg_low_dailysales']) if float(x['avg_low_dailysales']) > 0 else 0.1 
        unit_name = x["material_base_unit_name"]
        unit_code = x["material_base_unit_code"]
        date_type_list = json.loads(x['date_type_list'])
        logistic = json.loads(x['logistic'])
        leading_time = logistic['leading_time']
        sale_date = self.calDeltaDate(self.ds, leading_time + 1)
        sale_date_tommorrow = self.calDeltaDate(sale_date, 1)
        sale_date_flag = json.loads(date_type_list[sale_date]) if sale_date in date_type_list else [1,1,1,1]
        sale_date_tommorrow_flag = json.loads(date_type_list[sale_date_tommorrow]) if sale_date_tommorrow in date_type_list else [1,1,1,1]

        sale_date_sign = True if str(sale_date_flag[0]) == '1' or str(sale_date_flag[1]) == '1' or str(sale_date_tommorrow_flag[0]) == '1' or str(sale_date_tommorrow_flag[1]) == '1' else False

        if max_qty / avg_hight_dailysales>1 and max_qty / avg_hight_dailysales <=1.5:
            weight_a = float(x["a_1"])
            weight_b = float(x["b_1_1"]) if sale_date_sign else float(x["b_1_2"])
        elif max_qty / avg_hight_dailysales>1.5 and max_qty / avg_hight_dailysales<=3:
            weight_a = float(x["a_2"])
            weight_b = float(x["b_1_1"]) if sale_date_sign else float(x["b_1_2"])
        elif max_qty / avg_hight_dailysales>3 and max_qty / avg_hight_dailysales<=4:
            weight_a = float(x["a_3"])
            weight_b = float(x["b_2_1"]) if sale_date_sign else float(x["b_2_1"])
        else :
            weight_a = float(x["a_4"])
            weight_b = float(x["b_2_1"]) if sale_date_sign else float(x["b_2_2"])

        if float(x["max_target_inventory"]) == 0.0 and avg_hight_dailysales > 0.1:
                min_target_inventory = math.ceil(max_qty * weight_a + avg_hight_dailysales * weight_b)
                max_target_inventory = math.ceil(min_target_inventory * 1.3)
                if recent_order_forbid_date_cnt > 1 :
                    try:
                        c_1_1 = float(x["c_1_1"])
                        c_1_2 = float(x["c_1_2"])
                    except ValueError:
                        c_1_1,c_1_2 = 1,1
                    for i in range(1,recent_order_forbid_date_cnt):
                        sale_date_tmp = self.calDeltaDate(sale_date,i)
                        sale_date_tmp_1 = self.calDeltaDate(sale_date_tmp,1)
                        sale_date_tmp_flag = json.loads(date_type_list[sale_date_tmp]) if sale_date_tmp in date_type_list else [1,1,1,1]
                        sale_date_tmp_1_flag = json.loads(date_type_list[sale_date_tmp_1]) if sale_date_tmp_1 in date_type_list else [1,1,1,1]
                        sale_date_tmp_sale = avg_hight_dailysales * c_1_2 if str(sale_date_tmp_flag[0]) == '1' or str(sale_date_tmp_flag[1]) == '1' or str(sale_date_tmp_1_flag[0]) == '1' or str(sale_date_tmp_1_flag[1]) == '1' else avg_low_dailysales * c_1_1
                        max_target_inventory += sale_date_tmp_sale
                x['min_target_inventory'] = min_target_inventory
                x['max_target_inventory'] = max_target_inventory
        return sale_date_sign

    def run(self, x):
        # 判断菜品状态
        json_dish_status = json.loads(x["dish_status"])
        data_spec = json.loads(x["spec"])
        # print(x)
        material_status = 0
        if len(x["dish_status"]) > 2:
            for json_dish_status_0 in json_dish_status["dish_status"]:
                is_sale = json_dish_status_0["is_sale"]
                is_delete = json_dish_status_0["is_delete"]
                material_status += 1 if is_sale == "Y" and is_delete == "N" else 0
        else:
            material_status = -1

        status, err_log = self.fixData(x)
        im_data = json.loads(x["calc_log"])
        err_data = json.loads(x["err_log"])
        order_type = im_data['order_type']

        if "material_sale" in json.loads(x["material_sale"]):
            im_data["material_sale"] = json.loads(x["material_sale"])["material_sale"]
        else:
            material_sale_log = {}
            material_sale_log["stock_unit_code"] = -1
            material_sale_log["avg_sale_7"] = 0
            material_sale_log["avg_sale_14"] = 0
            im_data["material_sale"] = material_sale_log

        im_data["material_status"] = material_status
        im_data["route_categories"] = x["route_categories"]

        im_log = {}

        json_fc_list = json.loads(x["fc_list"]) if x['fc_list'] == x['fc_list'] else {}
        json_fc_list = self.copy_fclist(json_fc_list)
        work_time = int(x["work_time"])
        #计算是否当天到当天用 1016 海南仓限定
        is_deal_busi_day = x["is_deal_busi_day"]
        day_nums = x["day_nums"]
        
        data_logistic = json.loads(x["logistic"])
        data_order_freq = json.loads(x["order_freq"])
        order_forbid_date_list = data_order_freq["no_order_date"]

        str_calc_date = self.calc_date
        calc_date = datetime.datetime.strptime(str_calc_date, "%Y%m%d")
        ZS_flag = 'false'
        if len(x["spec"]) > 2:
            for data_spec_a in data_spec["spec"]:
                if data_spec_a["business_type"] == 'ZS' and data_spec_a["new_business_type"] != '物流':
                    ZS_flag = 'true'
                else:
                    pass
        #交货日期计算
        leading_time = data_logistic["leading_time"]
        deliver_date = calc_date + datetime.timedelta(days= int(leading_time))
        str_deliver_date = datetime.datetime.strftime(deliver_date, "%Y%m%d")

        # 添加加工时间（解冻）
        leading_time += int(work_time)
        
        #计算是否当天到当天用 1016 海南仓限定
        if ZS_flag ==  'true':
            leading_time_new = leading_time + 0
        elif is_deal_busi_day == '是':
            leading_time_new = leading_time + int(day_nums)
        else:
            leading_time_new = leading_time + 1

        biz_date = calc_date + datetime.timedelta(days=leading_time_new)
        str_biz_date = datetime.datetime.strftime(biz_date, "%Y%m%d")
        final_date = str_biz_date
        fc_list = json.loads(json_fc_list[str_biz_date]) if str_biz_date in json_fc_list else {"forecast_qty":0, "new_std":0,"divides":"N","claim_loss_ratio":0.0}

        param_std = 3.5
        safe_day = 5
        # 增加ABC分类赋值
        divides = fc_list["divides"]
        if divides != "N":
            ####应对夏天啤酒有冰冻需求，加量0.5 应对啤酒销量逐渐下降 库存水位低 标准差加量0.5
            if divides == 'A' and x["material_code"] in ('4733325', '4021653', '4733327'):
                param_std = 3.5
                safe_day = 3.5
                im_log["divides"] = divides
            elif divides == 'A':
                param_std = 3.5
                safe_day = 3
                im_log["divides"] = divides
            elif divides == 'B':
                param_std = 3.5
                safe_day = 4
                im_log["divides"] = divides
            elif x["material_code"] in ('4001672'):
                param_std = 3
                safe_day = 4
                im_log["divides"] = divides
            elif divides == 'S':
                param_std = 2.5
                safe_day = 2
                im_log["divides"] = divides
            else:
                param_std = 3.5
                safe_day = 5
                im_log["divides"] = 'N'

        else:
            im_log["divides"] = 'N'

        claim_ratio = fc_list['claim_loss_ratio'] if fc_list['claim_loss_ratio']==fc_list['claim_loss_ratio'] else 0.0
        im_log["claim_ratio"] = claim_ratio

        if status == 1:
            im_log["param_std"] = param_std
            im_log["final_date"] = final_date
            im_log["safe_day"] = safe_day
            im_log["leading_time"] = leading_time
            im_log["target_inventory"] = 0
            im_log["target_inventory_stock_day"] = 0
            im_log["dish_status"] = x["dish_status"]
            im_log["fc_list"] = json_fc_list
            im_log["status"] = 1
            im_log["stock_days"] = x["stock_days"]
            im_log["order_forbid_date_list"] = order_forbid_date_list
            im_log["next_order_date"] = x["next_order_date"]
            im_data["tgt_inv"] = im_log
            im_data["is_work_time"] = 1 if work_time>0 else 0
            im_data["receive"] = x["receive"]
            im_data["str_deliver_date"] = str_deliver_date
            im_data["real_inventory"] = x["real_inventory"]
            x["calc_log"] = json.dumps(im_data)
            err_data["tgt_inv"] = err_log
            x["err_log"] = json.dumps(err_data)
            return x[["calc_log", "err_log"]]

        if str_calc_date in order_forbid_date_list:
            im_log["is_not_order_day"] = True
            im_log["param_std"] = param_std
            im_log["final_date"] = final_date
            im_log["safe_day"] = safe_day
            im_log["leading_time"] = leading_time
            im_log["target_inventory"] = 0
            im_log["target_inventory_stock_day"] = 0
            im_log["fc_list"] = json_fc_list
            im_log["dish_status"] = x["dish_status"]
            im_log["status"] = 2
            im_log["order_forbid_date_list"] = order_forbid_date_list
            im_log["next_order_date"] = x["next_order_date"]
            im_log["stock_days"] = x["stock_days"]
            im_data["tgt_inv"] = im_log
            im_data["real_inventory"] = x["real_inventory"]
            im_data["receive"] = x["receive"]
            im_data["is_work_time"] = 1 if work_time>0 else 0
            im_data["str_deliver_date"] = str_deliver_date
            x["calc_log"] = json.dumps(im_data)
            x["status"] = 0
            return x[["calc_log", "err_log"]]

        # 目标库存计算逻辑重构，直接把默认安全天数 和 备货天数 取 mx
        # 1.销售日单天目标库存
        forecast_qty, forecast_std = float(fc_list["forecast_qty"]), float(fc_list["new_std"])
        target_inventory_single_day = forecast_qty * (1.0 + claim_ratio) + forecast_std * param_std

        # 2.安全天数，不配置默认1天
        stock_days = x["stock_days"] if x["stock_days"] is not None else 1

        # 3.看下一个订货日是不是不可开货，如果是，不可开货的安全天数至少是2天,然后往后找连续的不可开货天数
        str_next_calc_date = datetime.datetime.strftime(biz_date - datetime.timedelta(days=leading_time_new - 1), "%Y%m%d")
        recent_order_forbid_date_cnt = int(x['day_diff'])        
        #recent_order_forbid_date_cnt = 2 if str_next_calc_date in order_forbid_date_list else 1
        #if recent_order_forbid_date_cnt == 2:
        #    for i in range(2, 21):
        #        tmp_biz_date = biz_date + datetime.timedelta(days=i)
        #        tmp_calc_date = tmp_biz_date - datetime.timedelta(days=leading_time_new)
        #        str_tmp_calc_date = datetime.datetime.strftime(tmp_calc_date, "%Y%m%d")
        #        if str_tmp_calc_date in order_forbid_date_list:
        #            recent_order_forbid_date_cnt += 1
        #        else:
        #            break

        # 4.根据不可开货天数计算标准差衰减
        param_std_decay = param_std * pow(math.e, -0.3 * (recent_order_forbid_date_cnt - 1))

        target_inventory_safe_day = 0
        target_inventory_stock_day = 0
        target_inventory_forbid_date = 0
        for i in range(0, 21):
            tmp_biz_date = biz_date + datetime.timedelta(days=i)
            str_tmp_biz_date = datetime.datetime.strftime(tmp_biz_date, "%Y%m%d")
            fc_list = json.loads(json_fc_list[str_tmp_biz_date]) if str_tmp_biz_date in json_fc_list else {"forecast_qty": 0,
                                                                                                   "new_std": 0}
            forecast_qty, forecast_std = float(fc_list["forecast_qty"]), float(fc_list["new_std"])

            # 计算安全天数目标库存
            if i < safe_day:
                prop_tmp = 1.0 if safe_day - i >= 1 else safe_day - i
                target_inventory_safe_day += prop_tmp * (forecast_qty * (1.0 + claim_ratio))
            if i < stock_days:
                # 往下游传，用来计算实际开货数
                target_inventory_stock_day += forecast_qty * (1.0 + claim_ratio)
            # 计算不可开货天数目标库存
            if i < recent_order_forbid_date_cnt and recent_order_forbid_date_cnt > 1:
                target_inventory_forbid_date += forecast_qty * (1.0 + claim_ratio) + forecast_std * param_std_decay

        # 取max，
        # 用来和期初比较，是否需要订货
        # 判断单天的订货量是否在阈值内
        target_inventory = max(max(target_inventory_single_day, target_inventory_safe_day), 0)
        target_inventory = max(target_inventory, target_inventory_forbid_date)
        sale_date_sign = self.dymaic_calc_max_target(x,recent_order_forbid_date_cnt)
        # 必卖酒水最小阈值不小于48瓶
        min_target_inventory = 48 if float(x["min_target_inventory"]) < 48 and x["material_code"] in ('4733325', '4021653', '4733327') else float(x["min_target_inventory"])
        max_target_inventory = 1000 if float(x["min_target_inventory"]) < 48 and x["material_code"] in ('4733325', '4021653', '4733327') else float(x["max_target_inventory"])
        target_inventory_begin = 0
        if min_target_inventory > 0 and min_target_inventory < max_target_inventory and target_inventory > 0:
            if target_inventory < min_target_inventory:
                target_inventory_begin = target_inventory
                target_inventory = min_target_inventory
                order_type = '最小目标库存阈值'
            elif target_inventory > max_target_inventory:
                target_inventory_begin = target_inventory
                target_inventory = max_target_inventory
                order_type = '最大目标库存阈值'
            else:
                pass
        else:
            pass
            
        if float(x["onthewaynum"]) > 0:
            target_inventory = float(x["onthewaynum"])
            order_type = '非日配目标库存'
        if float(x["if_clutter"]) == 1:
            target_inventory = float(x["final_inventory"])
            order_type = '消耗品策略'

        im_log["param_std"] = param_std
        im_log["final_date"] = final_date
        im_log["safe_day"] = safe_day
        im_log["leading_time"] = leading_time
        im_log["target_inventory"] = target_inventory
        im_log["target_inventory_single_day"] = target_inventory_single_day
        im_log["target_inventory_safe_day"] = target_inventory_safe_day
        im_log["target_inventory_forbid_date"] = target_inventory_forbid_date
        im_log["target_inventory_stock_day"] = target_inventory_stock_day
        im_log["order_forbid_date_list"] = order_forbid_date_list
        im_log["next_order_date"] = x["next_order_date"]
        im_log["recent_order_forbid_date_cnt"] = recent_order_forbid_date_cnt
        im_log["min_target_inventory"] = min_target_inventory
        im_log["max_target_inventory"] = max_target_inventory
        im_log["fc_list"] = json_fc_list
        im_log["dish_status"] = x["dish_status"]
        im_log["status"] = 0
        im_log["onthewaynum"] = float(x["onthewaynum"])
        im_log["day_diff"] = x["day_diff"]
        im_log["final_inventory"] = float(x["final_inventory"])
        im_log["if_clutter"] = x["if_clutter"]
        im_log["stock_days"] = x["stock_days"]
        im_log["sale_date_sign"] = sale_date_sign
        im_data["tgt_inv"] = im_log
        im_data["logistic"] = data_logistic
        im_data["is_work_time"] = 1 if work_time>0 else 0
        im_data["order_freq"] = data_order_freq
        im_data["real_inventory"] = x["real_inventory"]
        im_data["receive"] = x["receive"]
        im_data['order_type'] = order_type
        im_data["str_deliver_date"] = str_deliver_date
        x["calc_log"] = json.dumps(im_data)
        x["err_log"] = json.dumps(err_data)
        return x[["calc_log", "err_log"]]


# 冻品订货策略
class strategyTargetInventoryFrozen(strategyBase):
    def __init__(self, ds):
        super(strategyTargetInventoryFrozen, self).__init__(ds)
        self.ds = ds
    def fixData(self, x):
        err_log = {}
        if len(str(x["fc_list"])) == 2 and float(x["if_clutter"]) != 1:
            err_log["status"] = 1
            err_log["fc_list"] = x["fc_list"]
            err_log["dish_status"] = x["dish_status"]
            status = 1
        else:
            status = 0
        return status, err_log
    
    def calDeltaDate(self, ds, delta):
        # 销售日=订货日+leading time+1(晚上到货)；如果leading time ==0,则默认为1
        strTime = datetime.datetime.strptime(str(ds), "%Y%m%d")
        saledate = strTime + datetime.timedelta(days=delta)
        new_ds = saledate.strftime("%Y%m%d")
        return new_ds
    
    def dymaic_calc_max_target(self, x):
        max_qty = float(x['max_qty']) # 30天最大销量
        avg_hight_dailysales = float(x['avg_hight_dailysales']) if float(x['avg_hight_dailysales']) > 0 else 0.1
        avg_low_dailysales = float(x['avg_low_dailysales']) # 7日高销
        unit_name = x["material_base_unit_name"]
        unit_code = x["material_base_unit_code"]
        date_type_list = json.loads(x['date_type_list'])
        logistic = json.loads(x['logistic'])
        leading_time = logistic['leading_time']
        sale_date = self.calDeltaDate(self.ds, leading_time + 1)
        sale_date_tommorrow = self.calDeltaDate(sale_date, 1)
        sale_date_flag = json.loads(date_type_list[sale_date]) if sale_date in date_type_list else [1,1,1,1]
        sale_date_tommorrow_flag = json.loads(date_type_list[sale_date_tommorrow]) if sale_date_tommorrow in date_type_list else [1,1,1,1]

        sale_date_sign = True if str(sale_date_flag[0]) == '1' or str(sale_date_flag[1]) == '1' or str(sale_date_tommorrow_flag[0]) == '1' or str(sale_date_tommorrow_flag[1]) == '1' else False
        
        if max_qty / avg_hight_dailysales>1 and max_qty / avg_hight_dailysales <=1.5:
            weight_a = float(x["a_1"])
            weight_b = float(x["b_1_1"]) if sale_date_sign else float(x["b_1_2"])
        elif max_qty / avg_hight_dailysales>1.5 and max_qty / avg_hight_dailysales<=3:
            weight_a = float(x["a_2"])
            weight_b = float(x["b_1_1"]) if sale_date_sign else float(x["b_1_2"])
        elif max_qty / avg_hight_dailysales>3 and max_qty / avg_hight_dailysales<=4:
            weight_a = float(x["a_3"])
            weight_b = float(x["b_2_1"]) if sale_date_sign else float(x["b_2_1"])
        else :
            weight_a = float(x["a_4"])
            weight_b = float(x["b_2_1"]) if sale_date_sign else float(x["b_2_2"])

        if float(x["max_target_inventory"]) == 0.0 and avg_hight_dailysales > 0.1:
                min_target_inventory = math.ceil(max_qty * weight_a + avg_hight_dailysales * weight_b)
                max_target_inventory = math.ceil(min_target_inventory * 1.3)
                x['min_target_inventory'] = min_target_inventory
                x['max_target_inventory'] = max_target_inventory

        return sale_date_sign

    def run(self, x):
        # 判断菜品状态
        json_dish_status = json.loads(x["dish_status"])
        # print(x)
        material_status = 0
        if len(x["dish_status"]) > 2:
            for json_dish_status_0 in json_dish_status["dish_status"]:
                is_sale = json_dish_status_0["is_sale"]
                is_delete = json_dish_status_0["is_delete"]
                material_status += 1 if is_sale == "Y" and is_delete == "N" else 0
        else:
            material_status = -1

        x["material_status"] = material_status

        status, err_log = self.fixData(x)
        im_data = json.loads(x["calc_log"])
        err_data = json.loads(x["err_log"])
        order_type = im_data['order_type']

        if "material_sale" in json.loads(x["material_sale"]):
            im_data["material_sale"] = json.loads(x["material_sale"])["material_sale"]
        else:
            material_sale_log = {}
            material_sale_log["stock_unit_code"] = -1
            material_sale_log["avg_sale_7"] = 0
            material_sale_log["avg_sale_14"] = 0
            im_data["material_sale"] = material_sale_log

        im_data["material_status"] = material_status
        im_data["route_categories"] = x["route_categories"]

        im_log = {}
        json_fc_list = json.loads(x["fc_list"]) if x['fc_list'] == x['fc_list'] else {}
        work_time = int(x["work_time"])
        #计算是否当天到当天用 1016 海南仓限定
        is_deal_busi_day = x["is_deal_busi_day"]
        day_nums = x["day_nums"]

        data_logistic = json.loads(x["logistic"])
        data_order_freq = json.loads(x["order_freq"])
        order_forbid_date_list = data_order_freq["no_order_date"]

        str_calc_date = self.calc_date
        calc_date = datetime.datetime.strptime(str_calc_date, "%Y%m%d")
        #交货日期计算
        leading_time = data_logistic["leading_time"]
        deliver_date = calc_date + datetime.timedelta(days= int(leading_time))
        str_deliver_date = datetime.datetime.strftime(deliver_date, "%Y%m%d")
        # 特殊需求的冻品加一天解冻期
        leading_time += int(work_time)
        #计算是否当天到当天用 1016 海南仓限定
        if is_deal_busi_day == '是':
            leading_time_new = leading_time + int(day_nums)
        else:
            leading_time_new = leading_time + 1
        biz_date = calc_date + datetime.timedelta(days=leading_time_new)
        str_biz_date = datetime.datetime.strftime(biz_date, "%Y%m%d")
        final_date = str_biz_date
        fc_list = json.loads(json_fc_list[str_biz_date]) if str_biz_date in json_fc_list else {"forecast_qty":0, "new_std":0,"divides":"N","claim_loss_ratio":0.0}

        param_std = 3
        safe_day = 2

        im_log["divides"] = fc_list["divides"]

        # 冻品目标库存计算策略
        claim_ratio = fc_list['claim_loss_ratio'] if fc_list['claim_loss_ratio']==fc_list['claim_loss_ratio'] else 0.0
        im_log["claim_ratio"] = claim_ratio

        if status == 1:
            im_log["param_std"] = param_std
            im_log["final_date"] = final_date
            im_log["safe_day"] = safe_day
            im_log["leading_time"] = leading_time
            im_log["target_inventory"] = 0
            im_log["target_inventory_stock_day"] = 0
            im_log["fc_list"] = json_fc_list
            im_log["dish_status"] = x["dish_status"]
            im_log["status"] = 1
            im_log["order_forbid_date_list"] = order_forbid_date_list
            im_log["next_order_date"] = x["next_order_date"]
            im_log["stock_days"] = x["stock_days"]
            im_data["real_inventory"] = x["real_inventory"]
            im_data["tgt_inv"] = im_log
            im_data["receive"] = x["receive"]
            im_data["is_work_time"] = 1 if work_time>0 else 0
            im_data["str_deliver_date"] = str_deliver_date
            x["calc_log"] = json.dumps(im_data)
            err_data["tgt_inv"] = err_log
            x["err_log"] = json.dumps(err_data)
            return x[["calc_log", "err_log"]]

        if str_calc_date in order_forbid_date_list:
            im_log["is_not_order_day"] = True
            im_log["param_std"] = param_std
            im_log["final_date"] = final_date
            im_log["safe_day"] = safe_day
            im_log["leading_time"] = leading_time
            im_log["target_inventory"] = 0
            im_log["target_inventory_stock_day"] = 0
            im_log["fc_list"] = json_fc_list
            im_log["dish_status"] = x["dish_status"]
            im_log["status"] = 2
            im_log["order_forbid_date_list"] = order_forbid_date_list
            im_log["next_order_date"] = x["next_order_date"]
            im_log["stock_days"] = x["stock_days"]
            im_data["real_inventory"] = x["real_inventory"]
            im_data["tgt_inv"] = im_log
            im_data["is_work_time"] = 1 if work_time>0 else 0
            im_data["receive"] = x["receive"]
            im_data["str_deliver_date"] = str_deliver_date
            x["calc_log"] = json.dumps(im_data)
            x["status"] = 0
            return x[["calc_log", "err_log"]]

        # 目标库存计算逻辑重构，直接把默认安全天数 和 备货天数 取 mx
        # 1.销售日单天目标库存
        forecast_qty, forecast_std = float(fc_list["forecast_qty"]), float(fc_list["new_std"])
        target_inventory_single_day = forecast_qty * (1.0 + claim_ratio) + forecast_std * param_std

        # 2.安全天数，不配置默认1天
        stock_days = x["stock_days"] if x["stock_days"] is not None else 1

        # 3.看下一个订货日是不是不可开货，如果是，不可开货的安全天数至少是2天,然后往后找连续的不可开货天数
        str_next_calc_date = datetime.datetime.strftime(biz_date - datetime.timedelta(days=leading_time_new - 1), "%Y%m%d")
        recent_order_forbid_date_cnt = int(x['day_diff'])
        #    recent_order_forbid_date_cnt = 2 if str_next_calc_date in order_forbid_date_list else 1
        #if recent_order_forbid_date_cnt == 2:
        #    for i in range(2, 7):
        #        tmp_biz_date = biz_date + datetime.timedelta(days=i)
        #        tmp_calc_date = tmp_biz_date - datetime.timedelta(days=leading_time_new)
        #        str_tmp_calc_date = datetime.datetime.strftime(tmp_calc_date, "%Y%m%d")
        #        if str_tmp_calc_date in order_forbid_date_list:
        #            recent_order_forbid_date_cnt += 1
        #        else:
        #            break
#
        # 4.根据不可开货天数计算标准差衰减
        param_std_decay = param_std * pow(math.e, -0.3 * (recent_order_forbid_date_cnt - 1))

        target_inventory_safe_day = 0
        target_inventory_stock_day = 0
        target_inventory_forbid_date = 0
        for i in range(0, 7):
            tmp_biz_date = biz_date + datetime.timedelta(days=i)
            str_tmp_biz_date = datetime.datetime.strftime(tmp_biz_date, "%Y%m%d")
            fc_list = json.loads(json_fc_list[str_tmp_biz_date]) if str_tmp_biz_date in json_fc_list else {
                "forecast_qty": 0,
                "new_std": 0}
            forecast_qty, forecast_std = float(fc_list["forecast_qty"]), float(fc_list["new_std"])
            # 计算安全天数目标库存
            if i < safe_day:
                target_inventory_safe_day += forecast_qty * (1.0 + claim_ratio)
            if i < stock_days:
                # 往下游传，用来计算实际开货数
                target_inventory_stock_day += forecast_qty * (1.0 + claim_ratio)
            # 计算不可开货天数目标库存
            if i < recent_order_forbid_date_cnt and recent_order_forbid_date_cnt > 1:
                target_inventory_forbid_date += forecast_qty * (1.0 + claim_ratio) + forecast_std * param_std_decay

        # 取max，
        # 用来和期初比较，是否需要订货
        # 判断单天的订货量是否在阈值内
        target_inventory = max(max(target_inventory_single_day, target_inventory_safe_day), 0)
        sale_date_sign = self.dymaic_calc_max_target(x)
        min_target_inventory = float(x["min_target_inventory"])
        max_target_inventory = float(x["max_target_inventory"])
        target_inventory_begin = 0
        if min_target_inventory > 0 and min_target_inventory < max_target_inventory and target_inventory > 0:
            if target_inventory < min_target_inventory:
                target_inventory_begin = target_inventory
                target_inventory = min_target_inventory
                order_type = '最小目标库存阈值'
            elif target_inventory > max_target_inventory:
                target_inventory_begin = target_inventory
                target_inventory = max_target_inventory
                order_type = '最大目标库存阈值'
            else:
                pass
        else:
            pass

        target_inventory = max(max(target_inventory, target_inventory_forbid_date), 0)

            
        if float(x["onthewaynum"]) > 0:
            target_inventory = float(x["onthewaynum"])
            order_type = '非日配目标库存'
        if float(x["if_clutter"]) == 1:
            target_inventory = float(x["final_inventory"])
            order_type = '消耗品策略'

        im_log["param_std"] = param_std
        im_log["final_date"] = final_date
        im_log["safe_day"] = safe_day
        im_log["leading_time"] = leading_time
        im_log["target_inventory"] = target_inventory
        im_log["target_inventory_single_day"] = target_inventory_single_day
        im_log["target_inventory_safe_day"] = target_inventory_safe_day
        im_log["target_inventory_forbid_date"] = target_inventory_forbid_date
        im_log["target_inventory_stock_day"] = target_inventory_stock_day
        im_log["order_forbid_date_list"] = order_forbid_date_list
        im_log["next_order_date"] = x["next_order_date"]
        im_log["onthewaynum"] = float(x["onthewaynum"])
        im_log["day_diff"] = x["day_diff"]
        im_log["final_inventory"] = float(x["final_inventory"])
        im_log["if_clutter"] = x["if_clutter"]
        im_log["recent_order_forbid_date_cnt"] = recent_order_forbid_date_cnt
        im_log["fc_list"] = json_fc_list
        im_log["dish_status"] = x["dish_status"]
        im_log["status"] = 0
        im_log["min_target_inventory"] = min_target_inventory
        im_log["max_target_inventory"] = max_target_inventory
        im_data["tgt_inv"] = im_log
        im_data["is_work_time"] = 1 if work_time>0 else 0
        im_data["real_inventory"] = x["real_inventory"]
        im_data["logistic"] = data_logistic
        im_data["order_freq"] = data_order_freq
        im_data["receive"] = x["receive"]
        im_data['order_type'] = order_type
        im_data["str_deliver_date"] = str_deliver_date
        x["calc_log"] = json.dumps(im_data)
        x["err_log"] = json.dumps(err_data)
        return x[["calc_log", "err_log"]]


# 冷藏、常温品订货策略
class strategyTargetInventoryNormal(strategyBase):
    def __init__(self, ds):
        super(strategyTargetInventoryNormal, self).__init__(ds)

    def fixData(self, x):
        err_log = {}
        rount_categories = x["route_categories"]
        if len(str(x["fc_list"])) == 2 and float(x["if_clutter"]) != 1:
            err_log["status"] = 1
            err_log["fc_list"] = x["fc_list"]
            err_log["dish_status"] = x["dish_status"]
            status = 1
        elif rount_categories == 'default':
            status = 1
        else:
            status = 0
        return status, err_log

    def run(self, x):
        # 判断菜品状态
        json_dish_status = json.loads(x["dish_status"])
        # print(x)
        material_status = 0
        if len(x["dish_status"]) > 2:
            for json_dish_status_0 in json_dish_status["dish_status"]:
                is_sale = json_dish_status_0["is_sale"]
                is_delete = json_dish_status_0["is_delete"]
                material_status += 1 if is_sale == "Y" and is_delete == "N" else 0
        else:
            material_status = -1

        x["material_status"] = material_status

        status, err_log = self.fixData(x)
        im_data = json.loads(x["calc_log"])
        err_data = json.loads(x["err_log"])
        order_type = im_data['order_type']

        if "material_sale" in json.loads(x["material_sale"]):
            im_data["material_sale"] = json.loads(x["material_sale"])["material_sale"]
        else:
            material_sale_log = {}
            material_sale_log["stock_unit_code"] = -1
            material_sale_log["avg_sale_7"] = 0
            material_sale_log["avg_sale_14"] = 0
            im_data["material_sale"] = material_sale_log

        im_data["material_status"] = material_status
        im_data["route_categories"] = x["route_categories"]

        im_log = {}
        json_fc_list = json.loads(x["fc_list"]) if x['fc_list'] == x['fc_list'] else {}
        work_time = int(x["work_time"])
        #计算是否当天到当天用 1016 海南仓限定
        is_deal_busi_day = x["is_deal_busi_day"]
        day_nums = x["day_nums"]

        data_logistic = json.loads(x["logistic"])
        data_order_freq = json.loads(x["order_freq"])
        order_forbid_date_list = data_order_freq["no_order_date"]
        expiration_date = float(x["safe_day"])

        str_calc_date = self.calc_date
        calc_date = datetime.datetime.strptime(str_calc_date, "%Y%m%d")
        #交货日期计算
        leading_time = data_logistic["leading_time"]
        deliver_date = calc_date + datetime.timedelta(days= int(leading_time))
        str_deliver_date = datetime.datetime.strftime(deliver_date, "%Y%m%d")
        # 添加加工时间（解冻）
        leading_time += int(work_time)

        #计算是否当天到当天用 1016 海南仓限定
        if is_deal_busi_day == '是':
            leading_time_new = leading_time + int(day_nums)
        else:
            leading_time_new = leading_time + 1
        biz_date = calc_date + datetime.timedelta(days=leading_time_new)
        str_biz_date = datetime.datetime.strftime(biz_date, "%Y%m%d")
        final_date = str_biz_date
        fc_list = json.loads(json_fc_list[str_biz_date]) if str_biz_date in json_fc_list else {"forecast_qty":0, "new_std":0,"divides":"N","claim_loss_ratio":0.0}
        param_std = 3
        safe_day = 2
        if x['parent_category_name'] == "冷藏" or x['material_code'] in ('4019626'):
            param_std = 2
            safe_day = 1.5
        im_log["divides"] = fc_list["divides"]
        im_log["expiration_date"] = expiration_date

        # 目标库存计算策略
        claim_ratio = fc_list['claim_loss_ratio'] if fc_list['claim_loss_ratio']==fc_list['claim_loss_ratio'] else 0.0
        im_log["claim_ratio"] = claim_ratio
        rount_categories = x["route_categories"]

        if status == 1 and rount_categories != 'default':
            im_log["param_std"] = param_std
            im_log["final_date"] = final_date
            im_log["safe_day"] = safe_day
            im_log["leading_time"] = leading_time
            im_log["target_inventory"] = 0
            im_log["target_inventory_stock_day"] = 0
            im_log["fc_list"] = json_fc_list
            im_log["dish_status"] = x["dish_status"]
            im_log["status"] = 1
            im_log["order_forbid_date_list"] = order_forbid_date_list
            im_log["next_order_date"] = x["next_order_date"]
            im_log["stock_days"] = x["stock_days"]
            im_data["tgt_inv"] = im_log
            im_data["real_inventory"] = x["real_inventory"]
            im_data["receive"] = x["receive"]
            im_data["str_deliver_date"] = str_deliver_date
            im_data["is_work_time"] = 1 if work_time>0 else 0
            x["calc_log"] = json.dumps(im_data)
            err_data["tgt_inv"] = err_log
            x["err_log"] = json.dumps(err_data)
            return x[["calc_log", "err_log"]]

        if str_calc_date in order_forbid_date_list:
            im_log["is_not_order_day"] = True
            im_log["param_std"] = param_std
            im_log["final_date"] = final_date
            im_log["safe_day"] = safe_day
            im_log["leading_time"] = leading_time
            im_log["target_inventory"] = 0
            im_log["target_inventory_stock_day"] = 0
            im_log["fc_list"] = json_fc_list
            im_log["dish_status"] = x["dish_status"]
            im_log["status"] = 2
            im_log["order_forbid_date_list"] = order_forbid_date_list
            im_log["next_order_date"] = x["next_order_date"]
            im_log["stock_days"] = x["stock_days"]
            im_data["tgt_inv"] = im_log
            im_data["real_inventory"] = x["real_inventory"]
            im_data["receive"] = x["receive"]
            im_data["is_work_time"] = 1 if work_time>0 else 0
            im_data["str_deliver_date"] = str_deliver_date
            x["calc_log"] = json.dumps(im_data)
            x["status"] = 0
            return x[["calc_log", "err_log"]]

        # 目标库存计算逻辑重构，直接把默认安全天数 和 备货天数 取 mx
        # 1.销售日单天目标库存
        forecast_qty, forecast_std = float(fc_list["forecast_qty"]), float(fc_list["new_std"])
        target_inventory_single_day = forecast_qty * (1.0 + claim_ratio) + forecast_std * param_std

        # 2.安全天数，不配置默认1天
        stock_days = x["stock_days"] if x["stock_days"] is not None else 1

        # 3.看下一个订货日是不是不可开货，如果是，不可开货的安全天数至少是2天,然后往后找连续的不可开货天数
        str_next_calc_date = datetime.datetime.strftime(biz_date - datetime.timedelta(days=leading_time_new - 1), "%Y%m%d")
        recent_order_forbid_date_cnt = int(x['day_diff'])
            #recent_order_forbid_date_cnt = 2 if str_next_calc_date in order_forbid_date_list else 1
            #if recent_order_forbid_date_cnt == 2:
            #    for i in range(2, 7):
            #        tmp_biz_date = biz_date + datetime.timedelta(days=i)
            #        tmp_calc_date = tmp_biz_date - datetime.timedelta(days=leading_time_new)
            #        str_tmp_calc_date = datetime.datetime.strftime(tmp_calc_date, "%Y%m%d")
            #        if str_tmp_calc_date in order_forbid_date_list:
            #            recent_order_forbid_date_cnt += 1
            #        else:
            #            break

        # 4.根据不可开货天数计算标准差衰减
        param_std_decay = param_std * pow(math.e, -0.3 * (recent_order_forbid_date_cnt - 1))

        target_inventory_safe_day = 0
        target_inventory_stock_day = 0
        target_inventory_forbid_date = 0
        for i in range(0, 7):
            tmp_biz_date = biz_date + datetime.timedelta(days=i)
            str_tmp_biz_date = datetime.datetime.strftime(tmp_biz_date, "%Y%m%d")
            fc_list = json.loads(json_fc_list[str_tmp_biz_date]) if str_tmp_biz_date in json_fc_list else {
                "forecast_qty": 0,
                "new_std": 0}
            forecast_qty, forecast_std = float(fc_list["forecast_qty"]), float(fc_list["new_std"])
            # 计算安全天数目标库存
            if i < safe_day:
                prop_tmp = 1.0 if safe_day - i >= 1 else safe_day - i
                target_inventory_safe_day += prop_tmp * (forecast_qty * (1.0 + claim_ratio))
            if i < stock_days:
                # 往下游传，用来计算实际开货数
                target_inventory_stock_day += forecast_qty * (1.0 + claim_ratio)
            # 计算不可开货天数目标库存
            if i < recent_order_forbid_date_cnt and recent_order_forbid_date_cnt > 1:
                target_inventory_forbid_date += forecast_qty * (1.0 + claim_ratio) + forecast_std * param_std_decay

        # 取max，
        # 用来和期初比较，是否需要订货
        target_inventory = max(
            max(max(target_inventory_single_day, target_inventory_forbid_date), target_inventory_safe_day), 0)

        # 新增字段
        V0 = 0
        recommend_if_inventory_false = []
        for i in range(0, 7):
            tmp_biz_date = biz_date + datetime.timedelta(days=i)
            str_tmp_biz_date = datetime.datetime.strftime(tmp_biz_date, "%Y%m%d")
            fc_list = json.loads(json_fc_list[str_tmp_biz_date]) if str_tmp_biz_date in json_fc_list else {
                "forecast_qty": 0,
                "new_std": 0}
            forecast_qty1, forecast_std = float(fc_list["forecast_qty"]), float(fc_list["new_std"])
            if i < recent_order_forbid_date_cnt:
                V0 += forecast_qty1
                if i == 0:
                    recommend_if_inventory_false.append(V0)
        recommend_if_inventory_false.append(V0)

        if float(x["onthewaynum"]) > 0:
            target_inventory = float(x["onthewaynum"])
            order_type = '非日配目标库存'
        if float(x["if_clutter"]) == 1:
            target_inventory = float(x["final_inventory"])
            order_type = '消耗品策略'

        im_log["param_std"] = param_std
        im_log["final_date"] = final_date
        im_log["safe_day"] = safe_day
        im_log["leading_time"] = leading_time
        im_log["target_inventory"] = target_inventory
        im_log["target_inventory_single_day"] = target_inventory_single_day
        im_log["target_inventory_safe_day"] = target_inventory_safe_day
        im_log["target_inventory_forbid_date"] = target_inventory_forbid_date
        im_log["target_inventory_stock_day"] = target_inventory_stock_day
        im_log["order_forbid_date_list"] = order_forbid_date_list
        im_log["next_order_date"] = x["next_order_date"]
        im_log["onthewaynum"] = float(x["onthewaynum"])
        im_log["day_diff"] = x["day_diff"]
        im_log["final_inventory"] = float(x["final_inventory"])
        im_log["if_clutter"] = x["if_clutter"]
        im_log["recent_order_forbid_date_cnt"] = recent_order_forbid_date_cnt
        im_log["fc_list"] = json_fc_list
        im_log["dish_status"] = x["dish_status"]
        im_log["status"] = 0 if rount_categories != 'default' else 1
        im_data["tgt_inv"] = im_log
        im_data["real_inventory"] = x["real_inventory"]
        im_data["is_work_time"] = 1 if work_time>0 else 0
        im_data["logistic"] = data_logistic
        im_data["order_freq"] = data_order_freq
        im_data["receive"] = x["receive"]
        im_data['order_type'] = order_type
        im_data["str_deliver_date"] = str_deliver_date
        im_data["recommend_if_inventory_false"] = recommend_if_inventory_false

        x["calc_log"] = json.dumps(im_data)
        x["err_log"] = json.dumps(err_data)
        return x[["calc_log", "err_log"]]


# 锅底订货策略
class strategyTargetInventoryPrimers(strategyBase):
    def __init__(self, ds):
        super(strategyTargetInventoryPrimers, self).__init__(ds)
        self.ds = ds
    def fixData(self, x):
        err_log = {}
        if len(str(x["fc_list"])) == 2 and float(x["if_clutter"]) != 1:
            err_log["status"] = 1
            err_log["fc_list"] = x["fc_list"]
            err_log["dish_status"] = x["dish_status"]
            status = 1
        else:
            status = 0
        return status, err_log

    def calDeltaDate(self, ds, delta):
        # 销售日=订货日+leading time+1(晚上到货)；如果leading time ==0,则默认为1
        strTime = datetime.datetime.strptime(str(ds), "%Y%m%d")
        saledate = strTime + datetime.timedelta(days=delta)
        new_ds = saledate.strftime("%Y%m%d")
        return new_ds
    
    def dymaic_calc_max_target(self, x):
        # 最小目标库存： max30*weight+high_sale+2*low_sale 上取整（周内取0.8，周末1）
        # 最大目标库存：最小+max30
        max_qty = float(x['max_qty']) # 30天最大销量
        avg_hight_dailysales = float(x['avg_hight_dailysales']) if float(x['avg_hight_dailysales']) > 0 else 0.1
        avg_low_dailysales = float(x['avg_low_dailysales']) # 7日高销
        unit_name = x["material_base_unit_name"]
        unit_code = x["material_base_unit_code"]
        date_type_list = json.loads(x['date_type_list'])
        logistic = json.loads(x['logistic'])
        leading_time = logistic['leading_time']
        sale_date = self.calDeltaDate(self.ds, leading_time + 1)
        sale_date_tommorrow = self.calDeltaDate(sale_date, 1)
        sale_date_flag = json.loads(date_type_list[sale_date]) if sale_date in date_type_list else [1,1,1,1]
        sale_date_tommorrow_flag = json.loads(date_type_list[sale_date_tommorrow]) if sale_date_tommorrow in date_type_list else [1,1,1,1]

        sale_date_sign = True if str(sale_date_flag[0]) == '1' or str(sale_date_flag[1]) == '1' or str(sale_date_tommorrow_flag[0]) == '1' or str(sale_date_tommorrow_flag[1]) == '1' else False
        
        weight = 1.2 if sale_date_sign else 1


        if float(x["max_target_inventory"]) == 0.0 and avg_hight_dailysales > 0.1:
            min_target_inventory = math.ceil(max_qty * weight + avg_hight_dailysales + 2 * avg_low_dailysales)
            max_target_inventory = min_target_inventory + max_qty * 1.2
            x['min_target_inventory'] = min_target_inventory
            x['max_target_inventory'] = max_target_inventory
        
        return sale_date_sign

    def run(self, x):
        # 判断菜品状态
        json_dish_status = json.loads(x["dish_status"])
        # print(x)
        material_status = 0
        if len(x["dish_status"]) > 2:
            for json_dish_status_0 in json_dish_status["dish_status"]:
                is_sale = json_dish_status_0["is_sale"]
                is_delete = json_dish_status_0["is_delete"]
                material_status += 1 if is_sale == "Y" and is_delete == "N" else 0
        else:
            material_status = -1

        status, err_log = self.fixData(x)
        im_data = json.loads(x["calc_log"])
        err_data = json.loads(x["err_log"])
        order_type = im_data['order_type']

        if "material_sale" in json.loads(x["material_sale"]):
            im_data["material_sale"] = json.loads(x["material_sale"])["material_sale"]
        else:
            material_sale_log = {}
            material_sale_log["stock_unit_code"] = -1
            material_sale_log["avg_sale_7"] = 0
            material_sale_log["avg_sale_14"] = 0
            im_data["material_sale"] = material_sale_log

        im_data["material_status"] = material_status
        im_data["route_categories"] = x["route_categories"]

        im_log = {}
        json_fc_list = json.loads(x["fc_list"]) if x['fc_list'] == x['fc_list'] else {}
        json_fc_list = self.copy_fclist(json_fc_list)
        work_time = x["work_time"]
        
        #计算是否当天到当天用 1016 海南仓限定
        is_deal_busi_day = x["is_deal_busi_day"]
        day_nums = x["day_nums"]

        data_logistic = json.loads(x["logistic"])
        data_order_freq = json.loads(x["order_freq"])
        order_forbid_date_list = data_order_freq["no_order_date"]

        str_calc_date = self.calc_date
        calc_date = datetime.datetime.strptime(str_calc_date, "%Y%m%d")
        #交货日期计算
        leading_time = data_logistic["leading_time"]
        deliver_date = calc_date + datetime.timedelta(days= int(leading_time))
        str_deliver_date = datetime.datetime.strftime(deliver_date, "%Y%m%d")
        # 添加加工时间（解冻）
        leading_time += int(work_time)
        #计算是否当天到当天用 1016 海南仓限定
        if is_deal_busi_day == '是':
            leading_time_new = leading_time + int(day_nums)
        else:
            leading_time_new = leading_time + 1
        biz_date = calc_date + datetime.timedelta(days=leading_time_new)
        str_biz_date = datetime.datetime.strftime(biz_date, "%Y%m%d")
        final_date = str_biz_date
        fc_list = json.loads(json_fc_list[str_biz_date]) if str_biz_date in json_fc_list else {"forecast_qty":0, "new_std":0,"divides":"N","claim_loss_ratio":0.0}

        param_std = 3
        safe_day = 2

        # 目标库存计算
        claim_ratio = fc_list["claim_loss_ratio"] if fc_list['claim_loss_ratio']==fc_list['claim_loss_ratio'] else 0.0
        im_log["claim_ratio"] = claim_ratio

        if status == 1:
            im_log["param_std"] = param_std
            im_log["final_date"] = final_date
            im_log["safe_day"] = safe_day
            im_log["leading_time"] = leading_time
            im_log["target_inventory"] = 0
            im_log["target_inventory_stock_day"] = 0
            im_log["fc_list"] = json_fc_list
            im_log["dish_status"] = x["dish_status"]
            im_log["status"] = 1
            im_log["stock_days"] = 1
            im_log["order_forbid_date_list"] = order_forbid_date_list
            im_log["next_order_date"] = x["next_order_date"]
            im_log["stock_days"] = x["stock_days"]
            im_data["tgt_inv"] = im_log
            im_data["receive"] = x["receive"]
            im_data["is_work_time"] = 1 if work_time>0 else 0
            im_data["str_deliver_date"] = str_deliver_date
            x["calc_log"] = json.dumps(im_data)
            err_data["tgt_inv"] = err_log
            x["err_log"] = json.dumps(err_data)
            return x[["calc_log", "err_log"]]

        if str_calc_date in order_forbid_date_list:
            im_log["is_not_order_day"] = True
            im_log["param_std"] = param_std
            im_log["final_date"] = final_date
            im_log["safe_day"] = safe_day
            im_log["leading_time"] = leading_time
            im_log["target_inventory"] = 0
            im_log["target_inventory_stock_day"] = 0
            im_log["fc_list"] = json_fc_list
            im_log["dish_status"] = x["dish_status"]
            im_log["status"] = 2
            im_log["stock_days"] = 1
            im_log["order_forbid_date_list"] = order_forbid_date_list
            im_log["next_order_date"] = x["next_order_date"]
            im_log["stock_days"] = x["stock_days"]
            im_data["tgt_inv"] = im_log
            im_data["real_inventory"] = x["real_inventory"]
            im_data["receive"] = x["receive"]
            im_data["str_deliver_date"] = str_deliver_date
            x["calc_log"] = json.dumps(im_data)
            x["status"] = 0
            return x[["calc_log", "err_log"]]

        # 目标库存计算逻辑重构，直接把默认安全天数 和 备货天数 取 mx
        # 1.销售日单天目标库存

        forecast_qty, forecast_std = float(fc_list["forecast_qty"]), float(fc_list["new_std"])
        target_inventory_single_day = forecast_qty * (1.0 + claim_ratio) + forecast_std * param_std

        # 2.安全天数，不配置默认1天
        stock_days = x["stock_days"] if x["stock_days"] is not None else 1

        # 3.看下一个订货日是不是不可开货，如果是，不可开货的安全天数至少是2天,然后往后找连续的不可开货天数
        str_next_calc_date = datetime.datetime.strftime(biz_date - datetime.timedelta(days=leading_time_new - 1), "%Y%m%d")
        recent_order_forbid_date_cnt = int(x['day_diff'])
        #    recent_order_forbid_date_cnt = 2 if str_next_calc_date in order_forbid_date_list else 1
        #if recent_order_forbid_date_cnt == 2:
        #    for i in range(2, 21):
        #        tmp_biz_date = biz_date + datetime.timedelta(days=i)
        #        tmp_calc_date = tmp_biz_date - datetime.timedelta(days=leading_time_new)
        #        str_tmp_calc_date = datetime.datetime.strftime(tmp_calc_date, "%Y%m%d")
        #        if str_tmp_calc_date in order_forbid_date_list:
        #            recent_order_forbid_date_cnt += 1
        #        else:
        #            break

        # 4.根据不可开货天数计算标准差衰减
        param_std_decay = param_std * pow(math.e, -0.3 * (recent_order_forbid_date_cnt - 1))

        target_inventory_safe_day = 0
        target_inventory_stock_day = 0
        target_inventory_forbid_date = 0
        for i in range(0, 21):
            tmp_biz_date = biz_date + datetime.timedelta(days=i)
            str_tmp_biz_date = datetime.datetime.strftime(tmp_biz_date, "%Y%m%d")
            fc_list = json.loads(json_fc_list[str_tmp_biz_date]) if str_tmp_biz_date in json_fc_list else {
                "forecast_qty": 0,
                "new_std": 0}
            forecast_qty, forecast_std = float(fc_list["forecast_qty"]), float(fc_list["new_std"])
            # 计算安全天数目标库存
            if i < safe_day:
                target_inventory_safe_day += forecast_qty * (1.0 + claim_ratio)
            if i < stock_days:
                # 往下游传，用来计算实际开货数
                target_inventory_stock_day += forecast_qty * (1.0 + claim_ratio)
            # 计算不可开货天数目标库存
            if i < recent_order_forbid_date_cnt and recent_order_forbid_date_cnt > 1:
                target_inventory_forbid_date += forecast_qty * (1.0 + claim_ratio) + forecast_std * param_std_decay

        # 取max，
        # 判断单天的订货量是否在阈值内
        target_inventory = max(max(target_inventory_single_day, target_inventory_safe_day), 0)
        sale_date_sign = self.dymaic_calc_max_target(x)
        min_target_inventory = float(x["min_target_inventory"])
        max_target_inventory = float(x["max_target_inventory"])
        target_inventory_begin = 0

        if min_target_inventory > 0 and min_target_inventory < max_target_inventory and target_inventory > 0:
            if target_inventory < min_target_inventory:
                target_inventory_begin = target_inventory
                target_inventory = min_target_inventory
                order_type = '最小目标库存阈值'
            elif target_inventory > max_target_inventory:
                target_inventory_begin = target_inventory
                target_inventory = max_target_inventory
                order_type = '最大目标库存阈值'
            else:
                pass
        else:
            pass

        if recent_order_forbid_date_cnt > 1:
            target_inventory = max(max(target_inventory, target_inventory_forbid_date), 0)

        if float(x["onthewaynum"]) > 0:
            target_inventory = float(x["onthewaynum"])
            order_type = '非日配目标库存'
        if float(x["if_clutter"]) == 1:
            target_inventory = float(x["final_inventory"])
            order_type = '消耗品策略'

        im_log["param_std"] = param_std
        im_log["final_date"] = final_date
        im_log["safe_day"] = safe_day
        im_log["leading_time"] = leading_time
        im_log["target_inventory"] = target_inventory
        im_log["target_inventory_single_day"] = target_inventory_single_day
        im_log["target_inventory_safe_day"] = target_inventory_safe_day
        im_log["target_inventory_forbid_date"] = target_inventory_forbid_date
        im_log["target_inventory_stock_day"] = target_inventory_stock_day
        im_log["order_forbid_date_list"] = order_forbid_date_list
        im_log["next_order_date"] = x["next_order_date"]
        im_log["recent_order_forbid_date_cnt"] = recent_order_forbid_date_cnt
        im_log["dish_status"] = x["dish_status"]
        im_log["fc_list"] = json_fc_list
        im_log["status"] = 0
        im_log["onthewaynum"] = float(x["onthewaynum"])
        im_log["day_diff"] = x["day_diff"]
        im_log["final_inventory"] = float(x["final_inventory"])
        im_log["if_clutter"] = x["if_clutter"]
        im_log["stock_days"] = x["stock_days"]
        im_log["min_target_inventory"] = min_target_inventory
        im_log["max_target_inventory"] = max_target_inventory
        im_log["sale_date_sign"] = sale_date_sign
        im_data["tgt_inv"] = im_log
        im_data["logistic"] = data_logistic
        im_data["order_freq"] = data_order_freq
        im_data["real_inventory"] = x["real_inventory"]
        im_data["receive"] = x["receive"]
        im_data['order_type'] = order_type
        im_data["target_inventory_begin"] = target_inventory_begin
        im_data["str_deliver_date"] = str_deliver_date
        x["calc_log"] = json.dumps(im_data)
        x["err_log"] = json.dumps(err_data)
        return x[["calc_log", "err_log"]]


# 成品菜订货策略
class strategyTargetInventoryIkms(strategyBase):
    def __init__(self, ds):
        super(strategyTargetInventoryIkms, self).__init__(ds)

    def fixData(self, x):
        err_log = {}
        if len(str(x["fc_list"])) == 2 and float(x["if_clutter"]) != 1:
            err_log["status"] = 1
            err_log["fc_list"] = x["fc_list"]
            err_log["dish_status"] = x["dish_status"]
            status = 1
        else:
            status = 0
        return status, err_log

    def run(self, x):
        # 判断菜品状态
        json_dish_status = json.loads(x["dish_status"])
        material_status = 0
        if len(x["dish_status"]) > 2:
            for json_dish_status_0 in json_dish_status["dish_status"]:
                is_sale = json_dish_status_0["is_sale"]
                is_delete = json_dish_status_0["is_delete"]
                material_status += 1 if is_sale == "Y" and is_delete == "N" else 0
        else:
            material_status = -1

        status, err_log = self.fixData(x)
        im_data = json.loads(x["calc_log"])
        err_data = json.loads(x["err_log"])

        if "material_sale" in json.loads(x["material_sale"]):
            im_data["material_sale"] = json.loads(x["material_sale"])["material_sale"]
        else:
            material_sale_log = {}
            material_sale_log["stock_unit_code"] = -1
            material_sale_log["avg_sale_7"] = 0
            material_sale_log["avg_sale_14"] = 0
            im_data["material_sale"] = material_sale_log

        im_data["material_status"] = material_status
        im_data["route_categories"] = x["route_categories"]

        im_log = {}
        json_fc_list = json.loads(x["fc_list"]) if x['fc_list'] == x['fc_list'] else {}
        work_time = int(x["work_time"])
        #计算是否当天到当天用 1016 海南仓限定
        is_deal_busi_day = x["is_deal_busi_day"]
        day_nums = x["day_nums"]

        data_logistic = json.loads(x["logistic"])
        data_order_freq = json.loads(x["order_freq"])
        order_forbid_date_list = data_order_freq["no_order_date"]
        str_calc_date = self.calc_date
        calc_date = datetime.datetime.strptime(str_calc_date, "%Y%m%d")
        leading_time = data_logistic["leading_time"]
        qty_add = float(x["qty_add"])
        up_ratio = float(x["up_ratio"])

        # 添加加工时间（解冻）
        leading_time += int(work_time)
        #计算是否当天到当天用 1016 海南仓限定
        if is_deal_busi_day == '是':
            leading_time_new = leading_time + int(day_nums)
        else:
            leading_time_new = leading_time + 1
        biz_date = calc_date + datetime.timedelta(days=leading_time_new)
        str_biz_date = datetime.datetime.strftime(biz_date, "%Y%m%d")
        final_date = str_biz_date

        # 成品菜采用预测+1.5倍标准差的方式
        param_std = 1
        safe_day = 1
        fc_list = json.loads(json_fc_list[str_biz_date]) if str_biz_date in json_fc_list else {
            "forecast_qty": 0,
            "new_std": 0,
            "claim_loss_ratio":0.0}
        json_claim_ratio = fc_list["claim_loss_ratio"]
        forecast_qty, forecast_std = float(fc_list["forecast_qty"]), float(fc_list["new_std"])
        forecast_qty = forecast_qty * (1+up_ratio) + qty_add
        target_inventory = max(forecast_qty, 0)

        im_log["claim_ratio"] = json_claim_ratio

        if status == 1:
            im_log["param_std"] = param_std
            im_log["final_date"] = final_date
            im_log["safe_day"] = safe_day
            im_log["leading_time"] = leading_time
            im_log["target_inventory"] = 0
            im_log["fc_list"] = json_fc_list
            im_log["dish_status"] = x["dish_status"]
            im_log["status"] = 1
            im_log["stock_days"] = x["stock_days"]
            im_log["order_forbid_date_list"] = order_forbid_date_list
            im_data["tgt_inv"] = im_log
            im_data["is_work_time"] = 1 if work_time>0 else 0

            x["calc_log"] = json.dumps(im_data)
            err_data["tgt_inv"] = err_log
            x["err_log"] = json.dumps(err_data)
            return x[["calc_log", "err_log"]]


        if float(x["onthewaynum"]) > 0:
            target_inventory = float(x["onthewaynum"])
            order_type = '非日配目标库存'
        if float(x["if_clutter"]) == 1:
            target_inventory = float(x["final_inventory"])
            order_type = '消耗品策略'

        im_log["param_std"] = param_std
        im_log["final_date"] = final_date
        im_log["safe_day"] = safe_day
        im_log["leading_time"] = leading_time
        im_log["target_inventory"] = target_inventory
        im_log["order_forbid_date_list"] = order_forbid_date_list
        im_log["next_order_date"] = x["next_order_date"]
        im_log["fc_list"] = json_fc_list
        im_log["dish_status"] = x["dish_status"]
        im_log["status"] = 0
        im_log["onthewaynum"] = float(x["onthewaynum"])
        im_log["day_diff"] = x["day_diff"]
        im_log["final_inventory"] = float(x["final_inventory"])
        im_log["if_clutter"] = x["if_clutter"]
        im_log["stock_days"] = x["stock_days"]
        im_log["up_ratio"] = x["up_ratio"]
        im_log["qty_add"] = x["qty_add"]
        im_data["tgt_inv"] = im_log
        im_data["logistic"] = data_logistic
        im_data["order_freq"] = data_order_freq
        im_data["is_work_time"] = 1 if work_time>0 else 0
        im_data["real_inventory"] = x["real_inventory"]
        im_data["receive"] = x["receive"]
        x["calc_log"] = json.dumps(im_data)
        x["err_log"] = json.dumps(err_data)
        return x[["calc_log", "err_log"]]


# 出库法订货策略
class strategyTargetInventoryOut(strategyBase):
    def __init__(self, ds):
        super(strategyTargetInventoryOut, self).__init__(ds)

    def run(self, x):

        im_log = {}
        im_data = json.loads(x["calc_log"])
        err_data = json.loads(x["err_log"])
        json_dish_status = json.loads(x["dish_status"])
        json_fc_list = json.loads(x["fc_list"]) if x['fc_list'] == x['fc_list'] else {}
        work_time = int(x["work_time"])
        
        #计算是否当天到当天用 1016 海南仓限定
        is_deal_busi_day = x["is_deal_busi_day"]
        day_nums = x["day_nums"]

        data_logistic = json.loads(x["logistic"])
        data_order_freq = json.loads(x["order_freq"])
        order_forbid_date_list = data_order_freq["no_order_date"]
        leading_time = data_logistic["leading_time"]
        out_bound = x["out_sale"]
        residue = x["residue"]
        order_type = im_data['order_type']

        
        # 判断菜品状态
        material_status = 0
        if len(x["dish_status"]) > 2:
            for json_dish_status_0 in json_dish_status["dish_status"]:
                is_sale = json_dish_status_0["is_sale"]
                is_delete = json_dish_status_0["is_delete"]
                material_status += 1 if is_sale == "Y" and is_delete == "N" else 0
        else:
            material_status = -1

        if "material_sale" in json.loads(x["material_sale"]):
            im_data["material_sale"] = json.loads(x["material_sale"])["material_sale"]
        else:
            material_sale_log = {}
            material_sale_log["stock_unit_code"] = -1
            material_sale_log["avg_sale_7"] = 0
            material_sale_log["avg_sale_14"] = 0
            im_data["material_sale"] = material_sale_log

        #交货日期计算
        deliver_date = calc_date + datetime.timedelta(days= int(leading_time))
        str_deliver_date = datetime.datetime.strftime(deliver_date, "%Y%m%d")
        # 添加加工时间（解冻）
        leading_time += int(work_time)

        # 损耗外卖buffer
        fc_list = json.loads(json_fc_list[self.calc_date]) if self.calc_date in json_fc_list else {
            "claim_loss_ratio": 0.0}
        claim_ratio = fc_list["claim_loss_ratio"] if fc_list['claim_loss_ratio']==fc_list['claim_loss_ratio'] else 0.0
        json_claim_ratio = claim_ratio

        str_calc_date = self.calc_date
        calc_date = datetime.datetime.strptime(str_calc_date, "%Y%m%d")
        

        if str_calc_date in order_forbid_date_list:
            im_log["is_not_order_day"] = True
            im_log["param_std"] = 0
            im_log["safe_day"] = 0
            im_log["leading_time"] = leading_time
            im_log["target_inventory"] = 0
            im_log["target_inventory_stock_day"] = 0
            im_log["fc_list"] = json_fc_list
            im_log["dish_status"] = x["dish_status"]
            im_log["status"] = 2
            im_log["stock_days"] = 1
            im_log["claim_ratio"] = json_claim_ratio
            im_log["order_forbid_date_list"] = order_forbid_date_list
            im_log["next_order_date"] = x["next_order_date"]
            im_log["stock_days"] = x["stock_days"]
            im_data["tgt_inv"] = im_log
            im_data["real_inventory"] = x["real_inventory"]
            im_data["receive"] = x["receive"]
            im_data["material_status"] = material_status
            im_data["route_categories"] = x["route_categories"]
            im_data["is_work_time"] = 1 if work_time>0 else 0
            im_data["str_deliver_date"] = str_deliver_date
            x["calc_log"] = json.dumps(im_data)
            x["status"] = 0
            return x[["calc_log", "err_log"]]

        # 安全天数，不配置默认1天
        stock_days = x["stock_days"] if x["stock_days"] is not None else 1

        #计算是否当天到当天用 1016 海南仓限定
        if is_deal_busi_day == '是':
            leading_time_new = leading_time + int(day_nums)
        else:
            leading_time_new = leading_time + 1
        # 看下一个订货日是不是不可开货，如果是，不可开货的安全天数至少是2天,然后往后找连续的不可开货天数
        biz_date = calc_date + datetime.timedelta(days=leading_time_new)
        str_biz_date = datetime.datetime.strftime(biz_date, "%Y%m%d")
        final_date = str_biz_date
        str_next_calc_date = datetime.datetime.strftime(biz_date - datetime.timedelta(days=leading_time_new - 1), "%Y%m%d")
        recent_order_forbid_date_cnt = int(x['day_diff'])
        #recent_order_forbid_date_cnt = 2 if str_next_calc_date in order_forbid_date_list else 1
        #if recent_order_forbid_date_cnt == 2:
        #    for i in range(2, 7):
        #        tmp_biz_date = biz_date + datetime.timedelta(days=i)
        #        tmp_calc_date = tmp_biz_date - datetime.timedelta(days=leading_time_new)
        #        str_tmp_calc_date = datetime.datetime.strftime(tmp_calc_date, "%Y%m%d")
        #        if str_tmp_calc_date in order_forbid_date_list:
        #            recent_order_forbid_date_cnt += 1
        #        else:
        #            break

        # 出库法订货量
        target_inventory = out_bound * recent_order_forbid_date_cnt

        # 如果上次订货后的剩余量大于3倍昨日出库，不订货
        # target_inventory = 0 if residue > 3 * out_bound else target_inventory
        if float(x["onthewaynum"]) > 0:
            target_inventory = float(x["onthewaynum"])
            order_type = '非日配目标库存'
        if float(x["if_clutter"]) == 1:
            target_inventory = float(x["final_inventory"])
            order_type = '消耗品策略'

        im_log["param_std"] = 0
        im_log["final_date"] = final_date
        im_log["safe_day"] = 0
        im_log["leading_time"] = leading_time
        im_log["target_inventory"] = target_inventory
        im_log["target_inventory_single_day"] = 0
        im_log["target_inventory_safe_day"] = 0
        im_log["target_inventory_forbid_date"] = target_inventory
        im_log["target_inventory_stock_day"] = 0
        im_log["order_forbid_date_list"] = order_forbid_date_list
        im_log["next_order_date"] = x["next_order_date"]
        im_log["recent_order_forbid_date_cnt"] = recent_order_forbid_date_cnt
        im_log["dish_status"] = x["dish_status"]
        im_log["fc_list"] = json_fc_list
        im_log["status"] = 0
        im_log["onthewaynum"] = float(x["onthewaynum"])
        im_log["day_diff"] = x["day_diff"]
        im_log["final_inventory"] = float(x["final_inventory"])
        im_log["if_clutter"] = x["if_clutter"]
        im_log["stock_days"] = x["stock_days"]
        im_log["claim_ratio"] = json_claim_ratio
        im_data["tgt_inv"] = im_log
        im_data["logistic"] = data_logistic
        im_data["order_freq"] = data_order_freq
        im_data["real_inventory"] = x["real_inventory"]
        im_data["receive"] = x["receive"]
        im_data["target_inventory_begin"] = 0
        im_data["min_target_inventory"] = 0
        im_data["max_target_inventory"] = 0
        im_data["is_work_time"] = 1 if work_time>0 else 0
        im_data["material_status"] = material_status
        im_data["route_categories"] = x["route_categories"]
        im_data['order_type'] = order_type
        im_data["str_deliver_date"] = str_deliver_date
        x["calc_log"] = json.dumps(im_data)
        x["err_log"] = json.dumps(err_data)
        return x[["calc_log", "err_log"]]


# 短保品订货策略
class strategyTargetInventoryShort(strategyBase):
    def __init__(self, ds):
        super(strategyTargetInventoryShort, self).__init__(ds)

    def fixData(self, x):
        err_log = {}
        if len(str(x["fc_list"])) == 2 and float(x["if_clutter"]) != 1:
            err_log["status"] = 1
            err_log["fc_list"] = x["fc_list"]
            err_log["dish_status"] = x["dish_status"]
            status = 1
        else:
            status = 0
        return status, err_log

    def run(self, x):
        # 判断菜品状态
        json_dish_status = json.loads(x["dish_status"])
        # print(x)
        material_status = 0
        if len(x["dish_status"]) > 2:
            for json_dish_status_0 in json_dish_status["dish_status"]:
                is_sale = json_dish_status_0["is_sale"]
                is_delete = json_dish_status_0["is_delete"]
                material_status += 1 if is_sale == "Y" and is_delete == "N" else 0
        else:
            material_status = -1

        x["material_status"] = material_status

        status, err_log = self.fixData(x)
        im_data = json.loads(x["calc_log"])
        err_data = json.loads(x["err_log"])
        order_type = im_data['order_type']

        if "material_sale" in json.loads(x["material_sale"]):
            im_data["material_sale"] = json.loads(x["material_sale"])["material_sale"]
        else:
            material_sale_log = {}
            material_sale_log["stock_unit_code"] = -1
            material_sale_log["avg_sale_7"] = 0
            material_sale_log["avg_sale_14"] = 0
            im_data["material_sale"] = material_sale_log

        im_data["material_status"] = material_status
        im_data["route_categories"] = x["route_categories"]

        im_log = {}
        json_fc_list = json.loads(x["fc_list"]) if x['fc_list'] == x['fc_list'] else {}
        work_time = x["work_time"]
        #计算是否当天到当天用 1016 海南仓限定
        is_deal_busi_day = x["is_deal_busi_day"]
        day_nums = x["day_nums"]

        data_logistic = json.loads(x["logistic"])
        data_order_freq = json.loads(x["order_freq"])
        order_forbid_date_list = data_order_freq["no_order_date"]
        expiration_date = float(x["safe_day"])

        str_calc_date = self.calc_date
        calc_date = datetime.datetime.strptime(str_calc_date, "%Y%m%d")
        #交货日期计算
        leading_time = data_logistic["leading_time"]
        deliver_date = calc_date + datetime.timedelta(days= int(leading_time))
        str_deliver_date = datetime.datetime.strftime(deliver_date, "%Y%m%d")
        # 添加加工时间（解冻）
        leading_time += int(work_time)

        #计算是否当天到当天用 1016 海南仓限定
        if is_deal_busi_day == '是':
            leading_time_new = leading_time + int(day_nums)
        else:
            leading_time_new = leading_time + 1
        biz_date = calc_date + datetime.timedelta(days=leading_time_new)
        str_biz_date = datetime.datetime.strftime(biz_date, "%Y%m%d")
        final_date = str_biz_date
        fc_list = json.loads(json_fc_list[str_biz_date]) if str_biz_date in json_fc_list else {"forecast_qty":0, "new_std":0,"divides":"N","claim_loss_ratio":0.0}


        im_log["divides"] = fc_list["divides"]
        im_log["expiration_date"] = expiration_date

        # 目标库存计算策略
        claim_ratio = fc_list['claim_loss_ratio'] if fc_list['claim_loss_ratio']==fc_list['claim_loss_ratio'] else 0.0
        im_log["claim_ratio"] = claim_ratio

        if status == 1:
            im_log["param_std"] = 0
            im_log["final_date"] = final_date
            im_log["safe_day"] = 0
            im_log["leading_time"] = leading_time
            im_log["target_inventory"] = 0
            im_log["target_inventory_stock_day"] = 0
            im_log["fc_list"] = json_fc_list
            im_log["dish_status"] = x["dish_status"]
            im_log["status"] = 1
            im_log["next_order_date"] = x["next_order_date"]
            im_log["order_forbid_date_list"] = order_forbid_date_list
            im_data["tgt_inv"] = im_log
            im_data["is_work_time"] = 1 if work_time>0 else 0
            im_data["real_inventory"] = x["real_inventory"]
            im_data["receive"] = x["receive"]
            im_data["str_deliver_date"] = str_deliver_date
            x["calc_log"] = json.dumps(im_data)
            err_data["tgt_inv"] = err_log
            x["err_log"] = json.dumps(err_data)
            return x[["calc_log", "err_log"]]

        if str_calc_date in order_forbid_date_list:
            im_log["is_not_order_day"] = True
            im_log["param_std"] = 0
            im_log["final_date"] = final_date
            im_log["safe_day"] = 0
            im_log["leading_time"] = leading_time
            im_log["target_inventory"] = 0
            im_log["target_inventory_stock_day"] = 0
            im_log["fc_list"] = json_fc_list
            im_log["dish_status"] = x["dish_status"]
            im_log["status"] = 2
            im_log["next_order_date"] = x["next_order_date"]
            im_log["order_forbid_date_list"] = order_forbid_date_list
            im_data["tgt_inv"] = im_log
            im_data["is_work_time"] = 1 if work_time>0 else 0
            im_data["real_inventory"] = x["real_inventory"]
            im_data["receive"] = x["receive"]
            im_data["str_deliver_date"] = str_deliver_date
            x["calc_log"] = json.dumps(im_data)
            x["status"] = 0
            return x[["calc_log", "err_log"]]


        forecast_qty, forecast_std = float(fc_list["forecast_qty"]), float(fc_list["new_std"])
        if x['material_code'] in ("3001899","4016895","4032828","4700095","4732881","1002112","4003303","1000649"):
            safe_rate = 1.2
        elif x['material_code'] in ('4034009','4034775','3725541'):
            safe_rate = 1
        else : 
            safe_rate = 1.4
        
        #判断不可开货日
        #看下一个订货日是不是不可开货，如果是，不可开货的安全天数至少是2天,然后往后找连续的不可开货天数
        str_next_calc_date = datetime.datetime.strftime(biz_date - datetime.timedelta(days=leading_time_new - 1), "%Y%m%d")
        recent_order_forbid_date_cnt = int(x['day_diff'])
        #recent_order_forbid_date_cnt = 2 if str_next_calc_date in order_forbid_date_list else 1
        #if recent_order_forbid_date_cnt == 2:
        #    for i in range(2, 21):
        #        tmp_biz_date = biz_date + datetime.timedelta(days=i)
        #        tmp_calc_date = tmp_biz_date - datetime.timedelta(days=leading_time_new)
        #        str_tmp_calc_date = datetime.datetime.strftime(tmp_calc_date, "%Y%m%d")
        #        if str_tmp_calc_date in order_forbid_date_list:
        #            recent_order_forbid_date_cnt += 1
        #        else:
        #            break
        # 计算不可开货天数目标库存
        for i in range(0, recent_order_forbid_date_cnt) :
            tmp_biz_date = biz_date + datetime.timedelta(days=i)
            str_tmp_biz_date = datetime.datetime.strftime(tmp_biz_date, "%Y%m%d")
            fc_list = json.loads(json_fc_list[str_tmp_biz_date]) if str_tmp_biz_date in json_fc_list else {
                "forecast_qty": 0,
                "new_std": 0}
            forecast_qty, forecast_std = float(fc_list["forecast_qty"]), float(fc_list["new_std"]) 
            if i < recent_order_forbid_date_cnt and recent_order_forbid_date_cnt > 1:
                forecast_qty += forecast_qty 
                
        V0 = 0
        recommend_if_inventory_false = []
        for i in range(0, 7):
            tmp_biz_date = biz_date + datetime.timedelta(days=i)
            str_tmp_biz_date = datetime.datetime.strftime(tmp_biz_date, "%Y%m%d")
            fc_list = json.loads(json_fc_list[str_tmp_biz_date]) if str_tmp_biz_date in json_fc_list else {
                "forecast_qty": 0,
                "new_std": 0}
            forecast_qty1, forecast_std = float(fc_list["forecast_qty"]), float(fc_list["new_std"])
            if i < recent_order_forbid_date_cnt:
                V0 += forecast_qty1
                if i == 0:
                    recommend_if_inventory_false.append(V0)
        recommend_if_inventory_false.append(V0)

        order_type = '短保品'
        target_inventory = forecast_qty * safe_rate


        
        im_log['recommend_if_inventory_false'] = recommend_if_inventory_false
        im_log["is_short_sku"] = True
        im_log["param_std"] = 0
        im_log["final_date"] = final_date
        im_log["safe_day"] = 0
        im_log["leading_time"] = leading_time
        im_log["target_inventory"] = target_inventory
        im_log["target_inventory_stock_day"] = 0
        im_log["safe_rate"] = safe_rate
        im_log["fc_list"] = json_fc_list
        im_log["dish_status"] = x["dish_status"]
        im_log["status"] = 0
        im_log["next_order_date"] = x["next_order_date"]
        im_log["recent_order_forbid_date_cnt"] = recent_order_forbid_date_cnt
        im_log["order_forbid_date_list"] = order_forbid_date_list
        im_data["tgt_inv"] = im_log
        im_data["is_work_time"] = 1 if work_time>0 else 0
        im_data["real_inventory"] = x["real_inventory"]
        im_data["receive"] = x["receive"]
        im_data['order_type'] = order_type
        im_data["str_deliver_date"] = str_deliver_date
        x["calc_log"] = json.dumps(im_data)
        x["status"] = 0
        return x[["calc_log", "err_log"]]

# 早截单品订货策略
class strategyTargetInventoryCutoff(strategyBase):
    def __init__(self, ds):
        super(strategyTargetInventoryCutoff, self).__init__(ds)

    def fixData(self, x):
        err_log = {}
        if len(str(x["fc_list"])) == 2 and float(x["if_clutter"]) != 1:
            err_log["status"] = 1
            err_log["fc_list"] = x["fc_list"]
            err_log["dish_status"] = x["dish_status"]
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
        # 判断菜品状态
        json_dish_status = json.loads(x["dish_status"])
        im_data = json.loads(x["calc_log"])
        err_data = json.loads(x["err_log"])
        order_type = im_data['order_type']
        work_time = x["work_time"]
        #计算是否当天到当天用 1016 海南仓限定
        is_deal_busi_day = x["is_deal_busi_day"]
        day_nums = x["day_nums"]

        data_logistic = json.loads(x["logistic"])
        data_order_freq = json.loads(x["order_freq"])
        order_forbid_date_list = data_order_freq["no_order_date"]
        expiration_date = float(x["safe_day"])
        leading_time = data_logistic["leading_time"]
        im_log = {}
        json_fc_list = json.loads(x["fc_list"]) if x['fc_list'] == x['fc_list'] else {}

        material_status = 0
        
        if len(x["dish_status"]) > 2:
            for json_dish_status_0 in json_dish_status["dish_status"]:
                is_sale = json_dish_status_0["is_sale"]
                is_delete = json_dish_status_0["is_delete"]
                material_status += 1 if is_sale == "Y" and is_delete == "N" else 0
        else:
            material_status = -1

        x["material_status"] = material_status
        status, err_log = self.fixData(x)
        im_data["material_status"] = material_status
        im_data["route_categories"] = x["route_categories"]

        if "material_sale" in json.loads(x["material_sale"]):
            im_data["material_sale"] = json.loads(x["material_sale"])["material_sale"]
        else:
            material_sale_log = {}
            material_sale_log["stock_unit_code"] = -1
            material_sale_log["avg_sale_7"] = 0
            material_sale_log["avg_sale_14"] = 0
            im_data["material_sale"] = material_sale_log

        str_calc_date = self.calc_date
        calc_date = datetime.datetime.strptime(str_calc_date, "%Y%m%d")
        #昨天
        yesterday = calc_date + datetime.timedelta(days=-1)
        str_yesterday = datetime.datetime.strftime(yesterday, "%Y%m%d")
        #实际下单日
        order_date = calc_date + datetime.timedelta(days=1)
        str_order_date = datetime.datetime.strftime(order_date, "%Y%m%d")
        #计算交货日期
        deliver_date = order_date + datetime.timedelta(days= int(leading_time))
        str_deliver_date = datetime.datetime.strftime(deliver_date, "%Y%m%d")
        # 添加加工时间（解冻）
        leading_time += int(work_time)

        #计算是否当天到当天用 1016 海南仓限定
        if x["material_code"] in ('4034851','4001923'):
            leading_time_new = leading_time + 0
        elif is_deal_busi_day == '是':
            leading_time_new = leading_time + int(day_nums)
        else:
            leading_time_new = leading_time + 1
            
        biz_date = order_date + datetime.timedelta(days=leading_time_new)
        str_biz_date = datetime.datetime.strftime(biz_date, "%Y%m%d")
        final_date = str_biz_date

        fc_list = json.loads(json_fc_list[str_biz_date]) if str_biz_date in json_fc_list else {"forecast_qty":0, "new_std":0,"divides":"N","claim_loss_ratio":0.0}

        im_log["divides"] = fc_list["divides"]
        im_log["expiration_date"] = expiration_date

        # 目标库存计算策略
        claim_ratio = fc_list['claim_loss_ratio'] if fc_list['claim_loss_ratio']==fc_list['claim_loss_ratio'] else 0.0
        im_log["claim_ratio"] = claim_ratio

        if status == 1:
            im_log["param_std"] = 0
            im_log["final_date"] = final_date
            im_log["safe_day"] = 0
            im_log["leading_time"] = leading_time
            im_log["target_inventory"] = 0
            im_log["target_inventory_stock_day"] = 0
            im_log["fc_list"] = json_fc_list
            im_log["dish_status"] = x["dish_status"]
            im_log["status"] = 1
            im_log["next_order_date"] = x["next_order_date"]
            im_log["order_forbid_date_list"] = order_forbid_date_list
            im_data["tgt_inv"] = im_log
            im_data["is_work_time"] = 1 if work_time>0 else 0
            im_data["real_inventory"] = x["real_inventory"]
            im_data["receive"] = x["receive"]
            im_data["str_deliver_date"] = str_deliver_date
            x["calc_log"] = json.dumps(im_data)
            err_data["tgt_inv"] = err_log
            x["err_log"] = json.dumps(err_data)
            return x[["calc_log", "err_log"]]

        if str_order_date in order_forbid_date_list:
            im_log["is_not_order_day"] = True
            im_log["param_std"] = 0
            im_log["final_date"] = final_date
            im_log["safe_day"] = 0
            im_log["leading_time"] = leading_time
            im_log["target_inventory"] = 0
            im_log["target_inventory_stock_day"] = 0
            im_log["fc_list"] = json_fc_list
            im_log["dish_status"] = x["dish_status"]
            im_log["status"] = 2
            im_log["next_order_date"] = x["next_order_date"]
            im_log["order_forbid_date_list"] = order_forbid_date_list
            im_data["tgt_inv"] = im_log
            im_data["is_work_time"] = 1 if work_time>0 else 0
            im_data["real_inventory"] = x["real_inventory"]
            im_data["receive"] = x["receive"]
            im_data["str_deliver_date"] = str_deliver_date
            x["calc_log"] = json.dumps(im_data)
            x["status"] = 0
            return x[["calc_log", "err_log"]]
        
        biz_date_sale = self.countDateSale(x,str_biz_date,str_yesterday)
        #判断不可开货日
        #看下一个订货日是不是不可开货，如果是，不可开货的安全天数至少是2天,然后往后找连续的不可开货天数
        str_next_calc_date = datetime.datetime.strftime(biz_date - datetime.timedelta(days=leading_time_new - 1), "%Y%m%d")
        recent_order_forbid_date_cnt = int(x['day_diff']) 
        #recent_order_forbid_date_cnt = 2 if str_next_calc_date in order_forbid_date_list else 1
        #if recent_order_forbid_date_cnt == 2:
        #    for i in range(2, 21):
        #        tmp_biz_date = biz_date + datetime.timedelta(days=i)
        #        tmp_calc_date = tmp_biz_date - datetime.timedelta(days=leading_time_new)
        #        str_tmp_calc_date = datetime.datetime.strftime(tmp_calc_date, "%Y%m%d")
        #        if str_tmp_calc_date in order_forbid_date_list:
        #            recent_order_forbid_date_cnt += 1
        #        else:
        #            break
        # 计算不可开货天数目标库存
        for i in range(1, recent_order_forbid_date_cnt) :
            tmp_biz_date = biz_date + datetime.timedelta(days=i)
            str_tmp_biz_date = datetime.datetime.strftime(tmp_biz_date, "%Y%m%d")
            tmp_biz_date_sale = self.countDateSale(x,str_tmp_biz_date,str_yesterday)
            if i < recent_order_forbid_date_cnt and recent_order_forbid_date_cnt > 1:
                biz_date_sale += tmp_biz_date_sale 
                
        
        if x['material_code'] in ("4034851","4001923"):
            safe_rate = 1.5
        elif x['material_code'] in ('1013275','4027758'):
            safe_rate = 1.3
        elif x["category_name"] == '蔬菜': 
            safe_rate = 1.6
        elif x["category_name"] == '保鲜' and recent_order_forbid_date_cnt == 1: 
            safe_rate = 1.6
        elif x["category_name"] == '保鲜' and recent_order_forbid_date_cnt >= 2: 
            safe_rate = 1.8
        else:
            safe_rate = 1.3
        
        target_inventory = biz_date_sale * safe_rate

        im_log["is_short_sku"] = True
        im_log["param_std"] = 0
        im_log["final_date"] = final_date
        im_log["safe_day"] = 0
        im_log["leading_time"] = leading_time
        im_log["target_inventory"] = target_inventory
        im_log["target_inventory_stock_day"] = 0
        im_log["safe_rate"] = safe_rate
        im_log["fc_list"] = json_fc_list
        im_log["dish_status"] = x["dish_status"]
        im_log["status"] = 0
        im_log["next_order_date"] = x["next_order_date"]
        im_log["recent_order_forbid_date_cnt"] = recent_order_forbid_date_cnt
        im_log["order_forbid_date_list"] = order_forbid_date_list
        im_data["tgt_inv"] = im_log
        im_data["is_work_time"] = 1 if work_time>0 else 0
        im_data["real_inventory"] = x["real_inventory"]
        im_data["receive"] = x["receive"]
        im_data["str_deliver_date"] = str_deliver_date
        x["calc_log"] = json.dumps(im_data)
        x["status"] = 0
        return x[["calc_log", "err_log"]]

# 新品订货策略
class strategyTargetInventoryNewMaterial(strategyBase):
    def __init__(self, ds):
        super(strategyTargetInventoryNewMaterial, self).__init__(ds)

    def fixData(self, x):
        err_log = {}
        if len(str(x["fc_list"])) == 2 and float(x["if_clutter"]) != 1:
            err_log["status"] = 1
            err_log["fc_list"] = x["fc_list"]
            err_log["dish_status"] = x["dish_status"]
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
        im_data = json.loads(x["calc_log"])
        err_data = json.loads(x["err_log"])
        data_spec = json.loads(x["spec"])
        json_dish_status = json.loads(x["dish_status"])
        order_type = im_data['order_type']
        work_time = x["work_time"]
        #计算是否当天到当天用 1016 海南仓限定
        is_deal_busi_day = x["is_deal_busi_day"]
        day_nums = x["day_nums"]

        data_logistic = json.loads(x["logistic"])
        data_order_freq = json.loads(x["order_freq"])
        order_forbid_date_list = data_order_freq["no_order_date"]
        expiration_date = float(x["safe_day"])
        leading_time = data_logistic["leading_time"]
        json_fc_list = json.loads(x["fc_list"]) if x['fc_list'] == x['fc_list'] else {}
        claim_ratio =  0.0
        new_material_json = json.loads(x["new_material_json"]) 
        real_out = new_material_json["sale_quantity"] if "sale_quantity" in new_material_json else 0
        trend_rate = new_material_json["rate"] if "rate" in new_material_json else 1

        str_calc_date = self.calc_date
        calc_date = datetime.datetime.strptime(str_calc_date, "%Y%m%d")
        #交货日期计算
        deliver_date = calc_date + datetime.timedelta(days= int(leading_time))
        str_deliver_date = datetime.datetime.strftime(deliver_date, "%Y%m%d")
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

        # 销售日
        sale_date = calc_date + datetime.timedelta(days=leading_time_new)
        str_sale_date = datetime.datetime.strftime(sale_date, "%Y%m%d")
        final_date = str_sale_date

        sale_date_sale = self.countDateSale(x,str_sale_date) 
        fc_list = json.loads(json_fc_list[str_sale_date]) if str_sale_date in json_fc_list else {"forecast_qty":0, "new_std":0,"divides":"N","claim_loss_ratio":0.0}

        im_log = {}
        im_log["divides"] = fc_list["divides"]
        im_log["expiration_date"] = expiration_date
        material_status = 1
        status, err_log = self.fixData(x)
        im_log["claim_ratio"] = claim_ratio
        x["material_status"] = material_status
        im_data["material_status"] = material_status
        im_data["route_categories"] = x["route_categories"]

        if status == 1:
            im_log["param_std"] = 0
            im_log["final_date"] = final_date
            im_log["safe_day"] = 0
            im_log["leading_time"] = leading_time
            im_log["target_inventory"] = 0
            im_log["target_inventory_stock_day"] = 0
            im_log["fc_list"] = json_fc_list
            im_log["dish_status"] = x["dish_status"]
            im_log["status"] = 1
            im_log["next_order_date"] = x["next_order_date"]
            im_log["order_forbid_date_list"] = order_forbid_date_list
            im_log["sale_date_sale"] = sale_date_sale
            im_log["real_out"] = real_out
            im_log["trend_rate"] = trend_rate
            im_data["tgt_inv"] = im_log
            im_data["is_work_time"] = 1 if work_time>0 else 0
            im_data["real_inventory"] = x["real_inventory"]
            im_data["receive"] = x["receive"]
            im_data["str_deliver_date"] = str_deliver_date
            x["calc_log"] = json.dumps(im_data)
            err_data["tgt_inv"] = err_log
            x["err_log"] = json.dumps(err_data)
            return x[["calc_log", "err_log"]]

        if str_calc_date in order_forbid_date_list:
            im_log["is_not_order_day"] = True
            im_log["param_std"] = 0
            im_log["final_date"] = final_date
            im_log["safe_day"] = 0
            im_log["leading_time"] = leading_time
            im_log["target_inventory"] = 0
            im_log["target_inventory_stock_day"] = 0
            im_log["fc_list"] = json_fc_list
            im_log["dish_status"] = x["dish_status"]
            im_log["status"] = 2
            im_log["next_order_date"] = x["next_order_date"]
            im_log["order_forbid_date_list"] = order_forbid_date_list
            im_log["sale_date_sale"] = sale_date_sale
            im_log["real_out"] = real_out
            im_log["trend_rate"] = trend_rate
            im_data["tgt_inv"] = im_log
            im_data["is_work_time"] = 1 if work_time>0 else 0
            im_data["real_inventory"] = x["real_inventory"]
            im_data["receive"] = x["receive"]
            im_data["str_deliver_date"] = str_deliver_date
            x["calc_log"] = json.dumps(im_data)
            x["status"] = 0
            return x[["calc_log", "err_log"]]
        
        #默认1.5天的安全库存
        target_inventory = sale_date_sale * 2.5
        #判断不可开货日
        #看下一个订货日是不是不可开货，如果是，不可开货的安全天数至少是2天,然后往后找连续的不可开货天数
        str_next_calc_date = datetime.datetime.strftime(sale_date - datetime.timedelta(days=leading_time_new - 1), "%Y%m%d")
        recent_order_forbid_date_cnt = int(x['day_diff'])
        #recent_order_forbid_date_cnt = 2 if str_next_calc_date in order_forbid_date_list else 1
        #if recent_order_forbid_date_cnt == 2:
        #    for i in range(2, 21):
        #        tmp_biz_date = sale_date + datetime.timedelta(days=i)
        #        tmp_calc_date = tmp_biz_date - datetime.timedelta(days=leading_time_new)
        #        str_tmp_calc_date = datetime.datetime.strftime(tmp_calc_date, "%Y%m%d")
        #        if str_tmp_calc_date in order_forbid_date_list:
        #            recent_order_forbid_date_cnt += 1
        #        else:
        #            break
        # 计算不可开货天数目标库存
        for i in range(1, recent_order_forbid_date_cnt) :
            tmp_biz_date = sale_date + datetime.timedelta(days=i)
            str_tmp_biz_date = datetime.datetime.strftime(tmp_biz_date, "%Y%m%d")
            tmp_biz_date_sale = self.countDateSale(x,str_tmp_biz_date)
            if i < recent_order_forbid_date_cnt and recent_order_forbid_date_cnt > 1:
                target_inventory += tmp_biz_date_sale 
                
        im_log["is_short_sku"] = True
        im_log["param_std"] = 0
        im_log["final_date"] = final_date
        im_log["safe_day"] = 0
        im_log["leading_time"] = leading_time
        im_log["target_inventory"] = target_inventory
        im_log["target_inventory_stock_day"] = 0
        im_log["safe_rate"] = 0
        im_log["fc_list"] = json_fc_list
        im_log["dish_status"] = x["dish_status"]
        im_log["status"] = 0
        im_log["next_order_date"] = x["next_order_date"]
        im_log["recent_order_forbid_date_cnt"] = recent_order_forbid_date_cnt
        im_log["order_forbid_date_list"] = order_forbid_date_list
        im_log["sale_date_sale"] = sale_date_sale
        im_log["real_out"] = real_out
        im_log["trend_rate"] = trend_rate
        im_data["tgt_inv"] = im_log
        im_data["is_work_time"] = 1 if work_time>0 else 0
        im_data["real_inventory"] = x["real_inventory"]
        im_data["receive"] = x["receive"]
        im_data["str_deliver_date"] = str_deliver_date
        x["calc_log"] = json.dumps(im_data)
        x["status"] = 0
        return x[["calc_log", "err_log"]]

if __name__ == '__main__':
    import pandas as pd

    df = pd.read_csv("data/target_input_data.txt")
    ds = "20230728"
    # df["calc_log"] = "{}"
    # df["err_log"] = "{}"
    model = strategyTargetInventoryWine(ds)
    model.calc(df)
    model = strategyTargetInventoryFrozen(ds)
    model.calc(df)
    model = strategyTargetInventoryIkms(ds)
    model.calc(df)
    model = strategyTargetInventoryPrimers(ds)
    model.calc(df)
    model = strategyTargetInventoryNormal(ds)
    model.calc(df)
