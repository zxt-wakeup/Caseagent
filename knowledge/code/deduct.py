#!/usr/bin/env python
# coding: utf-8

 

import json,math
from strategyBase import strategyBase
import json, datetime, numpy as np

class strategyDeduct(strategyBase):
    def __init__(self,ds):
        super(strategyDeduct,self).__init__(ds)
    def run(self,x):
        im_data = json.loads(x["calc_log"])
        err_data = json.loads(x["err_log"])
        target_inventory = im_data["tgt_inv"]["target_inventory"]
        beginning_inventory = im_data["fc_inv"]["beginning_inventory"]
        
        err_log = {}
        im_log = {}

        im_log["deduct"] = 0
        im_log["status"] = 1
        im_log["target_inventory"] = target_inventory
        im_log["beginning_inventory"] = beginning_inventory
        im_data["deduct"] = im_log
        
        err_log["status"] = 1
        err_data["deduct"] = err_log

        x["calc_log"] = json.dumps(im_data)
        x["err_log"] = json.dumps(err_data)
        return x[["calc_log","err_log"]]
        print("strategyReduce")
    def fixData(self,x):
        pass 

# 水位线订货法
class strategyDeductInvLevel(strategyBase):
    def __init__(self, ds):
        super(strategyDeductInvLevel, self).__init__(ds)
        self.ds = ds

    def fixData(self, x):
        im_data = json.loads(x["calc_log"])
        beginning_inventory = im_data["fc_inv"]["beginning_inventory"]
        beginning_status = im_data["fc_inv"]["status"]
        err_log = {}
        if beginning_status == 1:
            err_log["status"] = 1
            err_log["target_inventory"] = beginning_inventory
            status = 1
        else:
            status = 0
        return status, err_log

    def dymaic_calc_levels(self, x):
        # 水位线：high_sale*2+max30 上取整
        # 开货数：high_sale 转开货规格
        max_qty = float(x['max_qty']) # 30天最大销量
        avg_hight_dailysales = float(x['avg_hight_dailysales']) # 7日高销
        unit_name = x["material_base_unit_name"]
        unit_code = x["material_base_unit_code"]
        order_num_unit = x["order_num_unit"] #推荐开货单位
        order_num_unit_code = x["order_num_unit_code"] #推荐开货单位
        data_bom = json.loads(x["bom"])
        unit_denominator = float(data_bom[order_num_unit_code]["unit_denominator"]) if order_num_unit_code in data_bom else 1.0
        unit_molecule = float(data_bom[order_num_unit_code]["unit_molecule"]) if order_num_unit_code in data_bom else 1.0
        
        date_type_list = json.loads(x['date_type_list'])
        logistic = json.loads(x['logistic'])
        leading_time = logistic['leading_time']
        data_spec = json.loads(x["spec"])
        if len(x["spec"]) > 2 :
            for order_spec in data_spec["spec"]:
                new_business_type = order_spec["new_business_type"]
        else :
            new_business_type = ''
        sale_date = self.calDeltaDate(self.ds, leading_time + 1)
        sale_date_sign = True if sale_date in date_type_list and (
                    date_type_list[sale_date][1:-1].split(',')[1] == '1' or date_type_list[sale_date][1:-1].split(',')[
                0] == '1') else False

 
        if sale_date_sign == True:
            rate = x['_high_peakordercoefficient']
        else:
            rate = x['_low_peakordercoefficient']

        if x["inventory_level"] in ('FZScountlevel','ZScountlevel') :
            new_inventory_level = math.ceil(float(rate) * avg_hight_dailysales + max_qty)
            new_order_num = math.ceil(avg_hight_dailysales * unit_denominator / unit_molecule)
            x['order_num'] = new_order_num
            x['order_num_unit'] = order_num_unit
            x['order_num_unit_code'] = order_num_unit_code
            x['inventory_level'] = new_inventory_level
            x['inventory_level_unit'] = unit_name
            x['inventory_level_unit_code'] = unit_code

        return rate


    def run(self, x):
        status, err_log = self.fixData(x)
        im_data = json.loads(x["calc_log"])
        err_data = json.loads(x["err_log"])
        data_order_freq = json.loads(x["order_freq"])
        order_forbid_date_list = data_order_freq["no_order_date"]
        data_bom = json.loads(x["bom"])
        str_calc_date = self.calc_date

        im_log = {}

        beginning_inventory = im_data["fc_inv"]["beginning_inventory"]
        target_inventory = im_data["tgt_inv"]["target_inventory"]
        if status == 1:
            im_log["deduct"] = 0
            im_log["status"] = 1
            im_log["beginning_inventory"] = beginning_inventory
            im_log["target_inventory"] = target_inventory
            im_data["deduct"] = im_log

            x["calc_log"] = json.dumps(im_data)
            err_data["deduct"] = err_log
            x["err_log"] = json.dumps(err_data)
            return x[["calc_log", "err_log"]]

        # 判断水位线是否需要校正
        rate = self.dymaic_calc_levels(x)
        
        deduct = 0
        order_num_unit = x['order_num_unit']
        order_num_unit_code = x['order_num_unit_code']
        order_num = float(x['order_num'])
        inventory_level = float(x['inventory_level'])
        inventory_level_unit = x['inventory_level_unit']
        inventory_level_unit_code = x['inventory_level_unit_code']
        order_num_base = 0
        #单位处理，水位线单位和补货单位都转为基本单位
        if order_num_unit_code in data_bom:
            unit_denominator = float(data_bom[order_num_unit_code]["unit_denominator"])
            unit_molecule = float(data_bom[order_num_unit_code]["unit_molecule"])
            order_num_base = (order_num * unit_molecule) / unit_denominator

        if inventory_level_unit_code in data_bom:
            unit_denominator = float(data_bom[inventory_level_unit_code]["unit_denominator"])
            unit_molecule = float(data_bom[inventory_level_unit_code]["unit_molecule"])
            inventory_level_base = (inventory_level * unit_molecule) / unit_denominator 

        #判断明天是否可开货，如果不可开货，把仓补满
        calc_date = datetime.datetime.strptime(str_calc_date, "%Y%m%d")
        biz_date = calc_date + datetime.timedelta(days=1)
        str_biz_date = datetime.datetime.strftime(biz_date, "%Y%m%d")

        #结合不可开货日判断是否到水位线
        # if str_biz_date in order_forbid_date_list:
        #     deduct = (inventory_level_base + order_num_base) - beginning_inventory if beginning_inventory > inventory_level_base else order_num_base
        # else:
        #     deduct = order_num_base if beginning_inventory <= inventory_level else 0

        deduct = order_num_base if beginning_inventory <= inventory_level else 0
        deduct = max(deduct,0)
        
        if str_calc_date in order_forbid_date_list:
            im_log["is_not_order_day"] = True
            im_log["deduct"] = 0
            im_log["status"] = 2
            im_log["order_num"] = order_num
            im_log["order_num_unit"] = order_num_unit
            im_log["order_num_unit_code"] = order_num_unit_code
            im_log["inventory_level"] = inventory_level
            im_log["inventory_level_unit"] = inventory_level_unit
            im_log["inventory_level_unit_code"] = inventory_level_unit_code
            im_log["rule_inventory_level_sign"] = x["inventory_level"]
            im_log["beginning_inventory"] = beginning_inventory
            im_log["target_inventory"] = target_inventory
            im_log["order_type"] = x['order_type']
            im_data["deduct"] = im_log
            im_data["category_name"] = x["category_name"]
            im_data["parent_category_name"] = x["parent_category_name"]


            x["calc_log"] = json.dumps(im_data)
            err_data["deduct"] = err_log
            x["err_log"] = json.dumps(err_data)
            return x[["calc_log", "err_log"]]

        im_log["deduct"] = deduct
        im_log["order_num"] = order_num
        im_log["order_num_unit"] = order_num_unit
        im_log["order_num_unit_code"] = order_num_unit_code
        im_log["inventory_level"] = inventory_level
        im_log["inventory_level_unit"] = inventory_level_unit
        im_log["inventory_level_unit_code"] = inventory_level_unit_code
        im_log["rule_inventory_level_sign"] = x["inventory_level"]
        im_log["status"] = 0
        im_log["target_inventory"] = target_inventory
        im_log["order_type"] = x['order_type']
        im_log["beginning_inventory"] = beginning_inventory
        im_log["rate"] = rate
        im_data["deduct"] = im_log
        im_data["category_name"] = x["category_name"]
        im_data["parent_category_name"] = x["parent_category_name"]

        x["calc_log"] = json.dumps(im_data)
        x["err_log"] = json.dumps(err_data)
        return x[["calc_log", "err_log"]]



