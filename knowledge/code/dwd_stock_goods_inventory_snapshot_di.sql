--odps sql 
--********************************************************************--
--create time:2025-10-13 17:15:32
--********************************************************************--

CREATE TABLE IF NOT EXISTS argo_2.dwd_stock_goods_inventory_snapshot_di(
    store_code STRING comment '门店编码',
	material_code STRING comment '物料编码',
	surplus_available_stock DOUBLE COMMENT '剩余库存',
	available_stock DOUBLE comment '剩余可用库存',
	`source` STRING COMMENT '来源',
	change_time DATETIME COMMENT '变更时间',
	material_unit_code STRING COMMENT '物料单位编码',
	pos_store_id STRING COMMENT 'pos门店id',
	material_name STRING COMMENT '物料名称',
	material_unit_name STRING COMMENT '物料单位名称'
)
COMMENT '库存快照表'
PARTITIONED BY
(
  ds string comment '日期'
)
LIFECYCLE 60;

with table1 as (
    SELECT
        shop_id,
        shop_code,
        material_code,
        material_name,
        material_unit,
        material_unit_code,
        change_time,
        surplus_available_stock,
        refund_lock_inventory,
        seal_order_lock_inventory,
        ROW_NUMBER() OVER (PARTITION BY shop_id,material_code ORDER BY id DESC) AS rn
    FROM udi.src_chain_scm_material_change_record_hi
    WHERE ds = ${bizdate} and   -- 等于业务日期，其实是最新数据
        create_time< TO_DATE(${todayhh}, 'yyyymmddhh')  -- 必须小于小时快照
        ORDER BY id DESC 
)
select * from table1 where shop_id = 'EF34CB0078000000C00000000014B02D'
    and material_code = '4027761';
,
table2 as (
    SELECT shop_code,shop_id,material_code,surplus_available_stock,refund_lock_inventory, 
        seal_order_lock_inventory,change_time,material_unit_code,material_name,material_unit
    from table1 
    where rn=1
),
table3 as (
    select * 
    from argo_2.src_seal_stock_scm_inventory_day_di 
    WHERE ds=${today}
)

insert overwrite table argo_2.dwd_stock_goods_inventory_snapshot_di PARTITION (ds = ${todayhh})
select shop_code,material_code,surplus_available_stock,
    round((surplus_available_stock - nvl(seal_order_lock_inventory, 0) -nvl(refund_lock_inventory, 0)),3) as available_stock,
    'change_recode' as source,change_time,material_unit_code,shop_id,material_name,material_unit 
from table2
union 
select shop_code,material_code,surplus_available_stock,available_stock,'inventory' as source,
    update_time as change_time,material_unit_code,shop_id,  material_name,material_unit 
from table3 a 
WHERE not EXISTS (
    SELECT 1 from table2 b where a.shop_id=b.shop_id and a.material_code=b.material_code
);
