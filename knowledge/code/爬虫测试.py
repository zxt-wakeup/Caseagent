import datetime
import os
import sys
from datetime import datetime
import requests
import json
import time  # 导入time模块
import csv  # 导入 csv 模块
import random
import numpy as np
import pandas as pd



# 打印
def printf(text, userId=''):
    ti = datetime.now().strftime('%Y-%m-%d %H:%M:%S.%f')
    print(f'[{ti}][{userId}]: {text}')
    sys.stdout.flush()

# 随机生成8位数字
def generate_random_digits(length=8):
    """Generate a string of random digits of specified length."""
    return ''.join([str(random.randint(0, 9)) for _ in range(length)])

# 获取毫秒时间戳
def timestamp():
        # 获取当前时间
    now = datetime.now()

    # 转换为毫秒时间戳
    timestamp_ms = int(now.timestamp() * 1000)
    
    return timestamp_ms

def is_less_than_3_5km(distance_str):
    """
    判断给定的距离是否小于3.5公里。

    :param distance_str: 表示距离的字符串，单位可以是m（米）或km（千米）。
    :return: 如果距离小于3.5公里，返回True；否则返回False。
    """
    # 检查单位并提取数值
    if 'km' in distance_str:
        distance = float(distance_str.replace('km', ''))
    elif 'm' in distance_str:
        distance = float(distance_str.replace('m', '')) / 1000  # 将米转换为公里
    else:
        raise ValueError("距离字符串格式不正确。应包含单位'm'或'km'。")

    # 判断距离是否小于1公里
    return distance < 3.5

# 读取cookie文件使用
def getFileContent(path):
    if os.path.exists(path) and os.path.isfile(path):
        with open(path, 'r') as f:
            content = f.read()
        return content
    else:
        raise Exception(f'无法找到文件：{path}')


def getShopList(sortType, pageIndex, headers, latitude, longitude,poi_name,poi_address):
    """
    获取当前经纬和‘羊肉串’相关的门店，根据距离排序
    sortType为5时是按距离排序
    pageIndex为分页页数
    """
    url = f'https://i.waimai.meituan.com/openh5/search/globalpage?_={timestamp()}&yodaReady=h5&csecplatform=4&csecversion=2.4.0'
    
    data = {
        'optimus_code': '10',
        'optimus_risk_level': '71',
        'keyword': '羊肉串',
        'page_index': pageIndex,
        'wm_order_channel': 'default',
        'req_time': timestamp(),
        'search_global_id': generate_random_digits(),
        'wm_latitude': latitude,
        'wm_longitude': longitude,
        'search_latitude': latitude,
        'search_longitude': longitude,
        'wm_actual_latitude': latitude,
        'wm_actual_longitude': longitude,
        'wm_did': '',
        'gaoda_id': '0',
        'latitude': '',
        'longitude': '',
        'weien_id': '0',
        'wm_ctype': 'openapi',
        'wm_dtype': 'openapi',
        'app_model': '0',
        'page_size': '20',
        'show_mode': '100',
        'sort_type': '0',
        'query_type': '0',
        'wm_channel': '8',
        'wm_visitid': '',
        'entrance_id': '0',
        'ref_list_id': '',
        'wm_dversion': '4.0.0',
        'word_source': '',
        'personalized': '1',
        'rank_list_id': '',
        'category_type': '0',
        'search_cursor': '0',
        'search_source': '0',
        'wm_appversion': '4.0.0',
        'is_fix_keyword': 'false',
        'product_tag_id': '',
        'search_page_type': '0',
        'sub_category_type': '0',
        'origin_guide_query': '',
        'slider_select_data': '',
        'activity_filter_codes': '',
        'dcContinerInstanceInfo': '',
        'product_card_page_index': '0',
        'utm_campaign': 'AwaimaiBwaimai',
        'utm_term': '40000',
        'utm_source': '8',
        'utm_medium': 'openapi',
        'wmUuidDeregistration': '0',
        'wmUserIdDeregistration': '0'
    }
    
    nextPage = False

    res = requests.post(url=url, headers=headers, data=data, timeout=5)

    if res.status_code != 200:
        printf("getShopList:"+ str(res.status_code))
        return
    response_data = res.json()
    
    #存储数据
    data_shop_list = []
    # 获取门店列表
    module_list = response_data['data']['module_list']
    for moduleDetail in module_list:
        shop_attribute = []
        detail = json.loads(moduleDetail['string_data'])
        
        shop_attribute.append(detail['id']) 
        shop_attribute.append(detail['poi_id_str']) 
        shop_attribute.append(detail['name']) # 商店名称
        shop_attribute.append(detail['month_sales_tip'])  # 月销售
        shop_attribute.append(detail['average_price_tip'])  # 人均消费
        shop_attribute.append(detail['distance'])  # 距离
        shop_attribute.append(poi_name)  # 距离
        shop_attribute.append(poi_address)  # 距离
        
        data_shop_list.append(shop_attribute)
        
            
        # 在这里检查最后一个门店的距离是否小于1km
        last_module_detail = module_list[-1]  # 获取最后一个门店详情
        last_detail = json.loads(last_module_detail['string_data'])
        last_distance_str = last_detail['distance']  # 获取距离字符串

        # 调用is_less_than_1km来判断距离
        if is_less_than_3_5km(last_distance_str):
            nextPage = True
        else:
            nextPage = False
    
    
    # 如果最后一个门店的距离小于3.5km，递归调用获取下一页数据
    if nextPage: 
        time.sleep(5)  # 睡眠5秒
        getShopList(sortType, pageIndex + 1, headers, latitude, longitude,poi_name,poi_address)
    
    return data_shop_list

