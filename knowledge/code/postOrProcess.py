#!/usr/bin/env python
# coding: utf-8
from ortools_tmp import *
from Param import Param
from VarHolder import VarHolder
import json, datetime, math
from strategyBase import strategyBase
import pandas as pd
from ortools.linear_solver import pywraplp

# 酒水订货策略
# 酒水订货策略
class strategyPostOrProcessWineNew(strategyBase):
    def __init__(self, ds):
        super(strategyPostOrProcessWineNew, self).__init__(ds)
        self.ds = ds
        self.result = {}
        self.calc_or_log = {}

    def add_log(self, df):
        calc_log = {}
        err_log = {}
        ds = df['ds']
        material_code = df['material_code']
        pos_store_id = df['pos_store_id']

        key = str(pos_store_id) + "_" + str(material_code) + "_" + str(ds)

        im_log = json.loads(df['calc_log']) if len(df['calc_log']) != 2 else print("没有日志", df)
        im_err_log = json.loads(df['err_log']) if len(df['calc_log']) != 2 else print("没有日志", df)
        rslt_spec_log = im_log['rslt_spec'] if 'rslt_spec' in im_log else {}
        post_proc_log = im_log['post_proc'] if 'post_proc' in im_log else {}
        order_result_with_spec = rslt_spec_log[
            'order_result_with_spec'] if 'order_result_with_spec' in rslt_spec_log else 0
        order_result_with_post = post_proc_log[
            'final_order_result_with_post'] if 'final_order_result_with_post' in post_proc_log else -1

        key = str(pos_store_id) + "_" + str(material_code) + "_" + str(ds)
        if key in self.result:
            order_result_with_minQty = self.result[key]
            # 转规格向上取整
            # order_result_with_minQty = math.ceil(order_result_with_minQty[0] * (
            #         eval(rslt_spec_log['transfer_dic']['unit_denominator']) / eval(
            #     rslt_spec_log['transfer_dic']['unit_molecule'])))
            order_result_with_minQty = order_result_with_minQty[0]
            print('使用了运筹数 post', order_result_with_minQty)
            calc_log["or_model_sign"] = 'True'
            calc_log["constraint_condition"] = self.calc_or_log[key] if key in self.calc_or_log else ""
        else:
            calc_log["or_model_sign"] = 'False'
            calc_log["constraint_condition"] = ""
            if order_result_with_post != -1:
                order_result_with_minQty = order_result_with_post
            else:
                order_result_with_minQty = order_result_with_spec
        calc_log["order_result_with_spec"] = order_result_with_spec
        calc_log["order_result_with_post"] = order_result_with_post
        calc_log["order_result_with_minQty"] = order_result_with_minQty
        # 一个约束条件一个日志信息
        # calc_log["minQty"]
        # calc_log[""]
        im_log['ortools_info'] = calc_log
        im_err_log['ortools_info'] = err_log

        return json.dumps(im_log), json.dumps(im_err_log)

    def execute(self, df, df_constraint_condition):
        def deal_shop_info(row):
            shop_list = [i['shopId'] for i in json.loads(row)]
            return shop_list

        def deal_material_info(row):
            material_list = [i['materialCode'] for i in json.loads(row)]
            return material_list

        def get_key_list(store_code_list, material_code_list):
            key_list = []
            for store_code in store_code_list:
                for material_code in material_code_list:
                    key = str(store_code) + "_" + str(material_code) + "_" + str(ds)
                    key_list.append(key)
            return key_list

        def get_imf(row, ds):
            """
            获取基本信息
            :param row:
            :return:
            """
            print(row)
            im_log = json.loads(row['calc_log']) if len(row['calc_log']) != 2 else print("没有日志", row)
            rslt_spec_log = im_log['rslt_spec'] if 'rslt_spec' in im_log else {}
            post_proc_log = im_log['post_proc'] if 'post_proc' in im_log else {}
            order_result_with_spec = rslt_spec_log[
                'order_result_with_spec'] if 'order_result_with_spec' in rslt_spec_log else 0

            store_code = row['pos_store_id']
            store_name = row['shop_name']
            material_code = row['material_code']
            fc_json = json.loads(row['fc_list'])
            im_log = json.loads(row['calc_log'])
            rslt_spec_log = im_log['rslt_spec'] if 'rslt_spec' in im_log else {}
            order_result_with_spec = rslt_spec_log[
                'order_result_with_spec'] if 'order_result_with_spec' in rslt_spec_log else 0
            date = calDeltaDate(ds, -1)
            fc_list = json.loads(fc_json[date]) if date in fc_json else {
                "forecast_qty": 0,
                "new_std": 0}
            k1 = {}
            for j in ['real_inventory', 'avg_hight_dailysales']:
                k1[j] = row[j]
            # 真实库存加上未签收
            tran_kaihuo = (eval(rslt_spec_log['transfer_dic']['unit_denominator']) / eval(
                rslt_spec_log['transfer_dic']['unit_molecule']))
            k1['real_inventory'] += im_log['fc_inv']['trans_inventory_all']
            k1['yes_sale'] = fc_list['forecast_qty']
            k1['order_result_with_spec'] = order_result_with_spec
            if 'inventory_level' not in im_log['deduct']:
                print('1')
            k1['shuiweixian'] = im_log['deduct']['inventory_level']
            k1['recommend_base'] = im_log["deduct"]["deduct"]
            k1['recommend_base'] = im_log["deduct"]["deduct"]
            k1['beginning_inventory'] = im_log["deduct"]["beginning_inventory"]
            for key in ['beginning_inventory', 'shuiweixian', 'real_inventory']:
                print(f'完成{key}转成开货单位，原始为{k1[key]}')
                k1[key] = k1[key] * tran_kaihuo
                print(f'结果为{k1[key]}')
            k1['tran_kaihuo'] = tran_kaihuo
            key = f'{store_code}_{material_code}_{ds}'
            k1['key'] = key
            return k1

        def calDeltaDate(ds, delta):
            # 销售日=订货日+leading time+1(晚上到货)；如果leading time ==0,则默认为1
            if delta == 0:
                delta = 1
            strTime = datetime.datetime.strptime(str(ds), "%Y%m%d")
            saledate = strTime + datetime.timedelta(days=delta + 1)
            new_ds = saledate.strftime("%Y%m%d")
            return new_ds

        def get_recommend(k1, k2, min_reserve):
            """
            多目标整数线性规划问题
            传入k1\k2 为组合的两款菜品，min_reserver为最小起订量
            :param k1:
            :param k2:
            :param min_reserve:
            :return:
            """
            solver = pywraplp.Solver.CreateSolver('SCIP')
            if solver:
                pass
            else:
                print('求解器不可用')
            if k1['order_result_with_spec'] + k2['order_result_with_spec'] >= min_reserve:
                print(f'k1 订货 {k1["order_result_with_spec"]} k2 订货 {k2["order_result_with_spec"]} 最小起订量 {min_reserve} 可以进入运筹')
                # k1['status'] = 'unnecessary'
                # k2['status'] = 'unnecessary'
                # return k1, k2
            elif k1['order_result_with_spec'] == 0 and k2['order_result_with_spec'] == 0:
                print(f'k1 订货 {k1["order_result_with_spec"]} k2 订货 {k2["order_result_with_spec"]} 最小起订量 {min_reserve} 不需要进入运筹')
                k1['status'] = 'unnecessary'
                k2['status'] = 'unnecessary'
                return k1, k2
            else:
                print(f'k1 订货 {k1["order_result_with_spec"]} k2 订货 {k2["order_result_with_spec"]} 最小起订量 {min_reserve} 需要进入运筹')
            infinity = solver.infinity()
            # 定义变量 最低为水位线，a、b得推荐值
            # RA + inventory >= shuiweixian
            MA = max(k1['shuiweixian'] - k1['real_inventory'], 0)
            MB = max(k2['shuiweixian'] - k2['real_inventory'], 0)
            # 不低于历史订货量 去掉
            # MA = max(MA, k1['recommend_base'])
            # MB = max(MB, k2['recommend_base'])
            # RA = solver.IntVar(k1['shuiweixian'], k1['shuiweixian'] + 1000, 'RA')
            # RB = solver.IntVar(k2['shuiweixian'], k2['shuiweixian'] + 1000, 'RB')
            RA = solver.IntVar(MA, MA + 1000, 'RA')
            RB = solver.IntVar(MB, MB + 1000, 'RB')
            # 定义第一个约束条件，a + b大于起订量 并且大于两个的组合量
            min_reserve1 = max(min_reserve, k1['order_result_with_spec'] + k2['order_result_with_spec'])
            ct = solver.Constraint(min_reserve1, min_reserve1 + 1000, 'ct')
            # SetCoefficient 方法用于在该限制条件的表达式中设置 x 和 y 的系数。
            ct.SetCoefficient(RA, 1)
            ct.SetCoefficient(RB, 1)
            print('Number of variables =', solver.NumVariables())
            # 最小资Ra + rb
            # solver.Maximize(RA+RB)
            solver.Minimize(RA + RB)
            status = solver.Solve()
            if status == pywraplp.Solver.OPTIMAL:
                print('Solution:')
                print('Objective value =', solver.Objective().Value())
                print('x =', RA.solution_value())
                print('y =', RB.solution_value())
                k1['result'] = RA.solution_value()
                k2['result'] = RB.solution_value()
                k1['status'] = 'success'
                k2['status'] = 'success'
            else:
                print('The problem does not have an optimal solution.')
                k1['status'] = 'fail_total'
                k2['status'] = 'fail_total'
                return k1, k2
            ra_rb = solver.Objective().Value()
            #  固定RA+ RB
            avg_sale_a = max(k1['avg_hight_dailysales'], k1['yes_sale']) * k1['tran_kaihuo']
            avg_sale_b = max(k2['avg_hight_dailysales'], k2['yes_sale']) * k2['tran_kaihuo']
            k1['avg_sale_a'] = avg_sale_a
            k1['avg_sale_b'] = avg_sale_b

            #
            redidual = k1['real_inventory'] / avg_sale_a - (k2['real_inventory'] / avg_sale_b)
            k1['redidual'] = redidual
            k2['redidual'] = redidual
            solver = pywraplp.Solver.CreateSolver('SCIP')
            if solver:
                pass
            else:
                print('求解器不可用')
            infinity = solver.infinity()
            # 定义变量 最低为水位线，a、b得推荐值
            # RA + inventory >= shuiweixian
            RA = solver.IntVar(MA, MA + 1000, 'RA')
            RB = solver.IntVar(MB, MB + 1000, 'RB')
            # 定义第一个约束条件，a + b大于起订量
            min_reserve1 = max(min_reserve, k1['order_result_with_spec'] + k2['order_result_with_spec'])
            ct = solver.Constraint(min_reserve1, min_reserve1 + 1000, 'ct')
            # SetCoefficient 方法用于在该限制条件的表达式中设置 x 和 y 的系数。
            ct.SetCoefficient(RA, 1)
            ct.SetCoefficient(RB, 1)
            dt = solver.Constraint(ra_rb, ra_rb, 'dt')
            # SetCoefficient 方法用于在该限制条件的表达式中设置 x 和 y 的系数。
            dt.SetCoefficient(RA, 1)
            dt.SetCoefficient(RB, 1)

            litter = True
            print(f'a 周转 is {(k1["result"] + k1["real_inventory"]) / k1["avg_sale_a"]}')
            print(f'b 周转 is {(k2["result"] + k2["real_inventory"]) / k1["avg_sale_b"]}')
            print(f'a result is {k1["result"]} k2 is {k2["result"]}')
            # 等于上一步得出得结果 下面优化周转
            if litter:
                # et = solver.Constraint(redidual, redidual+100, 'et')
                et = solver.Constraint(-1000, -1 * redidual, 'et')
                # SetCoefficient 方法用于在该限制条件的表达式中设置 x 和 y 的系数。
                et.SetCoefficient(RA, 1 / avg_sale_a)
                et.SetCoefficient(RB, -1 / avg_sale_b)
                print('Number of variables =', solver.NumVariables())
                # 最小资Ra + rb
                # solver.Maximize(RA+RB)
                # solver.Minimize(RA/avg_sale_a - (RB/avg_sale_b))
                solver.Maximize(RA / avg_sale_a - (RB / avg_sale_b))
                status = solver.Solve()
                if status == pywraplp.Solver.OPTIMAL:
                    print('Solution:')
                    print('Objective value =', solver.Objective().Value())
                    print('x =', RA.solution_value())
                    print('y =', RB.solution_value())
                    k1['result'] = RA.solution_value()
                    k2['result'] = RB.solution_value()
                    k1['status'] = 'success'
                    k2['status'] = 'success'
                    return k1, k2
                else:
                    print('The problem does not have an optimal solution restart')
                    solver = pywraplp.Solver.CreateSolver('SCIP')
                    if solver:
                        pass
                    else:
                        print('求解器不可用')
                    infinity = solver.infinity()
                    # 定义变量 最低为水位线，a、b得推荐值
                    # RA + inventory >= shuiweixian
                    RA = solver.IntVar(MA, MA + 1000, 'RA')
                    RB = solver.IntVar(MB, MB + 1000, 'RB')
                    # 定义第一个约束条件，a + b大于起订量
                    min_reserve1 = max(min_reserve, k1['order_result_with_spec'] + k2['order_result_with_spec'])
                    ct = solver.Constraint(min_reserve1, min_reserve1 + 1000, 'ct')
                    # SetCoefficient 方法用于在该限制条件的表达式中设置 x 和 y 的系数。
                    ct.SetCoefficient(RA, 1)
                    ct.SetCoefficient(RB, 1)
                    dt = solver.Constraint(ra_rb, ra_rb, 'dt')
                    # SetCoefficient 方法用于在该限制条件的表达式中设置 x 和 y 的系数。
                    dt.SetCoefficient(RA, 1)
                    dt.SetCoefficient(RB, 1)
                    et = solver.Constraint(-1 * redidual, -1 * redidual + 1000, 'et')
                    # SetCoefficient 方法用于在该限制条件的表达式中设置 x 和 y 的系数。
                    et.SetCoefficient(RA, 1 / avg_sale_a)
                    et.SetCoefficient(RB, -1 / avg_sale_b)
                    print('Number of variables =', solver.NumVariables())
                    # 最小资Ra + rb
                    solver.Minimize(RA / avg_sale_a - (RB / avg_sale_b))
                    status = solver.Solve()
                    if status == pywraplp.Solver.OPTIMAL:
                        print('Solution:')
                        print('Objective value =', solver.Objective().Value())
                        print('x =', RA.solution_value())
                        print('y =', RB.solution_value())
                        k1['result'] = RA.solution_value()
                        k2['result'] = RB.solution_value()
                        k1['status'] = 'success'
                        k2['status'] = 'success'
                        return k1, k2
                    else:
                        print('没有最优解！！！！！！！')
                        ##
                        k1['status'] = 'fail_zz'
                        k2['status'] = 'fail_zz'
                        return k1, k2

        # 处理数据，处理日志，返回结果
        ds = self.ds
        print("酒水，所有店一块大运筹")

        # df = pd.read_excel('../strategy_offline/df_yunchou.xlsx')
        # df_constraint_condition = pd.read_excel('../strategy_offline/cont_df.xlsx', dtype=str)
        def get_operation(df, df_constraint_condition, ds):
            cont_df = df_constraint_condition
            cont_df = cont_df[cont_df['type'].isin(['0001', 'cangchukongjianxianzhi'])]
            # param = Param(df, cont_df)
            # param.deal_base_data()
            # param.deal_const_data()
            # print("const_key_list",param.const_key_list)
            df['material_code'] = df['material_code'].astype(str)
            #
            result_dic = {}
            for i, row in cont_df.iterrows():
                # print(row)
                store_code = deal_shop_info(row['shop'])
                material_code = deal_material_info(row['material'])
                get_key_list(store_code, material_code)
                # print(store_code)
                df1 = df[df['pos_store_id'].isin(store_code)][df['material_code'].isin(material_code)]
                # 最小起订量
                min_reserve = int(row['condition_value'])
                # 测试
                # min_reserve = min_reserve + 50
                print('df1 len is ', len(df1))
                if df1.shape[0] <= 0:
                    print('该配置下门店数为零过滤')
                    continue
                for store_code1 in store_code:
                    df2 = df1[df1['pos_store_id'] == store_code1][df['material_code'].isin(material_code)]
                    if df2.shape[0] == 0:
                        print('数据不完整1')
                        continue
                    # 定位到这两条数据了
                    df21 = df2[df2.material_code == material_code[0]]
                    df22 = df2[df2.material_code == material_code[1]]
                    if df21.shape[0] == 0 and df22.shape[0] == 0:
                        print('数据不完整2')
                        continue
                    if df21.shape[0] + df22.shape[0] == 1:
                        print('只存在一条数据')
                        if df21.shape[0] == 1:
                            if json.loads(df21.iloc[0]['calc_log'])['rslt_spec']['status'] not in (0, '0'):
                                continue
                            k1 = get_imf(df21.iloc[0], ds)
                            if k1['order_result_with_spec'] == 0:  # 不开货那么不推荐
                                continue
                        else:
                            if json.loads(df22.iloc[0]['calc_log'])['rslt_spec']['status'] not in (0, '0'):
                                continue
                            k1 = get_imf(df22.iloc[0], ds)
                            if k1['order_result_with_spec'] == 0:  # 不开货那么不推荐
                                continue
                        k1['result'] = max(k1['order_result_with_spec'], min_reserve)
                        result_dic[k1['key']] = [k1['result'], k1]
                        continue

                    if (json.loads(df21.iloc[0]['calc_log'])['rslt_spec']['status'] not in (0, '0') or
                            json.loads(df22.iloc[0]['calc_log'])['rslt_spec']['status'] not in (0, '0')):
                        print('状态异常分别为', json.loads(df21.iloc[0]['calc_log'])['rslt_spec']['status'], '\n',
                              json.loads(df22.iloc[0]['calc_log'])['rslt_spec']['status'])
                        continue

                    try:
                        k1 = get_imf(df21.iloc[0], ds)
                        k2 = get_imf(df22.iloc[0], ds)
                        k11, k22 = get_recommend(k1, k2, min_reserve)

                        # print('数据完整，结果为', k11, k22)
                        print('数据完整')
                        if k11['status'] == 'success':
                            print('最终结果为')
                            print(f'a 周转 is {(k11["result"] + k11["real_inventory"]) / k11["avg_sale_a"]}')
                            print(f'b 周转 is {(k22["result"] + k22["real_inventory"]) / k11["avg_sale_b"]}')
                            print(f'a result is {k11["result"]} k2 is {k22["result"]}')

                            result_dic[k11['key']] = [k11['result'], k1]
                            result_dic[k22['key']] = [k22['result'], k1]
                            print(f'k11 si {k11["key"]}')
                            print(f'k22 si {k22["key"]}')
                            print('存入数据')
                    except:
                        print(f'运筹报错{store_code1}_{material_code}')
            return result_dic

        try:
            d1 = get_operation(df, df_constraint_condition, ds)
        except:
            d1 = {}
            print('运筹整体报错，请检查数据')
        # 处理数据，处理日志，返回结果
        print("酒水，所有店一块大运筹")
        # 获取参数
        self.result = d1
        self.calc_or_log = {}
        # 处理日志
        df[["calc_log", "err_log"]] = df.apply(self.add_log, axis=1, result_type='expand')
        print("处理完成")
        return df[['calc_log', 'err_log']]



