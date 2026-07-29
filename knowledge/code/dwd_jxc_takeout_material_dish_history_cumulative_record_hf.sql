--@exclude_input=udi.src_chain_scm_material_change_record_hi
--@exclude_input=argo_2.src_argo_mid_store_df
--odps sql 
--********************************************************************--
--创建时间:2026-05-22 19:59:45
--创建者:张文修-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

-- DROP TABLE IF EXISTS argo_2_dev.dwd_jxc_takeout_material_dish_history_cumulative_record_hf;

-- CREATE TABLE IF NOT EXISTS argo_2_dev.dwd_jxc_takeout_material_dish_history_cumulative_record_hf (
--     id                    BIGINT COMMENT '库存流水ID',
--     shop_id               STRING COMMENT '门店ID',
--     shop_name             STRING COMMENT '门店名称',
--     shop_code             STRING COMMENT '门店编码',
--     material_code         STRING COMMENT '物料编码',
--     material_name         STRING COMMENT '物料名称',
--     material_unit         STRING COMMENT '物料单位',
--     material_unit_code    STRING COMMENT '物料单位编码',
--     change_type           STRING COMMENT '变更类型',
--     change_type_name      STRING COMMENT '变更类型名称',
--     change_amount         DOUBLE COMMENT '变更数量',
--     change_time           DATETIME COMMENT '变更时间',
--     create_time           DATETIME COMMENT '创建时间',
--     update_time           DATETIME COMMENT '变更时间',
--     platform              STRING COMMENT '单据平台',
--     dish_info             STRING COMMENT '菜品规格及信息',
--     dish_num              DOUBLE COMMENT '菜品数量',
--     dish_id               STRING COMMENT '中台使用；pro_dish_list_detail表中的dish_id',
--     dish_bom_detail_id    STRING COMMENT 'bom物料详情的主键id',
--     busi_date             STRING COMMENT '业务日期'
-- )
-- COMMENT '昨日当前小时外卖订单累计销售出库物料菜品记录'
-- PARTITIONED BY (ds STRING COMMENT '小时分区，yyyymmddhh');


WITH store AS (
    SELECT DISTINCT
        store_name
    FROM argo_2.src_argo_mid_store_df 
    WHERE ds = MAX_PT('argo_2.src_argo_mid_store_df')
)

,change_record_raw AS (
    SELECT
        a.id,
        a.shop_id,
        a.shop_name,
        a.shop_code,
        a.material_code,
        a.material_name,
        a.material_unit,
        a.material_unit_code,
        a.change_type,
        a.change_type_name,
        a.change_amount,
        a.change_time, 
        a.create_time,
        a.update_time,
        a.platform,
        a.dish_info,
        NVL(CAST(a.dish_num AS DOUBLE), 0) AS dish_num,
        a.dish_id,
        a.dish_bom_detail_id,
        a.busi_date,
        ROW_NUMBER() OVER (PARTITION BY a.id ORDER BY a.ds DESC, a.update_time DESC, a.create_time DESC) AS rn    
    FROM udi.src_chain_scm_material_change_record_hi  a -- 海豹库存扣减记录日增量表
    INNER JOIN store b
        ON a.shop_name = b.store_name
    WHERE a.ds <= '${bizdate}'
    and a.ds >= TO_CHAR(DATEADD(TO_DATE('${bizdate}', 'yyyymmdd'), -1, 'dd'), 'yyyymmdd')
    AND a.create_time >= CONCAT(TO_CHAR(TO_DATE('${bizdate}', 'yyyymmdd'), 'yyyy-mm-dd'), ' ', LPAD(CAST(${hour} AS STRING), 2, '0'),':00:00')    
    AND a.create_time < CONCAT(TO_CHAR(TO_DATE('${today}', 'yyyymmdd'), 'yyyy-mm-dd'), ' 08:00:00')
    AND a.change_type = 'REDUCE_SALE'
    AND a.platform in ('美团','饿了么','京东秒送')
    AND a.dish_bom_detail_id IS NOT NULL 
),

change_record AS (
    SELECT
        id,
        shop_id,
        shop_name,
        shop_code,
        material_code,
        material_name,
        material_unit,
        material_unit_code,        
        change_type,
        change_type_name,
        change_amount,
        change_time, 
        create_time,
        update_time,
        platform,
        dish_info,
        dish_num,
        dish_id,
        dish_bom_detail_id,
        busi_date
    FROM change_record_raw
    WHERE rn = 1           -- 重复记录，按流水ID保留最新分区数据
)

INSERT OVERWRITE TABLE argo_2.dwd_jxc_takeout_material_dish_history_cumulative_record_hf PARTITION(ds='${bizdatehh}')
SELECT
    id,
    shop_id,
    shop_name,
    shop_code,
    material_code,
    material_name,
    material_unit,
    material_unit_code,
    change_type,
    change_type_name,
    change_amount,
    change_time,
    create_time,
    update_time,
    platform,
    dish_info,
    dish_num,
    dish_id,
    dish_bom_detail_id,
    busi_date
FROM change_record
; 
