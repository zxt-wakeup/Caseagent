#!/usr/bin/env python
# coding: utf-8
import json,datetime,math
from strategyBase import strategyBase
import pandas as pd
class strategySpec(strategyBase):
    def __init__(self,ds):
        super(strategySpec,self).__init__(ds)
    def run(self,x):
        data_bom = json.loads(x["bom"]) 
        try:
            transfer_dic = data_bom[x["material_base_unit_code"]]
            im_data = json.loads(x["calc_log"])
            err_data = json.loads(x["err_log"])

            err_log = {}
            im_log = {}

            im_log["status"] = 1
            im_log["deduct"] = 0
            im_log["order_result_with_spec"] = 0
            im_log["order_unit_code"] = ''
            im_log["order_unit_name"] = ''
            im_log["transfer_dic"] = transfer_dic
            im_log["source_code"] = ''
            im_log["business_type"] = ''
            im_data["rslt_spec"] = im_log

            err_log["status"] = 1
            err_data["rslt_spec"] = err_log

            x["calc_log"] = json.dumps(im_data)
            x["err_log"] = json.dumps(err_data)
            return x[["calc_log","err_log"]]
        except Exception:
            transfer_dic = ''
            im_data = json.loads(x["calc_log"])
            err_data = json.loads(x["err_log"])
            err_log = {}
            im_log = {}

            im_log["status"] = 1
            im_log["deduct"] = 0
            im_log["order_result_with_spec"] = 0
            im_log["order_unit_code"] = ''
            im_log["order_unit_name"] = ''
            im_log["transfer_dic"] = {"material_base_unit_code": "", "unit_name": "", "unit_denominator": "1",
                                      "unit_molecule": "1"}
            im_log["source_code"] = ''
            im_log["business_type"] = ''
            im_log["min_quantity"] = 0
            im_log["fix_spec"] = x["spec"]
            im_data["rslt_spec"] = im_log
            x["calc_log"] = json.dumps(im_data)
            err_log["status"] = 1
            err_data["rslt_spec"] = err_log
            x["err_log"] = json.dumps(err_data)
            return x[["calc_log", "err_log"]]

    def fixData(self,x):
        pass

class strategySpecWineNew(strategyBase):
    def __init__(self, ds):
        super(strategySpecWineNew, self).__init__(ds)

    def fixData(self, x):
        err_log = {}
        im_data = json.loads(x["calc_log"])
        deduct = im_data["deduct"]["deduct"]
        deduct_status = im_data["deduct"]["status"]
        rount_categories = x["route_categories"]
        if len(x["spec"]) == 2 or len(x["bom"]) == 2 or deduct_status == 1:
            err_log["status"] = 1
            err_log["deduct"] = deduct
            err_log["spec"] = x["spec"]
            err_log["bom"] = x["bom"]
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
        data_spec = json.loads(x["spec"])
        min_quantity = 0
        data_bom = json.loads(x["bom"])
        round_unit_code = x['round_unit_code']
        round_safe = float(x['round_safe'])
        round_threshold = float(x['round_threshold'])
        business_type = ''
        im_log = {}
        rount_categories = x["route_categories"]
        if_clutter = x["if_clutter"]
        try:
            if len(x["spec"]) == 2 or len(x["bom"]) == 2: 
                transfer_dic = data_bom[x["material_base_unit_code"]]
                im_log["status"] = 1
                im_log["deduct"] = 0
                im_log["order_result_with_spec"] = 0
                im_log["order_unit_code"] = ''
                im_log["order_unit_name"] = ''
                im_log["transfer_dic"] = transfer_dic
                im_log["source_code"] = ''
                im_log["business_type"] = ''
                im_log["min_quantity"] = min_quantity
                im_log["fix_spec"] = x["spec"]
                im_data["rslt_spec"] = im_log
                x["calc_log"] = json.dumps(im_data)
                err_data["rslt_spec"] = err_log
                x["err_log"] = json.dumps(err_data)
                return x[["calc_log", "err_log"]]
        except Exception:
            #print('抛出异常')
            #print(1)
            #print(err_data)
            #print(2)
            #print(data_spec)
            #print(3)
            #print(data_bom)
            #print(4)
            transfer_dic = ''
            im_log["status"] = 1
            im_log["deduct"] = 0
            im_log["order_result_with_spec"] = 0
            im_log["order_unit_code"] = ''
            im_log["order_unit_name"] = ''
            im_log["transfer_dic"] = {"material_base_unit_code": "", "unit_name": "", "unit_denominator": "1",
                                      "unit_molecule": "1"}
            im_log["source_code"] = ''
            im_log["business_type"] = ''
            im_log["min_quantity"] = 0
            im_log["fix_spec"] = x["spec"]
            im_data["rslt_spec"] = im_log
            x["calc_log"] = json.dumps(im_data)
            err_data["rslt_spec"] = err_log
            x["err_log"] = json.dumps(err_data)
            return x[["calc_log", "err_log"]]

        order_result = im_data["deduct"]["deduct"]
        order_result_with_begin = im_data["fc_inv"]["beginning_inventory"]
        order_result_with_begin_after = im_data["fc_inv"]["beginning_inventory"]
        # order_result_with_spec = math.ceil(order_result)
        order_result_with_spec = order_result
        spec_order_unit = x['spec_order_unit']
        unit_name = x["material_base_unit_name"]
        unit_code = x["material_base_unit_code"]
        unit_denominator = 1
        unit_molecule = 1
        max_ratio = 1.0
        redundant = 100000
        source_code = ''
        transfer_dic = {"unit_denominator": 1, "unit_molecule": 1, }
        sku_type = -10000
        business_type_sign = False
        min_ratio = 100000
        # 限制为门店曾经使用过的单位
        his_unit = x['unit_no']
        end_l = []
        if his_unit is None or pd.isna(his_unit):
            #print('不存在历史开货单位')
            pass
        else:
            #print('存在历史开货单位')
            his_unit = eval(his_unit)
            for order_spec in data_spec["spec"]:
                if order_spec['material_unit_code'] == his_unit['1']:
                    end_l = [order_spec]
                    break
            if end_l == [] and len(his_unit.keys()) > 1:
                #print('最近可开的 现在不可开 ，找下个')
                for order_spec in data_spec["spec"]:
                    if order_spec['material_unit_code'] == his_unit['2']:
                        end_l = [order_spec]
        if end_l == []:
            #print('开货单位按照原来情况')
            try:
                end_l = data_spec["spec"]
            except Exception:
                print('抛出异常')
        # for order_spec in data_spec["spec"]:
        for order_spec in end_l:
            order_spec_code = order_spec["material_unit_code"]
            new_business_type = order_spec["new_business_type"]
            if new_business_type != "None":
                business_type_sign = True
                # print("门店{}，物料{}，按照指定开货方式：{}开货,order_spec{}".format(x['store_code'],x['material_code'],new_business_type, order_spec))
            if order_spec_code in data_bom:
                unit_denominator = data_bom[order_spec_code]["unit_denominator"]
                unit_molecule = data_bom[order_spec_code]["unit_molecule"]
                unit_denominator = float(unit_denominator)
                unit_molecule = float(unit_molecule)
                sku_type_tmp = order_spec["sku_type"]
                if (order_result * unit_denominator) % unit_molecule == 0:
                    redundant_tmp = 0
                else:
                    redundant_tmp = (unit_molecule / unit_denominator) - (
                            (order_result * unit_denominator) % unit_molecule)
                # 规格一样时优先取海雁 sku_type = 2
                if order_result == 0 and (min_ratio > (unit_molecule / unit_denominator)):
                    min_ratio = unit_molecule / unit_denominator
                    unit_name = order_spec["material_unit_name"]
                    unit_code = order_spec_code
                    transfer_dic = data_bom[order_spec_code]
                    source_code = order_spec["source_code"]
                    business_type = order_spec["business_type"]
                    if order_spec["new_min_quantity"] == "None":
                        min_quantity = 0
                    else:
                        min_quantity = float(order_spec["new_min_quantity"])
                elif order_result > 0 and ((redundant_tmp < redundant) or (
                        redundant_tmp == redundant and unit_molecule > max_ratio * unit_denominator) or (
                                                   redundant_tmp == redundant and unit_molecule == max_ratio * unit_denominator and sku_type_tmp > sku_type)):
                    redundant = redundant_tmp
                    sku_type = sku_type_tmp
                    max_ratio = unit_molecule / unit_denominator
                    # order_result_with_spec = math.ceil((order_result * unit_denominator) / unit_molecule)
                    order_result_with_spec = (order_result * unit_denominator) / unit_molecule
                    unit_name = order_spec["material_unit_name"]
                    unit_code = order_spec_code
                    transfer_dic = data_bom[order_spec_code]
                    source_code = order_spec["source_code"]
                    business_type = order_spec["business_type"]
                    if order_spec["new_min_quantity"] == "None":
                        min_quantity = 0
                    else:
                        min_quantity = float(order_spec["new_min_quantity"])
                else:
                    pass
                if business_type_sign == True:
                    if new_business_type == "直送":
                        business_type = 'ZS'
                    elif new_business_type == "物流":
                        business_type = 'FZS'
                    break

                    #### 空值处理
        #### 增加逻辑 二舍三入
        try:
            order_result_with_spec_floor = math.floor(order_result_with_spec)
        except Exception:
            order_result_with_spec_floor = 0
            #print(x)

        order_result_with_spec_dec = round(order_result_with_spec - order_result_with_spec_floor, 2)

        if (order_result_with_spec_dec < 0.3 and business_type == 'ZS') or (
                x['parent_category_name'] in ("常温","粮油干货") and order_result_with_spec_dec < 0.3):
            order_result_with_spec = order_result_with_spec_floor
        else:
            try:
                order_result_with_spec = math.ceil(order_result_with_spec)
            except Exception:
                order_result_with_spec = 0
                #print(x)

        #### 增加最小起订量逻辑
        if order_result_with_spec > 0 and business_type == 'ZS' and order_result_with_spec < min_quantity:
            order_result_with_spec = min_quantity
        else:
            pass

        # 处理订货数按门店期望适配更高规格标准，10包=1件，当订货数达到阈值，定10包
        order_round = order_result_with_spec / round_safe
        order_round_floor = math.floor(order_round)
        order_round_dec = round(order_round - order_round_floor, 2)
        old_order_result_with_spec = 0
        if (spec_order_unit != '小单位订货' or if_clutter == '1') and round_unit_code == unit_code and order_round_dec > round_threshold:
            old_order_result_with_spec = order_result_with_spec
            order_result_with_spec = math.ceil(order_round) * round_safe
        else:
            pass
        # 确保校验不通过数据不会出推荐数，往下算的原因是要拿到蜀海开货信息，运营可以核查改数
        if status == 1 and rount_categories != 'default':
            order_result_with_spec == 0

        im_log["order_result_with_spec"] = order_result_with_spec  # 最终推荐量
        im_log["order_result_with_begin_after"] = order_result_with_begin_after  # 无用，
        im_log["old_order_result_with_spec"] = old_order_result_with_spec  # 无用
        im_log["round_safe"] = round_safe  # 不知道是啥
        im_log["round_threshold"] = round_threshold
        im_log["round_unit_code"] = round_unit_code
        im_log["order_unit_code"] = unit_code
        im_log["order_unit_name"] = unit_name
        im_log["transfer_dic"] = transfer_dic
        im_log["source_code"] = source_code
        im_log["deduct"] = order_result  # 订货数 是一个基本单位
        im_log["status"] = status
        im_log["fix_spec"] = "Y"
        im_log["business_type"] = business_type
        im_log["min_quantity"] = min_quantity
        im_data["rslt_spec"] = im_log
        im_data["spec"] = data_spec
        im_data["bom"] = data_bom

        x["calc_log"] = json.dumps(im_data)
        x["err_log"] = json.dumps(err_data)
        return x[["calc_log", "err_log"]]


