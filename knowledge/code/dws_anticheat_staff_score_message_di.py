import requests
import json
import sys,os
import pandas as pd
from odps import ODPS
from odps import options
import datetime
import time
options.tunnel.use_instance_tunnel = True
options.tunnel.limit_instance_tunnel = False

bizdate = args['bizdate']

#算法应用
def get_access_token():
    app_id = "cli_a8c5620080b0d01c"
    app_secret = "6KoYvl9Ll0DVkqVaAri7ehEDuRzBraCM"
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

#疑似员工积分数据
def abnormal (bizdate) :
    sql = """
    SELECT 
    a.*
    ,c.manager_phone
    FROM 
    (
    SELECT
      mbr_id,
     ENCRYPT_DECRYPT(mbr_mobile,'decrypt')  mbr_mobile,
      pos_cnt,
      store_name,
      city_name,
      manager_name,
      --feishu_id,
      employ_name,
      job_name,
      hire_date,
      employ_phone,
      store_type
     FROM alg_prd.dws_anticheat_staff_score_di
     WHERE ds = {bizdate}
     AND type = '1'
     AND store_name NOT IN (SELECT NVL(store_name,'') FROM alg_prd.dwd_anticheat_staff_white_list_staff_df WHERE ds= {bizdate} AND employ_name = "整店")
     ) a   
    JOIN 
     (
        SELECT store_name
        ,manager_region_name
        ,manager_name
        ,manager_phone
        ,store_type
    FROM uds.ads_pub_store_basic_df
    WHERE ds = {bizdate}
    AND manager_name IS NOT NULL 
     and  store_type='大陆'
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

     left join 
     (
          SELECT store_code AS "门店编码"
                 ,store_name AS "门店名称"
                 ,employ_name AS "人员姓名"
                 ,employ_phone AS "联系方式"
                 ,job_name AS "职位"
                 ,employ_id AS "员工编码"
            FROM edw_prd.dwd_per_emp_staff_df AS a
            WHERE ds = MAX_PT('edw_prd.dwd_per_emp_staff_df')
            --AND job_name IN ('店经理','大堂经理','后堂经理','值班经理')
            AND empl_status = '在职'
            AND store_type = '大陆'
     ) d  
     on a.mbr_mobile=d.联系方式

     WHERE b.mbr_id IS NULL 
     and d.联系方式 is  null
     
     --and  a.store_name in ('福州五店','杭州三十九店','天长一店','兴化一店','咸阳一店')
    """.format(bizdate = bizdate)
    with o.execute_sql(sql).open_reader() as reader:
        data = reader.to_pandas()

    df = pd.DataFrame(data)
    return df

class sendMsg():
    def __init__(self):
        self.AccessToken = get_access_token()
    
    #拿店经理open_id
    def getUserId(self,manager_phone):
        
        #接口休眠
        time.sleep(0.1)
        header = {
            "content-type": "application/json; charset=utf-8",
            "Authorization": "Bearer " + self.AccessToken 
        }
        params = {"user_id_type":"open_id"}
        url = "https://open.feishu.cn/open-apis/contact/v3/users/batch_get_id"
        payload = {
        "mobiles": [manager_phone]
        }
        json_payload = json.dumps(payload)
        response = requests.request("POST",url,params=params, headers=header, data=json_payload)
        
        if response.status_code == 200:
            response_data = response.json()
            print(response_data)
            
            try:
                userid = response_data["data"]["user_list"][0]["user_id"]        
                return userid
    
            except Exception as e:
                return '000'
        
        return '0000'
    
    #给店经理发消息
    def getStore(self,mbr_id,manager_phone,store_type,employ_name,receive_id):
        
        if store_type == "大陆":
            # text = "【疑似员工积分预警】\n\n会员id:"+mbr_id+" 疑似员工:"+employ_name+"\n\n请您尽快核实，若员工积分情况属实报备后判定为门店自查，需填写【员工积分报备模板】至hyfwzx@haidilao.com报备，模板详见会员服务中心每月1日发送的邮件培训；若老顾客就餐也可邮件报备，核实属实后下月将不再推送该数据。\n\n门店员工排查办法：https://haidilao.feishu.cn/docx/ZCARdGtbLoSjNPx8HgXc75qUnUe"

            text = "【疑似员工积分预警】\n\n会员id:"+mbr_id+" 疑似员工:"+employ_name+"（当月给同一个会员结账5次及以上）\n\n请您尽快核实，若员工积分情况属实报备后判定为门店自查\n\n报备方式：填写多维表 https://haidilao.feishu.cn/base/AEfhbGy4qaWK3osgRIqchCYxnic?from=from_copylink \n\n注：若核实为老顾客就餐也可填写自查报备表,核实属实后下月将不再推送该数据。\n\n门店员工排查办法：https://haidilao.feishu.cn/docx/ZCARdGtbLoSjNPx8HgXc75qUnUe?from=from_copylink"
        else:
            text = "【疑似员工积分预警】\n\n会员id:"+mbr_id+" 疑似员工:"+employ_name+"\n\n请您尽快核实，如员工积分情况属实自行报备到对应大区及财务部；若老顾客就餐可发邮件同步，下月将不再推送该条数据。\n【中国港澳台地区门店发送邮箱：hyfwzx@haidilao.com】\n【Super Hi区域门店发送邮箱：hwhyfwzx@haidilao.com】\n\n门店员工排查办法：https://haidilao.feishu.cn/docx/XWJwd6fQIoACJuxGYjdcP0imnac?from=from_copylink"
        
        url = 'https://open.feishu.cn/open-apis/im/v1/messages?receive_id_type=open_id'
        headers = {
            "content-type": "application/json; charset=utf-8",
            'Authorization': 'Bearer ' + self.AccessToken 
        }

        data = {
        "receive_id": receive_id,
        "msg_type": "text",
        "content": json.dumps({
            "text": text
            })
        }

        response = requests.post(url, headers=headers, json=data)
        if response.status_code == 200:
            
            r = json.loads(response.content)
            if "code" in r and r["code"] == 0:
                try:
                    message_id = r["data"]["message_id"]
                    return message_id
                except Exception as e:
                    return '000'

        return '0000'

