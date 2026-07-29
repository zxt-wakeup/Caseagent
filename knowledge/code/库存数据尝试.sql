SELECT 
        c.sap_code          -- sap门店编码
        ,c.short_name       -- 门店简称
        ,a.customer_code    -- 客户编码
        ,b.sap_product_code -- 物料编码
        ,a.delivery_date    -- 交货日期
        ,b.real_ship_num    -- 实发数量
        ,b.unit_no          -- 物料开货单位编码
        ,b.create_time
        ,a.duration_days
    FROM (
        SELECT  
            order_code      -- 订单编码
            ,customer_code  -- 顾客编码
            ,delivery_date  -- 交货日期
            ,(unix_timestamp(delivery_date) - unix_timestamp(create_time)) / 86400 AS duration_days

        FROM udi.ods_supc_gyl_t_hi_order_hh_df 
        WHERE ds=${today}
        AND hh=${hour}
        AND order_status = 'process'   
        -- AND delivery_date >= TO_DATE(${today},'yyyymmdd') 
        -- AND delivery_date < DATEADD(TO_DATE(${today},'yyyymmdd'),2,'dd')
        ) a 
    INNER JOIN (
        SELECT  
            order_code          -- 订单编码
            ,sap_product_code   -- 物料编码
            ,item_status        -- 物料状态
            ,nvl(real_ship_num,order_num) as real_ship_num  -- 实收数量
            ,unit_no            -- 物料开货单位编码
            ,create_time
        FROM  udi.ods_supc_gyl_t_hi_order_item_hh_df 
        WHERE  ds=${today}
        AND hh=${hour}
        AND item_status IN ('ready','delivery','init')  -- 备货中、配送中、待处理
        ) b 
    ON a.order_code = b.order_code
    INNER JOIN (
        SELECT  
            code            -- 顾客编码
            ,sap_code       -- sap门店编码
            ,short_name     -- 门店简称
            ,level          -- 门店级别
        FROM  udi.ods_supc_gyl_t_base_organization_hh_df 
        WHERE  ds=${today}
        AND hh=${hour}
        ) c 
    ON a.customer_code = c.code;

---- 
SELECT
  id,
  receive_bill_id,
  open_bill_id,
  order_item_id,
  open_bill_status,
  next_person,
  open_bill_date,
  material_name,
  product_name_simple,
  material_id,
  specific_type,
  specific_type_cpde,
  unit_type,
  unit_type_code,
  order_num,
  deliver_num,
  submit_deliver_num,
  deviation_limit,
  receive_num,
  manufacture_date,
  batch_num,
  remark,
  abnormal_cause,
  abnormal_cause_image,
  rough_weight,
  net_weight,
  sweetness,
  pesticide_residues,
  receive_user,
  receive_time,
  pic_path,
  repeat_weight,
  receiving_status,
  sign_result,
  is_del,
  create_time,
  update_time,
  quality_check_pic,
  repeat_weight_pic,
  edit_status,
  seal_no,
  order_type,
  sign_status,
  contract_id,
  consignment_order_id,
  consignment_order_item_status,
  consignment_order_status,
  sku_id,
  cooperate_business_name,
  cooperate_business_id,
  cooperate_business_type,
  first_warn_time,
  exist_deliver_num_status,
  synchronization_shu_hai_status,
  warn_times,
  quality_check_num,
  quality_check_unqualified_num,
  manufacture_date_flag,
  submit_manufacture_date,
  quality_check_flag,
  repeat_weight_flag,
  sweetness_flag,
  mul_product_date,
  ds
 FROM udi.src_chain_scm_receive_bill_detail_usefor_inventory_hf
 WHERE ds = '2025020516' and receiving_status=1;

 --- step1 生成库存数据
 drop table if EXISTS hzy_virtual_inventory_0205;
 create table if NOT EXISTS  hzy_virtual_inventory_0205 as 
 with table1 as (
 SELECT
  id,
  shop_id,
  shop_name,
  shop_code,
  material_code,
  material_name,
  material_unit,
  material_unit_code,
  change_amount,
  old_amount,
  new_amount,
  change_type,
  change_type_name,
  change_time,
  extend_item_id,
  platform,
  create_time,
  update_time,
  etl_flag,
  etl_date,
  etl_time,
  dish_info,
  dish_num,
  surplus_available_stock,
  refund_lock_inventory,
  seal_order_lock_inventory,
  dish_id,
  dish_bom_detail_id,
  ds,
   ROW_NUMBER() OVER (PARTITION BY shop_id,material_code ORDER BY id DESC) AS rn
 FROM udi.src_chain_scm_material_change_record_hi
 WHERE ds = '20250204' and 
    create_time< (select cast(concat(substr(max(change_time),1,14),'00:00') as datetime) from udi.src_chain_scm_material_change_record_hi WHERE ds = '20250204')
    ORDER BY id DESC ),
