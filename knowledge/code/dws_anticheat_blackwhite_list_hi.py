import requests
import numpy as np
import json
import datetime
import pandas as pd
from odps import ODPS
from odps import options
import datetime,sys
options.tunnel.use_instance_tunnel = True
options.tunnel.limit_instance_tunnel = False


ds = args['today']
hh = args['last_hour']
bizdate = args['bizdate']
day3 = args['day3']
def get_rule_data(ds,hh):
    sql = '''
        select mbr_mobile,mbr_id,ds,rule_code from
        (
            select
            split(feature,"\\\\|")[1] as mbr_mobile
            ,key as mbr_id
            ,ds
            ,rule_code
            FROM 
            alg_prd.dws_anticheat_rule_hi
        WHERE 
            ds = '{today}' 
        AND 
            type = 'mbr'
        AND
            hh <= '{lasthour}'
        ) a group by mbr_id,mbr_mobile,ds,rule_code
    '''.format(today=ds,lasthour=hh)

    reader = o.execute_sql(sql).open_reader()
    df = reader.to_pandas()
    df.columns = ["mbr_mobile","mbr_id","ds","rule_code"]
    return df

def gen_today_black_list(df,dic):
    
    df["today_level"] = df[["rule_code"]].apply(lambda x: 1 if x[0] in dic and dic[x[0]].level<=3 else 2,axis=1)
    return df

def get_last_black_list(ds):
    sql = '''
        select
            mbr_mobile
            ,mbr_id
            ,create_time as ds
            ,expire_time as ds
            ,rules as rule_codes
            ,type
            FROM 
            alg_prd.dws_anticheat_blackwhite_list_hi
        WHERE 
            ds in (select max(ds) from alg_prd.dws_anticheat_blackwhite_list_hi where hh='daily_rules' and ds>='{day3}')
            and hh='daily_rules'
    '''.format(bizdate=bizdate,day3=day3)

    reader = o.execute_sql(sql).open_reader()
    df = reader.to_pandas()
    df.columns = ["mbr_mobile","mbr_id","create_time","expire_time","rule_codes","type"]
    return df

class rule_conf:
    def __init__(self,v):
        self.rule_text = v[1]
        self.level = int(v[3])
        self.expire = v[2]
        self.level_name = v[4]
        self.rule_tag = v[5]

                
def get_rule_conf():
    dic = {}
    f_in = o.open_resource('rule_v3.conf',mode = 'r')
 
    for line in f_in:
        v = line[:-1].split("\t")
        rc = rule_conf(v)
        dic[v[0]] = rc
    f_in.close()
    return dic

dic_rule_conf = get_rule_conf()

df_rule = get_rule_data(ds,hh)

df_rule = gen_today_black_list(df_rule,dic_rule_conf)
df_today_blacklist = df_rule.groupby(["mbr_mobile","mbr_id","ds"]).agg({"rule_code":','.join,"today_level":'min'}).reset_index()

df_today_blacklist["today_rule_codes"] = df_today_blacklist["ds"]+":"+df_today_blacklist["rule_code"]
df_today_blacklist["today_level"] = df_today_blacklist["today_level"].apply(lambda x:"black" if x==1 else "gray")
df_today_blacklist = df_today_blacklist[["mbr_mobile","mbr_id","today_level","today_rule_codes"]]
df_today_blacklist["mbr_mobile"]  = df_today_blacklist["mbr_mobile"].astype("str")

df_last_blacklist = get_last_black_list(bizdate)
df_last_blacklist["mbr_mobile"] = df_last_blacklist["mbr_mobile"].astype("str")

#当前最新的黑白名单 merge 历史黑白名单 join 有手机号
df_today_blacklist = pd.merge(df_today_blacklist,df_last_blacklist,on=["mbr_mobile","mbr_id"],how="left")


def merge_black_list(x):
    
    x["rule_codes"] = x["today_rule_codes"] if x["rule_codes"]=="" else x["today_rule_codes"]+";"+x["rule_codes"]
    x["create_time"] = ds if x["create_time"]=="" or (x["type"] == "gray" and x["today_level"] == "black") else x["create_time"] 
    dt = datetime.datetime.strptime(x["create_time"],"%Y%m%d")
    dt = dt + datetime.timedelta(days=365) #过期时间365天，之前有的就在之前的时间范围内
    dt = datetime.datetime.strftime(dt,"%Y%m%d")
    x["expire_time"] = dt
    #今天是黑就是黑，今天是灰上次是黑就是黑
    x["type"] = x["today_level"] if x["today_level"] == "black" or x["type"]=="" else x["type"]
    return x
df_today_blacklist = df_today_blacklist.fillna("")
df_today_blacklist = df_today_blacklist.apply(merge_black_list,axis=1)
df_today_blacklist = df_today_blacklist[["mbr_mobile","mbr_id","create_time","expire_time","rule_codes","type"]]

for t in ["gray","black"]:
    output_data = df_today_blacklist[df_today_blacklist["type"] == t][["mbr_mobile","mbr_id","create_time","expire_time","rule_codes"]].values.tolist()
    if len(output_data) > 0:
        table = o.get_table('alg_prd.dws_anticheat_blackwhite_list_hi')
        pt='type="'+t+'",ds='+ds+",hh='hourly_rules'"
        table.delete_partition(pt, if_exists=True)  # 存在的时候才删除
        #预测结果写到目标表
        o.write_table('alg_prd.dws_anticheat_blackwhite_list_hi', output_data, partition=pt, create_partition=True)
    
       





