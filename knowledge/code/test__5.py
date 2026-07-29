import argparse
from odps import ODPS
from odps import options
import pandas as pd
import datetime
from dateutil.relativedelta import relativedelta
from lightgbm.sklearn import LGBMRegressor
import joblib
import time

options.tunnel.use_instance_tunnel = True
options.tunnel.limit_instance_tunnel = False

# 链接odps
o = ODPS(access_id='LTAI5tSqfbv1qUyWkgFoTkkt',
         # 登陆账号
         secret_access_key='nY3XgkThPEjVdsWQLMy8y42a8p9XQA',
         # 登陆密码
         project='uat',
         # odps上的项目名称
         endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api')  # 官方提供的接口


# 获取参数
def parse_args():
    # 解析给到脚本的arguments.
    parser = argparse.ArgumentParser(description="PythonV2 component script example.")

    parser.add_argument("--input1", type=str, default=None, help="Component input port 1.")
    parser.add_argument("--input2", type=str, default=None, help="Component input port 2.")
    parser.add_argument("--input3", type=str, default=None, help="Component input port 3.")
    parser.add_argument("--input4", type=str, default=None, help="Component input port 4.")

    parser.add_argument("--output1", type=str, default=None, help="Output OSS port 1.")
    parser.add_argument("--output2", type=str, default=None, help="Output OSS port 2.")
    parser.add_argument("--output3", type=str, default=None, help="Output MaxComputeTable 1.")
    parser.add_argument("--output4", type=str, default=None, help="Output MaxComputeTable 2.")
    parser.add_argument("--bizdate", required=False, help='bizdate')

    args, _ = parser.parse_known_args()
    return args


args = parse_args()
bizdate = '20220828'
format_date = datetime.datetime.strptime(bizdate, '%Y%m%d')
last_45_days = datetime.datetime.strftime(format_date + relativedelta(days=(-45 + 1)), '%Y%m%d')
last_30_days = datetime.datetime.strftime(format_date + relativedelta(days=(-30 + 1)), '%Y%m%d')
last_2_days = datetime.datetime.strftime(format_date + relativedelta(days=(-2 + 1)), '%Y%m%d')
last_15_days = datetime.datetime.strftime(format_date + relativedelta(days=(-15 + 1)), '%Y%m%d')
print(bizdate)
print(last_45_days)
print(last_30_days)
print(last_2_days)
print(last_15_days)

# 获取基础数据
sql = '''
        SELECT 
            store_code
            ,area_city_id
            ,CASE WHEN area_level = '一线城市' THEN 'a'
			     WHEN area_level = '新一线城市' THEN 'b'
			     WHEN area_level = '二线城市' THEN 'c'
			     WHEN area_level = '三线城市' THEN 'd'
			     WHEN area_level = '四线城市' THEN 'e'
			     WHEN area_level = '五线城市' THEN 'f'
		    ELSE 0 END AS area_level
            ,pro_id
            ,is_mj
            ,day_of_week
            ,CASE WHEN time_region = '08:00-13:59' THEN 't1'
			     WHEN time_region = '14:00-16:59' THEN 't2'
			     WHEN time_region = '17:00-21:59' THEN 't3'
			     WHEN time_region = '22:00-(次)07:59' THEN 't4'
			ELSE time_region END AS time_region
            ,busi_date
            ,dish_type_children_code
            ,saleQuantity
        FROM alg_prd.ods_forecast_region_dish_classify_basedata_di
        where ds >= ''' + last_45_days + \
        '''
        order by 
            store_code,dish_type_children_code,time_region,busi_date
        '''
reader = o.execute_sql(sql).open_reader()
data = []
for record in reader:
    data.append([record[i] for i in range(len(record))])
basedata_df = pd.DataFrame(data)
# basedata_df.to_csv("region_dish_classify.csv")
basedata_df.columns = ['store_code', 'area_city_id', 'area_level', 'pro_id', 'mj', 'day_of_week', 'time_region', 'busi_date',
              'type', 'saleQuantity']
# time.sleep(60)
print("getdata success")

basedata_df["saleQuantity"] = basedata_df["saleQuantity"].astype("int")
print('标记1')

def ds_fe(x):
    for i in range(1, 15):  # 延后 原1 现2 原1 现3 ......原1 现15
        x["lag" + str(i)] = x["saleQuantity"].shift(i)
    columns_lag3 = ["lag1", "lag2", "lag3"]
    columns_lag10 = ["lag8", "lag9", "lag10"]
    columns_lag7 = ["lag1", "lag2", "lag3", "lag4", "lag5", "lag6", "lag7"]
    columns_lag14 = ["lag8", "lag9", "lag10", "lag11", "lag12", "lag13", "lag14"]
    x["trend1"] = x["lag1"] / x["lag8"] if x["lag8"] is not None else 1.0  # 第1天延后8天与第8天相除
    # print(x["lag1"]/x["lag8"])
    # print(x["trend1"])
    x["sum3"] = x[columns_lag3].apply(lambda x: x.sum(), axis=1)  # 求和 1 2 3
    x["sum7"] = x[columns_lag7].apply(lambda x: x.sum(), axis=1)  # 求和 1-7
    x["sum10"] = x[columns_lag10].apply(lambda x: x.sum(), axis=1)  # 求和 8 9 10
    x["sum14"] = x[columns_lag14].apply(lambda x: x.sum(), axis=1)  # 求和8-14
    x["trend3"] = x["sum3"] / x["sum10"]  # 求和 1 2 3 / #求和 8 9 10
    x["trend7"] = x["sum7"] / x["sum14"]  # 求和 1-7 / #求和8-14 上周/本周
    x["period"] = x["lag7"] / x["sum7"]  # 延后7天/求和1-7
    return x


shift_df = basedata_df.groupby(["store_code", "type", "time_region"]).apply(lambda x: ds_fe(x))  # 按照门店编码和菜品类型排序
shift_df = shift_df[shift_df["busi_date"] >= last_30_days]
print('标记2')
dic_store = {}
dic_city = {}
dic_type = {}
dic_level = {}
dic_province = {}
dic_region = {}
print(dic_store)
print(dic_city)
print(dic_type)
print(dic_level)
print(dic_province)
print(dic_region)

# fea = open("fea_dic.txt", "w")
l = list(shift_df["store_code"].unique())  # 重定向 将门店编码重新生成
for i in range(len(l)):
    dic_store[l[i]] = i
    # fea.write("store\t" + l[i] + "\t" + str(i) + "\n")

l = list(shift_df["area_city_id"].unique())  # 重定向 将门店编码重新生成
for i in range(len(l)):
    dic_city[l[i]] = i
    # fea.write("area_city_id\t" + l[i] + "\t" + str(i) + "\n")

l = list(shift_df["area_level"].unique())  # 重定向 将门店编码重新生成
for i in range(len(l)):
    dic_level[l[i]] = i
    # fea.write("area_level\t" + l[i] + "\t" + str(i) + "\n")

l = list(shift_df["pro_id"].unique())  # 重定向 将门店编码重新生成
for i in range(len(l)):
    dic_province[l[i]] = i
    # fea.write("pro_id\t" + l[i] + "\t" + str(i) + "\n")

l = list(shift_df["type"].unique())  # 重定向 将门店编码重新生成
for i in range(len(l)):
    dic_type[l[i]] = i
    # fea.write("type\t" + l[i] + "\t" + str(i) + "\n")

l = list(shift_df["time_region"].unique())  # 重定向 将门店编码重新生成
for i in range(len(l)):
    dic_region[l[i]] = i
    # fea.write("time_region\t" + l[i] + "\t" + str(i) + "\n")
print('标记3')
shift_df["store_code"] = shift_df["store_code"].apply(lambda x: dic_store[x])
shift_df["area_city_id"] = shift_df["area_city_id"].apply(lambda x: dic_city[x])
shift_df["area_level"] = shift_df["area_level"].apply(lambda x: dic_level[x])
shift_df["pro_id"] = shift_df["pro_id"].apply(lambda x: dic_province[x])
shift_df["type"] = shift_df["type"].apply(lambda x: dic_type[x])
shift_df["time_region"] = shift_df["time_region"].apply(lambda x: dic_region[x])
print('标记4')
shift_df = shift_df[
    ["store_code", "area_city_id", "area_level", "pro_id", "mj", "day_of_week", "time_region", "busi_date", "type",
     "saleQuantity", "lag1", "lag7", "lag8", "sum3", "sum7", "sum10", "sum14", "trend1", "trend3", "trend7",
     "period"]]
# shift_df.to_csv("train_data_final.csv")
# time.sleep(60)
print("shift success")

shift_df["busi_date"] = shift_df["busi_date"].astype("int")
shift_df["mj"] = shift_df["mj"].astype("int")
shift_df["day_of_week"] = shift_df["day_of_week"].astype("int")
df_train = shift_df[shift_df["busi_date"] <= int(last_2_days)].sample(frac=1).reset_index(drop=True)
df_test = shift_df[shift_df["busi_date"] == int(bizdate)]
print('标记5')
X_train = df_train[
    ["store_code", "area_city_id", "area_level", "pro_id", "mj", "day_of_week", "time_region", "type",
     "lag1", "lag7", "lag8", "sum3", "sum7", "sum10", "sum14", "trend1", "trend3", "trend7", "period"]]
y_train = list(df_train["saleQuantity"])
X_test = df_test[
    ["store_code", "area_city_id", "area_level", "pro_id", "mj", "day_of_week", "time_region", "type",
     "lag1", "lag7", "lag8", "sum3", "sum7", "sum10", "sum14", "trend1", "trend3", "trend7", "period"]]
y_test = list(df_test["saleQuantity"])

early_stopping_rounds = 1000
eval_metric = 'mse'
lgb_model = LGBMRegressor(boosting_type='gbdt',
                          objective='regression',
                          n_estimators=5000,
                          feature_fraction=0.8,
                          bagging_fraction=0.8,
                          learning_rate=0.01,
                          max_depth=7,
                          num_leaves=2 ** 10 - 1,
                          reg_alpha=0.01,
                          reg_lambda=0.01,
                          n_jobs=15,
                          metric='mse')
lgb_model.fit(X_train,
              y_train,
              verbose=200,
              early_stopping_rounds=early_stopping_rounds,
              eval_set=[(X_train, y_train), (X_test, y_test)],
              categorical_feature=["store_code", "time_region", "type"],
              eval_metric=eval_metric
              )
# joblib.dump(lgb_model, 'type_model.pkl')
lgb_model.n_estimators = lgb_model.best_iteration_
print("success model")

y_pred = lgb_model.predict(X_test)
print(y_pred)
n = 0.0
m = 0.0
cnt = len(y_pred)
for i in range(cnt):
    if y_test[i] > 0:
        n += abs(y_test[i] - y_pred[i])
        m += y_test[i]
        # print(y_test[i], y_pred[i])
print(n / m)
print("success test")

basedata_df["saleQuantity"] = basedata_df["saleQuantity"].astype("int")
basedata_df["busi_date"] = basedata_df["busi_date"].astype("int")
basedata_df["mj"] = basedata_df["mj"].astype("int")
basedata_df["day_of_week"] = basedata_df["day_of_week"].astype("int")
# df = df[(df["store_code"]=="100644")&(df["type"]=="主食类")]
# df = df[(df["busi_date"]>=int(last_15_days)) & (df["busi_date"]<=int(bizdate))&(df["store_code"]=='100644')]
basedata_df = basedata_df[(basedata_df["busi_date"] >= int(last_15_days)) & (basedata_df["busi_date"] <= int(bizdate))]
print('标记6')

# dic_store = {}
# dic_city = {}
# dic_type = {}
# dic_level = {}
# dic_province = {}
# dic_region = {}
# fea = open("fea_dic.txt", "r")
#
# for line in fea:
#     v = line[:-1].split("\t")
#     if v[0] == "store":
#         dic_store[v[1]] = int(v[2])
#     elif v[0] == "area_city_id":
#         dic_city[v[1]] = int(v[2])
#     elif v[0] == "type":
#         dic_type[v[1]] = int(v[2])
#     elif v[0] == "area_level":
#         dic_level[v[1]] = int(v[2])
#     elif v[0] == "type":
#         dic_level[v[1]] = int(v[2])
#     elif v[0] == "pro_id":
#         dic_province[v[1]] = int(v[2])
#     elif v[0] == "time_region":
#         dic_region[v[1]] = int(v[2])
# print(dic_store)

basedata_df["store_code"] = basedata_df["store_code"].apply(lambda x: dic_store[x])
basedata_df["area_city_id"] = basedata_df["area_city_id"].apply(lambda x: dic_city[x])
basedata_df["type"] = basedata_df["type"].apply(lambda x: dic_type[x])
basedata_df["area_level"] = basedata_df["area_level"].apply(lambda x: dic_level[x])
basedata_df["pro_id"] = basedata_df["pro_id"].apply(lambda x: dic_province[x])
basedata_df["time_region"] = basedata_df["time_region"].apply(lambda x: dic_region[x])

df_new = basedata_df.copy()
print('标记7')

# lgb_model = joblib.load('type_model.pkl')

for i in range(7):
    max_pt = max(df_new["busi_date"])
    new_1d_vl = df_new.loc[
        df_new['busi_date'] == max_pt, ['store_code', 'area_city_id', 'area_level', 'pro_id', 'mj', 'day_of_week',
                                        'time_region', 'busi_date', 'type', 'saleQuantity']]
    # 获取t+1
    # 替换 日期 预测值转为0 周第几天
    pred_date = str(datetime.datetime.strptime(str(max_pt), '%Y%m%d') + datetime.timedelta(days=1))[0:10].replace('-',
                                                                                                                  '')
    # print(pred_date)
    new_1d_vl["busi_date"] = int(pred_date)
    new_1d_vl["saleQuantity"] = 0
    new_1d_vl["day_of_week"] = new_1d_vl["day_of_week"].apply(lambda x: int(x) % 7 + 1)
    df_new = df_new.append(new_1d_vl, ignore_index=True)
    df_pred = df_new.groupby(["store_code", "type", "time_region"]).apply(lambda x: ds_fe(x)).copy()
    X_pred = df_pred[df_pred["busi_date"] == int(pred_date)][
        ["store_code", "area_city_id", "area_level", "pro_id", "mj", "day_of_week", 'time_region', "type", "lag1",
         "lag7", "lag8", "sum3", "sum7", "sum10", "sum14", "trend1", "trend3", "trend7", "period"]]
    y_pred = lgb_model.predict(X_pred)
    df_new.loc[df_new["busi_date"] == int(pred_date), "saleQuantity"] = y_pred

rev_dic_store = {}
rev_dic_city = {}
rev_dic_type = {}
rev_dic_level = {}
rev_dic_province = {}
rev_dic_region = {}

for key, val in dic_store.items():
    rev_dic_store[val] = key
for key, val in dic_city.items():
    rev_dic_city[val] = key
for key, val in dic_type.items():
    rev_dic_type[val] = key
for key, val in dic_level.items():
    rev_dic_level[val] = key
for key, val in dic_province.items():
    rev_dic_province[val] = key
for key, val in dic_region.items():
    rev_dic_region[val] = key

# fea = open("fea_dic.txt", "r")
print('标记8')

# for line in fea:
#     v = line[:-1].split("\t")
#     if v[0] == "store":
#         rev_dic_store[int(v[2])] = v[1]
#     elif v[0] == "area_city_id":
#         rev_dic_city[int(v[2])] = v[1]
#     elif v[0] == "type":
#         rev_dic_type[int(v[2])] = v[1]
#     elif v[0] == "area_level":
#         rev_dic_level[int(v[2])] = v[1]
#     elif v[0] == "pro_id":
#         rev_dic_province[int(v[2])] = v[1]
#     elif v[0] == "time_region":
#         rev_dic_region[int(v[2])] = v[1]
# print(rev_dic_store)

df_new["store_code"] = df_new["store_code"].apply(lambda x: rev_dic_store[x])
df_new["area_city_id"] = df_new["area_city_id"].apply(lambda x: rev_dic_city[x])
df_new["type"] = df_new["type"].apply(lambda x: rev_dic_type[x])
df_new["area_level"] = df_new["area_level"].apply(lambda x: rev_dic_level[x])
df_new["pro_id"] = df_new["pro_id"].apply(lambda x: rev_dic_province[x])
df_new["time_region"] = df_new["time_region"].apply(lambda x: rev_dic_region[x])
df_new = df_new[(df_new['busi_date'] > int(bizdate))]

# df_new.to_csv('temp03.csv')

df_new = df_new[['store_code', 'busi_date', 'time_region', 'type', 'saleQuantity']]
df_new['calc_log'] = ''
df_new['version'] = ''
df_new['etl_time'] = datetime.datetime.now()

data_list = [list(i) for i in df_new.values]
tobj = o.get_table('dwd_forecast_region_dish_classify_model_di', project='alg_prd')
part = "ds='" + bizdate + "',source='lgbm'"
print(part)
if tobj.exist_partition(part):
    tobj.delete_partition(part)
with tobj.open_writer(partition=part, create_partition=True) as writer:
    writer.write(data_list)
print("-----------odps insert success------------")