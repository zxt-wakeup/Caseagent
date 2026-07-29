#!/usr/bin/env python
# coding: utf-8
import datetime
from collections import OrderedDict
import sys


class strategyBase():
    def __init__(self,ds):
        self.calc_date = ds
    def calc(self,df):
        df[["calc_log","err_log"]] = df.apply(self.run,axis = 1)
        return df
    
    def calDeltaDate(self, ds, delta):
        # 销售日=订货日+leading time+1(晚上到货)；如果leading time ==0,则默认为1
        if delta == 0:
            delta = 1
        strTime = datetime.datetime.strptime(str(ds), "%Y%m%d")
        saledate = strTime + datetime.timedelta(days=delta + 1)
        new_ds = saledate.strftime("%Y%m%d")
        return new_ds

    def copy_fclist(self, json_fc_list):
        # 复制预测
        new_json_fc_list = {}
        i, n = 1, 3
        while i < n:
            for index, dt in enumerate(json_fc_list):
                date = self.calDeltaDate(dt, 6*i)
                new_json_fc_list[date] = json_fc_list[dt]
            i += 1
        for k, v in new_json_fc_list.items():
            if k in json_fc_list.keys():
                continue
            json_fc_list[k] = v
        sorted_dict = OrderedDict(sorted(json_fc_list.items()))
        return sorted_dict


    def calc_of_store(self, df):
        # 按门店维度去处理数据
        print("enter calc of store !")
        b = df.groupby('store_code').apply(self.process)
        # 获取当前Python版本信息
        current_version = sys.version_info
        # 判断当前版本是否大于3.10
        if current_version > (3, 10):
            b.index = [j for (i, j) in b.index]
        else:
            print("python版本低于3.10")
        df[["calc_log", "err_log"]] = b
        return df

    def calc_of_categories(self, df, df_constraint_condition):
        # 按分类维度去处理数据
        print("enter calc of categories !")
        df[["calc_log", "err_log"]] = self.execute(df,df_constraint_condition)

        return df    

    
    def run(self,df):
        pass
    def process(self,df):
        pass
    def execute(self, df,df_constraint_condition):
        pass