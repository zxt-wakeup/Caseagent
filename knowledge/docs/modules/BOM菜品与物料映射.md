# BOM 菜品与物料映射模块

## RAG 检索摘要

BOM 菜品与物料映射模块负责把门店、菜品、BOM、物料、在售状态、预测用量和库存用量连接起来。它决定物料是否有可用于推荐的菜品来源、菜品是否在售、BOM 是否有效、菜品预测能否转成物料预测，以及核查表中“菜品未售卖、缺 BOM、新品无预测、特殊品类无预测”等状态是否成立。

常见同义说法：BOM、菜品 BOM、菜品转物料、菜品物料映射、菜品在售、菜品上下架、外卖菜品、宴请菜品、直营菜品、小料台 BOM、BOM 缺失、物料无菜品、无可预测菜品来源、`dwd_bom_relate_view_df`、`dwd_dishnew_bom_material_df`、`dwd_jxc_bom_base_data_df`、`dim_jxc_bom_base_df`、`dwd_dish_data_aggregate_df`。

## 业务定位

BOM 菜品与物料映射是智能开货链路中的“菜品需求到物料需求”转换层。菜品销售预测、菜品上下架、外卖和宴请等业务事实不会直接形成物料推荐，必须先通过 BOM 关系转换成门店物料粒度，再进入策略输入宽表、订货策略、推荐核查表和监控告警。

排查推荐置零、无预测、缺 BOM、菜品未售卖、菜品下架、外卖或宴请菜品未纳入、菜品新增后没有推荐、物料映射到错误菜品时，本模块通常是优先检查对象。

## 数据链路

核心链路：菜品主数据 + 菜品上下架 + BOM 区域配置 + BOM 物料用量 + 门店物料主数据 + 外卖/宴请/直营菜品来源 -> 菜品物料映射 -> 菜品状态聚合 -> 策略输入宽表 -> 订货策略 -> 推荐核查表 -> 后端展示和监控告警。

菜品预测转物料预测链路：菜品销量预测 -> 按门店/城市/全国优先级选择 BOM 区域 -> 关联 BOM 物料用量、损耗率、订货优先级和单位换算 -> 汇总到门店物料销售日粒度 -> 进入物料预测和策略输入。

## 核心产出

- `dwd_bom_relate_view_df`：门店菜品与 BOM 集关系，负责在门店、城市、全国级 BOM 中选择有效关系。
- `dwd_dishnew_bom_material_df`：菜品、BOM 和物料关系明细，承接新品菜品和物料映射。
- `dwd_jxc_bom_base_data_df`：BOM 基础数据，沉淀菜品、BOM、物料、用量和单位等基础关系。
- `dim_jxc_bom_base_df`：BOM 基础维表，供上下游复用。
- `dwd_dish_data_aggregate_df`：门店物料粒度的菜品状态聚合，用于判断物料是否有在售且未删除的菜品支撑。
- `dwd_dish_status_df`：菜品状态输入，承接菜品在售、上下架和删除状态。
- `dwd_forecast_dish_sale_data_df`：菜品预测转物料预测后的结果，按不同菜品类型和来源写入。
- `ads_algo_condiment_dish_sell_di.sql`：小料台配方 BOM 在售判断和运营报表结果。
- `ads_ipms_pro_dish_diff_df.sql`、`ads_open_dish_off_di`、`ads_shop_material_list_di`：菜品上下架、物料上下架和状态变更监控相关结果。

## 任务级代码整理

本节按产出表整理本模块在 `knowledge/code` 下可核验的任务代码，重点说明输入、输出、处理逻辑和 case 归因入口。文档中提到但当前代码目录未找到对应 SQL 的任务，不作为已核验代码任务展开。

### `src_feishu_bom_store_df.py`

输出：`argo_2.src_feishu_bom_store_df`。

输入：飞书表格中的门店名称和门店 POS 编码。

处理逻辑：通过飞书接口读取白名单门店清单，按当天日期写入分区。该表被 `dwd_bom_relate_view_df` 用作 BOM 升级逻辑白名单，决定哪些门店走升级后的 BOM 选择逻辑。

归因入口：如果某门店是否走升级 BOM 逻辑与预期不一致，先检查该门店是否在白名单分区中，以及任务是否当天成功刷新。

### `dwd_bom_relate_view_df.sql`

输出：`argo_2.dwd_bom_relate_view_df`、`alg_prd.dwd_bom_relate_view_df`。

