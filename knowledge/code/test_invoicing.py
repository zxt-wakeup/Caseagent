'''
请确保不要使用从 MaxCompute下载数据来处理。下载数据操作常包括Table/Instance的open_reader以及 DataFrame的to_pandas方法。 
推荐使用 PyODPS DataFrame（从 MaxCompute 表创建）和MaxCompute SQL来处理数据。
更详细的内容可以参考：https://developer.aliyun.com/article/745029
'''
##@resource_reference{"setting_algo.conf"}
##@resource_reference{"hdl_dataworks_algo.py"}
import pymysql
from time import sleep
#from sqlalchemy import create_engine
import pandas as pd
import time
import os
import importlib,sys
importlib.reload(sys)
sys.path.append(os.path.dirname(os.path.abspath('setting_algo.conf')))
sys.path.append(os.path.dirname(os.path.abspath('hdl_dataworks_algo.py')))

from odps import ODPS                                                                                                           
from odps import options
import pandas as pd
import datetime
options.tunnel.use_instance_tunnel = True
options.tunnel.limit_instance_tunnel = False
import math


os.system('cp hdl_dataworks_algo.py hdl_utils.py')


import hdl_utils
from openpyxl.styles import Font, Border, Side
import hdl_utils
import openpyxl
from datetime import datetime,timedelta
from dateutil.relativedelta import relativedelta


_attachs = []
#初始化数据源配置信息
hdl_utils.init_setting("setting_algo.conf")

if __name__ == '__main__':
    # 创建数据库连接(需要修改)
    con = pymysql.connect(host='am-2zet96uvv8m5r3n78167320.ads.aliyuncs.com',
                          port=3306,
                          user='algo_2022',
                          password='IhURkulloGIhZz3Z%',
                          db='algo',
                          charset="utf8")
    
    # 创建游标(默认数据返回tuple,修改为dict)
    cur = con.cursor(cursor=pymysql.cursors.DictCursor)

    def sel():
        # 读取表
        get_sql = "select * from test"  # sql语句
        cur.execute(get_sql)  # 执行sql语句
        get_df = pd.DataFrame(cur.fetchall())  # 获取结果转为dataframe
        print(get_df)

    def crea():
        # 创建表
        create_sql = 'create table if not exists new(id int,value double)'
        cur.execute(create_sql)

    def into1():
        #手动插入
        data = [('q2', 'qq'), ('q3', 'qq2')]
        print(data)

        sql = "INSERT INTO `new`(`id`, `value`) VALUES(%s, %s)"
        # 循环逐条插入
        start = time.clock()
        try:
            cur.executemany(sql, data)
        except pymysql.Error as e:
            print(e)
            con.rollback()
            con.close()
            sys.exit(1)
        con.commit()
        con.close()
        end = time.clock()
        print("executemany方法用时：", end-start, "秒")


    def into2():
        #maxcompute表数据插入
        #链接odps         
        o = ODPS(access_id='LTAI5tSqfbv1qUyWkgFoTkkt', #登陆账号                                                                        
                secret_access_key='nY3XgkThPEjVdsWQLMy8y42a8p9XQA', #登陆密码                                                          
                project='uat', #odps上的项目名称                                                                                       
                endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api') #官方提供的接口 

        sql_w = """
        SELECT  store_code,ds FROM alg_prd.ods_future_weather_week_di WHERE ds = 20221220 limit 10
        """

        reader_w = o.execute_sql(sql_w).open_reader()
        data_w = [] 
        for record in reader_w:
            data_w.append([record[i] for i in range(len(record))])

        df_w = pd.DataFrame(data_w)
        #df_w.columns = ["store_code","ds"]
        #df_w = list(df_w)
        print(data_w)

        sql = "INSERT INTO `new`(`id`, `value`) VALUES(%s, %s)"
        # 循环逐条插入
        start = time.clock()
        try:
            cur.executemany(sql, data_w)
        except pymysql.Error as e:
            print(e)
            con.rollback()
            con.close()
            sys.exit(1)
        con.commit()
        con.close()
        end = time.clock()
        print("executemany方法用时：", end-start, "秒")

    into2()
    sleep(10)
    into1()



