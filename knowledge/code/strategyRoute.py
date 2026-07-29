import pandas as pd
import datetime
#import common
import json

class strategyRouteV1():

    def __init__(self,route_map):
        self.route_map = route_map
        pass

    def strategyRouteCategories(self,x):
        dic_categories = {}
        for categories in self.route_map:
            category_list = categories.split(",")
            for category in category_list:
                dic_categories[category] = categories
        
        if x["parent_category_name"] in dic_categories:
            x["route_categories"] = dic_categories[x["parent_category_name"]]
        else:
            x["route_categories"] = "default"
        return x["route_categories"]


class strategyRouteV2():

    def __init__(self,route_map):
        self.route_map = route_map
        pass

    def strategyRouteCategories(self,x):
        #取出温区
        storage_mode_label = ''
        storage_type = ''
        data_spec = json.loads(x["spec"])
        if len(x["spec"]) > 2:
            for order_spec in data_spec["spec"]:
                storage_mode_label = order_spec["storage_mode_label"]
                storage_type = order_spec["storage_type"]
                if storage_type == 'FRCKH-CPCKH':
                    storage_mode_label = storage_type


        if x['if_clutter'] == 1:
            x["route_categories"] = '消耗品'
        elif x["shop_name"] in ('') and x["parent_category_name"] == '火锅底料':
            x["route_categories"] = '出库法'
        elif x["cutoff_flag"] == 1:
            x["route_categories"] = '早截单'
        elif float(x["if_clutter"]) == 1:
            x["route_categories"] = '常温'
        elif x["parent_category_name"] == '酒水':
            x["route_categories"] = '酒水'
        elif x["parent_category_name"] == '火锅底料':
            x["route_categories"] = '底料'
        elif x["parent_category_name"] == '果蔬':
            x["route_categories"] = '短保品'
        elif x["parent_category_name"] in ('冷冻','手作饮品类'):
            x["route_categories"] = '冷冻'
        elif x["parent_category_name"] == '保鲜':
            x["route_categories"] = '冷藏'
        elif x["parent_category_name"] in ('常温','粮油干货','日常杂货'):
            x["route_categories"] = '常温'
        elif storage_type == "FRCKH-CPCKH" :
            x["route_categories"] = '成品菜'
        else:
            x["route_categories"] = "default"
            
        # 特殊逻辑，超短保品不看期初，不加buffer,4034009 鲜切羊肉（中安信北京，120G/盒）;4034775 鲜切牛腹肉（CN，120G/盒）
        # 鲜麻辣嫩牛和净菜单独处理 '1000649','4016895','4700095','1002112','4003303'
        if x["material_code"] in ('4034009','4034775','3001899','1000649','4016895','4700095','1002112','4003303','4022751','3725541') and x["route_categories"] != '早截单':
            x["route_categories"] = '短保品'
        # if x["material_code"] in ('1000155','4507936') and x["route_categories"] != '早截单':
        #     x["route_categories"] = '常温'
        #蜀海温区信息有误，且暂时无法更改，强制指定
        # 如果非早截单才会被替换，不然会导致是否开货判断错误
        if x["route_categories"] != '早截单':
            if x["material_code"] in ('4027008','4027126','4028923') :
                x["route_categories"] = '冷藏'
        # 根据订货方法重新选择路由，优先级高于根据分类的选择
        if x['order_type'] == "inventory_level":
            x["route_categories"] = '水位线法'
        # 如果非早截单才会替换 
        # if x["route_categories"] != '早截单':
        #     if x['new_material_flag'] in ("reference_new","no_reference_new") and x["route_categories"] != '底料':
        #         x["route_categories"] = '新品订货'

        im_data = json.loads(x["calc_log"])
        im_data['store_delivery_type'] = '暂不判断'
        im_data['order_type'] = x["route_categories"]

        if x["route_categories"] != '早截单':
            if x['new_material_flag'] in ("sale_new", "reference_new", "no_reference_new"):
                im_data['order_type'] = '新品订货'
        
        x["calc_log"] = json.dumps(im_data)
            
        return x[["route_categories","calc_log"]]