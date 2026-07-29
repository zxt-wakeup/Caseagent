<!-- generated-from-code-ddl -->
# `alg_prd_dev.ads_algo_material_recommend_check_df_wxyfruittest0724`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/果蔬check.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 门店编码 |
| `store_name` | `STRING` | 门店名称 |
| `parent_category_name` | `STRING` | 物料一级类别 |
| `category_name` | `STRING` | 物料二级分类 |
| `material_code` | `STRING` | 物料编码 |
| `material_name` | `STRING` | 物料名称 |
| `recommendnum` | `DOUBLE` | 基本推荐量 |
| `material_base_unit_name` | `STRING` | 推荐单位 |
| `recommendnum_1` | `DOUBLE` | 建议开货量 |
| `recommendunit` | `STRING` | 开货单位 |
| `base_recommend1` | `DOUBLE` | 推荐实际订货量 |
| `base_recommend_count` | `DOUBLE` | 推荐实际订货量使用次数 |
| `hood_order_type` | `STRING` | 计算类型 |
| `order_type` | `STRING` | 品类 |
| `ord_way` | `STRING` | 计算方法 |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
