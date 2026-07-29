'''PyODPS 3
请确保不要使用从 MaxCompute下载数据来处理。下载数据操作常包括Table/Instance的open_reader以及 DataFrame的to_pandas方法。 
推荐使用 PyODPS DataFrame（从 MaxCompute 表创建）和MaxCompute SQL来处理数据。
更详细的内容可以参考：https://help.aliyun.com/document_detail/90481.html
'''
'''PyODPS 3
请确保不要使用从 MaxCompute下载数据来处理。下载数据操作常包括Table/Instance的open_reader以及 DataFrame的to_pandas方法。 
推荐使用 PyODPS DataFrame（从 MaxCompute 表创建）和MaxCompute SQL来处理数据。
更详细的内容可以参考：https://help.aliyun.com/document_detail/90481.html
'''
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

options.tunnel.use_instance_tunnel = True
options.tunnel.limit_instance_tunnel = False
#链接odps
o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd', #登陆账号
         secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB', #登陆密码
         project='alg_prd', #odps上的项目名称
         endpoint='http://service.cn-beijing.maxcompute.aliyun-inc.com/api') #官方提供的接口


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

class inputData():
    def __init__(self):
        pass
									
    def get_wl_data_new(self,bizdatehh,bizdate):  #菜品下架
        sql = """
        SELECT dish_updown_type,
                updown_time,
                process_type,
                store_code,
                store_name,
                area,
                dish_code,
                dish_name,
                dish_type,
                material_code,
                material_name,
                parent_category_name,
                category_name,
                if_open,
                if_replace_open,
                bom_list,
                is_open_material,
                direct_delivery_open_status,
                task_config_status,
                dish_list,
                recent_open_day,
                re_name,
                mat_status,
                dish_list_u,
                is_blacklist,
                is_clutter
        FROM alg_prd.ads_open_dish_off_di a
        WHERE a.ds = {bizdatehh} 
        AND dish_updown_type = '菜品下架'
        ORDER BY dish_code,store_code

        union 

        SELECT proces_type ,
            off_shelf_date ,
            process_status_name ,
                store_code,
                store_name,
                area,
                dish_code,
                dish_name,
                dish_category dish_type,
                material_code,
                material_name,
                parent_category_name,
                category_name,
                if_open,
                if_replace_open,
                bom_list,
                is_open_material,
                direct_delivery_open_status,
                task_config_status,
                dish_list,
                recent_open_day,
                re_name,
                mat_status,
                dish_list_u,
                is_blacklist,
                is_clutter
        FROM argo_2.dws_jxc_dish_off_detail_di a
        INNER JOIN (
            SELECT  pos_store_id,store_code
            FROM    argo_2.ads_algo_gyl_base_organization_day_df
            WHERE   ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
            AND     nation_code = 'CHN' and yc_brand_name='焰请烤肉铺子'
        )b ON a.pos_store_id = b.pos_store_id
        WHERE a.ds = {bizdate} 
        ORDER BY dish_code,store_code
        """.format(bizdatehh = bizdatehh, bizdate=bizdate)
        print(sql)

        with o.execute_sql(sql).open_reader() as reader:
            data = reader.to_pandas()
             
        data_list = data.values.tolist()
        return data_list

    def get_wl_data_online(self,bizdatehh,bizdate):  #菜品上架
        sql = """
        SELECT dish_updown_type,
                updown_time,
                process_type,
                store_code,
                store_name,
                area,
                dish_code,
                dish_name,
                dish_type,
                material_code,
                material_name,
                parent_category_name,
                category_name,
                if_open,
                if_replace_open,
                bom_list,
                is_open_material,
                direct_delivery_open_status,
                task_config_status,
                dish_list,
                recent_open_day,
                re_name,
                mat_status,
                dish_list_u,
                is_blacklist,
                is_clutter
        FROM alg_prd.ads_open_dish_off_di a
        WHERE a.ds = {bizdatehh} 
        AND dish_updown_type <> '菜品下架'
        ORDER BY dish_code,store_code

        union

        SELECT proces_type ,
            off_shelf_date ,
            process_status_name ,
                store_code,
                store_name,
                area,
                dish_code,
                dish_name,
                dish_category dish_type,
                material_code,
                material_name,
                parent_category_name,
                category_name,
                if_open,
                if_replace_open,
                bom_list,
                is_open_material,
                direct_delivery_open_status,
                task_config_status,
                dish_list,
                recent_open_day,
                re_name,
                mat_status,
                dish_list_u,
                is_blacklist,
                is_clutter
        FROM argo_2.dws_jxc_dish_on_detail_di a
        INNER JOIN (
            SELECT  pos_store_id,store_code
            FROM    argo_2.ads_algo_gyl_base_organization_day_df
            WHERE   ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
            AND     nation_code = 'CHN' and yc_brand_name='焰请烤肉铺子'
        )b ON a.pos_store_id = b.pos_store_id
        WHERE a.ds = {bizdate}
        ORDER BY dish_code,store_code
        """.format(bizdatehh = bizdatehh, bizdate=bizdate)
        
        with o.execute_sql(sql).open_reader() as reader:
            data = reader.to_pandas()
            
        data_list = data.values.tolist()
        return data_list
    

