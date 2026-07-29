import sys
import pandas as pd 
import pymysql
import configparser
import json,pickle,pandas,datetime
from odps import ODPS                                                                                                           
from odps import options

class inputData():
    def __init__(self,ds,conf,db_conf,order_range):
        #conf = configparser.RawConfigParser()
        #conf.read('order_conf_test.ini', encoding='utf-8')
        #db_conf = configparser.RawConfigParser()
        #db_conf.read('order_db_conf.ini', encoding='utf-8')
        
        self.conf = conf
        self.db_conf = db_conf
        self.ds = ds
        self.df = pd.DataFrame()
        self.query_condition = ""
        self.initOrderRange(order_range)
    def initOrderRange(self,order_range):
        if order_range is not None and len(order_range)>0:
            if order_range["store_code"] is not None and len(order_range["store_code"]) > 0:
                self.query_condition += " and store_code in (" + ','.join("\'"+i+"\'" for i in order_range["store_code"] ) +")"
            if order_range["material_code"] is not None and len(order_range["material_code"]) > 0:
                self.query_condition += " and material_code in (" + ','.join("\'"+i+"\'" for i in order_range["material_code"] ) +")"
    def deal(self):
        pass
    def getData(self):
        pass
    def fetch(self):
        pass

#新加代码，20230103
#新加代码，20230103
class inputOrderConf(inputData):
    def __init__(self,ds,conf,db_conf,order_range = None):
        super(inputOrderConf,self).__init__(ds,conf,db_conf,order_range)
    def deal(self,df):

        get_df,df_store = self.fetch()
        get_df = get_df.merge(df_store, on=['pos_store_id'], how='inner')
        get_df = get_df[["store_code","store_status_code","city_name","pos_store_id","sap_store_id","shop_name","material_code","material_name","category_id","category_name","parent_category_id","parent_category_name","ds","material_base_unit_code","material_base_unit_name","stock_days"]]
        get_df = get_df.groupby(["store_code","store_status_code","city_name","pos_store_id","sap_store_id","shop_name","material_code","material_name","category_id","category_name","parent_category_id","parent_category_name","ds","material_base_unit_code","stock_days"],as_index=False)["material_base_unit_name"].max()
        get_df = get_df[["store_code","store_status_code","city_name","pos_store_id","sap_store_id","shop_name","material_code","material_name","category_id","category_name","parent_category_id","parent_category_name","ds","material_base_unit_code","stock_days","material_base_unit_name"]]
 
        ####测试加速
        # get_df = get_df[get_df["store_code"] == '107587']
        # get_df = get_df[get_df["material_code"].isin(['4031504','4031502','4000455','4034012','4029180'])]
        return get_df
    def getData(self):
        # try:
        #     df = self.fetch()
        #     df = self.deal(df)
        # except Exception:
        #     column = {'store_code':[],'pos_store_id':[],'sap_store_id':[],'shop_name':[],'material_code':[],'material_name':[],'category_id':[],'ds':[],'material_base_unit_code':[],'material_base_unit_name':[]}
        #     df = pd.DataFrame(column)
        #     print("数据为空！")
        df = self.fetch()
        df = self.deal(df)
        return df
    def fetch(self):
        jdbc = self.conf.get(section="input_db", option="order_conf")
        #获取数据库连接信息
        host = self.db_conf.get(section=jdbc, option="host")
        port = self.db_conf.get(section=jdbc, option="port")
        user = self.db_conf.get(section=jdbc, option="user")
        password = self.db_conf.get(section=jdbc, option="password")
        db = self.db_conf.get(section=jdbc, option="db")
        #获取取数表
        table1 = self.conf.get(section="input_table", option="order_conf")
        table2 = self.conf.get(section="input_table", option="material_category")
        table3 = self.conf.get(section="input_table", option="order_category_conf")
        table4 = self.conf.get(section="input_table", option="bom")
        table5 = self.conf.get(section="input_table", option="bom_list")
        #连接数据库
        con = pymysql.connect(read_timeout=240,
                                host=host,
                                port=int(port),
                                user=user,
                                password=password,
                                db=db,
                                charset="utf8")
        cur = con.cursor(cursor=pymysql.cursors.DictCursor)
        cur.execute("SELECT /*+ QUERY_TIMEOUT(500000000) */ pos_store_id,x.shop_name,x.material_code,z.material_name,IF(category_id is null,9999,category_id) AS category_id,x.category_name,x.parent_category_id,x.parent_category_name,z.material_base_unit_code,w.unit_name AS material_base_unit_name,stock_days FROM (select a.shop_id AS pos_store_id,a.shop_name,a.material_code,b.category_id,b.category_name,b.parent_category_id,b.parent_category_name,a.stock_days from "+table1+" a left join "+table2+" b ON a.material_code = b.material_code where a.deleted = 0 union select c.shop_id ,c.shop_name,d.material_code,c.category_id,d.category_name,d.parent_category_id,d.parent_category_name,c.stock_days from "+table3+" c inner join "+table2+" d on c.category_id = d.category_id where c.deleted = 0 and c.type = 0) X INNER JOIN (select * from scm_open_cycle_configuration where dr = 'N') q ON x.pos_store_id = q.shop_id AND x.material_code = q.material_code left join "+table4+" Z on x.material_code = z.material_code left join "+table5+" w on z.material_base_unit_code = w.unit_code  WHERE NOT EXISTS (SELECT 1 FROM "+table1+" Y WHERE x.pos_store_id = y.shop_id AND x.material_code = y.material_code AND y.black_list_status = 1 and y.deleted = 0)  group by pos_store_id,x.shop_name,x.material_code,z.material_name,category_id,x.category_name,x.parent_category_id,x.parent_category_name,z.material_base_unit_code,w.unit_name,stock_days ")  # 执行sql语句
        get_df = pd.DataFrame(cur.fetchall())  # 获取结果转为dataframe
        #获取数据库连接信息
        o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd', #登陆账号                                                                        
                 secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB', #登陆密码                                                          
                 project='uat', #odps上的项目名称                                                                                       
                 endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api') #官方提供的接口  

        #获取取数表
        table = self.conf.get(section="input_table", option="store")
        data = []
        sql = "select store_code,pos_store_id,sap_store_id,city_name,store_status_code FROM "+table+" WHERE ds = max_pt('"+table+"')"
        n = 0
    
        with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
            for record in reader:
                data.append([record["store_code"],record["pos_store_id"],record["sap_store_id"],record["city_name"],record["store_status_code"],self.ds])
                n += 1
        df_store = pd.DataFrame(data)
        df_store.columns = ["store_code","pos_store_id","sap_store_id","city_name","store_status_code","ds"]
        return get_df,df_store


class inputForecastFusion(inputData):
    def __init__(self,ds,conf,db_conf,order_range):
        super(inputForecastFusion,self).__init__(ds,conf,db_conf,order_range)
    
    def getData(self):
        df = self.fetch()
        return df

    def fetch(self):
        o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd', #登陆账号                                                                        
                 secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB', #登陆密码                                                          
                 project='uat', #odps上的项目名称                                                                                       
                 endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api') #官方提供的接口  
        table = self.conf.get(section="input_table", option="forecast_fusion")
        #获取取数表
        data = []
        
        sql= "select store_code,material_code,fc_list from "+table+" where ds='{ds}'".format(ds=self.ds)
        with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
            data = reader.to_pandas()
        get_df = pd.DataFrame(data)

        return get_df   
    
class inputInventory(inputData):
    def __init__(self,ds,conf,db_conf,order_range):
        super(inputInventory,self).__init__(ds,conf,db_conf,order_range)
    def initOrderRange(self,order_range):
        if order_range is not None and len(order_range)>0:
            if order_range["pos_store_id"] is not None and len(order_range["pos_store_id"]) > 0:
                self.query_condition += " and shop_id in (" + ','.join("\'"+i+"\'" for i in order_range["pos_store_id"] ) +")"
            if order_range["material_code"] is not None and len(order_range["material_code"]) > 0:
                self.query_condition += " and material_code in (" + ','.join("\'"+i+"\'" for i in order_range["material_code"] ) +")"
    def deal(self,df):
        df.columns = ["pos_store_id","material_code","inventory","material_unit"]
        return df
    def getData(self):
        df = self.fetch()
        df = self.deal(df)
        return df
    def fetch(self):
        o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd', #登陆账号                                                                        
                 secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB', #登陆密码                                                          
                 project='uat', #odps上的项目名称                                                                                       
                 endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api') #官方提供的接口
        table = self.conf.get(section="input_table", option="inventory")
        data = []
        sql = "SELECT shop_id AS pos_store_id,material_code,available_stock AS inventory,material_unit_code AS material_unit FROM "+table+" where ds=" + self.ds + self.query_condition
        n = 0
    
        with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
            for record in reader:
                data.append([record["pos_store_id"],record["material_code"],record["inventory"],record["material_unit"]])
                n += 1
        get_df = pd.DataFrame(data)
        get_df.columns = ["pos_store_id","material_code","inventory","material_unit"]
        return get_df
        
        
