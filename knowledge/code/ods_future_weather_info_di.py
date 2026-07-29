# coding:utf-8
import uuid
import requests
from datetime import datetime
import traceback
from odps import ODPS

def get_json(url,headers,req_data):
    try:
        html = requests.get(url, headers=headers, data=req_data)
    except:
        print("URL错误")
        exit()
    # print("---------response status is:-------------")
    # print(html.status_code)
    # print("---------response headers are:-------------")
    # print(html.headers)
    msg = html.headers.get('X-Ca-Error-Message')
    status = html.status_code
    if status == 200:
        print("status为200，请求成功，计费1次。（status非200时都不计费）")
    else:
        if (status == 400 and msg == 'Invalid AppCode'):
            print("AppCode不正确，请到用户后台获取正确的AppCode： https://market.console.aliyun.com/imageconsole/index.htm")
        elif (status == 400 and msg == 'Invalid Path or Method'):
            print("url地址或请求的'GET'|'POST'方式不对")
        elif (status == 403 and msg == 'Unauthorized'):
            print("服务未被授权,请检查是否购买")
        elif (status == 403 and msg == 'Quota Exhausted'):
            print("套餐资源包次数已用完")
        elif (status == 500):
            print("API网关错误")
        else:
            print("参数名错误或其他错误")
            print(status)
            print(msg)
    # print("---------response body is:-------------")
    # print(html.text)
    html_json = html.json()
    return html_json

def get_data_from_odps(odps):
    sql = '''
        SELECT 
            DISTINCT area_id
        FROM alg_prd.ods_weather_store_city_baseinfo_di 
        WHERE ds=MAX_PT('alg_prd.ods_weather_store_city_baseinfo_di')
    '''
    data = []
    with odps.execute_sql(sql).open_reader(tunnel=True) as reader:
        for record in reader:
            data.append([record["area_id"]])
    return data

def odps_table(odps, table_name,part):
    """连接odps，获取相关表信息"""
    # 拿到表
    t = odps.get_table(table_name)
    # 判断是否为分区表
    if t.schema.partitions:
        t.delete_partition(part, if_exists=True)  # 指定if_exists参数，分区存在时才删除分区。
    return t

if __name__ == '__main__':
    
    table_name = 'ods_future_weather_info_di'
    bizdate = datetime.now().strftime('%Y%m%d')
    part = 'ds='+ bizdate
    area_id_list = get_data_from_odps(odps)
    appcode = "a05cd01231ed4df88c2c51820c7c7497"
    url = "https://ali-weather.showapi.com/day15"
    headers = {'Authorization': 'APPCODE ' + appcode}
    all_records = []
    i = 1
    for area_id in area_id_list:
        print('area_id',area_id)
        print('以获取区域数：',i)
        i = i+1
        req_data = {'areaid': area_id}
        html_json = get_json(url,headers,req_data)
        now_time = datetime.now()
        if html_json["showapi_res_body"]["ret_code"] == 0:
            try:
                for dayList in html_json["showapi_res_body"]["dayList"]:
                    try:
                        recode = [
                            str(uuid.uuid1()),# 数据id
                            dayList["areaCode"],# 地区code
                            dayList["areaid"],# 地区id
                            dayList["area"],# 地区名称
                            dayList["daytime"],# 预报时间
                            dayList["day_wind_direction"],# 白天风向
                            dayList["day_wind_power"],# 白天风力
                            dayList["day_weather_code"],# 白天天气编码
                            dayList["day_weather"],# 白天天气
                            dayList["day_air_temperature"],# 白天气温
                            dayList["night_wind_direction"],# 晚上风向
                            dayList["night_wind_power"],# 晚上风力
                            dayList["night_weather_code"],# 晚上天气编码
                            dayList["night_weather"],# 晚上天气
                            dayList["night_air_temperature"],# 晚上气温
                            str(now_time)# 数据写入时间
                        ]
                        all_records.append(recode)
                    except Exception as e:
                        traceback.print_exc()
                        continue
            except Exception as e:
                traceback.print_exc()
    # print(all_records)
    t = odps_table(odps, table_name, part)
    if all_records:
        with t.open_writer(partition=part, create_partition=True) as writer:
            writer.write(all_records)
    print('数据写入完成！')