'''PyODPS 3
请确保不要使用从 MaxCompute下载数据来处理。下载数据操作常包括Table/Instance的open_reader以及 DataFrame的to_pandas方法。 
推荐使用 PyODPS DataFrame（从 MaxCompute 表创建）和MaxCompute SQL来处理数据。
更详细的内容可以参考：https://help.aliyun.com/document_detail/90481.html
'''
import os,json,time
from urllib import parse
import pandas as pd
from odps import options
import datetime
import random
options.tunnel.use_instance_tunnel = True
options.tunnel.limit_instance_tunnel = False

#https://search.damai.cn/searchajax.html?keyword=&cty={city}&ctl=%E6%BC%94%E5%94%B1%E4%BC%9A&sctl=&tsg=0&st=&et=&order=1&pageSize=30&currPage={page}&tn=
def search(city,page):
    city = parse.quote(city)
    cmd = """
    curl 'https://search.damai.cn/searchajax.html?keyword=&cty={city}&ctl=%E6%BC%94%E5%94%B1%E4%BC%9A&sctl=&tsg=0&st=&et=&order=0&pageSize=50&currPage={page}&tn=' \
      -H 'authority: search.damai.cn' \
      -H 'accept: application/json, text/plain, */*' \
      -H 'accept-language: zh-CN,zh;q=0.9' \
      -H 'bx-v: 2.5.3' \
      -H 'cookie: cna=sN5uGzF1IS0CAW/FlBj4Jzj6; XSRF-TOKEN=bd9cca54-bf4f-490d-a6d9-1a657154c145; destCity=%u5168%u56FD; xlly_s=1; _samesite_flag_=true; cookie2=171ccad8a82617fbbd2b541e9f639ab7; t=6391637bbf3372c8725fe9bf188aed62; _tb_token_=ea15636b6368d; _hvn_login=18; munb=3732365379; csg=396a5efc; damai.cn_email=captainrays@gmail.com; damai.cn_nickName=%E5%BA%B7%E4%B9%90920; damai.cn_user=kLW2iebIpTKj0t59ZP11FLgG211IcuPEV7z/XBNEl40GT8bQ9g8BR6sgQwA2HPIL; damai.cn_user_new=kLW2iebIpTKj0t59ZP11FLgG211IcuPEV7z%2FXBNEl40GT8bQ9g8BR6sgQwA2HPIL; h5token=dd516e7a99b44078884187823d9bfda6_1_1; damai_cn_user=kLW2iebIpTKj0t59ZP11FLgG211IcuPEV7z%2FXBNEl40GT8bQ9g8BR6sgQwA2HPIL; loginkey=dd516e7a99b44078884187823d9bfda6_1_1; user_id=770667; _m_h5_tk=35312c7f43b5924fe06b30526e52886d_1696740325769; _m_h5_tk_enc=9f3745309397078d4bc6886522ba532b; tfstk=d3UDXy_tsY9CUJvjji3fu4vwiBj8hKgsBRLtBVHN4YkWkoIjXAAiEJ5jDiZYqA2oFEEAccHMsY22WmUg1Fca_R1jBss8GSgs79BLSwFbGStr_8W-ob227VWdpwKJam6x7oCGjeSNPQXQ9F4AiDHH1AR2Ih9dfoFqEeV7Pj7nFwMM7WarGm4NOvXZa3-exIYsa1UyfhiqNbDLPzg0r; l=fB_BbSouPL1nDSIwBO5Clurza77TuCdXGsPzaNbMiIEGC60lg4JbgUKQV7j3GL-RR8XltPTH46fH1699OR-77_HkWNDyuI50MdH2QecJLyvP.; isg=BAYG_Wp1nzNuo0tkcM3anxNuV_qIZ0oh7qvY7_AqbiqB86oNWveoMEvFyy8_20I5' \
      -H 'referer: https://search.damai.cn/search.htm?spm=a2oeg.home.category.ditem_0.591b23e1SWtzfR&ctl=%E6%BC%94%E5%94%B1%E4%BC%9A&order=1&cty=' \
      -H 'sec-ch-ua: "Google Chrome";v="117", "Not;A=Brand";v="8", "Chromium";v="117"' \
      -H 'sec-ch-ua-mobile: ?0' \
      -H 'sec-ch-ua-platform: "macOS"' \
      -H 'sec-fetch-dest: empty' \
      -H 'sec-fetch-mode: cors' \
      -H 'sec-fetch-site: same-origin' \
      -H 'user-agent: Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/117.0.0.0 Safari/537.36' \
      -H 'x-xsrf-token: bd9cca54-bf4f-490d-a6d9-1a657154c145' \
      --compressed
    """.format(city=city,page=str(page))
    rslt = os.popen(cmd).read()
    try:
        obj = json.loads(rslt)
    except:
        return None,None,None
    if "pageData" in obj and "resultData" in obj["pageData"]:
        return obj["pageData"]["resultData"],obj["pageData"]["totalPage"],obj["pageData"]["nextPage"]
    return None,None,None

def format_data(data):
    rslt = []
    for item in data:
        row = [item["actors"],item["cityname"],item["name"],item["showtime"],item["showstatus"],item["venue"]]
        rslt.append(row)
    return rslt

venue_list = ["上海体育馆"]
star_list = ["张靓颖","李健","许嵩","刘德华","五月天","周杰伦","林俊杰","薛之谦","邓紫棋","张杰","毛不易","陈奕迅","周深","华晨宇","李荣浩","张学友","张信哲","大张伟","李宗盛","TFboys","凤凰传奇","王菲","王心凌","张惠妹","蔡依林","SHE","梁静茹","周笔畅","林宥嘉"]
city_list = ["上海","东莞","中山","佛山","保定","兰州","北京","南京","南宁","南昌","南通","厦门",
"台州","合肥","哈尔滨","嘉兴","大连","天津","太原","宁波","常州","广州","廊坊","徐州",
"惠州","成都","无锡","昆明","杭州","武汉","沈阳","泉州","济南","海门","深圳","温州","烟台",
"珠海","石家庄","福州","绍兴","苏州","西安","贵阳","郑州","重庆","金华","长春","长沙","青岛","海口"]

rslt_data = []

def filter_star(data):
    rslt = []
    for row in data:
        f = row[0].split("：")
        if len(f) > 1:
            print(rslt_data)
            star_name = f[1]
            #if star_name in star_list:
            rslt.append(row)
    return rslt

#for city in city_list:
#    print(city)
#    page_idx = 1
#    total_page = 100
#    while page_idx <= total_page:
#        data,total_page,next_page = search(city,page_idx)
#        if data is None:
#            break
#        rslt_data += format_data(data)
#        if next_page == page_idx:
#            break
#        page_idx = next_page
#        time.sleep(3)

# 修改为全国范围爬取（不限制城市）
page_idx = 1
total_page = 100
while page_idx <= total_page:
    # 将 city 参数设为空字符串（表示全国）
    data, total_page, next_page = search('', page_idx)  # 关键修改：search('', page_idx)
    if data is None:
        break
    rslt_data += format_data(data)
    if next_page == page_idx:
        break
    page_idx = next_page
    time.sleep(random.uniform(10, 15))

rslt_data = filter_star(rslt_data)

bizdate = args['bizdate']
if len(rslt_data)> 0:
    print(rslt_data)
    table = o.get_table('alg_prd.ods_algo_showinfo_df')
    pt  = "ds='" + bizdate + "'"
    table.delete_partition(pt, if_exists=True)  # 存在的时候才删除
    #预测结果写到目标表
    o.write_table('alg_prd.ods_algo_showinfo_df', rslt_data, partition=pt, create_partition=True)
