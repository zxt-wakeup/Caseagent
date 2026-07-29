from odps import ODPS                                                                                                           
from odps import options
import pandas as pd
from datetime import date, timedelta
import datetime
options.tunnel.use_instance_tunnel = True
options.tunnel.limit_instance_tunnel = False

data_1 = datetime.datetime.now()
print(data_1)
#链接odps         
o = ODPS(access_id='LTAI5tSqfbv1qUyWkgFoTkkt', #登陆账号                                                                        
         secret_access_key='nY3XgkThPEjVdsWQLMy8y42a8p9XQA', #登陆密码                                                          
         project='uat', #odps上的项目名称                                                                                       
         endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api') #官方提供的接口 

#获取参数		 
import argparse


def parse_args():
	"""解析给到脚本的arguments."""
	parser = argparse.ArgumentParser(description="PythonV2 component script example.")

	# 从上游连线输入当前组件端口的输入，会通过arguments的方式传递给到执行的脚本

	# 1. 组件输入
	# - OSS的输入:
	# 来自上游组件的OSS输入，会被挂载到脚本执行的节点上， 然后挂载后的文件路径，会arguments的形式，传递给到运行的脚本。
	# 例如 "python main.py --input1 /ml/input/data/input1 "

	# - MaxComputeTable的输入:
	# MaxComputeTable的输入不支持挂载，对应的Table信息会以URI的形式，作为arguments传递给到运行脚本
	# 例如 "python main.py --input1 odps://some-project-name/tables/table
	# 对于ODPS URI形式输入，可以用示例的parse_odps_url函数解析出对应的元信息。
	parser.add_argument("--input1", type=str, default=None, help="Component input port 1.")
	parser.add_argument("--input2", type=str, default=None, help="Component input port 2.")
	parser.add_argument("--input3", type=str, default=None, help="Component input port 3.")
	parser.add_argument("--input4", type=str, default=None, help="Component input port 4.")

	# 组件输出
	# - OSS输出
	# 组件的输出端口1和输出端口2是两个OSS输出端口，可以用于下游的使用OSS路径作为输入的组件。
	# 配置组件输出任务输出路径，对应的输出目录会被挂载到 /ml/output/ 下。
	# 组件的输出端口 "OSS输出-1"和"OSS输出-2"，分别对应子目录/ml/output/output1 和 ml/output/output2。

	# - MaxComputeTable的输出
	# 组件的输出端口3和输出端口4是MaxComputeTable输出.
	# 如果当前的工作空间配置了MaxComputeProject项目，则组件传递一个临时表URI给到脚本。
	# 例如 python main.py --output3 odps://<some-project-name>/tables/<output-table-name>
	# 用户的代码可以构建对应的表，写出数据到对应表，然后通过组件连线将表传递给到下游组件。
	parser.add_argument("--output1", type=str, default=None, help="Output OSS port 1.")
	parser.add_argument("--output2", type=str, default=None, help="Output OSS port 2.")
	parser.add_argument("--output3", type=str, default=None, help="Output MaxComputeTable 1.")
	parser.add_argument("--output4", type=str, default=None, help="Output MaxComputeTable 2.")
	parser.add_argument("--bizdate", required=False, help='bizdate')

	args, _ = parser.parse_known_args()
	return args

args = parse_args()
bizdate = args.bizdate
print(bizdate)


#获取未来7天天气情况
bizdate_top_7 = str(datetime.datetime.strptime(str(bizdate), '%Y%m%d') + datetime.timedelta(days = 7))[0:10].replace('-','')
sql_w = """
SELECT  store_code
                    ,CASE 
                      WHEN day_weather = '雾'     THEN '18'
                      WHEN day_weather = '大雨'   THEN '09'
                      WHEN day_weather = '中雨'   THEN '08'
                      WHEN day_weather = '大暴雨' THEN '11'
                      WHEN day_weather = '阵雨'   THEN '03'
                      WHEN day_weather = '多云'   THEN '01'
                      WHEN day_weather = '晴'     THEN '00'
                      WHEN day_weather = '小雨'   THEN '07'
                      WHEN day_weather = '阴'     THEN '02'
                      WHEN day_weather = '暴雨'   THEN '10'
                      WHEN day_weather = '雷阵雨' THEN '04'
                      ELSE day_weather_code END AS day_weather_code
                    ,day_air_temperature                    
                    ,CASE 
                      WHEN night_weather = '雾'     THEN '18'
                      WHEN night_weather = '大雨'   THEN '09'
                      WHEN night_weather = '中雨'   THEN '08'
                      WHEN night_weather = '大暴雨' THEN '11'
                      WHEN night_weather = '阵雨'   THEN '03'
                      WHEN night_weather = '多云'   THEN '01'
                      WHEN night_weather = '晴'     THEN '00'
                      WHEN night_weather = '小雨'   THEN '07'
                      WHEN night_weather = '阴'     THEN '02'
                      WHEN night_weather = '暴雨'   THEN '10'
                      WHEN night_weather = '雷阵雨' THEN '04'
                      ELSE night_weather_code END AS night_weather_code
                    ,night_air_temperature
                    ,ds
                  FROM alg_prd.ods_future_weather_week_di
                  WHERE ds > """ + str(bizdate) + """
                  AND ds <= """ + str(bizdate_top_7) + """
"""

reader_w = o.execute_sql(sql_w).open_reader()
data_w = [] 
for record in reader_w:
    data_w.append([record[i] for i in range(len(record))])

df_w = pd.DataFrame(data_w)
df_w.columns = ["store_code","day_weather_code","day_air_temperature","night_weather_code","night_air_temperature","ds"]
#print(df_w)



data_2 = datetime.datetime.now()
print(data_2)
print(data_2 - data_1)
#第三步 将基础数据进行特征化
df=pd.read_csv("algo_"+str(bizdate)+".csv",dtype="str")
print("algo_"+str(bizdate)+".csv")
print(222)
df=df[["store_code","city","city_level","province","mj","type","wk","lag1","lag7","lag8","sum3","sum7","sum10","sum14","trend1","trend3","trend7","period","ds","day_weather_code","day_air_temperature","night_weather_code","night_air_temperature","num_residence","num_school","num_shopping","num_catering","num_sights","qty"]]
#print(df)
algo = df.copy()
#df.columns = ["store_code","city","city_level","province","mj","type","wk","lag1","lag7","lag8","sum3","sum7","sum10","sum14","trend1","trend3","trend7","period","ds","day_weather_code","day_air_temperature","night_weather_code","night_air_temperature","num_residence","num_school","num_shopping","num_catering","num_sights","qty"]
df["qty"]=df["qty"].astype("int")
#print(df["qty"])
#print(df)


LAG_FEATURE_CNT = 14
FE_FEATURE_CNT = 8
columns_fe = ["sum3", "sum7", "sum10", "sum14", "trend1", "trend3", "trend7", "period"]
columns_lag = ["lag" + str(i) for i in range(1, LAG_FEATURE_CNT + 1)]

def ds_fe(x):
    list_qty = list(x["qty"])
    day_cnt = len(list_qty)
    row_tmp = []
    data_lag = []
    data_lag.append([0] * LAG_FEATURE_CNT)
    data_fe = []
    data_fe.append([0] * FE_FEATURE_CNT)
    for i in range(day_cnt - 1):
        if i < LAG_FEATURE_CNT:
            row_tmp = [list_qty[i]] + row_tmp
        else:
            row_tmp = [list_qty[i]] + row_tmp[:-1]
        row_tmp = list(map(int, row_tmp)) 
        row_lag = row_tmp + [0] * (LAG_FEATURE_CNT - i - 1)
        data_lag.append(row_lag)
        #row_lag = list(map(int, row_lag))
        #print(row_tmp)
        #print(row_lag)
        row_fe = []
        row_fe = [
            sum(row_lag[:3]),
            sum(row_lag[:7]),
            sum(row_lag[7:10]),
            sum(row_lag[7:]),
        ]
        row_fe.append(1.0 if row_lag[7] == 0 else row_lag[0] / row_lag[7])
        row_fe.append(1.0 if row_fe[2] == 0 else row_fe[0] / row_fe[2])
        row_fe.append(1.0 if row_fe[3] == 0 else row_fe[1] / row_fe[3])
        row_fe.append(1.0 / 7 if row_fe[1] == 0 else row_lag[6] / row_fe[1])
        data_fe.append(row_fe)

    df_lag = pd.DataFrame(data_lag)
    df_lag.columns = columns_lag
    df_fe = pd.DataFrame(data_fe)
    df_fe.columns = columns_fe
    x = pd.concat([x.reset_index(), df_lag, df_fe], axis=1)
    #print(x)
    return x


#df= df.groupby(["store_code","type"]).apply(lambda x:ds_fe(x)) #按照门店编码和菜品类型排序
#df= df.groupby(["store_code","type"])
#print(df)

#df = df[df["ds"]>="20220715"]
st_ds1 = str(datetime.datetime.strptime(str(bizdate), '%Y%m%d') + datetime.timedelta(days = -378))[0:10].replace('-','')
st_ds2 = str(datetime.datetime.strptime(str(bizdate), '%Y%m%d') + datetime.timedelta(days = -337))[0:10].replace('-','')
print(st_ds1)
print(st_ds2)
df = df[(df["ds"]>="20220715")|((df["ds"]>=st_ds1)&(df["ds"]<=st_ds2))]

dic_store = {}
dic_city = {}
dic_type = {}
dic_level = {}
dic_province = {}
#fea=open("fea_dic.txt","w") #生成字典表 w为只写入 重写
l = list(df["store_code"].unique()) #重定向 将门店编码重新生成
#print(l)
for i in range(len(l)):
    dic_store[l[i]]=i
    #fea.write("store\t"+l[i]+"\t"+str(i)+"\n")

l = list(df["city"].unique())   #重定向 将城市编码重新生成
for i in range(len(l)):
    dic_city[l[i]]=i
    #fea.write("city\t"+l[i]+"\t"+str(i)+"\n")

l = list(df["type"].unique())   #重定向 将菜品小类编码重新生成
for i in range(len(l)):
    dic_type[l[i]]=i
    #fea.write("type\t"+l[i]+"\t"+str(i)+"\n")

l = list(df["city_level"].unique())  #重定向 将城市等级重新生成
for i in range(len(l)):
    dic_level[l[i]]=i
    #fea.write("level\t"+l[i]+"\t"+str(i)+"\n")

l = list(df["province"].unique())    #重定向 将省份id编码重新生成
for i in range(len(l)):
    dic_province[l[i]]=i
    #fea.write("province\t"+l[i]+"\t"+str(i)+"\n")

df["store_code"]=df["store_code"].apply(lambda x:dic_store[x])
df["city"]=df["city"].apply(lambda x:dic_city[x])
df["type"]=df["type"].apply(lambda x:dic_type[x])
df["city_level"]=df["city_level"].apply(lambda x:dic_level[x])
df["province"]=df["province"].apply(lambda x:dic_province[x])

df=df[["store_code","city","city_level","province","mj","type","wk","lag1","lag7","lag8","sum3","sum7","sum10","sum14","trend1","trend3","trend7","period","ds","day_weather_code","day_air_temperature","night_weather_code","night_air_temperature","num_residence","num_school","num_shopping","num_catering","num_sights","qty"]]
#print(df)
df.to_csv("train_data_final.csv")


#df=pd.read_csv("train_data_final.csv")

from lightgbm.sklearn import LGBMRegressor
import joblib
print(333)

bizdate_1 = int(bizdate) - 1
bizdate = int(bizdate)
bizdate_into_1 = int(bizdate) + 1

df["ds"]=df["ds"].astype("int")
df["qty"]=df["qty"].astype("int")
df["mj"]=df["mj"].astype("int")
df["wk"]=df["wk"].astype("int")
df["day_weather_code"]=df["day_weather_code"].astype("float")
df["day_air_temperature"]=df["day_air_temperature"].astype("float")
df["night_air_temperature"]=df["night_air_temperature"].astype("float")
df["num_residence"]=df["num_residence"].astype("float")
df["num_catering"]=df["num_catering"].astype("float")
df["num_sights"]=df["num_sights"].astype("float")
df["night_weather_code"]=df["night_weather_code"].astype("float")
df["num_school"]=df["num_school"].astype("float")
df["num_shopping"]=df["num_shopping"].astype("float")
df["lag1"]=df["lag1"].astype("float")
df["lag7"]=df["lag7"].astype("float")
df["lag8"]=df["lag8"].astype("float")
df["sum3"]=df["sum3"].astype("float")
df["sum7"]=df["sum7"].astype("float")
df["sum10"]=df["sum10"].astype("float")
df["sum14"]=df["sum14"].astype("float")
df["trend1"]=df["trend1"].astype("float")
df["trend3"]=df["trend3"].astype("float")
df["trend7"]=df["trend7"].astype("float")
df["period"]=df["period"].astype("float")
df_train = df[df["ds"]<=bizdate_1].sample(frac=1).reset_index(drop=True) #对照组
df_test  = df[df["ds"]==bizdate] #实验组
df_train.to_csv("df_train.csv")
#print(df_train)
#print(df_test)


X_train = df_train[["store_code","city","city_level","province","mj","type","wk","lag1","lag7","lag8","sum3","sum7","sum10","sum14","trend1","trend3","trend7","period","day_weather_code","day_air_temperature","night_weather_code","night_air_temperature","num_residence","num_school","num_shopping","num_catering","num_sights"]]
y_train = list(df_train["qty"])

print(1)
X_test = df_test[["store_code","city","city_level","province","mj","type","wk","lag1","lag7","lag8","sum3","sum7","sum10","sum14","trend1","trend3","trend7","period","day_weather_code","day_air_temperature","night_weather_code","night_air_temperature","num_residence","num_school","num_shopping","num_catering","num_sights"]]
y_test = list(df_test["qty"])

print(2)
pkl = 'type_model_'+ str(bizdate) +'.pkl'

early_stopping_rounds = 1000
eval_metric = 'mse'
lgb_model = LGBMRegressor(boosting_type='gbdt',
                            objective='regression',
                            n_estimators=5000,
                            feature_fraction=0.8,
                            bagging_fraction=0.8,
                            learning_rate=0.01,
                            max_depth=7,

                            num_leaves=2**10-1,
                            reg_alpha=0.01,
                            reg_lambda=0.01,
                            n_jobs=15,
                            metric='mse')
lgb_model.fit(X_train, y_train,verbose=200,
                      early_stopping_rounds=early_stopping_rounds,
                      eval_set=[(X_train, y_train), (X_test, y_test)],
                      categorical_feature = ["store_code","city","city_level","province","mj","type","wk","day_weather_code","day_air_temperature","night_weather_code","night_air_temperature","num_residence","num_school","num_shopping","num_catering","num_sights"],
                      eval_metric=eval_metric
                      )
joblib.dump(lgb_model, pkl)
lgb_model.n_estimators= lgb_model.best_iteration_

#输出结果
y_pred=lgb_model.predict(X_test)
#print(y_pred)
#print(int(lgb_model.predict(X_test)))


#显示所有列
pd.set_option('display.max_columns', None)
#显示所有行
pd.set_option('display.max_rows', None)
#设置value的显示长度为100，默认为50
pd.set_option('max_colwidth',500)


data_3 = datetime.datetime.now()
print(data_3)
print(data_3 - data_2)

import datetime
from lightgbm.sklearn import LGBMRegressor
import joblib
#lgb_model = joblib.load(pkl)

algo["mj"]=algo["mj"].astype("int")
algo["wk"]=algo["wk"].astype("int")
algo["day_weather_code"]=algo["day_weather_code"].astype("float")
algo["day_air_temperature"]=algo["day_air_temperature"].astype("float")
algo["night_air_temperature"]=algo["night_air_temperature"].astype("float")
algo["num_residence"]=algo["num_residence"].astype("float")
algo["num_catering"]=algo["num_catering"].astype("float")
algo["num_sights"]=algo["num_sights"].astype("float")
algo["night_weather_code"]=algo["night_weather_code"].astype("float")
algo["num_school"]=algo["num_school"].astype("float")
algo["num_shopping"]=algo["num_shopping"].astype("float")
#获取门店 菜品分类 进行循环准备
#print(df)
key = algo["store_code"].astype("str") + '-' + algo["type"].astype("str")
#print(key.shape[0])
df_key = list(key.unique())
#print(len(df_key))
#创建空df存储结果集
#df_end = pd.DataFrame(columns = ["store_code","city","city_level","province","mj","type","wk","ds","qty"])
df_t = algo[["store_code","city","city_level","province","mj","type","wk","ds","day_weather_code","day_air_temperature","night_weather_code","night_air_temperature","num_residence","num_school","num_shopping","num_catering","num_sights","qty"]]

#df_t = algo[["store_code","city","city_level","province","mj","type","wk","ds","day_weather_code","day_air_temperature","night_weather_code","night_air_temperature","num_residence","num_school","num_shopping","num_catering","num_sights","qty"]]
print(datetime.datetime.now())
loop_t = 0
list1 = []
x = 0
for i in df_key:
    j = i.find('-')
    start = i[:j]
    end = i[j+1:]
    df = df_t[(df_t["store_code"]==start)&(df_t["type"]==end)]
    #df = df_t[(df_t["store_code"]=="111506")&(df_t["type"]==end)]
    #判断是否在字典表中存在如果不存在跳出本层循环
    #print(dic_store)
    if str(start) not in dic_store:
        continue

    df["store_code"]=df["store_code"].apply(lambda x:dic_store[x])
    df["city"]=df["city"].apply(lambda x:dic_city[x])
    df["type"]=df["type"].apply(lambda x:dic_type[x])
    df["city_level"]=df["city_level"].apply(lambda x:dic_level[x])
    df["province"]=df["province"].apply(lambda x:dic_province[x])

    df_new=df.copy()
    #print(df_new)

    #print(max(df_new["ds"].astype("int")))
    i = 0
    #print(i)
    while i <= 7:
        #print(i)
        dt = max(df_new["ds"].astype("int"))
        #print(dt)
        #获取最近天
        #mew_1d_vl = df_new.loc[df_new['ds'] == str(dt), ["store_code","city","city_level","province","mj","type","wk","lag1","lag7","lag8","sum3","sum7","sum10","sum14","trend1","trend3","trend7","period","ds","day_weather_code","day_air_temperature","night_weather_code","night_air_temperature","num_residence","num_school","num_shopping","num_catering","num_sights","qty"]]
        mew_1d_vl = df_new.loc[df_new['ds'] == str(dt), ["store_code","city","city_level","province","mj","type","wk","ds","day_weather_code","day_air_temperature","night_weather_code","night_air_temperature","num_residence","num_school","num_shopping","num_catering","num_sights","qty"]]
        
        #print(mew_1d_vl)
        #获取t+1  
        cur_ds = str(datetime.datetime.strptime(str(dt), '%Y%m%d') + datetime.timedelta(days = 1))[0:10].replace('-','')
        df_wo = df_w[(df_w["store_code"]==start)&(df_w["ds"]==cur_ds)]
        #print(cur_ds)
        #print(df_wo)
        #print(df_wo["day_weather_code"] + df_wo["day_air_temperature"] + df_wo["night_weather_code"] + df_wo["night_air_temperature"])
        #替换 日期 预测值转为实际值 周第几天 
        mew_1d_vl["ds"] = cur_ds
        mew_1d_vl["qty"] = 0
        mew_1d_vl["wk"] = mew_1d_vl["wk"].apply(lambda x:int(x)%7+1)
        mew_1d_vl["day_weather_code"] = df_wo["day_weather_code"].astype("int")
        mew_1d_vl["day_air_temperature"] = df_wo["day_air_temperature"].astype("int")
        mew_1d_vl["night_weather_code"] = df_wo["night_weather_code"].astype("int")
        mew_1d_vl["night_air_temperature"] = df_wo["night_air_temperature"].astype("int")
        #将数据追加进去
        df_new = df_new.append(mew_1d_vl, ignore_index=True)
        #获取数据特征
        df_pred = df_new.groupby(["store_code","type"]).apply(lambda x:ds_fe(x)).copy()
        #获取t+1的测试组
        X_pred = df_pred[df_pred["ds"]==cur_ds][["store_code","city","city_level","province","mj","type","wk","lag1","lag7","lag8","sum3","sum7","sum10","sum14","trend1","trend3","trend7","period","day_weather_code","day_air_temperature","night_weather_code","night_air_temperature","num_residence","num_school","num_shopping","num_catering","num_sights"]]
        calc_log = str('store_code:' + start + '-' + 'dish_type:' + end + '-' + 'ds:' + cur_ds + '-' + 'city:' + X_pred["city"].astype("str") + '-' + 'province:' + X_pred["province"].astype("str") + '-' + 'mj:' + X_pred["mj"].astype("str") + '-' + 'wk:' + X_pred["wk"].astype("str") + '-' + 'lag1:' + X_pred["lag1"].astype("str") + '-' + 'lag7:' + X_pred["lag7"].astype("str") + '-' + 'lag8:' + X_pred["lag8"].astype("str") + '-' + 'sum3:' + X_pred["sum3"].astype("str") + '-' + 'sum7:' + X_pred["sum7"].astype("str") + '-' + 'sum10:' + X_pred["sum10"].astype("str") + '-' + 'sum14:' + X_pred["sum14"].astype("str") + '-' + 'trend1:' + X_pred["trend1"].astype("str") + '-' + 'trend3:' + X_pred["trend3"].astype("str") + '-' + 'trend7:' + X_pred["trend7"].astype("str") + '-' + 'period:'+ X_pred["period"].astype("str"))

        list_log = []
        list_log.append(calc_log)
        #print(list_log)
        #代入模型
        y_pred = lgb_model.predict(X_pred)

        n=0.0
        m=0.0
        cnt= len(y_pred)
        for ii in range(cnt):
            if y_pred[ii]>0:
                list3 = []
                list3.append(start)
                list3.append(end)
                list3.append(cur_ds)
                list3.append(y_pred[ii])
                list3.append(calc_log)
                list3.append(pkl)

                if int(cur_ds) > int(bizdate_into_1):
                    list1.append(list3)
        #print(list1)


        #print(y_pred)
        #将预测值替换t+1
        df_new.loc[df_new["ds"]==cur_ds,"qty"] = y_pred[0]
        i = i + 1
    #print(1111)
    #print(df_end)
    #df_end = df_end.append(df_new)
    #print(df_end)
    df_new
    loop_t = loop_t + 1
    if loop_t % 500 == 0:
        print(loop_t)
        print(datetime.datetime.now())
    #break

#删除目标分区
table = o.get_table('alg_prd.dwd_forecast_dish_calssify_model_di')
table.delete_partition('ds='+str(bizdate)+',source=lgbm', if_exists=True)  # 存在的时候才删除
o.write_table('alg_prd.dwd_forecast_dish_calssify_model_di', list1, partition='ds='+str(bizdate)+',source=lgbm', create_partition=True)
#df_end.to_csv("df_end.csv")
data_4 = datetime.datetime.now()
print(data_4)
print(data_4 - data_3)