#酒水订货策略
class strategyDeductWine(strategyBase):
    def __init__(self,ds):
        super(strategyDeductWine,self).__init__(ds)
    def fixData(self,x):
        im_data = json.loads(x["calc_log"])
        target_inventory = im_data["tgt_inv"]["target_inventory"]
        beginning_inventory = im_data["fc_inv"]["beginning_inventory"]
        target_status = im_data["tgt_inv"]["status"]
        beginning_status = im_data["fc_inv"]["status"]
        err_log = {}
        rount_categories = x["route_categories"]
        if (target_status  == 1 or target_status  == 2 or beginning_status == 1 or target_inventory == 0) and float(x["if_clutter"]) != 1: 
            err_log["status"] = 1
            err_log["target_inventory"] = target_inventory
            status = 1
        elif rount_categories == 'default':
            status = 1
        else:
            status = 0
        return status,err_log
    def run(self,x):
        status,err_log = self.fixData(x)
        im_data = json.loads(x["calc_log"])
        err_data = json.loads(x["err_log"])
        im_log = {}
        rount_categories = x["route_categories"]

        target_inventory = im_data["tgt_inv"]["target_inventory"]
        target_inventory_stock_day = im_data["tgt_inv"]["target_inventory_stock_day"]
        beginning_inventory = im_data["fc_inv"]["beginning_inventory"]
        if status == 1 and rount_categories != 'default':
            im_log["deduct"] = 0
            im_log["status"] = 1
            im_log["target_inventory"] = target_inventory
            im_log["beginning_inventory"] = beginning_inventory
            im_data["deduct"] = im_log
            
            x["calc_log"] = json.dumps(im_data)
            err_data["deduct"] = err_log
            x["err_log"] = json.dumps(err_data)
            return x[["calc_log","err_log"]]

        #目标库存和期初比较时，不考虑备货天数的目标库存，如果需要订货时，取两个目标库存的max
        if target_inventory > beginning_inventory:
            target_inventory = max(target_inventory,target_inventory_stock_day)

        deduct = max(target_inventory - beginning_inventory,0)

        im_log["deduct"] = deduct
        im_log["status"] = 0 if rount_categories != 'default' else 1
        im_log["target_inventory"] = target_inventory
        im_log["beginning_inventory"] = beginning_inventory
        im_data["deduct"] = im_log
        im_data["category_name"] = x["category_name"]
        im_data["parent_category_name"] = x["parent_category_name"]

        x["calc_log"] = json.dumps(im_data)
        x["err_log"] = json.dumps(err_data)
        return x[["calc_log","err_log"]]


