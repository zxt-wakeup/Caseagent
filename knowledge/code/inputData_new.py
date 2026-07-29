import sys
import pandas as pd 
import pymysql
import configparser
import json,pickle,pandas,datetime
from odps import ODPS                                                                                                           
from odps import options
from parse_config_data import conf_parser
import time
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
    
    def calDeltaDate(self, ds, delta):
        # 销售日=订货日+leading time+1(晚上到货)；如果leading time ==0,则默认为1
        strTime = datetime.datetime.strptime(str(ds), "%Y%m%d")
        saledate = strTime + datetime.timedelta(days=delta)
        new_ds = saledate.strftime("%Y%m%d")
        return new_ds

    def deal(self):
        pass
    def getData(self):
        pass
    def fetch(self):
        pass


class inputMateriaInformation(inputData):
    def __init__(self, ds, conf, db_conf, order_range):
        super(inputMateriaInformation, self).__init__(ds, conf, db_conf, order_range)

    def initOrderRange(self, order_range):
        if order_range is not None and len(order_range) > 0:
            if order_range["store_code"] is not None and len(order_range["store_code"]) > 0:
                self.query_condition += " and store_code in (" + ','.join(
                    "\'" + i + "\'" for i in order_range["store_code"]) + ")"
            if order_range["material_code"] is not None and len(order_range["material_code"]) > 0:
                self.query_condition += " and material_code in (" + ','.join(
                    "\'" + i + "\'" for i in order_range["material_code"]) + ")"

    def getData(self):
        df = self.fetch()
        # try:
        #     df = self.fetch()
        #     # df = self.deal(df)
        # except Exception as e:
        #     print(e)
        #     column = {'store_code': [], 'material_code': [], 'material_sale': []}
        #     df = pd.DataFrame(column)
        #     print("数据为空！")
        return df

    def fetch(self):
        # 获取数据库连接信息
        o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd',
                 # 登陆账号
                 secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB',
                 # 登陆密码
                 project='uat',
                 # odps上的项目名称
                 endpoint='https://service.cn-beijing-vpc.maxcompute.aliyun-inc.com/api')  # 官方提供的接口

        # 获取取数表
        table = self.conf.get(section="input_table", option="materia_information")
        data = []
        sql = "select  store_code,material_code,is_rate_30,order_date_real_order,is_inventory_trust,is_short_article,order_count,order_details,unit_no from (select * FROM " + table + " WHERE ds = MAX_PT('" + table + "')" + self.query_condition + ") a "
        n = 0
        print(f'information sql is \n{sql}')

        with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
            for record in reader:
                data.append([record["store_code"],record["material_code"],record["is_rate_30"],record["order_date_real_order"],record["is_inventory_trust"],
                record["is_short_article"],record["order_count"],record["order_details"],record["unit_no"]])
                n += 1
        get_df = pd.DataFrame(data)
        print(get_df)
        if len(get_df) > 0:
            get_df.columns = [
                'store_code', 'material_code', 'is_rate_30', 'order_date_real_order_11add',
                'is_inventory_trust', 'is_short_article', 'order_count', 'order_details', 'unit_no'
            ]
        else:
            get_df = [[
                'store_code', 'material_code', 'is_rate_30', 'order_date_real_order_11add',
                'is_inventory_trust', 'is_short_article', 'order_count', 'order_details', 'unit_no'
            ]]
        return get_df


    