class inputTransInventory(inputData):
    def __init__(self,ds,conf,db_conf,order_range):
        super(inputTransInventory,self).__init__(ds,conf,db_conf,order_range)
        
    def deal(self,df,df_ikms):
        def f(s):
            dic = {}
            for index,row in s.iterrows():
                if not row["delivery_date"] in dic:
                    dic[row["delivery_date"]] = {}
                dic[row["delivery_date"]]["material_unit"] = row["material_unit"]
                dic[row["delivery_date"]]["unsigned_inventory"] = row["unsigne_inventory"]
            return json.dumps(dic)
        if len(df_ikms) > 0:
            merged_df = df.merge(df_ikms, on=['store_code', 'material_code'], how='left')
            merged_df['unsigne_inventory'] = merged_df['unsigne_inventory_y'].combine_first(merged_df['unsigne_inventory_x'])
            merged_df['material_unit'] = merged_df['material_unit_y'].combine_first(merged_df['material_unit_x'])
            merged_df['delivery_date'] = merged_df['delivery_date_y'].combine_first(merged_df['delivery_date_x'])

            df = merged_df[['store_code', 'material_code', 'unsigne_inventory', 'material_unit','delivery_date']]
            df['unsigne_inventory'] = df['unsigne_inventory'].astype(float)
        result = df.groupby(["store_code","material_code"]).apply(f).reset_index(drop=False)
        result.columns = ["store_code","material_code","trans_inventory"]
        return result
            
    def getData(self):
        ####暂时不用IKMS的在途数据，直接使用蜀海订单
        df_ikms = self.fetchIkms()
        df = self.fetch()
            
        df = self.deal(df,df_ikms)
        # try:
        #     df = self.fetch()
            
        #     df = self.deal(df,df_ikms)
        # except Exception:
        #     column = {'store_code':[],'material_code':[],'trans_inventory':[]}
        #     df = pd.DataFrame(column)
        #     print("数据为空！")
        return df 
    
    def fetch(self):
        o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd', #登陆账号                                                                        
                 secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB', #登陆密码                                                          
                 project='uat', #odps上的项目名称                                                                                       
                 endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api') #官方提供的接口
        table1 = self.conf.get(section="input_table", option="trans_inventory")
        table2 = self.conf.get(section="input_table", option="trans_inventory1")
        data = []
        sql = "SELECT store_code,material_code,SUM(unsigne_inventory) AS unsigne_inventory,material_unit,delivery_date FROM (SELECT store_code,material_code,onthewaynum AS unsigne_inventory,onthewayunitcode AS material_unit,SUBSTR(REPLACE(onthewaydate,'-',''),1,8) AS delivery_date FROM "+table1+" WHERE ds = "+self.ds + " AND hh = (SELECT max(CAST(hh AS INT)) FROM "+table1+" WHERE ds = "+self.ds+") " + self.query_condition + " UNION ALL SELECT store_code,material_code,onthewaynum AS unsigne_inventory,onthewayunitcode AS material_unit,SUBSTR(REPLACE(onthewaydate,'-',''),1,8) AS delivery_date FROM "+table2+" WHERE ds = "+self.ds + " AND CAST(hh AS int) >= 8 " + self.query_condition + ") GROUP BY store_code,material_code,material_unit,delivery_date"
        n = 0
    
        with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
            for record in reader:
                data.append([record["store_code"],record["material_code"],record["unsigne_inventory"],record["material_unit"],record["delivery_date"]])
                n += 1
        get_df = pd.DataFrame(data)
        get_df.columns = ["store_code","material_code","unsigne_inventory","material_unit","delivery_date"]
        return get_df
    
    def fetchIkms(self):
        # db_conf = self.conf.get(section="input_db", option="trans_inventory_ikms")
        # host = self.db_conf.get(section=db_conf, option="host")
        # port = self.db_conf.get(section=db_conf, option="port")
        # user = self.db_conf.get(section=db_conf, option="user")
        # password = self.db_conf.get(section=db_conf, option="password")
        # db = self.db_conf.get(section=db_conf, option="db")
        # ds = self.ds
        #连接数据库
        con = pymysql.connect(host='pc-2zel6trq9517cg265.mysql.polardb.rds.aliyuncs.com',
                            port=3306,
                            user='bi_algo',
                            password='R%k$uWM1A#GGe!OE',
                            db='ikms_operate',
                                charset="utf8")
        cur = con.cursor(cursor=pymysql.cursors.DictCursor)
        # a.dept_id = '109763'  b.shop_code = '102244' 
        get_sql = '''
        SELECT
            CAST(shop_code AS char) AS store_code,
            CAST(a.material_code AS char) material_code,
            CAST(SUM(distinct a.material_num ) AS char) AS unsigne_inventory,
            '盒' AS material_unit,
            CAST(SUBSTR( REPLACE ( b.send_time, '-', '' ), 1, 8 ) AS char) AS delivery_date 
        FROM
            ckms_operate.ckms_goods_bill b
            LEFT JOIN ckms_operate.ckms_goods_bill_detail a ON b.id = a.goods_bill_id
            INNER JOIN (
            SELECT
                b.material_code,
                b.CODE,
                b.dept_id,
                b.factory_code,
                b.flag 
            FROM
                (
                SELECT
                    a.material_code,
                    a.CODE,
                    a.dept_id,
                    a.factory_code,
                    a.flag,
                    ROW_NUMBER ( ) OVER ( PARTITION BY a.CODE, dept_id ORDER BY flag ASC ) rn 
                FROM
                    (
                    SELECT
                        material_code,
                        CODE,
                        factory_code,
                        dept_id,
                        1 AS flag 
                    FROM
                        ikms_operate.ikms_dish_standard_rel 
                    WHERE
                        del_flag = '0' UNION ALL
                    SELECT
                        material_code,
                        CODE,
                        a1.factory_code,
                        a2.dept_id,
                        2 AS flag 
                    FROM
                        ikms_operate.ikms_dish_material_rel a1
                        LEFT JOIN ( SELECT factory_code, dept_id FROM ikms_operate.ikms_dish_standard_rel GROUP BY factory_code, dept_id ) a2 ON a1.factory_code = a2.factory_code 
                    WHERE
                        del_flag = '0' 
                    ) a 
                WHERE
                    a.dept_id = '109763' 
                    AND a.CODE IN (SELECT  code
                FROM    ikms_operate.ikms_dish_standard
                WHERE   pos_shop_code = '102244'
                AND     switch_num = 1
                AND     del_flag = 0
                AND     `enable` = 'Y'
                AND     finished_goods = 'Y')
                ) b 
            WHERE
                rn = 1 
            ) d ON a.material_code = d.material_code 
        left join 
            ckms_operate.ckms_sh_send_bill e 
        on IFNULL(b.send_plan_id, 0) = e.send_plan_id 
        left join 
            (select STATUS,send_batch_no,modify_time from ikms_operate.ckms_send_package group by STATUS,send_batch_no,modify_time) f 
        on e.sh_send_bill_code = f.send_batch_no
        WHERE
            b.shop_code = '102244' 
            AND b.del_flag = 0 
            AND (IFNULL(f.STATUS,0) <> 1 or (f.STATUS = 1 AND from_unixtime( f.modify_time / 1000 ) >= DATE_ADD(STR_TO_DATE({today},'%Y%m%d'), INTERVAL 21 HOUR)))
            AND SUBSTR( REPLACE ( b.order_time, '-', '' ), 1, 8 ) >= '20230601' 
        GROUP BY
            b.shop_code,
            a.material_code,
            SUBSTR( REPLACE ( b.send_time, '-', '' ), 1, 8 )
        '''.format(today = self.ds)
        cur.execute(get_sql)  # 执行sql语句
        get_df = pd.DataFrame(cur.fetchall())  # 获取结果转为dataframe
        return get_df
        
class inputLogistic(inputData):
    def __init__(self,ds,conf,db_conf,order_range):
        super(inputLogistic,self).__init__(ds,conf,db_conf,order_range)
    def deal(self,df):
        def f(s):
            dic = {}
            for index,row in s.iterrows():
                dic["leading_time"]=row["leading_time"]
            return json.dumps(dic)
        
        
        result = pd.DataFrame()
        if 'store_code' not in df.columns:
            print(111)
        else:
            result = df.groupby(["store_code","material_code"]).apply(f).reset_index(drop=False)
        result.columns = ["store_code","material_code","logistic"]
        return result
    
    def getData(self):
        try:
            df = self.fetch()
            df = self.deal(df)
        except Exception:
            column = {'store_code':[],'material_code':[],'logistic':[]}
            df = pd.DataFrame(column)
            print("数据为空！")
        return df
    def fetch(self):
        db_conf = self.conf.get(section="input_db", option="logistic")
        host = self.db_conf.get(section=db_conf, option="host")
        port = self.db_conf.get(section=db_conf, option="port")
        user = self.db_conf.get(section=db_conf, option="user")
        password = self.db_conf.get(section=db_conf, option="password")
        db = self.db_conf.get(section=db_conf, option="db")
        table = self.conf.get(section="input_table", option="logistic")
        ds = self.ds
        #print(self.ds)
        #连接数据库
        con = pymysql.connect(host=host,
                                port=int(port),
                                user=user,
                                password=password,
                                db=db,
                                charset="utf8")
        cur = con.cursor(cursor=pymysql.cursors.DictCursor)
        get_sql = "select * from " + table + " where calc_date = " + ds + self.query_condition # sql语句
        cur.execute(get_sql)  # 执行sql语句
        get_df = pd.DataFrame(cur.fetchall())  # 获取结果转为dataframe
        #print("从"+self.db+" 库的 "+ self.table +"表里取数")
        #print(len(get_df))
        if len(get_df) == 0:
            print(0)
        return get_df
        
