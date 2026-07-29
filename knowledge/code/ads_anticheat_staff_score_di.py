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

def abnormal (bizdate) :
    sql = """
    SELECT 
    a.*
    ,c.manager_phone
    FROM 
    (
    SELECT
      mbr_id,
      mbr_mobile,
      pos_cnt,
      store_name,
      city_name,
      manager_name,
      --feishu_id,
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
     WHERE ds = {bizdate}
     AND type = '1'
     AND store_name NOT IN (SELECT NVL(store_name,'') FROM alg_prd.dwd_anticheat_staff_white_list_staff_df WHERE ds= {bizdate} AND employ_name = "整店")
     ) a   
     LEFT JOIN 
     (
        SELECT store_name
        ,manager_region_name
        ,manager_name
        ,manager_phone
    FROM uds.ads_pub_store_basic_df
    WHERE ds = {bizdate}
    AND manager_name IS NOT NULL 
     ) c
     ON a.store_name = c.store_name
     AND a.manager_name = c.manager_name
     LEFT JOIN (
    SELECT  mbr_id,manager_name
    FROM    alg_prd.dws_anticheat_staff_score_di
    WHERE   ds >= concat(substring('{bizdate}', 1, 6), '01') AND ds < {bizdate}
    AND     type = '1'
    GROUP BY mbr_id,manager_name
     ) b  
     ON a.mbr_id = b.mbr_id AND a.manager_name = b.manager_name
     WHERE b.mbr_id IS NULL 
    """.format(bizdate = bizdate)
    with o.execute_sql(sql).open_reader() as reader:
        data = reader.to_pandas()

    df = pd.DataFrame(data)
    return df

####################################################################################拿店经理open_id
class sendMsg():
    def __init__(self):
        self.AccessToken = get_access_token()
        

    def getUserId(self,usrMobiles):
        mobiles = usrMobiles
        header = {
            "content-type": "application/json; charset=utf-8",
            "Authorization": "Bearer " + self.AccessToken 
        }
        params = {"user_id_type":"open_id"}
        url = "https://open.feishu.cn/open-apis/contact/v3/users/batch_get_id"
        payload = {
        "mobiles": mobiles
        }
        json_payload = json.dumps(payload)
        response = requests.request("POST",url,params=params, headers=header, data=json_payload)
        
        if response.status_code == 200:
            response_data = response.json()

        #    user_id = response_data.get('user_id', '000')  # 获取 'user_id' ，如果不存在则返回 '无'
        #    print(user_id)
            try:
                userid = response_data["data"]["user_list"][0]["user_id"]
                #print(userid)
                #防止对接口压力过大???
                #time.sleep(0.1)
                return userid
            except Exception as e:
                return '000'
        else:
            return f'Request failed. Status code: {response.status_code}'
        
        return '0'
    
def run(df):

    fei = sendMsg()
    #df = inputData(bizdate)
    #print(df)

    feishu_ids = []
    for index, row in df.iterrows():
        ph_id = [row['manager_phone']]
        #print(ph_id)
        st_id = [row['store_name']]
        #print(st_id)

        #if st_id[0] == '新加坡十六店':
        #    feishu_ids.append('ou_fe0538703b746fb5ad7b43d9904d9b95')
        #elif st_id[0] == '北京八十八店':
        #    feishu_ids.append('ou_9a3fe4b7065c5bd2c9761b5caf401ac1')
        #    #print(feishu_ids)
        #else:
        feishu_id = fei.getUserId(ph_id)
        feishu_ids.append(feishu_id)

    df['feishu_id'] = feishu_ids

    return df

df_abnormal = abnormal(bizdate)
#print(df_abnormal)

if df_abnormal.shape[0] > 0:
    df_merge = run(df_abnormal)

    df = df_merge[["mbr_id","mbr_mobile","pos_cnt","store_name","city_name","manager_name","feishu_id","employ_name","job_name","hire_date","employ_phone","approval_code","node_id","instance_code","feedback","comment","store_type"]]
    print(df)

