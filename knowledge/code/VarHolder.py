


'''
运筹决策变量
'''
class VarHolder:
    def __init__(self, material_target_counts, begin_inv_sku_target_counts,
                 fc_gap_target_counts,spec_order_sku_target_counts,
                 material_target_square_counts,material_fc_gap_square_counts,
                 final_inventory_target_counts):
        # 中分类最终订货量
        self.final_order_division_sku_target_counts = []
        # 旧版订货量常量
        self.spec_order_sku_target_counts = spec_order_sku_target_counts
        # 期初库存量常量
        self.begin_inv_sku_target_counts = begin_inv_sku_target_counts
        # 预测缺口水位常量
        self.fc_gap_target_counts = fc_gap_target_counts
        # 订货量决策变量
        self.material_target_counts = material_target_counts
        # 订货数平方
        self.material_target_square_counts = material_target_square_counts
        # 预测缺口平方
        self.material_fc_gap_square_counts = material_fc_gap_square_counts
        # 库存水位=期初库存+订货量
        self.final_inventory_target_counts = final_inventory_target_counts