class inputOrderFreqConf(inputData):
    def __init__(self,ds,conf,db_conf,order_range ):
        super(inputOrderFreqConf,self).__init__(ds,conf,db_conf,order_range)
    def deal(self):
        def tmp(x):
            no_order_date = []
            for i in range(0,7):
                biz_order_date = datetime.datetime.strptime(self.ds,"%Y%m%d")
                order_date = biz_order_date + datetime.timedelta(days = i)
                str_order_date = datetime.datetime.strftime(order_date,"%Y%m%d")
                #判断不可开货日
                if x["no_open_date_type"] == 1:
                    no_open_date = x["no_open_date"].split(",")
                    if str(order_date.day)+"日" in no_open_date: 
                        no_order_date.append(str_order_date)
                    else:
                        pass
                elif x["no_open_date_type"] == 2 and x["no_open_date"] != '':  
                    no_open_date = x["no_open_date"].split("~")
                    no_open_date_start = datetime.datetime.strptime(no_open_date[0], "%Y-%m-%d")
                    no_open_date_end = datetime.datetime.strptime(no_open_date[1], "%Y-%m-%d")
                    no_open_date_start = datetime.datetime.strftime(no_open_date_start,"%Y%m%d")
                    no_open_date_end = datetime.datetime.strftime(no_open_date_end,"%Y%m%d")
                    if int(str_order_date) >= int(no_open_date_start) and int(str_order_date) <= int(no_open_date_end):
                        no_order_date.append(str_order_date)
                    else:
                        pass
                else:
                    pass
                #判断开货频率，未上线
#                 if x["cycle_type"] == 'day':
#                     next_order_date = biz_order_date + datetime.timedelta(days =+ time_interval)
#                     if order_date > biz_order_date & order_date < next_order_date: 
#                         no_order_date.append(str_order_date)
#                     else:
#                         print(str_order_date+"日正常开货")
#                 elif x["cycle_type"] == 'week':
#                     next_order_date = biz_order_date + datetime.timedelta(weeks =+ time_interval)
#                     if order_date > biz_order_date & order_date < next_order_date: 
#                         no_order_date.append(str_order_date)
#                     else:
#                         print(str_order_date+"日正常开货")
#                 else :
#                     next_order_date = biz_order_date + relativedelta(months =+ time_interval)
#                     if order_date > biz_order_date & order_date < next_order_date: 
#                         no_order_date.append(str_order_date)
#                     else:
#                         print(str_order_date+"日正常开货")
            data = {"no_order_date":no_order_date}
            rslt = json.dumps(data)
            return rslt
        
        get_df,df_store = self.fetch()
        get_df = get_df.merge(df_store, on=['pos_store_id'], how='inner')
        get_df = get_df[["store_code","material_code","cycle_type","time_interval","no_open_date_type","no_open_date"]]
        get_df["order_freq"] = get_df.apply(tmp,axis=1)
        get_df = get_df[["store_code","material_code","order_freq"]]
        return get_df
    def getData(self):
        try:
            df = self.deal()
        except Exception:
            column = {'store_code':[],'material_code':[],'order_freq':{}}
            df = pd.DataFrame(column)
            print("开货周期数据为空！")
        return df
    def fetch(self):
        jdbc = self.conf.get(section="input_db", option="order_freq_conf")
        #获取数据库连接信息
        host = self.db_conf.get(section=jdbc, option="host")
        port = self.db_conf.get(section=jdbc, option="port")
        user = self.db_conf.get(section=jdbc, option="user")
        password = self.db_conf.get(section=jdbc, option="password")
        db = self.db_conf.get(section=jdbc, option="db")
        #获取取数表
        table = self.conf.get(section="input_table", option="order_freq_conf")
        #连接数据库
        con = pymysql.connect(host=host,
                                port=int(port),
                                user=user,
                                password=password,
                                db=db,
                                charset="utf8")
        cur = con.cursor(cursor=pymysql.cursors.DictCursor)
        cur.execute("select shop_id AS pos_store_id,material_code,cycle_type,time_interval,no_open_date_type,no_open_date from "+table+" WHERE  dr = 'N'")  # 执行sql语句
        get_df = pd.DataFrame(cur.fetchall())  # 获取结果转为dataframe

        
        #获取数据库连接信息
        o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd', #登陆账号                                                                        
                 secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB', #登陆密码                                                          
                 project='uat', #odps上的项目名称                                                                                       
                 endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api') #官方提供的接口  

        #获取取数表
        table = self.conf.get(section="input_table", option="store")
        data = []
        sql = "select store_code,pos_store_id FROM "+table+" WHERE ds = max_pt('"+table+"')"
        n = 0
    
        with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
            for record in reader:
                data.append([record["store_code"],record["pos_store_id"]])
                n += 1
        df_store = pd.DataFrame(data)
        df_store.columns = ["store_code","pos_store_id"]
        return get_df,df_store
        
        

class inputSpec(inputData):
    def __init__(self,ds,conf,db_conf,order_range):
        super(inputSpec,self).__init__(ds,conf,db_conf,order_range)
        
    def initOrderRange(self,order_range):
        if order_range is not None and len(order_range)>0:
            if order_range["sap_store_id"] is not None and len(order_range["sap_store_id"]) > 0:
                self.query_condition += " and b.sap_code in (" + ','.join("\'"+i+"\'" for i in order_range["sap_store_id"] ) +")"
            if order_range["material_code"] is not None and len(order_range["material_code"]) > 0:
                self.query_condition += " and a.sap_code in (" + ','.join("\'"+i+"\'" for i in order_range["material_code"] ) +")"
    
    #处理json
    # get_df['storage_mode_label'] = get_df['sku_properties'].apply(lambda x: json.loads(x)['baseProp']["storageModeLabel"])
    def get_json(self,x):
        x["storage_mode_label"] = ""
        x["jiqDay"] = ""
        if "storageModeLabel" in json.loads(x["sku_properties"])['baseProp']:
            x["storage_mode_label"] = json.loads(x["sku_properties"])['baseProp']["storageModeLabel"]
        elif "jiqDay" in json.loads(x["sku_properties"])['baseProp']:
            x["jiqDay"] = json.loads(x["sku_properties"])['baseProp']["jiqDay"]
        else:
            pass
        return x["storage_mode_label"]
    
    def deal(self,df):
        get_df,df_store = self.fetch()
        # get_df["storage_mode_label"] = get_df.apply(self.get_json,axis = 1)
        get_df = get_df.merge(df_store, on=['sap_store_id'], how='inner')
        df = get_df[["store_code","material_code","source_code","unit_name","unit_code","min_quantity","business_type","storage_mode_label","tag","sku_type","storage_type"]]
        df["min_quantity"]=df["min_quantity"].astype("str")

        def f(s):
            dic = {}
            dic["spec"] = []
            for index,row in s.iterrows():
                dic["spec"].append({"source_code":row["source_code"],"material_unit_name":row["unit_name"],"material_unit_code":row["unit_code"],"min_quantity":row["min_quantity"],"business_type":row["business_type"],"storage_mode_label":row["storage_mode_label"],"tag":row["tag"],"sku_type":row["sku_type"],"storage_type":row["storage_type"]})
            return json.dumps(dic)
        #处理开货规格逻辑,取出符合逻辑的规格，优先FZS，没有FZS的取ZS
        def get_business(x):
            data_spec = json.loads(x)
            list_spec = []
            tag = 2
            for spec in data_spec["spec"]:
                if spec["tag"] != 2 and spec["business_type"] == 'FZS':
                    list_spec.append(spec)
                    tag = 0
            if tag != 0:
                for spec in data_spec["spec"]:
                    if spec["business_type"] == 'ZS':
                        list_spec.append(spec)
            dic = {}
            dic["spec"] = list_spec
            return json.dumps(dic)
        
        result = df.groupby(["store_code","material_code"]).apply(f).reset_index(drop=False)
        result.columns = ["store_code","material_code","spec"]
        result["spec"] = result["spec"].apply(get_business)
        return result
        
    def getData(self):
        # try:
        #     df = self.fetch()
        #     df = self.deal(df)
        # except Exception:
        #     column = {'store_code':[],'material_code':[],'spec':[]}
        #     df = pd.DataFrame(column)
        #     print("数据为空！")
        df = self.fetch()
        df = self.deal(df)
        return df
    def fetch(self):
        jdbc = self.conf.get(section="input_db", option="spec")
        #获取数据库连接信息
        host = self.db_conf.get(section=jdbc, option="host")
        port = self.db_conf.get(section=jdbc, option="port")
        user = self.db_conf.get(section=jdbc, option="user")
        password = self.db_conf.get(section=jdbc, option="password")
        db = self.db_conf.get(section=jdbc, option="db")
        #获取取数表
        table1 = self.conf.get(section="input_table", option="spec")
        table2 = self.conf.get(section="input_table", option="gyl_store")
        table3 = self.conf.get(section="input_table", option="sku3")
        #连接数据库
        con = pymysql.connect(host=host,
                                port=int(port),
                                user=user,
                                password=password,
                                db=db,
                                charset="utf8")
        cur = con.cursor(cursor=pymysql.cursors.DictCursor)
        sql = """
        select 
            b.sap_code AS sap_store_id,
            a.sap_code AS material_code,
            a.source_code,
            a.unit_name,
            a.unit_code,
            min_quantity,
            a.business_type,
            sku_properties,
            NVL(JSON_UNQUOTE(JSON_EXTRACT(sku_properties,'$.baseProp.storageModeLabel')),"") AS storage_mode_label,
            NVL(JSON_UNQUOTE(JSON_EXTRACT(sku_properties,'$.baseProp.jiqDay')),"") AS jiqDay,
            a.tag,
            a.sku_type,
            a.storage_type 
        from 
        {table1} a 
        inner join 
        {table2} b 
        ON a.customer_code = b.code 
        inner join 
        {table3} c 
        on a.source_code = c.source_code  
        where 
        a.status = 1  
        and c.conversion_sku_id is not null
        """.format(table1=table1,table2=table2,table3=table3) + self.query_condition
        cur.execute(sql)
        # cur.execute("select b.sap_code AS sap_store_id,a.sap_code AS material_code,a.source_code,a.unit_name,a.unit_code,min_quantity,a.business_type,sku_properties,a.tag,a.sku_type,a.storage_type  from "+table1+" a inner join "+table2+" b ON a.customer_code = b.code inner join "+table3+" c on a.source_code = c.source_code  where a.status = 1  and c.conversion_sku_id is not null"+ self.query_condition)
        get_df = pd.DataFrame(cur.fetchall())  # 获取结果转为dataframe
        
        #获取数据库连接信息
        o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd', #登陆账号                                                                        
                 secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB', #登陆密码                                                          
                 project='uat', #odps上的项目名称                                                                                       
                 endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api') #官方提供的接口  

        #获取取数表
        table = self.conf.get(section="input_table", option="store")
        data = []
        sql = "select store_code,sap_store_id FROM "+table+" WHERE ds = max_pt('"+table+"')"
        n = 0
    
        with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
            for record in reader:
                data.append([record["store_code"],record["sap_store_id"],self.ds])
                n += 1
        df_store = pd.DataFrame(data)
        df_store.columns = ["store_code","sap_store_id","ds"]
        return get_df,df_store
        
