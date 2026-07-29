import requests
import json
import pandas as pd
from odps import ODPS
from odps import options
import datetime,sys
options.tunnel.use_instance_tunnel = True
options.tunnel.limit_instance_tunnel = False

ds = args['today']
hh = args['last_hour']
yesterday = args['bizdate']

def get_rule_data(ds,hh):
    sql = '''
            select
            key as mbr_id
            ,rule_code
            ,execute_code
            ,execute_msg
            ,ds
            ,hh
            FROM 
            alg_prd.dws_anticheat_rule_hi
        WHERE 
            ds = '{today}' 
        AND 
            type = 'mbr'
        AND
            hh <= '{lasthour}'
    '''.format(today=ds,lasthour=hh)

    reader = o.execute_sql(sql).open_reader()
    df = reader.to_pandas()
    df.columns = ["mbr_id","rule_code","execute_code","execute_msg","ds","hh"]
    return df
    
def get_current_tag_data(ds,t):
    sql = '''
        select
        mbr_id
        ,tag
        ,tag_log
        ,create_time
        ,expire_time
        ,type
        FROM 
        alg_prd.dws_anticheat_tag_di
        WHERE 
            ds = '{yesterday}' 
        AND 
            type in ('anticheat_rule')
    '''.format(yesterday=ds,type=t)
    reader = o.execute_sql(sql).open_reader()
    df = reader.to_pandas()
    df.columns = ["mbr_id","tag","tag_log","create_time","expire_time","type"]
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

#今天所有的小时级别策略
df_rule = get_rule_data(ds,hh)

#之前的所有会员标签
df_cur_data = get_current_tag_data(yesterday,"mbr")


import datetime

def gen_expire_time(rule,str_cur_dt):
    cur_dt = datetime.datetime.strptime(str_cur_dt,"%Y-%m-%d %H:%M:%S")
    expire_time = ""
    if rule.expire == "permanent":
        expire_time = "2099-12-31 23:59:59"
    elif rule.expire == "cur_day":
        expire_time = cur_dt.strftime("%Y-%m-%d") + " 23:59:59"
    else:
        span = datetime.timedelta(days=int(rule.expire))
        expire_time = (cur_dt + span).strftime("%Y-%m-%d %H:%M:%S")
    return expire_time
    
#更新每个mbr_id的里面的code，数据结构是{ rule_log : { fr0010001: { create_time :  , expire_time: } }  } ,  }
def update_by_data(rule_log,s,ds,hh):
        if hh == "24":
            hh = "00"
        cur_time = ds[:4]+"-"+ds[4:6]+"-"+ds[6:]+" 00:00:00"
        o = json.loads(s)
        for rule_code in o:
            #如果策略过期时间>现在 and （策略码不在 字典里 or 字典里这个码的过期时间小于 日志里的码 ） 那么用日志里的
            if o[rule_code]["expire_time"] > cur_time and (rule_code not in rule_log or rule_log[rule_code]["expire_time"] < o[rule_code]["expire_time"] ):
                rule_log[rule_code] = o[rule_code]

# rule_log = dic[mbr_id] = {} 
def update_by_rule(rule_log,rule_code,msg,ds,hh):
    if rule_code in dic_rule_conf:
        rule = dic_rule_conf[rule_code]
        if hh == "24":
            hh = "00"
        str_cur_dt = ds[:4]+"-"+ds[4:6]+"-"+ds[6:]+" "+hh+":00:00"
            
        #新创一个dic[mbr_id][rule_code]
        if not rule_code in rule_log:
            rule_log[rule_code] = {}
                
        if msg != "":
            o = json.loads(msg)
            
            #如果日志中存在策略
            if "param" in o and "expireTime" in o["param"]:
                o["param"] = json.loads(o["param"])
                
                #如果这个策略中不存在过期时间 或者 原来的过期时间小于新的过期时间
                if ("expire_time" not in rule_log[rule_code]) or (rule_log[rule_code]["expire_time"] < o["param"]["expireTime"]):
                    #那么更新这个过期时间
                    rule_log[rule_code]["expire_time"] = o["param"]["expireTime"]
                    #开始时间看是否有，没有就记录现在
                    rule_log[rule_code]["create_time"] = o["createTime"]  if "createTime" in o else str_cur_dt 
            else:
            #如果日志中没有，则去规则引擎里找创建和过期时间
                rule_log[rule_code]["expire_time"] = gen_expire_time(rule,str_cur_dt) 
                rule_log[rule_code]["create_time"] = str_cur_dt
        else:
        #如果日志为空，也继续同上更新
            expire_time = gen_expire_time(rule,str_cur_dt) 
            if ("expire_time" not in rule_log[rule_code]) or (rule_log[rule_code]["expire_time"] < expire_time):
                rule_log[rule_code]["expire_time"] = expire_time
                rule_log[rule_code]["create_time"] = str_cur_dt


