import requests
import json
import sys,os
import pandas as pd
from odps import ODPS
from odps import options
import datetime
options.tunnel.use_instance_tunnel = True
options.tunnel.limit_instance_tunnel = False

bizdate = args['bizdate']
ds = bizdate

#读取举报数据
def get_report_data():
    sql = '''
    WITH report AS (
    SELECT  
    member_id AS mbr_id
    FROM  udi.src_mbr_ipad_report_di
    WHERE ds={bizdate}
    UNION 
    SELECT  
    mbr_id
    FROM 
    alg_prd.ads_in_report_di a  
    LEFT JOIN 
    (
    SELECT  mbr_id
            ,mbr_level_name
            ,mbr_mobile
    FROM    cmdm.dim_mbr_basic
    WHERE   ds = '{bizdate}'
    AND     mbr_status_code = '0'
    ) b 
    ON a.mbr_mobile = b.mbr_mobile
    where  ds={bizdate}
    )
    ,fr AS (
    --最近两周 被放过 或者正在执行的策略 的会员
    SELECT 
    key,feature,rule_code,rule_text,rule_feature,execute_code,execute_msg
    FROM 
    (
    SELECT 
    a.*,DENSE_RANK()OVER(PARTITION BY key ORDER BY create_time DESC ) AS rn   
    FROM 
    (
    SELECT  key
            ,feature
            ,rule_code
            ,rule_text
            ,rule_feature
            ,execute_code
            ,execute_msg
            ,GET_JSON_OBJECT(execute_msg,'$.createTime') as create_time
    FROM    alg_prd.dws_anticheat_rule_hi
    WHERE   ds <= '{bizdate}'
    AND     ds > TO_CHAR(DATEADD(TO_DATE('{bizdate}','yyyymmdd'), -14,'dd'),'yyyymmdd') --最近14天策略 mbr_id去重
    AND     type="mbr"
    AND     rule_code LIKE '%fr%'
    AND     execute_code in ('3','4') 
    ) a  
    ) a 
    WHERE rn = 1
    )
    ,fr_now AS (
    --当前还在被封的
    SELECT 
    key,feature,rule_code,rule_text,rule_feature,execute_code,execute_msg
    FROM 
    (
    SELECT 
    a.*,DENSE_RANK()OVER(PARTITION BY key ORDER BY create_time DESC ) AS rn   
    FROM 
    (
    SELECT  key
            ,feature
            ,rule_code
            ,rule_text
            ,rule_feature
            ,execute_code
            ,execute_msg
            ,GET_JSON_OBJECT(execute_msg,'$.createTime') as create_time
            ,GET_JSON_OBJECT(GET_JSON_OBJECT(execute_msg,'$.param'),'$.expireTime') as expire_time
    FROM    alg_prd.dws_anticheat_rule_hi
    WHERE   ds > 0
    AND     type="mbr"
    AND     (rule_code LIKE '%fr%' OR rule_code LIKE '%df%')
    AND     execute_code = 1 
    AND     GET_JSON_OBJECT(GET_JSON_OBJECT(execute_msg,'$.param'),'$.expireTime') > GETDATE() 
    ) a  
    ) a 
    WHERE rn = 1
    )
    
    SELECT 
    KEY,feature,rule_code,rule_text,rule_feature,execute_code,execute_msg
    FROM 
    (
    SELECT 
    a.mbr_id AS KEY 
    ,b.feature
    ,b.rule_code
    ,b.rule_text
    ,b.rule_feature
    ,b.execute_code
    ,b.execute_msg
    ,ROW_NUMBER()OVER (PARTITION BY a.mbr_id ORDER BY SUBSTR(b.rule_code,5) DESC) AS rn
    FROM 
    report a   
    JOIN 
    fr b   
    ON a.mbr_id = b.key
    JOIN 
    fr_now c   
    ON a.mbr_id = c.key
    WHERE 
    b.key is not null 
    and 
    c.key is null
    ) 
    WHERE rn = 1
    '''.format(bizdate = bizdate)
    
    df = pd.DataFrame()
    with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
        df=reader.to_pandas()
    df.columns = ["key","feature","rule_code","rule_text","rule_feature","execute_code","execute_msg"]
    return df 

df_report = get_report_data()
print(df_report)


