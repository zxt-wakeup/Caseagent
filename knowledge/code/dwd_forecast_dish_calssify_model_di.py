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

bizdate = args['bizdate']
#获取参数

#获取dataworks表数据
def get_data(o, bizdate):
    data = []
    sql = 'select store_code,dish_type_children_code,sale_quantity from alg_prd.dwd_forecast_dish_calssify_basedata_fix_di where ds = {bizdate} and cycle=7'.format(bizdate = bizdate)
    n = 0
    with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:  #获取表数据
        for record in reader:  #循环获取表数据
            data.append([record["store_code"],record["dish_type_children_code"],record["sale_quantity"]])
            n += 1
            #print(n)

    rslt = pd.DataFrame(data)
    #print(rslt)
    rslt.columns = ["store_code","dish_type_children_code","sale_quantity"]
    return rslt 

#获取菜品分类销量历史数据
df = get_data(o,bizdate)   #获取到清洗后表数据
df["sale_quantity"]=df["sale_quantity"].astype("string")  #将格式转换为string
df=df.sort_values(by=["store_code","dish_type_children_code"],ascending=True)
# sort_values 类似于 SQL 中的 order by ，可以将数据集依据特定的字段进行排序 ascending=True 为升序 false为降序 https://zhuanlan.zhihu.com/p/143320283 
df["key"] = df["store_code"]+"-"+df["dish_type_children_code"] #拼接成为新的key
keys = list(df["key"].unique()) #去重并排序


#霍尔特预测模型
list1 = []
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
    return ','.join([str(i) for i in list(item_pred)[-8:]])

i = 0
#循环预测单类别数据
for key in keys: 
    df1 =( df[df["key"]==key].reset_index())["sale_quantity"]
    pred_date = pred(df1)
    #list2 = key.split('-')

    #炸裂
    v1 = pred_date.split(",")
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


    i+=1
    if i % 100 ==0 :
        print(i)



#删除目标分区
table = o.get_table('alg_prd.dwd_forecast_dish_calssify_model_di')
table.delete_partition('ds='+bizdate+',source=hw', if_exists=True)  # 存在的时候才删除
#预测结果写到目标表
o.write_table('alg_prd.dwd_forecast_dish_calssify_model_di', list3_income, partition='ds='+bizdate+',source=hw', create_partition=True)