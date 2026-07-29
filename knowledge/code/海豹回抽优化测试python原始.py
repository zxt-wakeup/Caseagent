'''PyODPS 3
请确保不要使用从 MaxCompute下载数据来处理。下载数据操作常包括Table/Instance的open_reader以及 DataFrame的to_pandas方法。 
推荐使用 PyODPS DataFrame（从 MaxCompute 表创建）和MaxCompute SQL来处理数据。
更详细的内容可以参考：https://help.aliyun.com/document_detail/90481.html
'''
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
import json
import datetime
options.tunnel.use_instance_tunnel = True
options.tunnel.limit_instance_tunnel = False
import math


"""
实现解析海豹配置的开货信息，替换飞书配置
"""

# 创建数据库连接(需要修改)


class conf_parser():
    def __init__(self,conf_name):
        
        self.conf_name = conf_name
        
        self.key_fields = ["store_code","shop_name","material_code","parent_category_name"]
#         self.key_fields_java = {'shopDtos':'store_code','materialDtos':'material_code','parentCategoryName':'parent_category_name'}
        self.key_fields_java = {'shopDtos':'store_code','categotyDtos':'category_id','materialDtos':'material_code'}
        
        con = pymysql.connect(
                          read_timeout=240,
                          host='t4qjhmptg3m9s-ac.oceanbase.aliyuncs.com',
                          port=3306,
                          user='bi_ro',
                          password='8gullGhweiIF',
                          db='seal_stock')

        # 创建游标(默认数据返回tuple,修改为dict)
        self.cur = con.cursor(cursor=pymysql.cursors.DictCursor)
        
    def conf2classname(self,s):
        rslt = ""
        flag = 1
        for i in s:
            if flag == 1:
                rslt += i.upper()
                flag = 0
            else:
                if i=="_":
                    flag = 1
                else:
                    rslt += i
        return rslt
    
    def classname2conf(self,s):
        rslt = ""
        for i in s:
            if i.upper()==i:
                rslt += "_"
                rslt += i.lower()
            else:
                rslt += i
        return rslt

    def get_conf(self):
        # 读取表
        get_sql = "select alias_code,field_type from scm_config_field_mapping where config_id in (select id from scm_config_field_type where config_code='"+self.conf_name+"') order by sort"  # sql语句
        self.cur.execute(get_sql)  # 执行sql语句
        df = pd.DataFrame(self.cur.fetchall())  # 获取结果转为dataframe
        return df
    
    def get_field_split_sql(self,conf_info):
        field_list = conf_info["alias_code"].tolist()
        str_sql_field = ""
        str_sql_join = ""
        idx = 1
        for f in field_list:
            if idx!=1:
                    str_sql_field += ", "
            t = "t"+str(idx)
            str_sql_field += ("a."+f+" as "+f) if not f in self.key_fields_java.keys() else "replace(replace(replace(substring_index(substring_index(a.{f}, ',', {t}.help_topic_id-10000 ), ',', - 1),'{s}',''),'[',''),']','') as {f1}".format(t=t,f=f,f1=self.key_fields_java[f],s='"')
              
            if f in self.key_fields_java.keys():
                  str_sql_join += " INNER JOIN bi_tab_help_topic {t} ON ({t}.help_topic_id-10000) <= (length(a.{f}) - length(REPLACE(a.{f}, ',', '')) + 1)".format(t=t,f=f)
            idx += 1
                
        str_field_sql = "split_data as (select " + str_sql_field + " FROM base a " + str_sql_join +" )\n"
        return str_field_sql
    
    def get_order_base_sql(self):
        sql = """
        order_base as (
            SELECT x.pos_store_id as store_code,
            x.shop_name,
            x.material_code,
            z.material_name,
            x.category_name,
            category_id,
            x.parent_category_name
            FROM 
            (SELECT a.shop_id AS pos_store_id,
            a.shop_name,
            a.material_code,
            b.category_id,
            b.category_name,
            b.parent_category_id,
            b.parent_category_name,
            a.stock_days
            FROM scm_open_goods_shop_material a
            LEFT JOIN scm_material_category_rel b
            ON a.material_code = b.material_code
            WHERE a.deleted = 0
            UNION
            SELECT c.shop_id ,
            c.shop_name,
            d.material_code,
            c.category_id,
            d.category_name,
            d.parent_category_id,
            d.parent_category_name,
            c.stock_days
            FROM scm_open_goods_shop_category c
            INNER JOIN scm_material_category_rel d
            ON c.category_id = d.category_id
            WHERE c.deleted = 0
            AND c.type = 0) X
        INNER JOIN 
        (SELECT *
        FROM scm_order_freq_conf) q
        ON x.pos_store_id = q.pos_store_id
        AND x.material_code = q.material_code
        LEFT JOIN scm_material_unit_conversion Z
        ON x.material_code = z.material_code
        LEFT JOIN scm_unit w
        ON z.material_base_unit_code = w.unit_code
        WHERE NOT EXISTS 
        (SELECT 1
        FROM scm_open_goods_shop_material Y
        WHERE x.pos_store_id = y.shop_id
        AND x.material_code = y.material_code
        AND y.black_list_status = 1
        AND y.deleted = 0)
        GROUP BY  x.pos_store_id,x.shop_name,x.material_code,z.material_name,x.category_name,x.parent_category_name,x.category_id
        )\n
        """
        return sql
    
    def get_store_material_sql(self,conf_info):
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
                sql_join+=",a.{f} as {f2}".format(f=f[0], f2=self.classname2conf(f[0]))
        sql_join += " FROM split_data a INNER JOIN order_base t ON "
        sql_join += " (TRIM(a.{f}) = TRIM(t.{f}))".format(f='store_code')
        sql_join += " AND "
        sql_join += " (TRIM(a.{f}) = TRIM(t.{f}))".format(f='material_code')
        sql_join += ")\n"

        sql_join += ", join_data2 as (SELECT t.*,a.priority "
        for f in field_list:
            if f[1] == 1:
                sql_join+=",a.{f} as {f2}".format(f=f[0], f2=self.classname2conf(f[0]))
        sql_join += " FROM split_data a INNER JOIN order_base t ON "
        sql_join += " (TRIM(a.{f}) = '*' )".format(f='store_code')
        sql_join += " AND "
        sql_join += " (TRIM(a.{f}) = '*' )".format(f='category_id')
        sql_join += " AND "
        sql_join += " (TRIM(a.{f}) = '*' )".format(f='material_code')
        sql_join += ")\n"

        sql_join += ", join_data3 as (SELECT t.*,a.priority "
        for f in field_list:
            if f[1] == 1:
                sql_join+=",a.{f} as {f2}".format(f=f[0], f2=self.classname2conf(f[0]))
        sql_join += " FROM split_data a INNER JOIN order_base t ON "
        sql_join += " (TRIM(a.{f}) = '*' )".format(f='store_code')
        sql_join += " AND "
        sql_join += " (TRIM(a.{f}) = TRIM(t.{f}))".format(f='material_code')
        sql_join += ")\n"

        sql_join += ", join_data4 as (SELECT t.*,a.priority "
        for f in field_list:
            if f[1] == 1:
                sql_join+=",a.{f} as {f2}".format(f=f[0], f2=self.classname2conf(f[0]))
        sql_join += " FROM split_data a INNER JOIN order_base t ON "
        sql_join += " (TRIM(a.{f}) = TRIM(t.{f}))".format(f='store_code')
        sql_join += " AND "
        sql_join += " (TRIM(a.{f}) = '*' )".format(f='category_id')
        sql_join += " AND "
        sql_join += " (TRIM(a.{f}) = '*')".format(f='material_code')
        sql_join += ")\n"

        sql_join += ", join_data5 as (SELECT t.*,a.priority "
        for f in field_list:
            if f[1] == 1:
                sql_join+=",a.{f} as {f2}".format(f=f[0], f2=self.classname2conf(f[0]))
        sql_join += " FROM split_data a INNER JOIN order_base t ON "
        sql_join += " (TRIM(a.{f}) = '*')".format(f='store_code')
        sql_join += " AND "
        sql_join += " (TRIM(a.{f}) = TRIM(t.{f}))".format(f='category_id')
        sql_join += " AND "
        sql_join += " (TRIM(a.{f}) = '*')".format(f='material_code')
        sql_join += ")\n"

        sql_join += ", join_data6 as (SELECT t.*,a.priority "
        for f in field_list:
            if f[1] == 1:
                sql_join+=",a.{f} as {f2}".format(f=f[0], f2=self.classname2conf(f[0]))
        sql_join += " FROM split_data a INNER JOIN order_base t ON "
        sql_join += " (TRIM(a.{f}) = TRIM(t.{f}))".format(f='store_code')
        sql_join += " AND "
        sql_join += " (TRIM(a.{f}) = TRIM(t.{f}))".format(f='category_id')
        sql_join += " AND "
        sql_join += " (TRIM(a.{f}) = '*')".format(f='material_code')
        sql_join += ")\n"
        return sql_join
        
    def get_prority_sql(self,conf_info):
        field_list = conf_info.values.tolist()
        sql = "SELECT shop_name,material_code,json_object("
        dic_value = {}
        idx = 1
        for f in field_list:
            if f[1] == 1:
                if idx!=1:
                    sql+=","
                sql +="\'{f}\',{f}".format(f=self.classname2conf(f[0]))
                idx += 1
        sql += ") as {classes}".format(classes=self.conf_name)
        sql += """
            from
            (
            select a.*, row_number() over(partition by shop_name,material_code order by priority desc) rn from join_data a
            ) a where rn = 1
        """
        #sql = "select * from join_data"
        return sql

    def get_config_data_sql(self):
        sql = '''SELECT/*+ QUERY_TIMEOUT(1000000000) */ * FROM join_data1
	                UNION 
                SELECT/*+ QUERY_TIMEOUT(1000000000) */ * FROM join_data2
	                UNION
                SELECT/*+ QUERY_TIMEOUT(1000000000) */ * FROM join_data3
	                UNION 
                SELECT/*+ QUERY_TIMEOUT(1000000000) */ * FROM join_data4
                    UNION 
                SELECT/*+ QUERY_TIMEOUT(1000000000) */ * FROM join_data5
                    UNION 
                SELECT/*+ QUERY_TIMEOUT(1000000000) */ * FROM join_data6
        '''
        return sql
    
    def get_prority_info_data(self,df):
        df = df.merge(df.groupby(["shop_name","material_code"]).priority.max().reset_index())
        return df

    def get_conf_sql(self,conf_info):
        field_list = conf_info["alias_code"].tolist()
        fields = ','.join(["config_values_json->>'$."+f+"' as "+f for f in field_list])

        sql = """
            with base as (
            select {fields}
            from scm_config_field_value_group
            where config_id in (select id from scm_config_field_type where config_code='{conf_name}')
            and status = 0
            and config_values_json ->> '$.status' = 0)\n
        """.format(fields = fields,conf_name = self.conf_name)
        
        return sql
    
    
    def gen_sql(self,conf_info):
        #取出配置数据
        sql = self.get_conf_sql(conf_info)
        #将配置数据按key展开
        sql += "," + self.get_field_split_sql(conf_info)
        #取店物料base集合
        sql += "," + self.get_order_base_sql()
        #通过join变成店物料维度
        sql += "," + self.get_store_material_sql(conf_info)
        #获取所有配置数据
        sql +=  self.get_config_data_sql()
        print(sql)
        self.cur.execute(sql)  # 执行sql语句
        df = pd.DataFrame(self.cur.fetchall())  # 获取结果转为dataframe
        print('优先级前')
        print(df.shape)
        #取优先级最高的那条
        df = self.get_prority_info_data(df)

        return df
        
        
    
    
from datetime import datetime
current_time = datetime.now()
cp = conf_parser("primersddclxs")
df = cp.gen_sql(cp.get_conf())
print(df.shape)
print(df)
end_time = datetime.now()
duration = end_time-current_time
print("耗时",duration.total_seconds(),"秒")

df.to_csv('shuiweixian.txt')