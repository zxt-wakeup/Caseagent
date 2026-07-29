--@exclude_input=argo_2.src_seal_stock_scm_inventory_day_hf
--@exclude_input=udi.src_chain_scm_material_change_record_hi

SET odps.sql.bigquery.compatible=true;

WITH inventory AS (
    SELECT shop_id, shop_name, material_code, material_name, material_unit_code, material_unit,
        available_stock,
        create_time,
        update_time
    FROM argo_2.src_seal_stock_scm_inventory_day_hf
    WHERE ds = CONCAT('${today}', '10')
    AND available_stock < 0
    AND update_time >= DATEADD(DATEADD(DATETRUNC(TO_DATE('${today}', 'yyyymmdd'), 'dd'), 10, 'hh'), -1, 'dd')
    AND update_time < DATEADD(DATETRUNC(TO_DATE('${today}', 'yyyymmdd'), 'dd'), 10, 'hh')
),

inv_key AS (
    SELECT
        shop_id,
        CAST(material_code AS STRING) AS material_code_s,
        MAX(update_time) AS snapshot_time
    FROM inventory
    GROUP BY shop_id, CAST(material_code AS STRING)
),

material_dim AS (
    SELECT
        pos_store_id,
        CAST(material_code AS STRING) AS material_code_s,
        parent_category_name,
        category_name,
        is_open_material,
        direct_delivery_open_status,
        if_open,
        recent_ship_num,
        recent_delivery_date
    FROM argo_2.dim_jxc_store_material_base_df
    WHERE ds = MAX_PT('argo_2.dim_jxc_store_material_base_df')
),

change_base AS (
    SELECT /*+ MAPJOIN(k) */
        b.id,
        b.shop_id,
        b.shop_name,
        b.shop_code,
        b.material_code,
        b.material_name,
        b.material_unit,
        b.material_unit_code,
        b.change_amount,
        b.old_amount,
        b.new_amount,
        b.change_type,
        b.change_type_name,
        b.change_time,
        b.extend_item_id,
        b.platform,
        b.create_time,
        b.update_time,
        b.etl_flag,
        b.etl_date,
        b.etl_time,
        b.dish_info,
        b.dish_num,
        b.surplus_available_stock,
        b.refund_lock_inventory,
        b.seal_order_lock_inventory,
        b.dish_id,
        b.dish_bom_detail_id,
        b.busi_date,
        b.bill_no,
        b.ds,
        CAST(b.material_code AS STRING) AS material_code_s
    FROM udi.src_chain_scm_material_change_record_hi b
    JOIN inv_key k
      ON b.shop_id = k.shop_id
     AND CAST(b.material_code AS STRING) = k.material_code_s
     AND b.change_time <= k.snapshot_time
    WHERE b.ds >= TO_CHAR(DATE_ADD(TO_DATE('${bizdate}', 'yyyymmdd'), -120), 'yyyymmdd')
),

change_narrow AS (
    SELECT
        id,
        shop_id,
        material_code_s,
        change_time,
        create_time,
        surplus_available_stock
    FROM change_base
),

change_with_prev AS (
    SELECT
        c.*,
        LAG(c.surplus_available_stock) OVER (
            PARTITION BY c.shop_id, c.material_code_s
            ORDER BY c.change_time ASC, c.create_time ASC, c.id ASC
        ) AS prev_surplus_available_stock
    FROM change_narrow c
),

latest_cross AS (
    SELECT
        t.id,
        t.shop_id,
        t.material_code_s,
        t.prev_surplus_available_stock
    FROM (
        SELECT
            c.*,
            ROW_NUMBER() OVER (
                PARTITION BY c.shop_id, c.material_code_s
                ORDER BY c.change_time DESC, c.create_time DESC, c.id DESC
            ) AS rn
        FROM change_with_prev c
        WHERE c.prev_surplus_available_stock >= 0
          AND c.surplus_available_stock < 0
    ) t
    WHERE t.rn = 1
),

