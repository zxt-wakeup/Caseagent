'''PyODPS 3
请确保不要使用从 MaxCompute下载数据来处理。下载数据操作常包括Table/Instance的open_reader以及 DataFrame的to_pandas方法。 
推荐使用 PyODPS DataFrame（从 MaxCompute 表创建）和MaxCompute SQL来处理数据。
更详细的内容可以参考：https://help.aliyun.com/document_detail/90481.html
'''


import pandas as pd
from odps import ODPS
from odps import options
import requests
import pandas as pd
import json, datetime
import time

import re

def insert1(result: list, partition: str,table:str):
    o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd',
             # 登陆账号
             secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB',
             # 登陆密码
             project='uat',
             # odps上的项目名称
             endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api')  # 官方提供的接口
    table = o.get_table(table)
    # table = o.get_table('alg_prd_dev.src_feishu_extract_material_recommend_check_df')
    table.delete_partition(partition, if_exists=True)
    o.write_table(table, result, partition=partition, create_partition=True)

def replace_pattern(text):
    # 使用正则表达式匹配形如 '{数字}' 的模式
    pattern = r'"\{.*}"'
    # 替换为 '1'
    replaced_text = re.sub(pattern, '1', text)
    return replaced_text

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
year = args['year']
mm = args['month']
dd = args['day']
ds = args['ds']
sql  = f""" SELECT
  key,
  value,
  partition,
  headers,
  offset,
  timestamp,
  ys,
  ms,
  ds,
  hs,
  GET_JSON_OBJECT(value,'$.user.user_unique_id') as mbr_id,
    GET_JSON_OBJECT(value,'$.params') as params,
  GET_JSON_OBJECT(value,'$.datetime') as time1
 FROM udi.src_emr_events_di
 WHERE ys = {year}
 AND ms = {mm}
 AND ds = {dd}
 AND  GET_JSON_OBJECT(value,'$.event_name')='xcx_new_products_click'"""
print(sql)
data = fetch(sql)
#%%
data.columns = ['key', 'value', 'partition', 'headers', 'offset', 'timestamp', 'ys',
       'ms', 'ds', 'hs', 'mbr_id', 'params', 'time1']
# %%
import json
e = 0
data['dish_id'] = None
data['dish_name'] = None
for j in range(data.shape[0]):
    i = data.loc[j, 'params']
    i = i.replace('\\', '')
    # i = json.loads(i)
    try:
        i = eval(i)
    except:
        try:
            i = replace_pattern(i)
            i = eval(i)
        except:
            print(f'执行错误{j}')
            print(f'执行错误{i}')
            print(data.loc[j, 'ms'])
            print(data.loc[j, 'ds'])
            print(data.loc[j, 'hs'])
            print(data.loc[j, 'key'])
            print(data.loc[j, 'value'])

            e += 1
            continue 
    print(f'{j} 成功')
    dish_id = i.get('dish_id', None)
    dish_name = i.get('dish_name', None)
    data.loc[j, 'dish_id'] = dish_id
    data.loc[j, 'dish_name'] = dish_name
print(f'失败总数为{e}')
#%%
print(data)

data = data[['ys', 'ms', 'ds', 'hs', 'mbr_id', 'dish_id', 'dish_name']]

list1 = data.values.tolist()
import time
t1 = time.time()
insert1(list1, f'ds={ds}', table='alg_prd.market_of_new_dish_base_data')
print(f'insert cost {time.time() - t1}')