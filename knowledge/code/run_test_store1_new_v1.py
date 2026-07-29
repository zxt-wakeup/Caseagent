##@resource_reference{"order_conf_test_splitdata.ini"}
##@resource_reference{"order_db_conf.ini"}
##@resource_reference{"inputData_new_v1.py"}
##@resource_reference{"inputDataExtractor_new_v1.py"}
##@resource_reference{"deduct.py"}
##@resource_reference{"targetInventory.py"}
##@resource_reference{"beginningInventory.py"}
##@resource_reference{"common.py"}
##@resource_reference{"spec.py"}
##@resource_reference{"strategyFlow.py"}
##@resource_reference{"strategyBase.py"}
##@resource_reference{"outputData_new.py"}
##@resource_reference{"strategyRoute.py"}
##@resource_reference{"safeInventory.py"}
##@resource_reference{"postProcess.py"}
##@resource_reference{"hood.py"}
##@resource_reference{"postOrProcess.py"}
##@resource_reference{"ortools_tmp.py"}
##@resource_reference{"Param.py"}
##@resource_reference{"VarHolder.py"}
##@resource_reference{"parse_config_data.py"}

import pandas as pd
import configparser
import json
import sys,os
import datetime
from odps import ODPS
from odps import options

#引入资源至工作空间。
sys.path.append(os.path.dirname(os.path.abspath('common.py'))) 
sys.path.append(os.path.dirname(os.path.abspath('order_conf_test_splitdata.ini'))) 
sys.path.append(os.path.dirname(os.path.abspath('order_db_conf.ini')))
sys.path.append(os.path.dirname(os.path.abspath('inputData_new_v1.py')))
sys.path.append(os.path.dirname(os.path.abspath('inputDataExtractor_new_v1.py')))
sys.path.append(os.path.dirname(os.path.abspath('deduct.py')))
sys.path.append(os.path.dirname(os.path.abspath('targetInventory.py')))
sys.path.append(os.path.dirname(os.path.abspath('beginningInventory.py')))
sys.path.append(os.path.dirname(os.path.abspath('spec.py')))
sys.path.append(os.path.dirname(os.path.abspath('strategyFlow.py')))
sys.path.append(os.path.dirname(os.path.abspath('strategyBase.py')))
sys.path.append(os.path.dirname(os.path.abspath('outputData_new.py')))
sys.path.append(os.path.dirname(os.path.abspath('strategyRoute.py')))
sys.path.append(os.path.dirname(os.path.abspath('safeInventory.py')))
sys.path.append(os.path.dirname(os.path.abspath('postProcess.py')))
sys.path.append(os.path.dirname(os.path.abspath('hood.py')))
sys.path.append(os.path.dirname(os.path.abspath('postOrProcess.py')))
sys.path.append(os.path.dirname(os.path.abspath('ortools_tmp.py')))
sys.path.append(os.path.dirname(os.path.abspath('Param.py')))
sys.path.append(os.path.dirname(os.path.abspath('VarHolder.py')))
sys.path.append(os.path.dirname(os.path.abspath('parse_config_data.py')))

from inputDataExtractor_new_v1 import *
from strategyFlow import *
from outputData_new import *


ds = args["order_date"]
hh = args["hh24"]

# def genVersion():
#     version = ds+datetime.datetime.now().strftime('%H%M%S')
#     calc_time = datetime.datetime.now().strftime('%Y-%m-%d %H:%M:%S')
#     today = datetime.datetime.now().strftime('%Y%m%d')
#     return calc_time,version,today
def genVersion():
    # version = ds+datetime.datetime.now().strftime('%H%M%S')
    version = ds+hh+'0000'
    calc_time = datetime.datetime.now().strftime('%Y-%m-%d %H:%M:%S')
    todayhh = ds+datetime.datetime.now().strftime('%H')
    return calc_time,version,todayhh

calc_time,version,todayhh = genVersion()
today = '20240701'
conf = configparser.ConfigParser()
conf.read('order_conf_test_splitdata.ini', encoding='utf-8')

