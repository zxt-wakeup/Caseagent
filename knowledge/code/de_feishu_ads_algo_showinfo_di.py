from odps import ODPS                                                                                                           
from odps import options
import pandas as pd
import json
import datetime
options.tunnel.use_instance_tunnel = True
options.tunnel.limit_instance_tunnel = False
import datetime
import pymysql
import numpy as np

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


        

class feishuSheet():
    def __init__(self):
        self.tenant_access_token=get_access_token()

    def create_folder(self,year):
        tenant_access_token = self.tenant_access_token
        header = {
            "Authorization": "Bearer " + tenant_access_token 
        }
    
    
        url = "https://open.feishu.cn/open-apis/drive/v1/files/create_folder"
        data_json = json.dumps({
            "folder_token": "fldcnGmrPCur9cRUt8G3HyC7EIe" ,
            "name": "门店附近演唱会情报"+year
        })
    
        r = requests.request("POST", url, headers=header, data=data_json)
        print(r.content)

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
        print(r.text)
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
        print(r)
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
        print(r.content) 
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

    def add_range_columns(self,sheet_token,sheets_id):
        # 获取tenant_access_token
        tenant_access_token = self.tenant_access_token
        #print(tenant_access_token)

        header = {
        "content-type": "application/json",
        "Authorization": "Bearer " + tenant_access_token
        }

        data_json = {
        "dimension": {
            "sheetId": sheets_id,
            "majorDimension": "COLUMNS",
            "length":17
        }
        }
        
        url = "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/"+sheet_token+"/dimension_range"
        r = requests.post(url=url, headers=header, json=data_json) 
        print(r.content)          
        return False
    
    
    def del_rows(self,sheet_token,sheet_id,begin,end):
        print(begin,end)
        tenant_access_token = self.tenant_access_token
        
        header = {
        "content-type": "application/json",
        "Authorization": "Bearer " + tenant_access_token
        }
        
        data_json = {
            "dimension":{
                "sheetId":sheet_id,
                "majorDimension":"ROWS",
                "startIndex":begin,
                "endIndex":end
            }
        }
        
        url = "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/"+sheet_token+"/dimension_range"
        r = requests.request("DELETE",url=url, headers=header, json=data_json)    
        r = json.loads(r.content)
        
        if "code" in r and r["code"] == 0:
            return r
        return None

    def get_sheet_prop(self,sheet_token,sheet_id):
        tenant_access_token = self.tenant_access_token
        header = {
            "Authorization": "Bearer " + tenant_access_token 
        }
        url = "https://open.feishu.cn/open-apis/sheets/v3/spreadsheets/"+sheet_token+"/sheets/"+sheet_id
        r = requests.request("GET", url, headers=header)
        r = json.loads(r.content)
        print(r)
        if "code" in r and r["code"] == 0:
            prop = r["data"]["sheet"]
            row_count = prop["grid_properties"]["row_count"]
            return row_count
        return {}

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
        print(response.text)

    def set_validation(self,sheet_token,sheet_id,row):
        tenant_access_token = self.tenant_access_token
        header = {
            "Authorization": "Bearer " + tenant_access_token 
        }
    
        url = "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/"+sheet_token+"/dataValidation"
        payload = json.dumps(
                {
                    "range":sheet_id+"!AI2:AI"+row,
                    "dataValidationType":"list",
                    "dataValidation":{
                        "conditionValues":["异常（入参异常）", "异常","正常（符合预期的错误）","正常（库存充足无需开货）","正常（核查数=推荐数）","正常（允差率以内）","异常（允差率以外）"],
                        "options":{
                            "multipleValues":False,
                            "highlightValidData":True,
                            "colors":["#FB16C3","#FFB6C1","#F5DEB3","#9370DB","#4682B4","#00FF7F","#F0FFF0"]
                        }
                    }
                }
        )
        headers = {
          'Content-Type': 'application/json'
        }
        response = requests.request("POST",url, headers=header, data=payload)
        print(response.text)
    
    def set_validation_v2(self,sheet_token,sheet_id,row):
        tenant_access_token = self.tenant_access_token
        header = {
            "Authorization": "Bearer " + tenant_access_token 
        }
    
        url = "https://open.feishu.cn/open-apis/sheets/v2/spreadsheets/"+sheet_token+"/dataValidation"
        payload = json.dumps(
                {
                    "range":sheet_id+"!AI2:AI"+row,
                    "dataValidationType":"list",
                    "dataValidation":{
                        "conditionValues":["异常（入参异常）","正常（符合预期的错误）","异常（库存不足）","异常（库存充足不需要订货）","异常（今日出库量过大）","正常"],
                        "options":{
                            "multipleValues":False,
                            "highlightValidData":True,
                            "colors":["#FB16C3","#FFB6C1","#F5DEB3","#9370DB","#4682B4","#00FF7F"]
                        }
                    }
                }
        )
        headers = {
          'Content-Type': 'application/json'
        }
        response = requests.request("POST",url, headers=header, data=payload)
        print(response.text)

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

    def send_feishu_group(self,data,url):
        # webhook
        url = url
        header = {
            "Content-type": "application/json; charset=utf-8"
        }
        requests.post(url, data=data, headers=header)

    def gen_feishu_msg(self,url, data):
        t = "未来有如下演出会情报，请关注"
        for row in data:
            t += row[0] + " " + row[2] + " " + row[3]+"; \n"
        
        
        list_data=[
            [{
                "tag": "text",
                                "text": t
                            },
                            {
                                "tag": "a",
                                "text": "请查看",
                                "href": url
                            }
                    ]
        ]
        data = {
                "msg_type": "post",
                "content": {
                    "post": {
                    "zh_cn": {
                        "title": "未来7天演唱会情报",
                        "content": list_data
                    }
                }
            }
        }
        return json.dumps(data, ensure_ascii=True).encode("utf-8")
        
    def send_feishu_msg(self,file_token,data):
        
        # 发送飞书电子表格的地址
        url = "https://haidilao.feishu.cn/sheets/"+file_token
        jsonArr = self.gen_feishu_msg(url, data);
        
        #飞书群webhook
        url_list=["https://open.feishu.cn/open-apis/bot/v2/hook/9379d7f0-705d-407b-8e1c-ff914e79c066","https://open.feishu.cn/open-apis/bot/v2/hook/d17b948e-6b72-493a-924a-7a853a2172c1"]
        #url="https://open.feishu.cn/open-apis/bot/v2/hook/5a5a82c6-896e-4ff5-99cc-80fe437d8103" # 测试群 算法报警群
        for url in url_list:
            self.send_feishu_group(jsonArr,url)

    def send_warning_msg(self):
        data = {
                "msg_type": "post",
                "content": {
                    "post": {
                    "zh_cn": {
                        "title": "演唱会信息推送报警",
                        "content": [[{
                                "tag": "text",
                                "text": "演唱会信息同步海豹系统失败，请检查失败原因并重新推送"
                            }]]
                        
                        
                    }
                }
            }
        }
        content = json.dumps(data, ensure_ascii=True).encode("utf-8")

        url="https://open.feishu.cn/open-apis/bot/v2/hook/20a9d6a6-aba9-4422-be4a-f6c44e561d4b"
        self.send_feishu_group(content,url)

    def send_empty_msg(self):
        data = {
                "msg_type": "post",
                "content": {
                    "post": {
                    "zh_cn": {
                        "title": "演唱会信息推送",
                        "content": [[{
                                "tag": "text",
                                "text": "门店周围未来七天无演唱会信息"
                            }]]
                        
                        
                    }
                }
            }
        }
        content = json.dumps(data, ensure_ascii=True).encode("utf-8")

        url="https://open.feishu.cn/open-apis/bot/v2/hook/20a9d6a6-aba9-4422-be4a-f6c44e561d4b"
        self.send_feishu_group(content,url)