def get_priority(act):
    priority = 0
    type = 0
    if act == "bn":
        type = 1
        priority = 1
    elif act == "fr":
        type = 7
        priority = 2
    elif act == "ht":
        type = 8
        priority = 4
    elif act == "cp":
        type = 9
        priority = 3
    elif act == "ss":
        type = 2
        priority = 5
    return type,priority


def get_block_data(x):
    code = x["rule_code"]
    member_id = x["key"]
    features = x["feature"].split("|")
    mobile = features[1]
    str_cur_dt = ds[:4]+"-"+ds[4:6]+"-"+ds[6:]+" 00:00:00"
    cur_dt = datetime.datetime.strptime(str_cur_dt,"%Y-%m-%d %H:%M:%S")
    priority = 0
    type = 0
    
    act = code[:2]
    type,priority = get_priority(act)
    
    dic_data = {
        "type":type,
        "code":code,
        "mobile":mobile,
        "memberId":member_id,
        "priority":priority
        #"nextRegisterTime":nextRegisterTime
    }
    
    if code in dic_rule:
        rule = dic_rule[code]
        if rule.expire == "permanent":
            dic_data["expireTime"] = "2099-12-31 23:59:59"
        elif rule.expire == "cur_day":
            dic_data["expireTime"] = cur_dt.strftime("%Y-%m-%d")+" 23:59:59"
        else:
            span = datetime.timedelta(days=int(rule.expire))
            expire_time = cur_dt + span
            dic_data["expireTime"] = expire_time.strftime("%Y-%m-%d %H:%M:%S")
        if type == 4:
            dic_data["nextRegisterTime"] = dic_data["expireTime"]
        
        elif type == 2:
            obj_rule_feature = json.loads(x["rule_feature"])
            dic_data["extra_info"] = "{\"posCount\":"+str(obj_rule_feature["pos_store_cnt"])+"}"

    return dic_data


def call_api(x,dic_data,dic_ret):
    #url = "https://superapp-inner.hdltest.com/api/gateway/member/api/member/center/bi/black/add"
    #url = "https://superapp-inner.hdltest.com/api/gateway/login/center/bi/add"
    url = "https://superapp-inner.kiwa-tech.com/api/gateway/login/center/bi/add"
    header = {
        "content-type": "application/json; charset=utf-8"
    }
    data = json.dumps(dic_data)
    r = requests.request("POST",url, headers=header, data=data)
    r = json.loads(r.text)
    
    dic_ret["ret"] = r
    dic_ret["param"] = data
    dic_ret["reason"] = "report"
    
    log = json.dumps(dic_ret)
    ret = "2"
    if "success" in r:
        ret = "1" if r["success"] == True else "2"
    x["execute_code"] = ret
    x["execute_msg"] = log
    
    return x



class rule_conf:
    def __init__(self,v):
        self.rule_text = v[1]
        self.level = v[3]
        self.expire = v[2]
        self.level_name = v[4]
        self.rule_tag = v[5]
        self.valid_prop = int(v[6])


def get_rule_conf():
    dic = {}
    f_in = o.open_resource('rule_v3.conf', mode='r')
 
    for line in f_in:
        v = line[:-1].split("\t")
        rc = rule_conf(v)
        dic[v[0]] = rc
    return dic


dic_rule = get_rule_conf()


def report_block(x):
    str_cur_dt = ds[:4]+"-"+ds[4:6]+"-"+ds[6:]+" 00:00:00"
    code = x["rule_code"]
    dic_ret = {"createTime":str_cur_dt}
    dic_data = get_block_data(x)
    
    x = call_api(x,dic_data,dic_ret)
    
    return x



df_report = get_report_data()
print("report:",df_report.shape[0])
if df_report.shape[0] > 0:
    df_report = df_report.apply(report_block,axis = 1)

print(df_report)




#新增分区hh=25，并且将最近两周没被封的举报数据，按照最新策略执行block写回到今日的rule_hi hh=25分区里
if df_report.shape[0] > 0:
    data=df_report.values.tolist()
    print(data)
    table = o.get_table('alg_prd.dws_anticheat_rule_hi')
    pt='type="mbr",ds='+ds+',hh=25'
    table.delete_partition(pt, if_exists=True)  # 存在的时候才删除
    #预测结果写到目标表
    o.write_table('alg_prd.dws_anticheat_rule_hi', data, partition=pt, create_partition=True)


#print(df_report.shape[0])
#print(df_report)