#酒水订货策略   
class strategySpecWine(strategyBase):
    def __init__(self,ds):
        super(strategySpecWine,self).__init__(ds)

    def fixData(self,x):
        err_log = {}
        im_data = json.loads(x["calc_log"])
        deduct = im_data["deduct"]["deduct"]
        deduct_status = im_data["deduct"]["status"]
        
        if len(x["spec"])  == 2 or len(x["bom"])  == 2 or deduct_status == 1:
            err_log["status"] = 1
            err_log["deduct"] = deduct
            err_log["spec"] = x["spec"]
            err_log["bom"] = x["bom"]
            status = 1
        else:
            status = 0
        return status,err_log
    
    def run(self,x):
        status,err_log = self.fixData(x)
        im_data = json.loads(x["calc_log"])
        err_data = json.loads(x["err_log"])
        data_spec = json.loads(x["spec"])
        min_quantity = 0
        data_bom = json.loads(x["bom"])
        round_unit_code = x['round_unit_code']
        round_safe = float(x['round_safe'])
        round_threshold = float(x['round_threshold'])
        business_type = ''
        im_log = {}
        try:
            if len(x["spec"])  == 2 or len(x["bom"])  == 2:
                transfer_dic = data_bom[x["material_base_unit_code"]]
                im_log["status"] = 1
                im_log["deduct"] = 0
                im_log["order_result_with_spec"] = 0
                im_log["order_unit_code"] = ''
                im_log["order_unit_name"] = ''
                im_log["transfer_dic"] = transfer_dic
                im_log["source_code"] = ''
                im_log["business_type"] = ''
                im_log["min_quantity"] = min_quantity
                im_log["fix_spec"] = x["spec"]
                im_data["rslt_spec"] = im_log
                x["calc_log"] = json.dumps(im_data)
                err_data["rslt_spec"] = err_log
                x["err_log"] = json.dumps(err_data)
                return x[["calc_log","err_log"]]
        except Exception:
            #print('抛出异常')
            #print(1)
            #print(err_data)
            #print(2)
            #print(data_spec)
            #print(3)
            #print(data_bom)
            #print(4)
            transfer_dic = ''
            im_log["status"] = 1
            im_log["deduct"] = 0
            im_log["order_result_with_spec"] = 0
            im_log["order_unit_code"] = ''
            im_log["order_unit_name"] = ''
            im_log["transfer_dic"] = {"material_base_unit_code": "","unit_name": "","unit_denominator": "1","unit_molecule": "1"}
            im_log["source_code"] = ''
            im_log["business_type"] = ''
            im_log["min_quantity"] = 0
            im_log["fix_spec"] = x["spec"]
            im_data["rslt_spec"] = im_log
            x["calc_log"] = json.dumps(im_data)
            err_data["rslt_spec"] = err_log
            x["err_log"] = json.dumps(err_data)
            return x[["calc_log","err_log"]]

        order_result = im_data["deduct"]["deduct"]
        order_result_with_begin = im_data["fc_inv"]["beginning_inventory"]
        order_result_with_begin_after = im_data["fc_inv"]["beginning_inventory"]
        #order_result_with_spec = math.ceil(order_result)
        order_result_with_spec = order_result
        unit_name = x["material_base_unit_name"]
        unit_code = x["material_base_unit_code"]
        unit_denominator = 1
        unit_molecule = 1
        max_ratio = 1.0
        redundant = 100000
        source_code = ''
        transfer_dic = {"unit_denominator":1,"unit_molecule":1,}
        sku_type = -10000
        business_type_sign=False
        min_ratio = 100000

        for order_spec in data_spec["spec"]:
            order_spec_code = order_spec["material_unit_code"]
            new_business_type = order_spec["new_business_type"]
            if new_business_type!="None":
                business_type_sign=True
                # print("门店{}，物料{}，按照指定开货方式：{}开货,order_spec{}".format(x['store_code'],x['material_code'],new_business_type, order_spec))
            if order_spec_code in data_bom:
                unit_denominator = data_bom[order_spec_code]["unit_denominator"]
                unit_molecule = data_bom[order_spec_code]["unit_molecule"]
                unit_denominator = float(unit_denominator)
                unit_molecule = float(unit_molecule)
                sku_type_tmp = order_spec["sku_type"]
                if (order_result * unit_denominator) % unit_molecule == 0 :
                    redundant_tmp = 0
                else :
                    redundant_tmp = (unit_molecule / unit_denominator) - ((order_result * unit_denominator) % unit_molecule)
                #规格一样时优先取海雁 sku_type = 2
                if order_result == 0 and (min_ratio > (unit_molecule/unit_denominator)):
                    min_ratio = unit_molecule / unit_denominator
                    unit_name = order_spec["material_unit_name"]                    
                    unit_code = order_spec_code
                    transfer_dic = data_bom[order_spec_code]
                    source_code = order_spec["source_code"]
                    business_type = order_spec["business_type"]
                    if order_spec["new_min_quantity"] == "None":
                        min_quantity = 0
                    else:
                        min_quantity = float(order_spec["new_min_quantity"])
                elif order_result > 0 and ((redundant_tmp < redundant) or (redundant_tmp == redundant and unit_molecule > max_ratio * unit_denominator) or (redundant_tmp == redundant and unit_molecule == max_ratio * unit_denominator and sku_type_tmp > sku_type)):
                    redundant = redundant_tmp
                    sku_type = sku_type_tmp
                    max_ratio = unit_molecule / unit_denominator
                    #order_result_with_spec = math.ceil((order_result * unit_denominator) / unit_molecule)
                    order_result_with_spec = (order_result * unit_denominator) / unit_molecule
                    unit_name = order_spec["material_unit_name"]                    
                    unit_code = order_spec_code
                    transfer_dic = data_bom[order_spec_code]
                    source_code = order_spec["source_code"]
                    business_type = order_spec["business_type"]
                    if order_spec["new_min_quantity"] == "None":
                        min_quantity = 0
                    else:
                        min_quantity = float(order_spec["new_min_quantity"])
                else:
                    pass
                if business_type_sign==True:
                    if new_business_type=="直送":
                        business_type='ZS'
                    elif new_business_type=="物流":
                        business_type='FZS'
                    break 

        #### 空值处理
        #### 增加逻辑 二舍三入
        try:
            order_result_with_spec_floor = math.floor(order_result_with_spec)
        except Exception:
            order_result_with_spec_floor = 0
            #print(x)

        order_result_with_spec_dec = round(order_result_with_spec - order_result_with_spec_floor,2)


        if (order_result_with_spec_dec < 0.3 and business_type == 'ZS') or (x['parent_category_name'] in ("常温","粮油干货") and order_result_with_spec_dec < 0.3 ):
            order_result_with_spec = order_result_with_spec_floor
        else:
            try:
                order_result_with_spec = math.ceil(order_result_with_spec)
            except Exception:
                order_result_with_spec = 0
                #print(x)

        #### 增加最小起订量逻辑
        if order_result_with_spec > 0 and business_type == 'ZS' and order_result_with_spec < min_quantity:
            order_result_with_spec = min_quantity 
        else:
            pass
        
        #处理订货数按门店期望适配更高规格标准，10包=1件，当订货数达到阈值，定10包
        order_round = order_result_with_spec / round_safe
        order_round_floor = math.floor(order_round)
        order_round_dec = round(order_round - order_round_floor, 2)
        old_order_result_with_spec = 0
        if round_unit_code == unit_code and order_round_dec > round_threshold:
            old_order_result_with_spec = order_result_with_spec
            order_result_with_spec = math.ceil(order_round) * round_safe

        #确保校验不通过数据不会出推荐数，往下算的原因是要拿到蜀海开货信息，运营可以核查改数
        if status == 1:
            order_result_with_spec == 0
            
        im_log["order_result_with_spec"] = order_result_with_spec
        im_log["order_result_with_begin_after"] = order_result_with_begin_after
        im_log["old_order_result_with_spec"] = old_order_result_with_spec
        im_log["round_safe"] = round_safe
        im_log["round_threshold"] = round_threshold
        im_log["round_unit_code"] = round_unit_code
        im_log["order_unit_code"] = unit_code
        im_log["order_unit_name"] = unit_name
        im_log["transfer_dic"] = transfer_dic
        im_log["source_code"] = source_code
        im_log["deduct"] = order_result
        im_log["status"] = status
        im_log["fix_spec"] = "Y"
        im_log["business_type"] = business_type
        im_log["min_quantity"] = min_quantity
        im_data["rslt_spec"] = im_log
        im_data["spec"] = data_spec
        im_data["bom"] = data_bom

        x["calc_log"] = json.dumps(im_data)
        x["err_log"] = json.dumps(err_data)
        return x[["calc_log","err_log"]]