first_negative_json AS (
    SELECT
        l.shop_id,
        l.material_code_s,
        TO_JSON(
            NAMED_STRUCT(
                'id', cb.id,
                'shop_id', cb.shop_id,
                'shop_name', cb.shop_name,
                'shop_code', cb.shop_code,
                'material_code', cb.material_code,
                'material_name', cb.material_name,
                'material_unit', cb.material_unit,
                'material_unit_code', cb.material_unit_code,
                'change_amount', cb.change_amount,
                'old_amount', cb.old_amount,
                'new_amount', cb.new_amount,
                'change_type', cb.change_type,
                'change_type_name', cb.change_type_name,
                'change_time', cb.change_time,
                'extend_item_id', cb.extend_item_id,
                'platform', cb.platform,
                'create_time', cb.create_time,
                'update_time', cb.update_time,
                'etl_flag', cb.etl_flag,
                'etl_date', cb.etl_date,
                'etl_time', cb.etl_time,
                'dish_info', cb.dish_info,
                'dish_num', cb.dish_num,
                'surplus_available_stock', cb.surplus_available_stock,
                'refund_lock_inventory', cb.refund_lock_inventory,
                'seal_order_lock_inventory', cb.seal_order_lock_inventory,
                'dish_id', cb.dish_id,
                'dish_bom_detail_id', cb.dish_bom_detail_id,
                'busi_date', cb.busi_date,
                'bill_no', cb.bill_no,
                'ds', cb.ds,
                'prev_surplus_available_stock', l.prev_surplus_available_stock
            )
        ) AS first_negative_deduction_record
    FROM latest_cross l
    JOIN change_base cb
      ON cb.id = l.id
     AND cb.shop_id = l.shop_id
     AND cb.material_code_s = l.material_code_s
)

INSERT OVERWRITE TABLE argo_2.dwd_jxc_negative_inventory_di PARTITION (ds = '${today}')
SELECT
    i.shop_id,
    i.shop_name,
    i.material_code,
    i.material_name,
    d.parent_category_name,
    d.category_name,
    d.is_open_material,
    d.direct_delivery_open_status,
    d.if_open,
    d.recent_ship_num,
    d.recent_delivery_date,
    i.material_unit_code,
    i.material_unit,
    i.available_stock,
    i.create_time,
    i.update_time,
    GETDATE() AS alarm_time,
    j.first_negative_deduction_record
FROM inventory i
LEFT JOIN material_dim d
  ON i.shop_id = d.pos_store_id
 AND CAST(i.material_code AS STRING) = d.material_code_s
LEFT JOIN first_negative_json j
  ON i.shop_id = j.shop_id
  AND CAST(i.material_code AS STRING) = j.material_code_s;


-- SELECT * FROM  argo_2.dwd_jxc_negative_inventory_di 
-- WHERE ds=MAX_PT('argo_2.dwd_jxc_negative_inventory_di')

-- DROP TABLE dwd_jxc_negative_inventory_di;
-- CREATE TABLE IF NOT EXISTS dwd_jxc_negative_inventory_di(
-- 	shop_id STRING COMMENT '门店ID',
-- 	 shop_name STRING COMMENT '门店名称',
-- 	 material_code STRING COMMENT '物料编码',
-- 	 material_name STRING COMMENT '物料名称',
-- 	 parent_category_name STRING COMMENT '一级类目名称',
-- 	 category_name STRING COMMENT '二级类目名称',
-- 	 is_open_material STRING COMMENT '蜀海当前是否可开货',
-- 	 direct_delivery_open_status STRING COMMENT '直送当前是否可开货',
-- 	 if_open STRING COMMENT '是否智能开货物料',
-- 	 recent_ship_num DOUBLE COMMENT '最近一次开货的交货日期对应的订单数量',
-- 	 recent_delivery_date STRING COMMENT '最近一次开货的交货日期',
-- 	 material_unit_code STRING COMMENT '物料单位编码',
-- 	 material_unit STRING COMMENT '物料单位',
-- 	 available_stock DOUBLE COMMENT '告警时点可用库存',
-- 	 create_time DATETIME COMMENT '库存快照创建时间',
-- 	 update_time DATETIME COMMENT '库存快照更新时间',
-- 	 alarm_time DATETIME COMMENT '告警时间',
-- 	 first_negative_deduction_record STRING COMMENT '导致库存首次由非负变负的扣减流水 JSON'
-- ) 
-- PARTITIONED BY (ds STRING COMMENT '业务日期分区') STORED AS aliorc 
-- TBLPROPERTIES ('comment'='负库存告警结果表');