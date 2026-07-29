#!/usr/bin/env python
# coding: utf-8

import inputData
import configparser #引入模块
import pandas as pd
import json,datetime
from datetime import datetime as dt
     
class inputDataExtractor():
    def __init__(self,conf,db_conf):
        self.conf = conf
        self.db_conf = db_conf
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
        self.order_range["shop_name"] = list(set(list(df["shop_name"])))
        self.order_range["material_name"] = list(set(list(df["material_name"])))

    def fetchAllData(self,ds):
        conf = self.conf
        db_conf = self.db_conf
        data_list = conf.options('input_db')
        print(data_list)
        for input_data_module in data_list:
            current_time = dt.now()
            print("当前时间",current_time)
            input_data_class_name = "input" + self.conf2classname(input_data_module)
            db = conf.get('input_db',input_data_module)
            table = conf.get('input_table',input_data_module)
            
            s = "inputData."+input_data_class_name+"('"+ds+"',self.conf,self.db_conf,self.order_range)"
            print(s)
            obj = eval(s)
            
            df = obj.getData()
            
            if input_data_module == "order_conf" and df is not None and df.shape[0] > 0:
                self.getOrderRange(df)
            self.data[input_data_module] = df
            end_time = dt.now()
            print("结束时间",end_time)
            duration = end_time-current_time
            print("耗时",duration.total_seconds(),"秒")
            print(input_data_module,"None" if df is None else df.shape[0])
            
    def getData(self,ds,version,calc_time):
        self.fetchAllData(ds)
        result,df_constraint_condition = self.mergeData(ds)
        status_log = self.errData(result,version,ds,calc_time)
        self.fixData(result,ds)
        return result,df_constraint_condition,status_log
    
    def loadHisData(self,his_version):
        print("灰度回测环境，加载历史版本数据"+his_version)
    
    def fixData(self,df,ds):
        calc_date = datetime.datetime.strptime(ds, "%Y%m%d")
        # 默认预计交货日期，明天
        deliver_date = calc_date + datetime.timedelta(days=1)
        str_deliver_date = datetime.datetime.strftime(deliver_date, "%Y%m%d")

        df["inventory"] = df["inventory"].fillna(0)
        df["trans_inventory"] = df["trans_inventory"].fillna("{}")
        df["fc_list"] = df["fc_list"].fillna("{}")
        df["logistic"] = df["logistic"].fillna("{\"leading_time\":1}")
        df["spec"] = df["spec"].fillna("{}")
        df["bom"] = df["bom"].fillna("{}")
        df["order_freq"] = df["order_freq"].fillna("{\"no_order_date\":[]}")
        df["dish_status"] = df["dish_status"].fillna("{}")
        df["material_sale"] = df["material_sale"].fillna("{}")
        df["sell"] = df["sell"].fillna(0)
        df["proportion"] = df["proportion"].fillna(0)
        df["order_result_manual"] = df["order_result_manual"].fillna(-1)
        df["real_inventory"] = df["real_inventory"].fillna(0)
        df["receive"] = df["receive"].fillna(0)
        df["stock_days"] = df["stock_days"].fillna(0)
        df["min_target_inventory"] = df["min_target_inventory"].fillna(-1)
        df["max_target_inventory"] = df["max_target_inventory"].fillna(-1)
        # df["overdue_inventory"] = df["overdue_inventory"].fillna("{}")
        df["materia_relate_id"] = df["materia_relate_id"].fillna(0)
        df["prioity"] = df["prioity"].fillna("{}")
        df["thaw_time"] = df["thaw_time"].fillna(0)
        df["min_spec"] = df["min_spec"].fillna(0)
        df["min_unit"] = df["min_unit"].fillna(0)
        # df["base_prioity"] = df["base_prioity"].fillna("{}")
        # df["sell_ikms"] = df["sell_ikms"].fillna(0)
        df["order_type"] = df["order_type"].fillna("normal")
        df["out_sale"] = df["out_sale"].fillna(0)
        df["residue"] = df["residue"].fillna(0)
        df["avg_hight_dailysales"] = df["avg_hight_dailysales"].fillna(0.1)
        df["avg_low_dailysales"] = df["avg_low_dailysales"].fillna(0.1)
        df["max_qty"] = df["max_qty"].fillna(0.1)
        df["open_num_today"] = df["open_num_today"].fillna(0)
        df["moq"] = df["moq"].fillna(1)
        df["up_ratio"] = df["up_ratio"].fillna(0)
        df["qty_add"] = df["qty_add"].fillna(0)
        df["date_type_list"] = df["date_type_list"].fillna("[]")
        df["recommend_list"] = df["recommend_list"].fillna("{}")
        df["sale_out_list"] = df["sale_out_list"].fillna("{}")
        df["safe_day"] = df["safe_day"].fillna(7)
        df["next_order_date"] = df["next_order_date"].fillna(str_deliver_date)
        df["work_time"] = df["work_time"].fillna(0)
        df["safe_min_cot"] = df["safe_min_cot"].fillna(-1)
        df["safe_max_cot"] = df["safe_max_cot"].fillna(-1)
        df["_high_peakordercoefficient"] = df["_high_peakordercoefficient"].fillna(0.0)
        df["_low_peakordercoefficient"] = df["_low_peakordercoefficient"].fillna(0.0)
        df["cutoff_flag"] = df["cutoff_flag"].fillna(0)
        df["a_1"] = df["a_1"].fillna(0)
        df["a_2"] = df["a_2"].fillna(0)
        df["a_3"] = df["a_3"].fillna(0)
        df["a_4"] = df["a_4"].fillna(0)
        df["b_1_1"] = df["b_1_1"].fillna(0)
        df["b_1_2"] = df["b_1_2"].fillna(0)
        df["b_2_1"] = df["b_2_1"].fillna(0)
        df["b_2_2"] = df["b_2_2"].fillna(0)
        df["c_1_1"] = df["c_1_1"].fillna(1)
        df["c_1_2"] = df["c_1_2"].fillna(1)
        df["round_safe"] = df["round_safe"].fillna(1)
        df["round_threshold"] = df["round_threshold"].fillna(1)
        df["round_unit_code"] = df["round_unit_code"].fillna('X')
        df["open_quantity"] = df["open_quantity"].fillna(0.1)
        df["shelf_life"] = df["shelf_life"].fillna(0)
        df["base_unit_code"] = df["base_unit_code"].fillna('X')
        df["new_material_flag"] = df["new_material_flag"].fillna('X')
        df["new_material_json"] = df["new_material_json"].fillna('{}')
        df["primers_hood_json"] = df["primers_hood_json"].fillna('{}')
        df["special_material_dosage_json"] = df["special_material_dosage_json"].fillna('{}')
        df["max_30_in"] = df["max_30_in"].fillna('{}')
        df["recommend_abnormal_flag"] = df["recommend_abnormal_flag"].fillna('0')
        df["recommend_diff"] = df["recommend_diff"].fillna('{}')
        df["learning_about_humanity"] = df["learning_about_humanity"].fillna('{}')
        df["lower_coefficient_1"] = df["lower_coefficient_1"].fillna(-1)
        df["inventory_y"] = df["inventory_y"].fillna(0)
        df["order_real_rate"] = df["order_real_rate"].fillna('{}')
        df["order_date_real_order"] = df["order_date_real_order"].fillna('{}')
        df["order_real_json"] = df["order_real_json"].fillna('{}')
        df["is_deal_busi_day"] = df["is_deal_busi_day"].fillna('')
        df["day_nums"] = df["day_nums"].fillna(1)

    def errDataNoEmpty(self,df): #非空校验
        #关键字段
        critical = len(df[df[['store_code','pos_store_id','material_code','fc_list','bom','spec']].isnull().T.any()][['store_code','pos_store_id','material_code','fc_list','bom','spec']])
        #辅助字段
        aided = len(df[df[['inventory','trans_inventory','logistic','order_freq']].isnull().T.any()][['inventory','trans_inventory','logistic','order_freq']])
        #状态编码 0 正常 1 警告 2堵塞 (关键字段出现空值为2，辅助字段空值占比超过0.5为1，否则为0)
        if critical > 0 or len(df) == 0:
            status_code_ne = '2'
        elif aided/len(df)>0.5 and len(df) > 0:
            status_code_ne = '1'
        else:
            status_code_ne = '0'
            
        #状态msg
        status_msg_ne = str(critical) + "_" + str(aided)
        #日志明细
        run_log_ne = {
            'no_empty' : {
                'order_cnt' : len(df),
                'critical' : critical,
                'critical_in' : [{
                    'store_code' : str(df["store_code"].isnull().sum()),
                    'pos_store_id' : str(df["pos_store_id"].isnull().sum()),
                    'material_code' : str(df["material_code"].isnull().sum()),
                    'fc_list' : str(df["fc_list"].isnull().sum()),
                    'bom' : str(df["bom"].isnull().sum()),
                    'spec' : str(df["spec"].isnull().sum())
                }],
                'aided' : aided,
                'aided_in' : [{
                    'inventory' : str(df["inventory"].isnull().sum()),
                    'trans_inventory' : str(df["trans_inventory"].isnull().sum()),
                    'logistic' : str(df["logistic"].isnull().sum()),
                    'order_freq' : str(df["order_freq"].isnull().sum())
                }]
                
            }
        }
        #run_log_ne = json.dumps(run_log_ne)
        return status_code_ne,status_msg_ne,run_log_ne
        
    def errDataCompute(self,df): #取数结果
        #取数范围
        order_cnt = len(df)
        
        #取数明细
        #order_conf = version[["version1","version2"]].to_json() #取数明细暂时不要
        order_conf = ''
        #失败数量
        error_order_cnt = 0
        
        #成功数量
        success_order_cnt = 0
        
        #警告数量 库存空值 在途库存空值 交期空值
        warning_order_cnt = len(df[df[['inventory','trans_inventory','logistic']].isnull().T.any()][['inventory','trans_inventory','logistic']])
        
        
        #状态编码 0 正常 1 警告 2堵塞 (失败占比>0.5为2,失败占比>0.2or警告占比?0.8为1,否则为0)
        if error_order_cnt >= order_cnt/2:
            status_code_dc = '2'
        elif error_order_cnt>= order_cnt/5 or warning_order_cnt>= order_cnt/1.25:
            status_code_dc = '1'
        else:
            status_code_dc = '0'
            
        #状态msg
        status_msg_dc = str(error_order_cnt) + "_" + str(warning_order_cnt)
        #日志明细
        run_log_dc = {
            'qty_pt' : {
                'order_cnt' : order_cnt,
                'error_order_cnt' : error_order_cnt,
                'success_order_cnt' : success_order_cnt,
                'warning_order_cnt' : warning_order_cnt
            }
        }
        #run_log_dc = json.dumps(run_log_dc)
        return status_code_dc,status_msg_dc,run_log_dc,order_cnt,error_order_cnt,success_order_cnt,warning_order_cnt,order_conf
        
    def errDataRepeat(self,df): #数据重复项校验
        
        df_test = df[['store_code','material_code']] #获取门店id 物料编码
                
        df_test.drop_duplicates(inplace=True) #根据门店code 物料编码 去除重复项
                
        df_test = df_test[df_test.duplicated(keep=False)] #列出具体重复项
                
        df_test.drop_duplicates(inplace=True) #重复项去重
                
        repeat = len(df_test.drop_duplicates(inplace=True)) #重复项个数
                
        repeat_log = df_test.to_json() #重复项明细
        
        #状态编码 0 正常 1 警告 2堵塞 (出现重复为2,否则为0)
        if repeat > 0:
            status_code_dr = '2'
        else:
            status_code_dr = '0'
            
        #状态msg
        status_msg_dr = repeat_log
        #日志明细
        run_log_dr = {
            'repeat' : repeat,
            'repeat_log' : repeat_log
        }
        #run_log_dr = json.dumps(run_log_dr)
        return status_code_dr,status_msg_dr,run_log_dr
        
        
    def errData(self,df,version,ds,calc_time):
        
        status_code_ne,status_msg_ne,run_log_ne = self.errDataNoEmpty(df)
        status_code_dc,status_msg_dc,run_log_dc,order_cnt,error_order_cnt,success_order_cnt,warning_order_cnt,order_conf = self.errDataCompute(df)
        status_code_dr,status_msg_dr,run_log_dr = self.errDataRepeat(df)
        

        #calc_hour = datetime.datetime.now().hour
        #计算时
        calc_hour = version[8:10]

        
        #资源配置 暂不列出
        #conf=configparser.ConfigParser()   #声明一个句柄（示例）
        #conf.read("order_conf.ini",encoding="utf-8")
        conf = self.conf
        env=conf.items("env")
        input_db=conf.items("input_db")
        input_table=conf.items("input_table")
        route=conf.items("route")
        output=conf.items("output")
        conf = {
            'env':env,
            'input_db':input_db,
            'input_table':input_table,
            'route':route,
            'output':output
        }
        conf = json.dumps(str(conf).replace('\\',''))
        
        #结束时间，输出时赋值
        finish_time = ''
        #状态编码 0 正常 1 警告 2 严重 
        print("status_code_ne")
        print(status_code_ne)    
        print("status_code_dc")
        print(status_code_dc)       
        print("status_code_dr")
        print(status_code_dr)       
        if status_code_ne == 2 or status_code_dc == 2 or status_code_dr == 2:
            status_code = '2'
        elif status_code_ne == '1' or status_code_dc == '1' or status_code_dr == '1':
            status_code = '1'
        else :
            status_code = '0'
        #status_code = '0' #目前强制执行，上线后注释掉该段代码
            
        #状态msg
        status_msg = {
            'status_msg_ne':status_msg_ne,
            'status_msg_dc':status_msg_dc,
            'status_msg_dr':status_msg_dr
        }
        status_msg = json.dumps(str(status_msg).replace('\\',''))

        #校验日志
        run_log = {
            'run_log_ne':run_log_ne,
            'run_log_dc':run_log_dc,
            'run_log_dr':run_log_dr
        }
        run_log = json.dumps(str(run_log).replace('\\',''))
        #source 暂不写
        source = '0'

        status_log = pd.DataFrame([[version,ds,calc_hour,calc_time,finish_time,run_log,status_code,status_msg,order_cnt,error_order_cnt,success_order_cnt,warning_order_cnt,conf,order_conf,source]],columns=['version','calc_date','calc_hour','create_time','finish_time','run_log','status_code','status_msg','order_cnt','error_order_cnt','success_order_cnt','warning_order_cnt','conf','order_conf','source'])
                
        return status_log
        

    def mergeData(self,ds):
        conf = self.conf
        if conf.get("env","env") == "develop":
            his_version = conf.get("env","version")
            loadHisData(his_version)
        print(conf)
        
        df_base = self.data["order_conf"][["store_code","store_status_code","city_name","pos_store_id",'sap_store_id',"shop_name","material_code","material_name","category_id","category_name","parent_category_id","parent_category_name","ds","material_base_unit_code","material_base_unit_name","stock_days","work_time"]]
        print("df_base",df_base.shape[0])
        df_forecast_fusion = self.data["forecast_fusion"]
        print("df_forecast_fusion shape:", df_forecast_fusion.shape)
        print("df_forecast_fusion columns:", df_forecast_fusion.columns)
        df_base = pd.merge(df_base, df_forecast_fusion, on=["store_code", "material_code"], how='left')

        # 新增
        if 'materia_information' in self.data:
            df_materia_information = self.data["materia_information"]
            print("df_materia_information shape:", df_materia_information.shape)
            print("df_materia_information columns:", df_materia_information.columns)
            df_base = pd.merge(df_base, df_materia_information, on=["store_code", "material_code"], how='left')

        # 新增
        df_inventory = self.data["inventory_fusion"]
        print("df_inventory shape:", df_inventory.shape)
        print("df_inventory columns:", df_inventory.columns)
        df_base = pd.merge(df_base, df_inventory, on=["pos_store_id", "material_code"], how='left')

        df_logistic = self.data["logistic"]
        print("df_logistic shape:", df_logistic.shape)
        print("df_logistic columns:", df_logistic.columns)
        df_base = pd.merge(df_base, df_logistic, on=["sap_store_id"], how='left')

        df_order_freq_conf = self.data["order_freq_conf"]
        print("df_order_freq_conf shape:", df_order_freq_conf.shape)
        print("df_order_freq_conf columns:", df_order_freq_conf.columns)
        df_base = pd.merge(df_base, df_order_freq_conf, on=["pos_store_id", "material_code"], how='left')

        df_spec = self.data["spec"]
        print("df_spec shape:", df_spec.shape)
        print("df_spec columns:", df_spec.columns)
        df_base = pd.merge(df_base, df_spec, on=["store_code", "material_code"], how='left')

        df_bom = self.data["bom"]
        print("df_bom shape:", df_bom.shape)
        print("df_bom columns:", df_bom.columns)
        df_base = pd.merge(df_base, df_bom, on=["material_code"], how='left')

        df_dish_status = self.data["dish_status"]
        print("df_dish_status shape:", df_dish_status.shape)
        print("df_dish_status columns:", df_dish_status.columns)
        df_base = pd.merge(df_base, df_dish_status, on=["store_code", "material_code"], how='left')

        df_material_sale = self.data["material_sale"]
        print("df_material_sale shape:", df_material_sale.shape)
        print("df_material_sale columns:", df_material_sale.columns)
        df_base = pd.merge(df_base, df_material_sale, on=["store_code", "material_code"], how='left')

        df_claim = self.data["busi_sell"]
        print("df_busi_sell shape:", df_claim.shape)
        print("df_busi_sell columns:", df_claim.columns)
        df_base = pd.merge(df_base, df_claim, on=["pos_store_id", "material_code"], how='left')

        df_claim = self.data["material_proportion"]
        print("df_material_proportion shape:", df_claim.shape)
        print("df_material_proportion columns:", df_claim.columns)
        df_base = pd.merge(df_base, df_claim, on=["material_code"], how='left')
        df_base[['material_code','proportion']].drop_duplicates()
        df_base[['material_code']].drop_duplicates()


        df_claim = self.data["material_manual"]
        print("df_material_manual shape:", df_claim.shape)
        print("df_material_manual columns:", df_claim.columns)
        df_base = pd.merge(df_base, df_claim, on=["shop_name", "material_name"], how='left')

        df_claim = self.data["real_inventory"]
        print("df_real_inventory shape:", df_claim.shape)
        print("df_real_inventory columns:", df_claim.columns)
        df_base = pd.merge(df_base, df_claim, on=["pos_store_id", "material_code"], how='left')

        df_claim = self.data["busi_receive"]
        print("df_busi_receive shape:", df_claim.shape)
        print("df_busi_receive columns:", df_claim.columns)
        df_base = pd.merge(df_base, df_claim, on=["pos_store_id", "material_code"], how='left')

        df_claim = self.data["tar_inv_threshold"]
        print("df_tar_inv_threshold shape:", df_claim.shape)
        print("df_tar_inv_threshold columns:", df_claim.columns)
        df_base = pd.merge(df_base, df_claim, on=["shop_name", "material_code"], how='left')

        df_claim = self.data["material_min_quantity"]
        print("df_material_min_quantity shape:", df_claim.shape)
        print("df_material_min_quantity columns:", df_claim.columns)
        df_base = pd.merge(df_base, df_claim, on=["shop_name"], how='left')

        df_claim = self.data["material_prioity"]
        print("df_material_prioity shape:", df_claim.shape)
        print("df_material_prioity columns:", df_claim.columns)
        df_base = pd.merge(df_base, df_claim, on=["shop_name", "material_code"], how='left')

        df_material_thaw_time = self.data["material_thaw_time"]
        print("df_material_thaw_time shape:", df_material_thaw_time.shape)
        print("df_material_thaw_time columns:", df_material_thaw_time.columns)
        df_base = pd.merge(df_base, df_material_thaw_time, on=["material_code"], how='left')

        df_material_min_qty = self.data["material_min_qty"]
        print("df_material_min_qty shape:", df_material_min_qty.shape)
        print("df_material_min_qty columns:", df_material_min_qty.columns)
        df_base = pd.merge(df_base, df_material_min_qty, on=["shop_name", "material_code"], how='left')

        df_inventory_level = self.data["inventory_level_new"]
        print("df_inventory_level shape:", df_inventory_level.shape)
        print("df_inventory_level columns:", df_inventory_level.columns)
        df_base = pd.merge(df_base, df_inventory_level, on=["shop_name", "material_code"], how='left')

        df_inspect_hood_strategy = self.data["inspect_hood_strategy"]
        print("df_inspect_hood_strategy shape:", df_inspect_hood_strategy.shape)
        print("df_inspect_hood_strategy columns:", df_inspect_hood_strategy.columns)
        df_base = pd.merge(df_base, df_inspect_hood_strategy, on=["pos_store_id", "material_code"], how='left')

        df_history_recommend = self.data["history_recommend"]
        print("df_history_recommend shape:", df_history_recommend.shape)
        print("df_history_recommend columns:", df_history_recommend.columns)
        df_base = pd.merge(df_base, df_history_recommend, on=["store_code", "material_code"], how='left')

        df_ikms_spec = self.data["ikms_spec"]
        print("df_ikms_spec shape:", df_ikms_spec.shape)
        print("df_ikms_spec columns:", df_ikms_spec.columns)
        df_base = pd.merge(df_base, df_ikms_spec, on=["store_code", "material_code"], how='left')

        df_short_black = self.data["short_black"]
        print("df_short_black shape:", df_short_black.shape)
        print("df_short_black columns:", df_short_black.columns)
        df_base = pd.merge(df_base, df_short_black, on=["material_code"], how='left')

        df_short_safe_new = self.data["short_safe_new"]
        print("df_short_safe_new shape:", df_short_safe_new.shape)
        print("df_short_safe_new columns:", df_short_safe_new.columns)
        df_base = pd.merge(df_base, df_short_safe_new, on=["shop_name", "material_code"], how='left')

        df_cutoff = self.data["cutoff"]
        print("df_cutoff shape:", df_cutoff.shape)
        print("df_cutoff columns:", df_cutoff.columns)
        df_base = pd.merge(df_base, df_cutoff, on=["shop_name", "category_name"], how='left')

        df_spec_round = self.data["spec_round"]
        print("df_spec_round shape:", df_spec_round.shape)
        print("df_spec_round columns:", df_spec_round.columns)
        df_base = pd.merge(df_base, df_spec_round, on=["shop_name", "material_code"], how='left')

        df_material_overdue = self.data["material_overdue"]
        print("df_material_overdue shape:", df_material_overdue.shape)
        print("df_material_overdue columns:", df_material_overdue.columns)
        df_base = pd.merge(df_base, df_material_overdue, on=["shop_name", "material_code"], how='left')

        df_new_material_flag = self.data["new_material_flag"]
        print("df_new_material_flag shape:", df_new_material_flag.shape)
        print("df_new_material_flag columns:", df_new_material_flag.columns)
        df_base = pd.merge(df_base, df_new_material_flag, on=["pos_store_id", "material_code"], how='left')

        df_primers_hood = self.data["primers_hood"]
        print("df_primers_hood shape:", df_primers_hood.shape)
        print("df_primers_hood columns:", df_primers_hood.columns)
        df_base = pd.merge(df_base, df_primers_hood, on=["shop_name", "material_code"], how='left')

        df_special_material_dosage = self.data["special_material_dosage"]
        print("df_special_material_dosage shape:", df_special_material_dosage.shape)
        print("df_special_material_dosage columns:", df_special_material_dosage.columns)
        df_base = pd.merge(df_base, df_special_material_dosage, on=["shop_name", "material_code"], how='left')

        df_forzen_hood = self.data["forzen_hood"]
        print("df_forzen_hood shape:", df_forzen_hood.shape)
        print("df_forzen_hood columns:", df_forzen_hood.columns)
        df_base = pd.merge(df_base, df_forzen_hood, on=["shop_name", "material_code"], how='left')

        df_forzen_hood = self.data["available_days"]
        print("available_days shape:", df_forzen_hood.shape)
        print("available_days columns:", df_forzen_hood.columns)
        df_base = pd.merge(df_base, df_forzen_hood, on=["shop_name", "material_code"], how='left')
        print("df_base shape:", df_base.shape)
        df_base[['material_code','proportion']].drop_duplicates()
        df_base[['material_code']].drop_duplicates()
        def f(row):
            json_order_freq = {}
            data_order_freq = json.loads(row["order_freq"])
            order_date_list = data_order_freq["order_date_list"] if "order_date_list" in data_order_freq else []
            row["next_order_date_new"] = ''
            if len(order_date_list) > 0:
                #取出下一个订货日
                calc_date = datetime.datetime.strptime(ds, "%Y%m%d")
                next_order_date = calc_date + datetime.timedelta(days=90)
                for str_order_date in order_date_list :
                    if str_order_date != '':
                        order_date = datetime.datetime.strptime(str_order_date, "%Y%m%d")
                    else:
                        order_date = datetime.datetime.strptime('20240101', "%Y%m%d")
                    #早截单的本次订货日为明天
                    day = 1 if row["cutoff_flag"] == 1 and row["material_code"] not in ('4034851','4001923') else 0
                    calc_order_date = calc_date + datetime.timedelta(days=day)
                    if order_date > calc_order_date and order_date < next_order_date:
                        next_order_date = order_date
                str_next_order_date = datetime.datetime.strftime(next_order_date, "%Y%m%d")
                row["next_order_date"] = str_next_order_date
                row["stock_days"] = 0
            
            return row
        df_base["order_freq"] = df_base["order_freq"].fillna("{\"no_order_date\":[]}")
        df_base = df_base.apply(f, axis=1)

        print("合并所有输入数据返回")
        df_base[['material_code','proportion']].drop_duplicates()
        df_base[['material_code']].drop_duplicates()
        return df_base, self.data['constraint_condition']
    




