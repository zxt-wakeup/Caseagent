#!/usr/bin/env python
# coding: utf-8
import json,datetime,math
from strategyBase import strategyBase

class strategySafeInventory(strategyBase):
    def __init__(self,ds):
        super(strategySafeInventory,self).__init__(ds)
    def run(self,x):
        im_data = json.loads(x["calc_log"])
        err_data = json.loads(x["err_log"])

        im_log = im_data["deduct"]
        im_log["deduct_last"] = 0
        im_data["deduct"] = im_log

        x["calc_log"] = json.dumps(im_data)
        x["err_log"] = json.dumps(err_data)

        return x[["calc_log","err_log"]]



class strategySafeInventoryWine(strategyBase):
    def __init__(self,ds):
        super(strategySafeInventoryWine,self).__init__(ds)

    def run(self,x):
        im_data = json.loads(x["calc_log"])
        err_data = json.loads(x["err_log"])

        category_name = x["category_name"]
        parent_category_name = x["parent_category_name"]
        proportion = x["proportion"]
        order_result = im_data["deduct"]["deduct"]
        order_result_last = 0

        inventory = max(x["inventory"],0)
        trans_inventory_all = im_data["fc_inv"]["trans_inventory_all"] if "trans_inventory_all" in im_data["fc_inv"] else 0
        fct_inventory = max(trans_inventory_all + inventory + order_result,0)

        #白酒设置最6个销售单位当作最小目标库存，其他酒水类设置4个销售单位
        if category_name in ("白酒") and im_data["deduct"]["status"] == 0:
            safe_inventory = 6 * proportion
        elif parent_category_name in ("酒水") and im_data["deduct"]["status"] == 0:
            safe_inventory = 4 * proportion
        else :
            safe_inventory = 0

        if float(fct_inventory) < float(safe_inventory):
            order_result_last = order_result
            order_result = safe_inventory - trans_inventory_all - inventory
        
        im_log = im_data["deduct"]
        im_log["deduct"] = order_result
        im_log["deduct_last"] = order_result_last
        im_log["category_name"] = category_name
        im_log["parent_category_name"] = parent_category_name
        im_log["safe_inventory"] = safe_inventory
        im_log["proportion"] = proportion
        im_data["deduct"] = im_log
        x["calc_log"] = json.dumps(im_data)
        x["err_log"] = json.dumps(err_data)

        return x[["calc_log","err_log"]]