def getShopDetails(data_shop, headers,latitude, longitude):
    """
    根据id获取门店商品详情，大类-商品结构
    大类列表字段：food_spu_tags
    商品列表字段：spus
    """
    print(data_shop)
    id,poiStr,shop_name,poi_name,poi_address = data_shop[0],data_shop[1],data_shop[2],data_shop[6],data_shop[7]
    
    url = 'https://i.waimai.meituan.com/openapi/v1/poi/food?_=1708336947823&yodaReady=h5&csecplatform=4&csecversion=2.4.0'
    
    data = {
        "optimus_code": "10",
        "optimus_risk_level": "71",
        "geoType": "2",
        "wm_poi_id": id,
        "poi_id_str": poiStr,
        "product_spu_id": "-1",
        "source": "shoplist",
        "platform": "3",
        "partner": "4",
        "riskLevel": "71",
        "optimusCode": "10",
        "wm_ctype": "openapi",
        "wm_appversion": "4.0.0",
        "wm_order_channel": "default",
        "link_identifier_info": "",
        "wm_latitude": latitude,
        "wm_longitude": longitude,
        "wm_actual_latitude": latitude,
        "wm_actual_longitude": longitude,
        "wmUuidDeregistration": "0",
        "wmUserIdDeregistration": "0"
    }
    
    res = requests.post(url=url, headers=headers, data=data, timeout=5)
    
    if res.status_code != 200:
        printf("getShopDetails:"+str(res.status_code))
        return
    
    response_data = res.json()
    foodList = response_data['data']['food_spu_tags']
    
    shop_detali_list = []
    for category in foodList:
        for product in category['spus']:
            shop_detail_attribute = []
            shop_detail_attribute.append(shop_name)
            shop_detail_attribute.append(poi_name)
            shop_detail_attribute.append(poi_address)
            shop_detail_attribute.append(product['name'])
            shop_detail_attribute.append(product['unit'])
            shop_detail_attribute.append(product['min_price'])
            shop_detail_attribute.append(product['month_saled_content'])
            shop_detali_list.append(shop_detail_attribute)
        
    return shop_detali_list

