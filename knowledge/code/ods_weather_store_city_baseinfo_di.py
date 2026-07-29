# coding:utf-8
import uuid
import requests
from datetime import datetime
import traceback
from odps import ODPS

def get_json(url, headers, req_data):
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
            store_code,
            store_name,
            latitude,
            longitude,
            store_address
        FROM cmdm.dim_pub_store_basic 
        WHERE ds=MAX_PT('cmdm.dim_pub_store_basic')
        AND store_type = '大陆'
        AND latitude IS NOT NULL
        AND longitude IS NOT NULL
    '''
    data = []
    with odps.execute_sql(sql).open_reader(tunnel=True) as reader:
        for record in reader:
            data.append([record["store_code"],record["store_name"],record["latitude"],record["longitude"],record["store_address"]])
    return data

def odps_table(odps, table_name, part):
    # 拿到表
    t = odps.get_table(table_name)
    # 判断是否为分区表
    if t.schema.partitions:
        t.delete_partition(part, if_exists=True)  # 指定if_exists参数，分区存在时才删除分区。
    return t

if __name__ == '__main__':
    table_name = 'ods_weather_store_city_baseinfo_di'
    bizdate = args['bizdate']
    part = 'ds=' + bizdate
    store_info_list = get_data_from_odps(odps)
    url = "https://ali-weather.showapi.com/gps-to-weather"
    appcode = "a05cd01231ed4df88c2c51820c7c7497"
    headers = {'Authorization': 'APPCODE ' + appcode}
    all_records = []
    i = 1
    for store_code,store_name,latitude,longitude,store_address in store_info_list:
        print(store_code,'-',store_name)
        print('以获取门店数：',i)
        i = i+1
        req_data = {
            'from': '5',
            'lat': latitude,
            'lng': longitude,
            'need3HourForcast': '0',
            'needAlarm': '0',
            'needHourData': '0',
            'needIndex': '0',
            'needMoreDay': '1'
        }
        html_json = get_json(url, headers, req_data)
        now_time = datetime.now()
        if html_json["showapi_res_body"]["ret_code"] == 0:
            try:
                cityInfo = html_json["showapi_res_body"]["cityInfo"]
                record = [
                    str(uuid.uuid1()),
                    store_code,
                    store_name,
                    latitude,
                    longitude,
                    store_address,
                    cityInfo['c9'],# 城市所在国家中文名
                    cityInfo['c7'],# 城市所在省中文名
                    cityInfo['c5'],# 城市所在市中文名
                    cityInfo['c3'],# 区域名称
                    cityInfo['c1'],# 区域id
                    cityInfo['c0'],# 区域编码
                    cityInfo['latitude'],# 纬度
                    cityInfo['longitude'],# 经度
                    cityInfo['c15'],# 海拔
                    cityInfo['c12'],# 邮编
                    now_time
                ]
                all_records.append(record)
            except Exception as e:
                traceback.print_exc()
    # print(all_records)
    t = odps_table(odps, table_name, part)
    if all_records:
        with t.open_writer(partition=part, create_partition=True) as writer:
            writer.write(all_records)
    print('数据写入完成！')
