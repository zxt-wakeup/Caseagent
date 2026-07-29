'''PyODPS 3
请确保不要使用从 MaxCompute下载数据来处理。下载数据操作常包括Table/Instance的open_reader以及 DataFrame的to_pandas方法。 
推荐使用 PyODPS DataFrame（从 MaxCompute 表创建）和MaxCompute SQL来处理数据。
更详细的内容可以参考：https://developer.aliyun.com/article/745029
'''
import requests
import sys
import json
import time
import base64
import hashlib

from odps import ODPS


class Auth:
    def __init__(self):
        pass


class Sign(Auth):
    def __init__(self, app_id, app_secret):
        self.app_id = app_id
        self.app_secret = app_secret

    def get_app_id(self):
        return self.app_id

    def get_app_secret(self):
        return self.app_secret


class Token(Auth):
    def __init__(self, token):
        self.token = token

    def get_token(self):
        return self.token


    
import requests


####################################
#
#   百应开放平台SDK - Python 1.0.0
#
#      三方库依赖: requests
#
####################################

class BYClient:
    def __init__(self, authorize):
        self.auth = authorize

    def invoke(self, apiName, version, method, params={}, files={}):
        http_url = 'https://open.byai.com'
        service = apiName[0: apiName.rindex('.')]
        action = apiName[apiName.rindex('.') + 1: len(apiName)]

        param_map = {'v': '1.0.0'}
        http_url += '/api/oauth'
        param_map['accessToken'] = self.auth.get_token()
        param_map = dict(**param_map, **params)
        http_url = http_url + '/' + service + '/' + version + '/' + action

        resp = self.send_request(http_url, method, param_map, files)
        if resp.status_code != 200:
            print(resp.status_code)
            raise Exception('Invoke failed')
        return resp.content

    def send_request(self, url, method, param_map, files):
        headers_map = {
            'User-Agent': 'X-BY-Client 1.0.0 - Python'
        }
        if method.upper() == 'GET':
            return requests.get(url=url, params=param_map, headers=headers_map)
        elif method.upper() == 'POST':
            return requests.post(url=url, data=param_map, files=files, headers=headers_map)

    

class baiying:
    def __init__(self):
        self.appkey = "CQ0Hd80vYSCrxN47"
        self.companyid = "87763"
        self.appsecret = "JvOg1flFZzAOUc3R3GBWiOJqsroK8z"
    
    def get_access_token(self):
        appkey = self.appkey
        companyid = self.companyid
        appsecret = self.appsecret
        
        header = {
            "content-type": "application/x-www-form-urlencoded",
            "Accept-Charset": "utf-8",
            "contentType":"utf-8"
        }
        
        
        data = "client_id="+appkey+"&client_secret="+appsecret+"&company_id="+companyid
        url = "https://open.byai.com/oauth/token"
        r = requests.request("POST",url, headers=header, data=data)
        ret = json.loads(r.content)
        if "code" in ret and ret["code"] == 200:
            return ret["data"]["access_token"]
        
        return ""
    
    def get_task_list(self,token):
        companyid = self.companyid
        header = {
            "content-type": "application/x-www-form-urlencoded",
            "Authorization": "Bearer " + token ,
            "Accept-Charset": "utf-8",
            "contentType":"utf-8"
        }
        
        data = "company_id="+companyid
        url = "https://open.byai.com/api/oauth/byai.openapi.calljob/1.0.0/list"
        r = requests.request("POST",url, headers=header, data=data)
        ret = json.loads(r.content)
        print(ret)
        
        return ""
    
def fetch_data(ds,job_id):
    rslt = []
    fds = ds[:4]+"-"+ds[4:6]+"-"+ds[6:]
    max_page_cnt = 100000
    
    page_idx = 1
    while True:
        if page_idx > max_page_cnt:
            break
        params = {"companyId":"87763","callJobId":job_id,"pageNum":page_idx,"startTime":fds+" 00:00:00","pageSize":250,"endTime":fds+" 23:59:59"}
        
        ret = json.loads(str(client.invoke('byai.openapi.calljob.calldone.list', '1.0.0', 'post', params=params), encoding="utf-8"))
        if "code" in ret and ret["code"] == 200:
            if ret["data"]["total"] == 0:
                return []
            
            max_page_cnt = ret["data"]["pages"]
        
            #print(ret["data"]["list"]) 

            for v in ret["data"]["list"]:
                row = []
                for c in columns:
                    # if c == 'customerName':
                    #     row.append('')
                    # else:   
                    row.append(v[c])

                timeArray = time.localtime(int(row[12]/1000))
                row[12] = time.strftime("%Y-%m-%d %H:%M:%S", timeArray)
                timeArray = time.localtime(int(row[13]/1000))
                row[13] = time.strftime("%Y-%m-%d %H:%M:%S", timeArray)
        
                row[0] = str(row[0])
                row[1] = str(row[1])
                row[3] = str(row[3])
                row[14] = json.dumps(row[14])
                row[15] = json.dumps(row[15])
                rslt.append(row)
        else:
            return []
        page_idx += 1  
    return rslt
    

def get_job_list():
    sql = "select call_job_id from udi.src_mbr_aicall_task_di where ds>0 group by call_job_id"
    reader = o.execute_sql(sql).open_reader()
    df = reader.to_pandas()
    return df["call_job_id"].tolist()
    
def update_data(data,ds):

    table = o.get_table('udi.src_mbr_aicall_dtl_di')
    pt='ds='+ds
    table.create_partition(partition_spec = pt, if_not_exists=True) 

    if len(data) > 0:
        print(ds,":",len(data))
        
        table.delete_partition(pt, if_exists=True)  # 存在的时候才删除
        #预测结果写到目标表
        o.write_table('udi.src_mbr_aicall_dtl_di', data, partition=pt, create_partition=True)



by = baiying()
t = by.get_access_token()
token = Token(token=t)
client = BYClient(token)

columns = ['chatRound', 'callInstanceId', 'finishStatusDesc', 'callJobId', 'customerTelephone', 'callJobName', 'customerName', 'duration', 'finishStatus', 'luyinOssUrl', 'callInstanceStatus', 'userProperties', 'startTime', 'endTime', 'resultList', 'properties']

ds=args['bizdate']
job_list = get_job_list()
rslt = []
for job_id in job_list:
    r = fetch_data(ds,int(job_id))
    print(job_id,len(r))
    if len(r) > 0:
        rslt += r

update_data(rslt,ds) 