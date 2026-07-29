#!/usr/bin/env python
# coding: utf-8

import inputData
import configparser #引入模块
import pandas as pd

        
class inputDataExtractor():
    def __init__(self,conf):
        self.conf = conf
        self.order_range = None
        self.data = {}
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
    
    def getOrderRange(self,df):
        self.order_range = {}
        self.order_range["store_code"] = list(set(list(df["store_code"])))
        self.order_range["material_code"] = list(set(list(df["material_code"])))
        self.order_range["sap_store_id"] = list(set(list(df["sap_store_id"])))
        self.order_range["pos_store_id"] = list(set(list(df["pos_store_id"])))

    def fetchAllData(self,ds):
        conf = self.conf
        data_list = conf.options('input_db')
        for input_data_module in data_list:
            input_data_class_name = "input" + self.conf2classname(input_data_module)
            db = conf.get('input_db',input_data_module)
            table = conf.get('input_table',input_data_module)
            
            s = "inputData."+input_data_class_name+"('"+ds+"',self.order_range)"
            obj = eval(s)
            
            df = obj.getData()
            
            if input_data_module == "order_conf" and df is not None and df.shape[0] > 0:
                self.getOrderRange(df)
            self.data[input_data_module] = df
            print(input_data_module,"None" if df is None else df.shape[0])
            
    def getData(self,ds,version,calc_time):
        self.fetchAllData(ds)
        result = self.mergeData()
        self.errData(result,version,ds,calc_time)
        self.fixData(result)
        return result
    
    def loadHisData(self,his_version):
        print("灰度回测环境，加载历史版本数据"+his_version)
    
    def fixData(self,df):
        df["forecast"] = df["forecast"].fillna("{}")
        df["forecast_stddev"] = df["forecast_stddev"].fillna("{}")
        df["inventory"] = df["inventory"].fillna(0)
        df["trans_inventory"] = df["trans_inventory"].fillna("{}")
        df["logistic"] = df["logistic"].fillna("{\"leading_time\":1}")
        df["spec"] = df["spec"].fillna("{\"spec\":[]}")
        df["bom"] = df["bom"].fillna("{}")
        df["order_freq"] = df["order_freq"].fillna("{\"no_order_date\":[]}")

        
    def errData(self,df,version,ds,calc_time):
        #calc_hour = datetime.datetime.now().hour
        #计算时
        calc_hour = version[8:10]
        #状态编码 0 正常 1 严重
        if df["store_code"].isnull().sum() > 10 or df["material_code"].isnull().sum() > 20:
            status_code = '1'
        else:
            status_code = '0'
        #状态msg
        status_msg = str(df["store_code"].isnull().sum()) + "_" + str(df["material_code"].isnull().sum())
        #取数范围
        order_cnt = len(df)
        #取数明细
        #order_conf = version[["version1","version2"]].to_json() #取数明细暂时不要
        #失败数量
        error_order_cnt = len(df[df[['forecast','forecast_stddev','bom','spec']].isnull().T.any()][['forecast','forecast_stddev','bom','spec']])
        #成功数量
        success_order_cnt = int(order_cnt) - int(error_order_cnt)
        #警告数量
        warning_order_cnt = len(df[df[['inventory','trans_inventory','logistic']].isnull().T.any()][['inventory','trans_inventory','logistic']])
        #资源配置 暂不列出
        conf = ''
        #日志明细
        df_test = df[['store_code','material_code']]
        #df_test.duplicated()
        df_test.drop_duplicates(inplace=True) #根据门店code 物料编码 去除重复项
        repeat = order_cnt - len(df_test)
        run_log = "{\"no_empty\": {"+ "\"store_code:\"" + str(df["store_code"].isnull().sum())+ "\"pos_store_id:\"" + str(df["pos_store_id"].isnull().sum())+ "\"material_code:\"" + str(df["material_code"].isnull().sum()) + "\"forecast:\"" + str(df["forecast"].isnull().sum())+ "\"forecast_stddev:\"" + str(df["forecast_stddev"].isnull().sum())+ "\"inventory:\"" + str(df["inventory"].isnull().sum())+ "\"trans_inventory:\"" + str(df["trans_inventory"].isnull().sum())+ "\"logistic:\"" + str(df["logistic"].isnull().sum())+ "\"spec:\"" + str(df["spec"].isnull().sum())+ "\"bom:\"" + str(df["bom"].isnull().sum())+ "\"order_freq:\"" + str(df["order_freq"].isnull().sum()) + "}\"repeat\": {" + "\"store_code_material_code:\"" + str(repeat) + "\"}}"
        


        status_log = pd.DataFrame([[version,ds,calc_hour,calc_time,run_log,status_code,status_msg,order_cnt,error_order_cnt,success_order_cnt,warning_order_cnt,conf]],columns=['version','calc_date','calc_hour','create_time','run_log','status_code','status_msg','order_cnt','error_order_cnt','success_order_cnt','warning_order_cnt','conf'])
        return status_log

        
    def mergeData(self):
        conf = self.conf
        if conf.get("env","env") == "develop":
            his_version = conf.get("env","version")
            loadHisData(his_version)
        
        df_base = self.data["order_conf"][["store_code","pos_store_id","shop_name","material_code","material_name","category_id","ds","material_base_unit_code","material_base_unit_name"]]
        
        df_forecast = self.data["forecast"]
        df_base = pd.merge(df_base,df_forecast,on=["store_code","material_code"],how = 'left')
        
        df_forecast_stddev = self.data["forecast_stddev"]
        df_base = pd.merge(df_base,df_forecast_stddev,on=["store_code","material_code"],how = 'left')
        
        df_inventory = self.data["inventory"]
        df_base = pd.merge(df_base,df_inventory,on=["pos_store_id","material_code"],how = 'left')
        
        df_trans_inventory = self.data["trans_inventory"]
        df_base = pd.merge(df_base,df_trans_inventory,on=["store_code","material_code"],how = 'left')
        
        df_logistic = self.data["logistic"]
        df_base = pd.merge(df_base,df_logistic,on=["store_code","material_code"],how = 'left')
        
        df_order_freq_conf = self.data["order_freq_conf"]
        df_base = pd.merge(df_base,df_order_freq_conf,on=["store_code","material_code"],how = 'left')
        df_spec = self.data["spec"]
        df_base = pd.merge(df_base,df_spec,on=["store_code","material_code"],how = 'left')
        
        df_bom = self.data["bom"]
        df_base = pd.merge(df_base,df_bom,on=["material_code"],how = 'left')
        print("合并所有输入数据返回")
        return df_base
    




