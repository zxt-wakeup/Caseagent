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

yesterday = args['yesterday']
bizdate = args['bizdate']


def get_rule_data(bizdate):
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
            ds = '{bizdate}' 
        AND 
            type = 'mbr'
        AND
            hh = '24'
        ) a group by mbr_id,mbr_mobile,ds,rule_code
    '''.format(bizdate = bizdate)

    reader = o.execute_sql(sql).open_reader()
    df = reader.to_pandas()
    df.columns = ["mbr_mobile","mbr_id","ds","rule_code"]
    return df

def gen_today_black_list(df,dic):
    
    df["today_level"] = df[["rule_code"]].apply(lambda x: 1 if x[0] in dic and dic[x[0]].level<=3 else 2,axis=1)
    return df

def get_last_black_list(bizdate,yesterday):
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
            ds = '{bizdate}' and hh in ('hourly_rules')
        UNION ALL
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
            ds = '{yesterday}' and hh='daily_rules' 
            and concat(mbr_mobile,',',mbr_id) not in (
                select concat(mbr_mobile,',',mbr_id) from alg_prd.dws_anticheat_blackwhite_list_hi
                WHERE ds = '{bizdate}' and hh in ('hourly_rules')
            )
    '''.format(bizdate=bizdate,yesterday=yesterday)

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


def gen_daily_black_list(df_rule):
    df_daily_blacklist = df_rule.groupby(["mbr_mobile","mbr_id","ds"]).agg({"rule_code":','.join,"today_level":'min'}).reset_index()
    df_daily_blacklist["today_level"] = df_daily_blacklist["today_level"].apply(lambda x:"black" if x==1 else "gray")
    df_daily_blacklist = df_daily_blacklist[["mbr_mobile","mbr_id","today_level","ds","rule_code"]]
    df_daily_blacklist["mbr_mobile"]  = df_daily_blacklist["mbr_mobile"].astype("str")
    return df_daily_blacklist

def merge_oneday_black_list(df_daily_blacklist,df_last_hourly_blacklist):
    df_tmp = pd.merge(df_daily_blacklist,df_last_hourly_blacklist,on=["mbr_mobile","mbr_id"],how='outer')
    df_tmp = df_tmp.fillna("")
    
    def merge_field(x):
        if x["create_time"] == "" or x["type"] == "gray" and x["today_level"]=="black":
            x["create_time"] = x["ds"]
    
        if x["rule_codes"] == "":
            x["rule_codes"] = x["ds"] + ":" +x["rule_code"]
        elif x["rule_code"] != "":
            v = x["rule_codes"].split(";")
            for i in range(len(v)):
                if v[i][:8] == bizdate:
                    v[i] = v[i]+","+x["rule_code"]
                    break
            x["rule_codes"] = ';'.join(v)
                    
        dt = datetime.datetime.strptime(x["create_time"],"%Y%m%d")
        dt = dt + datetime.timedelta(days=365)
        dt = datetime.datetime.strftime(dt,"%Y%m%d")
        x["expire_time"] = dt
        x["type"] = x["today_level"] if x["type"] == "" else ("black" if x["type"]=="black" or x["today_level"]=="black" else "gray" )
        return x
    df_tmp = df_tmp.apply(merge_field,axis = 1)
    
    return df_tmp[["mbr_mobile","mbr_id","create_time","expire_time","rule_codes","type"]]

dic_rule_conf = get_rule_conf()

df_rule = get_rule_data(bizdate)
print(df_rule.shape[0])
df_rule = gen_today_black_list(df_rule,dic_rule_conf)

df_daily_blacklist = gen_daily_black_list(df_rule)

df_last_blacklist = get_last_black_list(bizdate,yesterday)

df_daily_blacklist = merge_oneday_black_list(df_daily_blacklist,df_last_blacklist)

#昨天全量（天级别黑名单+小时级别黑名单）
for t in ["gray","black"]:
    output_data = df_daily_blacklist[df_daily_blacklist["type"] == t][["mbr_mobile","mbr_id","create_time","expire_time","rule_codes"]].values.tolist()
    if len(output_data) > 0:
        table = o.get_table('alg_prd.dws_anticheat_blackwhite_list_hi')
        print(len(output_data))
        pt='type="'+t+'",ds='+bizdate+',hh="daily_rules"'
        print(pt)
        table.delete_partition(pt, if_exists=True)  # 存在的时候才删除
        #预测结果写到目标表
        o.write_table('alg_prd.dws_anticheat_blackwhite_list_hi'  , output_data, partition=pt, create_partition=True)
    
       