class feishuSheet():
    def __init__(self):
        self.tenant_access_token=get_access_token()

    def create_folder(self,bizdatehh):
        tenant_access_token = self.tenant_access_token
        header = {
            "Authorization": "Bearer " + tenant_access_token 
        }
    
    
        url = "https://open.feishu.cn/open-apis/drive/v1/files/create_folder"
        data_json = json.dumps({
            "folder_token": "fldcnGmrPCur9cRUt8G3HyC7EIe" ,       #这里用修改吗？
            "name": "门店菜品上下架提报提醒"+bizdatehh           #修改名称
        })
    
        r = requests.request("POST", url, headers=header, data=data_json)

    def create_sheet(self,sheet_title,folder_token):
        tenant_access_token = self.tenant_access_token
        header = {
            "content-type": "application/json; charset=utf-8",
            "Authorization": "Bearer " + tenant_access_token 
        }
        
        payload = json.dumps({
	        "title": sheet_title,
            "folder_token": folder_token
        })
        url = "https://open.feishu.cn/open-apis/sheets/v3/spreadsheets"
        
        r = requests.request("POST",url, headers=header, data=payload)
        r = json.loads(r.content)
        
        if "code" in r and r["code"] == 0:
            sheet_token = r["data"]["spreadsheet"]["spreadsheet_token"]
            self.set_pri(sheet_token)
            return r["data"]["spreadsheet"]["spreadsheet_token"]
          
        return None

    def create_sheets(self,sheets_title,sheet_token):
        tenant_access_token = self.tenant_access_token
        header = {
            "content-type": "application/json; charset=utf-8",
            "Authorization": "Bearer " + tenant_access_token 
        }
        
        data = json.dumps({
          "requests": [
            {
              "addSheet": {
                "properties": {
                  "title": sheets_title,
                  "index": 0
                }
              }
            }
          ]
        })
        url = "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/"+sheet_token+"/sheets_batch_update"
        
        r = requests.request("POST",url, headers=header, data=data)
        r = json.loads(r.content)
        if "code" in r and r["code"] == 0:
            return r["data"]["replies"][0]["addSheet"]["properties"]["sheetId"]
        return None

    def update_rows(self,sheet_token,data_list,sheet_range):
        # 获取tenant_access_token
        tenant_access_token = self.tenant_access_token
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
        return False

    def write_sheet(self,sheet_token,sheet_id,data_list):
        tenant_access_token = self.tenant_access_token
        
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
            sheet_range = sheet_id+"!A"+str(pos + begin)+":AK"+str(begin + page_size )
            data = data_list[begin:(begin+page_size)]
            
            self.update_rows(sheet_token,data,sheet_range)

            begin += page_size

    def set_pri(self,token):
        tenant_access_token = self.tenant_access_token
        header = {
            "Authorization": "Bearer " + tenant_access_token 
        }
    
    
        url = "https://open.feishu.cn/open-apis/drive/v1/permissions/"+token+"/public?type=sheet"
        payload = json.dumps({
        "comment_entity": "anyone_can_edit",
        "external_access": True,
        "invite_external": True,
        "link_share_entity": "tenant_editable",
        "security_entity": "anyone_can_edit",
        "share_entity": "anyone"
        })

        headers = {
          'Content-Type': 'application/json'
        }
        response = requests.request("PATCH", url, headers=header, data=payload)

    def get_folder(self,name):
        root_folder_token = "fldcnGmrPCur9cRUt8G3HyC7EIe"
        tenant_access_token = self.tenant_access_token
        header = {
            "Authorization": "Bearer " + tenant_access_token 
        }
    
        url = "https://open.feishu.cn/open-apis/drive/v1/files?folder_token=" + root_folder_token
        r = requests.request("GET", url, headers=header)
        r = json.loads(r.text)
        if r["code"] != 0:
            return None
    
        folder = ""
        for file in r["data"]["files"]:
            if file["type"] == "folder" and file["name"] == name:
                folder = file["token"]
                break
    
        if folder == "":
            url = "https://open.feishu.cn/open-apis/drive/v1/files/create_folder"
            data_json = json.dumps({
                "folder_token": root_folder_token ,
                "name": name
            })
            r = requests.request("POST", url, headers=header, data=data_json)
            r = json.loads(r.text)
            if r["code"] != 0:
                return None
            return r["data"]["token"]
    
        return folder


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

    def gen_feishu_msg(self,url, row,todayhs):

        list_data=[
            [{
                "tag": "text",
                                "text": "菜品下架--》提报的菜品+物料数量："+row
                            },
                            {
                                "tag": "a",
                                "text": "请查看",
                                "href": url
                            },
#                             {
#                                 "tag": "at",
#                                 "user_id": "e4c83846"
#                             },
#                             {
#                                 "tag": "at",
#                                 "user_id": "6g7gg24e"
#                             },
#                             {
#                                 "tag": "at",
#                                 "user_id": "98a64g1g"
#                             },
#                             {
#                                 "tag": "at",
#                                 "user_id": "gg3d64bf"
#                             },
                            {
                                "tag": "at",
                                "user_id": "42685a1c"
                            }
#                 ,
#                             {
#                                 "tag": "at",
#                                 "user_id": "8c39cffc"
#                             }
                    ]
        ]
        data = {
                "msg_type": "post",
                "content": {
                    "post": {
                    "zh_cn": {
                        "title": todayhs + "门店菜品下架提报提醒",
                        "content": list_data
                    }
                }
            }
        }
        return json.dumps(data, ensure_ascii=True).encode("utf-8")
    def gen_feishu_msg_online(self,url, row,todayhs):

        list_data=[
            [{
                "tag": "text",
                                "text": "菜品上架--》提报的菜品+物料数量："+row
                            },
                            {
                                "tag": "a",
                                "text": "请查看",
                                "href": url
                            },
#                             {
#                                 "tag": "at",
#                                 "user_id": "e4c83846"
#                             },
#                             {
#                                 "tag": "at",
#                                 "user_id": "6g7gg24e"
#                             },
#                             {
#                                 "tag": "at",
#                                 "user_id": "98a64g1g"
#                             },
#                             {
#                                 "tag": "at",
#                                 "user_id": "gg3d64bf"
#                             },
                            {
                                "tag": "at",
                                "user_id": "42685a1c"
                            }
#                 ,
#                             {
#                                 "tag": "at",
#                                 "user_id": "8c39cffc"
#                             }
                    ]
        ]
        data = {
                "msg_type": "post",
                "content": {
                    "post": {
                    "zh_cn": {
                        "title": todayhs + "门店菜品上架提报提醒",
                        "content": list_data
                    }
                }
            }
        }
        return json.dumps(data, ensure_ascii=True).encode("utf-8")
    
        
    def send_feishu_msg(self,file_token,row,todayhs):
        
        # 发送飞书电子表格的地址
        url = "https://haidilao.feishu.cn/sheets/"+file_token
        jsonArr = self.gen_feishu_msg(url,row,todayhs);

        #飞书群webhook
