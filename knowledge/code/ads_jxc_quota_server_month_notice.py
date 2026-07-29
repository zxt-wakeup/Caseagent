'''PyODPS 3
请确保不要使用从 MaxCompute下载数据来处理。下载数据操作常包括Table/Instance的open_reader以及 DataFrame的to_pandas方法。 
推荐使用 PyODPS DataFrame（从 MaxCompute 表创建）和MaxCompute SQL来处理数据。
更详细的内容可以参考：https://help.aliyun.com/document_detail/90481.html
'''

import requests
import json
import sys,os
import pandas as pd
from odps import ODPS
from odps import options
import datetime
import time
import lark_oapi as lark
from lark_oapi.api.im.v1 import *
options.tunnel.use_instance_tunnel = True
options.tunnel.limit_instance_tunnel = False


def push_server(nexmonth):

    #-----------测试
    # token: 00000da07d3c430e83ad98d8b799000f
    # server_check_url = 'https://ipms-uat.hdltest.com/hdl/app/seal/stock/order/goods/quota/shopCycleMapping/insert'

    #-----------生产
    server_check_url = 'https://ipms.haidilao.com/hdl/app/seal/stock/order/goods/quota/shopCycleMapping/insert'
    token= '757aaa4ca24449539732ee4a286e5be2'

    headers = {
        "content-type": "application/json; charset=utf-8",
        "token": token
    }
    post_data = {"quotaCycle": f"{nexmonth[:4]}-{nexmonth[4:6]}","cycleType":"MONTHLY"}
    print(post_data)
    res = requests.post(server_check_url, json=post_data, headers=headers)
    print("状态码:", res.status_code)
    print("响应内容:", res.text)  

today=args['today']
nexmonth=args['nexmonth']

push_server(nexmonth)