#新加代码，20230103
#新加代码，20230103
class inputOrderConf(inputData):
    def __init__(self,ds,conf,db_conf,order_range = None):
        super(inputOrderConf,self).__init__(ds,conf,db_conf,order_range)
    def deal(self,df):

        get_df,df_store = self.fetch()
        print(get_df['pos_store_id'].unique().tolist())
        get_df = get_df.merge(df_store, on=['pos_store_id'], how='inner')
        print('数量为!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!')
        print(len(get_df))
        print('门店数量为',get_df['shop_name'].nunique())
        print('门店为',get_df['shop_name'].unique())

        get_df = get_df[["store_code","store_status_code","city_name","pos_store_id","sap_store_id","shop_name","material_code","material_name","category_id","category_name","parent_category_id","parent_category_name","ds","material_base_unit_code","material_base_unit_name","stock_days","work_time"]]
        get_df[["store_code","store_status_code","city_name","pos_store_id","sap_store_id","shop_name","material_code","material_name","category_id","category_name","parent_category_id","parent_category_name","ds","material_base_unit_code","material_base_unit_name"]] = get_df[["store_code","store_status_code","city_name","pos_store_id","sap_store_id","shop_name","material_code","material_name","category_id","category_name","parent_category_id","parent_category_name","ds","material_base_unit_code","material_base_unit_name"]].fillna("Null")
        get_df['stock_days'] = get_df['stock_days'].fillna(0)
        get_df['work_time'] = get_df['work_time'].fillna(0)
        get_df = get_df.groupby(["store_code","store_status_code","city_name","pos_store_id","sap_store_id","shop_name","material_code","material_name","category_id","category_name","parent_category_id","parent_category_name","ds","material_base_unit_code","stock_days","work_time"],as_index=False)["material_base_unit_name"].max()
        get_df = get_df[["store_code","store_status_code","city_name","pos_store_id","sap_store_id","shop_name","material_code","material_name","category_id","category_name","parent_category_id","parent_category_name","ds","material_base_unit_code","stock_days","work_time","material_base_unit_name"]]

        ####测试加速
        # get_df = get_df[get_df["shop_name"].isin(['秦皇岛一店','北京二十六店','北京一百零三店','北京六十一店','北京六十店','北京八十二店','天津六店','天津八店',
        # '天津二十四店','天津二十八店','天津三十店','秦皇岛二店','唐山二店','天津二十店','天津二十五店',
        # '天津九店','天津三店','天津三十三店','天津三十四店','天津十店','天津十二店','北京一百零八店','秦皇岛一店'])]
        # get_df = get_df[get_df["shop_name"].isin(['吉安一店'])]
        # get_df = get_df[get_df["material_code"].isin(['1000407'])]
        # get_df = get_df[get_df["store_code"].isin(["100668","100983","102244","124140","122463","121222","118235","116597","113668","113096","112232","111644","110955","110766","109805","107987","106147","105406","101189","101139","101055","101019","100971","101007","100704","100656","100664"])]
        return get_df
    def getData(self):
        # try:
        #     df = self.fetch()
        #     df = self.deal(df)
        # except Exception:
        #     column = {'store_code':[],'pos_store_id':[],'sap_store_id':[],'shop_name':[],'material_code':[],'material_name':[],'category_id':[],'ds':[],'material_base_unit_code':[],'material_base_unit_name':[]}
        #     df = pd.DataFrame(column)
        #     print("数据为空！")
        # df = self.fetch()
        df = pd.DataFrame([])
        df = self.deal(df)
        return df
    def fetch(self):
        print('验证是否多次调用！！！！！！！！！！！！！！！！！！！！！！！！！！！！！！！！！！！1')
        jdbc = self.conf.get(section="input_db", option="order_conf")
        try:
            use_type = self.conf.get(section="category_type", option="type_name")
        except :
            print('您未配置usetype的数值类型')
            use_type = 5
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
        cur.execute("SELECT /*+ QUERY_TIMEOUT(500000000) */ x.pos_store_id,x.shop_name,x.material_code,z.material_name,IF(category_id is null,9999,category_id) AS category_id,x.category_name,x.parent_category_id,x.parent_category_name,z.material_base_unit_code,w.unit_name AS material_base_unit_name,stock_days,work_time FROM (select a.shop_id AS pos_store_id,a.shop_name,a.material_code,b.category_id,b.category_name,b.parent_category_id,b.parent_category_name,a.stock_days,a.work_time from "+table1+" a left join "+table2+" b ON a.material_code = b.material_code where a.deleted = 0 union select c.shop_id ,c.shop_name,d.material_code,c.category_id,d.category_name,d.parent_category_id,d.parent_category_name,c.stock_days,c.work_time from "+table3+" c inner join "+table2+" d on c.category_id = d.category_id where c.deleted = 0 and c.type = 0 AND not exists (select 1 from scm_open_goods_shop_material m where c.shop_id = m.shop_id and d.material_code = m.material_code and m.deleted = 0)) X INNER JOIN (select * from scm_order_freq_conf) q ON x.pos_store_id = q.pos_store_id AND x.material_code = q.material_code left join "+table4+" Z on x.material_code = z.material_code left join "+table5+" w on z.material_base_unit_code = w.unit_code  WHERE NOT EXISTS (SELECT 1 FROM "+table1+" Y WHERE x.pos_store_id = y.shop_id AND x.material_code = y.material_code AND y.black_list_status = 1 and y.deleted = 0)  group by pos_store_id,x.shop_name,x.material_code,z.material_name,category_id,x.category_name,x.parent_category_id,x.parent_category_name,z.material_base_unit_code,w.unit_name,stock_days,work_time ")  # 执行sql语句
        get_df = pd.DataFrame(cur.fetchall())  # 获取结果转为dataframe
        print('df len is',get_df.shape[0])
        if get_df.shape[0]< 500000:
            print('小于50w 重读 等待1min') # 为解决读数的时候， 正好在开货频率往海豹推的时候，造成读数读少的情况 短期处理方案
            time.sleep(60)
            con = pymysql.connect(read_timeout=240,
                                    host=host,
                                    port=int(port),
                                    user=user,
                                    password=password,
                                    db=db,
                                    charset="utf8")
            cur = con.cursor(cursor=pymysql.cursors.DictCursor)
            cur.execute("SELECT /*+ QUERY_TIMEOUT(500000000) */ x.pos_store_id,x.shop_name,x.material_code,z.material_name,IF(category_id is null,9999,category_id) AS category_id,x.category_name,x.parent_category_id,x.parent_category_name,z.material_base_unit_code,w.unit_name AS material_base_unit_name,stock_days,work_time FROM (select a.shop_id AS pos_store_id,a.shop_name,a.material_code,b.category_id,b.category_name,b.parent_category_id,b.parent_category_name,a.stock_days,a.work_time from "+table1+" a left join "+table2+" b ON a.material_code = b.material_code where a.deleted = 0 union select c.shop_id ,c.shop_name,d.material_code,c.category_id,d.category_name,d.parent_category_id,d.parent_category_name,c.stock_days,c.work_time from "+table3+" c inner join "+table2+" d on c.category_id = d.category_id where c.deleted = 0 and c.type = 0 AND not exists (select 1 from scm_open_goods_shop_material m where c.shop_id = m.shop_id and d.material_code = m.material_code and m.deleted = 0)) X INNER JOIN (select * from scm_order_freq_conf) q ON x.pos_store_id = q.pos_store_id AND x.material_code = q.material_code left join "+table4+" Z on x.material_code = z.material_code left join "+table5+" w on z.material_base_unit_code = w.unit_code  WHERE NOT EXISTS (SELECT 1 FROM "+table1+" Y WHERE x.pos_store_id = y.shop_id AND x.material_code = y.material_code AND y.black_list_status = 1 and y.deleted = 0)  group by pos_store_id,x.shop_name,x.material_code,z.material_name,category_id,x.category_name,x.parent_category_id,x.parent_category_name,z.material_base_unit_code,w.unit_name,stock_days,work_time ")  # 执行sql语句
            get_df1 = pd.DataFrame(cur.fetchall())
            alen = get_df1.shape[0]
            print('重读后数量为',alen) 
            if get_df1.shape[0]>get_df.shape[0]:
                print('重读后数量变多 替换原来的')
                get_df = get_df1
        #获取数据库连接信息
        o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd', #登陆账号                                                                        
                 secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB', #登陆密码                                                          
                 project='uat', #odps上的项目名称                                                                                       
                 endpoint='https://service.cn-beijing-vpc.maxcompute.aliyun-inc.com/api') #官方提供的接口  

        #获取取数表
        table = self.conf.get(section="input_table", option="store")
        data = []
        print(f'use_type is {use_type}')
        use_type = int(use_type)
        
        # 门店分批
        c1 = ['杭州', '上海', '天津', '西安']
        c2 = ["福州", "厦门", "昆明", "南昌", "宁波", "南宁", "海口", "温州",
            "泉州", "绍兴", "三亚", "莆田", "重庆", "义乌", "郑州", "太原"]
        c3 = ["广州", "佛山", "唐山", "武汉", "秦皇岛", "湖州", "桂林", "晋江", 
            "洛阳", "银川", "大同", "渭南", 
            "南阳", "周口", "商丘", "安阳", "定西", "巩义", "濮阳", "榆林", "江门",
            "咸阳","肇庆","西宁","岳阳","大理"]
        c4 = ["长沙", "北京", "兰州", "开封", "漯河", "燕郊", "廊坊", "嘉兴","丽江","衡阳","慈溪","宝鸡","台州" ]
        print(f'c2 length is {len(c2)}')

        c2 = [i for i in c2 if i not in c1] # 去重防止多次跑数
        print(f'revise c2 length is {len(c2)}')
        c3 = [i for i in c3 if i not in c2] # 去重防止多次跑数
        c3 = [i for i in c3 if i not in c1] # 去重防止多次跑数
        print(f'revise c3 length is {len(c3)}')
        c4 = [i for i in c4 if i not in c3] # 去重防止多次跑数
        c4 = [i for i in c4 if i not in c2] # 去重防止多次跑数
        c4 = [i for i in c4 if i not in c1] # 去重防止多次跑数
        print(f'revise c4 length is {len(c4)}')
        c1_str = "('" + "','".join(c1) + "')"
        c2_str = "('" + "','".join(c2) + "')"
        c3_str = "('" + "','".join(c3) + "')"
        c4_str = "('" + "','".join(c4) + "')"
        c5 = c1 + c2 + c3 + c4
        c5_str = "('" + "','".join(c5) + "')"
        print(f"c1 is {c1_str} \n c2 is {c2_str} \n c3 is {c3_str} \n c4 is {c4_str} \n c5 is {c5_str} \n")

        if use_type==1:
            print('into type 1')
            sql = "select store_code,pos_store_id,sap_store_id,city_name,store_status_code FROM "+table+" WHERE ds = max_pt('"+table+"') and store_code in (SELECT store_code FROM alg_prd.ads_openstore_store_df WHERE ds = MAX_PT('alg_prd.ads_openstore_store_df') AND rn1 = 1) "
            # sql = "select store_code,pos_store_id,sap_store_id,city_name,store_status_code FROM "+table+" WHERE ds = max_pt('"+table+"') and substr(city_name,1,2) in ('广州','杭州','深圳','上海','南京','天津','长沙','苏州','西安','佛山','福州','东莞','厦门','昆明')"

        elif use_type==2:
            print('into type 2')
            sql = "select store_code,pos_store_id,sap_store_id,city_name,store_status_code FROM "+table+" WHERE ds = max_pt('"+table+"') and store_code in (SELECT store_code FROM alg_prd.ads_openstore_store_df WHERE ds = MAX_PT('alg_prd.ads_openstore_store_df') AND rn1 = 2) "
            # sql = "select store_code,pos_store_id,sap_store_id,city_name,store_status_code FROM "+table+" WHERE ds = max_pt('"+table+"') and substr(city_name,1,2) not in ('广州','杭州','深圳','上海','南京','天津','长沙','苏州','西安','佛山','福州','东莞','厦门','昆明')"

        elif use_type==3:
            print('into type 3')
            sql = "select store_code,pos_store_id,sap_store_id,city_name,store_status_code FROM "+table+" WHERE ds = max_pt('"+table+"') and store_code in (SELECT store_code FROM alg_prd.ads_openstore_store_df WHERE ds = MAX_PT('alg_prd.ads_openstore_store_df') AND rn1 = 3) "
        elif use_type==4:
            print('into type 4')
            sql = "select store_code,pos_store_id,sap_store_id,city_name,store_status_code FROM "+table+" WHERE ds = max_pt('"+table+"') and store_code in (SELECT store_code FROM alg_prd.ads_openstore_store_df WHERE ds = MAX_PT('alg_prd.ads_openstore_store_df') AND rn1 = 4) "
        elif use_type==5:
            print('into type 5')
            sql = "select store_code,pos_store_id,sap_store_id,city_name,store_status_code FROM "+table+" WHERE ds = max_pt('"+table+"')  and store_code not in (SELECT store_code FROM alg_prd.ads_openstore_store_df WHERE ds = MAX_PT('alg_prd.ads_openstore_store_df') AND rn1 IN (1,2,3,4)) "
        n = 0  
        print('sql 为',sql)

        with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
            for record in reader:
                data.append([record["store_code"],record["pos_store_id"],record["sap_store_id"],record["city_name"],record["store_status_code"],self.ds])
                n += 1
        df_store = pd.DataFrame(data)
        print(df_store)
        df_store.columns = ["store_code","pos_store_id","sap_store_id","city_name","store_status_code","ds"]
        return get_df,df_store