#         url="https://open.feishu.cn/open-apis/bot/v2/hook/5b27ea3e-efed-442a-8fb1-f41653e5a111"
        url="https://open.feishu.cn/open-apis/bot/v2/hook/6e7b3958-350b-41d0-a850-8334e0cfa1cb" #测试
        #url="https://open.feishu.cn/open-apis/bot/v2/hook/5a2fc47b-937d-4f95-a674-87c6b3a24798" #测试
        # url="https://open.feishu.cn/open-apis/bot/v2/hook/f5046eeb-74e6-4c5b-a140-afa645ea607c"
        self.send_feishu_group(jsonArr,url,todayhs)
    def send_feishu_msg_online(self,file_token,row,todayhs):
        
        # 发送飞书电子表格的地址
        url = "https://haidilao.feishu.cn/sheets/"+file_token
        jsonArr = self.gen_feishu_msg_online(url,row,todayhs);

        #飞书群webhook
#         url="https://open.feishu.cn/open-apis/bot/v2/hook/5b27ea3e-efed-442a-8fb1-f41653e5a111"
        url="https://open.feishu.cn/open-apis/bot/v2/hook/6e7b3958-350b-41d0-a850-8334e0cfa1cb" #测试
        #url="https://open.feishu.cn/open-apis/bot/v2/hook/5a2fc47b-937d-4f95-a674-87c6b3a24798" #测试
        # url="https://open.feishu.cn/open-apis/bot/v2/hook/f5046eeb-74e6-4c5b-a140-afa645ea607c"
        self.send_feishu_group(jsonArr,url,todayhs)