class inputBom(inputData):
    def __init__(self,ds,conf,db_conf,order_range):
        super(inputBom,self).__init__(ds,conf,db_conf,order_range)
        
    def initOrderRange(self,order_range):
        if order_range is not None and len(order_range)>0:
            if order_range["material_code"] is not None and len(order_range["material_code"]) > 0:
                self.query_condition += " and a.material_code in (" + ','.join("\'"+i+"\'" for i in order_range["material_code"] ) +")"
    
    def deal(self,df):
        def f(s):
            dic = {}
            for index,row in s.iterrows():
                dic[row["material_unit_code"]]=({"material_base_unit_code":row["material_base_unit_code"],"unit_name":row["unit_name"],"unit_denominator":row["unit_denominator"],"unit_molecule":row["unit_molecule"]})
            return json.dumps(dic)
        result = df.groupby(["material_code"]).apply(f).reset_index(drop=False)
        result.columns = ["material_code","bom"]
        result["material_code"] = result["material_code"].astype(str)
        return result
        
    def getData(self):
        try:
            df = self.fetch()
            df = self.deal(df)
        except Exception:
            column = {'material_code':[],'bom':[]}
            df = pd.DataFrame(column)
            print("数据为空！")

        return df
    def fetch(self):
        jdbc = self.conf.get(section="input_db", option="bom")
        #获取数据库连接信息
        host = self.db_conf.get(section=jdbc, option="host")
        port = self.db_conf.get(section=jdbc, option="port")
        user = self.db_conf.get(section=jdbc, option="user")
        password = self.db_conf.get(section=jdbc, option="password")
        db = self.db_conf.get(section=jdbc, option="db")
        #获取取数表
        table1 = self.conf.get(section="input_table", option="bom")
        table2 = self.conf.get(section="input_table", option="bom_list")
        #连接数据库
        con = pymysql.connect(host=host,
                                port=int(port),
                                user=user,
                                password=password,
                                db=db,
                                charset="utf8")
        cur = con.cursor(cursor=pymysql.cursors.DictCursor)
        cur.execute("SELECT a.material_code,a.material_base_unit_code,b.unit_name,a.material_unit_code,a.unit_denominator,a.unit_molecule FROM "+table1+" a left join "+table2+" b on a.material_base_unit_code = b.unit_code where 1=1 "+ self.query_condition )
        get_df = pd.DataFrame(cur.fetchall())  # 获取结果转为dataframe
        return get_df

class inputDishStatus(inputData):
    def __init__(self,ds,conf,db_conf,order_range):
        super(inputDishStatus,self).__init__(ds,conf,db_conf,order_range)
        
    def initOrderRange(self,order_range):
        if order_range is not None and len(order_range)>0:
            if order_range["store_code"] is not None and len(order_range["store_code"]) > 0:
                self.query_condition += " and store_code in (" + ','.join("\'"+i+"\'" for i in order_range["store_code"] ) +")"
            if order_range["material_code"] is not None and len(order_range["material_code"]) > 0:
                self.query_condition += " and material_code in (" + ','.join("\'"+i+"\'" for i in order_range["material_code"] ) +")"
    
    def deal(self,df):
        def f(s):
            dic = {}
            dic["dish_status"] = []
            for index,row in s.iterrows():
                dic["dish_status"].append({"dish_unicode":row["dish_unicode"],"is_sale":row["is_sale"],"is_delete":row["is_delete"]})
            return json.dumps(dic)
        result = df.groupby(["store_code","material_code"]).apply(f).reset_index(drop=False)
        result.columns = ["store_code","material_code","dish_status"]
        result["material_code"] = result["material_code"].astype(str)
        return result
        
    def getData(self):
        try:
            df = self.fetch()
            df = self.deal(df)
        except Exception:
            column = {'store_code':[],'material_code':[],'dish_status':[]}
            df = pd.DataFrame(column)
            print("数据为空！")

        return df
    def fetch(self):
        #获取数据库连接信息
        o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd', #登陆账号                                                                        
                 secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB', #登陆密码                                                          
                 project='uat', #odps上的项目名称                                                                                       
                 endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api') #官方提供的接口  

        #获取取数表
        table = self.conf.get(section="input_table", option="dish_status")
        data = []
        sql = "select * FROM "+table+" WHERE ds = max_pt('"+table+"') "+ self.query_condition
        n = 0
        with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
            for record in reader:
                data.append([record["store_code"],record["material_code"],record["dish_unicode"],record["is_sale"],record["is_delete"]])
                n += 1
        get_df = pd.DataFrame(data)
        get_df.columns = ["store_code","material_code","dish_unicode","is_sale","is_delete"]
        return get_df

#Test
class inputMaterialSale(inputData):
    def __init__(self,ds,conf,db_conf,order_range):
        super(inputMaterialSale,self).__init__(ds,conf,db_conf,order_range)
        
    def initOrderRange(self,order_range):
        if order_range is not None and len(order_range)>0:
            if order_range["store_code"] is not None and len(order_range["store_code"]) > 0:
                self.query_condition += " and store_code in (" + ','.join("\'"+i+"\'" for i in order_range["store_code"] ) +")"
            if order_range["material_code"] is not None and len(order_range["material_code"]) > 0:
                self.query_condition += " and material_code in (" + ','.join("\'"+i+"\'" for i in order_range["material_code"] ) +")"
    
    def deal(self,df):
        def f(s):
            dic = {}
            for index,row in s.iterrows():
                dic["material_sale"]=({"stock_unit_code":row["stock_unit_code"],"avg_sale_7":row["avg_sale_7"],"avg_sale_14":row["avg_sale_14"]})
            return json.dumps(dic)
        result = df.groupby(["store_code","material_code"]).apply(f).reset_index(drop=False)
        result.columns = ["store_code","material_code","material_sale"]
        result["material_code"] = result["material_code"].astype(str)
        return result  
        
    def getData(self):
        try:
            df = self.fetch()
            df = self.deal(df)
        except Exception:
            column = {'store_code':[],'material_code':[],'material_sale':[]}
            df = pd.DataFrame(column)
            print("数据为空！")
        return df

    def fetch(self):
        #获取数据库连接信息
        o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd', #登陆账号                                                                        
                 secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB', #登陆密码                                                          
                 project='uat', #odps上的项目名称                                                                                       
                 endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api') #官方提供的接口  

        #获取取数表
        table = self.conf.get(section="input_table", option="material_sale")
        data = []
        sql = "select * FROM "+table+" WHERE ds = MAX_PT('" + table + "')" + self.query_condition
        n = 0
        with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
            for record in reader:
                data.append([record["material_code"],record["store_code"],record["stock_unit_code"],record["avg_sale_7"],record["avg_sale_14"]])
                n += 1
        get_df = pd.DataFrame(data)
        if len(get_df) > 0:
            get_df.columns = ["material_code","store_code","stock_unit_code","avg_sale_7","avg_sale_14"]
        else:
            get_df = [["material_code","store_code","stock_unit_code","avg_sale_7","avg_sale_14"]]
        return get_df