class inputHistoryRecommend(inputData):
    def __init__(self,ds,conf,db_conf,order_range):
        super(inputHistoryRecommend,self).__init__(ds,conf,db_conf,order_range)
    
    def getData(self):
        df = self.fetch()
        return df

    def fetch(self):
        o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd', #登陆账号                                                                        
                 secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB', #登陆密码                                                          
                 project='uat', #odps上的项目名称                                                                                       
                 endpoint='https://service.cn-beijing-vpc.maxcompute.aliyun-inc.com/api') #官方提供的接口  
        table = self.conf.get(section="input_table", option="history_recommend")
        #获取取数表
        data = []
        
        sql= """
        SELECT 
        store_code, material_code
        ,to_json(map_agg(ds, CAST(nvl(real_order,0.0) AS STRING))) as recommend_list
        ,to_json(map_agg(ds, CAST(nvl(reduce_sale_out,0.0) AS STRING))) as sale_out_list
        FROM 
        alg_prd.ads_seal_stock_all_index_di
        WHERE 
        ds BETWEEN '{ls}' and '{rs}'
        GROUP BY store_code, material_code
        """.format(ls=self.calDeltaDate(self.ds, -4), rs=self.ds)
        
        with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
            data = reader.to_pandas()
        get_df = pd.DataFrame(data)

        return get_df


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
                 endpoint='https://service.cn-beijing-vpc.maxcompute.aliyun-inc.com/api') #官方提供的接口  
        table = self.conf.get(section="input_table", option="forecast_fusion")
        #获取取数表
        data = []
        
        sql= "select store_code,material_code,fc_list from "+table+" where ds='{ds}'".format(ds=self.ds)
        with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
            data = reader.to_pandas()
        get_df = pd.DataFrame(data)

        return get_df   

class inputInventoryFusion(inputData):
    def __init__(self,ds,conf,db_conf,order_range):
        super(inputInventoryFusion,self).__init__(ds,conf,db_conf,order_range)
    
    def initOrderRange(self,order_range):
        if order_range is not None and len(order_range)>0:
            if order_range["pos_store_id"] is not None and len(order_range["pos_store_id"]) > 0:
                self.query_condition += " and pos_store_id in (" + ','.join("\'"+i+"\'" for i in order_range["pos_store_id"] ) +")"
            if order_range["material_code"] is not None and len(order_range["material_code"]) > 0:
                self.query_condition += " and material_code in (" + ','.join("\'"+i+"\'" for i in order_range["material_code"] ) +")"
    
    def getData(self):
        df = self.fetch()
        return df

    def fetch(self):
        o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd', #登陆账号                                                                        
                 secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB', #登陆密码                                                          
                 project='uat', #odps上的项目名称                                                                                       
                 endpoint='https://service.cn-beijing-vpc.maxcompute.aliyun-inc.com/api') #官方提供的接口  
        table = self.conf.get(section="input_table", option="forecast_fusion")
        #获取取数表
        data = []
        
        sql= """
        select 
        pos_store_id,material_code,
        material_unit,inventory,trans_inventory,out_sale,residue
        from alg_prd.src_algo_material_inventory_new_df 
        where ds = {ds} 
        and hs= (
        SELECT max(hs) 
        from alg_prd.src_algo_material_inventory_new_df 
        WHERE ds={ds})
        """.format(ds=self.ds) + self.query_condition
   
        with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
            data = reader.to_pandas()
        get_df = pd.DataFrame(data)
        get_df[['inventory','out_sale','residue']] = get_df[['inventory','out_sale','residue']].astype(float)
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
        if 'sap_store_id' not in df.columns:
            print(111)
        else:
            result = df.groupby(["sap_store_id"]).apply(f).reset_index(drop=False)
        result.columns = ["sap_store_id","logistic"]
        return result
    
    def getData(self):
        try:
            df = self.fetch()
            df = self.deal(df)
        except Exception:
            column = {'sap_store_id':[],'logistic':[]}
            df = pd.DataFrame(column)
            print("数据为空！")
        return df
    def fetch(self):
        jdbc = self.conf.get(section="input_db", option="logistic")
        #获取数据库连接信息
        host = self.db_conf.get(section=jdbc, option="host")
        port = self.db_conf.get(section=jdbc, option="port")
        user = self.db_conf.get(section=jdbc, option="user")
        password = self.db_conf.get(section=jdbc, option="password")
        db = self.db_conf.get(section=jdbc, option="db")

        #连接数据库
        con = pymysql.connect(read_timeout=240,
                                host=host,
                                port=int(port),
                                user=user,
                                password=password,
                                db=db,
                                charset="utf8")
        cur = con.cursor(cursor=pymysql.cursors.DictCursor)
        cur.execute("SELECT sap_code AS sap_store_id,short_name,arrival_period AS leading_time FROM gyl_t_base_organization")  # 执行sql语句
        get_df = pd.DataFrame(cur.fetchall())  # 获取结果转为dataframe
        return get_df
        
