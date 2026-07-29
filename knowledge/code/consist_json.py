import sys,datetime,json
from odps.udf import annotate
import json
# @annotate("string->string")
@annotate("*->string")

class udf_log(object):
    def __init__(self):
        pass   
    # def evaluate(self,s):
    #     s = s.split('?')

    #     merged_dict = {}
    #     for item in s:
    #         date_key = list(item.keys())[0] 
    #         json_value = item[date_key]
    #         parsed_value = json.loads(json_value)
    #         merged_dict[date_key] = parsed_value
    #     return json.dumps(merged_dict) 
    # def evaluate(self,s):
    #     a = len(s)
    #     a = str(a)
    #     for item in s:
    #         date_key = item[2:10]
    #         json_value= item[13:-2]
    #         try:
    #             parsed_value = json.loads(json_value)
    #         except:
    #             parsed_value = json_value + 'ERR'
    #     return parsed_value
        
    def evaluate(self, s):
        merged_dict = {}
        for item in s:
            # 获取每个字典的键和值
            item=json.loads(item)
            date_key = list(item.keys())[0]
            json_value = item[date_key]
            # 将 JSON 字符串解析为字典
            # parsed_value = json.loads(json_value)
            # 将解析后的键值对存入新的字典
            merged_dict[date_key] = json_value
        return json.dumps(merged_dict)
    # def evaluate(self, s):
    #     a = type(s)
    #     return a