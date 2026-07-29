#!/usr/bin/env python
# coding: utf-8
# 后处理策略，主要处理品与品之间的相关性业务
import json, datetime, math
from strategyBase import strategyBase


class strategyPostProcess(strategyBase):
    def __init__(self, ds):
        super(strategyPostProcess, self).__init__(ds)

    def process(self, x):
        im_data = json.loads(x["calc_log"])
        err_data = json.loads(x["err_log"])

        x["calc_log"] = json.dumps(im_data)
        x["err_log"] = json.dumps(err_data)
        return x[["calc_log", "err_log"]]

    def fixData(self, x):
        pass


# 酒水订货策略
class strategyPostProcessWine(strategyBase):
    def __init__(self, ds):
        super(strategyPostProcessWine, self).__init__(ds)
        self.ds = ds
        self.list1 = []
        self.list2 = []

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

    def fixData(self, x):
        err_log = {}
        df_data = set(x['supplier'].tolist())
        status = 0
        supplier_lists = []
        for i in df_data:
            try:
                supplier_lists.extend(json.loads(i)['supplier'])
            except:
                continue
        if len(supplier_lists) == 0:
            status = 1
            err_log["status"] = 1
            err_log['msg'] = "缺失直送品起订量数据"
        else:
            status = 0
            err_log["status"] = 0
            err_log["msg"] = "直送品起订量数据正常"
        return status, err_log, supplier_lists

    def fallback(self, diff, l, status):
        sorted_indexes = sorted(range(len(l)), key=lambda x: l[x])
        if diff < 0:
            while diff != 0:
                for i in sorted_indexes:
                    if status[i] == 1:  # 不可开货状态，不进行兜底分配
                        continue
                    l[i] += 1
                    diff += 1
                    if diff == 0:
                        break
        elif diff > 0:
            while diff != 0:
                for i in sorted_indexes[::-1]:
                    if status[i] == 1:  # 不可开货状态，不进行兜底分配
                        continue
                    l[i] -= 1
                    diff -= 1
                    if diff == 0:
                        break

    def optimal_allocation(self, supplier_lists, x):
        # 纯生和u8共用一个最小起订量,x是店-日维度的数据
        # 目标：保证品1和品2的安全库存水位相似
        # 即 品1的预测+3std:品2的预测+3std = 品1期初库存+补货量：品2期初库存+补货量
        x.material_code = x.material_code.astype(str)
        for row in supplier_lists:
            weight_list = []
            the_qty_list = []
            fact_qty_list = []
            spec_status_list = []
            order_result_with_spec_list = []
            order_result_with_post_list = []
            final_order_result_with_post_list = []
            material_code_list = row['material_code'].split(',')
            min_quantity = row['min_quantity']
            for material_code in material_code_list:
                x_tmp = x[x['material_code'] == str(material_code)]
                if x_tmp.shape[0] != 1:
                    spec_status_list.append(1)
                    the_qty_list.append(0)
                    fact_qty_list.append(0)
                    order_result_with_spec_list.append(0)
                    continue
                lead_time = json.loads(x_tmp['logistic'].tolist()[0])['leading_time'] if 'logistic' in x_tmp else 1
                json_fc_list = json.loads(x_tmp["fc_list"].values[0]) if not x_tmp['fc_list'].isna().any() else {}
                im_log = json.loads(x_tmp['calc_log'].tolist()[0]) if len(x_tmp['calc_log'].tolist()) != 0 else print(
                    "没有日志", x_tmp)
                param_std = im_log['tgt_inv']['param_std'] if 'tgt_inv' in im_log else 0
                rslt_spec_log = im_log['rslt_spec'] if 'rslt_spec' in im_log else {}
                unit_denominator = rslt_spec_log['transfer_dic'][
                    'unit_denominator'] if 'transfer_dic' in rslt_spec_log and 'unit_denominator' in rslt_spec_log[
                    'transfer_dic'] else 1
                unit_molecule = rslt_spec_log['transfer_dic'][
                    'unit_molecule'] if 'transfer_dic' in rslt_spec_log and 'unit_molecule' in rslt_spec_log[
                    'transfer_dic'] else 1
                order_result_with_spec = rslt_spec_log[
                    'order_result_with_spec'] if 'order_result_with_spec' in rslt_spec_log else 0
                spec_status = rslt_spec_log['status'] if 'status' in rslt_spec_log else 1  # 记录不可开货状态，防止乱订货
                order_result_with_begin_after = rslt_spec_log[
                    'order_result_with_begin_after'] if 'order_result_with_begin_after' in rslt_spec_log else 0
                date = self.calDeltaDate(self.ds, lead_time)
                fc_list1 = json.loads(json_fc_list[date]) if date in json_fc_list else {
                    "forecast_qty": 0,
                    "new_std": 0}
                fc, fc_std = float(fc_list1["forecast_qty"]), float(fc_list1["new_std"])
                fact_qty = order_result_with_begin_after
                the_qty = fc + fc_std * param_std
                the_qty_with_spec = the_qty * float(unit_denominator) / float(unit_molecule)
                the_qty_list.append(the_qty_with_spec)
                fact_qty_list.append(fact_qty)
                spec_status_list.append(spec_status)
                order_result_with_spec_list.append(order_result_with_spec)
            if sum(order_result_with_spec_list) >= min_quantity or sum(order_result_with_spec_list) == 0:
                # 如果两个品加和大于最小起订量，则不需要重新分
                continue
            if sum(the_qty_list) == 0:
                # 如果两个品都没订货数，则不需要重新分
                continue
            # fc1/fc2 = (x1+b1)/(x2+b2);x1+x2=m
            # x1 = (w2*m+w2*b1-b2)/(1+w2)
            # x2 = (w1*m+w1*b2-b1)/(1+w1)
            # print(spec_status_list,material_code_list,row)
            for i in range(len(material_code_list)):
                # 计算权重, 按权重比例划分最小起订量的值

                if spec_status_list[i] == 1:
                    # 对于不可开货状态的品不进行分配
                    order_result_with_post_list.append(0)
                    final_order_result_with_post_list.append(0)
                    weight_list.append(0)
                    continue
                weight = the_qty_list[i] / max((sum(the_qty_list) - the_qty_list[i]), 0.001)
                b1 = fact_qty_list[i]
                b2 = sum(fact_qty_list) - fact_qty_list[i]
                order_result_with_post = (weight * min_quantity + weight * b2 - b1) / (1 + weight)
                weight_list.append(weight)
                order_result_with_post_list.append(order_result_with_post)
                final_order_result_with_post = min(min_quantity,
                                                   order_result_with_post) if order_result_with_post > 0 else max(0,
                                                                                                                  order_result_with_post)
                final_order_result_with_post = self.round_half_even(final_order_result_with_post)
                final_order_result_with_post_list.append(final_order_result_with_post)

            diff = sum(final_order_result_with_post_list) - min_quantity
            # 进行兜底
            self.fallback(diff, final_order_result_with_post_list, spec_status_list)
            for i in range(len(material_code_list)):
                # 记录日志
                if spec_status_list[i] == 1:
                    print("没有日志，不进行回填")
                    continue
                order_qty = final_order_result_with_post_list[i]
                x_tmp = x[x['material_code'] == str(material_code_list[i])]
                im_data = json.loads(x_tmp["calc_log"].tolist()[0]) if len(x_tmp['calc_log'].tolist()) != 0 else print(
                    "没有日志", x_tmp)
                im_log = im_data['post_proc']
                im_log['order_result_with_spec'] = order_result_with_spec_list[i]
                im_log['final_order_result_with_post'] = order_qty
                im_log['order_result_with_post'] = order_result_with_post_list[i]
                im_log['beginning_inventory'] = fact_qty_list[i]
                im_log['weight'] = weight_list[i]
                im_log['fc_qty'] = the_qty_list[i]
                im_log['min_quantity'] = min_quantity
                im_data["post_proc"] = im_log
                x.loc[x['material_code'] == str(material_code_list[i]), "calc_log"] = json.dumps(im_data)

        return x

    def calDeltaDate(self, ds, delta):
        # 销售日=订货日+leading time+1(晚上到货)；如果leading time ==0,则默认为1
        if delta == 0:
            delta = 1
        strTime = datetime.datetime.strptime(str(ds), "%Y%m%d")
        saledate = strTime + datetime.timedelta(days=delta + 1)
        new_ds = saledate.strftime("%Y%m%d")
        return new_ds

    def log_pro(self, row, err_log, supplier_lists):
        # 处理日志
        im_log = {}
        im_data = json.loads(row["calc_log"])
        err_data = json.loads(row["err_log"])
        im_log['supplier_lists'] = supplier_lists
        im_data["post_proc"] = im_log
        row["calc_log"] = json.dumps(im_data)
        err_data["post_proc"] = err_log
        row["err_log"] = json.dumps(err_data)
        return row

    def materialBasePrioity(self, x):
        # 将分配物料和被分配物料做区分
        dic_material = {}
        a = 0
        b = 0
        c = 0
        for index, row in x.iterrows():
            json_base_prioity = json.loads(row["base_prioity"])
            json_base_prioity_list = json_base_prioity[
                "base_material_relate_id"] if "base_material_relate_id" in json_base_prioity else []
            # 取出被分配物料：在所有物料集关系中均没有第一优先级的物料
            prioity = 0
            for json_base_prioity in json_base_prioity_list:
                base_prioity = 1 if int(json_base_prioity["rn"]) == 1 else 0
                prioity += base_prioity
            if prioity == 0 and len(json_base_prioity_list) > 0:
                print(row["shop_name"])
                print(row["material_code"])
                print(row["material_name"])
                # dic_material[row["material_code"]] = []
                a += 1
            elif prioity == len(json_base_prioity_list):
                b += 1
                # print('b')
                # print(row["shop_name"])
                # print(row["material_code"])
                # print(row["material_name"])
                # print(json_base_prioity_list)
            elif prioity > 0 and prioity < len(json_base_prioity_list):
                c += 1
                # print('c')
                # print(row["shop_name"])
                # print(row["material_code"])
                # print(row["material_name"])
                # print(json_base_prioity_list)
            else:
                print(row["shop_name"])
                print(row["material_code"])
                print(row["material_name"])
                print(json_base_prioity_list)
        # print(a,b,c)
        return x

    def process(self, x):
        # 数据修正
        status, err_log, supplier_lists = self.fixData(x)
        # 处理日志
        x = x.apply(self.log_pro, args=(err_log, supplier_lists,), axis=1)

        if status == 1:
            return x[["calc_log", "err_log"]]

        # 替换物料组合订货计算
        # x = self.materialBasePrioity(x)
        # 进行最优分配计算
        x = self.optimal_allocation(supplier_lists, x)

        return x[["calc_log", "err_log"]]


