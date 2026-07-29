# alg_prd.src_aidish_pro_dish_bom_df

## 来源任务
- `knowledge/code/ads_open_dish_off_di.sql`
- `knowledge/code/dim_jxc_bom_base_df.sql`
- `knowledge/code/dwd_jxc_dish_sales_deviation_analysis_df_check.sql`
- `knowledge/code/dws_jxc_dish_off_detail_di.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `id` | `STRING` | ID |
| `relate_id` | `STRING` | 关系id |
| `dish_name` | `STRING` | 菜品名称 |
| `dish_code` | `STRING` | 菜品编码 |
| `dish_type` | `BIGINT` | 菜品类型 1 锅底 2菜品 |
| `updated_name` | `STRING` | 更新人 |
| `updated_time` | `DATETIME` | 更新时间 |
| `updated_code` | `STRING` | 更新人编码 |
| `status` | `BIGINT` | 1 初始化新增  2 经过系统编辑后  |
| `dr` | `STRING` | 是否删除 |
| `change_status` | `BIGINT` | 1：正常数据     不是1：快照数据，2=bom复制产生的快照数据，3=流程提交时产生的快照数据，4=MQ回调时产生的快照数据 |
| `channel_code` | `STRING` | 业务渠道 |
| `area_type` | `BIGINT` | 菜品类型 1 全国 2 城市，3=门店 |
| `config_taste` | `STRING` | 是否配置过口味,Y=配置过，N=没有配置过 |
| `gmt_create` | `DATETIME` | 创建时间 |
| `creator_name` | `STRING` | 创建人名称 |
| `creator_id` | `STRING` | 创建人编码 |
| `gmt_dr` | `BIGINT` | 删除时间戳 |
| `taste_updated_name` | `STRING` | 口味BOM更新人 |
| `taste_updated_time` | `DATETIME` | 口味BOM更新时间 |
| `taste_updated_code` | `STRING` | 口味BOM更新人编码 |
| `main_dish_flag` | `BIGINT` | 主菜标识，默认：0=不是主菜，1=是主菜，目前只对全国BOM生效 |
| `dish_detail_type` | `BIGINT` | 菜品子类型，5=小料台 |
| `sell_status` | `BIGINT` | 小料台BOM的在售状态，2=有售卖，1=没有售卖 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