#冻品订货策略   
class strategySpecFrozen(strategyBase):
    def __init__(self,ds):
        super(strategySpecFrozen,self).__init__(ds)

    def fixData(self,x):
        err_log = {}
        im_data = json.loads(x["calc_log"])
        deduct = im_data["deduct"]["deduct"]
        deduct_status = im_data["deduct"]["status"]
        
        if len(x["spec"])  == 2 or len(x["bom"])  == 2 or deduct_status == 1:
            err_log["status"] = 1
            err_log["deduct"] = deduct
            err_log["spec"] = x["spec"]
            err_log["bom"] = x["bom"]
            status = 1
        else:
            status = 0
        return status,err_log
    
    def run(self,x):
        status,err_log = self.fixData(x)

        im_data = json.loads(x["calc_log"])
        err_data = json.loads(x["err_log"])
        data_spec = json.loads(x["spec"])
        data_bom = json.loads(x["bom"])
        round_unit_code = x['round_unit_code']
        round_safe = float(x['round_safe'])
        round_threshold = float(x['round_threshold'])
        business_type = ''
        min_quantity = 0
        im_log = {}
        try:
            if len(x["spec"])  == 2 or len(x["bom"])  == 2:
                transfer_dic = data_bom[x["material_base_unit_code"]]
                im_log["status"] = 1
                im_log["deduct"] = 0
                im_log["order_result_with_spec"] = 0
                im_log["order_unit_code"] = ''
                im_log["order_unit_name"] = ''
                im_log["transfer_dic"] = transfer_dic
                im_log["source_code"] = ''
                im_log["business_type"] = ''
                im_log["fix_spec"] = x["spec"]
                im_data["rslt_spec"] = im_log
                x["calc_log"] = json.dumps(im_data)
                err_data["rslt_spec"] = err_log
                x["err_log"] = json.dumps(err_data)
                return x[["calc_log","err_log"]]
        except Exception:
            print('抛出异常')
            
            transfer_dic = ''
            im_log["status"] = 1
            im_log["deduct"] = 0
            im_log["order_result_with_spec"] = 0
            im_log["order_unit_code"] = ''
            im_log["order_unit_name"] = ''
            im_log["transfer_dic"] = {"material_base_unit_code": "","unit_name": "","unit_denominator": "1","unit_molecule": "1"}
            im_log["source_code"] = ''
            im_log["business_type"] = ''
            im_log["min_quantity"] = 0
            im_log["fix_spec"] = x["spec"]
            im_data["rslt_spec"] = im_log
            x["calc_log"] = json.dumps(im_data)
            err_data["rslt_spec"] = err_log
            x["err_log"] = json.dumps(err_data)
            return x[["calc_log","err_log"]]

        order_result = im_data["deduct"]["deduct"]
        #order_result_with_spec = math.ceil(order_result)
        order_result_with_spec = order_result
        unit_name = x["material_base_unit_name"]
        unit_code = x["material_base_unit_code"]
        unit_denominator = 1
        unit_molecule = 1
        max_ratio = 1.0
        redundant = 100000
        source_code = ''
        transfer_dic = {"unit_denominator":1,"unit_molecule":1,}
        sku_type = -10000
        min_ratio = 100000


        # 限制为门店曾经使用过的单位
        #print('spec frozen update')
        his_unit = x['unit_no']
        end_l = []
        if his_unit is None or pd.isna(his_unit):
            #print('不存在历史开货单位')
            pass
        else:
            #print('存在历史开货单位')
            his_unit = eval(his_unit)
            for order_spec in data_spec["spec"]:
                if order_spec['material_unit_code'] == his_unit['1']:
                    end_l = [order_spec]
                    break
            if end_l == [] and len(his_unit.keys()) > 1:
                #print('最近可开的 现在不可开 ，找下个')
                for order_spec in data_spec["spec"]:
                    if order_spec['material_unit_code'] == his_unit['2']:
                        end_l = [order_spec]
        if end_l == []:
            #print('开货单位按照原来情况')
            try:
                end_l = data_spec["spec"]
            except Exception:
                print('抛出异常')

        # for order_spec in data_spec["spec"]:
        for order_spec in end_l:
            order_spec_code = order_spec["material_unit_code"]
            if order_spec_code in data_bom:
                unit_denominator = data_bom[order_spec_code]["unit_denominator"]
                unit_molecule = data_bom[order_spec_code]["unit_molecule"]
                unit_denominator = float(unit_denominator)
                unit_molecule = float(unit_molecule)
                sku_type_tmp = order_spec["sku_type"]
                if (order_result * unit_denominator) % unit_molecule == 0 :
                    redundant_tmp = 0
                else :
                    redundant_tmp = (unit_molecule / unit_denominator) - ((order_result * unit_denominator) % unit_molecule)
                    
                if order_result == 0 and (min_ratio > (unit_molecule/unit_denominator)):
                    min_ratio = unit_molecule / unit_denominator
                    unit_name = order_spec["material_unit_name"]                    
                    unit_code = order_spec_code
                    transfer_dic = data_bom[order_spec_code]
                    source_code = order_spec["source_code"]
                    business_type = order_spec["business_type"]
                    if order_spec["min_quantity"] == "None":
                        min_quantity = 0
                    else:
                        min_quantity = float(order_spec["min_quantity"])
                elif order_result > 0 and ((redundant_tmp < redundant) or (redundant_tmp == redundant and unit_molecule > max_ratio * unit_denominator) or (redundant_tmp == redundant and unit_molecule == max_ratio * unit_denominator and sku_type_tmp > sku_type)):
                    redundant = redundant_tmp
                    sku_type = sku_type_tmp
                    max_ratio = unit_molecule / unit_denominator
                    #order_result_with_spec = math.ceil((order_result * unit_denominator) / unit_molecule)
                    order_result_with_spec = (order_result * unit_denominator) / unit_molecule
                    unit_name = order_spec["material_unit_name"]                    
                    unit_code = order_spec_code
                    transfer_dic = data_bom[order_spec_code]
                    source_code = order_spec["source_code"]
                    business_type = order_spec["business_type"]
                    if order_spec["min_quantity"] == "None":
                        min_quantity = 0
                    else:
                        min_quantity = float(order_spec["min_quantity"])
                else:
                    pass


        #### 空值处理
        #### 增加逻辑 二舍三入
        try:
            order_result_with_spec_floor = math.floor(order_result_with_spec)
        except Exception:
            order_result_with_spec_floor = 0
            #print(x)

        order_result_with_spec_dec = round(order_result_with_spec - order_result_with_spec_floor,2)

        if order_result_with_spec_dec < 0.3 and business_type == 'ZS':
            order_result_with_spec = order_result_with_spec_floor
        else:
            try:
                order_result_with_spec = math.ceil(order_result_with_spec)
            except Exception:
                order_result_with_spec = 0
                #print(x)


        #### 增加最小起订量逻辑
        order_result_with_spec_bf = order_result_with_spec

        if order_result_with_spec > 0 and business_type == 'ZS' and order_result_with_spec < min_quantity:
            order_result_with_spec = min_quantity
        else:
            pass
        #处理订货数按门店期望适配更高规格标准，10包=1件，当订货数达到阈值，定10包
        order_round = order_result_with_spec / round_safe
        order_round_floor = math.floor(order_round)
        order_round_dec = round(order_round - order_round_floor, 2)
        old_order_result_with_spec = 0
        if round_unit_code == unit_code and order_round_dec > round_threshold:
            old_order_result_with_spec = order_result_with_spec
            order_result_with_spec = math.ceil(order_round) * round_safe

        #确保校验不通过数据不会出推荐数，往下算的原因是要拿到蜀海开货信息，运营可以核查改数
        if status == 1:
            order_result_with_spec == 0

        im_log["order_result_with_spec_bf"] = order_result_with_spec_bf
        im_log["order_result_with_spec"] = order_result_with_spec
        im_log["old_order_result_with_spec"] = old_order_result_with_spec
        im_log["round_safe"] = round_safe
        im_log["round_threshold"] = round_threshold
        im_log["round_unit_code"] = round_unit_code
        im_log["order_unit_code"] = unit_code
        im_log["order_unit_name"] = unit_name
        im_log["transfer_dic"] = transfer_dic
        im_log["source_code"] = source_code
        im_log["deduct"] = order_result
        im_log["status"] = status
        im_log["fix_spec"] = "Y"
        im_log["business_type"] = business_type
        im_log["min_quantity"] = min_quantity
        im_data["rslt_spec"] = im_log
        im_data['is_chao_ma'] = 0
        im_data["spec"] = data_spec
        im_data["bom"] = data_bom

        x["calc_log"] = json.dumps(im_data)
        x["err_log"] = json.dumps(err_data)
        return x[["calc_log","err_log"]]