#新开货频率     
class inputOrderFreqConf(inputData):
    def __init__(self,ds,conf,db_conf,order_range ):
        super(inputOrderFreqConf,self).__init__(ds,conf,db_conf,order_range)
    def initOrderRange(self,order_range):
        if order_range is not None and len(order_range)>0:
            if order_range["pos_store_id"] is not None and len(order_range["pos_store_id"]) > 0:
                self.query_condition += " and pos_store_id in (" + ','.join("\'"+i+"\'" for i in order_range["pos_store_id"] ) +")"
            if order_range["material_code"] is not None and len(order_range["material_code"]) > 0:
                self.query_condition += " and material_code in (" + ','.join("\'"+i+"\'" for i in order_range["material_code"] ) +")"
    def deal(self,df):
        def tmp(x):
            order_date_list = json.loads(x["order_date"])
            no_order_date = []
            for i in range(0,90):
                calc_date = datetime.datetime.strptime(self.ds, "%Y%m%d")
                tmp_biz_date = calc_date + datetime.timedelta(days=i)
                str_tmp_biz_date = datetime.datetime.strftime(tmp_biz_date, "%Y%m%d")
                if str_tmp_biz_date not in order_date_list and str_tmp_biz_date not in no_order_date :
                    no_order_date.append(str_tmp_biz_date)
            data = {"no_order_date":no_order_date}
            data["order_date_list"] = order_date_list
            rslt = json.dumps(data)
            return rslt
        
        df["order_freq"] = df.apply(tmp,axis=1)
        df = df[["pos_store_id","material_code","order_freq"]]
        return df
    def getData(self):
        # try:
        #     df = self.fetch()
        #     df = self.deal(df)
        # except Exception:
        #     column = {'pos_store_id':[],'material_code':[],'order_freq_new':[]}
        #     df = pd.DataFrame(column)
        #     print("开货频率数据为空！")
        df = self.fetch()
        df = self.deal(df)
        print(df)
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
        table = self.conf.get(section="input_table", option="order_freq_conf")
        #连接数据库
        con = pymysql.connect(read_timeout=240,
                                host=host,
                                port=int(port),
                                user=user,
                                password=password,
                                db=db,
                                charset="utf8")
        cur = con.cursor(cursor=pymysql.cursors.DictCursor)
        cur.execute("SELECT /*+ QUERY_TIMEOUT(500000000) */ pos_store_id,material_code,order_date FROM " + table+" where 1=1 "+ self.query_condition )  # 执行sql语句
        get_df = pd.DataFrame(cur.fetchall())  # 获取结果转为dataframe
        return get_df       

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
        get_df,get_df2,get_df3,df_store = self.fetch()
        # get_df["storage_mode_label"] = get_df.apply(self.get_json,axis = 1)
        get_df = get_df.merge(df_store, on=['sap_store_id'], how='inner')
        get_df = pd.merge(get_df,get_df3,on=['store_name','material_code'],how='left')
        get_df = pd.merge(get_df,get_df2,on=['pos_store_id','material_code','unit_code'],how='left')
        df = get_df[["store_code","material_code","source_code","unit_name","unit_code","min_quantity","new_min_quantity","business_type","new_business_type","storage_mode_label","tag","sku_type","storage_type","status"]]
        df['new_min_quantity'] = df['new_min_quantity'].fillna(0)
        df['new_business_type'] = df['new_business_type'].fillna("None")
        df["min_quantity"]=df["min_quantity"].astype("str")
        df["new_min_quantity"]=df["new_min_quantity"].astype("str")

        def f(s):
            dic = {}
            dic["spec"] = []
            for index,row in s.iterrows():
                dic["spec"].append({"source_code":row["source_code"],"material_unit_name":row["unit_name"],"material_unit_code":row["unit_code"],"min_quantity":row["min_quantity"],"business_type":row["business_type"],"storage_mode_label":row["storage_mode_label"],"tag":row["tag"],"sku_type":row["sku_type"],"storage_type":row["storage_type"],"status":row["status"],'new_business_type':row['new_business_type'],'new_min_quantity':row['new_min_quantity']})
            return json.dumps(dic)
       
        #更新处理开货规格逻辑,取出符合逻辑的规格，优先ZS，没有ZS的取FZS
        def get_business(x):
            data_spec = json.loads(x)
            list_spec = []
            tag = 2
            for spec in data_spec["spec"]:
                if spec["business_type"] == 'ZS':
                    list_spec.append(spec)
                    tag = 0
            if tag != 0:
                for spec in data_spec["spec"]:
                    if spec["tag"] != 2 and spec["status"] == 1:
                        spec["business_type"] = 'FZS'
                        list_spec.append(spec)
            dic = {}
            if len(list_spec) > 0:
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
        print(df)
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
        
        sql2 = "select shop_id as pos_store_id,material_code,unit_code,min_quantity as new_min_quantity,supplier_code from scm_min_quantity_config where dr='N' and min_quantity!='None'"
        cur.execute(sql2)
        get_df2 = pd.DataFrame(cur.fetchall())
        
        #获取数据库连接信息
        o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd', #登陆账号                                                                        
                 secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB', #登陆密码                                                          
                 project='uat', #odps上的项目名称                                                                                       
                 endpoint='https://service.cn-beijing-vpc.maxcompute.aliyun-inc.com/api') #官方提供的接口  

        #获取取数表
        table = self.conf.get(section="input_table", option="store")
        data = []
        sql = "select store_code,sap_store_id,store_name,pos_store_id FROM "+table+" WHERE ds = max_pt('"+table+"')"
        n = 0
    
        with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
            for record in reader:
                data.append([record["store_code"],record["sap_store_id"],record["store_name"],record["pos_store_id"],self.ds])
                n += 1
        df_store = pd.DataFrame(data)
        df_store.columns = ["store_code","sap_store_id","store_name","pos_store_id","ds"]

        #开货规格数据
        data = []
        sql = """
        select 
            b.sap_code AS sap_store_id,
            a.sap_code AS material_code,
            a.source_code,
            a.unit_name,
            a.unit_code,
            NVL(min_quantity,0) AS min_quantity,
            a.business_type,
            sku_properties,
            NVL(GET_JSON_OBJECT(sku_properties,'$.baseProp.storageModeLabel'),"") AS storage_mode_label,
            NVL(GET_JSON_OBJECT(sku_properties,'$.baseProp.jiqDay'),"") AS jiqDay,
            a.tag,
            a.sku_type,
            a.storage_type,
            a.status
        from 
        alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf a 
        inner join 
        udi.src_gyl_t_base_organization_df b 
        ON a.customer_code = b.code 
        inner join 
        udi.gyl_t_product_sku_3 c 
        on a.source_code = c.source_code  
        where
        a.ds = MAX_PT('alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf')
        AND b.ds = MAX_PT('udi.src_gyl_t_base_organization_df')
        AND c.ds = MAX_PT('udi.gyl_t_product_sku_3')
        AND c.conversion_sku_id is not null
        """ + self.query_condition
        with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
            data = reader.to_pandas()
        get_df = pd.DataFrame(data)

        #引入ZS/FZS配置数据
        cp = conf_parser("specifysuppliers")
        df_supplier = cp.gen_sql(cp.get_conf())
        df_supplier = df_supplier[['shop_name','material_code','deliverymode']]
        df_supplier.columns = ["store_name","material_code","new_business_type"]
        print(get_df) 
        return get_df,get_df2,df_supplier,df_store
        
        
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
                 endpoint='https://service.cn-beijing-vpc.maxcompute.aliyun-inc.com/api') #官方提供的接口  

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
        result = df.groupby(["store_code","material_code","safe_day"]).apply(f).reset_index(drop=False)
        result.columns = ["store_code","material_code","safe_day","material_sale"]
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
                 endpoint='https://service.cn-beijing-vpc.maxcompute.aliyun-inc.com/api') #官方提供的接口  

        #获取取数表
        table = self.conf.get(section="input_table", option="material_sale")
        table2 = self.conf.get(section="input_table", option="material_safe_day")
        data = []
        sql = "select a.material_code,store_code,stock_unit_code,avg_sale_7,avg_sale_14,b.safe_day from (select * FROM "+table+" WHERE ds = MAX_PT('" + table + "')" + self.query_condition + ") a JOIN "+table2+" b on a.material_code=b.material_code and a.ds=b.ds "
        n = 0
        
        with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
            for record in reader:
                data.append([record["material_code"],record["store_code"],record["stock_unit_code"],record["avg_sale_7"],record["avg_sale_14"],record["safe_day"]])
                n += 1
        get_df = pd.DataFrame(data)
        if len(get_df) > 0:
            get_df.columns = ["material_code","store_code","stock_unit_code","avg_sale_7","avg_sale_14","safe_day"]
        else:
            get_df = [["material_code","store_code","stock_unit_code","avg_sale_7","avg_sale_14","safe_day"]]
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
        con = pymysql.connect(read_timeout=440,
                                host=host,
                                port=int(port),
                                user=user,
                                password=password,
                                db=db,
                                charset="utf8")
        cur = con.cursor(cursor=pymysql.cursors.DictCursor)
        cur.execute("SELECT /*+ parallel(8),index(scm_material_change_record CHANGE_TYPE),QUERY_TIMEOUT(500000000) */ shop_id AS pos_store_id,material_code,ABS(SUM(change_amount)) AS sell FROM "+table+" WHERE change_type IN( 'REDUCE_SALE','POS_OCCUPIED_NEW','POS_OCCUPIED_RELEASE') AND DATE_FORMAT(change_time,'%Y%m%d') = "+self.ds+" AND hour(change_time) >= 8 "+ self.query_condition+" GROUP BY shop_id,material_code" )
        get_df = pd.DataFrame(cur.fetchall())  # 获取结果转为dataframe
        return get_df

#成品菜当天实际出库
# class inputBusiSellIkms(inputData):
#     def __init__(self,ds,conf,db_conf,order_range):
#         super(inputBusiSellIkms,self).__init__(ds,conf,db_conf,order_range)
        
#     def deal(self,df):
#         df.columns = ["store_code","material_code","sell_ikms"]
#         df["material_code"] = df["material_code"].astype(str)
#         return df
            
