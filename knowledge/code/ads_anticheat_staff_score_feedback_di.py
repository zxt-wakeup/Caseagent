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

#算法机器人
def get_access_token():
    app_id = "cli_a3cb85acb1fc900d"
    app_secret = "r9ghVWi6lRgl1HmVRflBHhDpFnY0E5xP"
    url_app = "https://open.feishu.cn/open-apis/auth/v3/app_access_token/internal"
    # 请求Header（字典形式储存）
    header_app = {"content-type": "application/json; charset=utf-8"}
    # 请求Body（字典形式储存）
    post_data_app = {"app_id": app_id,
                     "app_secret": app_secret}
    # 发送POST请求
    r_app = requests.post(url_app, post_data_app, header_app)
    # 获取tenant_access_token
    global tenant_access_token
    tenant_access_token = r_app.json()['tenant_access_token']
    #print(tenant_access_token)
    return tenant_access_token

#加载当月发送的审批实例
def inputData(bizdate):
    sql = """
    SELECT
      mbr_id,
      mbr_mobile,
      pos_cnt,
      store_name,
      city_name,
      manager_name,
      feishu_id,
      employ_name,
      job_name,
      hire_date,
      employ_phone,
      approval_code,
      node_id,
      instance_code,
      feedback,
      comment,
      store_type
     FROM alg_prd.dws_anticheat_staff_score_di
     WHERE ds <= '{bizdate}' AND ds >= concat(substring('{bizdate}', 1, 6), '01')
     AND type = '2' 
    """.format(bizdate = bizdate)
    with o.execute_sql(sql).open_reader() as reader:
        data = reader.to_pandas()
    
    df = pd.DataFrame(data)
    return df

class appRove():
    def __init__(self):
        self.AccessToken = get_access_token()

    #查询审批结果   
    def feedback(self,x):
        instance_code = x["instance_code"]

        url = "https://open.feishu.cn/open-apis/approval/v4/instances/"+instance_code
        header = {
            "Authorization": "Bearer " + self.AccessToken 
        }
        r = requests.request("GET",url,headers=header)
        r = json.loads(r.content)
        #print(r)
        
        if "code" in r and r["code"] == 0:
            x["feedback"] = r["data"]["status"]
            
            try:
                x["comment"] = r["data"]["timeline"][1]["comment"]
            except :
                x["comment"] = '000'
        else :
            x["feedback"] = '000'
            x["comment"] = '000'
            
        return x

df = inputData(bizdate)


if df.shape[0] > 0:
    approve=appRove()
    df=df.apply(lambda x:approve.feedback(x),axis=1)
    print(df)

    data=df.values.tolist()
    print(data)
    table = o.get_table('alg_prd.dws_anticheat_staff_score_di')
    pt='ds='+bizdate+',type = "3"'
    table.delete_partition(pt, if_exists=True)  # 存在的时候才删除
    o.write_table('alg_prd.dws_anticheat_staff_score_di', data, partition=pt, create_partition=True)