# 水位线订货法
class strategySpecInvLevel(strategyBase):
    def __init__(self, ds):
        super(strategySpecInvLevel, self).__init__(ds)

    def fixData(self, x):
        err_log = {}
        im_data = json.loads(x["calc_log"])
        deduct = im_data["deduct"]["deduct"]
        deduct_status = im_data["deduct"]["status"]

        if len(x["spec"]) == 2 or len(x["bom"]) == 2 or deduct_status == 1:
            err_log["status"] = 1
            err_log["deduct"] = deduct
            err_log["spec"] = x["spec"]
            err_log["bom"] = x["bom"]
            status = 1
        else:
            status = 0
        return status, err_log

    def run(self, x):
        status, err_log = self.fixData(x)

        im_data = json.loads(x["calc_log"])
        err_data = json.loads(x["err_log"])
        data_spec = json.loads(x["spec"])
        data_bom = json.loads(x["bom"])
        business_type = ''
        source_code = ''
        min_quantity = 0
        im_log = {}
        if len(x["spec"]) == 2 or len(x["bom"]) == 2 or status == 1:
            transfer_dic = data_bom[x["material_base_unit_code"]]
            im_log["status"] = 1
            im_log["deduct"] = 0
            im_log["order_result_with_spec"] = 0
            im_log["order_unit_code"] = ''
            im_log["order_unit_name"] = ''
            im_log["transfer_dic"] = transfer_dic
            im_log["source_code"] = ''
            im_log["business_type"] = ''
            im_log["min_quantity"] = min_quantity
            im_log["fix_spec"] = x["spec"]
            im_data["rslt_spec"] = im_log
            x["calc_log"] = json.dumps(im_data)
            err_data["rslt_spec"] = err_log
            x["err_log"] = json.dumps(err_data)
            return x[["calc_log", "err_log"]]

        # print(x["store_code"])
        order_result = im_data["deduct"]["deduct"]
        unit_name = im_data["deduct"]["order_num_unit"]
        # unit_code = x["material_base_unit_code"]
        unit_code = im_data["deduct"]["order_num_unit_code"]
        order_result_with_spec = order_result
        transfer_dic = {"unit_denominator": 1, "unit_molecule": 1, }

        for order_spec in data_spec["spec"]:
            order_spec_code = order_spec["material_unit_code"]
            material_unit_name = order_spec["material_unit_name"]
            if unit_code == order_spec_code and order_spec_code in data_bom:
                unit_denominator = data_bom[order_spec_code]["unit_denominator"]
                unit_molecule = data_bom[order_spec_code]["unit_molecule"]
                unit_name = order_spec["material_unit_name"]
                source_code = order_spec["source_code"]
                business_type = order_spec["business_type"]
                unit_code = order_spec_code
                transfer_dic = data_bom[order_spec_code]

        # 确保校验不通过数据不会出推荐数，往下算的原因是要拿到蜀海开货信息，运营可以核查改数
        if status == 1:
            order_result_with_spec == 0

        im_log["order_unit_code"] = unit_code
        im_log["order_unit_name"] = unit_name
        im_log["transfer_dic"] = transfer_dic
        im_log["source_code"] = source_code
        im_log["order_result_with_spec"] = order_result_with_spec
        im_log["deduct"] = order_result
        im_log["status"] = status
        im_log["fix_spec"] = "Y"
        im_log["business_type"] = business_type
        im_log["min_quantity"] = min_quantity

        im_data["rslt_spec"] = im_log
        im_data["spec"] = data_spec
        im_data["bom"] = data_bom

        x["calc_log"] = json.dumps(im_data)
        x["err_log"] = json.dumps(err_data)
        return x[["calc_log", "err_log"]]