#     def getData(self):
#         try:
#             df = self.fetch()
#             df = self.deal(df)
#         except Exception:
#             column = {'store_code':[],'material_code':[],'sell_ikms':[]}
#             df = pd.DataFrame(column)
#             print("数据为空！")
#         return df
#     def fetch(self):
#         # db_conf = self.conf.get(section="input_db", option="overdue_inventory")
#         # host = self.db_conf.get(section=db_conf, option="host")
#         # port = self.db_conf.get(section=db_conf, option="port")
#         # user = self.db_conf.get(section=db_conf, option="user")
#         # password = self.db_conf.get(section=db_conf, option="password")
#         # db = self.db_conf.get(section=db_conf, option="db")
#         ds = self.ds
#         #连接数据库
#         con = pymysql.connect(host='pc-2zel6trq9517cg265.mysql.polardb.rds.aliyuncs.com',
#                             port=3306,
#                             user='bi_algo',
#                             password='R%k$uWM1A#GGe!OE',
#                             db='ikms_operate',
#                             charset="utf8")
#         cur = con.cursor(cursor=pymysql.cursors.DictCursor)
#         get_sql = '''
#         SELECT
#             pos_shop_code AS store_code,
#             material_code,
#             COUNT( 1 ) AS sell_ikms 
#         FROM
#             ikms_shop.shop_out_dish_log a 
# 				INNER JOIN 
# 						(SELECT dept_id,pos_shop_code FROM ikms_operate.ikms_shop GROUP BY dept_id,pos_shop_code) b 
# 				ON a.dept_id = b.dept_id
#         WHERE
#             out_type IN ( '1000', '1002', '1001', '1013', '1014', '1205' ) 
#             AND a.dept_Id IN ('109791','109792','109763','110021','110047') 
#             AND from_unixtime( create_time / 1000 ) >= DATE_ADD( DATE_FORMAT( {today}, '%Y%m%d' ), INTERVAL 8 HOUR ) 
#         GROUP BY
#             material_code
#         '''.format(today = self.ds)
#         cur.execute(get_sql)  # 执行sql语句
#         get_df = pd.DataFrame(cur.fetchall())  # 获取结果转为dataframe
#         return get_df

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
                 endpoint='https://service.cn-beijing-vpc.maxcompute.aliyun-inc.com/api') #官方提供的接口  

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
            (SELECT material_code,material_unit_code,unit_molecule,unit_denominator,material_base_unit_code FROM alg_prd.dwd_jxc_scm_stock_material_unit_df WHERE ds = max_pt('alg_prd.dwd_jxc_scm_stock_material_unit_df')) b 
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
                 endpoint='https://service.cn-beijing-vpc.maxcompute.aliyun-inc.com/api') #官方提供的接口  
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
        o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd', #登陆账号                                                                        
                 secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB', #登陆密码                                                          
                 project='uat', #odps上的项目名称                                                                                       
                 endpoint='https://service.cn-beijing-vpc.maxcompute.aliyun-inc.com/api') #官方提供的接口
        
        sql = """SELECT a.shop_id            AS pos_store_id,
       a.material_code,
       a.available_stock    AS inventory,
       a.material_unit_code AS material_unit
  FROM alg_prd.dws_stock_goods_inventory_snapshot_hh_df a
 WHERE a.ds = MAX_PT('alg_prd.dws_stock_goods_inventory_snapshot_hh_df')"""
   
        with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
            data = reader.to_pandas()
        get_df = pd.DataFrame(data)
        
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
                 endpoint='https://service.cn-beijing-vpc.maxcompute.aliyun-inc.com/api') #官方提供的接口  
        table = self.conf.get(section="input_table", option="material_min_quantity")
        #获取取数表
        data = []
        sql = "SELECT store_name AS shop_name,supplier,material_name AS material_code,sourceCode AS source_code,min_quantity FROM "+ table +" WHERE ds = MAX_PT('"+table +"') " + self.query_condition

        with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
            data = reader.to_pandas()
        get_df = pd.DataFrame(data)

        return get_df


# 核查兜底数据
class inputInspectHoodStrategy(inputData):
    def __init__(self,ds,conf,db_conf,order_range):
        super(inputInspectHoodStrategy,self).__init__(ds,conf,db_conf,order_range)
        
    def getData(self):
        try:
            df = self.fetch()
        except Exception:
            column = {'pos_store_id':[],'material_code':[],'avg_hight_dailysales':[],'avg_low_dailysales':[],
            'max_qty':[],'open_num_today':[],'date_type_list':[],'max_30_in':[],'recommend_abnormal_flag':[]
            ,'recommend_diff':[],'learning_about_humanity':[]}
            df = pd.DataFrame(column)
            print("数据为空！")

        return df
    def fetch(self):
        o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd', #登陆账号                                                                        
                 secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB', #登陆密码                                                          
                 project='uat', #odps上的项目名称                                                                                       
                 endpoint='https://service.cn-beijing-vpc.maxcompute.aliyun-inc.com/api') #官方提供的接口  
        #获取取数表
        data = []
        sql = '''
        select pos_store_id,material_code,avg_hight_dailysales,avg_low_dailysales,max_qty,open_num_today,date_type_list
        ,max_qty_in AS max_30_in,recommend_abnormal_flag,recommend_diff,learning_about_humanity 
        ,inventory_y,order_real_json,order_real_rate,order_date_real_order
        from alg_prd.src_algo_material_inspec_hood_df where ds= max_pt('alg_prd.src_algo_material_inspec_hood_df')
        '''.format(ds=self.ds)

        with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
            data = reader.to_pandas()
        get_df = pd.DataFrame(data)
        get_df[['avg_hight_dailysales','avg_low_dailysales','max_qty','open_num_today','inventory_y']] = get_df[['avg_hight_dailysales','avg_low_dailysales','max_qty','open_num_today','inventory_y']].astype(float)

        return get_df


# #成品菜过期数据
# class inputOverdueInventory(inputData):
#     def __init__(self,ds,conf,db_conf,order_range):
#         super(inputOverdueInventory,self).__init__(ds,conf,db_conf,order_range)
        
#     def deal(self,df):
#         def f(s):
#             dic = {}
#             for index,row in s.iterrows():
#                 if not row["overdue_date"] in dic:
#                     dic[row["overdue_date"]] = {}
#                 dic[row["overdue_date"]]["qty"] = float(row["overdue_num"])
#             return json.dumps(dic)
#         result = df.groupby(["store_code","material_code"]).apply(f).reset_index(drop=False)
#         result.columns = ["store_code","material_code","overdue_inventory"]
#         return result
            
#     def getData(self):
#         try:
#             df = self.fetch()
#             df = self.deal(df)
#         except Exception:
#             column = {'store_code':[],'material_code':[],'overdue_inventory':[]}
#             df = pd.DataFrame(column)
#             print("数据为空！")
#         return df
#     def fetch(self):
#         # db_conf = self.conf.get(section="input_db", option="overdue_inventory")
#         # host = self.db_conf.get(section=db_conf, option="host")
#         # port = self.db_conf.get(section=db_conf, option="port")
#         # user = self.db_conf.get(section=db_conf, option="user")
#         # password = self.db_conf.get(section=db_conf, option="password")
#         # db = self.db_conf.get(section=db_conf, option="db")
#         ds = self.ds
#         #连接数据库
#         con = pymysql.connect(host='pc-2zel6trq9517cg265.mysql.polardb.rds.aliyuncs.com',
#                             port=3306,
#                             user='bi_algo',
#                             password='R%k$uWM1A#GGe!OE',
#                             db='ikms_operate',
#                             charset="utf8")
#         cur = con.cursor(cursor=pymysql.cursors.DictCursor)
#         get_sql = '''
#         SELECT
# 	c.pos_shop_code AS store_code,
# 	b.material_code,
# 	SUM( material_count ) overdue_num,
# CASE
		