class strategyPostOrProcessWine(strategyBase):
    def __init__(self, ds):
        super(strategyPostOrProcessWine, self).__init__(ds)
        self.ds = ds
        self.result = {}
        self.calc_or_log = {}
    def add_log(self,df):
        calc_log = {}
        err_log = {}
        ds = df['ds']
        material_code = df['material_code']
        pos_store_id = df['pos_store_id']

        key = str(pos_store_id) + "_" + str(material_code) + "_" + str(ds)
        
        im_log = json.loads(df['calc_log']) if len(df['calc_log']) != 2 else print("没有日志", df)
        im_err_log = json.loads(df['err_log']) if len(df['calc_log']) != 2 else print("没有日志", df)
        rslt_spec_log = im_log['rslt_spec'] if 'rslt_spec' in im_log else {}
        post_proc_log = im_log['post_proc'] if 'post_proc' in im_log else {}
        order_result_with_spec = rslt_spec_log[
            'order_result_with_spec'] if 'order_result_with_spec' in rslt_spec_log else 0
        order_result_with_post = post_proc_log[
            'final_order_result_with_post'] if 'final_order_result_with_post' in post_proc_log else -1

        key = str(pos_store_id)+"_"+str(material_code)+"_"+str(ds)
        if key in self.result:
            order_result_with_minQty = self.result[key]
            calc_log["or_model_sign"] = 'True'
            calc_log["constraint_condition"] = self.calc_or_log[key] if key in self.calc_or_log else "" 
        else:
            calc_log["or_model_sign"] = 'False'
            calc_log["constraint_condition"] = ""
            if order_result_with_post!=-1:
                order_result_with_minQty = order_result_with_post
            else:
                order_result_with_minQty = order_result_with_spec
        calc_log["order_result_with_spec"] = order_result_with_spec
        calc_log["order_result_with_post"] = order_result_with_post
        calc_log["order_result_with_minQty"] = order_result_with_minQty
        # 一个约束条件一个日志信息
        # calc_log["minQty"]
        # calc_log[""]
        im_log['ortools_info'] = calc_log
        im_err_log['ortools_info'] = err_log
        
        return json.dumps(im_log),json.dumps(im_err_log)

    def execute(self, df, df_constraint_condition):
        # 处理数据，处理日志，返回结果
        print("酒水，所有店一块大运筹")
        # 获取参数
        cont_df = df_constraint_condition
        cont_df = cont_df[cont_df['type'].isin(['0001','cangchukongjianxianzhi'])]
        param = Param(df, cont_df)
        param.deal_base_data()
        param.deal_const_data()
        print("len(key_list):",len(param.key_list))
        # print("const_key_list",param.const_key_list)

        # 进行运筹
        cp = CpStrategy(param)
        model = cp_model.CpModel()
        # 创建变量
        cp.create_variables(model)
        # 增加约束
        cp.add_constraints_wine(model)
        # 目标函数
        cp.new_objective_function(model)
        # 结果解析
        cp.solver_answer(model)
        self.result = cp.result
        self.calc_or_log = cp.calc_log
        # 处理日志
        df[["calc_log", "err_log"]] = df.apply(self.add_log,axis=1,result_type='expand')
        print("处理完成")
        return df[['calc_log','err_log']]