#底料订货策略   
class strategySpecPrimers(strategyBase):
    def __init__(self,ds):
        super(strategySpecPrimers,self).__init__(ds)

    def fixData(self,x):
        err_log = {}
        im_data = json.loads(x["calc_log"])
        deduct = im_data["deduct"]["deduct"]
        deduct_status = im_data["deduct"]["status"]
        
        if len(x["spec"])  == 2 or len(x["bom"])  == 2 or deduct_status == 1:
            err_log["status"] = 1
            err_log["deduct"] = deduct
            err_log["spec"] = x["spec"]
            err_log["bom"] = x["bom"]
            status = 1
        else:
            status = 0
        return status,err_log
    
    def run(self,x):
        status,err_log = self.fixData(x)
        im_data = json.loads(x["calc_log"])
        #print(im_data)
        err_data = json.loads(x["err_log"])
        data_spec = json.loads(x["spec"])
        min_quantity = 0
        data_bom = json.loads(x["bom"])
        round_unit_code = x['round_unit_code']
        round_safe = float(x['round_safe'])
        round_threshold = float(x['round_threshold'])
        business_type = ''
        im_log = {}
        try:
            if len(x["spec"])  == 2 or len(x["bom"])  == 2:
                transfer_dic = data_bom[x["material_base_unit_code"]]
                im_log["status"] = 1
                im_log["deduct"] = 0
                im_log["order_result_with_spec"] = 0
                im_log["order_unit_code"] = ''
                im_log["order_unit_name"] = ''
                im_log["transfer_dic"] = transfer_dic
                im_log["source_code"] = ''
                im_log["business_type"] = ''
                im_log["fix_spec"] = x["spec"]
                im_data["rslt_spec"] = im_log
                x["calc_log"] = json.dumps(im_data)
                err_data["rslt_spec"] = err_log
                x["err_log"] = json.dumps(err_data)
                return x[["calc_log","err_log"]]
        except Exception:
            print('抛出异常')
            transfer_dic = ''
            im_log["status"] = 1
            im_log["deduct"] = 0
            im_log["order_result_with_spec"] = 0
            im_log["order_unit_code"] = ''
            im_log["order_unit_name"] = ''
            im_log["transfer_dic"] = {"material_base_unit_code": "","unit_name": "","unit_denominator": "1","unit_molecule": "1"}
            im_log["source_code"] = ''
            im_log["business_type"] = ''
            im_log["min_quantity"] = 0
            im_log["fix_spec"] = x["spec"]
            im_data["rslt_spec"] = im_log
            x["calc_log"] = json.dumps(im_data)
            err_data["rslt_spec"] = err_log
            x["err_log"] = json.dumps(err_data)
            return x[["calc_log","err_log"]]
            #print(1)
            #print(err_data)
            #print(2)
            #print(data_spec)
            #print(3)
            #print(data_bom)
            #print(4)

        order_result = im_data["deduct"]["deduct"]
        #order_result_with_spec = math.ceil(order_result)
        order_result_with_spec = order_result
        unit_name = x["material_base_unit_name"]
        unit_code = x["material_base_unit_code"]
        unit_denominator = 1
        unit_molecule = 1
        max_ratio = 1.0
        redundant = 100000
        source_code = ''
        transfer_dic = {"unit_denominator":1,"unit_molecule":1,}
        sku_type = -10000
        min_ratio = 100000


        #print('strategySpecPrimers update')
        his_unit = x['unit_no']
        end_l = []
        if his_unit is None or pd.isna(his_unit):
            #print('不存在历史开货单位')
            pass
        else:
            #print('存在历史开货单位')
            his_unit = eval(his_unit)
            for order_spec in data_spec["spec"]:
                if order_spec['material_unit_code'] == his_unit['1']:
                    end_l = [order_spec]
                    break
            if end_l == [] and len(his_unit.keys()) > 1:
                #print('最近可开的 现在不可开 ，找下个')
                for order_spec in data_spec["spec"]:
                    if order_spec['material_unit_code'] == his_unit['2']:
                        end_l = [order_spec]
        if end_l == []:
            #print('开货单位按照原来情况')
            try:
                end_l = data_spec["spec"]
            except Exception:
                print('抛出异常')

        # for order_spec in data_spec["spec"]:
        for order_spec in end_l:
            order_spec_code = order_spec["material_unit_code"]
            if order_spec_code in data_bom:
                unit_denominator = data_bom[order_spec_code]["unit_denominator"]
                unit_molecule = data_bom[order_spec_code]["unit_molecule"]
                unit_denominator = float(unit_denominator)
                unit_molecule = float(unit_molecule)
                sku_type_tmp = order_spec["sku_type"]
                if (order_result * unit_denominator) % unit_molecule == 0 :
                    redundant_tmp = 0
                else :
                    redundant_tmp = (unit_molecule / unit_denominator) - ((order_result * unit_denominator) % unit_molecule)
                #规格一样时优先取海雁 sku_type = 2
                if order_result == 0 and (min_ratio > (unit_molecule/unit_denominator)):
                    min_ratio = unit_molecule / unit_denominator
                    unit_name = order_spec["material_unit_name"]                    
                    unit_code = order_spec_code
                    transfer_dic = data_bom[order_spec_code]
                    source_code = order_spec["source_code"]
                    business_type = order_spec["business_type"]
                    if order_spec["min_quantity"] == "None":
                        min_quantity = 0
                    else:
                        min_quantity = float(order_spec["min_quantity"])
                    msg = '1'
                elif (redundant_tmp < redundant) or (redundant_tmp == redundant and unit_molecule > max_ratio * unit_denominator) or (redundant_tmp == redundant and unit_molecule == max_ratio * unit_denominator and sku_type_tmp > sku_type):
                    redundant = redundant_tmp
                    sku_type = sku_type_tmp
                    max_ratio = unit_molecule / unit_denominator
                    #order_result_with_spec = math.ceil((order_result * unit_denominator) / unit_molecule)
                    order_result_with_spec = (order_result * unit_denominator) / unit_molecule
                    unit_name = order_spec["material_unit_name"]                    
                    unit_code = order_spec_code
                    transfer_dic = data_bom[order_spec_code]
                    source_code = order_spec["source_code"]
                    business_type = order_spec["business_type"]
                    if order_spec["min_quantity"] == "None":
                        min_quantity = 0
                    else:
                        min_quantity = float(order_spec["min_quantity"])
                    msg = '2'
                else:
                    msg = '3'
                    pass
        #### 空值处理
        #### 增加逻辑 二舍三入
        try:
            order_result_with_spec_floor = math.floor(order_result_with_spec)
        except Exception:
            order_result_with_spec_floor = 0
            #print(x)

        order_result_with_spec_dec = round(order_result_with_spec - order_result_with_spec_floor,2)

        if order_result_with_spec_dec < 0.3 and business_type == 'ZS':
            order_result_with_spec = order_result_with_spec_floor
        else:
            try:
                order_result_with_spec = math.ceil(order_result_with_spec)
            except Exception:
                order_result_with_spec = 0
                #print(x)
            

        #### 增加最小起订量逻辑
        if order_result_with_spec > 0 and business_type == 'ZS' and order_result_with_spec < min_quantity:
            order_result_with_spec = min_quantity 
        else:
            pass

        #处理订货数按门店期望适配更高规格标准，10包=1件，当订货数达到阈值，定10包
        order_round = order_result_with_spec / round_safe
        order_round_floor = math.floor(order_round)
        order_round_dec = round(order_round - order_round_floor, 2)
        old_order_result_with_spec = 0
        if round_unit_code == unit_code and order_round_dec > round_threshold:
            old_order_result_with_spec = order_result_with_spec
            order_result_with_spec = math.ceil(order_round) * round_safe

        #确保校验不通过数据不会出推荐数，往下算的原因是要拿到蜀海开货信息，运营可以核查改数
        if status == 1:
            order_result_with_spec == 0
            
        im_log["order_result_with_spec"] = order_result_with_spec
        im_log["old_order_result_with_spec"] = old_order_result_with_spec
        im_log["round_safe"] = round_safe
        im_log["round_threshold"] = round_threshold
        im_log["round_unit_code"] = round_unit_code
        im_log["order_unit_code"] = unit_code
        im_log["order_unit_name"] = unit_name
        im_log["transfer_dic"] = transfer_dic
        im_log["source_code"] = source_code
        im_log["deduct"] = order_result
        im_log["status"] = status
        im_log["fix_spec"] = "Y"
        im_log["business_type"] = business_type
        im_log["min_quantity"] = min_quantity
        im_log["msg"] = msg
        im_data["rslt_spec"] = im_log
        im_data["spec"] = data_spec
        im_data["bom"] = data_bom

        x["calc_log"] = json.dumps(im_data)
        x["err_log"] = json.dumps(err_data)
        return x[["calc_log","err_log"]]