# 		WHEN TIME_FORMAT( from_unixtime( ( manufacture_time + shelf_life ) / 1000 ), '%H:%i:%s' ) BETWEEN '00:00:00' 
# 		AND '08:00:00' THEN
# 			DATE_FORMAT( DATE_SUB( from_unixtime( ( manufacture_time + shelf_life ) / 1000 ), INTERVAL 1 DAY ), '%Y%m%d' ) ELSE DATE_FORMAT( from_unixtime( ( manufacture_time + shelf_life ) / 1000 ), '%Y%m%d' ) 
# 		END AS overdue_date 
# 	FROM
# 		ikms_shop.shop_rfid_contrast a
# 		INNER JOIN (
# 		SELECT
# 		b.material_code,
# 		b.CODE,
# 		b.dept_id,
# 		b.factory_code,
# 		b.flag 
# 	FROM
# 		(
# 		SELECT
# 			a.material_code,
# 			a.CODE,
# 			a.dept_id,
# 			a.factory_code,
# 			a.flag,
# 			ROW_NUMBER ( ) OVER ( PARTITION BY a.CODE, dept_id ORDER BY flag ASC ) rn 
# 		FROM
# 			(
# 			SELECT
# 				material_code,
# 				CODE,
# 				factory_code,
# 				dept_id,
# 				1 AS flag 
# 			FROM
# 				ikms_operate.ikms_dish_standard_rel 
# 			WHERE
# 				del_flag = '0' UNION ALL
# 			SELECT
# 				material_code,
# 				CODE,
# 				a1.factory_code,
# 				a2.dept_id,
# 				2 AS flag 
# 			FROM
# 				ikms_operate.ikms_dish_material_rel a1
# 				LEFT JOIN ( SELECT factory_code, dept_id FROM ikms_operate.ikms_dish_standard_rel GROUP BY factory_code, dept_id ) a2 ON a1.factory_code = a2.factory_code 
# 			WHERE
# 				del_flag = '0' 
# 			) a 
# 		WHERE
# 			a.dept_id IN ('109791','109792','109763','110021','110047') 
# 			AND a.CODE IN (SELECT  code
#         FROM    ikms_operate.ikms_dish_standard
#         WHERE   pos_shop_code IN ('102244','110919','110898','108128','101031') 
#         AND     switch_num = 1
#         AND     del_flag = 0
#         AND     `enable` = 'Y'
#         AND     is_delivery = '1')
# 		) b 
# 	WHERE
# 		rn = 1 
# 		) b ON a.standard_code = b.CODE
# 		AND a.dept_id = b.dept_id
# 	INNER JOIN 
# 		(SELECT dept_id,pos_shop_code FROM ikms_operate.ikms_shop GROUP BY dept_id,pos_shop_code) c
# 	ON a.dept_id = c.dept_id	
# 	WHERE
# 		a.dept_id IN ('109791','109792','109763','110021','110047') 
# 		AND del_flag = 0 
# 		AND is_out = 0 
# 	GROUP BY
# 		b.material_code,
# 		dish_name,
# 	CASE
# 			WHEN TIME_FORMAT( from_unixtime( ( manufacture_time + shelf_life ) / 1000 ), '%H:%i:%s' ) BETWEEN '00:00:00' 
# 			AND '08:00:00' THEN
# 			DATE_FORMAT( DATE_SUB( from_unixtime( ( manufacture_time + shelf_life ) / 1000 ), INTERVAL 1 DAY ), '%Y%m%d' ) ELSE DATE_FORMAT( from_unixtime( ( manufacture_time + shelf_life ) / 1000 ), '%Y%m%d' ) 
# 	END
#         '''
#         cur.execute(get_sql)  # 执行sql语句
#         get_df = pd.DataFrame(cur.fetchall())  # 获取结果转为dataframe
#         return get_df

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
                 endpoint='https://service.cn-beijing-vpc.maxcompute.aliyun-inc.com/api') #官方提供的接口  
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
                 endpoint='https://service.cn-beijing-vpc.maxcompute.aliyun-inc.com/api') #官方提供的接口  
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
                 endpoint='https://service.cn-beijing-vpc.maxcompute.aliyun-inc.com/api') #官方提供的接口  
        table = self.conf.get(section="input_table", option="material_min_qty")
        #获取取数表
        data = []
        sql = "SELECT store_name as shop_name,material_code,spec as min_spec,unit as min_unit FROM "+ table +" WHERE ds = MAX_PT('"+table +"') "

        with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
            data = reader.to_pandas()
        get_df = pd.DataFrame(data)

        return get_df
    
# 海豹新 库存水位法订货数据
class inputInventoryLevelNew(inputData):
    def __init__(self,ds,conf,db_conf,order_range):
        super(inputInventoryLevelNew,self).__init__(ds,conf,db_conf,order_range)

    def getData(self):
        # try:
        #     cp = conf_parser("shuiweixian")
        #     df = cp.gen_sql(cp.get_conf())
        #     df = df[['shop_name','material_code','inventory_level','inventory_level_unit','inventory_level_unit_code','order_num','order_num_unit','order_type','order_num_unit_code','rule_inventory_level_sign']]
        # except Exception:
        #     column = {'shop_name':[],'material_code':[],'inventory_level':[],'inventory_level_unit':[],'inventory_level_unit_code':[],'order_num':[],'order_num_unit':[],'order_type':[],'order_num_unit_code':[],'rule_inventory_level_sign':[]}
        #     df = pd.DataFrame(column)
        #     print("数据为空！")

        cp = conf_parser("shuiweixian")
        df = cp.gen_sql(cp.get_conf())
        df = df[['shop_name','material_code','inventory_level','inventory_level_unit','inventory_level_unit_code','order_num','order_type','order_num_unit','order_num_unit_code','_low_peakordercoefficient','_high_peakordercoefficient']]
        return df

# 海豹新 物料过保废弃配置
class inputMaterialOverdue(inputData):
    def __init__(self,ds,conf,db_conf,order_range):
        super(inputMaterialOverdue,self).__init__(ds,conf,db_conf,order_range)

    def getData(self):
        # try:
        #     cp = conf_parser("shuiweixian")
        #     df = cp.gen_sql(cp.get_conf())
        #     df = df[['shop_name','material_code','inventory_level','inventory_level_unit','inventory_level_unit_code','order_num','order_num_unit','order_type','order_num_unit_code','rule_inventory_level_sign']]
        # except Exception:
        #     column = {'shop_name':[],'material_code':[],'inventory_level':[],'inventory_level_unit':[],'inventory_level_unit_code':[],'order_num':[],'order_num_unit':[],'order_type':[],'order_num_unit_code':[],'rule_inventory_level_sign':[]}
        #     df = pd.DataFrame(column)
        #     print("数据为空！")

        cp = conf_parser("materialoverdue")
        df = cp.gen_sql(cp.get_conf())
        df = df[['shop_name','material_code','base_unit_code','shelf_life','open_quantity']]
        return df

# 海豹新 短保品兜底系数
class inputShortSafeNew(inputData):
    def __init__(self,ds,conf,db_conf,order_range):
        super(inputShortSafeNew,self).__init__(ds,conf,db_conf,order_range)

    def getData(self):
        try:
            cp = conf_parser("dbpddclxstz")
            df = cp.gen_sql(cp.get_conf())
            df = df[['shop_name','material_code','safe_min_cot','safe_max_cot']]
        except Exception:
            column = {'shop_name':[],'material_code':[],'safe_min_cot':[],'safe_max_cot':[]}
            df = pd.DataFrame(column)
            print("数据为空！")
        return df
# 海豹新 目标库存阈值数据
class inputTarInvThreshold(inputData):
    def __init__(self,ds,conf,db_conf,order_range):
        super(inputTarInvThreshold,self).__init__(ds,conf,db_conf,order_range)

    def getData(self):
        cp = conf_parser("tarinvthreshold")
        df = cp.gen_sql(cp.get_conf())
        df = df[['shop_name','material_code','max_target_inventory','min_target_inventory','a_1','a_2','a_3','a_4','b_1_1','b_1_2','b_2_1','b_2_2','c_1_1','c_1_2']]
        return df