class strategyPostOrProcessFrozen(strategyBase):
    def __init__(self, ds):
        super(strategyPostOrProcessFrozen, self).__init__(ds)
        self.ds = ds
        self.result = {}
        self.calc_or_log = {}
    def add_log(self,df):
        calc_log = {}
        err_log = {}
        ds = df['ds']
        material_code = df['material_code']
        pos_store_id = df['pos_store_id']

        key = str(pos_store_id) + "_" + str(material_code) + "_" + str(ds)
        
        im_log = json.loads(df['calc_log']) if len(df['calc_log']) != 2 else print("没有日志", df)
        im_err_log = json.loads(df['err_log']) if len(df['calc_log']) != 2 else print("没有日志", df)
        rslt_spec_log = im_log['rslt_spec'] if 'rslt_spec' in im_log else {}
        post_proc_log = im_log['post_proc'] if 'post_proc' in im_log else {}
        order_result_with_spec = rslt_spec_log[
            'order_result_with_spec'] if 'order_result_with_spec' in rslt_spec_log else 0
        order_result_with_post = post_proc_log[
            'final_order_result_with_post'] if 'final_order_result_with_post' in post_proc_log else -1

        key = str(pos_store_id)+"_"+str(material_code)+"_"+str(ds)
        if key in self.result:
            order_result_with_minQty = self.result[key]
            calc_log["or_model_sign"] = 'True'
            calc_log["constraint_condition"] = self.calc_or_log[key] if key in self.calc_or_log else "" 
        else:
            calc_log["or_model_sign"] = 'False'
            calc_log["constraint_condition"] = ""
            if order_result_with_post!=-1:
                order_result_with_minQty = order_result_with_post
            else:
                order_result_with_minQty = order_result_with_spec
        calc_log["order_result_with_spec"] = order_result_with_spec
        calc_log["order_result_with_post"] = order_result_with_post
        calc_log["order_result_with_minQty"] = order_result_with_minQty
        # 一个约束条件一个日志信息
        im_log['ortools_info'] = calc_log
        im_err_log['ortools_info'] = err_log
        
        return json.dumps(im_log),json.dumps(im_err_log)

    def execute(self, df, df_constraint_condition):
        # 处理数据，处理日志，返回结果
        print("冻品,所有店一块大运筹")
        # 获取参数
        cont_df = df_constraint_condition
        cont_df = cont_df[cont_df['type']=='0002']
        if cont_df.empty:
            print("无运筹相关约束配置")
            return df[['calc_log','err_log']]
        param = Param(df, cont_df)
        param.deal_base_data()
        param.deal_const_data()
        print("len(key_list):",len(param.key_list))

        # 进行运筹
        cp = CpStrategy(param)
        model = cp_model.CpModel()
        # 创建变量
        cp.create_variables(model)
        # 增加约束
        cp.add_constraints_frozen(model)
        # 目标函数
        cp.new_objective_function(model)
        # 结果解析
        cp.solver_answer(model)
        self.result = cp.result
        self.calc_or_log = cp.calc_log
        # 处理日志
        df[["calc_log", "err_log"]] = df.apply(self.add_log,axis=1,result_type='expand')
        print("处理完成")
        return df[['calc_log','err_log']]


if __name__ == '__main__':
    import pandas as pd

    ds = '20230828'
    df = pd.read_csv('./data/post_input_data_28.txt')

    model = strategyPostProcessWine(ds)
    model.calc_of_categories(df)