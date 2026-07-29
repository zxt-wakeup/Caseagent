from odps import ODPS                                                                                                           
from odps import options
import pandas as pd
import joblib
import sys
import argparse
from sklearn.model_selection import train_test_split
from lightgbm.sklearn import LGBMRegressor
options.tunnel.use_instance_tunnel = True
options.tunnel.limit_instance_tunnel = False
#链接odps                         

o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd', #登陆账号                                                                        
         secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB', #登陆密码                                                          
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
	parser.add_argument("--bizdate", type=str, required=False, help='bizdate')
	parser.add_argument("--today", type=str, required=False, help='today')

	args, _ = parser.parse_known_args()
	return args

args = parse_args()
bizdate = args.bizdate
today = args.today

###############################################################################################

###############################################################################################


sql_ds = """
SELECT  TO_CHAR(date_time,'yyyymmdd') AS data ,day_of_week AS wk ,holiday_type AS holiday
        ,TO_CHAR(DATEADD(date_time,-1,'dd'),'yyyymmdd') AS ds
FROM    cmdm.dim_date_ya
"""

##############################################################################################
def read(sql):
    reader = o.execute_sql(sql).open_reader()
    data = [] 
    for record in reader:
        data.append([record[i] for i in range(len(record))])
    df = pd.DataFrame(data)
    return df

def pred(df,name):
    df=df[["store_code","busi_date","class","qty","day_of_week","holiday_type","area_city_id","area_level","pro_id","mj"]]
    df.columns = ["store_code","ds","class","qty","wk","holiday","city","city_level","province","mj"]
    df = df[df["ds"]<=bizdate]
    df_ds = read(sql_ds)
    stores = list(df["store_code"].unique())
    df_train = pd.DataFrame(columns=['store_code','ds','class','qty','wk','holiday','city','city_level','province','mj','rn','lag1'])

    for store in stores:
        df_x_0 = df[df["store_code"] == store]
        classes = list(df_x_0[df_x_0["class"].notnull()]["class"].unique())
        for class1 in classes:
            df_x_1 = df_x_0[(df_x_0["class"].isnull())|(df_x_0["class"] == class1)]
            df_x_1.sort_values(by='ds',axis=0,ascending=True,inplace=True)
            df_x_cou = df_x_1[["qty"]]
            df_x_cou.columns = ["rn"]
            df_x_cou=df_x_cou.rolling(window=28).count()
            df_x = pd.concat([df_x_1,df_x_cou],axis = 1)
            df_x["rn"]=df_x["rn"].astype(int)
            df_x["qty"]=df_x["qty"].astype(float)
            df_x = df_x[(df_x["rn"]>=1) & (df_x["rn"]<=14) & (df_x["qty"] > 0)]
            df_x = df_x[(df_x["rn"]>=1) & (df_x["rn"]<=14)] 
            try:
                def ds_fe(x):
                    x["lag1"] = x["qty"].shift(1)
                    return x
                df_x= df_x.groupby(["store_code","class"]).apply(lambda x:ds_fe(x))
                df_x= df_x[df_x["rn"]>1]
                df_train = df_train.append(df_x,ignore_index = True)
            except:
                continue
    df_train = df_train[["ds","store_code","class","city","city_level","province","mj","wk","holiday","rn","lag1","qty"]]
    df_pred = df_train[["ds","store_code","class","city","city_level","province","mj","rn","qty"]]
    df_pred = df_pred[(df_pred["ds"] == bizdate)&(df_pred["rn"] != "14")]
    if df_pred.empty:
        print("df_pred is empty")
        list_pred = list()
        return list_pred
    else:
        print("df_pred is not empty")
    key=df_pred["store_code"]+"-"+df_pred["class"]
    keys = list(key)
    df_log = df_pred[["ds","store_code","class","city","city_level","province","mj"]]

    #特征转码
    dic_store = {}
    dic_city = {}
    dic_level = {}
    dic_province = {}
    dic_class = {}

    fea=open("fea.txt","w") #生成字典表 w为只写入 重写
    l = list(df_train["store_code"].unique())
    for i in range(len(l)):
        dic_store[l[i]]=i
        fea.write("store_code\t"+l[i]+"\t"+str(i)+"\n")
    l = list(df_train["city"].unique())
    for i in range(len(l)):
        dic_city[l[i]]=i
        fea.write("city\t"+l[i]+"\t"+str(i)+"\n")
    l = list(df_train["city_level"].unique())
    for i in range(len(l)):
        dic_level[l[i]]=i
        fea.write("city_level\t"+l[i]+"\t"+str(i)+"\n")
    l = list(df_train["province"].unique())
    for i in range(len(l)):
        dic_province[l[i]]=i
        fea.write("province\t"+l[i]+"\t"+str(i)+"\n")
    l = list(df_train["class"].unique())
    for i in range(len(l)):
        dic_class[l[i]]=i
        fea.write("class\t"+l[i]+"\t"+str(i)+"\n")

    df_train["store_code"]=df_train["store_code"].apply(lambda x:dic_store[x])
    df_train["city"]=df_train["city"].apply(lambda x:dic_city[x])
    df_train["city_level"]=df_train["city_level"].apply(lambda x:dic_level[x])
    df_train["province"]=df_train["province"].apply(lambda x:dic_province[x])
    df_train["class"]=df_train["class"].apply(lambda x:dic_class[x])
    df_train["wk"]=df_train["wk"].astype(int)
    df_train["holiday"]=df_train["holiday"].astype(int)
    df_train["mj"]=df_train["mj"].astype(int)
    df_train["rn"]=df_train["rn"].astype(int)
    df_pred["mj"]=df_pred["mj"].astype(int)
    df_pred["rn"]=df_pred["rn"].astype(int)
    x = df_train[["store_code","class","city","city_level","province","mj","wk","holiday","rn","lag1"]]
    y = list(df_train["qty"])

    #预测特征转码
    df_pred["store_code"]=df_pred["store_code"].apply(lambda x:dic_store[x])
    df_pred["city"]=df_pred["city"].apply(lambda x:dic_city[x])
    df_pred["class"]=df_pred["class"].apply(lambda x:dic_class[x])
    df_pred["city_level"]=df_pred["city_level"].apply(lambda x:dic_level[x])
    df_pred["province"]=df_pred["province"].apply(lambda x:dic_province[x])

    #lgb模型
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
    lgb_model.fit(x, y,verbose=200,
                      early_stopping_rounds=early_stopping_rounds,
                      eval_set=[(x, y)], 
                      categorical_feature = ["store_code","class","city","city_level","province","wk","holiday","rn"],
                      eval_metric=eval_metric
                      )

    joblib.dump(lgb_model, bizdate+name+"_model_resumption.pkl")
    lgb_model.n_estimators= lgb_model.best_iteration_

    #循环测出七天数据
    df_ds.columns = ["data","wk","holiday","ds"]
    list1 = []
    for i in range(1,9):
        df_pred = df_pred[["ds","store_code","class","city","city_level","province","mj","rn","qty"]]
        df_pred = df_pred.merge(df_ds, on=['ds'], how='inner')
        df_pred["rn"] = df_pred["rn"]+1
        df_pred = df_pred[["data","store_code","class","city","city_level","province","mj","wk","holiday","rn","qty"]]
        df_pred.columns = ["ds","store_code","class","city","city_level","province","mj","wk","holiday","rn","lag1"]
        data = list(df_pred["ds"].unique())
        x_pred = df_pred[["store_code","class","city","city_level","province","mj","wk","holiday","rn","lag1"]]
        df_log = df_log.reset_index(drop=True)
        log = "store_code:"+df_log["store_code"].astype(str)+"-class:"+df_log["class"].astype(str)+"-city:"+df_log["city"].astype(str)+"-city_level:"+df_log["city_level"].astype(str)+"-province:"+df_log["province"].astype(str)+"-mj:"+df_log["mj"].astype(str)+"-wk:"+x_pred["wk"].astype(str)+"-rn:"+x_pred["rn"].astype(str)+"-holiday:"+x_pred["holiday"].astype(str)+"-lag1:"+x_pred["lag1"].astype(str)
        logs = list(log)
        y_pred=lgb_model.predict(x_pred)
        df_pred["qty"] = y_pred
        # if data[0] == today:
        #     continue
        cnt= len(y_pred)
        for i in range(cnt):
            if y_pred[i]>0:
                list2 = keys[i].split('-')
                list2.append(data[0])
                list2.append(y_pred[i])
                list2.append(logs[i])
                list2.append(bizdate+name+"_model_resumption.pkl")
                list1.append(list2)
    return list1

