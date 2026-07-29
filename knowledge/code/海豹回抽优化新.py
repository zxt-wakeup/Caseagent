import pymysql
from time import sleep
# from sqlalchemy import create_engine
import pandas as pd
import time
import os
import importlib, sys

from odps import ODPS
from odps import options
import pandas as pd
import json
import datetime

import math

"""
实现解析海豹配置的开货信息，替换飞书配置
"""


# 创建数据库连接(需要修改)
from odps import ODPS
from odps import options
import requests
import pandas as pd
import json, datetime
import time



def fetch(sql):
    o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd',
             # 登陆账号
             secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB',
             # 登陆密码
             project='uat',
             # odps上的项目名称
             endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api')  # 官方提供的接口
    # table = self.conf.get(section="input_table", option="history_recommend")
    # 获取取数表
    data = []
    with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
        data = reader.to_pandas()
    get_df = pd.DataFrame(data)
    return get_df

class conf_parser():
    def __init__(self, conf_name):

        self.conf_name = conf_name

        self.key_fields = ["store_code", "shop_name", "material_code", "parent_category_name"]
        #         self.key_fields_java = {'shopDtos':'store_code','materialDtos':'material_code','parentCategoryName':'parent_category_name'}
        self.key_fields_java = {'shopDtos': 'store_code', 'categotyDtos': 'category_id',
                                'materialDtos': 'material_code'}

        # con = pymysql.connect(
        #     read_timeout=240,
        #     host='t4qjhmptg3m9s-ac.oceanbase.aliyuncs.com',
        #     port=3306,
        #     user='bi_ro',
        #     password='8gullGhweiIF',
        #     db='seal_stock')
        #
        # # 创建游标(默认数据返回tuple,修改为dict)
        # self.cur = con.cursor(cursor=pymysql.cursors.DictCursor)

    def conf2classname(self, s):
        rslt = ""
        flag = 1
        for i in s:
            if flag == 1:
                rslt += i.upper()
                flag = 0
            else:
                if i == "_":
                    flag = 1
                else:
                    rslt += i
        return rslt

    def classname2conf(self, s):
        rslt = ""
        for i in s:
            if i.upper() == i:
                rslt += "_"
                rslt += i.lower()
            else:
                rslt += i
        return rslt

    def get_conf(self):
        # 读取表
        get_sql = "select alias_code,field_type from alg_prd.src_scm_config_field_mapping where ds= max_pt('alg_prd.src_scm_config_field_mapping')  and config_id in (select id from alg_prd.src_scm_config_field_type where  ds =max_pt('alg_prd.src_scm_config_field_type')  and config_code='" + self.conf_name + "') order by sort"  # sql语句
        df = fetch(get_sql)
        return df

    def get_field_split_sql(self, conf_info):
        field_list = conf_info["alias_code"].tolist()
        str_sql_field = ""
        str_sql_join = ""
        idx = 1
        for f in field_list:
            if idx != 1:
                str_sql_field += ", "
            t = "t" + str(idx)
            str_sql_field += (
                    "a." + f + " as " + f) if not f in self.key_fields_java.keys() else "replace(replace(replace(substring_index(substring_index(a.{f}, ',', {t}.help_topic_id-10000 ), ',', - 1),'{s}',''),'[',''),']','') as {f1}".format(
                t=t, f=f, f1=self.key_fields_java[f], s='"')

            if f in self.key_fields_java.keys():
                str_sql_join += " INNER JOIN (select *,'1' as tag from alg_prd.src_bi_tab_help_topic where ds= max_pt('alg_prd.src_bi_tab_help_topic')) {t} ON  a.tag = {t}.tag and ({t}.help_topic_id-10000) <= (length(a.{f}) - length(REPLACE(a.{f}, ',', '')) + 1)".format(
                    t=t, f=f)
            idx += 1

        str_field_sql = "split_data as (select " + str_sql_field + " FROM (select *,'1' as tag from base) a " + str_sql_join + " )\n"
        return str_field_sql

    def get_order_base_sql(self):
        sql = """
        order_base as (
            SELECT 
            pos_store_id as store_code,
            shop_name,
            material_code,
            material_name,
            category_name,
            parent_category_name,
            category_id
            FROM 
            (SELECT
                  pos_store_id,
                  shop_name,
                  material_code,
                  material_name,
                  category_id,
                  category_name,
                  parent_category_id,
                  parent_category_name,
                  material_base_unit_code,
                  material_base_unit_name,
                  stock_days,
                  work_time,
                  ds
                 FROM alg_prd.ads_openstore_material_df
                 WHERE ds = max_pt('alg_prd.ads_openstore_material_df'))
        GROUP BY  pos_store_id,shop_name,material_code,material_name,category_name,parent_category_name,category_id
        )\n
        """
        return sql

    def get_store_material_sql(self, conf_info):
        field_list = conf_info.values.tolist()
        ####此写法关联条件不走索引，数据量大会引发查询超时
        # idx = 1
        # sql_join = " join_data as (SELECT t.*,a.priority "
        # for f in field_list:
        #     if f[1] == 1:
        #         sql_join+=",a.{f} as {f2}".format(f=f[0], f2=self.classname2conf(f[0]))
        # sql_join += " FROM split_data a INNER JOIN order_base t ON "
        # for f in field_list:
        #     if f[0] in self.key_fields_java and self.key_fields_java[f[0]] in self.key_fields:
        #         t = "t" + str(idx)
        #         if idx != 1:
        #             sql_join += " AND "
        #         sql_join += " (TRIM(a.{f}) = '*' OR TRIM(a.{f}) = TRIM(t.{f}))".format(t=t,f=self.key_fields_java[f[0]])
        #         idx += 1
        # sql_join += ")\n"

        sql_join = " join_data1 as (SELECT t.*,a.priority "
        for f in field_list:
            if f[1] == 1:
                sql_join += ",a.{f} as {f2}".format(f=f[0], f2=self.classname2conf(f[0]))
        sql_join += " FROM  (select *,'1' as tag from split_data) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and "
        sql_join += " (TRIM(a.{f}) = TRIM(t.{f}))".format(f='store_code')
        sql_join += " AND "
        sql_join += " (TRIM(a.{f}) = TRIM(t.{f}))".format(f='material_code')
        sql_join += ")\n"

        sql_join += ", join_data2 as (SELECT t.*,a.priority "
        for f in field_list:
            if f[1] == 1:
                sql_join += ",a.{f} as {f2}".format(f=f[0], f2=self.classname2conf(f[0]))
        sql_join += " FROM  (select *,'1' as tag from split_data) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  "
        sql_join += " (TRIM(a.{f}) = '*' )".format(f='store_code')
        sql_join += " AND "
        sql_join += " (TRIM(a.{f}) = '*' )".format(f='category_id')
        sql_join += " AND "
        sql_join += " (TRIM(a.{f}) = '*' )".format(f='material_code')
        sql_join += ")\n"

        sql_join += ", join_data3 as (SELECT t.*,a.priority "
        for f in field_list:
            if f[1] == 1:
                sql_join += ",a.{f} as {f2}".format(f=f[0], f2=self.classname2conf(f[0]))
        sql_join += " FROM  (select *,'1' as tag from split_data) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and "
        sql_join += " (TRIM(a.{f}) = '*' )".format(f='store_code')
        sql_join += " AND "
        sql_join += " (TRIM(a.{f}) = TRIM(t.{f}))".format(f='material_code')
        sql_join += ")\n"

        sql_join += ", join_data4 as (SELECT t.*,a.priority "
        for f in field_list:
            if f[1] == 1:
                sql_join += ",a.{f} as {f2}".format(f=f[0], f2=self.classname2conf(f[0]))
        sql_join += " FROM  (select *,'1' as tag from split_data) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and "
        sql_join += " (TRIM(a.{f}) = TRIM(t.{f}))".format(f='store_code')
        sql_join += " AND "
        sql_join += " (TRIM(a.{f}) = '*' )".format(f='category_id')
        sql_join += " AND "
        sql_join += " (TRIM(a.{f}) = '*')".format(f='material_code')
        sql_join += ")\n"

        sql_join += ", join_data5 as (SELECT t.*,a.priority "
        for f in field_list:
            if f[1] == 1:
                sql_join += ",a.{f} as {f2}".format(f=f[0], f2=self.classname2conf(f[0]))
        sql_join += " FROM  (select *,'1' as tag from split_data) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and "
        sql_join += " (TRIM(a.{f}) = '*')".format(f='store_code')
        sql_join += " AND "
        sql_join += " (TRIM(a.{f}) = TRIM(t.{f}))".format(f='category_id')
        sql_join += " AND "
        sql_join += " (TRIM(a.{f}) = '*')".format(f='material_code')
        sql_join += ")\n"

        sql_join += ", join_data6 as (SELECT t.*,a.priority "
        for f in field_list:
            if f[1] == 1:
                sql_join += ",a.{f} as {f2}".format(f=f[0], f2=self.classname2conf(f[0]))
        sql_join += " FROM  (select *,'1' as tag from split_data) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and "
        sql_join += " (TRIM(a.{f}) = TRIM(t.{f}))".format(f='store_code')
        sql_join += " AND "
        sql_join += " (TRIM(a.{f}) = TRIM(t.{f}))".format(f='category_id')
        sql_join += " AND "
        sql_join += " (TRIM(a.{f}) = '*')".format(f='material_code')
        sql_join += ")\n"
        return sql_join

    def get_prority_sql(self, conf_info):
        field_list = conf_info.values.tolist()
        sql = "SELECT shop_name,material_code,json_object("
        dic_value = {}
        idx = 1
        for f in field_list:
            if f[1] == 1:
                if idx != 1:
                    sql += ","
                sql += "\'{f}\',{f}".format(f=self.classname2conf(f[0]))
                idx += 1
        sql += ") as {classes}".format(classes=self.conf_name)
        sql += """
            from
            (
            select a.*, row_number() over(partition by shop_name,material_code order by priority desc) rn from join_data a
            ) a where rn = 1
        """
        # sql = "select * from join_data"
        return sql

    def get_config_data_sql(self):
        sql = '''SELECT * FROM join_data1
	                UNION 
                SELECT * FROM join_data2
	                UNION
                SELECT  * FROM join_data3
	                UNION 
                SELECT  * FROM join_data4
                    UNION 
                SELECT  * FROM join_data5
                    UNION 
                SELECT  * FROM join_data6
        '''
        return sql

    def get_prority_info_data(self, df):
        df = df.merge(df.groupby(["shop_name", "material_code"]).priority.max().reset_index())
        return df

    def get_conf_sql(self, conf_info):
        field_list = conf_info["alias_code"].tolist()
        # fields = ','.join(["config_values_json->>'$." + f + "' as " + f for f in field_list])
        fields = ','.join([
            "get_json_object(config_values_json, '$.{0}') as {0}".format(f)
            for f in field_list
        ])

        sql = """
            with base as (
            select {fields}
            from alg_prd.src_scm_config_field_value_group
            where ds=max_pt('alg_prd.src_scm_config_field_value_group')  and config_id in (select id from alg_prd.src_scm_config_field_type where ds =max_pt('alg_prd.src_scm_config_field_type')  and config_code='{conf_name}')
            and status = 0
            and  get_json_object(config_values_json, '$.status') = '0')\n
        """.format(fields=fields, conf_name=self.conf_name)

        return sql

    def gen_sql(self, conf_info):
        # 取出配置数据
        sql = self.get_conf_sql(conf_info)
        # 将配置数据按key展开
        sql += "," + self.get_field_split_sql(conf_info)
        # 取店物料base集合
        sql += "," + self.get_order_base_sql()
        # 通过join变成店物料维度
        sql += "," + self.get_store_material_sql(conf_info)
        # 获取所有配置数据
        sql += self.get_config_data_sql()
        print(sql)
        # self.cur.execute(sql)  # 执行sql语句
        # df = pd.DataFrame(self.cur.fetchall())  # 获取结果转为dataframe
        df = fetch(sql)
        df.pop('tag')
        # 取优先级最高的那条
        df = self.get_prority_info_data(df)

        return df


from datetime import datetime
current_time = datetime.now()
# cp = conf_parser("shuiweixian")
# df = cp.gen_sql(cp.get_conf())

# end_time = datetime.now()
# duration = end_time-current_time
# print("耗时",duration.total_seconds(),"秒")

# df.to_csv('shuiweixian.txt')
class1 = conf_parser('tarinvthreshold')
conf = class1.get_conf()
data = class1.gen_sql(conf)
end_time = datetime.now()
duration = end_time-current_time
print("耗时",duration.total_seconds(),"秒")