table2 as (
        SELECT shop_code,material_code,surplus_available_stock,change_time from table1 where rn=1
    ),
table3 as (
    select * from alg_prd.src_seal_stock_scm_inventory_hour_df WHERE ds=CONCAT(${today} ,'08')
),
table4 as (
    select shop_code,material_code,surplus_available_stock,'change_recode' as source,change_time from table2
    union 
    select shop_code,material_code,surplus_available_stock,'inventory' as source,update_time as change_time from table3 a WHERE 
          not EXISTS (SELECT 1 from table2 b where a.shop_code=b.shop_code and a.material_code=b.material_code)
)
select * from table4
;
SELECT * from hzy_virtual_inventory_0205 ORDER BY change_time DESC;

---- step2 生成在途数据

---- 
drop table if EXISTS hzy_linshi_trans_0210;
create table hzy_linshi_trans_0210 as 
with table1 as (
SELECT  a.create_time,
        b.create_time as create_time2,
        c.sap_code          -- sap门店编码
        ,c.short_name       -- 门店简称
        ,a.customer_code    -- 客户编码
        ,b.sap_product_code -- 物料编码
        ,a.delivery_date    -- 交货日期
        ,b.real_ship_num    -- 实发数量
        ,b.unit_no          -- 物料开货单位编码
        ,ce.receive_time    -- 收货时间
        ,ce.receiving_status
        ,if(ce.open_bill_id is not null,1,0) as 是否关联上
        ,a.order_status
        ,b.item_status
        ,b.order_code
        ,b.id
        ,(
		CASE 
			WHEN ce.receiving_status = 1 THEN 1 
			WHEN a.order_storage_type = "FRCKH-ZGKC" AND ce.open_bill_status = "receipt" THEN 1
			WHEN a.order_storage_type <> "FRCKH-ZGKC" AND ce.consignment_order_item_status = "SIGN" THEN 1
			ELSE 0 END
	) as receiving_status_new --  = 1签收，0未签收
    ,a.order_storage_type
    ,ce.open_bill_status
    ,ce.consignment_order_item_status
    FROM (
        SELECT  
            order_code      -- 订单编码
            ,customer_code  -- 顾客编码
            ,delivery_date  -- 交货日期
            ,order_status
            ,order_storage_type
            ,create_time
        FROM udi.ods_supc_gyl_t_hi_order_hh_df 
        WHERE ds=${today}
        AND hh=${hour}
        -- AND order_status = 'process'   
        -- AND delivery_date >= TO_DATE(${today},'yyyymmdd') 
        -- AND delivery_date < DATEADD(TO_DATE(${today},'yyyymmdd'),2,'dd')
        ) a 
    INNER JOIN (
        SELECT
             id  
            ,order_code          -- 订单编码
            ,sap_product_code   -- 物料编码
            ,item_status        -- 物料状态
            ,nvl(real_ship_num,order_num) as real_ship_num  -- 实收数量
            ,unit_no            -- 物料开货单位编码
            ,line_no
            ,create_time
        FROM  udi.ods_supc_gyl_t_hi_order_item_hh_df 
        WHERE  ds=${today}
        AND hh=${hour}
        -- AND item_status IN ('ready','delivery','init')  -- 备货中、配送中、待处理
        ) b 
    ON a.order_code = b.order_code
    INNER JOIN (
        SELECT  
            code            -- 顾客编码
            ,sap_code       -- sap门店编码
            ,short_name     -- 门店简称
            ,level          -- 门店级别
        FROM  udi.ods_supc_gyl_t_base_organization_hh_df 
        WHERE  ds=${today}
        AND hh=${hour}
        ) c 
    ON a.customer_code = c.code
    left JOIN (
        select id,order_item_id,open_bill_id,receiving_status,receive_time,material_id,line_no,open_bill_status
                ,consignment_order_item_status
        from udi.ods_chain_scm_receive_bill_detail_used_inventory_hf 
        where ds=${today} AND hh=${hour}
    ) ce
    ON b.order_code = ce.open_bill_id 
	AND b.sap_product_code = ce.material_id 
    AND ( CASE WHEN ce.line_no IS NOT NULL THEN ce.line_no = b.line_no ELSE 1 = 1 END )
    where a.order_storage_type NOT IN ("FRCKH-NDZZHKH","FRCKH-DZZHKH") -- 非大宗杂货订单
        and ce.open_bill_status NOT IN ("cancel","reject") -- 直送收货单不等于取消
        and ce.consignment_order_item_status NOT IN ("CANCEL") -- 非直送收货单不等于取消
    
    )