df=pd.read_csv("algo_"+str(bizdate)+".csv",dtype="str")
df=df[["store_code","busi_date","class","qty","day_of_week","holiday_type","area_city_id","area_level","pro_id","mj","flag"]]

##############################################################################################
df_tab = df[df["flag"]=='table']
list1 = pred(df_tab,'tab')
if len(list1) == 0:
    print("list1 is empty")
else:
    table = o.get_table('alg_prd.dwd_forecast_table_model_di')
    table.delete_partition('ds='+bizdate+',source=resumption', if_exists=True)  # 存在的时候才删除
    o.write_table('alg_prd.dwd_forecast_table_model_di', list1, partition='ds='+bizdate+',source=resumption', create_partition=True)
##############################################
df_income = df[df["flag"]=='income']
list2 = pred(df_income,'income')
if len(list2) == 0:
    print("list2 is empty")
else:
    table = o.get_table('alg_prd.dwd_forecast_sale_model_di')
    table.delete_partition('ds='+bizdate+',source=resumption', if_exists=True)  # 存在的时候才删除
    o.write_table('alg_prd.dwd_forecast_sale_model_di', list2, partition='ds='+bizdate+',source=resumption', create_partition=True)
##############################################
df_dish = df[df["flag"]=='dish']
list3 = pred(df_dish,'dish')
if len(list3) == 0:
    print("list3 is empty")
else:
    table = o.get_table('alg_prd.dwd_forecast_dish_calssify_model_di')
    table.delete_partition('ds='+bizdate+',source=resumption', if_exists=True)  # 存在的时候才删除
    o.write_table('alg_prd.dwd_forecast_dish_calssify_model_di', list3, partition='ds='+bizdate+',source=resumption', create_partition=True)