#出库法订货策略   
class strategySpecOut(strategyBase):
    def __init__(self,ds):
        super(strategySpecOut,self).__init__(ds)

    def fixData(self,x):
        err_log = {}
        im_data = json.loads(x["calc_log"])
        deduct = im_data["deduct"]["deduct"]
        deduct_status = im_data["deduct"]["status"]
        
        if len(x["spec"])  == 2 or len(x["bom"])  == 2 or deduct_status == 1:
            err_log["status"] = 1
            err_log["deduct"] = deduct
            err_log["spec"] = x["spec"]
            err_log["bom"] = x["bom"]
            status = 1
        else:
            status = 0
        return status,err_log
    
    def run(self,x):
        status,err_log = self.fixData(x)
        im_data = json.loads(x["calc_log"])
        #print(im_data)
        err_data = json.loads(x["err_log"])
        data_spec = json.loads(x["spec"])
        min_quantity = 0
        data_bom = json.loads(x["bom"])
        business_type = ''
        im_log = {}
        try:
            if len(x["spec"])  == 2 or len(x["bom"])  == 2:
                transfer_dic = data_bom[x["material_base_unit_code"]]
                im_log["status"] = 1
                im_log["deduct"] = 0
                im_log["order_result_with_spec"] = 0
                im_log["order_unit_code"] = ''
                im_log["order_unit_name"] = ''
                im_log["transfer_dic"] = transfer_dic
                im_log["source_code"] = ''
                im_log["business_type"] = ''
                im_log["fix_spec"] = x["spec"]
                im_data["rslt_spec"] = im_log
                x["calc_log"] = json.dumps(im_data)
                err_data["rslt_spec"] = err_log
                x["err_log"] = json.dumps(err_data)
                return x[["calc_log","err_log"]]
        except Exception:
            print('抛出异常')
            transfer_dic = ''
            im_log["status"] = 1
            im_log["deduct"] = 0
            im_log["order_result_with_spec"] = 0
            im_log["order_unit_code"] = ''
            im_log["order_unit_name"] = ''
            im_log["transfer_dic"] = {"material_base_unit_code": "","unit_name": "","unit_denominator": "1","unit_molecule": "1"}
            im_log["source_code"] = ''
            im_log["business_type"] = ''
            im_log["min_quantity"] = 0
            im_log["fix_spec"] = x["spec"]
            im_data["rslt_spec"] = im_log
            x["calc_log"] = json.dumps(im_data)
            err_data["rslt_spec"] = err_log
            x["err_log"] = json.dumps(err_data)
            return x[["calc_log","err_log"]]
            #print(1)
            #print(err_data)
            #print(2)
            #print(data_spec)
            #print(3)
            #print(data_bom)
            #print(4)

        order_result = im_data["deduct"]["deduct"]
        #order_result_with_spec = math.ceil(order_result)
        order_result_with_spec = order_result
        unit_name = x["material_base_unit_name"]
        unit_code = x["material_base_unit_code"]
        unit_denominator = 1
        unit_molecule = 1
        max_ratio = 1.0
        redundant = 100000
        source_code = ''
        transfer_dic = {"unit_denominator":1,"unit_molecule":1,}
        sku_type = -10000
        min_ratio = 100000

        for order_spec in data_spec["spec"]:
            order_spec_code = order_spec["material_unit_code"]
            if order_spec_code in data_bom:
                unit_denominator = data_bom[order_spec_code]["unit_denominator"]
                unit_molecule = data_bom[order_spec_code]["unit_molecule"]
                unit_denominator = float(unit_denominator)
                unit_molecule = float(unit_molecule)
                sku_type_tmp = order_spec["sku_type"]
                if (order_result * unit_denominator) % unit_molecule == 0 :
                    redundant_tmp = 0
                else :
                    redundant_tmp = (unit_molecule / unit_denominator) - ((order_result * unit_denominator) % unit_molecule)
                #规格一样时优先取海雁 sku_type = 2
                if order_result == 0 and (min_ratio > (unit_molecule/unit_denominator)):
                    min_ratio = unit_molecule / unit_denominator
                    unit_name = order_spec["material_unit_name"]                    
                    unit_code = order_spec_code
                    transfer_dic = data_bom[order_spec_code]
                    source_code = order_spec["source_code"]
                    business_type = order_spec["business_type"]
                    if order_spec["min_quantity"] == "None":
                        min_quantity = 0
                    else:
                        min_quantity = float(order_spec["min_quantity"])
                elif order_result > 0 and ((redundant_tmp < redundant) or (redundant_tmp == redundant and unit_molecule > max_ratio * unit_denominator) or (redundant_tmp == redundant and unit_molecule == max_ratio * unit_denominator and sku_type_tmp > sku_type)):
                    redundant = redundant_tmp
                    sku_type = sku_type_tmp
                    max_ratio = unit_molecule / unit_denominator
                    #order_result_with_spec = math.ceil((order_result * unit_denominator) / unit_molecule)
                    order_result_with_spec = (order_result * unit_denominator) / unit_molecule
                    unit_name = order_spec["material_unit_name"]                    
                    unit_code = order_spec_code
                    transfer_dic = data_bom[order_spec_code]
                    source_code = order_spec["source_code"]
                    business_type = order_spec["business_type"]
                    if order_spec["min_quantity"] == "None":
                        min_quantity = 0
                    else:
                        min_quantity = float(order_spec["min_quantity"])
                else:
                    pass
        #### 空值处理
        #### 增加逻辑 二舍三入
        try:
            order_result_with_spec_floor = math.floor(order_result_with_spec)
        except Exception:
            order_result_with_spec_floor = 0
            #print(x)

        order_result_with_spec_dec = round(order_result_with_spec - order_result_with_spec_floor,2)

        if order_result_with_spec_dec < 0.2:
            order_result_with_spec = order_result_with_spec_floor
        else:
            try:
                order_result_with_spec = math.ceil(order_result_with_spec)
            except Exception:
                order_result_with_spec = 0
                #print(x)
            

        #### 增加最小起订量逻辑
        if order_result_with_spec > 0 and business_type == 'ZS' and order_result_with_spec < min_quantity:
            order_result_with_spec = min_quantity 
        else:
            pass

        #确保校验不通过数据不会出推荐数，往下算的原因是要拿到蜀海开货信息，运营可以核查改数
        if status == 1:
            order_result_with_spec == 0
            
        im_log["order_result_with_spec"] = order_result_with_spec
        im_log["order_unit_code"] = unit_code
        im_log["order_unit_name"] = unit_name
        im_log["transfer_dic"] = transfer_dic
        im_log["source_code"] = source_code
        im_log["deduct"] = order_result
        im_log["status"] = status
        im_log["fix_spec"] = "Y"
        im_log["business_type"] = business_type
        im_log["min_quantity"] = min_quantity
        im_data["rslt_spec"] = im_log
        im_data["spec"] = data_spec
        im_data["bom"] = data_bom

        x["calc_log"] = json.dumps(im_data)
        x["err_log"] = json.dumps(err_data)
        return x[["calc_log","err_log"]]