db_conf = configparser.ConfigParser()
db_conf.read('order_db_conf.ini', encoding='utf-8')

print("准备开始取数")
input_data_extractor = inputDataExtractor(conf,db_conf)
df,df_constraint_condition,status_log = input_data_extractor.getData(ds,version,calc_time)


#每天策略使用的基础数据落表
json_df = df.to_json(orient='records')
json_df = json.loads(json_df)
json_df_list = [[item] for item in json_df]

json_df_constraint_condition = df_constraint_condition.to_json(orient='records')
json_df_constraint_condition = json.loads(json_df_constraint_condition)
json_df_constraint_condition_list = [[item] for item in json_df_constraint_condition]



# 去掉分区删除的操作！
#pt='hi='+todayhh
#table_df = 'alg_prd_dev.dwd_algo_material_recommend_input_data_di' 
#table = o.get_table(table_df)
## table.delete_partition(pt, if_exists=True)  
#o.write_table(table_df, json_df_list, partition=pt, create_partition=True)
#table_df_constraint_condition = 'alg_prd_dev.dwd_algo_material_constraint_condition_di' 
#table = o.get_table(table_df_constraint_condition)
## table.delete_partition(pt, if_exists=True)  
#o.write_table(table_df_constraint_condition, json_df_constraint_condition_list, partition=pt, create_partition=True)
#print("基础数据落表完成")


#如果传入的日期不是今天，就用历史存的基础数据
# if ds != today:
#     #取出历史的数据
#     sql= """SELECT * FROM alg_prd.dwd_algo_material_recommend_input_data_di WHERE hi = {hi}""".format(hi = ds+'13')
#     data_df = []
#     with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
#         for record in reader:
#             field = [record["json_base"]]
#             processed_data = [json.dumps(eval(item)) for item in field]
#             data_df.append(processed_data)
#     new_data_df = []
#     for item in data_df:
#         json_str = item[0]
#         dict_data = json.loads(json_str)
#         new_data_df.append(dict_data)
#     history_df = pd.DataFrame(new_data_df)

#     sql= """SELECT * FROM alg_prd.dwd_algo_material_constraint_condition_di WHERE hi = {hi}""".format(hi = ds+'13')
#     data_df_constraint = []
#     with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
#         for record in reader:
#             field = [record["json_base"]]
#             processed_data = [json.dumps(eval(item)) for item in field]
#             data_df_constraint.append(processed_data)
#     new_data_df_constraint = []
#     for item in data_df_constraint:
#         json_str = item[0]
#         dict_data = json.loads(json_str)
#         new_data_df_constraint.append(dict_data)
#     history_df_constraint_condition = pd.DataFrame(new_data_df_constraint)
#     #对比是否有新产生的字段，如果有，合并到历史数据上
#     history_df = history_df.drop('fc_list', axis=1)
#     #找出新增列
#     extra_columns = [col for col in df.columns if col not in history_df.columns]
#     if len(extra_columns) > 0:
#         extra_columns.append('pos_store_id')
#         extra_columns.append('material_code')
#         extra_columns_df = df[extra_columns]
#         history_df = pd.merge(history_df, extra_columns_df,on=["pos_store_id","material_code"],how = 'left')
#     #替换
#     df = history_df
#     ########################
#     #线下飞线
#     df["fc_list"] = df["fc_list"].fillna("{}")
#     ########################
#     df_constraint_condition = history_df_constraint_condition
#     print("历史数据加载完成")

#判断满足堵塞条件 status_code = 2 时进行堵塞
if status_log["status_code"].tolist()[0] == '2':
    df = 'skip'
    op = outputData(ds,conf)
    op.toTaskLog(status_log,df)
    print("输出堵塞！请及时处理！")
else:
    print("准备开始计算开货数")
    strategyChain = strategyFlow(conf)
    strategyChain.initStrategyModule(ds)
    df = strategyChain.run(df,df_constraint_condition)

    print("开始输出数据")
    #op = outputData(ds,conf)
    #op.output(df,calc_time,version)
    # op.toTaskLog(status_log,df)
    print("输出正常！")

