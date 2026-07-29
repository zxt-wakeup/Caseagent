# uds.ads_fin_emp_clock_num_di

## 来源任务
- `knowledge/code/ads_argo_pass_dish_pallet_day_df.sql`
- `knowledge/code/ads_argo_pass_dish_pallet_num_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `dataid` | `STRING` | 数据id |
| `adb_time` | `STRING` | 业务时间yyyymmdd |
| `data_time` | `DATETIME` | 业务时间 |
| `store_code` | `STRING` | 门店编码 |
| `store_name` | `STRING` | 门店名称 |
| `manager_region_name` | `STRING` | 大区名称 |
| `manager_region_id` | `STRING` | 大区id |
| `manager_fmy_id` | `STRING` | 家族长id |
| `manager_fmy_name` | `STRING` | 家族长姓名 |
| `city_name` | `STRING` | 城市 |
| `tran_veg` | `BIGINT` | 传菜 |
| `tran_snack` | `BIGINT` | 传小吃 |
| `tran_mutton` | `BIGINT` | 传羊肉 |
| `mutton_num` | `DOUBLE` | 切羊肉师计件数 |
| `rec_bin_num` | `BIGINT` | 回收转移箱 |
| `shoeshine` | `BIGINT` | 擦鞋 |
| `manicure` | `DOUBLE` | 美甲 |
| `face_changing` | `BIGINT` | 变脸 |
| `hand_care` | `DOUBLE` | 手部护理 |
| `laomian_num` | `DOUBLE` | 捞面师计件数 |
| `seafood_num` | `DOUBLE` | 海鲜类摊位计件数 |
| `room_per_num` | `BIGINT` | 包间就餐人数 |
| `hall_per_num` | `BIGINT` | 大厅就餐人数 |
| `night_table` | `BIGINT` | 夜班桌数 |
| `day_table` | `BIGINT` | 白班桌数 |
| `garbage_big` | `BIGINT` | 大垃圾箱 |
| `garbage_small` | `BIGINT` | 小垃圾箱 |
| `bed_num` | `DOUBLE` | 床位数(宿舍管理员) |
| `tea_num` | `DOUBLE` | 奶茶计件数 |
| `etl_time` | `DATETIME` | 数据计算时间 |
| `high_tea_num` | `BIGINT` | 高级奶茶 |
| `room_bowl_count` | `DOUBLE` | 包间油碗数 |
| `bowl_count` | `DOUBLE` | 大厅油碗数 |
| `day_bowl_count` | `DOUBLE` | 白班大厅油碗数 |
| `day_room_bowl_count` | `DOUBLE` | 白班包间油碗数 |
| `night_bowl_count` | `DOUBLE` | 夜班大厅油碗数 |
| `night_room_bowl_count` | `DOUBLE` | 夜班包间油碗数 |
| `bowl_count2` | `DOUBLE` | 大厅油碗数2.0逻辑 |
| `room_bowl_count2` | `DOUBLE` | 包间油碗数2.0逻辑 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