-- select 是否关联上,count(1) from table1 GROUP BY 是否关联上;
select * from table1; -- 此处的todayhh 是执行时间的要注意！！！
---
-- SELECT
--   create_time
--  FROM udi.ods_supc_gyl_t_hi_order_hh_df
--  WHERE ds = '20250210' 
--  AND hh = '11' ORDER BY create_time DESC;
---
SELECT * from hzy_linshi_trans_0210 ORDER BY create_time DESC;

SELECT 是否关联上,receiving_status_new,COUNT(1) from hzy_linshi_trans_0210 GROUP BY 是否关联上,receiving_status_new;
---

SELECT * from hzy_linshi_trans_0210 where create_time<=TO_DATE(${todayhh}, 'yyyymmddhh') ---创建时间大于当前点的不管
        and (receiving_status_new=0 
                or 是否关联上=0 
                or (receiving_status_new=1 and receive_time>TO_DATE(${todayhh}, 'yyyymmddhh') and receive_time is not null)) --- 签收时间大于当前点的 当作在途
 ORDER BY create_time DESC;
---
select cast(concat(substr(max(change_time),1,14),'00:00') as datetime);
---
set odps.sql.hive.compatible=true;
select TO_DATE(
CONCAT(
                SUBSTR(${today}, 1, 4), '-',  -- 年份部分
                SUBSTR(${today}, 5, 2), '-',  -- 月份部分
                SUBSTR(${today}, 7, 2)        -- 日期部分
    ,' ', CASE when ${hh}<10 then CONCAT('0',${hh}) ELSE ${hh} end,':00:00'));
---
SELECT TO_DATE(${todayhh}, 'yyyymmddhh');
--- 
 SELECT 
    from_unixtime(unix_timestamp(change_time, 'yyyy-MM-dd HH:mm:ss'), 'yyyyMMddHH') AS formatted_datetime
 FROM udi.src_chain_scm_material_change_record_hi
 WHERE ds = '20250204';

 --- 
 SELECT cast(concat(substr(create_time,1,14),'00:00') as datetime)
 from udi.src_chain_scm_material_change_record_hi
 WHERE ds = '20250112' limit 10;
 ---- 


 ---
 SELECT
	a.order_code,a.sap_product_code,a.gaia_product_code,a.line_no,
	d.open_bill_id,d.material_id,d.sku_id,d.line_no,a.create_time,a.last_modifier_time ,a.delivery_type ,
                   a.real_ship_num,a.item_status,a.arrival_period,d.receiving_status,d.receive_time
FROM
        (
            select * FROM  udi.ods_supc_gyl_t_hi_order_item_hh_df 
            WHERE  ds=${today}
            AND hh=${hour}) a

        INNER JOIN (
                SELECT  
                    *
                FROM udi.ods_supc_gyl_t_hi_order_hh_df 
                WHERE ds=${today}
                AND hh=${hour}
                -- AND order_status = 'process'   
                -- AND delivery_date >= TO_DATE(${today},'yyyymmdd') 
                -- AND delivery_date < DATEADD(TO_DATE(${today},'yyyymmdd'),2,'dd')
        ) b on a.order_code = b.order_code
        LEFT JOIN 
                (
                select *
                from udi_dev.src_chain_scm_receive_bill_detail_usefor_inventory_hf where ds = ${todayhh}
            ) d 
    ON a.order_code = d.open_bill_id 
        AND a.sap_product_code = d.material_id 
        AND ( CASE WHEN d.line_no IS NOT NULL THEN d.line_no = a.line_no ELSE 1 = 1 END ) 
WHERE
  b.order_storage_type NOT IN ("FRCKH-NDZZHKH","FRCKH-DZZHKH") and d.create_time >cast(date_sub(GETDATE(), 60) as DATETIME) and d.receiving_status=0;

---
SELECT  date_sub(GETDATE(), 60);
SELECT CAST(date_sub(GETDATE(), 60) AS DATETIME) AS datetime_column;