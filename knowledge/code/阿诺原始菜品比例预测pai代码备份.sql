import argparse
from odps import ODPS
from odps import options
import pandas as pd
import datetime
from dateutil.relativedelta import relativedelta
from lightgbm.sklearn import LGBMRegressor
import joblib
options.tunnel.use_instance_tunnel = True
options.tunnel.limit_instance_tunnel = False

# 链接odps
o = ODPS(access_id='LTAI5tSqfbv1qUyWkgFoTkkt',
         secret_access_key='nY3XgkThPEjVdsWQLMy8y42a8p9XQA',
         project='uat',
         endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api')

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
bizdate = args.bizdate
# bizdate = '20221027'

format_date = datetime.datetime.strptime(bizdate, '%Y%m%d')
last_45_days = datetime.datetime.strftime(format_date + relativedelta(days=(-45 + 1)), '%Y%m%d')
last_30_days = datetime.datetime.strftime(format_date + relativedelta(days=(-30 + 1)), '%Y%m%d')
last_2_days = datetime.datetime.strftime(format_date + relativedelta(days=(-2 + 1)), '%Y%m%d')
last_15_days = datetime.datetime.strftime(format_date + relativedelta(days=(-15 + 1)), '%Y%m%d')
cur_day = (datetime.datetime.strftime(format_date + relativedelta(days=1),'%Y%m%d'))
print('bizdate:'+ bizdate)
print('last_45_days:'+ last_45_days)
print('last_30_days:'+ last_30_days)
print('last_2_days:'+ last_2_days)
print('last_15_days:'+ last_15_days)

sql = """
SELECT 
    store_code,
    area_city_id,
    pro_id,
    day_of_week,
    dish_unicode as dish,
    dish_type_children_code,
    sale_quantity,
    ds
FROM alg_prd.ods_forecast_dish_sale_ratio_basedata_fix_di
WHERE ds >= """ + last_45_days + """
and ds <= """ + bizdate + """
and area_city_id not in ('820000','710000','810000')
order by store_code,ds,dish
"""
# 该任务只预测大陆门店
# AND store_code='107515'
# AND store_code='111533'
# and dish_type_children_code = '0901'
print(sql)
reader = o.execute_sql(sql).open_reader()
data = []
for record in reader:
    data.append([record[i] for i in range(len(record))])
df_basedata = pd.DataFrame(data)
print('flag-1',datetime.datetime.now())
df_basedata.columns = ["store_code", "city", "province", "wk", "dish", "type", "qty", "ds"]
df_basedata["qty"] = df_basedata["qty"].astype("int")
df_basedata["dish"] = df_basedata["dish"].astype("str")
df_basedata["city"] = df_basedata["city"].astype("str")
df_basedata["province"] = df_basedata["province"].astype("str")

dic_store = {}
dic_city = {}
dic_type = {}
dic_dish = {}
dic_province = {}
fea = open("fea_dic.txt", "w")
l = list(df_basedata["store_code"].unique())  # 重定向 将门店编码重新生成
for i in range(len(l)):
    dic_store[l[i]] = i
    fea.write("store\t" + l[i] + "\t" + str(i) + "\n")

l = list(df_basedata["city"].unique())  # 重定向 将城市编码重新生成
for i in range(len(l)):
    dic_city[l[i]] = i
    fea.write("city\t" + l[i] + "\t" + str(i) + "\n")

l = list(df_basedata["type"].unique())  # 重定向 将菜品小类编码重新生成
for i in range(len(l)):
    dic_type[l[i]] = i
    fea.write("type\t" + l[i] + "\t" + str(i) + "\n")

l = list(df_basedata["dish"].unique())  # 重定向
for i in range(len(l)):
    dic_dish[l[i]] = i
    fea.write("dish\t" + l[i] + "\t" + str(i) + "\n")

l = list(df_basedata["province"].unique())  # 重定向 将省份id编码重新生成
for i in range(len(l)):
    dic_province[l[i]] = i
    fea.write("province\t" + l[i] + "\t" + str(i) + "\n")

df_basedata["store_code"] = df_basedata["store_code"].apply(lambda x: dic_store[x])
df_basedata["city"] = df_basedata["city"].apply(lambda x: dic_city[x])
df_basedata["type"] = df_basedata["type"].apply(lambda x: dic_type[x])
df_basedata["dish"] = df_basedata["dish"].apply(lambda x: dic_dish[x])
df_basedata["province"] = df_basedata["province"].apply(lambda x: dic_province[x])

print('flag-2',datetime.datetime.now())

df_tmp = df_basedata.groupby(["ds", "store_code", "type"])["qty"].sum().reset_index()
df_tmp.columns = ["ds", "store_code", "type", "sum"]
df_prop = pd.merge(df_basedata, df_tmp, on=["ds", "store_code", "type"])
df_prop["prop"] = df_prop["qty"] / df_prop["sum"]

df_prop = df_prop[["store_code", "city", "province", "type", "dish", "wk", "ds", "prop"]]

print('flag-3', datetime.datetime.now())

df_prop["wk"] = df_prop["wk"].astype("int")
df_train = df_prop[df_prop["ds"] <= last_2_days].sample(frac=1).reset_index(drop=True)
df_test = df_prop[df_prop["ds"] == bizdate]

X_train = df_train[["store_code", "city", "province", "type", "dish", "wk"]]
y_train = list(df_train["prop"])
X_test = df_test[["store_code", "city", "province", "type", "dish", "wk"]]
y_test = list(df_test["prop"])

early_stopping_rounds = 12000
eval_metric = 'mse'
lgb_model = LGBMRegressor(boosting_type='gbdt',
                          objective='regression',
                          n_estimators=10000,
                          feature_fraction=0.8,
                          bagging_fraction=0.8,
                          learning_rate=0.01,
                          max_depth=7,
                          num_leaves=2 ** 10 - 1,
                          reg_alpha=0.01,
                          reg_lambda=0.01,
                          n_jobs=15,
                          metric='mse')
lgb_model.fit(X_train, y_train, verbose=200,
              early_stopping_rounds=early_stopping_rounds,
              eval_set=[(X_train, y_train), (X_test, y_test)],
              categorical_feature=["store_code", "city", "province", "type", "dish", "wk"],
              eval_metric=eval_metric
              )
joblib.dump(lgb_model, 'type_model_'+ str(bizdate) +'.pkl')
lgb_model.n_estimators = lgb_model.best_iteration_

y_pred = lgb_model.predict(X_test)
n = 0.0
m = 0.0
cnt = len(y_pred)
for i in range(cnt):
    if y_test[i] > 0:
        n += abs(y_test[i] - y_pred[i])
        m += y_test[i]

print(n / m)
print('flag-4',datetime.datetime.now())

df_new = df_prop
df_new["ds"] = df_new["ds"].astype("int")
for i in range(8):
    max_pt = max(df_new["ds"])
    print(max_pt)
    print(datetime.datetime.now())
    pred_date = str(datetime.datetime.strptime(str(max_pt), '%Y%m%d') + datetime.timedelta(days=1))[0:10].replace('-','')
    new_1d_vl = df_new.loc[df_new['ds'] == max_pt, ['store_code', 'city', 'province', 'type', 'dish','wk']]
    new_1d_vl["wk"] = new_1d_vl["wk"].apply(lambda x: int(x) % 7 + 1)
    X_pred = new_1d_vl
    y_pred = lgb_model.predict(X_pred)
    new_1d_vl.loc[:, "prop"] = y_pred
    new_1d_vl.loc[:, "ds"] = int(pred_date)
    #calc_log = str('store_code:' + new_1d_vl["store_code"].astype("str") +'_' + 'city:' + new_1d_vl["city"].astype("str") +'_' + 'province:' + new_1d_vl["province"].astype("str") +'_' + 'type:' + new_1d_vl["type"].astype("str") +'_' + 'wk:' + new_1d_vl["wk"].astype("str") )
    #new_1d_vl['calc_log'] = calc_log
    df_new = df_new.append(new_1d_vl, ignore_index=True)  

rev_dic_store = {}
rev_dic_city = {}
rev_dic_type = {}
rev_dic_province = {}
rev_dic_dish = {}

for key, val in dic_store.items():
    rev_dic_store[val] = key
for key, val in dic_city.items():
    rev_dic_city[val] = key
for key, val in dic_type.items():
    rev_dic_type[val] = key
for key, val in dic_province.items():
    rev_dic_province[val] = key
for key, val in dic_dish.items():
    rev_dic_dish[val] = key

df_new["store_code"] = df_new["store_code"].apply(lambda x: rev_dic_store[x])
df_new["city"] = df_new["city"].apply(lambda x: rev_dic_city[x])
df_new["type"] = df_new["type"].apply(lambda x: rev_dic_type[x])
df_new["dish"] = df_new["dish"].apply(lambda x: rev_dic_dish[x])
df_new["province"] = df_new["province"].apply(lambda x: rev_dic_province[x])

df_new = df_new[df_new['ds']>=int(cur_day)]

df_new = df_new[['store_code', 'dish', 'type', 'ds', 'prop']]
df_new['calc_log'] = ''
df_new['version'] = 'type_model_'+ str(bizdate) +'.pkl'
print(df_new.shape[0])
data_list = [list(i) for i in df_new.values]
tobj = o.get_table('dwd_forecast_dish_sale_ratio_model_di', project='alg_prd')
part = "ds='"+ bizdate +"',source='lgbm'"
print(part)
if tobj.exist_partition(part):
    tobj.delete_partition(part)
with tobj.open_writer(partition=part, create_partition=True) as writer:
    writer.write(data_list)
print("-----------odps insert success------------")
