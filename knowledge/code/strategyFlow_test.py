import pandas as pd
import datetime
import common
import json
from targetInventory import *
from beginningInventory import *
from spec import *
from deduct import *
from strategyRoute import *
from safeInventory import *
from postProcess import *
from hood import *
from postOrProcess import *
import time
# from multiprocessing import Pool
from multiprocessing_on_dill.dummy import Pool

import os

class strategyFlow():
    
    
    def __init__(self,conf):
        self.conf = conf
        self.strategy_pool = {}
        self.route_map = {}
        self.calc_date = ""

        
    def initStrategyModule(self,ds):
        self.calc_date = ds
        for categories in self.conf.options("route"):
            v = self.conf.get("route",categories).split(",")
            self.route_map[categories] = v
            for s in v:
                if not s in self.strategy_pool:
                    init_str = "strategy"+common.conf2classname(s)+"('"+self.calc_date+"')"
                    print("初始化策略类 ",init_str)
                    self.strategy_pool[s] = eval(init_str)
            
            
            
            
    
    def orderMainFunc(self,x):
        category = "wine"
        
        route_list = self.route_map["default"]
        if category in self.route_map:
            route_list = self.route_map[category]
            
        
        for strategy in route_list:
            module = self.strategy_pool[strategy]
            x[["calc_log","err_log"]] = module.run(x)
            
        return x
    
    def initRouteCategoriesTag(self,df):
        
        # dic_categories = {}
        # for categories in self.route_map:
        #     category_list = categories.split(",")
        #     for category in category_list:
        #         dic_categories[category] = categories
         
        # df["route_categories"] = df["parent_category_name"].apply(lambda x:dic_categories[x] if x in dic_categories else "default" )

        strategyRoute = self.conf.get("strategyRoute","strategyRoute")
        str_strategyroute = strategyRoute+"(self.route_map)"
        strategyroute = eval(str_strategyroute)

        df[["route_categories","calc_log"]] = df.apply(strategyroute.strategyRouteCategories,axis = 1)
    
    def run(self,df,df_constraint_condition):
        df["calc_log"] = "{}"
        df["err_log"] = "{}"
        self.initRouteCategoriesTag(df)
        print(self.route_map)
        for categories in self.route_map:
            strategy_chain = self.route_map[categories] 
            for strategy in strategy_chain:
                module = self.strategy_pool[strategy]
                print(module)
                if df[df["route_categories"]==categories].shape[0] > 0:
                    if strategy in ("post_process_forzen","post_process_wine","post_process_primers") :
                        df[df["route_categories"]==categories] = module.calc_of_store(df[df["route_categories"]==categories])
                    elif strategy in ("post_or_process_wine","post_or_process_frozen"):
                        # todo 之后进入运筹模块的数据可以进行重构，目标先按分类维度去进行大运筹 by liyue 23.11.23
                        if 'wine' in strategy:
                            df[df["parent_category_name"]=="酒水"] = module.calc_of_categories(df[df["parent_category_name"]=="酒水"],df_constraint_condition)
                        elif "frozen" in strategy:
                            print("开始运筹约束")
                            df[df["parent_category_name"]=="冷冻"] = module.calc_of_categories(df[df["parent_category_name"]=="冷冻"],df_constraint_condition)
                    else:
                        df[df["route_categories"]==categories] = module.calc(df[df["route_categories"]==categories])
        return df

    def run1(self,df,df_constraint_condition):
        import os, time, random
        t1 = time.time()
        # def long_time_task(name,df):
        #     print('Run task %s (%s)...' % (name, os.getpid()))
        #     start = time.time()
        #     time.sleep(random.random() * 3)
        #     # df.iloc[name,0] = 'abc'
        #     df[df.aa == 1]= [1,'B11']
        #     end = time.time()
        #     print('Task %s runs %0.2f seconds.' % (name, (end - start)))
        #     return 0, name
        # data = {
        #     'aa': [1, 2, 3, 4],  # 第一列的数据
        #     'bb': ['A', 'B', 'C', 'D']  # 第二列的数据
        # }

        # df = pd.DataFrame(data)
        # t1 = time.time()
        # print('Parent process %s.' % os.getpid())
        # p = Pool()
        # for i in [1,2,3]:
        #     p.apply_async(long_time_task, args=(i,df))
        # print('Waiting for all subprocesses done...')
        # p.close()
        # p.join()
        # print('All subprocesses done.')
        # print(time.time() - t1)
        # print(df)
        def paralle(categories,df,df_constraint_condition):
            print('当前route为!!!!1',categories)
            t1 = time.time()
            strategy_chain = self.route_map[categories] 
            for strategy in strategy_chain:
                module = self.strategy_pool[strategy]
                print(module)
                print('当前module 为module',module)
                if df[df["route_categories"]==categories].shape[0] > 0:
                    print('数量大于零')
                    if strategy in ("post_process_forzen","post_process_wine","post_process_primers") :
                        df[df["route_categories"]==categories] = module.calc_of_store(df[df["route_categories"]==categories])
                    elif strategy in ("post_or_process_wine","post_or_process_frozen"):
                        # todo 之后进入运筹模块的数据可以进行重构，目标先按分类维度去进行大运筹 by liyue 23.11.23
                        if 'wine' in strategy:
                            df[df["parent_category_name"]=="酒水"] = module.calc_of_categories(df[df["parent_category_name"]=="酒水"],df_constraint_condition)
                        elif "frozen" in strategy:
                            print("开始运筹约束")
                            df[df["parent_category_name"]=="冷冻"] = module.calc_of_categories(df[df["parent_category_name"]=="冷冻"],df_constraint_condition)
                    else:
                        df[df["route_categories"]==categories] = module.calc(df[df["route_categories"]==categories])
            print(categories,'结束 耗时为',time.time() - t1)
            return df
        df["calc_log"] = "{}"
        df["err_log"] = "{}"
        self.initRouteCategoriesTag(df)
        print(self.route_map)
        t0 = time.time()
        print('Parent process %s.' % os.getpid())
        print(len(df),'df的长度')
        p = Pool(5)
        l1  = []
        for categories in self.route_map:
            print('进入进程并行')
            re1 = p.apply_async(paralle, args=(categories,df[df["route_categories"]==categories].copy(),df_constraint_condition.copy()))
            l1.append(re1)
        print('Waiting for all subprocesses done...')
        p.close()
        p.join()
        res = pd.DataFrame()
        for l11 in l1:
            print(res)
            print(l11.get())
            # res = pd.concat([res, l11.get()], ignore_index=True)
        print(len(res),'df的长度')
        df = res
        print('All subprocesses done.')
        print(time.time() - t0)
        return df