#冻品订货策略
class strategyDeductFrozen(strategyBase):
    def __init__(self,ds):
        super(strategyDeductFrozen,self).__init__(ds)
    def fixData(self,x):
        im_data = json.loads(x["calc_log"])
        target_inventory = im_data["tgt_inv"]["target_inventory"]
        beginning_inventory = im_data["fc_inv"]["beginning_inventory"]
        target_status = im_data["tgt_inv"]["status"]
        beginning_status = im_data["fc_inv"]["status"]
        err_log = {}
        if (target_status  == 1 or target_status  == 2 or beginning_status == 1 or target_inventory == 0) and float(x["if_clutter"]) != 1: 
            err_log["status"] = 1
            err_log["target_inventory"] = target_inventory
            status = 1
        else:
            status = 0
        return status,err_log
    def run(self,x):
        status,err_log = self.fixData(x)
        im_data = json.loads(x["calc_log"])
        err_data = json.loads(x["err_log"])
        im_log = {}

        target_inventory = im_data["tgt_inv"]["target_inventory"]
        target_inventory_stock_day = im_data["tgt_inv"]["target_inventory_stock_day"]
        beginning_inventory = im_data["fc_inv"]["beginning_inventory"]
        if status == 1:
            im_log["deduct"] = 0
            im_log["status"] = 1
            im_log["target_inventory"] = target_inventory
            im_log["beginning_inventory"] = beginning_inventory
            im_data["deduct"] = im_log
            im_data["category_name"] = x["category_name"]
            im_data["parent_category_name"] = x["parent_category_name"]

            x["calc_log"] = json.dumps(im_data)
            err_data["deduct"] = err_log
            x["err_log"] = json.dumps(err_data)
            return x[["calc_log","err_log"]]

        #目标库存和期初比较时，不考虑备货天数的目标库存，如果需要订货时，取两个目标库存的max
        if target_inventory > beginning_inventory:
            target_inventory = max(target_inventory,target_inventory_stock_day)

        deduct = max(target_inventory - beginning_inventory,0)

        im_log["deduct"] = deduct
        im_log["status"] = 0
        im_log["target_inventory"] = target_inventory
        im_log["beginning_inventory"] = beginning_inventory
        im_data["deduct"] = im_log
        im_data["category_name"] = x["category_name"]
        im_data["parent_category_name"] = x["parent_category_name"]
        x["calc_log"] = json.dumps(im_data)
        x["err_log"] = json.dumps(err_data)
        return x[["calc_log","err_log"]]
        
