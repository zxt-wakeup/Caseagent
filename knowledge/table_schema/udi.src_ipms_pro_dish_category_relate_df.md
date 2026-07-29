# udi.src_ipms_pro_dish_category_relate_df

## 来源任务
- `knowledge/code/dwd_dish_basck_classify_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` |  |
| `shop_id` | `STRING` | 门店ID |
| `company_id` | `STRING` | 公司ID |
| `dish_relate_id` | `STRING` | 菜品表中的relateId |
| `category_code` | `STRING` | 后台管理分类表的category_code |
| `dr` | `STRING` | 是否删除，Y=已删除，N=未删除 |
| `ts` | `BIGINT` | 时间戳 |
| `create_time` | `DATETIME` | 创建时间 |
| `create_by` | `STRING` | 创建人 |
| `update_time` | `DATETIME` | 更新时间 |
| `update_by` | `STRING` | 更新人 |
| `update_name` | `STRING` | 更新人 |
| `sync_flag` | `STRING` | 是否同步过 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
