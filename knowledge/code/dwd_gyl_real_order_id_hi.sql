--odps sql 
--********************************************************************--
--create time:2025-09-22 14:25:04
--********************************************************************--
with 
store as (
select 
    store_code,
    store_name,
    pos_store_id,
    sap_store_id,
    customer_code
    from argo_2.ads_algo_gyl_base_organization_day_df
    where ds = '${todayhh}'
)

,order_item AS 
(
    SELECT  t.order_code
            ,t.customer_code
            ,t.delivery_date
            ,t.create_time
            ,t.unit_no
            ,t.unit_name
            ,t.last_modifier_time
            ,t.sap_product_code
            ,product_name
        ,t.open_bill_id  --采购单编号
        ,t.consignment_order_id --交货单id
            ,SUM(t.total_real_ship_num) AS total_real_ship_num_sum
    FROM    (
                SELECT  b.order_code
                        ,b.customer_code
                        ,b.delivery_date
                        ,b.create_time
                        ,a.unit_no
                        ,a.unit_name
                        ,a.last_modifier_time
                        ,a.sap_product_code
                        ,a.product_name
                        ,a.real_ship_num AS total_real_ship_num
        ,a.open_bill_id  --采购单编号
        ,a.consignment_order_id --交货单id
                FROM    (
                            SELECT   b.order_code
                                    ,b.sap_product_code
                                    ,SUM(NVL(b.real_ship_num,b.order_num)) AS real_ship_num
                                    ,b.unit_no
                                    ,b.unit_name
                                    ,b.last_modifier_time
                                    ,b.product_name
                                    ,ce.open_bill_id  --采购单编号
                                    ,ce.consignment_order_id --交货单id
                            FROM    udi.ods_supc_gyl_t_hi_order_item_hh_df AS b
                            left JOIN (  --关联收货单
                                select id,order_item_id,open_bill_id,consignment_order_id,receiving_status,receive_time,material_id,line_no,open_bill_status,unit_type_code,sku_id
                                        ,consignment_order_item_status,submit_receive_time
                                from udi.ods_chain_scm_receive_bill_detail_used_inventory_hf 
                                where ds=${today} 
                                    AND hh=${hour}
                            ) ce
                            ON b.order_code = ce.open_bill_id 
                                AND b.sap_product_code = ce.material_id 
                                and b.gaia_product_code = ce.sku_id
                                AND ( CASE WHEN ce.line_no IS NOT NULL THEN ce.line_no = b.line_no ELSE 1 = 1 END )
                            WHERE   b.ds = '${today}'
                            AND     b.hh = ${hour}
                            --and     b.item_status <> 'cancel'
                            AND 
                            nvl(b.item_status,'') NOT IN ("cancel","reject")
                            and (
                                (
                                    nvl(ce.open_bill_status,'') NOT IN ("cancel","reject") -- 直送收货单不等于取消
                                    and nvl(ce.consignment_order_item_status,'') NOT in ("CANCEL") -- 非直送收货单不等于取消
                                ) 
                                or
                                (ce.open_bill_id is NULL )
                            )
                            GROUP BY  b.order_code
                                     ,b.sap_product_code
                                     ,b.unit_no
                                     ,b.unit_name
                                     ,b.last_modifier_time
                                     ,b.product_name
                                    ,ce.open_bill_id  --采购单编号
                                    ,ce.consignment_order_id --交货单id
                        ) a
                INNER JOIN  (
                                SELECT  order_code
                                        ,customer_code
                                        ,delivery_date
                                        ,create_time
                                FROM    udi.ods_supc_gyl_t_hi_order_hh_df
                                WHERE   ds = '${today}'
                                AND     hh = ${hour}
                                AND     order_status <> 'cancel'
                                AND     REPLACE(SUBSTR(create_time,1,10),'-','') <= REPLACE(SUBSTR(delivery_date,1,10),'-','')
                            ) b
                ON      a.order_code = b.order_code
                -- WHERE   REPLACE(SUBSTR(b.delivery_date,1,10),'-','') = '${today}'
            ) t
    GROUP BY t.order_code
             ,t.customer_code
             ,t.delivery_date
             ,t.create_time
             ,t.unit_no
             ,t.unit_name
             ,t.last_modifier_time
             ,t.sap_product_code
             ,product_name
        ,t.open_bill_id  --采购单编号
        ,t.consignment_order_id --交货单id
)
,unit_data AS 
(
    SELECT  DISTINCT material_code -- 物料编码
            ,material_name -- 物料名称
            ,material_base_unit_code -- 物料基本单位
            ,material_base_unit_name
            ,material_unit_code -- 物料开货单位编码
            ,unit_denominator -- 开货单位转基本单位分母
            ,unit_molecule -- 开货单位转基本单位分子
    FROM    alg_prd.dwd_jxc_scm_stock_material_unit_df t1
    WHERE   ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
)
,real_order1 AS 
(
    -- 做单位处理
    SELECT  t1.order_code
            ,t1.customer_code
            ,REPLACE(SUBSTR(t1.delivery_date,1,10),'-','') AS delivery_date
            ,REPLACE(SUBSTR(t1.create_time,1,10),'-','') AS create_time
            ,t1.unit_no
            ,t1.unit_name
            ,t1.last_modifier_time
            ,t2.material_base_unit_code
            ,t2.material_base_unit_name
            ,t1.product_name
            ,t1.total_real_ship_num_sum as open_num
            ,t1.sap_product_code AS material_code --,t1.total_real_ship_num_sum
            ,CAST(NVL(t2.unit_molecule / t2.unit_denominator,0) AS DOUBLE) AS standard_quantity --转基本单位的理论规格
            ,CAST(NVL(t1.total_real_ship_num_sum * t2.unit_molecule / t2.unit_denominator,0) AS DOUBLE) AS real_order
            ,t3.store_code
            ,t3.store_name
            ,t3.pos_store_id
        ,t1.open_bill_id  --采购单编号
        ,t1.consignment_order_id --交货单id
    FROM    order_item t1 -- 明细表
    LEFT JOIN unit_data t2
    ON      t1.sap_product_code = t2.material_code
    AND     t1.unit_no = t2.material_unit_code
    LEFT JOIN store t3
    ON      t1.customer_code = t3.customer_code
    WHERE   t1.total_real_ship_num_sum > 0
)
INSERT OVERWRITE TABLE argo_2.ads_gyl_real_order_num_item_hi_wg PARTITION (ds = ${today},hh = ${hour})
    SELECT  
            customer_code
            ,store_code
            ,store_name
            ,pos_store_id
            ,material_code
            ,delivery_date
            ,create_time
            ,last_modifier_time
            ,CAST(open_num AS DOUBLE) AS open_num
            ,unit_no
            ,unit_name
            ,material_base_unit_name
            ,material_base_unit_code
            ,SUM(real_order) AS real_order
            ,product_name
            ,open_bill_id  --采购单编号
            ,consignment_order_id --交货单id

    FROM    real_order1
    GROUP BY 
            customer_code
            ,store_code
            ,store_name
            ,pos_store_id
            ,material_code
            ,delivery_date
            ,create_time
            ,open_num
            ,unit_no
            ,unit_name
            ,last_modifier_time
            ,material_base_unit_name
            ,product_name
            ,material_base_unit_code
            ,open_bill_id  --采购单编号
            ,consignment_order_id --交货单id
            ;

