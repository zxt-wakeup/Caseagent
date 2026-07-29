# encoding:utf-8
'''
预测后处理，合并预测值和标准差，并修正标准差
'''
import pandas as pd
import math
import os
import importlib,sys
importlib.reload(sys)
from odps import ODPS
from odps import options
import time
import datetime
from datetime import timedelta
import hashlib
import requests
import sys
import json
import logging
import traceback
import csv
import uuid
import pandas
from odps import options
from datetime import date, timedelta
from collections import OrderedDict
options.tunnel.use_instance_tunnel = True
options.tunnel.limit_instance_tunnel = False

o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd', #登陆账号                                                                        
         secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB', #登陆密码                                                          
         project='uat', #odps上的项目名称                                                                                       
         endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api') #官方提供的接口 



def fetch():
    o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd', #登陆账号                                                                        
                secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB', #登陆密码                                                          
                project='uat', #odps上的项目名称                                                                                       
                endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api') #官方提供的接口  
    #获取取数表
    data = []
    sql_fc_data = """ 
    select 
    a.store_code as store_code, a.material_code as material_code, a.biz_date, a.forecast_qty,
     b.sale_avg, b.sale_standard,c.parent_category_name
    FROM 
    alg_prd.ads_forecast_dish_sale_data_di as a
    left join  
    (
    select * FROM 
    (
    select * 
    ,ROW_NUMBER() OVER(PARTITION BY store_code,material_code,biz_date ORDER BY etl_time DESC) as rn 
    from
    alg_prd.dwd_forecast_dish_psd_di
    where
    ds BETWEEN TO_CHAR(DATEADD(TO_DATE('{ds}','yyyyMMdd'),-7,'dd'),'yyyyMMdd') and '{ds}'
    and biz_date>= '{ds}' 
    ) tmp
    where  rn=1
    ) as b
    on a.biz_date = b.biz_date and
    a.store_code=b.store_code and a.material_code=b.material_code
    left join
    (SELECT
         material_code,category_name,parent_category_name,category_id,parent_category_id
    FROM
    udi.src_chain_scm_material_category_rel_df
    WHERE ds = MAX_PT ('udi.src_chain_scm_material_category_rel_df')) c
    on a.material_code = c.material_code
    where a.ds=MAX_PT ('alg_prd.ads_forecast_dish_sale_data_di')
    and a.biz_date>= '{ds}'
    """.format(ds=ds)
    with o.execute_sql(sql_fc_data).open_reader(tunnel=True, limit=False) as reader:
        data = reader.to_pandas()
    fc_data = pd.DataFrame(data)
    
    data = []
    sql_limit_data = """
    select parent_category_name,forecast_level,upper_limit_cv
    from
    alg_prd.src_algo_material_forecast_std_cv_data
    where
    ds = MAX_PT('alg_prd.src_algo_material_forecast_std_cv_data')
    """
    with o.execute_sql(sql_limit_data).open_reader(tunnel=True, limit=False) as reader:
        data = reader.to_pandas()
    limit_data = pd.DataFrame(data)
    
    data = []
    sql_divides_data = """
    select a.*,b.store_code
    from
    (select shop_id AS pos_store_id,material_code,is_abc as divides
    FROM 
    alg_prd.dwd_algo_material_grading_wi 
    WHERE 
    ws = MAX_PT('alg_prd.dwd_algo_material_grading_wi')
    ) a
    left join
    (
    select 
    store_code,pos_store_id
    from
    cmdm.dim_pub_store_basic
    where
    ds=max_pt('cmdm.dim_pub_store_basic')
    ) b
    on a.pos_store_id=b.pos_store_id
    """
    with o.execute_sql(sql_divides_data).open_reader(tunnel=True, limit=False) as reader:
        data = reader.to_pandas()
    divides_data = pd.DataFrame(data)
    
    sql_claim_data = """
    select 
    store_code,material_code,claim_ratio,loss_ratio,claim_loss_ratio 
    FROM 
    alg_prd.ads_algo_material_claim_di
    WHERE 
    NVL(claim_loss_ratio,0) > 0 
    AND ds = {ds} 
    """.format(ds=ds)
    with o.execute_sql(sql_claim_data).open_reader(tunnel=True, limit=False) as reader:
        data = reader.to_pandas()
    claim_data = pd.DataFrame(data)

    sql_fc_tab_data = """
    SELECT store_code
            ,SUM(forecast_qty) AS fc_table
            ,ds AS biz_date
    FROM alg_prd.ads_forecast_table_evaluation_di
    WHERE ds >= '{ds}' 
    AND model = 'final'
    GROUP BY store_code,ds 
    """.format(ds=ds)
    with o.execute_sql(sql_fc_tab_data).open_reader(tunnel=True, limit=False) as reader:
        data = reader.to_pandas()
    fc_tab_data = pd.DataFrame(data)

    return fc_data,limit_data,claim_data,divides_data,fc_tab_data

