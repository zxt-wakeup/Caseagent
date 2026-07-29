from odps import ODPS
from odps.df import DataFrame
o = ODPS(access_id='LTAI5tSqfbv1qUyWkgFoTkkt', #登陆账号
secret_access_key='nY3XgkThPEjVdsWQLMy8y42a8p9XQA', #登陆密码
project='uat', #odps上的项目名称
endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api') #官方提供的接口
df = DataFrame(o.get_table('xsblyc_temp'))
# print(df.head(100))
df.columns = ["store_code", "city", "province", "type", "dish", "standard", "wk", "ds", "qty"]
df["qty"] = df["qty"].astype("int")
df["dish"] = df["dish"] + "-" + df["standard"]
dic_store = {}
dic_city = {}
dic_type = {}
dic_dish = {}
dic_province = {}
# fea = open("fea_dic.txt", "w")
l = list(df["store_code"].unique())  # 重定向 将门店编码重新生成
# print(l)
for i in range(len(l)):
    dic_store[l[i]] = i
    # fea.write("store\t" + l[i] + "\t" + str(i) + "\n")

l = list(df["city"].unique())  # 重定向 将城市编码重新生成
for i in range(len(l)):
    dic_city[l[i]] = i
    # fea.write("city\t" + l[i] + "\t" + str(i) + "\n")

l = list(df["type"].unique())  # 重定向 将菜品小类编码重新生成
for i in range(len(l)):
    dic_type[l[i]] = i
    # fea.write("type\t" + l[i] + "\t" + str(i) + "\n")

l = list(df["dish"].unique())  # 重定向 将城市等级重新生成
for i in range(len(l)):
    dic_dish[l[i]] = i
    # fea.write("dish\t" + l[i] + "\t" + str(i) + "\n")

l = list(df["province"].unique())  # 重定向 将省份id编码重新生成
for i in range(len(l)):
    dic_province[l[i]] = i
    # fea.write("province\t" + l[i] + "\t" + str(i) + "\n")
print('标识2',datetime.datetime.now())