#审批
class appRove():
    def __init__(self):
        self.AccessToken = get_access_token()

    #审批定义
    def approvals(self,x):
        store_name=x["store_name"]
        mbr_mobile=x["mbr_mobile"]
        pos_cnt=x["pos_cnt"]
        employ_name=x["employ_name"]
        feishu_id=x["feishu_id"]
        employ_name=x["employ_name"]

        store_type=x["store_type"]
        mbr_id=x["mbr_id"]
        
        if store_type == "大陆":
            text = "疑似员工积分预警！会员账号:"+mbr_mobile+",疑似员工:"+employ_name+" 请您尽快核实，若员工积分情况属实报备后判定为门店自查，需填写“员工积分报备模板”至hyfwzx@haidilao.com报备，模板详见会员服务中心每月1日发送的邮件培训；若老顾客就餐也可邮件报备，核实属实后下月将不再推送该数据。"
            text1 = "请您48小时内回复核实结果。"
        else:
            text = "疑似员工积分预警！会员id:"+mbr_id+",疑似员工:"+employ_name+" 请您尽快核实，如员工积分情况属实自行报备到对应大区及财务部；若老顾客就餐可发邮件至海外会员服务中心，下月将不再推送该条数据，海外会员服务中心邮箱:hwhyfwzx@haidilao.com。"
            text1 ="请您48小时内回复核实结果。"

        url = "https://open.feishu.cn/open-apis/approval/v4/approvals"
        header = {
            "content-type": "application/json; charset=utf-8",
            "Authorization": "Bearer " + self.AccessToken 
        }
        
        payload = json.dumps(
        {
            "approval_name":"@i18n@approval_name",
            "viewers":[
                {
                    "viewer_type":"NONE"
                    
                }
            ],
            "form":{
                "form_content": "[{\"id\":\"1\",\"name\":\"@i18n@form_name\",\"required\":true,\"type\":\"text\",\"value\":\"@i18n@text\"}]"
                },            
            "node_list": [{
                    "id":"START"
                },{
                    "id":"1",
                    "name":"@i18n@node_name",
                    "approver":[
                    {
                        "type": "Personal",
                        "user_id": feishu_id
                    }
                    ]
            },{
                    "id": "END"
                }],
            "i18n_resources":[{
                  "locale": "zh-CN",
                  "texts" : [
                      {"key":"@i18n@approval_name","value":text},
                      {"key": "@i18n@form_name","value": "审批"},
                      {"key":"@i18n@text","value":text1},
                      {"key":"@i18n@node_name","value":"审批"},
                    ],
                  "is_default": "true"
                }]
        }
                )
        r = requests.request("POST",url,headers=header, data=payload)
        r = json.loads(r.content)
        #print(r)
        
        if "code" in r and r["code"] == 0:
            x["approval_code"] = r["data"]["approval_code"]
        else :
            x["approval_code"] = '000'
            
        return x

    #查看审批定义
    def definition(self,x):
        approval_code = x["approval_code"]
        #print(approval_code)
        
        url = "https://open.feishu.cn/open-apis/approval/v4/approvals/"+approval_code
        header = {"content-type": "application/json; charset=utf-8","Authorization": "Bearer " + self.AccessToken}
        params = {
                            "locale": "zh-CN",
                            "with_admin_id": "false",
                            "user_id_type": "open_id"
                        }
        
        r = requests.request("GET",url,headers=header,params=params)
        try:
            r = json.loads(r.content)
        except:
            r = "未解析"
        print(r)

        if "code" in r and r["code"] == 0:
            x["node_id"] = r["data"]["node_list"][0]["node_id"]
        else :
            x["node_id"] = '000'
            
        return x
        
    #创建审批实例
    def instances(self,x):
        approval_code = x["approval_code"]
        node_id = x["node_id"]
        feishu_id=[x["feishu_id"]]

        url = "https://open.feishu.cn/open-apis/approval/v4/instances"
        header = {"content-type": "application/json; charset=utf-8","Authorization": "Bearer " + self.AccessToken}
        payload = json.dumps(
        {
            "approval_code":approval_code,
            "open_id":"ou_dc9b87c37e7c79d0ab9c6f5d446e15ab",
            "form":"[]",
            "node_approver_open_id_list":[{"key":node_id,"value":feishu_id}]
        })
        r = requests.request("POST",url,headers=header,data=payload)
        r = json.loads(r.content)
        print(r)

        if "code" in r and r["code"] == 0:
            x["instance_code"] = r["data"]["instance_code"]
        else :
            x["instance_code"] = '000'
            
        return x

if df.shape[0] > 0:    
    approve=appRove()
    df=df.apply(lambda x:approve.approvals(x),axis=1)
    print(df)
    
    df=df.apply(lambda x:approve.definition(x),axis=1)
    print(df)
    
    df=df.apply(lambda x:approve.instances(x),axis=1)
    print(df)

    data=df.values.tolist()
    print(data)
    table = o.get_table('alg_prd.dws_anticheat_staff_score_di')
    pt="ds="+bizdate+',type="2"'
    table.delete_partition(pt, if_exists=True)  # 存在的时候才删除
    o.write_table('alg_prd.dws_anticheat_staff_score_di', data, partition=pt, create_partition=True)
    
