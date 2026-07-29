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

import time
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
dshh = args["todayhh"]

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

def get_data(today,todayhh,rn1):
    t1 = time.time()
    calc_date = datetime.datetime.strptime(today, "%Y%m%d")
    # 默认预计交货日期，明天
    deliver_date = calc_date + datetime.timedelta(days=1)
    str_deliver_date = datetime.datetime.strftime(deliver_date, "%Y%m%d")

    o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd',
            # 登陆账号                                                                        
            secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB',
            # 登陆密码                                                          
            project='uat',
            # odps上的项目名称                                                                                       
            endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api')  # 官方提供的接口  
    table = 'udi.src_chain_scm_prediction_rule_df'
    # 获取取数表
    data = []
    sql = """
        select 
        pr.id,
        pr.name, -- 约束名称
        pr.type,   --约束类型code
        pr.unit,  --约束单位code
        pr.supplier, --供应商
        pr.area, --区域列表
        pr.shop, --门店列表
        pr.category, --物料分类列表
        pr.temperature_range, --温区列表
        pr.material, --物料列表
        pr.exclude_material, --物料黑名单
        pr.params, --约束参数
        pr.condition_text, --约束条件
        pr.condition_value,  --约束值
        pr.priority,  --优先级
        pr.shop_split
        ,pr.material_split,pr.create_time,pr.effect_time,pr.expiration_time,pr.dr
        from {table} pr
        WHERE 
        ds = MAX_PT ('{table}')
        and dr='N'
    """.format(table=table)
    print(sql)
    with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
        data = reader.to_pandas()
    constrain = pd.DataFrame(data)
    t2 = time.time()

    ds1 = todayhh
    data = []
    # sql = """
    #     SELECT * FROM alg_prd.dwd_strategy_inputdata_merge_di where ds={ds} 
    #     and store_code 
    #     in (SELECT store_code FROM alg_prd.ads_openstore_store_df WHERE ds = MAX_PT('alg_prd.ads_openstore_store_df') AND rn1 = {rn});
    # """.format(ds=ds1,rn=rn1)
    sql = """
        SELECT * FROM alg_prd.dwd_strategy_inputdata_merge_di where ds={ds} and store_code='113228';
    """.format(ds=ds1,rn=rn1)
    with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
        data = reader.to_pandas()
    all_data = pd.DataFrame(data)
    t3 = time.time()
    print (sql)