if __name__ == '__main__':

    cookie = 'wm_order_channel=default; utm_source=; au_trace_key_net=default; _lx_utm=utm_source%253D60066; WEBDFPID=97x2v13wwvzy5uzw124x20249612v82w81wx5yuz5xv979589330z265-2023762909947-1708402909777SMKUEMM75613c134b6a252faa6802015be905512175; _lxsdk_cuid=18dc4bfa301c8-08d78b8148ea8d-1e525637-384000-18dc4bfa301c8; isIframe=false; terminal=i; w_utmz="utm_campaign=(direct)&utm_source=5000&utm_medium=(none)&utm_content=(none)&utm_term=(none)"; w_visitid=af14f27e-3e0f-43c4-9669-637153e99843; iuuid=0BD70CFC7EC63D0DCA5250512F9D3975E0969652B83E76902B1A1B54C50B2139; _lxsdk=0BD70CFC7EC63D0DCA5250512F9D3975E0969652B83E76902B1A1B54C50B2139; openh5_uuid=0BD70CFC7EC63D0DCA5250512F9D3975E0969652B83E76902B1A1B54C50B2139; uuid=0BD70CFC7EC63D0DCA5250512F9D3975E0969652B83E76902B1A1B54C50B2139; openh5_uuid=0BD70CFC7EC63D0DCA5250512F9D3975E0969652B83E76902B1A1B54C50B2139; channelType={%22default%22:%220%22}; token=AgFsIMdvVz2_3x7WSIeVyfGOqEXomI_i7XmmCHepBkdkpr51AO0dAuFpagkzDqqxEtXxHHCqXcK3bgAAAAALHgAAC6yFlZ4pgBqvB6sXLMeOvnT0UNiAkw9Vg6Ri0ieLLNK1yg6PwPMWu7Jj2tJjIUBY; mt_c_token=AgFsIMdvVz2_3x7WSIeVyfGOqEXomI_i7XmmCHepBkdkpr51AO0dAuFpagkzDqqxEtXxHHCqXcK3bgAAAAALHgAAC6yFlZ4pgBqvB6sXLMeOvnT0UNiAkw9Vg6Ri0ieLLNK1yg6PwPMWu7Jj2tJjIUBY; oops=AgFsIMdvVz2_3x7WSIeVyfGOqEXomI_i7XmmCHepBkdkpr51AO0dAuFpagkzDqqxEtXxHHCqXcK3bgAAAAALHgAAC6yFlZ4pgBqvB6sXLMeOvnT0UNiAkw9Vg6Ri0ieLLNK1yg6PwPMWu7Jj2tJjIUBY; userId=1792201118; u=1792201118; isid=AgFsIMdvVz2_3x7WSIeVyfGOqEXomI_i7XmmCHepBkdkpr51AO0dAuFpagkzDqqxEtXxHHCqXcK3bgAAAAALHgAAC6yFlZ4pgBqvB6sXLMeOvnT0UNiAkw9Vg6Ri0ieLLNK1yg6PwPMWu7Jj2tJjIUBY; w_uuid=8mGdCg3AfqdfpAEBYRb0cur_GOwELy1wn62EtAqc2jw2syZDWYQyG810krb7S9ZK; lt=AgFsIMdvVz2_3x7WSIeVyfGOqEXomI_i7XmmCHepBkdkpr51AO0dAuFpagkzDqqxEtXxHHCqXcK3bgAAAAALHgAAC6yFlZ4pgBqvB6sXLMeOvnT0UNiAkw9Vg6Ri0ieLLNK1yg6PwPMWu7Jj2tJjIUBY; n=akM708313457; utm_source=0; wx_channel_id=0; w_token=AgFsIMdvVz2_3x7WSIeVyfGOqEXomI_i7XmmCHepBkdkpr51AO0dAuFpagkzDqqxEtXxHHCqXcK3bgAAAAALHgAAC6yFlZ4pgBqvB6sXLMeOvnT0UNiAkw9Vg6Ri0ieLLNK1yg6PwPMWu7Jj2tJjIUBY; webp=1; w_cid=513231; w_cpy=abaxian; w_cpy_cn="%E9%98%BF%E5%9D%9D%E5%8E%BF"; JSESSIONID=mt360rtru49119982ltctjn5f; __mta=109534266.1708404130295.1708404134247.1708404134248.4; w_actual_lat=39984908; w_actual_lng=116473013; w_addr=%E9%9D%92%E5%B2%9B%E9%81%87%E8%A7%81%C2%B7%E6%B5%B7%E6%B5%B7%E6%99%AF%E8%89%BA%E6%9C%AF%E9%85%92%E5%BA%97(%E9%87%91%E6%B2%99%E6%BB%A9%E5%94%90%E5%B2%9B%E6%B9%BE%E5%BA%97); _lxsdk_s=18dc4bfa1c8-aef-749-e35%7C890524886%7C78'
    data_list = [['商家名称','海底捞门店名称','海底捞门店地址','菜品名称','菜品单位','菜品价格','菜品月售']]
    
    if len(cookie) == 0:
        print("没有读取到cookie")
        sys.exit()

    headers = {
        "User-Agent": "Mozilla/5.0 (iPhone; CPU iPhone OS 16_6 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/16.6 Mobile/15E148 Safari/604.1",
        "accept": "application/json",
        "Accept-Encoding": "gzip, deflate, br",
        "Accept-Language": "zh-CN,zh;q=0.9,en;q=0.8,ja;q=0.7",
        "Content-Type": "application/x-www-form-urlencoded",
        "Sec-Fetch-Site": "same-site",
        "Sec-Fetch-Mode": "cors",
        "Sec-Fetch-Dest": "empty",
        "Referer": "https://h5.waimai.meituan.com/",
        "Cookie": cookie
    }
    
    latitude = "31183397" # 维度
    longitude = "121392888" # 经度
    poi_name = "上海一店"
    poi_address = "上海市闵行区 吴中路1100号(近万源路)"
    sortType = 5 # 排序模式
    pageIndex = 0 # 页数

    # 获取当前经纬和‘羊肉串’相关的门店，根据距离排序
    data_shop_list = getShopList(sortType=sortType,
                      pageIndex=pageIndex,
                      headers=headers,
                      latitude=latitude,
                      longitude=longitude,
                      poi_name=poi_name,
                      poi_address=poi_address
                           )

    #遍历获取门店中的商品信息
    for data_shop in data_shop_list:
        # 根据id获取门店商品详情
        shop_detali_list = getShopDetails(data_shop = data_shop,
                                  headers=headers,
                                  latitude=latitude,
                                  longitude=longitude)
        data_list = data_list+shop_detali_list
        time.sleep(10)
    print(data_list)

    df = pd.DataFrame(data_list, columns=['商家名称','海底捞门店名称','海底捞门店地址','菜品名称','菜品单位','菜品价格','菜品月售'])

    # 将DataFrame导出到CSV
    df.to_csv('/Users/ljie/Desktop/output.csv', index=False)
