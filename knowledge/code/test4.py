from odps import options
from odps import ODPS
import datetime
options.verbose = True  # 在 dataworks pyodps3 里已经设置，所以不需要前两行代码
o = ODPS(access_id='LTAI5tSqfbv1qUyWkgFoTkkt', #登陆账号
secret_access_key='nY3XgkThPEjVdsWQLMy8y42a8p9XQA', #登陆密码
project='uat', #odps上的项目名称
endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api') #官方提供的接口

client = o.create_mars_cluster(1, 8, 32, min_worker_num=1)
df = o.to_mars_dataframe('xsblyc_temp').execute()
print(type(df))
print(df.shape[0])
df.columns = ["store_code", "city", "province", "type", "dish", "standard", "wk", "ds", "qty"]
df["qty"] = df["qty"].astype("int")
df["dish"] = df["dish"] + "-" + df["standard"]
dic_store = {}
dic_city = {}
dic_type = {}
dic_dish = {}
dic_province = {}

l = list(df["store_code"].unique())  # 重定向 将门店编码重新生成
for i in range(len(l)):
    dic_store[l[i]] = i
print('标识2',datetime.datetime.now())