import math
import requests
import json
import datetime
import re

def get_store_list():
    sql = """
    select pos_store_id,store_name,longitude,latitude from cmdm.dim_pub_store_basic where ds=max_pt('cmdm.dim_pub_store_basic')
    and store_status_code = 0 and store_type = '大陆'
    """
    reader = o.execute_sql(sql).open_reader()
    df = reader.to_pandas()
    return df

def gcj02tobd09(lng, lat):
    """火星坐标系 (GCJ-02) 与百度坐标系 (BD-09) 的转换 即谷歌、高德 转 百度"""
    x_PI = 3.14159265358979324 * 3000.0 / 180.0
    z = math.sqrt(lng * lng + lat * lat) + 0.00002 * math.sin(lat * x_PI)
    theta = math.atan2(lat, lng) + 0.000003 * math.cos(lng * x_PI)
    bd_lng = z * math.cos(theta) + 0.0065
    bd_lat = z * math.sin(theta) + 0.006
    return [bd_lng, bd_lat]

def get_poi(key, types, keywords, page, city_name=None):
    """访问高德开放API获取友商数据"""
    # 设置header
    header = {'User-Agent': "Mozilla/5.0 (Windows; U; Windows NT 6.1; en-us) AppleWebKit/534.50 (KHTML, like Gecko) Version/5.1 Safari/534.50"}
    # 构建url
    if city_name == None:
        url = 'https://restapi.amap.com/v3/place/text?key={}&types={}&keywords={}&page={}&output=json'.format(key, types, keywords, page)
    else:
        url = 'https://restapi.amap.com/v3/place/text?key={}&types={}&keywords={}&page={}&output=jsn&city={}&citylimit=True'.format(key, types, keywords, page, city_name)
    print(url)
    # 用get函数请求数据
    r = requests.get(url, headers=header)
    # 设置数据的编码为'utf-8'
    r.encoding = 'utf-8'
    # 将请求得到的数据按照'utf-8'编码成字符串
    data = r.json()
    return data