# 海豹 适配整规格配置
class inputSpecRound(inputData):
    def __init__(self,ds,conf,db_conf,order_range):
        super(inputSpecRound,self).__init__(ds,conf,db_conf,order_range)

    def getData(self):
        cp = conf_parser("specround")
        df = cp.gen_sql(cp.get_conf())
        print(df)
        df = df[['shop_name','material_code','round_unit_code','round_safe','round_threshold']]
        return df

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
                 endpoint='https://service.cn-beijing-vpc.maxcompute.aliyun-inc.com/api') #官方提供的接口  
        table = self.conf.get(section="input_table", option="material_base_prioity")
        #获取取数表
        data = []
        sql = "SELECT store_code,material_code,dish_unicode||'-'||materia_relate_id AS materia_unicode,rn FROM "+ table +" WHERE ds = MAX_PT('"+table +"') " + self.query_condition

        with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
            data = reader.to_pandas()
        get_df = pd.DataFrame(data)

        return get_df


#昨日出库数据
class inputMaterialOutBound(inputData):
    def __init__(self,ds,conf,db_conf,order_range):
        super(inputMaterialOutBound,self).__init__(ds,conf,db_conf,order_range)
        
    def initOrderRange(self,order_range):
        if order_range is not None and len(order_range)>0:
            if order_range["pos_store_id"] is not None and len(order_range["pos_store_id"]) > 0:
                self.query_condition += " and shop_id in (" + ','.join("\'"+i+"\'" for i in order_range["pos_store_id"] ) +")"
            if order_range["material_code"] is not None and len(order_range["material_code"]) > 0:
                self.query_condition += " and material_code in (" + ','.join("\'"+i+"\'" for i in order_range["material_code"] ) +")"
    
    def deal(self,df):        
        return df
        
    def getData(self):
        try:
            df = self.fetch()
            df = self.deal(df)
        except Exception:
            column = {'pos_store_id':[],'material_code':[],'out_sale':[],'residue':[]}
            df = pd.DataFrame(column)
            print("数据为空！")

        return df
    def fetch(self):
        o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd', #登陆账号                                                                        
                 secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB', #登陆密码                                                          
                 project='uat', #odps上的项目名称                                                                                       
                 endpoint='https://service.cn-beijing-vpc.maxcompute.aliyun-inc.com/api') #官方提供的接口  
        table = self.conf.get(section="input_table", option="material_out_bound")
        #获取取数表
        data = []
        sql = "SELECT shop_id AS pos_store_id,material_code,out_sale,residue FROM "+ table +" WHERE ds = MAX_PT('"+table +"') " + self.query_condition

        with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
            data = reader.to_pandas()
        get_df = pd.DataFrame(data)

        return get_df

# 约束条件配置
class inputConstraintCondition(inputData):
    def __init__(self,ds,conf,db_conf,order_range):
        super(inputConstraintCondition,self).__init__(ds,conf,db_conf,order_range)
    
    def deal(self,df):        
        return df
        
    def getData(self):
        try:
            df = self.fetch()
            df = self.deal(df)
        except Exception:
            column = {'id':[],'name':[],'type':[],'unit':[],
                    'supplier':[],'area':[],'shop':[],'category':[],
                    'temperature_range':[],'material':[],'exclude_material':[],'params':[],
                    'condition_text':[],'condition_value':[],'priority':[],'shop_split':[],
                    'material_split':[],'create_time':[],'effect_time':[],
                    'expiration_time':[],'dr':[]
            }
            df = pd.DataFrame(column)
            print("数据为空！")

        return df
    def fetch(self):
        o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd', #登陆账号                                                                        
                 secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB', #登陆密码                                                          
                 project='uat', #odps上的项目名称                                                                                       
                 endpoint='https://service.cn-beijing-vpc.maxcompute.aliyun-inc.com/api') #官方提供的接口  
        table = self.conf.get(section="input_table", option="constraint_condition")
        #获取取数表
        data = []
        sql = """
            select 
            pr.id,
            pr.name, -- 约束名称
            pr.type,   --约束类型code
            pr.unit,  --约束单位code
            pr.supplier, --供应商
            pr.area, --区域列表
            pr.shop, --门店列表
            pr.category, --物料分类列表
            pr.temperature_range, --温区列表
            pr.material, --物料列表
            pr.exclude_material, --物料黑名单
            pr.params, --约束参数
            pr.condition_text, --约束条件
            pr.condition_value,  --约束值
            pr.priority,  --优先级
            pr.shop_split
            ,pr.material_split,pr.create_time,pr.effect_time,pr.expiration_time,pr.dr
            from {table} pr
            WHERE 
            ds = MAX_PT ('{table}')
            and dr='N'
        """.format (table=table)
        with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
            data = reader.to_pandas()
        get_df = pd.DataFrame(data)

        return get_df

#成品菜订货规格
class inputIkmsSpec(inputData):
    def __init__(self,ds,conf,db_conf,order_range):
        super(inputIkmsSpec,self).__init__(ds,conf,db_conf,order_range)
            
    def deal(self,df):
    
        return df
            
    def getData(self):
        try:
            df = self.fetch()
            df = self.deal(df)
        except Exception:
            column = {'store_code':[],'material_code':[],'busi_date':[],'qty_add':[],'up_ratio':[],'moq':[]}
            df = pd.DataFrame(column)
            print("数据为空！")
        return df

    def fetch(self):
        o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd', #登陆账号                                                                        
                 secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB', #登陆密码                                                          
                 project='uat', #odps上的项目名称                                                                                       
                 endpoint='https://service.cn-beijing-vpc.maxcompute.aliyun-inc.com/api') #官方提供的接口  
        table = self.conf.get(section="input_table", option="short_black")
        #获取取数表
        data = []
        sql = '''
            SELECT 
        shop_code AS store_code
        ,material_code
        ,busi_date
        ,CASE WHEN WEEKDAY(TO_DATE(busi_date,'yyyymmdd')) IN (0,1,2,3) AND day_weather LIKE '%雨%' THEN rain_1_4
            WHEN WEEKDAY(TO_DATE(busi_date,'yyyymmdd')) IN (0,1,2,3) AND day_weather NOT LIKE '%雨%' THEN n_rain_1_4
            WHEN WEEKDAY(TO_DATE(busi_date,'yyyymmdd')) IN (4,5,6) AND day_weather LIKE '%雨%' THEN rain_5_7
            WHEN WEEKDAY(TO_DATE(busi_date,'yyyymmdd')) IN (4,5,6) AND day_weather NOT LIKE '%雨%' THEN n_rain_5_7
            ELSE 0
            END AS qty_add
        ,CASE WHEN WEEKDAY(TO_DATE(busi_date,'yyyymmdd')) IN (0,1,2,3) THEN week1_4_ratio
            WHEN WEEKDAY(TO_DATE(busi_date,'yyyymmdd')) IN (4) THEN week_5_ratio
            WHEN WEEKDAY(TO_DATE(busi_date,'yyyymmdd')) IN (5) THEN week_6_ratio
            WHEN WEEKDAY(TO_DATE(busi_date,'yyyymmdd')) IN (6) THEN week_7_ratio
            ELSE 0
            END AS up_ratio
        ,moq
        FROM 
            (SELECT 
                shop_code,standard_code,rain_1_4,rain_5_7,n_rain_1_4,n_rain_5_7
                ,TO_CHAR(DATEADD(GETDATE(),2,'dd'),'yyyymmdd') AS busi_date
                ,week1_4_ratio,week_5_ratio,week_6_ratio,week_7_ratio,moq,material_code
                FROM udi.src_ikms_takeaway_forecast_df
            WHERE ds = MAX_PT ('udi.src_ikms_takeaway_forecast_df')
            ) a 
        LEFT JOIN 
            (SELECT
                area,daytime,day_weather
            FROM alg_prd.ods_future_weather_info_di
            WHERE ds = MAX_PT ('alg_prd.ods_future_weather_info_di')
            AND area = '海淀'
            ) b  
        ON  a.busi_date = b.daytime
        '''

        with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
            data = reader.to_pandas()
        get_df = pd.DataFrame(data)

        return get_df

