# udi.src_chain_scm_wf_largess_df

## 来源任务
- `knowledge/code/ads_open_dish_off_di.sql`
- `knowledge/code/dwd_jxc_dish_on_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `BIGINT` | 唯一标识 |
| `code` | `STRING` | 唯一编码 |
| `dish_name` | `STRING` | 产品名称 |
| `dish_code` | `STRING` | 产品code |
| `level_one_code` | `STRING` | 大类编码 |
| `level_one_name` | `STRING` | 大类名称 |
| `level_two_code` | `STRING` | 品类编码 |
| `level_two_name` | `STRING` | 品类名称 |
| `level_three_code` | `STRING` | 细分类编码 |
| `level_three_name` | `STRING` | 细分类名称 |
| `is_market_foreign` | `BIGINT` | 是否是国外 |
| `hk_code` | `STRING` | 黄卡编码 |
| `process_key` | `BIGINT` | 审批id |
| `shelve_key` | `BIGINT` | 上架id |
| `product_key` | `BIGINT` | 产品id |
| `menu_key` | `BIGINT` | 菜单id |
| `other_key` | `BIGINT` | 其他id |
| `submit_time` | `DATETIME` | 提报时间（申请日期） |
| `create_user_name` | `STRING` | 提交人(申请人) |
| `create_user_code` | `STRING` | 申请人code |
| `job_name` | `STRING` | 申请人岗位名称 |
| `job_code` | `STRING` | 申请人岗位code |
| `depart_name` | `STRING` | 申请人部门名称 |
| `depart_code` | `STRING` | 申请人部门code |
| `status` | `BIGINT` | 状态0未提交、1待审核、2审核中、3审核不通过、4已通过 |
| `create_time` | `DATETIME` | 创建时间 |
| `update_time` | `DATETIME` | 更新时间 |
| `dr` | `STRING` | 删除标识0正常、1逻辑删除 |
| `nation_code` | `STRING` | 国家编码 |
| `nation_name` | `STRING` | 国家名称 |
| `bom_relate_id` | `STRING` |  |
| `version` | `STRING` |  |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
