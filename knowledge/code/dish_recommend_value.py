#导入函数签名模块。
from odps.udf import annotate
import json

class MyPlus():
    def __init__(self):
        pass

    #def extract_field(json_string, field_name):
    #    try:
    #        data = json.loads(json_string)
    #    except:
    #        return None
    #    if isinstance(data, dict):
    #        if field_name in data:
    #            return data[field_name]
    #    elif isinstance(data, list):
    #        results = []
    #        for item in data:
    #            if isinstance(item, dict) and field_name in item:
    #                results.append(item[field_name])
    #        return results
    #    return None

    def evaluate(self,json_str,a,b):
        if a == 'shop_boardExpo':
            #列出菜品id
            if b == 'dishid':
                try:
                    #json_str = '[{"spuList":[{"discountPrice":100,"spuId":"5A4E113CA5BFF970000163E080280019","shopCarNum":0,"price":100},{"discountPrice":50,"spuId":"5A4E113CA5BFF970000163E08028001A","shopCarNum":0,"price":50}],"sourceCard":"菜品card","dishId":"5A4E113BB2BFF970000163E080280003","bottom":315,"category1":"荤菜","category2":"丸滑类","height":315,"top":0},{"dishId":"E785B684A8000000C80000000014B000","sourceCard":"菜品card","height":315,"spuList":[],"bottom":315,"top":0,"category1":"荤菜","category2":"丸滑类"},{"dishId":"f915d2dbf0844adba9cc30bb22451d4c","bottom":315,"height":315,"spuList":[{"shopCarNum":0,"price":44,"discountPrice":44,"spuId":"C3F85B8CC4000000BF00000000357000"},{"shopCarNum":0,"price":22,"spuId":"C3F85B8D90000000BF0000000035700C","discountPrice":22}],"category1":"荤菜","sourceCard":"菜品card","category2":"丸滑类","top":0},{"sourceCard":"菜品card","dishId":"c946179eba5246b192efe1e9dd4fea9d","category2":"丸滑类","height":315,"category1":"荤菜","top":0,"spuList":[{"spuId":"C27059F72C0000008E00000000357000","discountPrice":411,"price":411,"shopCarNum":0}],"bottom":315},{"height":315,"sourceCard":"菜品card","category1":"荤菜","bottom":315,"spuList":[{"shopCarNum":0,"spuId":"4c48f757cb9211e890a67cd30ac4774e","price":48,"discountPrice":48}],"dishId":"E7FF8FF1F40000008800000000140000","top":0,"category2":"丸滑类"},{"top":0,"bottom":315,"height":315,"dishId":"E785BEAC10000000EB0000000014B000","spuList":[{"discountPrice":231,"spuId":"4c48fad1cb9211e890a67cd30ac4774e","price":231,"shopCarNum":0},{"discountPrice":451,"shopCarNum":0,"spuId":"4c48f83bcb9211e890a67cd30ac4774e","price":451}],"category1":"荤菜","category2":"丸滑类","sourceCard":"菜品card"},{"top":0,"spuList":[{"discountPrice":40,"shopCarNum":0,"price":40,"spuId":"C3F85B8CC4000000BF00000000357004"},{"price":20,"shopCarNum":0,"spuId":"C3F85B8D90000000BF0000000035700A","discountPrice":20}],"height":315,"dishId":"8bdf2df705a44b83a486e9cdae7b0b42","category2":"丸滑类","sourceCard":"菜品card","category1":"荤菜","bottom":28}]'
                    #json_str.encode('utf-8').decode("unicode_escape")
                    data = json.loads(json_str)
                except:
                    return 'error'
                dish_ids = ''
                i = 1
                for item in data:
                    if "dishId" in item:
                        #if "dishName" in item:
                        #    if dish_ids == '':
                        #        dish_ids = str(i) + '||' + str(item["dishId"]) + '||' + str(item["dishName"])
                        #    else:
                        #        dish_ids = dish_ids + 'connect' + str(i) + '||' + str(item["dishId"]) + '||' + str(item["dishName"])
                        #else:
                            if dish_ids == '':
                                if "spuList" in item:
                                    dish_ids = str(i) + '||' + str(item["dishId"]) + '||' + str(item["spuList"])
                                else:
                                    dish_ids = str(i) + '||' + str(item["dishId"]) + '||[]'
                            else:
                                if "spuList" in item:
                                    dish_ids = dish_ids + 'connect' + str(i) + '||' + str(item["dishId"]) + '||' + str(item["spuList"])
                                else:
                                    dish_ids = dish_ids + 'connect' + str(i) + '||' + str(item["dishId"]) + '||[]'
                    i+=1 #rank 菜品排名
                return dish_ids