输入：

- `udi.src_aidish_pro_bom_area_df`：BOM 区域关系，提供门店级、城市级、全国级 BOM。
- `argo_2.ads_algo_gyl_base_organization_day_df`：门店组织和城市关系。
- `cmdm.dim_itm_dish`、`argo_2.ads_yc_store_dish_df`：用于过滤测试菜品。
- `udi.src_pos_pro_bom_material_pro_bom_stock_consume_df`：BOM 物料明细。
- `argo_2.src_feishu_bom_store_df`：BOM 升级白名单门店。
- `argo_2.src_scm_material_configuration_item_df`：BOM 标签物料。
- `argo_2.dwd_jxc_seal_stock_scm_inventory_replace_snapshot_hf`：可用库存。
- `argo_2.src_jxc_scm_material_group_relation_df`：替换物料集关系。

处理逻辑：先按 BOM 区域把门店与菜品关联起来，门店级优先于城市级，城市级优先于全国级；过滤测试菜品、无效变更和删除数据。对白名单门店，继续关联 BOM 物料、BOM 标签、替换物料集和可用库存，按“物料是否未标记、是否有库存、BOM 优先级”选择最终 BOM 集；非白名单门店保留基础 BOM 类型逻辑。最终同步写入 `argo_2` 和 `alg_prd` 两个空间。

归因入口：缺 BOM、映射到错误 BOM、某门店升级逻辑不生效、替换物料库存影响 BOM 选择时，优先查该任务。重点核对门店是否在白名单、区域优先级是否命中、BOM 类型和优先级、BOM 标签、替换物料集库存。

### `dwd_jxc_bom_base_data_df.sql`

输出：`argo_2.dwd_jxc_bom_base_data_df`。

输入：

- `argo_2.dwd_bom_relate_view_df`：已选出的门店菜品 BOM 集。
- `udi.src_pos_pro_bom_material_pro_bom_stock_consume_df`：BOM 物料、规格、库存单位用量和菜品短编码。
- `udi.ods_chain_pro_dish_loss_record_df`：菜品物料损耗率。

处理逻辑：从已确认的 BOM 关系中展开菜品到物料明细，同一门店、菜品短编码、物料保留库存单位用量最大的记录，再补充菜品物料损耗率。产出门店菜品物料基础表，保留规格、库存单位、用量、短编码和损耗率。

归因入口：如果预测转物料、库存流水重构或核查表中的 BOM 用量、单位、损耗率异常，优先查该表是否已正确展开对应门店菜品物料。

### `dim_jxc_bom_base_df.sql`

输出：`argo_2.dim_jxc_bom_base_df`。

输入：

- `argo_2.dwd_bom_relate_view_df`：门店菜品 BOM 集。
- `argo_2.ads_algo_gyl_base_organization_day_df`：门店名称。
- `udi.src_aidish_pro_bom_stock_consume_df`：BOM 库存消耗明细。
- `udi.src_ipms_pro_bom_material_df`：物料集名称聚合。
- `udi.ods_chain_pro_dish_loss_record_df`：损耗率。
- `alg_prd.src_aidish_pro_dish_bom_df`：主菜品标识。

处理逻辑：按门店、菜品和物料展开 BOM 关系，保留库存单位用量最大的记录，聚合物料集名称，补充损耗率和主菜品标识。该表更偏维度查询和告警辅助，用于解释某门店菜品关联了哪些物料和物料集。

归因入口：菜品上下架告警、物料配置建议、主菜品判断和物料集信息异常时，优先查该任务。

### `dwd_dish_status_df.sql`

输出：`argo_2.dwd_dish_status_df`。

输入：

- `argo_2.dwd_bom_relate_view_df`：门店菜品 BOM 集。
- `udi.src_pos_pro_bom_material_pro_bom_stock_consume_df`：BOM 物料与菜品短编码。
- `cmdm.dim_itm_dish`：堂食菜品在售和删除状态。
- `argo_2.ads_yc_store_dish_df`：宴请菜品状态。
- `argo_2.src_takeaway_scm_pos_order_consume_di`、`udi.src_yx_dws_biz_item_status_f_di`：外卖菜品近 14 天消费和上架状态。
- `udi.ods_chain_scm_material_change_record_df`、`argo_2.ads_algo_open_store_type_df`、`argo_2.src_scm_material_configuration_item_df`：小料台或消耗品物料补充来源。

