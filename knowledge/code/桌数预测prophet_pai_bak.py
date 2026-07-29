from odps import ODPS                                                                                                           
from odps import options
import pandas as pd
from neuralprophet import NeuralProphet
from sklearn.metrics import mean_absolute_percentage_error
import time,datetime
from datetime import date, timedelta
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
	parser.add_argument("--start", type=str, required=False, help='start')
	parser.add_argument("--bizdate_1", type=str, required=False, help='bizdate_1')

	args, _ = parser.parse_known_args()
	return args

args = parse_args()
bizdate = args.bizdate
start = args.start
bizdate_1 = args.bizdate_1

###############################################################################################

sql = """
WITH nt AS(SELECT   store_code
                  ,adb_time
                  ,real_qty
                  ,row_number() OVER (PARTITION BY t2,store_code ORDER BY adb_time ASC) AS ab_day 
            FROM (SELECT a.date_day AS adb_time
                        ,ds
                        ,a.store_code
                        ,NVL(b.real_qty,0) AS real_qty
                        ,rank() over(partition by a.store_code order by a.date_day)
                        ,a.date_day - rank() over(partition by a.store_code order by a.date_day) as t
                        ,date_sub(TO_DATE(a.date_day,'yyyymmdd'),rank() over(partition by a.store_code order by a.date_day)) as t2
                        FROM (SELECT REPLACE(SUBSTR(a.date_time,1,10),'-','') AS date_day,b.store_code
                              FROM cmdm.dim_date_ya a 
                              left join cmdm.dim_pub_store_basic_status b 
                              ON REPLACE(SUBSTR(a.date_time,1,10),'-','') = b.ds
                              AND b.ds >= {bizdate_1}
                              AND b.ds <= {bizdate}
                              WHERE REPLACE(SUBSTR(a.date_time,1,10),'-','') >= {bizdate_1}
                              AND REPLACE(SUBSTR(a.date_time,1,10),'-','') <= {bizdate}
                              ) a
                        LEFT JOIN (SELECT ds,store_code,SUM(NVL(real_qty,0)) AS real_qty 
                                        FROM alg_prd.ods_forecast_sale_table_basedata_di b 
                                        WHERE b.ds >= {bizdate_1}
                                        AND b.ds <= {bizdate}
                                          group by ds,store_code) b
                        ON a.date_day = b.ds 
                          AND a.store_code = b.store_code
                        WHERE (NVL(b.real_qty,0) < 5 OR b.real_qty = '')
                        ))

SELECT  a.store_code
        ,a.busi_date
        ,a.time_region
        ,NVL(a.real_qty,0) AS real_qty

FROM    (
            SELECT  store_code
                    ,time_region
                    ,real_qty
                    ,busi_date
            FROM    alg_prd.ods_forecast_sale_table_basedata_fix_di a
            WHERE   ds >= {start}
            AND     ds <= {bizdate}
            AND     cycle = '1' --连续两天桌数为0 去掉
            AND     NOT 
EXISTS(
                        SELECT  1
                        FROM    nt
                        WHERE   nt.ab_day >= 2
                        AND     a.store_code = nt.store_code
                    ) 
        ) a
WHERE   a.store_code IN (
            SELECT  store_code
            FROM    cmdm.dim_pub_store_basic_lite
            WHERE   ds = {bizdate}
            AND     store_type = '大陆'
        ) 
ORDER BY 
a.store_code
,a.time_region
,a.busi_date
""".format(bizdate = bizdate,start = start,bizdate_1 = bizdate_1)

reader = o.execute_sql(sql).open_reader()
data = [] 
for record in reader:
    data.append([record[i] for i in range(len(record))])

df = pd.DataFrame(data)
df0 = df
df0.columns = ["store_code","ds","time_region","y"]
df0["y"]=df0["y"].astype("int")
df0 = df0.sort_values(by=["store_code","time_region","ds"],ascending=True)

df0["key"] = df0["store_code"]+"-"+df0["time_region"]

keys = list(df0["key"].unique())


def prel(df):
    if df.shape[0] < 14:
        return 0
    m = NeuralProphet(
         growth="linear",  # Determine trend types: 'linear', 'discontinuous', 'off'
         changepoints=None, # list of dates that may include change points (None -> automatic )
         n_changepoints=5,
         changepoints_range=0.8,
         trend_reg=0,
         trend_reg_threshold=False,
         yearly_seasonality="auto",
         weekly_seasonality="auto",
         daily_seasonality="auto",
         seasonality_mode="additive",
         seasonality_reg=0,
         n_forecasts=1,
         n_lags=0,
         num_hidden_layers=0,
         d_hidden=None,     # Dimension of hidden layers of AR-Net
         learning_rate=None,
         epochs=40,
         loss_func="Huber",
         normalize="auto",  # Type of normalization ('minmax', 'standardize', 'soft', 'off')
         impute_missing=True,
    #      log_level=None, # Determines the logging level of the logger object
    )
    metrics = m.fit(df, freq="D")
    future = m.make_future_dataframe(df, periods=7, n_historic_predictions=len(df)) 
    forecast_test = m.predict(future)
    forecast = list(forecast_test.iloc[-6:]["yhat1"])
    return forecast

result = []
for key in keys: 
    df =(df0[df0["key"]==key].reset_index())[["ds","y"]]
    try:
        forecast = prel(df)
    except:
        continue
    if forecast == 0:
        continue
    st2 = 2
    for forecast_1 in forecast:
        list1 = key.split('-')
        date2 = datetime.datetime.strptime(bizdate, '%Y%m%d')
        to_date2 = (date2 + timedelta(days=st2)).strftime("%Y%m%d")
        list1.append(to_date2) #预测日
        list1.append(round(float(forecast_1)))   #预测数
        list1.append('')   #预测日志
        list1.append('Prophet_'+bizdate)   #版本号
        result.append(list1)
        st2+=1
print(result)
# # #删除目标分区
table = o.get_table('alg_prd.dwd_forecast_table_model_di')
table.delete_partition('ds='+bizdate+',source=prophet', if_exists=True)  # 存在的时候才删除
o.write_table('alg_prd.dwd_forecast_table_model_di', result, partition='ds='+bizdate+',source=prophet', create_partition=True)

