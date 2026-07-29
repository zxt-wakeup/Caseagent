##@resource_reference{"order_conf.ini"}
##@resource_reference{"order_db_conf.ini"}
##@resource_reference{"parse_config_data.py"}
import configparser

import json
import pandas as pd
import pymysql
from odps import ODPS
import sys, os

from odps import options

sys.path.append(os.path.dirname(os.path.abspath('order_conf.ini')))
sys.path.append(os.path.dirname(os.path.abspath('order_db_conf.ini')))
sys.path.append(os.path.dirname(os.path.abspath('parse_config_data.py')))

from parse_config_data import conf_parser


class inputSpec():
    def __init__(self, ds, conf, db_conf):
        self.ds = ds
        self.conf = conf
        self.db_conf = db_conf

    # 处理json
    # get_df['storage_mode_label'] = get_df['sku_properties'].apply(lambda x: json.loads(x)['baseProp']["storageModeLabel"])
    def get_json(self, x):
        x["storage_mode_label"] = ""
        x["jiqDay"] = ""
        if "storageModeLabel" in json.loads(x["sku_properties"])['baseProp']:
            x["storage_mode_label"] = json.loads(x["sku_properties"])['baseProp']["storageModeLabel"]
        elif "jiqDay" in json.loads(x["sku_properties"])['baseProp']:
            x["jiqDay"] = json.loads(x["sku_properties"])['baseProp']["jiqDay"]
        else:
            pass
        return x["storage_mode_label"]

    def deal(self, df):
        get_df, get_df2, get_df3, df_store = self.fetch()
        # get_df["storage_mode_label"] = get_df.apply(self.get_json,axis = 1)
        get_df = get_df.merge(df_store, on=['sap_store_id'], how='inner')
        get_df = pd.merge(get_df, get_df3, on=['store_name', 'material_code'], how='left')
        get_df = pd.merge(get_df, get_df2, on=['pos_store_id', 'material_code', 'unit_code'], how='left')
        df = get_df[
            ["store_code", "material_code", "source_code", "unit_name", "unit_code", "min_quantity", "new_min_quantity",
             "business_type", "new_business_type", "storage_mode_label", "tag", "sku_type", "storage_type", "status"]]
        df['new_min_quantity'] = df['new_min_quantity'].fillna(0)
        df['new_business_type'] = df['new_business_type'].fillna("None")
        df["min_quantity"] = df["min_quantity"].astype("str")
        df["new_min_quantity"] = df["new_min_quantity"].astype("str")

        def f(s):
            dic = {}
            dic["spec"] = []
            for index, row in s.iterrows():
                dic["spec"].append({"source_code": row["source_code"], "material_unit_name": row["unit_name"],
                                    "material_unit_code": row["unit_code"], "min_quantity": row["min_quantity"],
                                    "business_type": row["business_type"],
                                    "storage_mode_label": row["storage_mode_label"], "tag": row["tag"],
                                    "sku_type": row["sku_type"], "storage_type": row["storage_type"],
                                    "status": row["status"], 'new_business_type': row['new_business_type'],
                                    'new_min_quantity': row['new_min_quantity']})
            return json.dumps(dic)

        # 更新处理开货规格逻辑,取出符合逻辑的规格，优先ZS，没有ZS的取FZS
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

        result = df.groupby(["store_code", "material_code"]).apply(f).reset_index(drop=False)
        result.columns = ["store_code", "material_code", "spec"]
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
        # df = self.fetch()
        df = self.deal('1')
        print(df)
        return df

    def fetch(self):
        jdbc = self.conf.get(section="input_db", option="spec")
        # 获取数据库连接信息
        host = self.db_conf.get(section=jdbc, option="host")
        port = self.db_conf.get(section=jdbc, option="port")
        user = self.db_conf.get(section=jdbc, option="user")
        password = self.db_conf.get(section=jdbc, option="password")
        db = self.db_conf.get(section=jdbc, option="db")
        # 获取取数表
        table1 = self.conf.get(section="input_table", option="spec")
        table2 = self.conf.get(section="input_table", option="gyl_store")
        table3 = self.conf.get(section="input_table", option="sku3")
        # 连接数据库
        con = pymysql.connect(host=host,
                              port=int(port),
                              user=user,
                              password=password,
                              db=db,
                              charset="utf8")
        cur = con.cursor(cursor=pymysql.cursors.DictCursor)

        sql2 = "select shop_id as pos_store_id,material_code,unit_code,min_quantity as new_min_quantity,supplier_code from scm_min_quantity_config where dr='N' and min_quantity!='None' and shop_id = '452D063A4E112203000163E06628F01A' "
        cur.execute(sql2)
        get_df2 = pd.DataFrame(cur.fetchall())

        # 获取数据库连接信息
        o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd',
                 # 登陆账号
                 secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB',
                 # 登陆密码
                 project='uat',
                 # odps上的项目名称
                 endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api')  # 官方提供的接口

        # 获取取数表
        table = self.conf.get(section="input_table", option="store")
        data = []
        sql = "select store_code,sap_store_id,store_name,pos_store_id FROM " + table + " WHERE ds = max_pt('" + table + "') and pos_store_id = '452D063A4E112203000163E06628F01A' "
        n = 0

        with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
            for record in reader:
                data.append([record["store_code"], record["sap_store_id"], record["store_name"], record["pos_store_id"],
                             self.ds])
                n += 1
        df_store = pd.DataFrame(data)
        df_store.columns = ["store_code", "sap_store_id", "store_name", "pos_store_id", "ds"]

        # 开货规格数据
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
        AND c.conversion_sku_id is not null and a.sap_code = '4049136'
        """
        with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
            data = reader.to_pandas()
        get_df = pd.DataFrame(data)

        # 引入ZS/FZS配置数据
        cp = conf_parser("specifysuppliers")
        df_supplier = cp.gen_sql(cp.get_conf())
        df_supplier = df_supplier[['shop_name', 'material_code', 'deliverymode']]
        df_supplier.columns = ["store_name", "material_code", "new_business_type"]
        print(get_df)
        return get_df, get_df2, df_supplier, df_store


conf = configparser.ConfigParser()
conf.read('order_conf.ini', encoding='utf-8')

db_conf = configparser.ConfigParser()
db_conf.read('order_db_conf.ini', encoding='utf-8')

ds = '20250401'
conf = conf
db_conf = db_conf
d = inputSpec(ds, conf, db_conf)
data = d.getData()
print(data)
print(data['spec'])
data = data.values.tolist()
print(len(data))
data = '--'.join(data[0])
import oss2
auth = oss2.Auth('LTAI5tHR2kA15sReE43dyBzd', 'ivet83K57dGWyulGw2bbmtXb7HdGFB')
bucket = oss2.Bucket(auth, 'http://oss-cn-beijing-internal.aliyuncs.com', 'hdl-prod-algo')
obj = bucket.put_object('result.txt', data)
