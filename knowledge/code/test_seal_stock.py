'''PyODPS 3
请确保不要使用从 MaxCompute下载数据来处理。下载数据操作常包括Table/Instance的open_reader以及 DataFrame的to_pandas方法。 
推荐使用 PyODPS DataFrame（从 MaxCompute 表创建）和MaxCompute SQL来处理数据。
更详细的内容可以参考：https://help.aliyun.com/document_detail/90481.html
'''

import sys
import pandas as pd 
import pymysql
import configparser
import json,pickle,pandas,datetime
from odps import ODPS                                                                                                           
from odps import options

"""
[seal_stock_adb]
host=t4qjhmptg3m9s-ac.oceanbase.aliyuncs.com
port=3306
user=bi_ro
password=8gullGhweiIF
db=seal_stock
"""

host='t4qjhmptg3m9s-ac.oceanbase.aliyuncs.com'
port='3306'
user='bi_ro'
password='8gullGhweiIF'
db='seal_stock'
# db = 'seal_stock_adb'
#获取取数表
#连接数据库
con = pymysql.connect(read_timeout=240,
                        host=host,
                        port=int(port),
                        user=user,
                        password=password,
                        db=db,
                        charset="utf8")
cur = con.cursor(cursor=pymysql.cursors.DictCursor)
cur.execute("SELECT /*+ QUERY_TIMEOUT(500000000) */ id, shop_code, shop_name FROM seal_stock.scm_inventory limit 1")
get_df = pd.DataFrame(cur.fetchall())  # 获取结果转为dataframe
print(get_df)