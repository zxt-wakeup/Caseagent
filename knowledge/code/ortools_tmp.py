# encoding:utf-8
from ortools.sat.python import cp_model
import pandas as pd
import json, datetime
from Param import Param
from VarHolder import VarHolder

"""
input:
df订货数据
约束类数据
"""


class CpStrategy():
    """Print intermediate solutions."""

    def __init__(self, param):
        print("开始初始化")
        self.param = param
        self.var_holder = VarHolder([], [], [], [], [], [], [])
        self.var_key_list = [] 
        self.result = {}
        self.calc_log = {}

    def main(self):
        self.execute()

    def execute(self):
        model = cp_model.CpModel()
        # 创建变量
        self.create_variables(model)
        # 增加约束
        self.add_constraints(model)
        # 目标函数
        self.new_objective_function(model)
        # 结果解析
        self.solver_answer(model)

    def create_variables(self, model):
        print("创建变量")
        material_target_counts = []
        begin_inv_sku_target_counts = []
        spec_order_sku_target_counts = []
        material_target_square_counts = []
        fc_gap_target_counts = []
        material_fc_gap_square_counts = []
        final_inventory_target_counts = []

        key_list = self.param.key_list
        min_order_list = self.param.min_target_order
        max_order_list = self.param.max_target_order
        order_status_list = self.param.order_status_list
        forecast_gap_list = self.param.forecast_gap_list
        begin_inv_result_list = self.param.begin_inv_result_list
        spec_order_result_list = self.param.spec_order_result_list

        for idx, key in enumerate(key_list):
            # Creates the variables.
            if key not in self.param.const_key_list:
                continue 
            self.var_key_list.append(key)
            idx = self.param.const_key_list.index(key)

            # 创建原料决策变量
            if order_status_list[idx] == 1 or order_status_list[idx] == '1' or order_status_list[idx] == '2':
                # 开货状态为1，则不给该品订货
                x = model.NewIntVar(0, 0, key)
            else:
                x = model.NewIntVar(min_order_list[idx], max_order_list[idx], key)
            material_target_counts.append(x)

            # 创建期初库存常量
            # beg_inv_const = model.NewConstant(int(begin_inv_result_list[idx]))
            beg_inv_const = int(begin_inv_result_list[idx])
            begin_inv_sku_target_counts.append(beg_inv_const)

            # 创建预测缺口水位常量
            # fc_gap_const = model.NewConstant(int(forecast_gap_list[idx]))
            fc_gap_const = int(forecast_gap_list[idx])
            fc_gap_target_counts.append(fc_gap_const)

            # 创建最终订货量常量
            # spec_order_result = model.NewConstant(spec_order_result_list[idx])
            spec_order_result = spec_order_result_list[idx]
            spec_order_sku_target_counts.append(spec_order_result)

            # 订货数平方，用于构建目标函数
            material_target_square = model.NewIntVar(0, 100000000, key)
            material_target_square_counts.append(material_target_square)

            # 预测缺口水位，用于优化目标函数
            material_fc_gap_square = model.NewIntVar(0, 100000000, key)
            material_fc_gap_square_counts.append(material_fc_gap_square)

            # 库存水位=期初库存+订货量
            final_inventory_target = model.NewIntVar(0, 100000000, key)
            final_inventory_target_counts.append(final_inventory_target)
            

        print("const_key_list",len(self.param.const_key_list), len(material_target_counts), len(self.var_key_list))
        self.var_holder = VarHolder(material_target_counts,
                                    begin_inv_sku_target_counts,
                                    fc_gap_target_counts,
                                    spec_order_sku_target_counts,
                                    material_target_square_counts,
                                    material_fc_gap_square_counts,
                                    final_inventory_target_counts)

    def constraints_hard(self, model):
        print("基本约束条件，不可突破的")
        print("const_key_list", len(self.param.key_list), len(self.var_key_list), len(self.var_holder.final_inventory_target_counts), len(self.var_holder.begin_inv_sku_target_counts), len(self.var_holder.material_target_counts), len(self.var_key_list))
       
        # 库存水位 = 期初库存 + 订货数
        for idx,key in enumerate (self.var_key_list):
            self.var_holder.final_inventory_target_counts[idx] = self.var_holder.begin_inv_sku_target_counts[idx] + self.var_holder.material_target_counts[idx]


    def constraints_base(self, model, const_data):
        print("通用表达式，可自动添加到目标函数中，后续开发")
        whether_split_material = const_data.whether_split_material
        whether_split_store = const_data.whether_split_store
        store_list = const_data.store_code_list[1:-1].split(",")
        material_code_list = const_data.material_code_list[1:-1].split(",")
        coefficients = const_data.constraint_param
        symbol = const_data.constraint_symbol
        min_qty = const_data.constraint_value

        if whether_split_store:
            print("外循环为店，内循环为品")
            first_list, second_list = map(int, store_list), map(int, material_code_list)

        if whether_split_material:
            print("外循环为品，内循环为店")
            first_list, second_list = map(int, material_code_list), map(int, store_list)

    def constraints_supplier_min_qty(self, model, const_data):
        print("多品最小起做量 店维度")
        whether_split_material = const_data.whether_split_material
        whether_split_store = const_data.whether_split_store
        store_list = const_data.store_code_list
        # store_list = list(map(int, store_list))
        material_code_list = const_data.material_code_list
        # material_code_list = list(map(int, material_code_list))
        coefficients = const_data.constraint_param.split(",")
        coefficients = list(map(int, coefficients))
        symbol = const_data.constraint_symbol
        min_qty = const_data.constraint_value

        print('coefficients', coefficients)
        print('material_code_list', material_code_list)
        print('store_list', store_list)
        print('min_qty', min_qty)
        print('symbol', symbol)

        # 按 店-品 解析约束的维度，并按照 店_品_日期找出对应的决策变量，添加相应的约束条件。注：映射关系是通过list中的序列号实现的
        for store_code in store_list:
            if store_code in self.param.store_code_list:
                variables = []
                old_res = []
                index_list = []
                order_status_list = []
                for material_code in material_code_list:
                    # 这里应该拼接一个key
                    key = str(store_code) + "_" + str(material_code) + "_" + str(self.param.ds)
                    if key not in self.var_key_list:
                        continue
                    index = self.var_key_list.index(key)
                    material_var = self.var_holder.material_target_counts[index]
                    index2 = self.param.const_key_list.index(key)
                    spec_order_result = self.param.spec_order_result_list[index2]
                    order_status = self.param.order_status_list[index2]
                    variables.append(material_var)
                    old_res.append(spec_order_result)
                    index_list.append(index)
                    order_status_list.append(order_status)

                    
                # print(variables)
                if sum(old_res) != 0 and sum(old_res) < int(min_qty) and len(variables)!=0:
                    # 添加约束
                    print("约束方程：" + "+".join(
                        [str(var) + "*" + str(coeff) for var, coeff in zip(variables, coefficients)]) + symbol + str(min_qty))
                    model.Add(sum(var * int(coeff) for var, coeff in zip(variables, coefficients)) == abs(int(min_qty)))
                    
                    # 构建库存水位的l2损失函数
                    for i,index in enumerate (index_list):
                        begin_inv_var = self.var_holder.begin_inv_sku_target_counts[index]
                        fc_gap_var = self.var_holder.fc_gap_target_counts[index]
                        model.AddMultiplicationEquality(self.var_holder.material_fc_gap_square_counts[index],
                                                        [(variables[i] + begin_inv_var - fc_gap_var),
                                                        (variables[i] + begin_inv_var - fc_gap_var)])

                    self.calc_log[key] = "约束方程：" + "+".join(
                        [str(var) + "*" + str(coeff) for var, coeff in zip(variables, coefficients)]) + symbol + str(min_qty)
                else:
                    print("订货日{}，门店{}，品{}，原订货量{}，原订货量为0，不增加最小起做量约束条件".format(
                        self.param.ds,
                        store_code,
                        ",".join(map(str, material_code_list)),
                        ",".join(map(str, old_res))
                    ))
            else:
                print("订货日{}，门店{}，品{}，数据缺失, 无法添加约束".format(self.param.ds, store_code,
                                                                           ",".join(material_code_list)))

    def constraints_max_storage(self, model, const_data):
        print("最大仓储约束，店品维度")
        whether_split_material = const_data.whether_split_material
        whether_split_store = const_data.whether_split_store
        store_list = const_data.store_code_list
        material_code_list = const_data.material_code_list
        coefficients = const_data.constraint_param.split(",")
        coefficients = list(map(int, coefficients))
        symbol = const_data.constraint_symbol
        max_storage = const_data.constraint_value

        print('coefficients', coefficients)
        print('material_code_list', material_code_list)
        print('store_list', store_list)
        print('symbol', symbol)
        print('max_storage', max_storage)

        for store_code in store_list:
            variables = []
            for material_code in material_code_list:
                # 这里应该拼接一个key
                key = str(store_code) + "_" + str(material_code) + "_" + str(self.param.ds)
                if key not in self.var_key_list:
                    print("key {} 不在决策变量中".format(key))
                    continue
                
                index = self.var_key_list.index(key)
                index2 = self.param.const_key_list.index(key)
                spec_order_result = self.param.spec_order_result_list[index2]
                material_var = self.var_holder.final_inventory_target_counts[index]
                variables.append(material_var)

                # print("约束方程：" + str(material_var) + symbol + str(max_storage))
                # model.Add(material_var <= abs(int(float(max_storage))))
            print("约束方程：" + "+".join(
                        [str(var) + "*" + str(coeff) for var, coeff in zip(variables, coefficients)]) + symbol + str(max_storage))
            model.Add(sum(var * int(coeff) for var, coeff in zip(variables, coefficients)) <= abs(int(float(max_storage))))
                 

   

    
    def round_half_even(self, num):
        # 实现二舍三入的功能
        integer_part = int(num)
        decimal_part = num - integer_part

        if decimal_part < 0.3:
            return integer_part
        elif decimal_part > 0.3:
            return integer_part + 1
        else:
            if integer_part % 2 == 0:
                return integer_part
            else:
                return integer_part + 1
    
    
    def constraints_min_order_num(self, model, const_data):
        print("单品最小起做量，店品维度")
        whether_split_material = const_data.whether_split_material
        whether_split_store = const_data.whether_split_store
        store_list = const_data.store_code_list
        material_code_list = const_data.material_code_list
        coefficients = const_data.constraint_param.split(",")
        coefficients = list(map(int, coefficients))
        symbol = const_data.constraint_symbol
        min_qty = const_data.constraint_value

        print('coefficients', coefficients)
        print('material_code_list', material_code_list)
        print('store_list', store_list)
        print('symbol', symbol)
        print('min_qty', min_qty)

        for store_code in store_list:
            for material_code in material_code_list:
                # 这里应该拼接一个key
                key = str(store_code) + "_" + str(material_code) + "_" + str(self.param.ds)
                if key not in self.var_key_list:
                    print("key {} 不在决策变量中".format(key))
                    continue
                
                index = self.var_key_list.index(key)
                index2 = self.param.const_key_list.index(key)
                spec_order_result = self.param.spec_order_result_list[index2]
                material_var = self.var_holder.material_target_counts[index]
                if self.round_half_even(spec_order_result) > 0:
                    print("约束方程：" + str(material_var) + symbol + str(min_qty))
                    model.Add(material_var >= abs(int(min_qty)))
                else:
                    print("订货日{}，门店{}，品{}，原订货量{}，原订货量为0，不增加最小起做量约束条件".format(
                        self.param.ds,
                        store_code,
                        material_var,
                        spec_order_result
                    ))
    
    def add_constraints_wine(self, model):
        print("start约束")
        self.constraints_hard(model)

        # u8和纯生共用一个最小起订量逻辑
        print('const_type_dict',self.param.const_type_dict)
        for i in self.param.const_type_dict['0001']:
            self.constraints_supplier_min_qty(model, self.param.const_dict[i])
           
        # 最大仓储，打开注释，配置好店分类的最大仓储就可以直接用
        # for i in self.param.const_type_dict['cangchukongjianxianzhi']:
        #     self.constraints_max_storage(model,self.param.const_dict[i])

        print("end约束")

    # 单品最低订货量
    #         self.constraints_min_order_num(model,self.param.const_dict["单品最小起做量"])

    
    def add_constraints_frozen(self, model):
        print("start约束")

        print('const_type_dict',self.param.const_type_dict)
        # # 抄码冻品最小起订量
        for i in self.param.const_type_dict['0002']:
            self.constraints_min_order_num(model, self.param.const_dict[i])
            
        print("end约束")


    """
    l2范式的最小值，让修改后的订货数尽可能接近原订货数
    min(订货量-原始订货量) = min(sum(||x||^2))
    """
    def new_objective_function(self, model):
        print("目标函数")

        l2_loss = model.NewIntVar(0, 1000000000, 'eq')
        # 订货数尽可能接近原订货结果
        for idx, var in enumerate(self.var_holder.material_target_counts):
            spec_order = self.var_holder.spec_order_sku_target_counts[idx]
            model.AddMultiplicationEquality(self.var_holder.material_target_square_counts[idx],
                                            [(var - spec_order), (var - spec_order)])

        model.Add(sum(self.var_holder.material_target_square_counts) == l2_loss)

        # 订货量+库存尽可能接近需求缺口
        min_qty_loss = model.NewIntVar(0, 1000000000, 'eq_min_qty')
        model.Add(sum(self.var_holder.material_fc_gap_square_counts) == min_qty_loss)

        final_loss = model.NewIntVar(0, 1000000000, 'final_loss')
        model.Add(4*l2_loss + min_qty_loss == final_loss)
        # model.Add(l2_loss == final_loss)

        model.Minimize(final_loss)

    def solver_answer(self, model):
        print("解析结果")
        solver = cp_model.CpSolver()

        solver.parameters.enumerate_all_solutions = True 
        solver.parameters.max_time_in_seconds = 300.0

        status = solver.Solve(model)
        print("求解完成")
        #         k = []
        if status == cp_model.OPTIMAL or status == cp_model.FEASIBLE:
            print(f'Maximum of objective function: {solver.ObjectiveValue()}\n')
            for idx, var in enumerate(self.var_holder.material_target_counts):
                # print(self.param.key_list[idx]+f'= {solver.Value(var)}')
                # print("fc {}, order {}".format(self.var_holder.fc_gap_target_counts[idx],self.param.spec_order_result_list[idx]))
                self.result[self.var_key_list[idx]] = solver.Value(var)
        #                 k.append(solver.Value(var))
        else:
            print('No solution found.')
        #         print(k)
        # Statistics.
        print('\nStatistics')
        print(f'  status   : {solver.StatusName(status)}')
        print(f'  conflicts: {solver.NumConflicts()}')
        print(f'  branches : {solver.NumBranches()}')
        print(f'  wall time: {solver.WallTime()} s')


if __name__ == '__main__':
    cont_df = pd.read_csv('../data/res.txt',sep='\t')
    base_df = pd.read_csv('../data/post_input_data_28.txt', sep=',')
    pd.set_option('display.max_columns', None)


    print(cont_df.head())
    print(base_df.head())
    ds = '20230707'
    param = Param(base_df, cont_df)
    param.deal_base_data()
    param.deal_const_data()
    cp = CpStrategy(param)
    cp.main()
    print("处理完成")