#底料订货策略
class strategyDeductPrimers(strategyBase):
    def __init__(self,ds):
        super(strategyDeductPrimers,self).__init__(ds)
    def fixData(self,x):
        im_data = json.loads(x["calc_log"])
        target_inventory = im_data["tgt_inv"]["target_inventory"]
        beginning_inventory = im_data["fc_inv"]["beginning_inventory"]
        target_status = im_data["tgt_inv"]["status"]
        beginning_status = im_data["fc_inv"]["status"]
        err_log = {}
        if (target_status  == 1 or target_status  == 2 or beginning_status == 1 or target_inventory == 0)  and float(x["if_clutter"]) != 1: 
            err_log["status"] = 1
            err_log["target_inventory"] = target_inventory
            status = 1
        else:
            status = 0
        return status,err_log
    def run(self,x):
        status,err_log = self.fixData(x)
        im_data = json.loads(x["calc_log"])
        err_data = json.loads(x["err_log"])
        im_log = {}

        target_inventory = im_data["tgt_inv"]["target_inventory"]
        target_inventory_stock_day = im_data["tgt_inv"]["target_inventory_stock_day"]
        beginning_inventory = im_data["fc_inv"]["beginning_inventory"]
        if status == 1:
            im_log["deduct"] = 0
            im_log["status"] = 1
            im_log["target_inventory"] = target_inventory
            im_log["beginning_inventory"] = beginning_inventory
            im_data["deduct"] = im_log
            
            x["calc_log"] = json.dumps(im_data)
            err_data["deduct"] = err_log
            x["err_log"] = json.dumps(err_data)
            return x[["calc_log","err_log"]]

        #目标库存和期初比较时，不考虑备货天数的目标库存，如果需要订货时，取两个目标库存的max
        if target_inventory > beginning_inventory:
            target_inventory = max(target_inventory,target_inventory_stock_day)
            
        deduct = max(target_inventory - beginning_inventory,0)

        im_log["deduct"] = deduct
        im_log["status"] = 0
        im_log["target_inventory"] = target_inventory
        im_log["beginning_inventory"] = beginning_inventory
        im_data["deduct"] = im_log
        im_data["category_name"] = x["category_name"]
        im_data["parent_category_name"] = x["parent_category_name"]
        
        x["calc_log"] = json.dumps(im_data)
        x["err_log"] = json.dumps(err_data)
        return x[["calc_log","err_log"]]

