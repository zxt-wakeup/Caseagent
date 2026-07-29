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
             project='alg_prd',
             # odps上的项目名称
             endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api')  # 官方提供的接口
    # table = self.conf.get(section="input_table", option="history_recommend")
    # 获取取数表
    data = []
    with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
        data = reader.to_pandas()
    get_df = pd.DataFrame(data)
    return get_df
    

data = fetch("""SELECT *
from alg_prd.ads_algo_material_recommend_check_df
where ds='2025061211' limit 1""")

column1 = data.columns
for j in column1:

    sql = f"""SELECT {j}
from alg_prd.ads_algo_material_recommend_check_df
where ds='2025061211' and {j}=''  limit 100 """
    d = fetch(sql)
    if len(d)!=0:
        print(f'name is {j} {d}')