def get_new_showinfo(current_date,target_date):
    # sql = """
    #     select actors,name,city_name,show_time,show_status,venue 
    #     from alg_prd.ods_algo_showinfo_df
    #     where ds = MAX_PT('alg_prd.ods_algo_showinfo_df')
    #     group by actors,name,city_name,show_time,show_status,venue
    # """
    sql = """
        select actors,name,city_name,show_time,show_status,venue 
        from alg_prd.ods_algo_showinfo_new_tmp_df
        where ds = MAX_PT('alg_prd.ods_algo_showinfo_new_tmp_df')
        group by actors,name,city_name,show_time,show_status,venue
    """   
    reader = o.execute_sql(sql).open_reader()
    df = reader.to_pandas()
 
    def parse_date(x):
        if "时间待定" in x:
            return "时间待定"
        else:
            f = re.split(r' |-|~', x) 
            pattern = r'^\d{4}\.\d{2}\.\d{2}$'
            result = re.match(pattern, f[0])
            if result:
                return f[0]
            else:
                return None
            
    df["start_date"] = df["show_time"].apply(parse_date)
    df = df[(df["start_date"] >= current_date)&(df["start_date"] <= target_date)]
    return df

def get_nearby_stores(x):
    city = x["city_name"]
    keyword = x["venue"]
    all_records = get_poi(key, type, keyword,1,city_name=city)
    near_by_stores = []
    near_by_store_ids = []
    province = ""
    if "pois" in all_records and len(all_records["pois"]) > 0:
        venue = all_records["pois"][0]
        province = "" if venue["pname"] == [] else venue["pname"]
        location = venue["location"].split(",")
        longitude = float(location[0])
        latitude = float(location[1])
        for index,row in df_store.iterrows():
            if city in row["store_name"]:
                distance = geodesic((row["latitude"],row["longitude"]), (latitude,longitude)).km
                if distance < 11:
                    near_by_stores.append(row["store_name"])
                    near_by_store_ids.append(row["pos_store_id"])
                    
    return pd.Series({'shop_id':','.join(near_by_store_ids), 'near_by_stores': ','.join(near_by_stores), 'province': province})


def parse_intelligence_msg(x):
    x["type"] = 1
    actor_name = x['actors'].split("：")[1]
    x["keyword"] = actor_name  + "_" + x["city_name"]
    x["context"] = json.dumps({"star":actor_name,"showName":x['name'],"showDate":x['show_time']},ensure_ascii=False)
    x["city"] = x["city_name"]
    x["address"] = x["venue"]
    #x["occurrence_date"] = datetime.datetime.strftime(datetime.datetime.strptime(x["start_date"],"%Y.%m.%d"),"%Y-%m-%d") if x["start_date"] != "时间待定" else None
    
    return x