处理逻辑：从 BOM 关系展开门店物料和菜品短编码，再关联堂食、宴请、外卖三类菜品状态；未关联到状态时默认不是在售且视为删除。额外把近期有开货或新开货的小料台/消耗品物料补成一个默认在售菜品短编码，用于让无普通菜品销售来源的物料仍能进入状态判断。

归因入口：核查表提示菜品未售卖、菜品已上架但状态仍异常、外卖菜品未被纳入、小料台物料状态异常时，优先查该任务。

### `dwd_dish_data_aggregate_df.sql`

输出：`argo_2.dwd_dish_data_aggregate_df`。

输入：`argo_2.dwd_dish_status_df`、`argo_2.ads_algo_gyl_base_organization_day_df`。

处理逻辑：按门店物料聚合菜品状态。优先随机保留一个在售且未删除的菜品；如果没有有效在售菜品，则保留一个非在售或已删除菜品作为异常解释来源。最终把菜品短编码、在售状态和删除状态写成 JSON。

归因入口：策略输入宽表只需要判断物料是否存在有效菜品支撑时会消费该表。因为每个门店物料只保留一个菜品状态，不能把它当作完整菜品明细排查。

### `dwd_dishnew_bom_material_df.sql`

输出：`argo_2.dwd_dishnew_bom_material_df`。

输入：

- `argo_2.dwd_dish_new_final_df`：新品菜品识别和计算日志。
- `argo_2.dwd_bom_relate_view_df`、`udi.src_aidish_pro_bom_stock_consume_df`：新品菜品到物料的 BOM 关系。
- `argo_2.dwd_material_relate_priority_df`：物料订货优先级。
- `cmdm.dim_itm_dish`、`argo_2.ads_yc_store_dish_df`：菜品是否在售且未删除。

处理逻辑：把新品菜品按 BOM 映射到物料，只保留订货优先级最高的物料关系，并要求菜品处于在售且未删除状态。根据新品计算日志识别新品类型，输出门店物料粒度的新品物料记录。

归因入口：新品菜品没有推荐、新品无预测、新品物料映射缺失时，优先查新品菜品是否进入该任务、是否有 BOM、是否在售、是否命中优先级物料。

### 菜品预测转物料预测任务组

统一输出：`argo_2.dwd_forecast_dish_sale_data_df`，不同分支写入不同 `type` 分区。

公共输入：

- `argo_2.dwd_bom_relate_view_df` 或小时辅助 BOM 表：门店菜品 BOM 集。
- `udi.src_aidish_pro_bom_stock_consume_df`、`udi.src_ipms_pro_bom_material_df`：BOM 物料、口味物料集和库存单位用量。
- `udi.ods_chain_pro_dish_loss_record_df`：损耗率。
- `argo_2.dwd_material_relate_priority_df`：物料订货优先级。
- `argo_2.dwd_jxc_scm_material_unit_base_df`：库存单位到基本单位换算。
- `argo_2.ads_algo_gyl_base_organization_day_df`：门店新旧编码和 POS 编码映射。

公共处理逻辑：按菜品预测、BOM 用量、损耗率和单位换算，把菜品销售日预测汇总为门店物料销售日预测；只保留可关联 BOM、单位换算和订货优先级的记录。物料预测公式核心是“菜品预测量除以损耗折算系数，再乘以库存单位用量和单位换算比例”，最后按门店、物料、销售日和版本聚合。

分支任务：