#成品菜订货策略   
class strategySpecIkms(strategyBase):
    def __init__(self,ds):
        super(strategySpecIkms,self).__init__(ds)

    def fixData(self,x):
        err_log = {}
        im_data = json.loads(x["calc_log"])
        deduct = im_data["deduct"]["deduct"]
        deduct_status = im_data["deduct"]["status"]
        
        if len(x["spec"])  == 2 or deduct_status == 1:
            err_log["status"] = 1
            err_log["deduct"] = deduct
            err_log["spec"] = x["spec"]
            status = 1
        else:
            status = 0
        return status,err_log
    
    def run(self,x):
        status,err_log = self.fixData(x)
        im_data = json.loads(x["calc_log"])
        #print(im_data)
        err_data = json.loads(x["err_log"])
        data_spec = json.loads(x["spec"])
        min_quantity = 0
        data_bom = json.loads(x["bom"])
        moq = x["moq"]
        business_type = ''
        im_log = {}
        try:
            if len(x["spec"])  == 2 or len(x["bom"])  == 2:
                transfer_dic = data_bom[x["material_base_unit_code"]]
                im_log["status"] = 1
                im_log["deduct"] = 0
                im_log["order_result_with_spec"] = 0
                im_log["order_unit_code"] = ''
                im_log["order_unit_name"] = ''
                im_log["transfer_dic"] = transfer_dic
                im_log["moq"] = moq
                im_log["source_code"] = ''
                im_log["business_type"] = ''
                im_log["fix_spec"] = x["spec"]
                im_data["rslt_spec"] = im_log
                x["calc_log"] = json.dumps(im_data)
                err_data["rslt_spec"] = err_log
                x["err_log"] = json.dumps(err_data)
                return x[["calc_log","err_log"]]
        except Exception:
            print('抛出异常')
            transfer_dic = ''
            im_log["status"] = 1
            im_log["deduct"] = 0
            im_log["order_result_with_spec"] = 0
            im_log["order_unit_code"] = ''
            im_log["order_unit_name"] = ''
            im_log["transfer_dic"] = {"material_base_unit_code": "","unit_name": "","unit_denominator": "1","unit_molecule": "1"}
            im_log["moq"] = ''
            im_log["source_code"] = ''
            im_log["business_type"] = ''
            im_log["min_quantity"] = 0
            im_log["fix_spec"] = x["spec"]
            im_data["rslt_spec"] = im_log
            x["calc_log"] = json.dumps(im_data)
            err_data["rslt_spec"] = err_log
            x["err_log"] = json.dumps(err_data)
            return x[["calc_log","err_log"]]
            #print(1)
            #print(err_data)
            #print(2)
            #print(data_spec)
            #print(3)
            #print(data_bom)
            #print(4)

        #成品菜采用预测订货法
        data_logistic = json.loads(x["logistic"])
        json_fc_list = json.loads(x["fc_list"]) if x['fc_list']==x['fc_list'] else {}
        str_calc_date = self.calc_date
        calc_date = datetime.datetime.strptime(str_calc_date, "%Y%m%d")
        leading_time = data_logistic["leading_time"]
        biz_date = calc_date + datetime.timedelta(days=leading_time + 1)
        str_biz_date = datetime.datetime.strftime(biz_date, "%Y%m%d")
        fc_list = json.loads(json_fc_list[str_biz_date]) if str_biz_date in json_fc_list else {"forecast_qty":0, "new_std":0,"divides":"N","claim_loss_ratio":0.0}
        forecast_qty, forecast_std = float(fc_list['forecast_qty']), float(fc_list['new_std'])


        order_result = im_data["deduct"]["deduct"]
        unit_name = x["material_base_unit_name"]
        unit_code = x["material_base_unit_code"]
        source_code = ''
        business_type = ''
        min_quantity = 0
        #成品菜基本单位默认为盒，与开货单位1:1，后期上kpad需要和产品确认是否可行
        transfer_dic = {"unit_denominator":1,"unit_molecule":1,}

        for order_spec in data_spec["spec"]:
            order_spec_code = order_spec["material_unit_code"]
            if order_spec_code in data_bom:
                unit_denominator = data_bom[order_spec_code]["unit_denominator"]
                unit_molecule = data_bom[order_spec_code]["unit_molecule"]
                unit_denominator = float(unit_denominator)
                unit_molecule = float(unit_molecule)
                sku_type_tmp = order_spec["sku_type"]
                transfer_dic = data_bom[order_spec_code]
                unit_code = order_spec["material_unit_code"] 
                unit_name = order_spec["material_unit_name"]
                source_code = order_spec["source_code"]
                business_type = order_spec["business_type"]
                min_quantity = float(order_spec["min_quantity"])
                try:
                    order_result_with_spec = (order_result * unit_denominator) / unit_molecule
                except :
                    order_result_with_spec = 0
        try :
            order_result_with_spec = (math.ceil(order_result_with_spec/moq)) * moq
        except Exception:
            #print(order_result_with_spec,moq)
            #print(x)
            #print(im_data["deduct"])
            order_result_with_spec = 0
        #最小起订量判断
        if order_result_with_spec > 0 and order_result_with_spec < min_quantity: 
            order_result_with_spec = min_quantity

        #确保校验不通过数据不会出推荐数，往下算的原因是要拿到蜀海开货信息，运营可以核查改数
        if status == 1:
            order_result_with_spec == 0
   
        im_log["order_result_with_spec"] = order_result_with_spec
        im_log["order_unit_code"] = unit_code
        im_log["order_unit_name"] = unit_name
        im_log["transfer_dic"] = transfer_dic
        im_log["source_code"] = source_code
        im_log["deduct"] = order_result
        im_log["moq"] = moq
        im_log["status"] = status
        im_log["fix_spec"] = "Y"
        im_log["business_type"] = business_type
        im_log["min_quantity"] = min_quantity
        im_data["rslt_spec"] = im_log
        im_data["spec"] = data_spec

        x["calc_log"] = json.dumps(im_data)
        x["err_log"] = json.dumps(err_data)
        return x[["calc_log","err_log"]]