#果蔬短保策略黑名单
class inputShortBlack(inputData):
    def __init__(self,ds,conf,db_conf,order_range):
        super(inputShortBlack,self).__init__(ds,conf,db_conf,order_range)
        
    def deal(self,df):
    
        return df
            
    def getData(self):
        try:
            df = self.fetch()
            df = self.deal(df)
        except Exception:
            column = {'material_code':[],'short_black':[]}
            df = pd.DataFrame(column)
            print("数据为空！")
        return df

    def fetch(self):
        o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd', #登陆账号                                                                        
                 secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB', #登陆密码                                                          
                 project='uat', #odps上的项目名称                                                                                       
                 endpoint='https://service.cn-beijing-vpc.maxcompute.aliyun-inc.com/api') #官方提供的接口  
        table = self.conf.get(section="input_table", option="short_black")
        #获取取数表
        data = []
        sql = "SELECT material_code,1 AS short_black FROM "+ table +" WHERE ds = MAX_PT('"+table +"') "

        with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
            data = reader.to_pandas()
        get_df = pd.DataFrame(data)

        return get_df

#早截单配置数据
class inputCutoff(inputData):
    def __init__(self,ds,conf,db_conf,order_range):
        super(inputCutoff,self).__init__(ds,conf,db_conf,order_range)
        
    def deal(self,df):
        # print(df)

        return df
            
    def getData(self):
        try:
            df = self.fetch()
            df = self.deal(df)
        except Exception:
            column = {'shop_name':[],'category_name':[],'cutoff_flag':''}
            df = pd.DataFrame(column)
            print("数据为空！")
        return df

    def fetch(self):
        o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd', #登陆账号                                                                        
                 secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB', #登陆密码                                                          
                 project='uat', #odps上的项目名称                                                                                       
                 endpoint='https://service.cn-beijing-vpc.maxcompute.aliyun-inc.com/api') #官方提供的接口  
        table = self.conf.get(section="input_table", option="cutoff")
        #获取取数表
        data = []
        sql = "SELECT shop_name,category_name,1 AS cutoff_flag FROM "+table+" WHERE ds = MAX_PT('"+table+"')"

        with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
            data = reader.to_pandas()
        get_df = pd.DataFrame(data)
        get_df.columns = ["shop_name","category_name","cutoff_flag"]
        return get_df

#新品数据
class inputNewMaterialFlag(inputData):
    def __init__(self,ds,conf,db_conf,order_range):
        super(inputNewMaterialFlag,self).__init__(ds,conf,db_conf,order_range)
    
    def initOrderRange(self,order_range):
        if order_range is not None and len(order_range)>0:
            if order_range["pos_store_id"] is not None and len(order_range["pos_store_id"]) > 0:
                self.query_condition += " and pos_store_id in (" + ','.join("\'"+i+"\'" for i in order_range["pos_store_id"] ) +")"
            if order_range["material_code"] is not None and len(order_range["material_code"]) > 0:
                self.query_condition += " and material_code in (" + ','.join("\'"+i+"\'" for i in order_range["material_code"] ) +")"
    
    def deal(self,df):
        def tmp(x):
            data = {"new_material_flag":x["new_material_flag"],"sale_quantity":x["sale_quantity"],"rate":x["rate"]}
            rslt = json.dumps(data)
            return rslt
        
        df["new_material_json"] = df.apply(tmp,axis=1)
        df = df[["pos_store_id","material_code","new_material_flag","new_material_json"]]
        return df

    def getData(self):        
        try:
            df = self.fetch()
            df = self.deal(df)
        except Exception:
            column = {'pos_store_id':[],'material_code':[],'new_material_flag':[],'new_material_json':[]}
            df = pd.DataFrame(column)
            print("数据为空！")
        return df

    def fetch(self):
        o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd', #登陆账号                                                                        
                 secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB', #登陆密码                                                          
                 project='uat', #odps上的项目名称                                                                                       
                 endpoint='https://service.cn-beijing-vpc.maxcompute.aliyun-inc.com/api') #官方提供的接口  
        table = self.conf.get(section="input_table", option="new_material_flag")
        #获取取数表
        data = []
        sql = "SELECT pos_store_id,material_code,is_type,sale_quantity,rate  FROM "+ table +" WHERE ds = MAX_PT('"+table +"') "+ self.query_condition

        with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
            data = reader.to_pandas()
        get_df = pd.DataFrame(data)
        get_df.columns = ["pos_store_id","material_code","new_material_flag","sale_quantity","rate"]
        return get_df

# 海豹底料兜底配置数据
class inputPrimersHood(inputData):
    def __init__(self,ds,conf,db_conf,order_range):
        super(inputPrimersHood,self).__init__(ds,conf,db_conf,order_range)

    def deal(self,df):
        def tmp(x):
            data = {"strategy_branch":x["strategy_branch"],"is_parameter":x["is_parameter"],"inv_normal_min_zz":x["inv_normal_min_zz"],"inv_normal_max_zz":x["inv_normal_max_zz"],"inv_high_grade":x["inv_high_grade"],"inv_high_num":x["inv_high_num"],"inv_low_grade":x["inv_low_grade"],"inv_low_num":x["inv_low_num"]}
            rslt = json.dumps(data)
            return rslt
        
        df["primers_hood_json"] = df.apply(tmp,axis=1)
        df = df[["shop_name","material_code","primers_hood_json"]]
        return df

    def getData(self):
        df = self.fetch()
        df = self.deal(df)
        return df

    def fetch(self):
        cp = conf_parser("primersddclxs")
        df = cp.gen_sql(cp.get_conf())
        df = df[['shop_name','material_code','strategy_branch','is_parameter','inv_normal_min_zz','inv_normal_max_zz','inv_high_grade','inv_high_num','inv_low_grade','inv_low_num']]
        return df

# 特殊物料需要加量配置
class inputSpecialMaterialDosage(inputData):
    def __init__(self,ds,conf,db_conf,order_range):
        super(inputSpecialMaterialDosage,self).__init__(ds,conf,db_conf,order_range)

    def deal(self,df):
        def tmp(x):
            data = {"tab_num":x["tab_num"],"material_dosage":x["material_dosage"],"dosage_unit_code":x["dosage_unit_code"]}
            rslt = json.dumps(data)
            return rslt
        
        df["special_material_dosage_json"] = df.apply(tmp,axis=1)
        df = df[["shop_name","material_code","special_material_dosage_json"]]
        return df

    def getData(self):
        try:
            df = self.fetch()
            df = self.deal(df)
        except Exception:
            column = {'shop_name':[],'material_code':[],'special_material_dosage_json':[]}
            df = pd.DataFrame(column)
            print("数据为空！")
        return df

    def fetch(self):
        cp = conf_parser("specialmaterialdosage")
        df = cp.gen_sql(cp.get_conf())
        df = df[['shop_name','material_code','tab_num','material_dosage','dosage_unit_code']]
        return df
# 海豹，冷冻兜底系数
class inputForzenHood(inputData):
    def __init__(self,ds,conf,db_conf,order_range):
        super(inputForzenHood,self).__init__(ds,conf,db_conf,order_range)

    def getData(self):
        try:
            cp = conf_parser("frozencoefficient")
            df = cp.gen_sql(cp.get_conf())
            df = df[['shop_name','material_code','lower_coefficient_1','lower_coefficient_2','lower_coefficient_3','lower_coefficients','upper_coefficient_1','upper_coefficient_2','upper_coefficient_3','upper_coefficients']]
        except Exception:
            column = {'shop_name':[],'material_code':[],'lower_coefficient_1':[]}
            df = pd.DataFrame(column)
            print("数据为空！")
        return df

# 海豹新 可用日配置
class inputAvailableDays(inputData):
    def __init__(self,ds,conf,db_conf,order_range):
        super(inputAvailableDays,self).__init__(ds,conf,db_conf,order_range)

    def getData(self):
        try:
            cp = conf_parser("dhhkyr")
            df = cp.gen_sql(cp.get_conf())
            df = df[['shop_name','material_code','is_deal_busi_day','day_nums']]
        except Exception:
            column = {'shop_name':[],'material_code':[],'is_deal_busi_day':[],'day_nums':[]}
            df = pd.DataFrame(column)
            print("数据为空！")
        print(df)
        return df