| 代码文件 | 分区类型 | 主要输入预测 | 处理差异 | 归因关注点 |
| --- | --- | --- | --- | --- |
| `dwd_forecast_dish_sale_data_dish_df.sql` | `dish` | `alg_prd.ads_forecast_dish_sale_evaluation_di`、`alg_prd.dws_forecast_dish_sale_result_di` | 普通非锅底菜品，剔除锅底类、特定菜品和部分口味店；北京可口可乐、小菠菜存在额外放大系数；同时写入小时辅助表方便 case 查询 | 普通菜品预测是否转成物料预测、非锅底过滤、损耗率、优先级、单位换算、特殊物料系数 |
| `dwd_forecast_dish_sale_data_tak_df.sql` | `tak` | `alg_prd.dwd_takeaway_forecast_model_di`、`alg_prd.ods_takeaway_forecast_dish_di` | 外卖菜品预测，要求菜品在近 7 天外卖样本中出现，并限制为客户商品关系下可开货物料 | 外卖菜品无预测、外卖菜品未转物料、可开货关系过滤 |
| `dwd_forecast_dish_sale_data_pot_df.sql` | `pot` | `alg_prd.ads_forecast_dish_sale_evaluation_di`、`argo_2.dwd_pot_dish_month_ratio_df` | 锅底非口味物料，只看无口味 BOM 或使用原有物料的口味占比；口味占比汇总后乘 0.9，特定日期有额外系数 | 锅底非口味物料预测异常、口味占比过滤、原有物料和更换物料区分 |
| `dwd_forecast_dish_sale_data_pot_taste_df.sql` | `pot_taste` | `alg_prd.ads_forecast_dish_sale_evaluation_di`、`argo_2.dwd_pot_dish_month_ratio_df` | 锅底口味物料，只取有口味配置的 BOM；菜品预测乘口味占比后再转物料；特定物料有额外折减系数 | 口味物料预测异常、口味关联 ID、口味占比、特定物料折减 |
| `dwd_forecast_dish_sale_data_second_brand_df.sql` | `yq` | `argo_2.dwd_algo_sec_brand_dish_forecast_di` | 二品牌/宴请分支，只取指定品牌门店，按二品牌菜品预测转物料 | 宴请或二品牌菜品预测未转物料、品牌门店范围、BOM 物料匹配 |

### `ads_open_dish_off_di.sql`

输出：`alg_prd.ads_open_dish_off_di`。

输入：

- `argo_2.dwd_bom_relate_view_df`、`udi.src_aidish_pro_bom_stock_consume_df`、`udi.src_ipms_pro_bom_material_df`：菜品 BOM 与物料集信息。
- `alg_prd.src_jxc_scm_open_goods_shop_material_df`、`alg_prd.src_jxc_scm_open_goods_shop_category_df`、`alg_prd.src_jxc_scm_material_category_rel_df`：智能开货配置和物料分类。
- `udi.src_chain_scm_wf_off_shelf_df`、`udi.src_chain_scm_wf_off_shelf_shop_df`：菜品下架流程。
- `udi.src_chain_scm_wf_dish_shelf_shop_df_reminder`、`udi.src_chain_scm_wf_price_shelf_shop_df_reminder`、`udi.src_chain_scm_wf_largess_df` 等：菜品上架、价格上架和赠品流程。
- `alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf`、`udi.ods_supc_gyl_t_base_organization_hh_df`：蜀海客户商品可开货关系。
- `alg_prd.src_scm_material_configuration_item_df`、`alg_prd.src_feishu_not_open_mat_di`、`alg_prd.src_feishu_dish_must_di`：物料标签、不开货配置和必上菜品配置。
- `alg_prd.ads_algo_material_recommend_check_df`、`alg_prd.dwd_seal_stock_extract_check_df_transfer`：智能开货门店范围和近期核查结果。

处理逻辑：先分别处理下架和上架流程，关联 BOM 物料、物料集、智能开货配置、客户商品可开货、分类、直送可开货、最近开货和区域信息，写入临时旧分区。之后对同一门店菜品的上下架流程做时间冲突处理，只保留最新审核通过结果；最终生成物料处理状态，例如需要配置、已配置、建议配置、延迟处理、需关注分类、不可开、疑似非智能物料、不关注等。下架分支会补充关联上架菜品，避免下架菜品还有其他在售菜品时误判。

归因入口：菜品上下架告警多发或漏发、状态解释与运营认知不一致、上架后物料未配置、下架后仍提示配置、智能物料判断异常时，优先查该任务。重点核对流程时间、审核状态、上下架互斥、BOM 物料集、是否智能开货物料、客户商品可开货、黑名单、必上菜品和不开货配置。

### `ads_shop_material_list_di.sql`

输出：`alg_prd.ods_jxc_gyl_t_customer_product_rel_hf_list`、`alg_prd.ads_shop_material_list_di`。

输入：

- `alg_prd.ods_jxc_gyl_t_customer_product_rel_hf`：客户商品关系快照。
- `argo_2.ads_algo_gyl_base_organization_day_df`、`udi.ods_supc_gyl_t_base_organization_hh_df`：门店与客户编码。
- `alg_prd.src_jxc_scm_open_goods_shop_material_df`、`alg_prd.src_jxc_scm_open_goods_shop_category_df`、`alg_prd.src_jxc_scm_material_category_rel_df`：智能开货物料范围。
- `udi.ods_supc_gyl_t_hi_order_hh_df`、`udi.ods_supc_gyl_t_hi_order_item_hh_df`：近三日已开货门店。
- `argo_2.dwd_bom_relate_view_df`、`udi.src_aidish_pro_bom_stock_consume_df`、`cmdm.dim_itm_dish`、`argo_2.ads_yc_store_dish_df`：物料关联菜品清单。
- `alg_prd.src_scm_material_configuration_item_df`、`udi.ods_chain_scm_material_category_rel_df`、`udi.src_supply_td_shop_hf`：物料标签、分类和品牌。