if __name__ == '__main__':
    import pandas as pd

    ds = '20230726'
    df = pd.read_csv('./data/post_input_data_new2.txt')

    d = df[(df['store_code'] == 100995)]
    # print(d.head())
    model = strategyPostProcessWine(ds)
    model.calc_of_store(d)


# 冻品订货策略
class strategyPostProcessForzen(strategyBase):
    def __init__(self, ds):
        super(strategyPostProcessForzen, self).__init__(ds)
        self.ds = ds

    def fixPrioity(self, x):
        x.materia_relate_id.astype(str)
        err_log = {}
        materia_relate_list = []
        for index, row in x.iterrows():
            im_data = json.loads(row["calc_log"])
            if row["materia_relate_id"] != '0' and len(row["spec"]) > 2:
                materia_relate_list.append(row["materia_relate_id"])

        if len(materia_relate_list) == 0:
            status = 1
            err_log["status"] = 1
            err_log['msg'] = "没有替换关系物料"
        else:
            status = 0
            err_log["status"] = 0
            err_log["msg"] = "有替换关系物料"
        return status

    def combinedOrdering(self, x):
        x_unique = x["materia_relate_id"].drop_duplicates()
        unique_value = x_unique.iloc[0]
        if unique_value == '0':
            return x[["calc_log", "err_log"]]
        target_inventory_1 = 0
        # 组合计算保鲜+冻品
        for index, row in x.iterrows():
            im_data = json.loads(row["calc_log"])
            json_prioity = json.loads(row["prioity"])
            prioity = json_prioity["部分替换"]["prioity"] if "部分替换" in json_prioity and "prioity" in json_prioity[
                "部分替换"] else -1
            if prioity == 0:
                target_inventory_1 = im_data["tgt_inv"]["target_inventory"]
                beginning_inventory_1 = im_data["fc_inv"]["beginning_inventory"]

        for index, row in x.iterrows():
            im_data = json.loads(row["calc_log"])
            json_prioity = json.loads(row["prioity"])
            prioity = json_prioity["部分替换"]["prioity"] if "部分替换" in json_prioity and "prioity" in json_prioity[
                "部分替换"] else -1
            if prioity > 0:
                target_inventory_2 = target_inventory_1 * 0.3
                beginning_inventory_2 = row["inventory"]
                material_code = row["material_code"]
                status = 0
                im_data["tgt_inv"]["target_inventory"] = target_inventory_2
                im_data["tgt_inv"]["status"] = status
                im_data["fc_inv"]["beginning_inventory"] = beginning_inventory_2
                im_data["fc_inv"]["status"] = status

                x.loc[x['material_code'] == material_code, "calc_log"] = json.dumps(im_data)

        return x[["calc_log", "err_log"]]

    def materialPrioity(self, x):
        # 数据校验，符合条件的值计算，否则结束(最少有一个物料materia_relate_id不是缺省值)
        status = self.fixPrioity(x)
        if status == 1:
            return x

            # 部分可替换关系组合订货计算
        x[["calc_log", "err_log"]] = x.groupby('materia_relate_id').apply(self.combinedOrdering)

        return x

    def materialBasePrioity(self, x):
        # 将分配物料和被分配物料做区分
        dic_material = {}
        a = 0
        b = 0
        c = 0
        for index, row in x.iterrows():
            json_base_prioity = json.loads(row["base_prioity"])
            json_base_prioity_list = json_base_prioity[
                "base_material_relate_id"] if "base_material_relate_id" in json_base_prioity else []
            # 取出被分配物料：在所有物料集关系中均没有第一优先级的物料
            prioity = 0
            for json_base_prioity in json_base_prioity_list:
                base_prioity = 1 if int(json_base_prioity["rn"]) == 1 else 0
                prioity += base_prioity
            if prioity == 0 and len(json_base_prioity_list) > 0:
                print(row["shop_name"])
                print(row["material_code"])
                print(row["material_name"])
                # dic_material[row["material_code"]] = []
                a += 1
            elif prioity == len(json_base_prioity_list):
                b += 1
                # print('b')
                # print(row["shop_name"])
                # print(row["material_code"])
                # print(row["material_name"])
                # print(json_base_prioity_list)
            elif prioity > 0 and prioity < len(json_base_prioity_list):
                c += 1
                # print('c')
                # print(row["shop_name"])
                # print(row["material_code"])
                # print(row["material_name"])
                # print(json_base_prioity_list)
            else:
                print(row["shop_name"])
                print(row["material_code"])
                print(row["material_name"])
                print(json_base_prioity_list)
        # print(a,b,c)
        return x

    def process(self, x):

        # 替换物料组合订货计算
        # x = self.materialBasePrioity(x)

        # 部分可替代关系物料按优先级组合订货计算
        # x = self.materialPrioity(x)

        return x[["calc_log", "err_log"]]


# 锅底订货策略
class strategyPostProcessPrimers(strategyBase):
    def __init__(self, ds):
        super(strategyPostProcessPrimers, self).__init__(ds)
        self.ds = ds

    def materialBasePrioity(self, x):
        # 将分配物料和被分配物料做区分
        dic_material = {}
        for index, row in x.iterrows():
            json_base_prioity = json.loads(row["base_prioity"])
            json_base_prioity_list = json_base_prioity[
                "base_material_relate_id"] if "base_material_relate_id" in json_base_prioity else []
            # 取出被分配物料：在所有物料集关系中均没有第一优先级的物料
            prioity = 0
            for json_base_prioity in json_base_prioity_list:
                base_prioity = 1 if int(json_base_prioity["rn"]) == 1 else 0
                prioity += base_prioity
            if prioity == 0 and len(json_base_prioity_list) > 0:
                print(row["shop_name"])
                print(row["material_code"])
                print(row["material_name"])

                dic_material[row["material_code"]] = []
        print(dic_material)
        return x

    def process(self, x):

        # 替换物料组合订货计算
        # x = self.materialBasePrioity(x)

        return x[["calc_log", "err_log"]]