class inputDivides(inputData):
    def __init__(self,ds,conf,db_conf,order_range):
        super(inputDivides,self).__init__(ds,conf,db_conf,order_range)
        
    def initOrderRange(self,order_range):
        if order_range is not None and len(order_range)>0:
            if order_range["pos_store_id"] is not None and len(order_range["pos_store_id"]) > 0:
                self.query_condition += " and shop_id in (" + ','.join("\'"+i+"\'" for i in order_range["pos_store_id"] ) +")"
            if order_range["material_code"] is not None and len(order_range["material_code"]) > 0:
                self.query_condition += " and material_code in (" + ','.join("\'"+i+"\'" for i in order_range["material_code"] ) +")"
    
    def deal(self,df):
        # def f(s):
        #     dic = {}
        #     for index,row in s.iterrows():
        #         dic["divides"]=({"is_abc":row["is_abc"]})
        #     return json.dumps(dic)
        # result = df.groupby(["pos_store_id","material_code"]).apply(f).reset_index(drop=False)
        # result.columns = ["pos_store_id","material_code","divides"]
        df["material_code"] = df["material_code"].astype(str)
        return df  
        
    def getData(self):
        try:
            df = self.fetch()
            df = self.deal(df)
        except Exception:
            column = {'pos_store_id':[],'material_code':[],'divides':[]}
            df = pd.DataFrame(column)
            print("数据为空！")
        return df

    def fetch(self):
        #获取数据库连接信息
        o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd', #登陆账号                                                                        
                 secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB', #登陆密码                                                          
                 project='alg_prd', #odps上的项目名称                                                                                       
                 endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api') #官方提供的接口  

        #获取取数表
        table = self.conf.get(section="input_table", option="divides")
        data = []
        sql = "select shop_id AS pos_store_id,material_code,is_abc as divides FROM "+table+" WHERE ws = MAX_PT('" + table + "')" + self.query_condition
        n = 0
        with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
            for record in reader:
                data.append([record["pos_store_id"],record["material_code"],record["divides"]])
                n += 1
        get_df = pd.DataFrame(data)
        if len(get_df) > 0:
            get_df.columns = ["pos_store_id","material_code","divides"]
        else:
            get_df = [["pos_store_id","material_code","divides"]]
        return get_df


class inputClaim(inputData):
    def __init__(self,ds,conf,db_conf,order_range):
        super(inputClaim,self).__init__(ds,conf,db_conf,order_range)
        
    def initOrderRange(self,order_range):
        if order_range is not None and len(order_range)>0:
            if order_range["store_code"] is not None and len(order_range["store_code"]) > 0:
                self.query_condition += " and store_code in (" + ','.join("\'"+i+"\'" for i in order_range["store_code"] ) +")"
            if order_range["material_code"] is not None and len(order_range["material_code"]) > 0:
                self.query_condition += " and material_code in (" + ','.join("\'"+i+"\'" for i in order_range["material_code"] ) +")"
    
    def deal(self,df):
        def f(s):
            dic = {}
            for index,row in s.iterrows():
                dic["claim_ratio"]=({"claim_ratio":row["claim_ratio"],"loss_ratio":row["loss_ratio"],"claim_loss_ratio":row["claim_loss_ratio"]})
            return json.dumps(dic)
        result = df.groupby(["store_code","material_code"]).apply(f).reset_index(drop=False)
        result.columns = ["store_code","material_code","claim_ratio"]
        result["material_code"] = result["material_code"].astype(str)
        return result  
        
    def getData(self):
        try:
            df = self.fetch()
            df = self.deal(df)
        except Exception:
            column = {'store_code':[],'material_code':[],'claim_ratio':[],'loss_ratio':[],'claim_loss_ratio':[]}
            df = pd.DataFrame(column)
            print("数据为空！")
        # df = self.fetch()
        # df = self.deal(df)
        return df

    def fetch(self):
        #获取数据库连接信息
        o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd', #登陆账号                                                                        
                 secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB', #登陆密码                                                          
                 project='uat', #odps上的项目名称                                                                                       
                 endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api') #官方提供的接口  

        #获取取数表
        table = self.conf.get(section="input_table", option="claim")
        data = []
        sql = "select store_code,material_code,claim_ratio,loss_ratio,claim_loss_ratio FROM "+table+" WHERE NVL(claim_loss_ratio,0) > 0 AND ds = " + self.ds + self.query_condition
        n = 0
        with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
            for record in reader:
                data.append([record["material_code"],record["store_code"],record["claim_ratio"],record["loss_ratio"],record["claim_loss_ratio"]])
                n += 1
        get_df = pd.DataFrame(data)
        if len(get_df) > 0:
            get_df.columns = ["material_code","store_code","claim_ratio","loss_ratio","claim_loss_ratio"]
        else:
            get_df = [["material_code","store_code","claim_ratio","loss_ratio","claim_loss_ratio"]]
        return get_df

#当天实时出库
class inputBusiSell(inputData):
    def __init__(self,ds,conf,db_conf,order_range):
        super(inputBusiSell,self).__init__(ds,conf,db_conf,order_range)
        
    def initOrderRange(self,order_range):
        if order_range is not None and len(order_range)>0:
            if order_range["pos_store_id"] is not None and len(order_range["pos_store_id"]) > 0:
                self.query_condition += " and shop_id in (" + ','.join("\'"+i+"\'" for i in order_range["pos_store_id"] ) +")"
            if order_range["material_code"] is not None and len(order_range["material_code"]) > 0:
                self.query_condition += " and material_code in (" + ','.join("\'"+i+"\'" for i in order_range["material_code"] ) +")"
    
    def deal(self,df):
        df.columns = ["pos_store_id","material_code","sell"]
        df["material_code"] = df["material_code"].astype(str)
        return df
        
    def getData(self):
        try:
            df = self.fetch()
            df = self.deal(df)
        except Exception:
            column = {'pos_store_id':[],'material_code':[],'sell':[]}
            df = pd.DataFrame(column)
            print("数据为空！")
        # df = self.fetch()
        # df = self.deal(df)
        return df
    def fetch(self):
        jdbc = self.conf.get(section="input_db", option="busi_sell")
        #获取数据库连接信息
        host = self.db_conf.get(section=jdbc, option="host")
        port = self.db_conf.get(section=jdbc, option="port")
        user = self.db_conf.get(section=jdbc, option="user")
        password = self.db_conf.get(section=jdbc, option="password")
        db = self.db_conf.get(section=jdbc, option="db")
        #获取取数表
        table = self.conf.get(section="input_table", option="busi_sell")
        #连接数据库
        con = pymysql.connect(read_timeout=240,
                                host=host,
                                port=int(port),
                                user=user,
                                password=password,
                                db=db,
                                charset="utf8")
        cur = con.cursor(cursor=pymysql.cursors.DictCursor)
        cur.execute("SELECT /*+ parallel(8),index(scm_material_change_record CHANGE_TYPE),QUERY_TIMEOUT(500000000) */ shop_id,material_code,ABS(SUM(change_amount)) AS sell FROM "+table+" WHERE change_type IN( 'REDUCE_SALE','POS_OCCUPIED_NEW','POS_OCCUPIED_RELEASE') AND DATE_FORMAT(change_time,'%Y%m%d') = "+self.ds+" AND hour(change_time) >= 8 "+ self.query_condition+" GROUP BY shop_id,material_code" )
        get_df = pd.DataFrame(cur.fetchall())  # 获取结果转为dataframe
        return get_df

#一个菜品对应的物料基本单位用量
class inputMaterialProportion(inputData):
    def __init__(self,ds,conf,db_conf,order_range):
        super(inputMaterialProportion,self).__init__(ds,conf,db_conf,order_range)
        
    def initOrderRange(self,order_range):
        if order_range is not None and len(order_range)>0:
            if order_range["material_code"] is not None and len(order_range["material_code"]) > 0:
                self.query_condition += " and a.material_code in (" + ','.join("\'"+i+"\'" for i in order_range["material_code"] ) +")"
    
    def deal(self,df):
        df.columns = ["material_code","proportion"]
        df["material_code"] = df["material_code"].astype(str)
        return df
        
    def getData(self):
        try:
            df = self.fetch()
            df = self.deal(df)
        except Exception:
            column = {'material_code':[],'proportion':[]}
            df = pd.DataFrame(column)
            print("数据为空！")

        return df
    def fetch(self):
        o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd', #登陆账号                                                                        
                 secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB', #登陆密码                                                          
                 project='uat', #odps上的项目名称                                                                                       
                 endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api') #官方提供的接口  

        #获取取数表
        data = []
        n = 0
        sql = ''' 
        SELECT 
            a.material_code,(stock_usage * unit_molecule) / unit_denominator AS proportion
        FROM
            (SELECT 
                b.material_code,b.stock_usage,b.stock_unit_code,b.dish_unicode
                ,ROW_NUMBER() OVER(PARTITION BY b.material_code ORDER BY CAST (b.stock_usage AS INT) DESC) rn1
            FROM 
                (SELECT 
                    bom_relate_id,dish_code
                    ,ROW_NUMBER() OVER(PARTITION BY dish_code ORDER BY area_type DESC) rn 
                FROM 
                    udi.src_aidish_pro_bom_area_df 
                WHERE
                    ds = max_pt('udi.src_aidish_pro_bom_area_df') AND change_status = "1" AND dr ='N' AND channel_code = 'POS'
                ) a 
            INNER JOIN 
                (SELECT 
                    bom_relate_id,materia_relate_id,material_code
                    ,stock_usage,stock_unit_code,dish_unicode
                FROM 
                    udi.src_aidish_pro_bom_stock_consume_df 
                WHERE 
                    ds = max_pt('udi.src_aidish_pro_bom_stock_consume_df') AND status = 'Y' AND dr ='N'
                ) b
            ON  a.bom_relate_id = b.bom_relate_id
            AND a.rn = 1) a 
        INNER JOIN
            (SELECT material_code,material_unit_code,unit_molecule,unit_denominator,material_base_unit_code FROM edw_prd.dws_itm_scm_material_unit_conversion_df WHERE ds = max_pt('edw_prd.dws_itm_scm_material_unit_conversion_df')) b 
        ON a.material_code = b.material_code
        AND a.stock_unit_code = b.material_unit_code
        WHERE rn1 = 1
        ''' + self.query_condition

        with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
            for record in reader:
                data.append([record["material_code"],record["proportion"]])
                n += 1
        get_df = pd.DataFrame(data)
        if len(get_df) > 0:
            get_df.columns = ["material_code","proportion"]
        else:
            get_df = [["material_code","proportion"]]
        return get_df