处理逻辑：先沉淀当前可用客户商品关系快照，再找出相对上一分区新增的门店物料；关联 BOM 菜品清单、品牌、是否智能物料、是否消耗品、分类和近期开货门店；剔除飞书指定不关注物料，输出物料上架监控清单。

归因入口：蜀海物料上架监控、物料新增后是否需要配置智能开货、物料是否智能物料、分类缺失、已开货门店展示异常时，优先查该任务。

### 小料台 BOM 与菜品状态监控

本次全量代码快照已经包含以下两个任务，可作为对象级归因入口：

- `ads_algo_condiment_dish_sell_di.sql`：按门店区域 BOM、智能开货范围、菜品状态和物料关系生成小料台配方在售结果，同时保留回溯分区。
- `ads_ipms_pro_dish_diff_df.sql`：组合有效 BOM、近期真实开货和菜品状态，输出菜品由未售转在售等差异监控结果。

这两个任务属于监控和状态判断支线。只有对象值证明其结果被下游预测或推荐消费时，才能继续用于解释推荐异常。

## 上游输入

### 菜品和状态

菜品状态决定物料是否被认为有有效菜品支撑。普通菜品依赖上架流程和菜品主数据；外卖菜品、宴请菜品和直营菜品可能来自不同业务源，需要分别接入后再统一聚合。

主要来源：

- `dwd_dish_status_df`
- `dwd_dish_data_aggregate_df`
- `src_yx_dws_biz_item_status_f_di`
- `ads_yc_store_dish_df`
- `dim_itm_dish`
- `src_feishu_dwd_dish_new_df`
- `src_feishu_shop_dish_takedown_di`
- `src_feishu_shop_dish_low_takedown_di`
- `src_chain_scm_wf_dish_shelf_shop_df_reminder`
- `src_chain_scm_wf_off_shelf_shop_df`
- `src_chain_scm_wf_off_shelf_df`

关键口径：

- 菜品聚合按门店物料保留用于判断的菜品状态，优先保留在售且未删除的菜品。
- 如果物料没有在售且未删除的菜品，仍可能保留一个非在售或已删除菜品用于解释状态，但不能直接视为有效推荐来源。
- 菜品上下架流程需要处理同一菜品上架和下架流程的时间冲突，保留更新的流程结果。
- 流程状态为停止时，需要按业务含义反向理解：停止上架流程等同于下架，停止下架流程等同于上架。
- 套餐类菜品、测试菜品通常需要剔除，避免污染智能开货和告警。

### BOM 区域和 BOM 集

BOM 区域决定一个门店菜品使用哪套 BOM。通常会同时存在门店级、城市级和全国级配置，优先级从高到低为门店、城市、全国。

主要来源：

- `src_aidish_pro_bom_area_df`
- `src_aidish_pro_dish_bom_df`
- `src_pos_pro_bom_material_pro_bom_stock_consume_df`
- `src_aidish_pro_bom_stock_consume_df`
- `src_ipms_pro_bom_material_df`
- `dwd_bom_relate_view_df`

关键口径：

- 只取有效变更、未删除、业务渠道匹配的 BOM 区域关系。
- 门店级配置优先于城市级，城市级优先于全国级。
- BOM 升级后引入 BOM 类型和优先级，用于多套 BOM 选择。
- 测试菜品会被过滤，避免测试 BOM 进入推荐链路。
- 部分 BOM 白名单门店会使用升级后的通用选择逻辑，非白名单门店保留原有基础 BOM 逻辑。

### BOM 物料、用量和单位

BOM 物料关系决定菜品预测如何转换为物料需求。用量、损耗率、库存单位和基本单位转换错误，会直接导致物料预测偏高、偏低或为 0。

主要来源：

- `src_pos_pro_bom_material_pro_bom_stock_consume_df`
- `src_aidish_pro_bom_stock_consume_df`
- `src_jxc_scm_material_unit_conversion_df`
- `src_jxc_scm_unit_df`
- `dwd_jxc_scm_material_unit_base_df`
- `src_jxc_scm_material_group_relation_df`