#早截单订货策略   
class strategySpecCutoff(strategyBase):
    def __init__(self,ds):
        super(strategySpecCutoff,self).__init__(ds)
        self.round_off_dic = {
            "1013148":10,
            "1000155":10,
            "3721952":10,
            "4034851":2.5,
            "4001923":2.5
        }

    def round_off(self,x,y):
        if y==1:
            return int(x)
        x = y * round(x/y)

        return x
        
    def fixData(self,x):
        err_log = {}
        im_data = json.loads(x["calc_log"])
        deduct = im_data["deduct"]["deduct"]
        deduct_status = im_data["deduct"]["status"]
        
        if len(x["spec"])  == 2 or len(x["bom"])  == 2 or deduct_status == 1:
            err_log["status"] = 1
            err_log["deduct"] = deduct
            err_log["spec"] = x["spec"]
            err_log["bom"] = x["bom"]
            status = 1
        else:
            status = 0
        return status,err_log
    
    def run(self,x):
        status,err_log = self.fixData(x)
        im_data = json.loads(x["calc_log"])
        err_data = json.loads(x["err_log"])
        data_spec = json.loads(x["spec"])
        min_quantity = 0
        data_bom = json.loads(x["bom"])
        round_unit_code = x['round_unit_code']
        round_safe = float(x['round_safe'])
        round_threshold = float(x['round_threshold'])
        if_clutter = x["if_clutter"]
        business_type = ''
        im_log = {}
        try:
            if len(x["spec"])  == 2 or len(x["bom"])  == 2:
                transfer_dic = data_bom[x["material_base_unit_code"]]
                im_log["status"] = 1
                im_log["deduct"] = 0
                im_log["order_result_with_spec"] = 0
                im_log["order_unit_code"] = ''
                im_log["order_unit_name"] = ''
                im_log["transfer_dic"] = transfer_dic
                im_log["source_code"] = ''
                im_log["business_type"] = ''
                im_log["fix_spec"] = x["spec"]
                im_data["rslt_spec"] = im_log
                x["calc_log"] = json.dumps(im_data)
                err_data["rslt_spec"] = err_log
                x["err_log"] = json.dumps(err_data)
                return x[["calc_log","err_log"]]
        except Exception:
            print('抛出异常')
            transfer_dic = ''
            im_log["status"] = 1
            im_log["deduct"] = 0
            im_log["order_result_with_spec"] = 0
            im_log["order_unit_code"] = ''
            im_log["order_unit_name"] = ''
            im_log["transfer_dic"] = {"material_base_unit_code": "","unit_name": "","unit_denominator": "1","unit_molecule": "1"}
            im_log["source_code"] = ''
            im_log["business_type"] = ''
            im_log["min_quantity"] = 0
            im_log["fix_spec"] = x["spec"]
            im_data["rslt_spec"] = im_log
            x["calc_log"] = json.dumps(im_data)
            err_data["rslt_spec"] = err_log
            x["err_log"] = json.dumps(err_data)
            return x[["calc_log","err_log"]]
            #print(1)
            #print(err_data)
            #print(2)
            #print(data_spec)
            #print(3)
            #print(data_bom)
            #print(4)

        order_result = im_data["deduct"]["deduct"]
        order_result_with_begin = im_data["fc_inv"]["beginning_inventory"]
        order_result_with_begin_after = im_data["fc_inv"]["beginning_inventory"]
        #order_result_with_spec = math.ceil(order_result)
        order_result_with_spec = order_result
        unit_name = x["material_base_unit_name"]
        unit_code = x["material_base_unit_code"]
        spec_order_unit = x['spec_order_unit']
        unit_denominator = 1
        unit_molecule = 1
        max_ratio = 1.0
        redundant = 100000
        source_code = ''
        transfer_dic = {"unit_denominator":1,"unit_molecule":1,}
        sku_type = -10000
        business_type_sign=False
        min_ratio = 100000
        try:
            for order_spec in data_spec["spec"]:
                order_spec_code = order_spec["material_unit_code"]
                new_business_type = order_spec["new_business_type"]
                if new_business_type!="None":
                    business_type_sign=True
                    #print("门店{}，物料{}，按照指定开货方式：{}开货,order_spec{}".format(x['store_code'],x['material_code'],new_business_type, order_spec))
                if order_spec_code in data_bom:
                    unit_denominator = data_bom[order_spec_code]["unit_denominator"]
                    unit_molecule = data_bom[order_spec_code]["unit_molecule"]
                    unit_denominator = float(unit_denominator)
                    unit_molecule = float(unit_molecule)
                    sku_type_tmp = order_spec["sku_type"]
                    if (order_result * unit_denominator) % unit_molecule == 0 :
                        redundant_tmp = 0
                    else :
                        redundant_tmp = (unit_molecule / unit_denominator) - ((order_result * unit_denominator) % unit_molecule)
                    #规格一样时优先取海雁 sku_type = 2
                    if order_result == 0 and (min_ratio > (unit_molecule/unit_denominator)):
                        min_ratio = unit_molecule / unit_denominator
                        unit_name = order_spec["material_unit_name"]                    
                        unit_code = order_spec_code
                        transfer_dic = data_bom[order_spec_code]
                        source_code = order_spec["source_code"]
                        business_type = order_spec["business_type"]
                        if order_spec["min_quantity"] == "None":
                            min_quantity = 0
                        else:
                            min_quantity = float(order_spec["min_quantity"])
                    elif order_result > 0 and ((redundant_tmp < redundant) or (redundant_tmp == redundant and unit_molecule > max_ratio * unit_denominator) or (redundant_tmp == redundant and unit_molecule == max_ratio * unit_denominator and sku_type_tmp > sku_type)):
                        redundant = redundant_tmp
                        sku_type = sku_type_tmp
                        max_ratio = unit_molecule / unit_denominator
                        #order_result_with_spec = math.ceil((order_result * unit_denominator) / unit_molecule)
                        order_result_with_spec = (order_result * unit_denominator) / unit_molecule
                        unit_name = order_spec["material_unit_name"]                    
                        unit_code = order_spec_code
                        transfer_dic = data_bom[order_spec_code]
                        source_code = order_spec["source_code"]
                        business_type = order_spec["business_type"]
                        if order_spec["min_quantity"] == "None":
                            min_quantity = 0
                        else:
                            min_quantity = float(order_spec["min_quantity"])
                    else:
                        pass
                    if business_type_sign==True:
                        if new_business_type=="直送":
                            business_type='ZS'
                        elif new_business_type=="物流":
                            business_type='FZS'
                        break 
        except:
            print('spec 报错 1096部分')
        #### 空值处理
        #### 增加逻辑 二舍三入
        try:
            order_result_with_spec_floor = math.floor(order_result_with_spec)
        except Exception:
            order_result_with_spec_floor = 0
            #print(x)

        order_result_with_spec_dec = round(order_result_with_spec - order_result_with_spec_floor,2)


        if (order_result_with_spec_dec < 0.3 and business_type == 'ZS') or (x['parent_category_name'] in ("常温","粮油干货") and order_result_with_spec_dec < 0.3 ):
            order_result_with_spec = order_result_with_spec_floor
        else:
            try:
                order_result_with_spec = math.ceil(order_result_with_spec)
            except Exception:
                order_result_with_spec = 0
                #print(x)

        #### 增加最小起订量逻辑
        if order_result_with_spec > 0 and business_type == 'ZS' and order_result_with_spec < min_quantity:
            order_result_with_spec = min_quantity 
        else:
            pass

        #处理订货数按门店期望适配更高规格标准，10包=1件，当订货数达到阈值，定10包
        order_round = order_result_with_spec / round_safe
        order_round_floor = math.floor(order_round)
        order_round_dec = round(order_round - order_round_floor, 2)
        old_order_result_with_spec = 0
        if (spec_order_unit != '小单位订货' or if_clutter == '1') and round_unit_code == unit_code and order_round_dec > round_threshold:
            old_order_result_with_spec = order_result_with_spec
            order_result_with_spec = math.ceil(order_round) * round_safe
        else:
            pass
        # 兜底取整逻辑
        if x["material_code"] in self.round_off_dic:
            order_result_with_spec = self.round_off(order_result_with_spec,self.round_off_dic[x["material_code"]])

        #确保校验不通过数据不会出推荐数，往下算的原因是要拿到蜀海开货信息，运营可以核查改数
        if status == 1:
            order_result_with_spec == 0
            
        im_log["order_result_with_spec"] = order_result_with_spec
        im_log["order_result_with_begin_after"] = order_result_with_begin_after
        im_log["old_order_result_with_spec"] = old_order_result_with_spec
        im_log["round_safe"] = round_safe
        im_log["round_threshold"] = round_threshold
        im_log["round_unit_code"] = round_unit_code
        im_log["order_unit_code"] = unit_code
        im_log["order_unit_name"] = unit_name
        im_log["transfer_dic"] = transfer_dic
        im_log["source_code"] = source_code
        im_log["deduct"] = order_result
        im_log["status"] = status
        im_log["fix_spec"] = "Y"
        im_log["business_type"] = business_type
        im_log["min_quantity"] = min_quantity
        im_data["rslt_spec"] = im_log
        im_data["spec"] = data_spec
        im_data["bom"] = data_bom

        x["calc_log"] = json.dumps(im_data)
        x["err_log"] = json.dumps(err_data)
        return x[["calc_log","err_log"]]