#目标库存强配数据
class inputMaterialManual(inputData):
    def __init__(self,ds,conf,db_conf,order_range):
        super(inputMaterialManual,self).__init__(ds,conf,db_conf,order_range)
        
    def initOrderRange(self,order_range):
        if order_range is not None and len(order_range)>0:
            if order_range["shop_name"] is not None and len(order_range["shop_name"]) > 0:
                self.query_condition += " and store_name in (" + ','.join("\'"+i+"\'" for i in order_range["shop_name"] ) +")"
            if order_range["material_name"] is not None and len(order_range["material_name"]) > 0:
                self.query_condition += " and material_name in (" + ','.join("\'"+i+"\'" for i in order_range["material_name"] ) +")"
    
    def deal(self,df):
        if len(df) > 0:
            df.columns = ["shop_name","material_name","order_result_manual"]
        else:
            column = {'shop_name':[],'material_name':[],'order_result_manual':[]}
            df = pd.DataFrame(column)
            
        return df
        
    def getData(self):
        df = self.fetch()
        df = self.deal(df)

        return df
    def fetch(self):
        o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd', #登陆账号                                                                        
                 secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB', #登陆密码                                                          
                 project='uat', #odps上的项目名称                                                                                       
                 endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api') #官方提供的接口  
        table = self.conf.get(section="input_table", option="material_manual")
        #获取取数表
        data = []
        sql = "SELECT store_name,material_name,order_result FROM "+ table +" WHERE ds = MAX_PT('"+table +"') AND status = 'Y' AND REPLACE(order_date,'/','') >= " +self.ds + self.query_condition

        with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
            data = reader.to_pandas()
        get_df = pd.DataFrame(data)

        return get_df

#实时库存
class inputRealInventory(inputData):
    def __init__(self,ds,conf,db_conf,order_range):
        super(inputRealInventory,self).__init__(ds,conf,db_conf,order_range)
    def initOrderRange(self,order_range):
        if order_range is not None and len(order_range)>0:
            if order_range["pos_store_id"] is not None and len(order_range["pos_store_id"]) > 0:
                self.query_condition += " and shop_id in (" + ','.join("\'"+i+"\'" for i in order_range["pos_store_id"] ) +")"
            if order_range["material_code"] is not None and len(order_range["material_code"]) > 0:
                self.query_condition += " and material_code in (" + ','.join("\'"+i+"\'" for i in order_range["material_code"] ) +")"

    def deal(self,df):
        if len(df) > 0 :
            df.columns = ["pos_store_id","material_code","real_inventory","material_unit"]
            df["real_inventory"] = df["real_inventory"].astype(float)
        return df

    def getData(self):
        try:
            df = self.fetch()
            df = self.deal(df)
        except Exception:
            column = {'pos_store_id':[],'material_code':[],'real_inventory':[],'material_unit':[]}
            df = pd.DataFrame(column)
            print("数据为空！") 
        return df

    def fetch(self):
        jdbc = self.conf.get(section="input_db", option="real_inventory")
        #获取数据库连接信息
        host = self.db_conf.get(section=jdbc, option="host")
        port = self.db_conf.get(section=jdbc, option="port")
        user = self.db_conf.get(section=jdbc, option="user")
        password = self.db_conf.get(section=jdbc, option="password")
        db = self.db_conf.get(section=jdbc, option="db")
        #获取取数表
        table = self.conf.get(section="input_table", option="real_inventory")
        #连接数据库
        con = pymysql.connect(read_timeout=240,
                                host=host,
                                port=int(port),
                                user=user,
                                password=password,
                                db=db,
                                charset="utf8")
        cur = con.cursor(cursor=pymysql.cursors.DictCursor)
        cur.execute("SELECT shop_id AS pos_store_id,material_code,available_stock AS inventory,material_unit_code AS material_unit FROM "+table+" WHERE 1 = 1"+ self.query_condition )
        get_df = pd.DataFrame(cur.fetchall())  # 获取结果转为dataframe
        return get_df

#当天领用出库
class inputBusiReceive(inputData):
    def __init__(self,ds,conf,db_conf,order_range):
        super(inputBusiReceive,self).__init__(ds,conf,db_conf,order_range)
        
    def initOrderRange(self,order_range):
        if order_range is not None and len(order_range)>0:
            if order_range["pos_store_id"] is not None and len(order_range["pos_store_id"]) > 0:
                self.query_condition += " and shop_id in (" + ','.join("\'"+i+"\'" for i in order_range["pos_store_id"] ) +")"
            if order_range["material_code"] is not None and len(order_range["material_code"]) > 0:
                self.query_condition += " and material_code in (" + ','.join("\'"+i+"\'" for i in order_range["material_code"] ) +")"
    
    def deal(self,df):
        df.columns = ["pos_store_id","material_code","receive"]
        df["material_code"] = df["material_code"].astype(str)
        df["receive"] = df["receive"].astype(float)
        return df
        
    def getData(self):
        try:
            df = self.fetch()
            df = self.deal(df)
        except Exception:
            column = {'pos_store_id':[],'material_code':[],'receive':[]}
            df = pd.DataFrame(column)
            print("数据为空！") 

        return df
    def fetch(self):
        jdbc = self.conf.get(section="input_db", option="busi_sell")
        #获取数据库连接信息
        host = self.db_conf.get(section=jdbc, option="host")
        port = self.db_conf.get(section=jdbc, option="port")
        user = self.db_conf.get(section=jdbc, option="user")
        password = self.db_conf.get(section=jdbc, option="password")
        db = self.db_conf.get(section=jdbc, option="db")
        #获取取数表
        table = self.conf.get(section="input_table", option="busi_sell")
        #连接数据库
        con = pymysql.connect(read_timeout=240,
                                host=host,
                                port=int(port),
                                user=user,
                                password=password,
                                db=db,
                                charset="utf8")
        cur = con.cursor(cursor=pymysql.cursors.DictCursor)
        cur.execute("SELECT /*+ parallel(8),index(scm_material_change_record CHANGE_TYPE),QUERY_TIMEOUT(500000000) */ shop_id,material_code,ABS(SUM(change_amount)) AS receive FROM "+table+" WHERE change_type IN( 'SCM_COLLECT_TYPE_NEW_01','SCM_COLLECT_TYPE_NEW_03','SCM_COLLECT_TYPE_NEW_02','SCM_COLLECT_TYPE_NEW_05','SCM_COLLECT_TYPE_NEW_04') AND DATE_FORMAT(change_time,'%Y%m%d') = "+self.ds+" AND hour(change_time) >= 8 "+ self.query_condition+" GROUP BY shop_id,material_code" )
        get_df = pd.DataFrame(cur.fetchall())  # 获取结果转为dataframe
        return get_df

#目标库存阈值
class inputMaterialThreshold(inputData):
    def __init__(self,ds,conf,db_conf,order_range):
        super(inputMaterialThreshold,self).__init__(ds,conf,db_conf,order_range)
        
    def initOrderRange(self,order_range):
        if order_range is not None and len(order_range)>0:
            if order_range["shop_name"] is not None and len(order_range["shop_name"]) > 0:
                self.query_condition += " and store_name in (" + ','.join("\'"+i+"\'" for i in order_range["shop_name"] ) +")"
            if order_range["material_code"] is not None and len(order_range["material_code"]) > 0:
                self.query_condition += " and material_code in (" + ','.join("\'"+i+"\'" for i in order_range["material_code"] ) +")"
    
    def deal(self,df):
        if len(df) > 0:
            df.columns = ["shop_name","material_code","min_target_inventory","max_target_inventory"]
        else:
            column = {'shop_name':[],'material_code':[],'min_target_inventory':[],'max_target_inventory':[]}
            df = pd.DataFrame(column)
            
        return df
        
    def getData(self):
        try:
            df = self.fetch()
            df = self.deal(df)
        except Exception:
            column = {'shop_name':[],'material_code':[],'min_target_inventory':[],'max_target_inventory':[]}
            df = pd.DataFrame(column)
            print("数据为空！") 

        return df
    def fetch(self):
        o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd', #登陆账号                                                                        
                 secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB', #登陆密码                                                          
                 project='uat', #odps上的项目名称                                                                                       
                 endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api') #官方提供的接口  
        table = self.conf.get(section="input_table", option="material_threshold")
        #获取取数表
        data = []
        sql = "SELECT store_name AS shop_name,material_code,min_target_inventory,max_target_inventory FROM "+ table +" WHERE ds = MAX_PT('"+table +"') " + self.query_condition

        with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
            data = reader.to_pandas()
        get_df = pd.DataFrame(data)

        return get_df

