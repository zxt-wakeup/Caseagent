##@resource_reference{"order_conf_test_splitdata.ini"}
##@resource_reference{"order_db_conf.ini"}
##@resource_reference{"inputData_new.py"}
##@resource_reference{"inputDataExtractor_new.py"}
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
import sys, os
import datetime
from odps import ODPS
from odps import options
import time
from datetime import datetime as dt
import datetime

# 引入资源至工作空间。
sys.path.append(os.path.dirname(os.path.abspath('common.py')))
sys.path.append(os.path.dirname(os.path.abspath('order_conf_test_splitdata.ini')))
sys.path.append(os.path.dirname(os.path.abspath('order_db_conf.ini')))
sys.path.append(os.path.dirname(os.path.abspath('inputData_new.py')))
sys.path.append(os.path.dirname(os.path.abspath('inputDataExtractor_new.py')))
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

from inputDataExtractor_new import *
from strategyFlow import *
from outputData_new import *

ds = args["order_date"]
hh = args["hh24"]
dshh = str(ds) + str(hh)
print('dshh is',dshh)

# def genVersion():
#     version = ds+datetime.datetime.now().strftime('%H%M%S')
#     calc_time = datetime.datetime.now().strftime('%Y-%m-%d %H:%M:%S')
#     today = datetime.datetime.now().strftime('%Y%m%d')
#     return calc_time,version,today
def genVersion():
    # version = ds+datetime.datetime.now().strftime('%H%M%S')
    version = ds + hh + '0000'
    calc_time = datetime.datetime.now().strftime('%Y-%m-%d %H:%M:%S')
    todayhh = ds + datetime.datetime.now().strftime('%H')
    return calc_time, version, todayhh

if hh in ('09','21','22','23'):
    print("该版本跳过")
else:
    calc_time, version, todayhh = genVersion()

    conf = configparser.ConfigParser()
    conf.read('order_conf_test_splitdata.ini', encoding='utf-8')

    db_conf = configparser.ConfigParser()
    db_conf.read('order_db_conf.ini', encoding='utf-8')

    print("准备开始取数")
    print("时间", dt.now())


def get_data(today, todayhh, rn1):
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
             endpoint='https://service.cn-beijing-vpc.maxcompute.aliyun-inc.com/api')  # 官方提供的接口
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
    sql = """
        SELECT * FROM alg_prd.dwd_strategy_inputdata_merge_di where ds={ds} 
        and store_code 
        in (SELECT store_code FROM alg_prd.ads_openstore_store_df WHERE ds = MAX_PT('alg_prd.ads_openstore_store_df') AND rn1 = {rn});
    """.format(ds=ds1, rn=rn1)
    print('feature sql is ', sql)
    # sql = """
    #     SELECT * FROM alg_prd.dwd_strategy_inputdata_merge_di where ds={ds};
    # """.format(ds=ds1,rn=rn1)
    with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
        data = reader.to_pandas()
    all_data = pd.DataFrame(data)
    t3 = time.time()

    print(f'{t2 - t1} and {t3 - t2}')
    print(constrain)
    print(all_data)

    df_base = all_data
    ds = today
    t1 = time.time()

    def f(row):
        json_order_freq = {}
        data_order_freq = json.loads(row["order_freq"])
        order_date_list = data_order_freq["order_date_list"] if "order_date_list" in data_order_freq else []
        row["next_order_date_new"] = ''
        if len(order_date_list) > 0:
            # 取出下一个订货日
            calc_date = datetime.datetime.strptime(ds, "%Y%m%d")
            next_order_date = calc_date + datetime.timedelta(days=90)
            for str_order_date in order_date_list:
                if str_order_date != '':
                    order_date = datetime.datetime.strptime(str_order_date, "%Y%m%d")
                else:
                    order_date = datetime.datetime.strptime('20240101', "%Y%m%d")
                # 早截单的本次订货日为明天
                day = 1 if row["cutoff_flag"] == 1 and row["material_code"] not in ('4034851', '4001923') else 0
                calc_order_date = calc_date + datetime.timedelta(days=day)
                if order_date > calc_order_date and order_date < next_order_date:
                    next_order_date = order_date
            str_next_order_date = datetime.datetime.strftime(next_order_date, "%Y%m%d")
            row["next_order_date"] = str_next_order_date
            row["stock_days"] = 0

        return row

    df_base["order_freq"] = df_base["order_freq"].fillna("{\"no_order_date\":[]}")
    df_base = df_base.apply(f, axis=1)
    df_base['ds'] = ds

    df_base["next_order_date"] = df_base["next_order_date"].fillna(str_deliver_date)

    t3 = time.time()
    print(t3 - t1)
    return df_base, constrain


if hh in ('09','21','22','23'):
    print("该版本跳过")
else:
    # 获取批次号
    rn1 = conf.get(section="category_type", option="type_name")
    print(f'type name is {rn1}')

    print(conf.get('output', 'recommend'))
    conf.set('output', 'recommend', 'alg_prd.ads_material_recommend_num_di')
    print('new output recommend is', conf.get('output', 'recommend'))

    df, df_constraint_condition = get_data(ds, dshh, rn1)
    df.reset_index(drop=True, inplace=True)
    print("取数完成", dt.now())

    # 每天策略使用的基础数据落表
    json_df = df.to_json(orient='records')
    json_df = json.loads(json_df)
    json_df_list = [[item] for item in json_df]

    json_df_constraint_condition = df_constraint_condition.to_json(orient='records')
    json_df_constraint_condition = json.loads(json_df_constraint_condition)
    json_df_constraint_condition_list = [[item] for item in json_df_constraint_condition]
    print("落表完成", dt.now())
    print("数据长度为", len(df))

    pt='hi='+dshh
    print('pt',pt)
    table_df = 'alg_prd.dwd_algo_material_recommend_input_data_di' 
    table = o.get_table(table_df)
    # table.delete_partition(pt, if_exists=True)  
    o.write_table(table_df, json_df_list, partition=pt, create_partition=True)
    table_df_constraint_condition = 'alg_prd.dwd_algo_material_constraint_condition_di' 
    table = o.get_table(table_df_constraint_condition)
    # table.delete_partition(pt, if_exists=True)  
    o.write_table(table_df_constraint_condition, json_df_constraint_condition_list, partition=pt, create_partition=True)
    print("基础数据落表完成")

    print("准备开始计算开货数")
    strategyChain = strategyFlow(conf)
    strategyChain.initStrategyModule(ds)
    df = strategyChain.run(df, df_constraint_condition)

    print("开始输出数据")
    print('new output recommend is', conf.get('output', 'recommend'))

    op = outputData(ds,conf)
    op.output(df,calc_time,version)
    # op.toTaskLog(status_log,df)
    print("输出正常！")
