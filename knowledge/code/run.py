##@resource_reference{"order_conf.ini"}
##@resource_reference{"order_db_conf.ini"}
##@resource_reference{"inputData.py"}
##@resource_reference{"inputDataExtractor.py"}
##@resource_reference{"deduct.py"}
##@resource_reference{"targetInventory.py"}
##@resource_reference{"beginningInventory.py"}
##@resource_reference{"common.py"}
##@resource_reference{"spec.py"}
##@resource_reference{"strategyFlow.py"}
##@resource_reference{"strategyBase.py"}
##@resource_reference{"outputData.py"}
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
from datetime import datetime as dt

#引入资源至工作空间。
sys.path.append(os.path.dirname(os.path.abspath('common.py'))) 
sys.path.append(os.path.dirname(os.path.abspath('order_conf.ini'))) 
sys.path.append(os.path.dirname(os.path.abspath('order_db_conf.ini')))
sys.path.append(os.path.dirname(os.path.abspath('inputData.py')))
sys.path.append(os.path.dirname(os.path.abspath('inputDataExtractor.py')))
sys.path.append(os.path.dirname(os.path.abspath('deduct.py')))
sys.path.append(os.path.dirname(os.path.abspath('targetInventory.py')))
sys.path.append(os.path.dirname(os.path.abspath('beginningInventory.py')))
sys.path.append(os.path.dirname(os.path.abspath('spec.py')))
sys.path.append(os.path.dirname(os.path.abspath('strategyFlow.py')))
sys.path.append(os.path.dirname(os.path.abspath('strategyBase.py')))
sys.path.append(os.path.dirname(os.path.abspath('outputData.py')))
sys.path.append(os.path.dirname(os.path.abspath('strategyRoute.py')))
sys.path.append(os.path.dirname(os.path.abspath('safeInventory.py')))
sys.path.append(os.path.dirname(os.path.abspath('postProcess.py')))
sys.path.append(os.path.dirname(os.path.abspath('hood.py')))
sys.path.append(os.path.dirname(os.path.abspath('postOrProcess.py')))
sys.path.append(os.path.dirname(os.path.abspath('ortools_tmp.py')))
sys.path.append(os.path.dirname(os.path.abspath('Param.py')))
sys.path.append(os.path.dirname(os.path.abspath('VarHolder.py')))
sys.path.append(os.path.dirname(os.path.abspath('parse_config_data.py')))


from inputDataExtractor import *
from strategyFlow import *
from outputData import *

ds = args["order_date"]

def genVersion():
    version = ds+datetime.datetime.now().strftime('%H%M%S')
    calc_time = datetime.datetime.now().strftime('%Y-%m-%d %H:%M:%S')
    todayhh = ds+datetime.datetime.now().strftime('%H')
    return calc_time,version,todayhh

calc_time,version,todayhh = genVersion()
conf = configparser.ConfigParser()
conf.read('order_conf.ini', encoding='utf-8')

db_conf = configparser.ConfigParser()
db_conf.read('order_db_conf.ini', encoding='utf-8')

print("准备开始取数")
print("时间",dt.now())
input_data_extractor = inputDataExtractor(conf,db_conf)
df,df_constraint_condition,status_log = input_data_extractor.getData(ds,version,calc_time)
print("取数完成",dt.now())

#每天策略使用的基础数据落表
# json_df = df.to_json(orient='records')
# json_df = json.loads(json_df)
# json_df_list = [[item] for item in json_df]

# json_df_constraint_condition = df_constraint_condition.to_json(orient='records')
# json_df_constraint_condition = json.loads(json_df_constraint_condition)
# json_df_constraint_condition_list = [[item] for item in json_df_constraint_condition]
# print("落表完成",dt.now())
# print("数据长度为",len(df))

# pt='hi='+todayhh
# table_df = 'alg_prd_dev.dwd_algo_material_recommend_input_data_di' 
# table = o.get_table(table_df)
# table.delete_partition(pt, if_exists=True)  
# o.write_table(table_df, json_df_list, partition=pt, create_partition=True)
# table_df_constraint_condition = 'alg_prd_dev.dwd_algo_material_constraint_condition_di' 
# table = o.get_table(table_df_constraint_condition)
# table.delete_partition(pt, if_exists=True)  
# o.write_table(table_df_constraint_condition, json_df_constraint_condition_list, partition=pt, create_partition=True)
# print("基础数据落表完成")

#判断满足堵塞条件 status_code = 2 时进行堵塞
df.pop('proportion')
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
    # op = outputData(ds,conf)
    # op.output(df,calc_time,version)
    # op.toTaskLog(status_log,df)
    print("输出正常！")