#直送品起订量数据
class inputMaterialMinQuantity(inputData):
    def __init__(self,ds,conf,db_conf,order_range):
        super(inputMaterialMinQuantity,self).__init__(ds,conf,db_conf,order_range)
        
    def initOrderRange(self,order_range):
        if order_range is not None and len(order_range)>0:
            if order_range["shop_name"] is not None and len(order_range["shop_name"]) > 0:
                self.query_condition += " and store_name in (" + ','.join("\'"+i+"\'" for i in order_range["shop_name"] ) +")"
    
    def deal(self,df):        
        def f(s):
            dic = {}
            dic["supplier"] = []
            for index,row in s.iterrows():
                dic["supplier"].append({"supplier":row["supplier"],"material_code":row["material_code"],"source_code":row["source_code"],"min_quantity":row["min_quantity"]})
            return json.dumps(dic)
        result = df.groupby(["shop_name"]).apply(f).reset_index(drop=False)
        result.columns = ["shop_name","supplier"]
        return result
        
    def getData(self):
        try:
            df = self.fetch()
            df = self.deal(df)
        except Exception:
            column = {'shop_name':[],'supplier':[]}
            df = pd.DataFrame(column)
            print("数据为空！")

        return df
    def fetch(self):
        o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd', #登陆账号                                                                        
                 secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB', #登陆密码                                                          
                 project='uat', #odps上的项目名称                                                                                       
                 endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api') #官方提供的接口  
        table = self.conf.get(section="input_table", option="material_min_quantity")
        #获取取数表
        data = []
        sql = "SELECT store_name AS shop_name,supplier,material_name AS material_code,sourceCode AS source_code,min_quantity FROM "+ table +" WHERE ds = MAX_PT('"+table +"') " + self.query_condition

        with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
            data = reader.to_pandas()
        get_df = pd.DataFrame(data)

        return get_df

#成品菜过期数据
class inputOverdueInventory(inputData):
    def __init__(self,ds,conf,db_conf,order_range):
        super(inputOverdueInventory,self).__init__(ds,conf,db_conf,order_range)
        
    def deal(self,df):
        def f(s):
            dic = {}
            for index,row in s.iterrows():
                if not row["overdue_date"] in dic:
                    dic[row["overdue_date"]] = {}
                dic[row["overdue_date"]]["qty"] = float(row["overdue_num"])
            return json.dumps(dic)
        result = df.groupby(["store_code","material_code"]).apply(f).reset_index(drop=False)
        result.columns = ["store_code","material_code","overdue_inventory"]
        return result
            
    def getData(self):
        try:
            df = self.fetch()
            df = self.deal(df)
        except Exception:
            column = {'store_code':[],'material_code':[],'overdue_inventory':[]}
            df = pd.DataFrame(column)
            print("数据为空！")
        return df
    def fetch(self):
        # db_conf = self.conf.get(section="input_db", option="overdue_inventory")
        # host = self.db_conf.get(section=db_conf, option="host")
        # port = self.db_conf.get(section=db_conf, option="port")
        # user = self.db_conf.get(section=db_conf, option="user")
        # password = self.db_conf.get(section=db_conf, option="password")
        # db = self.db_conf.get(section=db_conf, option="db")
        ds = self.ds
        #连接数据库
        con = pymysql.connect(host='pc-2zel6trq9517cg265.mysql.polardb.rds.aliyuncs.com',
                            port=3306,
                            user='bi_algo',
                            password='R%k$uWM1A#GGe!OE',
                            db='ikms_operate',
                            charset="utf8")
        cur = con.cursor(cursor=pymysql.cursors.DictCursor)
        get_sql = '''
        SELECT
	'102244' AS store_code,
	b.material_code,
	SUM( material_count ) overdue_num,
CASE
		
		WHEN TIME_FORMAT( from_unixtime( ( manufacture_time + shelf_life ) / 1000 ), '%H:%i:%s' ) BETWEEN '00:00:00' 
		AND '08:00:00' THEN
			DATE_FORMAT( DATE_SUB( from_unixtime( ( manufacture_time + shelf_life ) / 1000 ), INTERVAL 1 DAY ), '%Y%m%d' ) ELSE DATE_FORMAT( from_unixtime( ( manufacture_time + shelf_life ) / 1000 ), '%Y%m%d' ) 
		END AS overdue_date 
	FROM
		ikms_shop.shop_rfid_contrast a
		INNER JOIN (
		SELECT
		b.material_code,
		b.CODE,
		b.dept_id,
		b.factory_code,
		b.flag 
	FROM
		(
		SELECT
			a.material_code,
			a.CODE,
			a.dept_id,
			a.factory_code,
			a.flag,
			ROW_NUMBER ( ) OVER ( PARTITION BY a.CODE, dept_id ORDER BY flag ASC ) rn 
		FROM
			(
			SELECT
				material_code,
				CODE,
				factory_code,
				dept_id,
				1 AS flag 
			FROM
				ikms_operate.ikms_dish_standard_rel 
			WHERE
				del_flag = '0' UNION ALL
			SELECT
				material_code,
				CODE,
				a1.factory_code,
				a2.dept_id,
				2 AS flag 
			FROM
				ikms_operate.ikms_dish_material_rel a1
				LEFT JOIN ( SELECT factory_code, dept_id FROM ikms_operate.ikms_dish_standard_rel GROUP BY factory_code, dept_id ) a2 ON a1.factory_code = a2.factory_code 
			WHERE
				del_flag = '0' 
			) a 
		WHERE
			a.dept_id = '109763' 
			AND a.CODE IN (SELECT  code
        FROM    ikms_operate.ikms_dish_standard
        WHERE   pos_shop_code = '102244'
        AND     switch_num = 1
        AND     del_flag = 0
        AND     `enable` = 'Y'
        AND     finished_goods = 'Y')
		) b 
	WHERE
		rn = 1 
		) b ON a.standard_code = b.CODE 
	WHERE
		a.dept_id = '109763' 
		AND del_flag = 0 
		AND is_out = 0 
	GROUP BY
		b.material_code,
		dish_name,
	CASE
			WHEN TIME_FORMAT( from_unixtime( ( manufacture_time + shelf_life ) / 1000 ), '%H:%i:%s' ) BETWEEN '00:00:00' 
			AND '08:00:00' THEN
			DATE_FORMAT( DATE_SUB( from_unixtime( ( manufacture_time + shelf_life ) / 1000 ), INTERVAL 1 DAY ), '%Y%m%d' ) ELSE DATE_FORMAT( from_unixtime( ( manufacture_time + shelf_life ) / 1000 ), '%Y%m%d' ) 
	END
        '''
        cur.execute(get_sql)  # 执行sql语句
        get_df = pd.DataFrame(cur.fetchall())  # 获取结果转为dataframe
        return get_df

#开货优先级手工配置数据
class inputMaterialPrioity(inputData):
    def __init__(self,ds,conf,db_conf,order_range):
        super(inputMaterialPrioity,self).__init__(ds,conf,db_conf,order_range)
        
    def initOrderRange(self,order_range):
        if order_range is not None and len(order_range)>0:
            if order_range["shop_name"] is not None and len(order_range["shop_name"]) > 0:
                self.query_condition += " and store_name in (" + ','.join("\'"+i+"\'" for i in order_range["shop_name"] ) +")"
            if order_range["material_code"] is not None and len(order_range["material_code"]) > 0:
                self.query_condition += " and material_code in (" + ','.join("\'"+i+"\'" for i in order_range["material_code"] ) +")"
    
    def deal(self,df):        
        def f(s):
            dic = {}
            for index,row in s.iterrows():
                if not row["prioity_type"] in dic:
                    dic[row["prioity_type"]] = {}
                dic[row["prioity_type"]]["prioity"] = row["prioity"]
            return json.dumps(dic)
        result = df.groupby(["shop_name","material_code","materia_relate_id"]).apply(f).reset_index(drop=False)
        result.columns = ["shop_name","material_code","materia_relate_id","prioity"]
        return result
        
    def getData(self):
        try:
            df = self.fetch()
            df = self.deal(df)
        except Exception:
            column = {'shop_name':[],'material_code':[],'materia_relate_id':[],'prioity':[]}
            df = pd.DataFrame(column)
            print("数据为空！")

        return df
    def fetch(self):
        o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd', #登陆账号                                                                        
                 secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB', #登陆密码                                                          
                 project='uat', #odps上的项目名称                                                                                       
                 endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api') #官方提供的接口  
        table = self.conf.get(section="input_table", option="material_prioity")
        #获取取数表
        data = []
        sql = "SELECT store_name AS shop_name,materia_relate_id,prioity_type,material_code,prioity FROM "+ table +" WHERE ds = MAX_PT('"+table +"') " + self.query_condition

        with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
            data = reader.to_pandas()
        get_df = pd.DataFrame(data)

        return get_df

