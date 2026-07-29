# cmdm.dim_pub_store_basic_status

## 来源任务
- `knowledge/code/dwd_jxc_store_data_base_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `store_code` | `STRING` | 门店ID |
| `store_name` | `STRING` | 门店名称 |
| `bus_cou` | `STRING` | 营业桌数 |
| `store_status_code` | `BIGINT` | 营业状态编码 |
| `store_status_name` | `STRING` | 营业状态说明 |
| `rule_remark` | `STRING` | 规则说明 |
| `old_status_code` | `BIGINT` | 原始营业状态编码 |
| `store_close_date` | `STRING` | 闭店日期 |
| `status_begin_date` | `STRING` | 变更开始日期 |
| `pos_first_date` | `STRING` | 首次有营业桌数日期 |
| `formal_open_date` | `STRING` | 门店对外正式开业时间 |
| `etl_time` | `DATETIME` | 清洗日期 |
| `store_type` | `STRING` | 门店类别（大陆非大陆） |
| `last_bus_date` | `STRING` | 最近一次营业日期 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
