# udi.src_ipms_pro_dish_category_df

## 来源任务
- `knowledge/code/dwd_dish_basck_classify_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` |  |
| `parent_code` | `STRING` | 上级分类的ID |
| `category_code` | `STRING` | 与其他表关联使用 |
| `shop_id` | `STRING` | 门店ID |
| `company_id` | `STRING` | 公司ID |
| `category_name` | `STRING` | 分类名称 |
| `level_code` | `BIGINT` | 分类等级，1=一级分类，2=二级分类，3=三级分类 |
| `sort_no` | `BIGINT` | 排序号 |
| `i18n` | `STRING` | 翻译信息 |
| `dr` | `STRING` | 是否删除，Y=已删除，N=未删除 |
| `status` | `BIGINT` | 启用状态，1=启用，0=禁用 |
| `ts` | `BIGINT` | 时间戳 |
| `create_by` | `STRING` | 创建人 |
| `create_time` | `DATETIME` | 创建时间 |
| `update_by` | `STRING` | 更新人的工号=staffNo |
| `update_time` | `DATETIME` | 更新时间 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