# 试点物料可用日
class inputMaterialThawTime(inputData):
    def __init__(self,ds,conf,db_conf,order_range):
        super(inputMaterialThawTime,self).__init__(ds,conf,db_conf,order_range)
        
    def initOrderRange(self,order_range):
        if order_range is not None and len(order_range)>0:
            if order_range["shop_name"] is not None and len(order_range["shop_name"]) > 0:
                self.query_condition += " and store_name in (" + ','.join("\'"+i+"\'" for i in order_range["shop_name"] ) +")"
            if order_range["material_code"] is not None and len(order_range["material_code"]) > 0:
                self.query_condition += " and material_code in (" + ','.join("\'"+i+"\'" for i in order_range["material_code"] ) +")"

    def getData(self):
        try:
            df = self.fetch()
        except Exception:
            column = {'material_code':[],'stockpile_type':[],'thaw_time':[]}
            df = pd.DataFrame(column)
            print("数据为空！")

        return df
    def fetch(self):
        o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd', #登陆账号                                                                        
                 secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB', #登陆密码                                                          
                 project='uat', #odps上的项目名称                                                                                       
                 endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api') #官方提供的接口  
        table = self.conf.get(section="input_table", option="material_thaw_time")
        #获取取数表
        data = []
        sql = "SELECT material_code,stockpile_type,thaw_time FROM "+ table +" WHERE ds = MAX_PT('"+table +"') "

        with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
            data = reader.to_pandas()
        get_df = pd.DataFrame(data)

        return get_df

# 抄码冻品最小起做量数据
class inputMaterialMinQty(inputData):
    def __init__(self,ds,conf,db_conf,order_range):
        super(inputMaterialMinQty,self).__init__(ds,conf,db_conf,order_range)
        
    def getData(self):
        try:
            df = self.fetch()
        except Exception:
            column = {'shop_name':[],'material_code':[],'min_spec':[],'min_unit':[]}
            df = pd.DataFrame(column)
            print("数据为空！")

        return df
    def fetch(self):
        o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd', #登陆账号                                                                        
                 secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB', #登陆密码                                                          
                 project='uat', #odps上的项目名称                                                                                       
                 endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api') #官方提供的接口  
        table = self.conf.get(section="input_table", option="material_min_qty")
        #获取取数表
        data = []
        sql = "SELECT store_name as shop_name,material_code,spec as min_spec,unit as min_unit FROM "+ table +" WHERE ds = MAX_PT('"+table +"') "

        with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
            data = reader.to_pandas()
        get_df = pd.DataFrame(data)

        return get_df

#开货优先级基础数据
class inputMaterialBasePrioity(inputData):
    def __init__(self,ds,conf,db_conf,order_range):
        super(inputMaterialBasePrioity,self).__init__(ds,conf,db_conf,order_range)
        
    def initOrderRange(self,order_range):
        if order_range is not None and len(order_range)>0:
            if order_range["store_code"] is not None and len(order_range["store_code"]) > 0:
                self.query_condition += " and store_code in (" + ','.join("\'"+i+"\'" for i in order_range["store_code"] ) +")"
            if order_range["material_code"] is not None and len(order_range["material_code"]) > 0:
                self.query_condition += " and material_code in (" + ','.join("\'"+i+"\'" for i in order_range["material_code"] ) +")"
    
    def deal(self,df):        
        def f(s):
            dic = {}
            dic["base_material_relate_id"] = []
            for index,row in s.iterrows():
                dic["base_material_relate_id"].append({"materia_unicode":row["materia_unicode"],"rn":row["rn"]})
            return json.dumps(dic)

        result = df.groupby(["store_code","material_code"]).apply(f).reset_index(drop=False)
        result.columns = ["store_code","material_code","base_prioity"]
        return result
        
    def getData(self):
        try:
            df = self.fetch()
            df = self.deal(df)
        except Exception:
            column = {'store_code':[],'material_code':[],'base_prioity':[]}
            df = pd.DataFrame(column)
            print("数据为空！")

        return df
    def fetch(self):
        o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd', #登陆账号                                                                        
                 secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB', #登陆密码                                                          
                 project='uat', #odps上的项目名称                                                                                       
                 endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api') #官方提供的接口  
        table = self.conf.get(section="input_table", option="material_base_prioity")
        #获取取数表
        data = []
        sql = "SELECT store_code,material_code,dish_unicode||'-'||materia_relate_id AS materia_unicode,rn FROM "+ table +" WHERE ds = MAX_PT('"+table +"') " + self.query_condition

        with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
            data = reader.to_pandas()
        get_df = pd.DataFrame(data)

        return get_df


#class inputOrderFreqConfNew(inputData):
#    def __init__(self,ds,conf,db_conf,order_range ):
#        super(inputOrderFreqConfNew,self).__init__(ds,conf,db_conf,order_range)
#    def deal(self):
#        def tmp(x):
#            no_order_date = []
#            for i in range(0,7):
#                biz_order_date = datetime.datetime.strptime(self.ds,"%Y%m%d")
#                order_date = biz_order_date + datetime.timedelta(days = i)
#                str_order_date = datetime.datetime.strftime(order_date,"%Y%m%d")
#                #判断不可开货日
#                if x["no_open_date_type"] == 1:
#                    no_open_date = x["no_open_date"].split(",")
#                    if str(order_date.day)+"日" in no_open_date: 
#                        no_order_date.append(str_order_date)
#                    else:
#                        pass
#                elif x["no_open_date_type"] == 2 and x["no_open_date"] != '':  
#                    no_open_date = x["no_open_date"].split("~")
#                    no_open_date_start = datetime.datetime.strptime(no_open_date[0], "%Y-%m-%d")
#                    no_open_date_end = datetime.datetime.strptime(no_open_date[1], "%Y-%m-%d")
#                    no_open_date_start = datetime.datetime.strftime(no_open_date_start,"%Y%m%d")
#                    no_open_date_end = datetime.datetime.strftime(no_open_date_end,"%Y%m%d")
#                    if int(str_order_date) >= int(no_open_date_start) and int(str_order_date) <= int(no_open_date_end):
#                        no_order_date.append(str_order_date)
#                    else:
#                        pass
#                else:
#                    pass
#                #判断开货频率，未上线
##                 if x["cycle_type"] == 'day':
##                     next_order_date = biz_order_date + datetime.timedelta(days =+ time_interval)
##                     if order_date > biz_order_date & order_date < next_order_date: 
##                         no_order_date.append(str_order_date)
##                     else:
##                         print(str_order_date+"日正常开货")
##                 elif x["cycle_type"] == 'week':
##                     next_order_date = biz_order_date + datetime.timedelta(weeks =+ time_interval)
##                     if order_date > biz_order_date & order_date < next_order_date: 
##                         no_order_date.append(str_order_date)
##                     else:
##                         print(str_order_date+"日正常开货")
##                 else :
##                     next_order_date = biz_order_date + relativedelta(months =+ time_interval)
##                     if order_date > biz_order_date & order_date < next_order_date: 
##                         no_order_date.append(str_order_date)
##                     else:
##                         print(str_order_date+"日正常开货")
#            data = {"no_order_date":no_order_date}
#            rslt = json.dumps(data)
#            return rslt
#        
#        get_df,df_store = self.fetch()
#        get_df = get_df.merge(df_store, on=['pos_store_id'], how='inner')
#        get_df = get_df[["store_code","material_code","cycle_type","time_interval","no_open_date_type","no_open_date"]]
#        get_df["order_freq_new"] = get_df.apply(tmp,axis=1)
#        get_df = get_df[["store_code","material_code","order_freq_new"]]
#        return get_df
#    def getData(self):
#        try:
#            df = self.deal()
#        except Exception:
#            column = {'store_code':[],'material_code':[],'order_freq_new':{}}
#            df = pd.DataFrame(column)
#            print("开货周期数据为空！")
#        return df
#    def fetch(self):
#        jdbc = self.conf.get(section="input_db", option="order_freq_conf_new")
#        #获取数据库连接信息
#        host = self.db_conf.get(section=jdbc, option="host")
#        port = self.db_conf.get(section=jdbc, option="port")
#        user = self.db_conf.get(section=jdbc, option="user")
#        password = self.db_conf.get(section=jdbc, option="password")
#        db = self.db_conf.get(section=jdbc, option="db")
#        #获取取数表
#        table = self.conf.get(section="input_table", option="order_freq_conf_new")
#        #连接数据库
#        con = pymysql.connect(host=host,
#                                port=int(port),
#                                user=user,
#                                password=password,
#                                db=db,
#                                charset="utf8")
#        cur = con.cursor(cursor=pymysql.cursors.DictCursor)
#        #cur.execute("select pos_store_id,material_code,JSON_OBJECT('cycle_type',cycle_type,'time_interval',time_interval,'no_open_date_type',no_open_date_type,'no_open_date',no_open_date) AS rate from "+table)  # 执行sql语句
#        cur.execute("select pos_store_id,material_code,cycle_type,time_interval,no_open_date_type,no_open_date from "+table)  # 执行sql语句
#        get_df = pd.DataFrame(cur.fetchall())  # 获取结果转为dataframe
#
#        
#        #获取数据库连接信息
#        o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd', #登陆账号                                                                        
#                 secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB', #登陆密码                                                          
#                 project='uat', #odps上的项目名称                                                                                       
#                 endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api') #官方提供的接口  
#
#        #获取取数表
#        table = self.conf.get(section="input_table", option="store")
#        data = []
#        sql = "select store_code,pos_store_id FROM "+table+" WHERE ds = max_pt('"+table+"')"
#        n = 0
#    
#        with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
#            for record in reader:
#                data.append([record["store_code"],record["pos_store_id"]])
#                n += 1
#        df_store = pd.DataFrame(data)
#        df_store.columns = ["store_code","pos_store_id"]
#        return get_df,df_store