关键口径：

- 菜品预测转物料预测时，需要关联 BOM 物料用量、损耗率、物料订货优先级和单位换算。
- 损耗率通常会折算到预测销量或物料需求中，损耗率缺失时会使用默认值。
- 同一菜品物料存在多条用量时，常按库存单位用量或优先级选择代表记录。
- 只有能关联到单位换算、且预测销量与用量计算结果有效的数据，才会进入物料预测。

### 门店物料和开货范围

BOM 关系本身不能保证物料进入智能开货，物料还必须在门店物料主数据和开货配置范围内。

主要来源：

- `dwd_jxc_store_material_base_df`
- `src_jxc_scm_open_goods_shop_material_df`
- `src_jxc_scm_open_goods_shop_category_df`
- `src_jxc_scm_material_category_rel_df`
- `ods_sealstock_gyl_t_customer_product_rel_hf`

关键口径：

- 物料可开货、分类、客户商品关系、黑名单和门店组织关系会影响 BOM 物料是否进入策略。
- 菜品上下架和物料上下架告警中，会用是否智能开货物料判断该菜品或物料是否需要运营关注。
- 物料主数据缺失时，即使有 BOM 和菜品预测，也可能无法进入策略输入宽表。

## 菜品预测转物料预测

菜品预测转物料预测按菜品类型拆分处理，最后统一写入物料预测结果。常见来源包括普通非锅底菜品、外卖菜品、锅底非口味物料、锅底口味物料。

通用处理步骤：

1. 取全门店或目标门店范围。
2. 分别关联门店级、城市级、全国级 BOM 区域。
3. 按门店、菜品和优先级选择最合适的 BOM。
4. 关联 BOM 物料用量、损耗率、物料订货优先级和单位换算。
5. 读取未来销售日的菜品销量预测。
6. 用菜品预测、BOM 用量、损耗率和单位换算汇总成门店物料预测。
7. 只保留可开货物料或有效计算结果。

分类型口径：

- 普通非锅底菜品：剔除锅底类和特殊排除菜品，按菜品预测和 BOM 用量汇总成物料预测。
- 外卖菜品：使用外卖预测和外卖样本来源，按外卖菜品对应 BOM 计算物料预测。
- 锅底非口味物料：使用锅底类菜品预测，并结合无口味锅底或原有物料占比。
- 锅底口味物料：使用口味锅底占比，把菜品预测拆分到口味物料。
- 小料台配方 BOM：普通菜品有上架流程，小料台配方可能没有上架流程，需要通过物料开货记录、理论库存或消耗品门店范围判断是否在售。

## 菜品状态聚合

菜品状态聚合用于回答“这个门店物料有没有有效菜品支撑”。它不是完整菜品清单，而是服务于物料状态判断的聚合结果。

关键口径：

- 聚合粒度是门店物料。
- 优先保留在售且未删除的菜品。
- 如果没有在售且未删除菜品，可保留非在售或删除菜品用于解释异常。
- 每个物料通常只保留一个用于判断的菜品状态，因此不能把该结果当作完整菜品明细。
- 调度时间存在固定时点，排查当天上下架时要注意数据分区和流程生效时间。

## BOM 选择和升级口径

基础 BOM 选择规则的目标是为每个门店菜品选出一个可用 BOM 集。升级后需要同时考虑 BOM 类型、BOM 优先级、物料标签、库存和替换物料集。

关键口径：

- 区域优先级：门店级高于城市级，城市级高于全国级。
- 多 BOM 场景：可按 BOM 类型、BOM 优先级和物料可用性选择。
- 特定物料标签可影响 BOM 选择，未标记物料和有库存物料在排序中有不同优先级。
- 库存判断会考虑替换物料集，不只看当前物料本身。
- 非通用特殊逻辑加工任务不一定完全适用基础 BOM 通用逻辑。

## 小料台和消耗品 BOM

小料台配方 BOM 与普通菜品不同，普通菜品通常通过门店上架判断在售，小料台配方可能没有完整上架流程，因此需要从使用行为和消耗品配置判断是否在售。

关键口径：

