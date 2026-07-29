import requests
import json
import pandas as pd
from odps import ODPS
from odps import options
import datetime,time
options.tunnel.use_instance_tunnel = True
options.tunnel.limit_instance_tunnel = False

ds = args['today']
hh = args['last_hour']

dic_rule = {}

#获取dataworks表数据
def get_data():
    data = []
    last_hour = ds[:4]+"-"+ds[4:6]+"-"+ds[6:]+" "+hh+":00:00"
    sql = """
        select 
            member_id as mbr_id
            ,complaint_frequency
            ,malice_complaint_frequency
        from
        alg_prd.dwd_anticheat_member_complaint_frequency_hh_df
        where ds = {ds} and (last_complaint_time >='{last_hour}' or last_update_time >='{last_hour}' ) and member_id is not Null and member_id!=""
    """.format(ds = ds,last_hour = last_hour)
    
    df = pd.DataFrame()
    with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
        df=reader.to_pandas()
    df.columns = ["mbr_id","complaint_frequency","malice_complaint_frequency"]
    return df 



def block(x):
    #url = "https://superapp-inner.hdltest.com/api/gateway/member/api/member/center/bi/black/add"
    #url = "https://superapp-inner.hdltest.com/api/gateway/login/center/bi/add"
    #url = "https://superapp-inner.hdltest.com/api/gateway/member/api/member/center/bi/push/add"
    #下面是线上接口
    url = "https://superapp-inner.kiwa-tech.com/api/gateway/member/api/member/center/bi/push/add"
    header = {
        "content-type": "application/json; charset=utf-8"
    }
    
    member_id = x["mbr_id"]
    complaint_frequency = x["complaint_frequency"]
    malice_complaint_frequency = x["malice_complaint_frequency"]
    
 
    data = {
        "type": "ali_complain",
        "mobile": "",
        "memberId": member_id,
        "extraInfo":  json.dumps({  
            "complainCnt":{
                "value": complaint_frequency,   
                "expireTime": "2099-12-31 23:59:59",  
                "default": 0  
            },
            "malComplainCnt":{
                "value": malice_complaint_frequency,  
                "expireTime": "2099-12-31 23:59:59",  
                "default": 0
            }
        })
    }
    
    str_data = json.dumps(data)
    r = requests.request("POST",url, headers=header, data=str_data)
    time.sleep(0.01)
    print(member_id,r.text)
    
    return x

df = get_data()
if df.shape[0] > 0:
    print(df.shape[0])
    df = df.apply(block,axis = 1)
    
    