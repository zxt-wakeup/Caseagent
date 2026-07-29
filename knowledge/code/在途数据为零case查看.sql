select * from alg_prd.dws_stock_goods_ontheway_snapshot_hh_df 
where ds>=20250408  and shopname='福州新一店' and material_code='4052251';


---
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
        ,ce.submit_receive_time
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
            ,gaia_product_code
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
        select id,order_item_id,open_bill_id,receiving_status,receive_time,material_id,line_no,open_bill_status,unit_type_code,sku_id
                ,consignment_order_item_status,submit_receive_time
        from udi.ods_chain_scm_receive_bill_detail_used_inventory_hf 
        where ds=${today} AND hh=${hour}
    ) ce
    ON b.order_code = ce.open_bill_id 
	AND b.sap_product_code = ce.material_id 
    and b.gaia_product_code = ce.sku_id
    AND ( CASE WHEN ce.line_no IS NOT NULL THEN ce.line_no = b.line_no ELSE 1 = 1 END )
    where 
          nvl(b.item_status,'') NOT IN ("cancel","reject")
        and nvl(a.order_storage_type,'') NOT IN ("FRCKH-NDZZHKH","FRCKH-DZZHKH") -- 非大宗杂货订单
        and (
         (nvl(ce.open_bill_status,'') NOT IN ("cancel","reject") -- 直送收货单不等于取消
        and nvl(ce.consignment_order_item_status,'') NOT in ("CANCEL") -- 非直送收货单不等于取消
         ) or
         (ce.open_bill_id is NULL )
        ) and a.customer_code='0N50001475' and b.sap_product_code='4052251';

---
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
  ds
 FROM udi.ods_chain_scm_material_change_record_hi
 WHERE ds >= '20250407' and  shop_name='福州新一店' and material_code='4052251';