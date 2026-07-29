'''PyODPS 3
请确保不要使用从 MaxCompute下载数据来处理。下载数据操作常包括Table/Instance的open_reader以及 DataFrame的to_pandas方法。 
推荐使用 PyODPS DataFrame（从 MaxCompute 表创建）和MaxCompute SQL来处理数据。
更详细的内容可以参考：https://help.aliyun.com/document_detail/90481.html
'''
from odps import ODPS
from odps import options
import time
import pandas as pd
import json
import datetime
import configparser

def get_data(today,todayhh):
    t1 = time.time()
    o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd',
            # 登陆账号                                                                        
            secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB',
            # 登陆密码                                                          
            project='uat',
            # odps上的项目名称                                                                                       
            endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api')  # 官方提供的接口  
    table = 'udi.src_chain_scm_prediction_rule_df'
    # 获取取数表
    data = []
    sql = """
        select 
        pr.id,
        pr.name, -- 约束名称
        pr.type,   --约束类型code
        pr.unit,  --约束单位code
        pr.supplier, --供应商
        pr.area, --区域列表
        pr.shop, --门店列表
        pr.category, --物料分类列表
        pr.temperature_range, --温区列表
        pr.material, --物料列表
        pr.exclude_material, --物料黑名单
        pr.params, --约束参数
        pr.condition_text, --约束条件
        pr.condition_value,  --约束值
        pr.priority,  --优先级
        pr.shop_split
        ,pr.material_split,pr.create_time,pr.effect_time,pr.expiration_time,pr.dr
        from {table} pr
        WHERE 
        ds = MAX_PT ('{table}')
        and dr='N'
    """.format(table=table)
    print(sql)
    with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
        data = reader.to_pandas()
    constrain = pd.DataFrame(data)
    t2 = time.time()

    rn1 = 1
    ds1 = todayhh
    data = []
    sql = """
        SELECT * FROM alg_prd.dwd_strategy_inputdata_merge_di where ds={ds} 
        and store_code 
        in (SELECT store_code FROM alg_prd.ads_openstore_store_df WHERE ds = MAX_PT('alg_prd.ads_openstore_store_df') AND rn1 = {rn});
    """.format(ds=ds1,rn=rn1)
    with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
        data = reader.to_pandas()
    all_data = pd.DataFrame(data)
    t3 = time.time()

    print(f'{t2 - t1} and {t3 - t2}')
    print(constrain)
    print(all_data)

    df_base = all_data
    ds = today
    t1 = time.time()
    def f(row):
        json_order_freq = {}
        data_order_freq = json.loads(row["order_freq"])
        order_date_list = data_order_freq["order_date_list"] if "order_date_list" in data_order_freq else []
        row["next_order_date_new"] = ''
        if len(order_date_list) > 0:
            #取出下一个订货日
            calc_date = datetime.datetime.strptime(ds, "%Y%m%d")
            next_order_date = calc_date + datetime.timedelta(days=90)
            for str_order_date in order_date_list :
                if str_order_date != '':
                    order_date = datetime.datetime.strptime(str_order_date, "%Y%m%d")
                else:
                    order_date = datetime.datetime.strptime('20240101', "%Y%m%d")
                #早截单的本次订货日为明天
                day = 1 if row["cutoff_flag"] == 1 and row["material_code"] not in ('4034851','4001923') else 0
                calc_order_date = calc_date + datetime.timedelta(days=day)
                if order_date > calc_order_date and order_date < next_order_date:
                    next_order_date = order_date
            str_next_order_date = datetime.datetime.strftime(next_order_date, "%Y%m%d")
            row["next_order_date"] = str_next_order_date
            row["stock_days"] = 0
        
        return row
    df_base["order_freq"] = df_base["order_freq"].fillna("{\"no_order_date\":[]}")
    df_base = df_base.apply(f, axis=1)
    t3 = time.time()
    print(t3-t1)
    return df_base,constrain
get_data('2025033011','20250330')