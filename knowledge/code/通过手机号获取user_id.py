#https://haidilao.feishu.cn/sheets/shtcnhQ6NL6jOsa0ogO7oIJXP7c?sheet=VLbhYp
import requests
import pandas as pd
import json
import numpy as np
from odps import ODPS                                                                                                           
from odps import options
import time
import math

bizdate = args['bizdate']

# 获取token
def getAccessToken():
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

# 获取进销存飞书门店经理信息token
def get_access_token():
    app_id = "cli_a20f582e3a78100e"
    app_secret = "08PbHIizhTZRvEvNQN4YlhcRECsaDVsj"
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
        self.AccessToken = getAccessToken()
    def getUserId(self,usrMobiles):
        mobiles = usrMobiles
        header = {
            "content-type": "application/json; charset=utf-8",
            "Authorization": "Bearer " + self.AccessToken 
        }
        params = {"user_id_type":"user_id"}
        url = "https://open.feishu.cn/open-apis/contact/v3/users/batch_get_id"
        payload = {
        "mobiles": mobiles
        }
        json_payload = json.dumps(payload)
        response = requests.request("POST",url,params=params, headers=header, data=json_payload)
        if response.status_code == 200:
            response_data = response.json()
            #print(response_data)
            user_id = response_data.get('user_id', '000')  # 获取 'user_id' ，如果不存在则返回 '无'
            #print(user_id)
            try:
                userid = response_data["data"]["user_list"][0]["user_id"]
                #print(userid)
                #防止对接口压力过大
                time.sleep(0.1)
                return userid
            except Exception as e:
                return '000'
        else:
            return f'Request failed. Status code: {response.status_code}'

    
    def update_rows(self,tenant_access_token,sheet_token,data_list,sheet_range):
        # 获取tenant_access_token
        #print(tenant_access_token)

        header = {
        "content-type": "application/json",
        "Authorization": "Bearer " + tenant_access_token
        }

        data_json = {
        "valueRange": {
            "range": sheet_range,
            "values": data_list
        }
        }
        
        url = "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/"+sheet_token+"/values_prepend"
        r = requests.post(url=url, headers=header, json=data_json) 
        print(r.content) 
        return False

    def write_sheet(self,tenant_access_token,sheet_token,sheet_id,data_list):
        
        header = {
        "content-type": "application/json",
        "Authorization": "Bearer " + tenant_access_token
        }

        data_len = len(data_list)
        begin = 0
        end = data_len
        pos = 1
        while begin < end:
            page_size = 4000 if end - begin > 4000 else end - begin
            sheet_range = sheet_id+"!A"+str(pos + begin)+":AJ"+str(begin + page_size )
            data = data_list[begin:(begin+page_size)]
            
            self.update_rows(tenant_access_token,sheet_token,data,sheet_range)

            begin += page_size
    
    
    def get_sheet_prop(self,tenant_access_token,sheet_token,sheet_id):
        header = {
            "Authorization": "Bearer " + tenant_access_token 
        }
        url = "https://open.feishu.cn/open-apis/sheets/v3/spreadsheets/"+sheet_token+"/sheets/"+sheet_id
        r = requests.request("GET", url, headers=header)
        r = json.loads(r.content)
        
        if "code" in r and r["code"] == 0:
            prop = r["data"]["sheet"]
            row_count = prop["grid_properties"]["row_count"]
            return row_count
        return {}
        
    def del_rows(self,tenant_access_token,sheet_token,sheet_id,begin,end):
        print(begin,end)
        i = math.ceil(end/4000)
        y = end%4000
        print(i)
        t = 1
        r = ''
        while t <= i:
            if t == i:
                x = y
            else:
                x = 4000
            header = {
            "content-type": "application/json",
            "Authorization": "Bearer " + tenant_access_token
            }
            
            data_json = {
                "dimension":{
                    "sheetId":sheet_id,
                    "majorDimension":"ROWS",
                    "startIndex":1,
                    "endIndex":x
                }
            }
            
            url = "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/"+sheet_token+"/dimension_range"
            r = requests.request("DELETE",url=url, headers=header, json=data_json)    
            r = json.loads(r.content)
            print(x)
            t+=1
            print(r)
        if "code" in r and r["code"] == 0:
            return r
        return None




class getData():
    def __init__(self):
        self.o =  ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd', #登陆账号                                                                        
                secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB', #登陆密码                                                          
                project='uat', #odps上的项目名称                                                                                       
                endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api')
    
    #加载核查后的数据
    def inputData(self,bizdate):
        sql = """
        SELECT store_name
            ,manager_region_name
            ,manager_name
            ,manager_phone
        FROM uds.ads_pub_store_basic_df
        WHERE ds = {bizdate}
        AND manager_name IS NOT NULL
        AND store_name = '北京新四店'
        UNION
        SELECT '1' AS store_name
            ,'1' AS manager_region_name
            ,'1' AS manager_name
            ,'15811530553' AS manager_phone
        """.format(bizdate = bizdate)

        with self.o.execute_sql(sql).open_reader() as reader:
            data = reader.to_pandas()
        
        df = pd.DataFrame(data)

        return df




def run(bizdate):
    #测试环境token   
    # AccessToken = '00000da07d3c430e83ad98d8b799000f'

    data = getData()
    fei = sendMsg()

    df = data.inputData(bizdate)


    feishu_ids = []
    for index, row in df.iterrows():
        ph_id = [row['manager_phone']]
        st_id = [row['store_name']]
        print(st_id[0])
        if st_id[0] == '北京八十八店':
            feishu_ids.append('e93g6e8d')
        else:
            feishu_id = fei.getUserId(ph_id)
            feishu_ids.append(feishu_id)
    # 将查询出的飞书id添加到DataFrame中
    df['feishu_id'] = feishu_ids

    tenant_access_token = get_access_token()
    sheet_token = 'shtcnhQ6NL6jOsa0ogO7oIJXP7c'
    sheet_id = 'VLbhYp'
    #店经理基本信息
    data_list_wl = df.values.tolist()
    if len(data_list_wl)>0:
        data_top = [["门店名称","大区经理","门店经理","店经理手机号","店经理飞书编码"]]
        data = data_top + data_list_wl
        row = fei.get_sheet_prop(tenant_access_token,sheet_token,sheet_id)
        begin = 1
        if row > 0:
            end = int(row) - 1
            r = fei.del_rows(tenant_access_token,sheet_token,sheet_id,begin,end)
        fei.write_sheet(tenant_access_token,sheet_token,sheet_id,data)
        # input.set_validation_v2(tenant_access_token,sheet_token,sheet_id,str(len(data)))

run(bizdate)