def run(bizdatehh,todayhs,calc_time):
    input = inputData()
    sheet = feishuSheet()
    msg = sendMsg()

    #每次创建一个文件夹
    sheet.create_folder(bizdatehh)

    folder_token = sheet.get_folder("门店菜品下架提报提醒列表"+bizdatehh)

    sheet_token = sheet.create_sheet("门店菜品下架提报提醒列表",folder_token)
																									
    sheets_id = sheet.create_sheets("门店菜品下架提报提醒列表",sheet_token)
# 上架菜品监控    
    sheets_id1 = sheet.create_sheets("门店菜品上架提报提醒列表",sheet_token)
    data_list_w2 = input.get_wl_data_online(bizdatehh, bizdate)    
    if len(data_list_w2)>0:
        data_top1 = [["菜品上下架类型","上下架时间","流程状态","门店code","门店名称","大区","菜品code","菜品名称","分类","物料code","物料名称","一级物料分类","二级物料分类","是否智能开货物料","是否配置替换物料集","替换物料集信息","蜀海是否可开货","直送是否可开货","是否可加入智能物料","物料对应其他菜品","最近开货日","物料集信息","店物料处理状态","替换菜品（新增字段）","是否黑名单物料","小料台物料"]]
        data1 = data_top1 + data_list_w2

        sheet.write_sheet(sheet_token,sheets_id1,data1)
    time.sleep(5)
# 下架菜品监控          
    data_list_wl = input.get_wl_data_new(bizdatehh, bizdate)    

    if len(data_list_wl)>0:
        data_top = [["菜品上下架类型","上下架时间","流程状态","门店code","门店名称","大区","菜品code","菜品名称","分类","物料code","物料名称","一级物料分类","二级物料分类","是否智能开货物料","是否配置替换物料集","替换物料集信息","蜀海是否可开货","直送是否可开货","是否可加入智能物料","物料对应其他菜品","最近开货日","物料集信息","店物料处理状态","替换菜品（新增字段）","是否黑名单物料","小料台物料"]]
        data = data_top + data_list_wl
        sheet.write_sheet(sheet_token,sheets_id,data)    
    
    
    if len(data_list_w2)>0:   # 有内容就 发送上架飞书消息
        msg.send_feishu_msg_online(sheet_token,str(len(data_list_w2)),todayhs)     
        clunms = []
        rslt = []
        clunms.append("菜品上架"+bizdatehh)
        clunms.append(sheets_id1)
        clunms.append("菜品上架"+bizdatehh)
        clunms.append(sheet_token)
        clunms.append(calc_time)
        clunms.append('菜品上架')
        rslt.append(clunms)
        o.write_table('alg_prd.ads_shop_dish_takedown_check_token_di', rslt, partition='ds='+todayhs+',dish_type=1', create_partition=True)


    time.sleep(3)
    if len(data_list_wl)>0:   # 有内容就 发送下架飞书消息
        msg.send_feishu_msg(sheet_token,str(len(data_list_wl)),todayhs)
        
        clunms = []
        rslt = []
        clunms.append("菜品下架"+bizdatehh)
        clunms.append(sheets_id)
        clunms.append("菜品下架"+bizdatehh)
        clunms.append(sheet_token)
        clunms.append(calc_time)
        clunms.append('菜品下架')
        rslt.append(clunms)
        o.write_table('alg_prd.ads_shop_dish_takedown_check_token_di', rslt, partition='ds='+todayhs+',dish_type=0', create_partition=True)



   
   

bizdate = args['bizdate']
bizdatehh = args['bizdatehh']
todayhs = args['todayhs']
# bizdatehh = '2024032209'
# todayhs = '2024032209'

calc_time = datetime.datetime.now().strftime('%Y-%m-%d %H:%M:%S')
run(bizdatehh,todayhs,calc_time)