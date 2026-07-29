# encoding:utf-8
import pandas as pd
import json, datetime

'''
运筹优化参数
'''


class Constraint:
    def __init__(self, whether_split_store, whether_split_material, store_code_list,
                 material_code_list, constraint_param, constraint_symbol, constraint_value,
                 constraint_type, constraint_unit):
        # 是否拆分门店
        self.whether_split_store = whether_split_store
        # 是否拆分品
        self.whether_split_material = whether_split_material
        # 门店list
        self.store_code_list = store_code_list
        # 物料list
        self.material_code_list = material_code_list
        # 约束参数
        self.constraint_param = constraint_param
        # 约束符号
        self.constraint_symbol = constraint_symbol
        # 约束值
        self.constraint_value = constraint_value
        # 约束名
        self.constraint_type = constraint_type
        # 约束单位
        self.constraint_unit = constraint_unit


class Param:
    def __init__(self, order_result_df, const_df):
        # 订货结果数据
        self.order_result_df = order_result_df
        # 约束类数据
        self.const_df = const_df
        # 门店+物料+日期
        self.key_list = []
        self.const_key_list = []
        self.store_code_list = []
        self.sku_material_code_list = []
        self.category_code_list = []

        # 销量预测
        self.forecast_list = []
        self.forecast_std_list = []
        # 预测缺口水位线： 预测+标准差*std_param
        self.forecast_gap_list = []
        # 期初库存量
        self.begin_inv_result_list = []
        # 规格取整订货数
        self.spec_order_result_list = []
        # 供应商最小起订量
        self.min_qty_list = []
        # 是否可开货标志
        self.order_status_list = []
        # 单品订货量上限
        self.max_target_order = []
        self.min_target_order = []
        # bom转化关系
        self.transfer_dic_list = []
        # 约束条件字典
        self.const_dict = {}
        self.const_type_dict = {}

        self.ds = ""

    def calDeltaDate(self, ds, delta):
        # 销售日=订货日+leading time+1(晚上到货)；如果leading time ==0,则默认为1
        if delta == 0:
            delta = 1
        strTime = datetime.datetime.strptime(str(ds), "%Y%m%d")
        saledate = strTime + datetime.timedelta(days=delta + 1)
        new_ds = saledate.strftime("%Y%m%d")
        return new_ds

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

    """
    订货单位和约束单位之间的转化
    """
    def deal_unit_transformation(self,):
        print("完成订货单位和约束单位的转化，店一品和店多品情况下的单位转化")

    """
    解析订货数据
    """
    def deal_base_data(self, ):
        print("解析订货数据")
        for i, row in self.order_result_df.iterrows():
            ds = row['ds']
            self.ds = ds
            store_code = row['pos_store_id']
            material_code = row['material_code']
            category_code = row['category_id']
            fc_json = json.loads(row['fc_list'])
            spec = row['spec']
            supplier = row['supplier']
            im_log = json.loads(row['calc_log'])
            param_std = im_log['tgt_inv']['param_std'] if 'tgt_inv' in im_log else 0
            bom = im_log['bom'] if 'bom' in im_log else {}
            lead_time = json.loads(row['logistic'])['leading_time'] if 'logistic' in row else 1
            rslt_spec_log = im_log['rslt_spec'] if 'rslt_spec' in im_log else {}
            transfer_dic = rslt_spec_log['transfer_dic'] if 'transfer_dic' in rslt_spec_log else {}
            order_result_with_spec = rslt_spec_log[
                'order_result_with_spec'] if 'order_result_with_spec' in rslt_spec_log else 0
            spec_status = rslt_spec_log['status'] if 'status' in rslt_spec_log else '1'  # 记录不可开货状态，防止乱订货
            order_result_with_begin_after = rslt_spec_log[
                'order_result_with_begin_after'] if 'order_result_with_begin_after' in rslt_spec_log else 0
            date = self.calDeltaDate(ds, lead_time)
            fc_list = json.loads(fc_json[date]) if date in fc_json else {
                "forecast_qty": 0,
                "new_std": 0}
            fc, fc_std  = float(fc_list["forecast_qty"]), float(fc_list["new_std"])
            fc_gap = fc + fc_std * param_std
            key = str(store_code) + "_" + str(material_code) + "_" + str(ds)
            self.const_key_list.append(key)
            self.store_code_list.append(store_code)
            self.sku_material_code_list.append(material_code)
            self.category_code_list.append(category_code)
            self.forecast_list.append(fc)
            self.forecast_std_list.append(fc_std)
            self.forecast_gap_list.append(fc_gap)
            self.begin_inv_result_list.append(self.round_half_even(order_result_with_begin_after))
            self.spec_order_result_list.append(int(order_result_with_spec))
            self.order_status_list.append(spec_status)
            self.transfer_dic_list.append(transfer_dic)
            self.max_target_order.append(50)
            self.min_target_order.append(0)
            
        print('解析完成')

    def deal_shop_info(self, row):
        shop_list = [i['shopId'] for i in json.loads(row)]
        return shop_list

    def deal_material_info(self, row):
        material_list = [i['materialCode'] for i in json.loads(row)]
        return material_list

    def get_key_list(self, store_code_list, material_code_list):
        for store_code in store_code_list:
            for material_code in material_code_list:
                key = str(store_code) + "_" + str(material_code) + "_" + str(self.ds)
                self.key_list.append(key)

    """
    解析约束数据
    """
    def deal_const_data(self):
        print("处理约束数据")
        const_dict = {}
        const_type_dict = {}
        for i, row in self.const_df.iterrows():
            # 过滤未生效的约束数据
            effective_time = row['effect_time']
            failure_time = row['expiration_time']
            current_time = datetime.datetime.now()
            current_time = current_time.strftime("%Y-%m-%d %H:%M:%S")
            # print("当前时间是:", current_time)

            # if current_time < effective_time or current_time > failure_time:
            #     continue

            # 解析每一条约束数据，并保存
            constraint_type = row['type']
            whether_split_store = row['shop_split']
            whether_split_material = row['material_split']
            store_code = self.deal_shop_info(row['shop'])
            material_code = self.deal_material_info(row['material'])
            self.get_key_list(store_code,material_code)
            constraint_param = row['params']
            constraint_symbol = row['condition_text']
            constraint_values = row['condition_value']
            constraint_unit = row['unit']

            constraint_id = row['id']

            constraint = Constraint(whether_split_store, whether_split_material, store_code,
                                    material_code, constraint_param,
                                    constraint_symbol, constraint_values, constraint_type, constraint_unit)
            const_dict[constraint_id] = constraint
            const_type_dict.setdefault(constraint_type, []).append(constraint_id)

        self.const_dict = const_dict
        self.const_type_dict = const_type_dict
        print(self.const_type_dict)
        print(self.const_dict)

        print("处理约束数据完成")