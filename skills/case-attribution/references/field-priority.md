# 字段优先级与覆盖规则索引

## 使用目标
- 专门处理“最终展示值不是原始策略值”的 case。
- 先查最终字段优先级，再查触发优先级的上游对象。

## 高频字段

### 订货方式
- 类型：规则覆盖异常 / 展示字段异常。
- 最终位置：`knowledge/code/dwd_algo_material_recommend_check_df.sql`。
- 最终规则：核查表会按优先级重算订货方式，而不是完全透传策略路由。
- 代码证据：`knowledge/code/dwd_algo_material_recommend_check_df.sql:2265-2279`。
- 优先级：小料台/消耗品特殊标识 -> 新品 -> 消耗品配置 -> 套餐品 -> 平滑订货 -> 参考门店订货 -> 原策略订货方式。
- 对象核验：先查 `dwd_algo_material_recommend_check_df` 的最终值，再按命中分支查对应上游表。

### 新品已售天数
- 类型：映射异常 / 展示字段异常。
- 最终位置：`knowledge/code/dwd_algo_material_recommend_check_df.sql`。
- 来源位置：`knowledge/code/dwd_algo_dish_new_days_type_df.sql`。
- 代码证据：`knowledge/code/dwd_algo_dish_new_days_type_df.sql:97-167`、`knowledge/code/dwd_algo_material_recommend_check_df.sql:1162-1170`、`1600-1602`。
- 规则：飞书新品菜品的已售天数，经门店菜品 BOM 映射到物料；同一门店物料关联多个新品菜品时取最小天数。
- 对象核验：查结果表对象值 -> 查新品天数物料表 -> 查飞书新品菜品 + BOM 映射触发菜品。

### 是否下发 / 数据状态
- 类型：缺失异常 / 规则覆盖异常。
- 最终位置：优先查 `ads_algo_material_recommend_check_df.sql`，再查 `dwd_algo_material_recommend_check_df.sql`。
- 规则：ADS 层可能执行时间、成品菜等过滤；DWD 层可能写入状态解释。
- 对象核验：先确认 ADS 是否存在；不存在再确认 DWD 是否存在；最后定位具体过滤分支。

### 推荐量 / 最终订货量
- 类型：数量异常。
- 最终位置：推荐核查表和推荐结果 ADS。
- 来源：策略 Python 输出、规格/最小起订、平滑订货、后处理都可能改写数量。
- 对象核验：结果表对象值 -> 推荐结果 ADS -> 策略输出字段 -> 策略输入关键事实。

## 维护规则
- 每新增一个高频字段，只记录最终覆盖位置、优先级顺序、对象核验入口。
- 不把字段说明写成根因；根因仍要由代码片段或查数对象闭环。
