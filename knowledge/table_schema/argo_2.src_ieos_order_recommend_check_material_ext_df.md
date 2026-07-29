# argo_2.src_ieos_order_recommend_check_material_ext_df

## 来源任务
- `knowledge/code/dwd_seal_stock_check_trans_df.sql`
- `knowledge/code/src_ieos_order_recommend_check_material_ext_df.sql`

## 字段

| 字段 | 类型 | 备注 |
|---|---|---|
| `data_id` | `STRING` | 唯一主键 |
| `business_type` | `STRING` | 是否直送 |
| `source_code` | `STRING` | 蜀海SKU |
| `status` | `BIGINT` | 数据状态 0:无问题、1:缺少上游必要数据、2:没算出来，但是是正常的、3:缺上游入参但是不影响计算 |
| `check_status` | `BIGINT` | 核查状态 0:待核查、2:已核查 |
| `recommendnum1` | `DECIMAL(38,18)` | 推荐数量 |
| `recommendunit` | `STRING` | 推荐单位 |
| `deliver_date` | `STRING` | 预计交货日期 |
| `remark` | `STRING` | 备注 |
| `create_time` | `TIMESTAMP` | 创建时间 |
| `update_time` | `TIMESTAMP` | 更新时间 |
| `check_id` | `BIGINT` | 核查ID |
| `version` | `STRING` | 版本号 |
| `start_time` | `TIMESTAMP` | 任务开始时间 |
| `end_time` | `TIMESTAMP` | 任务结束时间 |
| `recommend_check_shop_id` | `BIGINT` | ieos_order_recommend_check_shop.id |
| `push_reason` | `STRING` | 推送备注 |
| `push_status` | `BIGINT` | 明细推送状态 初始化：0、已锁定：1、已生成：2、未生成：3 |
| `item_status` | `STRING` | 明细状态 INIT_WAIT-同步-未处理 INIT_DOING-同步-处理中 CHECK_WAIT-核查-未处理 INVOKE_DOING-执行任务 CHECK_DONE-核查-完成 PUSH_LOCK-推送-锁定 PUSH_PASS-推送-成功 ... |
| `batch_id` | `BIGINT` | 批次ID |
| `process_status` | `BIGINT` | 明细调度状态 0-调度中，1-已生成，2-失败 |
| `process_reason` | `STRING` | 明细调度状态备注 |
| `extend1` | `STRING` | 扩展字段1 |
| `extend2` | `STRING` | 扩展字段2 |
| `extend3` | `STRING` | 扩展字段3 |
| `item_status_remark` | `STRING` | 明细状态备注 |
| `extend4` | `STRING` | 扩展字段4 |
| `extend5` | `STRING` | 扩展字段5 |
| `extend6` | `STRING` | 扩展字段6 |
| `recommendunitcode` | `STRING` | 推荐单位编码 |
| `material_id` | `BIGINT` | material表ID |
| `process_json` | `STRING` | 明细调度Json |
| `order_id` | `STRING` | 开货单id |
| `order_item_id` | `STRING` | 开货单明细id |
| `sales_day_estimate_start_inventory` | `DECIMAL(38,18)` | 销售日预计期初库存 |
| `is_modify` | `STRING` | 是否修改 |
| `modify_method` | `STRING` | 修改方式 |
| `extend7` | `STRING` | 扩展字段7 |
| `turnover_days` | `DECIMAL(38,18)` | 周转天数 |
| `ds` | `STRING` |  |

## 分区

| 分区字段 | 类型 | 备注 |
|---|---|---|
| `ds` | `STRING` |  |
