import pymysql
from time import sleep
#from sqlalchemy import create_engine
import pandas as pd
import time
import os
import importlib,sys
importlib.reload(sys)
sys.path.append(os.path.dirname(os.path.abspath('setting_algo.conf')))
sys.path.append(os.path.dirname(os.path.abspath('hdl_dataworks_algo.py')))

from odps import ODPS                                                                                                           
from odps import options
import pandas as pd
import json
import datetime
options.tunnel.use_instance_tunnel = True
options.tunnel.limit_instance_tunnel = False
import math

"""
实现解析海豹配置的路由信息，并作用到开货策略中
"""

# 创建数据库连接(需要修改)


class route_parser():
    def __init__(self):
                
        con = pymysql.connect(host='t4ptuv8y87azk.oceanbase.aliyuncs.com',
                          port=3306,
                          user='test_seal_stock',
                          password='test_seal_stock@2023',
                          db='test_seal_stock')

        # 创建游标(默认数据返回tuple,修改为dict)
        self.cur = con.cursor(cursor=pymysql.cursors.DictCursor)
        self.dic_conf_key = {'shopDtos':['$','shopDtos'],'categotyDtos':['$','categotyDtos'],'parentCategoryName':['$','parentCategoryName'],'materialDtos':['$','materialDtos'],'blackMaterialDtos':['$','blackMaterialDtos'],'storestorageMode':['$','storestorageMode'],'storageType':['$','storageType'],'routeCategories':['$','routeCategories']}
        
        self.list_field = []
        self.key_fields = ["store_code","store_name","material_code","parent_category_name","category_name"]
        self.key_fields_java = {'shopDtos':'pos_store_id','materialDtos':'material_code',
                                'parentCategoryName':'parent_category_name','storestorageMode':'storage_type','categotyDtos':'category_id','blackMaterialDtos':'blackMaterialDtos'}
        
        conf_info = self.get_conf_field()
        self.conf_data = self.get_conf_data(conf_info)
        
    def get_conf_field(self):
        # 读取表
        get_sql = "select * from scm_config_field_mapping where config_id in (select id from scm_config_field_type where config_code='luyouxinxi') order by sort"  # sql语句
        self.cur.execute(get_sql)  # 执行sql语句
        df = pd.DataFrame(self.cur.fetchall())  # 获取结果转为dataframe
        
        for index,row in df.iterrows():
#             if row["field_type"] == 0:
#                 self.dic_conf_key[row["alias_code"]] = row["path"].split(".")
            self.list_field.append(row["alias_code"])
        self.list_field.remove('priority')
        print(self.list_field)
        return df
    
  
    def get_conf_data(self,conf_info):
        
        fields = ','.join(["config_values_json->>'$."+f+"' as "+f for f in self.list_field])
            
        sql = """
  
            select {fields},priority
            from scm_config_field_value_group
            where config_id in (select id from scm_config_field_type where config_code='luyouxinxi')
            and status = 0 order by priority asc \n
        """.format(fields = fields)
        
        self.cur.execute(sql)  # 执行sql语句
        df = pd.DataFrame(self.cur.fetchall())  # 获取结果转为dataframe
        # df.to_csv('luyouxinxi.txt')
        # print(sql)
        data = []
        for index,row in df.iterrows():
            r = {}
            for k in self.dic_conf_key:
#                 r[k] = row[k].split(",")
                r[k] = row[k]
            r["routeCategories"] = row["routeCategories"]
            data.append(r)
#         print(data)
        return data
    
    def load_spec(self,x):
        data_spec = json.loads(x["spec"])
        storage_mode_label = ""
        storage_type = ""
        if len(x["spec"]) > 2:
            for order_spec in data_spec["spec"]:
                storage_mode_label = order_spec["storage_mode_label"]
                storage_type = order_spec["storage_type"]
                if storage_type == 'FRCKH-CPCKH':
                    storage_mode_label = storage_type
        return storage_mode_label
    
    def get_route(self,x):
        route = "defaut"
        for conf in self.conf_data:
            print('conf',conf['routeCategories'])
            flag = True
            for k in self.dic_conf_key:
                print('k',k,conf[k])
                if k not in self.key_fields_java:
                    continue
                
                if k == "storestorageMode" and conf[k]!="" and "*" not in conf[k]:
                    sign = self.load_spec(x)
                    flag = (str(sign) in conf[k])
                    
                if self.key_fields_java[self.dic_conf_key[k][1]] in x:
                    key = x[self.key_fields_java[self.dic_conf_key[k][1]]]
                    if "*" not in conf[k] and conf[k]!="":
                        flag = (str(key) in conf[k])
#                     print('key',key,self.dic_conf_key[k][1],conf[k],flag)
                # 处理物料黑名单处理
                if k=="blackMaterialDtos" and conf[k]!="" and conf[k]!=None:
                    flag = False if (str(x['material_code']) in conf[k]) else True
                if not flag:
                    break
            print('okkk',conf['routeCategories'],flag,route)
            if flag:
                route = conf["routeCategories"]
                break
        return route

# 温区必须和dadaframe叫法对应; 优先级按照conf_data 顺序执行; 可以先按照分类code进行过滤categoty_code
        
rp = route_parser()
df = pd.read_csv('merge.txt')
df['route_categories'] = df.apply(rp.get_route,axis=1)