- 小料台菜品通过菜品子类型识别。
- 根据小料台菜品对应 BOM 确定物料集。
- 物料集内物料过去 30 天有开货记录，可视为该配方有门店使用。
- 若物料属于米面杂粮干货等特定分类且存在理论库存，也可视同有使用记录。
- 门店范围通常限定为配置了消耗品物料的门店。
- 小料台、消耗品推荐会结合盘点、收货、桌数、理论库存和营业额等特殊策略输入。

## 库存流水重构中的 BOM

BOM 不只影响未来预测，也影响历史库存流水和参考订货口径。基于 BOM 基础数据重构库存流水时，会用最新菜品 BOM、物料用量和损耗率重新还原历史菜品销售对应的物料消耗。

关键口径：

- 库存流水中的销售出库会按菜品销量还原到 BOM 物料消耗。
- 无替换物料集的物料直接按门店、物料和业务日期汇总。
- 有替换物料集的物料，需要区分完全替换、非完全替换、有共用菜和无共用菜。
- 非共用菜场景会把共用菜中的替换物料用量和损耗率按比例打平到替换物料。
- 该重构会影响高低峰日均销、昨日销量、近 30 日最大日销和推荐核查表中的销量类口径。

## 下游消费

### 策略输入宽表

策略输入宽表消费 BOM、菜品状态和菜品预测转物料结果，用于判断物料是否有有效菜品支撑、是否缺 BOM、是否菜品未售卖、是否新品无预测，以及物料预测是否可用于目标库存计算。

典型影响：

- 物料没有有效菜品支撑，可能进入无预测或特殊品类无预测解释。
- 菜品下架或未售卖，会导致核查表状态解释异常或推荐置零。
- BOM 缺失或用量缺失，会导致菜品预测无法转成物料预测。

### 订货策略

订货策略以策略输入宽表为核心输入。BOM 相关信息主要影响目标库存、预测、扣减来源、单位规格和特殊品类路由。

典型影响：

- 预测为 0 或缺失时，目标库存可能偏低或为 0。
- BOM 标准用量、损耗率或单位换算异常时，推荐量会被放大或压低。
- 小料台和消耗品会进入特殊策略，不一定沿普通菜品预测口径计算。

### 推荐核查表

推荐核查表展示推荐、库存、预测、在途、盘点、BOM、菜品状态、替换物料和状态解释。BOM 模块是多个状态解释的来源。

典型影响：

- 核查表出现菜品未售卖，优先检查菜品状态聚合和上下架流程。
- 核查表出现缺 BOM，优先检查门店菜品是否命中有效 BOM 区域和 BOM 物料明细。
- 核查表出现新品无预测，优先检查新品菜品是否进入菜品预测和菜品转物料链路。
- 核查表出现特殊品类无预测，需同时检查 BOM 菜品来源和特殊品类输入是否覆盖。

### 监控告警与指标

监控告警会消费菜品上下架、物料上下架、BOM 关系、开货物料、核查表和门店任务等信息，用于发现菜品状态变更和物料配置异常。

典型影响：

- 菜品未售变在售，会检查该菜品是否关联智能开货物料和 BOM 用量。
- 物料上架监控会检查是否已配置 BOM、是否智能物料、是否已有开货门店和分类信息。
- 上下架报警周期、流程生效时间和调度时间会影响当天告警是否出现。

## 表 Schema 参考

本小节只引用 `knowledge/table_schema/` 中已经沉淀的表结构文档，用于 case 排查时快速确认字段、分区和来源任务。

| 范围 | 任务文件 | 表 | Schema 文档 |
| --- | --- | --- | --- |
| 首轮入口 | `dwd_bom_relate_view_df.sql` | `dwd_bom_relate_view_df` | `knowledge/table_schema/argo_2.dwd_bom_relate_view_df.md` |
| 首轮入口 | `dwd_dish_status_df.sql` | `dwd_dish_status_df` | `knowledge/table_schema/argo_2.dwd_dish_status_df.md` |
| 首轮入口 | `dwd_dish_data_aggregate_df.sql` | `dwd_dish_data_aggregate_df` | `knowledge/table_schema/argo_2.dwd_dish_data_aggregate_df.md` |
| 核心产出 | `dwd_dishnew_bom_material_df.sql` | `dwd_dishnew_bom_material_df` | `knowledge/table_schema/argo_2.dwd_dishnew_bom_material_df.md` |
| 核心产出 | `dwd_jxc_bom_base_data_df.sql` | `dwd_jxc_bom_base_data_df` | `knowledge/table_schema/argo_2.dwd_jxc_bom_base_data_df.md` |
| 核心产出 | `dim_jxc_bom_base_df.sql` | `dim_jxc_bom_base_df` | `knowledge/table_schema/argo_2.dim_jxc_bom_base_df.md` |
| 直接上游 | `src_feishu_bom_store_df.py` | `src_feishu_bom_store_df` | `knowledge/table_schema/argo_2.src_feishu_bom_store_df.md` |

