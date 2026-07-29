import pandas as pd
import sys,os
from odps import options
from statsmodels.tsa.holtwinters import ExponentialSmoothing  
import time,datetime
from datetime import date, timedelta
#https://www.shulanxt.com/analytics/python/model-statsmodels statsmodels 简介
#https://blog.csdn.net/weixin_43982642/article/details/106422538 时序分析 tsa
#https://blog.csdn.net/lemonbit/article/details/119258417 holtwinters 时间序列
#https://blog.csdn.net/Houchaoqun_XMU/article/details/81462739 ExponentialSmoothing 指数平滑算法

options.tunnel.use_instance_tunnel = True
#调用open_reader() 打开该设置
options.tunnel.limit_instance_tunnel = False
#PyODPS对于受保护的项目，通过Tunnel下载数据将受限。您可以通过以下方法，将数据下载限制打开，可下载的数据条数最多被限制为10000条


#a = time.strftime('%Y-%m-%d %H:%M:%S',time.localtime(time.time()))




bizdate = args['bizdate']
#获取参数
#获取当前日期
data_time = datetime.datetime.now()
#print(data_time)
#print(type(data_time))
#获取dataworks表数据
def get_data(o, bizdate):
    data = []
    sql = 'SELECT store_code,time_region,buss_income_total,real_qty FROM alg_prd.ods_forecast_sale_table_basedata_fix_di WHERE ds = {bizdate} AND cycle = 7'.format(bizdate = bizdate)
    n = 0
    with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:  #获取表数据
        for record in reader:  #循环获取表数据
            data.append([record["store_code"],record["time_region"],record["buss_income_total"],record["real_qty"]])
            n += 1
            #print(n)

    rslt = pd.DataFrame(data)
    #print(rslt)
    rslt.columns = ["store_code","time_region","buss_income_total","real_qty"]
    return rslt 


#获取销量、桌数销量历史数据
df = get_data(o,bizdate)   #获取到清洗后表数据
df["buss_income_total"]=df["buss_income_total"].astype("string")  #将格式转换为string
df["real_qty"]=df["real_qty"].astype("string")  #将格式转换为string
df=df.sort_values(by=["store_code","time_region"],ascending=True)
# sort_values 类似于 SQL 中的 order by ，可以将数据集依据特定的字段进行排序 ascending=True 为升序 false为降序 https://zhuanlan.zhihu.com/p/143320283 
df["key"] = df["store_code"]+"-"+df["time_region"] #拼接成为新的key
keys = list(df["key"].unique()) #去重并排序

#霍尔特预测模型
list_income = []
list_qty = []
list3_income = []

def pred(df):
    v = df.str.split(",")
    v = v.str
    v = [int(i) for i in v]
    if len(v) < 14:  #判断小于2个周期返回0
        return "0" 
    c = {"y" : v}
    pred_size = 7    #设置单周期长度
    df = pd.DataFrame(c)
    y = df.interpolate("slinear")
    hw_fit = ExponentialSmoothing(y,seasonal_periods=7,trend='additive',seasonal='additive').fit()
    item_pred = hw_fit.predict(0,df.shape[0]+pred_size)
    df = pd.concat([df,item_pred],axis=1)
    df.columns = ["real","pred"]
    return ','.join([str(i) for i in list(item_pred)[-pred_size:]])

def pred2(df):
    v = df.str.split(",")
    v = v.str
    v = [float(i) for i in v]
    if len(v) < 14:  #判断小于2个周期返回0
        return "0" 
    c = {"y" : v}
    pred_size = 7    #设置单周期长度
    df = pd.DataFrame(c)
    y = df.interpolate("slinear")
    hw_fit = ExponentialSmoothing(y,seasonal_periods=7,trend='additive',seasonal='additive').fit()
    item_pred = hw_fit.predict(0,df.shape[0]+pred_size)
    df = pd.concat([df,item_pred],axis=1)
    df.columns = ["real","pred"]
    return ','.join([str(i) for i in list(item_pred)[-pred_size:]])

i = 0
#循环预测单类别数据
for key in keys: 

    
    #1.预测销售额
    df1_income =( df[df["key"]==key].reset_index())["buss_income_total"]
    pred_date_income = pred2(df1_income)
    
    #list2_income = key.split('-')
    #list2_income.append(pred_date_income)
    ##销售额
    #list_income.append(list2_income)


    #炸裂
    if pred_date_income == "0":
        print(pred_date_income)
        continue
    v1 = pred_date_income.split(",")
    #print(v1)
    st = 1
    for q_qty in v1:
        list2_income = key.split('-')
        
        date1 = datetime.datetime.strptime(bizdate, '%Y%m%d')
        to_date1 = (date1 + timedelta(days=st)).strftime("%Y%m%d")
        list2_income.append(to_date1) #预测日
        list2_income.append(q_qty)   #预测数
        list2_income.append('')   #日志
        list2_income.append('')   #版本号
        

        #print(list2_income)
        list3_income.append(list2_income)
        st+=1
    #print(list3_income)


    #2.预测桌数
    df1_qty =( df[df["key"]==key].reset_index())["real_qty"]
    pred_date_qty = pred(df1_qty)

    
    #炸裂
    if pred_date_qty == "0":
        continue
    v2 = pred_date_qty.split(",")
    #print(v2)
    st2 = 1
    for q_qty2 in v2:
        list2_qty = key.split('-')
        date2 = datetime.datetime.strptime(bizdate, '%Y%m%d')
        to_date2 = (date2 + timedelta(days=st2)).strftime("%Y%m%d")
        list2_qty.append(to_date2) #预测日
        list2_qty.append(round(float(q_qty2)))   #预测数
        list2_qty.append('')   #预测日志
        list2_qty.append('')   #版本号
        list_qty.append(list2_qty)
        st2+=1
    #print(list_qty)



    i+=1
    if i % 100 ==0 :
        print(i)



#删除目标分区
table1 = o.get_table('alg_prd.dwd_forecast_sale_model_di')
#销售额
table1.delete_partition('ds='+bizdate+',source=hw', if_exists=True)  # 存在的时候才删除
#预测结果写到目标表
o.write_table('alg_prd.dwd_forecast_sale_model_di', list3_income, partition='ds='+bizdate+',source=hw', create_partition=True)



#桌数
table2 = o.get_table('alg_prd.dwd_forecast_table_model_di')
table2.delete_partition('ds='+bizdate+',source=hw', if_exists=True)  # 存在的时候才删除
#预测结果写到目标表
o.write_table('alg_prd.dwd_forecast_table_model_di', list_qty, partition='ds='+bizdate+',source=hw', create_partition=True)