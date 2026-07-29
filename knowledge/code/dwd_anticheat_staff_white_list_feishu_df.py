import os
from odps import ODPS
import requests
import json

def get_access_token():
    #app_id = "cli_a20f582e3a78100e"
    #app_secret = "08PbHIizhTZRvEvNQN4YlhcRECsaDVsj"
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


class feishuSheet():
    def __init__(self):
        self.tenant_access_token=get_access_token()


    def get_all_rows(self,file_token,sheet_token):
        tenant_access_token = self.tenant_access_token
        
        header = {
        "content-type": "application/json",
        "Authorization": "Bearer " + tenant_access_token
        }
        
        page_cnt = 1000
        idx_begin = 1
        idx_end = page_cnt
        rslt = []
        while True:

            ranges = sheet_token+"!A"+str(idx_begin)+":F"+str(idx_end) 
            print(ranges)
            url = "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/"+file_token+"/values/"+ranges
        
            r = requests.get(url=url, headers=header)    
            r = json.loads(r.content)
            valid_row_cnt = 0
            if "code" in r and r["code"] == 0:
                flag = False
                for row in r["data"]["valueRange"]["values"]:
                    if row[0] is not None or row[1] is not None :
                        rslt.append(row)
                        #print(len(rslt))                    
                    if row[0] is not None or row[1] is not None :
                        valid_row_cnt += 1

                if valid_row_cnt == 0:
                    break
            

            idx_begin += page_cnt
            idx_end += page_cnt
            
        return rslt[1:]

f = feishuSheet()

#员工积分预警白名单url：https://haidilao.feishu.cn/sheets/GNAJs0kWkhn084tqMrDcZrHZnGc?sheet=ohHuGw
file_token = "GNAJs0kWkhn084tqMrDcZrHZnGc" 
sheet_token = "ohHuGw"
ds = args["bizdate"]

sheet_data = f.get_all_rows(file_token,sheet_token)
print(sheet_data)

if len(sheet_data) > 0:
    table = o.get_table('alg_prd.dwd_anticheat_staff_white_list_df')
    pt = 'ds = ' + ds +',type = 1'
    #pt='type="'+t+'",ds='+ds+',hh= "white_list" '
    # 存在的时候才删除
    table.delete_partition(pt, if_exists=True)  
    o.write_table('alg_prd.dwd_anticheat_staff_white_list_df',sheet_data, partition=pt, create_partition=True)