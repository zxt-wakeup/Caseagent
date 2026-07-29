<!-- generated-from-code-ddl -->
# `alg_prd_dev.ads_mbr_rfm_detail_df`

- 来源：代码快照中的显式 `CREATE TABLE` DDL。
- 置信度：字段名、类型和分区来自代码静态提取；线上表结构仍以发布态元数据为准。
- 代码出处：`knowledge/code/18.rfm模型明细数据.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `data_id` | `STRING` | 数据ID |
| `busi_date` | `STRING` | 日期 |
| `manager_region_name` | `STRING` | 大区 |
| `belong_province_name` | `STRING` | 省份 |
| `belong_city_name` | `STRING` | 城市 |
| `belong_store_name` | `STRING` | 门店名称 |
| `mbr_id` | `STRING` | 会员id |
| `mbr_name` | `STRING` | 姓名 |
| `nick_name` | `STRING` | 昵称(会员不可见) |
| `app_pnp_name` | `STRING` | 捞粉名(会员可见) |
| `reg_time` | `DATETIME` | 注册时间 |
| `rfm_type` | `STRING` | RFM标签 |
| `label_result` | `STRING` | RFM标签结果 |
| `r` | `STRING` | R最近一次到店时间 |
| `r_type` | `STRING` | R评定结果 |
| `f` | `STRING` | F近一年消费次数 |
| `f_type` | `STRING` | F评定结果 |
| `m` | `STRING` | M近一年消费金额 |
| `m_type` | `STRING` | M评定结果 |
| `pos_num_cur_month` | `STRING` | 本月消费次数 |
| `actual_bill_money_cur_month` | `STRING` | 本月消费金额 |
| `etl_time` | `DATETIME` | 数据写入时间 |

## 分区

| 字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` | 日分区 |