def gen_rule_tag(mbr_id,rule_log):
    dic = {}
    rslt = []
    
    #更新tag，用策略码比过期时间大小，出tag的创建时间和过期时间，一个会员有多个tag
    if len(rule_log) == 0:
        return rslt
    for rule_code in rule_log:
        rule_tag = dic_rule_conf[rule_code].rule_tag
        if not rule_tag in dic:
            dic[rule_tag] = {}
            dic[rule_tag]["rule_log"] = {}
        if not rule_code in dic[rule_tag]["rule_log"]:
            dic[rule_tag]["rule_log"][rule_code] = {}
            dic[rule_tag]["expire_time"] = ""
            dic[rule_tag]["create_time"] = ""

        if rule_log[rule_code]["expire_time"] > dic[rule_tag]["expire_time"]:
            dic[rule_tag]["rule_log"][rule_code] = rule_log[rule_code]
            dic[rule_tag]["expire_time"] = rule_log[rule_code]["expire_time"]
            dic[rule_tag]["create_time"] = rule_log[rule_code]["create_time"]
    
    
    
    for rule_tag in dic:
        rslt.append([mbr_id,rule_tag,json.dumps(dic[rule_tag]["rule_log"]),dic[rule_tag]["create_time"],dic[rule_tag]["expire_time"]]) 
    return rslt

dim_level = {1:"严重作弊",2:"作弊",3:"预警",4:"疑似作弊"}
def gen_level_tag(mbr_id,rule_log):
    dic = {"level":9,"rule_log":{},"create_time":"","expire_time":""}
    rslt = []
    if len(rule_log) == 0:
        return rslt
    for rule_code in rule_log:
        level = dic_rule_conf[rule_code].level
        
        if dic["level"] > level:
            dic["level"] = level 
            dic["rule_log"][rule_code] = rule_log[rule_code]
        
        if dic["level"] > level or (dic["level"] == level and dic["expire_time"] < rule_log[rule_code]["expire_time"]):
            dic["create_time"] = rule_log[rule_code]["create_time"]
            dic["expire_time"] = rule_log[rule_code]["expire_time"]
    
    rslt = [[mbr_id,dim_level[dic["level"]],json.dumps(dic["rule_log"]),dic["create_time"],dic["expire_time"]]]
    return rslt
    

def gen_mbr_tag(df_rule,df_cur_data):
    dic = {}
    if df_cur_data.shape[0] > 0:
        for index,row in df_cur_data.iterrows():
            mbr_id = row["mbr_id"]
            if mbr_id not in dic:
                dic[mbr_id] = {} 
            update_by_data(dic[mbr_id],row["tag_log"],ds,hh)
    
    if df_rule.shape[0] > 0:
        for index,row in df_rule.iterrows():
            mbr_id = row["mbr_id"]
            if mbr_id not in dic:
                dic[mbr_id] = {} 
            update_by_rule(dic[mbr_id],row["rule_code"],row["execute_msg"],row["ds"],row["hh"])
            
            
    rslt = []
    for mbr_id in dic:
        rslt_rule = gen_rule_tag(mbr_id,dic[mbr_id])
        if len(rslt_rule) > 0:
            rslt += rslt_rule
    print(rslt)
    
    if len(rslt) > 0:
        table = o.get_table('alg_prd.dws_anticheat_tag_di')
        pt='type="anticheat_rule",ds='+ds
        table.delete_partition(pt, if_exists=True)  # 存在的时候才删除
        #预测结果写到目标表
        o.write_table('alg_prd.dws_anticheat_tag_di', rslt, partition=pt, create_partition=True)
    
    rslt = []
    
    for mbr_id in dic:
        rslt_level = gen_level_tag(mbr_id,dic[mbr_id])
        if len(rslt_level) > 0:
            rslt += rslt_level
    print(rslt)
    
    if len(rslt) > 0:
        table = o.get_table('alg_prd.dws_anticheat_tag_di')
        pt='type="anticheat_level",ds='+ds
        table.delete_partition(pt, if_exists=True)  # 存在的时候才删除
        #预测结果写到目标表
        o.write_table('alg_prd.dws_anticheat_tag_di', rslt, partition=pt, create_partition=True)
    
       
gen_mbr_tag(df_rule,df_cur_data)

    