def parse_all_date(date_str,last_date):
    if not ("-" in date_str or "~" in date_str):
        # 尝试解析第一种日期格式
        date_format = "%Y.%m.%d"
        date_obj = datetime.datetime.strptime(date_str.split(" ")[0], date_format)
        return date_obj.strftime("%Y-%m-%d")

    else:
        # 解析第一种格式失败，尝试解析第二种日期格式
        parts = date_str.split('-') if '-' in date_str else date_str.split('~')
        start_date_str = parts[0].strip()
        end_date_str = parts[-1].strip()

        # 确定结束日期的格式
        if len(end_date_str.split(".")) == 2:
            end_date_str = start_date_str.split(".")[0]+"."+end_date_str

        # 解析起始和结束日期
        start_date_str = str(start_date_str).strip().split(" ")[0]
        start_date = datetime.datetime.strptime(start_date_str, "%Y.%m.%d")

        end_date_str = str(end_date_str).strip().split(" ")[0]
        end_date = datetime.datetime.strptime(end_date_str, "%Y.%m.%d")
        
        # 生成日期范围列表
        date_range = [start_date + datetime.timedelta(days=x) for x in range((end_date - start_date).days + 1)]
        return ','.join([date_obj.strftime("%Y-%m-%d") for date_obj in date_range if date_obj.strftime("%Y-%m-%d") <= last_date ])

def insert_dataframe_to_mysql(df):
    con = pymysql.connect(host='t4qjhmptg3m9s.oceanbase.aliyuncs.com',
    port=3306,
    user='seal_stock',
    password='50DlROzeXXVE',
    db='seal_stock',
    charset="utf8")
    cur = con.cursor(cursor=pymysql.cursors.DictCursor)

    try:
        # Create a cursor object
        
        # Insert the DataFrame into the MySQL table
        columns = ','.join(df.columns)
        for index, row in df.iterrows():
            insert_query = f"INSERT INTO  scm_shop_intelligence ({columns}) VALUES ({', '.join(['%s'] * len(df.columns))})"
            print(insert_query)
            cur.execute(insert_query, tuple(row))

        # Commit the changes
        con.commit()

    finally:
        # Close the connection
        cur.close()

def send_warning_msg():
    pass

def send_empty_msg():
    pass

from geopy.distance import geodesic

if __name__ == '__main__':
    # odps相关参数信息
    try:
        df_store = get_store_list()
        now_time = datetime.datetime.now()
        current_date = datetime.datetime.strftime(now_time,"%Y.%m.%d")
        target_date = datetime.datetime.strftime(now_time + datetime.timedelta(days = 9),"%Y.%m.%d")
        print(current_date,target_date)

        year = args["year"]
        dd = args["dd"]
        today = args["today"]

        key = "c20bc4b52946d5bbf9e38792025656cf"
        type = "体育休闲服务"
        sheet = feishuSheet()
        msg = sendMsg()
        
        df_showinfo = get_new_showinfo(current_date,target_date)
        if df_showinfo.empty:
            data_list = []
        else:
            df_showinfo[["shop_id","near_by_stores","province"]] = df_showinfo.apply(get_nearby_stores,axis=1)
            
            if dd == '0101':
                sheet.create_folder(year)

            folder_token = sheet.get_folder("门店附近演唱会情报"+year)

            sheet_token = sheet.create_sheet("门店附近演唱会情报"+today,folder_token)
                                                                                                    
            sheets_id = sheet.create_sheets("门店附近演唱会情报",sheet_token)
            data_list = df_showinfo.values.tolist()                                       

        if len(data_list)>0:
            data_top = [["明星","演出名称","城市","演唱日期","演出状态","场馆","开始日期","场馆附近门店"]]
            data_list = data_top + data_list
            
            sheet.write_sheet(sheet_token,sheets_id,data_list)


            # 发送飞书消息
            msg.send_feishu_msg(sheet_token,data_list[1:])

            #推送情报系统    
            f_target_date = datetime.datetime.strftime(now_time + datetime.timedelta(days = 9),"%Y-%m-%d")
            df_showinfo["occurrence_date"] = df_showinfo["show_time"].apply(lambda x:parse_all_date(x,f_target_date))
            df1 = df_showinfo["occurrence_date"].str.split(',',expand=True).stack()
            df_showinfo = df_showinfo.drop('occurrence_date',axis=1)
            df1 = df1.reset_index(level = 1,drop=True).rename("occurrence_date")
            df_showinfo = df_showinfo.join(df1)

            df_intelligence = df_showinfo.apply(parse_intelligence_msg,axis=1)
            df_intelligence = df_intelligence[["type","keyword","context","province","city","address","occurrence_date","shop_id"]]
            print(df_intelligence)
            insert_dataframe_to_mysql(df_intelligence)
        else:
            msg.send_empty_msg()
    except:
        msg = sendMsg()
        #msg.send_warning_msg()
