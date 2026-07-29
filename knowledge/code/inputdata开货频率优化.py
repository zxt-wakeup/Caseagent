from datetime import  timedelta
import datetime
import json
import pandas as pd
import time
from odps import ODPS
from odps import options
import requests
import pandas as pd
import json, datetime
import time



def fetch(sql):
    o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd',
             # 登陆账号
             secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB',
             # 登陆密码
             project='uat',
             # odps上的项目名称
             endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api')  # 官方提供的接口
    # table = self.conf.get(section="input_table", option="history_recommend")
    # 获取取数表
    data = []
    with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
        data = reader.to_pandas()
    get_df = pd.DataFrame(data)
    return get_df

def deal1(df):
    # 预计算未来90天日期（提前计算避免重复生成）
    base_date = datetime.datetime.strptime(ds, "%Y%m%d")
    future_dates = set(
        (base_date + timedelta(days=i)).strftime("%Y%m%d")
        for i in range(90)  # 使用生成器表达式替代循环
    )

    def tmp(x):
        order_date_list = json.loads(x["order_date"])
        no_order_date = list(future_dates-set(order_date_list))
        data = {"no_order_date":no_order_date}
        data["order_date_list"] = order_date_list
        rslt = json.dumps(data)
        return rslt

    df["order_freq"] = df.apply(tmp,axis=1)

    return df



def deal(df):
    def tmp(x):
        order_date_list = json.loads(x["order_date"])
        no_order_date = []
        for i in range(0,90):
            calc_date = datetime.datetime.strptime(ds, "%Y%m%d")
            tmp_biz_date = calc_date + datetime.timedelta(days=i)
            str_tmp_biz_date = datetime.datetime.strftime(tmp_biz_date, "%Y%m%d")
            if str_tmp_biz_date not in order_date_list and str_tmp_biz_date not in no_order_date :
                no_order_date.append(str_tmp_biz_date)
        data = {"no_order_date":no_order_date}
        data["order_date_list"] = order_date_list
        rslt = json.dumps(data)
        return rslt

    df["order_freq"] = df.apply(tmp,axis=1)
    return df
ds = '20250225'
data = fetch("""select  order_date from alg_prd.ads_scm_order_freq_conf_df where hs = '2025022518' """)
t1 = time.time()
data1 = deal(data)
t2 = time.time()
data2 = deal1(data)
t3 = time.time()
print(t2-t1,t3-t2)
print((data2['order_freq'] == data1['order_freq']).sum())