# # 测试
# data = [['n-123','123','77','内测一店','北京','高先生', '小明','服务员','2019-03-28','123','大陆','13658299810']
#         ,['n-456','456','99','海外一店','越南','王小姐','小明','服务员','2019-03-28','456','非大陆','13658299810']
#         ,['n-456','456','99','内侧一店','越南','王小姐','小明','服务员','2019-03-28','456','大陆','15847845760']
#         ,['n-456','456','99','海外一店','越南','王小姐','小明','服务员','2019-03-28','456','非大陆','15847845760']]

# df_abnormal = pd.DataFrame(data)
# df_abnormal.columns = ["mbr_id","mbr_mobile","pos_cnt","store_name","city_name","manager_name","employ_name","job_name","hire_date","employ_phone","store_type","manager_phone"]
# print(df_abnormal)

#正式
df_abnormal = abnormal(bizdate)
print('发送信息数：',df_abnormal.shape[0])
# print(df_abnormal)

if df_abnormal.shape[0] > 0:
    fei=sendMsg()
    
    feishu_ids = []
    message_ids = []
    for index, row in df_abnormal.iterrows():
        mbr_id = row['mbr_id']
        manager_phone = row['manager_phone']
        store_type = row['store_type']
        employ_name = row['employ_name']
        receive_id = fei.getUserId(manager_phone)
        message_id = fei.getStore(mbr_id,manager_phone,store_type,employ_name,receive_id)
        
        feishu_ids.append(receive_id)
        message_ids.append(message_id)
        
    df_abnormal['feishu_id'] = feishu_ids
    df_abnormal['message_id'] = message_ids
    # print(df_abnormal)
    
    data=df_abnormal.values.tolist()
    # print(data)
    table = o.get_table('alg_prd.dws_anticheat_staff_score_message_di')
    pt="ds="+bizdate
    o.write_table('alg_prd.dws_anticheat_staff_score_message_di',data , partition=pt , create_partition=True)


#发送出错的个数统计
def abnormal_fail (bizdate) :
    sql = """
    SELECT
    *
    FROM alg_prd.dws_anticheat_staff_score_message_di
    WHERE ds >= {bizdate}
    and ( message_id = '0000' or message_id = '000')
    """.format(bizdate = bizdate)
    with o.execute_sql(sql).open_reader() as reader:
        data = reader.to_pandas()

    df = pd.DataFrame(data)
    return df

df_abnormal_fail = abnormal_fail(bizdate)
print('发送失败个数：',df_abnormal_fail.shape[0])



#发送监控信息
fail=df_abnormal_fail.shape[0]
row=df_abnormal.shape[0]

import os
import importlib,sys
importlib.reload(sys)
from odps import ODPS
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
options.tunnel.use_instance_tunnel = True
options.tunnel.limit_instance_tunnel = False
from odps import ODPS
from odps import options
import pandas as pd
import datetime
import joblib
import sys
# from lightgbm.sklearn import LGBMRegressor
options.tunnel.use_instance_tunnel = True
options.tunnel.limit_instance_tunnel = False
#链接odps
o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd', #登陆账号
         secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB', #登陆密码
         project='alg_prd', #odps上的项目名称
         endpoint='http://service.cn-beijing.maxcompute.aliyun-inc.com/api') #官方提供的接口


def get_access_token():
    app_id = "cli_a8c5620080b0d01c"
    app_secret = "6KoYvl9Ll0DVkqVaAri7ehEDuRzBraCM"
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

class sendMsg():
    def __init__(self):
        pass

    def send_feishu_group(self,data,url,todayhs):
        # webhook
        url = url
        todayhs = todayhs
        header = {
            "Content-type": "application/json; charset=utf-8"
        }
        requests.post(url, data=data, headers=header)

    def gen_feishu_msg(self,url, fail,row,todayhs):
        
        if row!=0:
            text="总推送量："+row+"， 推送失败量："+fail
        else:
            text="请注意推送量为0！"

        list_data=[
            [{
                "tag": "text",
                                "text": text
                            },

                            {
                                "tag": "at",
                                "user_id": "52bd234g"
                            }

                    ]
        ]
        data = {
                "msg_type": "post",
                "content": {
                    "post": {
                    "zh_cn": {
                        "title": todayhs + "大陆疑似员工积分推送监控",
                        "content": list_data
                    }
                }
            }
        }
        return json.dumps(data, ensure_ascii=True).encode("utf-8")
        
    def send_feishu_msg(self,fail,row,todayhs):
        
        # 发送飞书电子表格的地址
        url = "https://haidilao.feishu.cn/sheets/"
        jsonArr = self.gen_feishu_msg(url,fail,row,todayhs);

        #飞书群webhook
        url="https://open.feishu.cn/open-apis/bot/v2/hook/cef6b0b7-af3f-4811-86c8-4464284e0262" 
        # url="https://open.feishu.cn/open-apis/bot/v2/hook/c3d34543-8109-43a9-9573-17b9789596f9" #测试

        self.send_feishu_group(jsonArr,url,todayhs)
 

todayhs=args['today']
msg = sendMsg()
msg.send_feishu_msg(str(fail),str(row),todayhs)