#出库法订货策略
class strategyDeductOut(strategyBase):
    def __init__(self,ds):
        super(strategyDeductOut,self).__init__(ds)

    def run(self,x):
        im_data = json.loads(x["calc_log"])
        err_data = json.loads(x["err_log"])
        im_log = {}

        target_inventory = im_data["tgt_inv"]["target_inventory"]
        beginning_inventory = im_data["fc_inv"]["beginning_inventory"]
            
        deduct = max(target_inventory,0) if beginning_inventory < 2.5 * target_inventory else 0

        im_log["deduct"] = deduct
        im_log["status"] = 0
        im_log["target_inventory"] = target_inventory
        im_log["beginning_inventory"] = beginning_inventory
        im_data["deduct"] = im_log
        im_data["category_name"] = x["category_name"]
        im_data["parent_category_name"] = x["parent_category_name"]
        
        x["calc_log"] = json.dumps(im_data)
        x["err_log"] = json.dumps(err_data)
        return x[["calc_log","err_log"]]

#成品菜订货策略
class strategyDeductIkms(strategyBase):
    def __init__(self,ds):
        super(strategyDeductIkms,self).__init__(ds)
    def fixData(self,x):
        im_data = json.loads(x["calc_log"])
        target_inventory = im_data["tgt_inv"]["target_inventory"]
        beginning_inventory = im_data["fc_inv"]["beginning_inventory"]
        target_status = im_data["tgt_inv"]["status"]
        beginning_status = im_data["fc_inv"]["status"]
        err_log = {}
        if (target_status  == 1 or target_status  == 2 or beginning_status == 1 or target_inventory == 0)  and float(x["if_clutter"]) != 1: 
            err_log["status"] = 1
            err_log["target_inventory"] = target_inventory
            status = 1
        else:
            status = 0
        return status,err_log
    def run(self,x):
        status,err_log = self.fixData(x)
        im_data = json.loads(x["calc_log"])
        err_data = json.loads(x["err_log"])
        im_log = {}

        target_inventory = im_data["tgt_inv"]["target_inventory"]
        beginning_inventory = im_data["fc_inv"]["beginning_inventory"]
        if status == 1:
            im_log["deduct"] = 0
            im_log["status"] = 1
            im_log["target_inventory"] = target_inventory
            im_log["beginning_inventory"] = beginning_inventory
            im_data["deduct"] = im_log
            
            x["calc_log"] = json.dumps(im_data)
            err_data["deduct"] = err_log
            x["err_log"] = json.dumps(err_data)
            return x[["calc_log","err_log"]]

        #如果期初值大于0.5倍的目标库存，订货量减掉大于的部分，防止多天预测高估多定的情况
        exist_inventory = max(beginning_inventory - (target_inventory * 0.5),0)

        deduct = max(target_inventory - exist_inventory,0)

        im_log["deduct"] = deduct
        im_log["status"] = 0
        im_log["target_inventory"] = target_inventory
        im_log["beginning_inventory"] = beginning_inventory
        im_data["deduct"] = im_log
        im_data["category_name"] = x["category_name"]
        im_data["parent_category_name"] = x["parent_category_name"]

        x["calc_log"] = json.dumps(im_data)
        x["err_log"] = json.dumps(err_data)
        return x[["calc_log","err_log"]]