## 排查入口索引

| 现象 | 优先检查 | 继续下钻方向 |
| --- | --- | --- |
| 物料推荐为 0，核查表提示菜品未售卖 | 菜品状态聚合、菜品上下架流程、菜品是否在售且未删除 | 菜品状态表、上下架流程表、策略输入宽表 |
| 物料提示缺 BOM | 门店菜品是否命中 BOM 区域、BOM 集是否有效、BOM 物料是否存在 | `dwd_bom_relate_view_df`、BOM 物料明细、菜品主数据 |
| 新品菜品无预测 | 新品菜品是否进入菜品预测、是否能通过 BOM 转物料 | 菜品预测、菜品转物料任务、策略输入宽表 |
| 外卖菜品没有带出物料预测 | 外卖样本来源、外卖菜品 BOM、外卖预测和单位换算 | 外卖菜品转物料任务、外卖预测源 |
| 锅底或口味物料预测异常 | 锅底类型、口味占比、是否有口味 BOM、物料优先级 | 锅底菜品转物料任务、口味销量表 |
| 小料台菜品没有在售或没有推荐 | 小料台子类型、物料集开货记录、理论库存、消耗品门店范围 | 小料台在售判断、消耗品策略、理论库存 |
| 推荐量明显偏高或偏低 | BOM 用量、损耗率、单位换算、替换物料集 | BOM 基础数据、单位码表、库存与在途模块 |
| 菜品上下架告警异常 | 报警周期、流程生效时间、上架下架冲突处理、套餐和测试菜品过滤 | 上下架源表、告警任务、监控告警模块 |
| 核查表状态和后端展示不一致 | 核查表中的菜品/BOM 状态、后端字段映射 | 推荐核查表、后端推送与字段映射模块 |

## 代表代码

- `knowledge/code/src_feishu_bom_store_df.py`
- `knowledge/code/dwd_bom_relate_view_df.sql`
- `knowledge/code/dwd_dish_status_df.sql`
- `knowledge/code/dwd_dish_data_aggregate_df.sql`
- `knowledge/code/dwd_dishnew_bom_material_df.sql`
- `knowledge/code/dwd_jxc_bom_base_data_df.sql`
- `knowledge/code/dim_jxc_bom_base_df.sql`
- `knowledge/code/dwd_forecast_dish_sale_data_dish_df.sql`
- `knowledge/code/dwd_forecast_dish_sale_data_tak_df.sql`
- `knowledge/code/dwd_forecast_dish_sale_data_pot_df.sql`
- `knowledge/code/dwd_forecast_dish_sale_data_pot_taste_df.sql`
- `knowledge/code/dwd_forecast_dish_sale_data_second_brand_df.sql`
- `knowledge/code/ads_open_dish_off_di.sql`
- `knowledge/code/ads_shop_material_list_di.sql`
- `knowledge/code/ads_algo_material_avg_dailysales_fix_df.sql`
- `knowledge/code/dws_chain_scm_material_change_record_df.sql`
- `knowledge/code/ads_algo_material_recommend_check_df.sql`

## RAG 关键词

BOM、菜品 BOM、BOM 区域、BOM 集、BOM 用量、BOM 损耗率、BOM 优先级、门店级 BOM、城市级 BOM、全国级 BOM、菜品物料映射、菜品转物料、菜品预测转物料预测、物料预测、菜品在售、菜品下架、菜品上架、菜品删除、菜品未售卖、缺 BOM、新品无预测、特殊品类无预测、外卖菜品、宴请菜品、直营菜品、锅底物料、锅底口味物料、非锅底菜品、小料台 BOM、小料台在售、消耗品物料、物料开货记录、替换物料集、库存单位用量、标准用量、损耗率、单位换算、门店物料主数据、策略输入宽表、推荐核查表、上下架告警、物料上下架、智能开货物料、dwd_bom_relate_view_df、dwd_dish_status_df、dwd_dish_data_aggregate_df、dwd_forecast_dish_sale_data_df、ads_open_dish_off_di、ads_shop_material_list_di。