def func(row):
    dic = {}
    fix_sign=0
    new_std = row['sale_standard']
    # 补充数据
    if str(row['upper_limit_cv'])=="NaN" and row['int_fc_qty']>0:
        upper_limit_cv = row['max']
    elif str(row['upper_limit_cv'])=="NaN" and row['int_fc_qty']<0:
        upper_limit_cv = row['min']
    else:
        upper_limit_cv = row['upper_limit_cv']
    
    # 修正标准差
    if row['cv']>upper_limit_cv:
        fix_sign=1
        new_std = row['forecast_qty']*upper_limit_cv
        dic['std_fix_sign'] = fix_sign
        dic['old_sale_standard'] = row['sale_standard']
        dic['new_sale_standard'] = new_std
    else:
        new_std = row['sale_standard']
        
    return  new_std,fix_sign
    

def fix_data(fc_data,limit_data):
    print("对标准差进行修复")
    limit_data[['forecast_level','upper_limit_cv']] = limit_data[['forecast_level','upper_limit_cv']].astype(float)
    fc_data[['forecast_qty','sale_avg','sale_standard']] = fc_data[['forecast_qty','sale_avg','sale_standard']].astype(float)

    limit_data = limit_data.rename(columns={"forecast_level":"int_fc_qty"})
   
    fc_data['log'] = '{}'
    fc_data['std_fix_sign'] = 0
    fc_data['new_std'] = fc_data['sale_standard']
    fc_data['sale_avg'] = fc_data['sale_avg'].fillna(0)
    fc_data['sale_standard'] = fc_data['sale_standard'].fillna(0)
    fc_data["cv"] = fc_data["sale_standard"]/fc_data["forecast_qty"]
    fc_data["int_fc_qty"] = fc_data["forecast_qty"].apply(lambda x:round(math.log(x*10,2),0))
    fc_data = pd.merge(fc_data,limit_data,on=['parent_category_name','int_fc_qty'], how='left')
    
    fc_data['cv'] = fc_data['cv'].astype('float')

    d = limit_data.groupby('parent_category_name')['upper_limit_cv'].agg(['min','max'])
    fc_data = fc_data.merge(d,on=['parent_category_name'],how='left')
    
    fc_data[['new_std','std_fix_sign']] = fc_data.apply(func, axis=1,result_type='expand')

    return fc_data
        
        

def gen_json(fc_data):
    print("生成json文件")
    def f(s):
        dic = {}
        for index,row in s.iterrows():
            dic_tmp = {}
            dic_tmp['forecast_qty'] = round(row['forecast_qty'],4)
            dic_tmp['new_std'] = round(row['new_std'],4)
            dic_tmp['sale_standard'] = round(row['sale_standard'],4)
            dic_tmp['std_fix_sign'] = round(row['std_fix_sign'],4)
            dic_tmp['divides'] = row['divides']
            dic_tmp['claim_ratio'] = round(row['claim_ratio'],4)
            dic_tmp['loss_ratio'] = round(row['loss_ratio'],4)
            dic_tmp['claim_loss_ratio'] = round(row['claim_loss_ratio'],4)
            dic_tmp['fc_table'] = round(row['fc_table'],4)
            dic[row['biz_date']] = json.dumps(dic_tmp)
#             [round(row['forecast_qty'],4),round(row['new_std'],2),round(row['sale_standard'],2),int(row['std_fix_sign'])]
        
        sorted_dict = OrderedDict(sorted(dic.items()))
        return json.dumps(sorted_dict)

    result = fc_data.groupby(["store_code","material_code"]).apply(f).reset_index(drop=False)
    return result

def write(fc_data):
    print("落表")
    result = []
    for i,row in fc_data.iterrows():
        result.append(list(row.values))

    table = o.get_table('alg_prd_dev.ads_forecast_dish_sale_data_fusion_di')
    table.delete_partition('ds='+ds, if_exists=True)  # 存在的时候才删除
    o.write_table('alg_prd_dev.ads_forecast_dish_sale_data_fusion_di', result, partition='ds='+ds, create_partition=True)


def main():
    # 取数
    t1 = time.time()
    fc_data,limit_data,claim_data,divides_data,fc_tab_data = fetch()
    # 修复
    t2 = time.time()
    print('取数耗时',t2-t1)
    fc_data = fix_data(fc_data,limit_data)
    divides_data = divides_data[['store_code','material_code','divides']]
    claim_data = claim_data[['store_code','material_code','claim_ratio','loss_ratio','claim_loss_ratio']]
    # 合并
    t3 = time.time()
    print('修复耗时',t3-t2)

    total_df = pd.merge(fc_data,claim_data,on=['store_code','material_code'],how='left')
    total_df[['claim_ratio','loss_ratio','claim_loss_ratio']] = total_df[['claim_ratio','loss_ratio','claim_loss_ratio']].fillna(0)
    total_df[['claim_ratio','loss_ratio','claim_loss_ratio']] = total_df[['claim_ratio','loss_ratio','claim_loss_ratio']].astype(float)

    total_df = pd.merge(total_df,divides_data,on=['store_code','material_code'],how='left')
    total_df['divides'] = total_df['divides'].fillna("N")

    total_df = pd.merge(total_df,fc_tab_data,on=['store_code','biz_date'],how='left')
    t4 = time.time()
    print('合并耗时',t4-t3)

    fc_data = gen_json(total_df)
    t44= time.time()
    print('json生成耗时',t44-t4)

    # 落表
    write(fc_data)
    t5 = time.time()
    print('落表耗时',t5-t44)

    print(t1)
    print(t2)
    print(t3)
    print(t4)
    print(t5)

print("开始后处理预测数据")
ds = args["order_date"]
main()