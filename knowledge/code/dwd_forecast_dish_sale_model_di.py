import pandas as pd
import sys,os
from odps import options
from statsmodels.tsa.holtwinters import ExponentialSmoothing
import time
options.tunnel.use_instance_tunnel = True
options.tunnel.limit_instance_tunnel = False

end = args['bizdate']

#获取dataworks表数据
def get_data(o, ds_end):
    data = []
    sql = 'select store_code,dish_unicode,sale_quantity from alg_prd.ods_forecast_dish_sale_basedata_fix_di where ds = {end} and cycle=7'.format(end = ds_end)
    n = 0
    
    with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
        for record in reader:
            data.append([record["store_code"],record["dish_unicode"],record["sale_quantity"]])
            n += 1

    rslt = pd.DataFrame(data)
    rslt.columns = ["store_code","dish_unicode","sale_quantity"]
    return rslt 

#获取菜品销量历史数据
df = get_data(o,end)   
df["sale_quantity"]=df["sale_quantity"].astype("string")
df=df.sort_values(by=["store_code","dish_unicode"],ascending=True)
df["key"] = df["store_code"]+"-"+df["dish_unicode"]
keys = list(df["key"].unique())

#霍尔特预测模型
list1 = []

def pred(df):
    v = df.str.split(",")
    v = v.str
    v = [int(i) for i in v]
    if len(v) < 14:
        return "0" 
    c = {"y" : v}
    pred_size = 7
    df = pd.DataFrame(c)
    y = df.interpolate("slinear")
    hw_fit = ExponentialSmoothing(y,seasonal_periods=7,trend='additive',seasonal='additive').fit()
    item_pred = hw_fit.predict(0,df.shape[0]+pred_size)
    df = pd.concat([df,item_pred],axis=1)
    df.columns = ["real","pred"]
    return ','.join([str(i) for i in list(item_pred)[-8:]])

i = 0
#循环预测单品数据
for key in keys: 
    list3 = []
    df1 =( df[df["key"]==key].reset_index())["sale_quantity"]
    pred_data = pred(df1)
    list2 = key.split('-')
    list3.append(list2[0])
    list3.append(list2[1])
    list3.append(end)
    list3.append(pred_data)
    list3.append('calc_log')
    list3.append('version')
    list1.append(list3)
    i+=1
    if i % 5000 == 0:
        print(i)
# print(list1)
df = pd.DataFrame(list1)
df.columns = ['store_code','dish_unicode','forecast_date','forecast_qty','calc_log','version']
df['forecast_qty'] = df['forecast_qty'].str.split(',')
df2 = df.explode('forecast_qty')
df2['rownum'] = df2.groupby(['store_code','dish_unicode']).cumcount() + 1
df2['forecast_date'] = df2['forecast_date'].apply(lambda x:time.mktime(time.strptime(x,"%Y%m%d"))).astype('int')
df2['forecast_date'] = df2['forecast_date'] + df2['rownum']*3600*24
df2["forecast_date"] = df2["forecast_date"].apply(lambda x: time.strftime('%Y%m%d', time.localtime(x)))
df2 = df2[['store_code','dish_unicode','forecast_date','forecast_qty','calc_log','version']]
data_list = [list(i) for i in df2.values]
#删除目标分区
table = o.get_table('alg_prd.dwd_forecast_dish_sale_model_di')
part = 'ds={end},source = "hw"'.format(end=end)
print(part)
table.delete_partition(part, if_exists=True)  # 存在的时候才删除
#预测结果写到目标表
o.write_table('alg_prd.dwd_forecast_dish_sale_model_di', data_list, partition=part, create_partition=True)