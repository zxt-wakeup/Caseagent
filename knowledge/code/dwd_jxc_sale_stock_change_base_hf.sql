
--@exclude_input=udi.ods_supc_gyl_t_hi_order_item_hh_df
--@exclude_input=udi.ods_supc_gyl_t_hi_order_hh_df
--@exclude_input=argo_2.src_jxc_scm_material_group_relation_df
--@exclude_input=argo_2.dwd_jxc_scm_material_unit_base_df
--@exclude_input=udi.ods_chain_scm_material_change_record_df
--odps sql 
--********************************************************************--
--create time:2025-10-16 18:10:42
--********************************************************************--
set odps.sql.type.system.odps2=true;

create table if not EXISTS argo_2.dwd_jxc_sale_stock_change_base_hf(
    pos_store_id string comment 'pos门店id',
    store_code string comment '门店编码',
    store_name string comment '门店名称',
    material_code string comment '物料编码',
    material_name string comment '物料名称',
    receive string comment '接收',
    sell string comment '销售',
    recommend_list string comment '过去四天实际下单数',
    sale_out_list string comment '过去四天销售出库',
    inventory string comment '实时库存,包含可替换物料集',
    trans_inventory string comment '在途库存信息json,包含可替换物料集',
    out_sale string comment '出库销售',
    residue string comment '剩余库存',
    material_unit STRING COMMENT '库存单位'

)
COMMENT '库存变动表'
PARTITIONED BY
(
  ds string comment '日期'
)
;

with store_material_info as (
    SELECT
        pos_store_id,
        store_code,
        store_name,
        material_code,
        material_name,
        parent_category_name
    from argo_2.dwd_jxc_store_material_base_df
    where ds = max_pt('argo_2.dwd_jxc_store_material_base_df')
    GROUP BY        
        pos_store_id,
        store_code,
        store_name,
        material_code,
        material_name,
        parent_category_name
),
--receive(接收/购买)
inputBusiReceive as(
    SELECT  shop_id,material_code,ABS(SUM(change_amount)) AS receive 
    FROM udi.src_chain_scm_material_change_record_hi
    WHERE ds='${bizdate}' 
        and change_type IN( 'SCM_COLLECT_TYPE_NEW_01','SCM_COLLECT_TYPE_NEW_03',
            'SCM_COLLECT_TYPE_NEW_02','SCM_COLLECT_TYPE_NEW_05','SCM_COLLECT_TYPE_NEW_04')     
        AND replace(SUBSTR(change_time,1,10),'-','') = '${today}' 
        AND hour(change_time) >= 8 GROUP BY shop_id,material_code
),
--sell
inputBusiSell as(
    SELECT  shop_id,material_code,ABS(SUM(change_amount)) AS sell 
    FROM udi.src_chain_scm_material_change_record_hi
    WHERE ds='${bizdate}' 
        and change_type IN( 'REDUCE_SALE','POS_OCCUPIED_NEW','POS_OCCUPIED_RELEASE')   
        AND replace(SUBSTR(change_time,1,10),'-','') = '${today}' 
        AND hour(change_time) >= 8 GROUP BY shop_id,material_code
),
-- --inventory_y（库存是否可信）
-- -----------------------------要全字段，后期换表
-- inputInspectHoodStrategy AS (
--     SELECT 
--         pos_store_id,
--         material_code,
--         CAST(avg_hight_dailysales AS FLOAT) as avg_hight_dailysales,
--         CAST(avg_low_dailysales AS FLOAT) as avg_low_dailysales,
--         CAST(max_qty AS FLOAT) max_qty,
--         CAST(open_num_today AS FLOAT) open_num_today,
--         date_type_list  as date_type_list,
--         max_qty_in AS max_30_in,
--         recommend_abnormal_flag,
--         recommend_diff,
--         learning_about_humanity,
--         inventory_y,
--         order_real_json,
--         order_real_rate,
--         order_date_real_order
--     FROM alg_prd.src_algo_material_inspec_hood_df 
--     WHERE ds = MAX_PT('alg_prd.src_algo_material_inspec_hood_df')
-- ),
--sale_out_list（过去四天销售出库）
inputHistoryRecommend AS (
    SELECT 
        shop_id,
        material_code,
        TO_JSON(MAP_AGG(ds, CAST(NVL(real_order,0.0) AS STRING))) AS recommend_list,
        TO_JSON(MAP_AGG(ds, CAST(NVL(reduce_sale_out,0.0) AS STRING))) AS sale_out_list
    FROM argo_2.dwd_jxc_order_sale_stock_all_index_df
    WHERE ds BETWEEN '${today_4}' AND '${today}'
    GROUP BY shop_id,material_code
),



--------------------------------原alg_prd.src_algo_material_inventory_new_df表
inventory_view AS(
    SELECT 
    shop_id AS pos_store_id,
    material_code,
    available_stock AS inventory, -- 库存快照，8/12点库存
    material_unit_code AS material_unit 
    FROM argo_2.dwd_jxc_seal_stock_scm_inventory_replace_snapshot_hf
    WHERE ds = max_pt('argo_2.dwd_jxc_seal_stock_scm_inventory_replace_snapshot_hf')
),
-- 处理在途库存 
trans_inventory_view AS (
    SELECT
        pos_store_id,
        store_code,
        material_code,
        TO_JSON(
            MAP_AGG(  
                delivery_date,
                NAMED_STRUCT(
                    'material_unit', material_unit,
                    'unsigned_inventory', unsigne_inventory,
                    'unsigne_inventory_signfor', unsigne_inventory_signfor
                )
            )
        ) AS trans_inventory
    FROM (
    -- 原始数据查询部分保持不变
        SELECT 
            shop_id AS pos_store_id,
            store_code,
            material_code,
            NVL(onthewaynum, 0) AS unsigne_inventory,
            NVL(onthewaynum, 0) AS unsigne_inventory_signfor,
            onthewayunitcode AS material_unit,
            SUBSTR(REPLACE(onthewaydate, '-', ''), 1, 8) AS delivery_date
        FROM argo_2.dwd_stock_opengoods_ontheway_material_replace_hf  
        WHERE ds = '${todayhh}' 
    ) src
    GROUP BY pos_store_id, store_code, material_code
)

,


------原来的alg_prd.dwd_material_out_bound_df表
material_out_bound_sale AS (
    SELECT 
        shop_id,a.material_code,material_base_unit_code
        ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
        AS busi_date
        ,CAST(ABS(SUM((change_amount * unit_molecule) / unit_denominator)) AS DOUBLE) as out_sale 
    FROM (
        select * 
        from udi.ods_chain_scm_material_change_record_df
        WHERE ds = MAX_PT ('udi.ods_chain_scm_material_change_record_df')
            AND change_type IN ( 'REDUCE_SALE','SCM_COLLECT_TYPE_02','SCM_COLLECT_TYPE_06','SCM_COLLECT_TYPE_07')
            AND change_time >= CONCAT(TO_CHAR(TO_DATE('${bizdate}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
            AND change_time < CONCAT(TO_CHAR(TO_DATE('${today}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
    ) a 
    LEFT JOIN (
        SELECT * 
        FROM argo_2.dwd_jxc_scm_material_unit_base_df
        WHERE ds = MAX_PT('argo_2.dwd_jxc_scm_material_unit_base_df')
    ) b 
    ON a.material_code = b.material_code AND a.material_unit_code = b.material_unit_code
    GROUP BY shop_id,a.material_code,material_base_unit_code
        ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
),
material_out_bound_replace AS (
    SELECT
        material_code,MAX(material_group_id) AS material_replace_code
    FROM argo_2.src_jxc_scm_material_group_relation_df
    WHERE ds = MAX_PT ('argo_2.src_jxc_scm_material_group_relation_df')
        AND dr = 'N'
    GROUP BY material_code
),
material_out_bound_store AS (
    SELECT  
        pos_store_id,store_code ,sap_store_id,store_name,customer_code,1 AS flag
    from argo_2.ads_algo_gyl_base_organization_day_df
    where ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')  
),
--蜀海可开货
material_out_bound_customer_product AS (
    SELECT 
        customer_code,sap_code 
    FROM argo_2.ods_sealstock_gyl_t_customer_product_rel_hf 
    WHERE ds = MAX_PT ('argo_2.ods_sealstock_gyl_t_customer_product_rel_hf') 
        AND ((status = 1 AND tag!=2)OR (status = 0 AND business_type = 'ZS'))
    GROUP BY 
        customer_code,sap_code
),
--上次到货时间和数量
material_out_bound_last_open AS (
    SELECT 
        shop_id,material_code,material_base_unit_code,change_time,change_amount
    FROM (
        SELECT 
            shop_id,a.material_code,material_base_unit_code,change_time,(change_amount * unit_molecule) / unit_denominator AS change_amount
            ,ROW_NUMBER() OVER(PARTITION BY shop_id,a.material_code ORDER BY change_time DESC) AS rn 
        FROM (
            select *
            from udi.ods_chain_scm_material_change_record_df
            WHERE ds = MAX_PT ('udi.ods_chain_scm_material_change_record_df')
                AND change_type IN ( 'ADD_ORDER_GOODS')
                AND change_time >= CONCAT(TO_CHAR(TO_DATE('${bizdate-10}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
        ) a 
        LEFT JOIN (
            SELECT * 
            FROM argo_2.dwd_jxc_scm_material_unit_base_df
            WHERE ds = MAX_PT('argo_2.dwd_jxc_scm_material_unit_base_df')
        ) b 
        ON a.material_code = b.material_code AND a.material_unit_code = b.material_unit_code
    )
    WHERE rn = 1
),
--近1月物料开货记录
material_out_bound_order AS (
    SELECT 
        customer_code,sap_product_code,last_order_time,CAST(order_num AS DOUBLE ) AS order_num,receiver_time
    FROM (
        SELECT 
            a.customer_code,b.sap_product_code
            ,a.create_time AS last_order_time
            ,(NVL(real_ship_num,order_num) * unit_molecule) / unit_denominator AS order_num
            ,NVL(receiver_time,create_time) AS receiver_time
            ,ROW_NUMBER() OVER(PARTITION BY a.customer_code,b.sap_product_code ORDER BY a.create_time DESC) rn 
        FROM (
            SELECT  
                order_code,customer_code,create_time ,receiver_time
            FROM udi.ods_supc_gyl_t_hi_order_hh_df 
            WHERE ds= MAX_PT ('udi.ods_supc_gyl_t_hi_order_hh_df')
            AND hh IN  (SELECT MAX(hh) FROM udi.ods_supc_gyl_t_hi_order_hh_df WHERE ds = MAX_PT ('udi.ods_supc_gyl_t_hi_order_hh_df'))
            and order_status <> 'cancel'
        ) a 
        INNER JOIN (
            SELECT  
                order_code,sap_product_code,unit_no,real_ship_num,order_num
            FROM  udi.ods_supc_gyl_t_hi_order_item_hh_df 
            WHERE ds= MAX_PT ('udi.ods_supc_gyl_t_hi_order_item_hh_df')
            AND hh IN  (SELECT MAX(hh) FROM udi.ods_supc_gyl_t_hi_order_item_hh_df WHERE ds = MAX_PT ('udi.ods_supc_gyl_t_hi_order_item_hh_df'))
            AND NVL(real_ship_num,order_num) > 0
            and item_status <> 'cancel'
        ) b 
        ON a.order_code = b.order_code
        INNER JOIN (
            SELECT * 
            FROM argo_2.dwd_jxc_scm_material_unit_base_df
            WHERE ds = MAX_PT('argo_2.dwd_jxc_scm_material_unit_base_df')
        ) c 
        ON b.sap_product_code = c.material_code AND b.unit_no = c.material_unit_code
    )
    WHERE rn = 1
),
material_out_bound_replace_sale AS (
    SELECT 
        shop_id,b.material_replace_code,SUM(out_sale) AS out_sale
    FROM material_out_bound_sale a 
    INNER JOIN material_out_bound_replace b 
    ON a.material_code = b.material_code
    GROUP BY 
        shop_id,b.material_replace_code
),
material_out_bound_material_out AS (
    SELECT 
        a.shop_id,b.material_code,a.out_sale,a.material_replace_code,
        NVL(e.last_order_time,'1994-01-01 00:00:00') AS last_order_time,
        ROW_NUMBER() OVER(PARTITION BY a.shop_id,a.material_replace_code ORDER BY NVL(e.last_order_time,'1994-01-01 00:00:00')) rn 
    FROM material_out_bound_replace_sale a 
    LEFT JOIN material_out_bound_replace b
    ON a.material_replace_code = b.material_replace_code
    INNER JOIN material_out_bound_store c  
    ON a.shop_id = c.pos_store_id
    INNER JOIN material_out_bound_customer_product d 
    ON c.customer_code = d.customer_code AND b.material_code = d.sap_code
    LEFT JOIN material_out_bound_order e 
    ON c.customer_code = e.customer_code AND b.material_code = e.sap_product_code
),
--到货后的出库量
material_out_bound_order_out AS (
    SELECT 
        a.shop_id,a.material_code,d.change_amount AS order_num,d.change_time AS receiver_time
        ,CAST(ABS(SUM((a.change_amount * unit_molecule) / unit_denominator)) AS DOUBLE) as out_sum 
    FROM (
        select *
        from udi.ods_chain_scm_material_change_record_df
        WHERE ds = MAX_PT ('udi.ods_chain_scm_material_change_record_df')
            AND change_type IN ( 'REDUCE_SALE','SCM_COLLECT_TYPE_02','SCM_COLLECT_TYPE_06','SCM_COLLECT_TYPE_07')
    ) a 
    INNER JOIN (
        SELECT * 
        FROM argo_2.dwd_jxc_scm_material_unit_base_df
        WHERE ds = MAX_PT('argo_2.dwd_jxc_scm_material_unit_base_df')
    ) b 
    ON a.material_code = b.material_code AND a.material_unit_code = b.material_unit_code
    INNER JOIN material_out_bound_store c
    ON a.shop_id = c.pos_store_id
    INNER JOIN material_out_bound_last_open d 
    ON a.material_code = d.material_code AND a.shop_id = d.shop_id
    AND a.change_time > d.change_time
    GROUP BY a.shop_id,a.material_code,d.change_amount,d.change_time
),
material_out_bound as (
    SELECT 
        a.shop_id,a.material_code,a.out_sale,b.order_num,b.receiver_time,
        b.out_sum,NVL(b.order_num - b.out_sum,0) AS residue
    FROM (
        SELECT 
            shop_id,material_code,out_sale
        FROM material_out_bound_material_out a 
        WHERE a.rn = 1
        UNION ALL
        SELECT 
            shop_id,material_code,out_sale
        FROM material_out_bound_sale 
        WHERE material_code NOT IN (SELECT material_code FROM material_out_bound_replace)
    ) a 
    LEFT JOIN material_out_bound_order_out b
    ON a.shop_id = b.shop_id AND a.material_code = b.material_code
),
---------------------over
-- 处理出库数据 
outbound_view AS(
    SELECT 
        shop_id AS pos_store_id,
        material_code,
        COALESCE(out_sale, 0) AS out_sale,
        COALESCE(residue, 0) AS residue 
    FROM material_out_bound   
),
-- 最终合并 
t_merged AS (
    SELECT
        COALESCE(i.pos_store_id, t.pos_store_id) AS pos_store_id,
        t.store_code,
        COALESCE(i.material_code, t.material_code) AS material_code,
        i.material_unit AS material_unit,
        COALESCE(i.inventory, 0) AS inventory,
        COALESCE(t.trans_inventory, '{}') AS trans_inventory
    FROM inventory_view i
    FULL OUTER JOIN trans_inventory_view t
    ON i.pos_store_id = t.pos_store_id
        AND i.material_code = t.material_code
)

,
---------------------------------------------over
--inventory（实时库存）
inputInventoryFusion as (
    SELECT
        COALESCE(tm.pos_store_id, o.pos_store_id) AS pos_store_id,
        COALESCE(tm.material_code, o.material_code) AS material_code,
        tm.material_unit as material_unit,
        CAST(COALESCE(tm.inventory, 0)AS FLOAT) AS inventory,
        COALESCE(tm.trans_inventory, '{}') AS trans_inventory,
        CAST(COALESCE(o.out_sale, 0)AS FLOAT) AS out_sale,
        CAST(COALESCE(o.residue, 0)AS FLOAT) AS residue
    FROM t_merged tm
    FULL OUTER JOIN outbound_view o
        ON tm.pos_store_id = o.pos_store_id
        AND tm.material_code = o.material_code
    
)

-- --is_inventory_trust（库存是否可信）
-- inputMateriaInformation AS (
--     SELECT  
--         pos_store_id,
--         store_code,
--         material_code,
--         is_rate_30,
--         order_date_real_order,
--         is_inventory_trust,
--         is_short_article,
--         order_count,
--         order_details,
--         unit_no 
--     FROM argo_2.dwd_algo_material_strategy_optimize_df     
--     WHERE ds = MAX_PT('argo_2.dwd_algo_material_strategy_optimize_df')
-- ),
--real_inventory（实时库存） material_unit_y 实时库存单位
-- realInventory AS (
--     SELECT a.shop_id AS pos_store_id,
--        a.material_code,
--        a.available_stock AS real_inventory,
--        a.material_unit_code AS material_unit
--     FROM argo_2.dwd_stock_goods_inventory_snapshot_di a
--     WHERE a.ds = MAX_PT('argo_2.dwd_stock_goods_inventory_snapshot_di')
-- )


insert overwrite table argo_2.dwd_jxc_sale_stock_change_base_hf PARTITION (ds = '${todayhh}')
select 
    store_material_info.pos_store_id,  --pos门店id
    store_material_info.store_code,     --门店编码
    store_material_info.store_name,         --门店名称
    store_material_info.material_code,      --物料编码
    store_material_info.material_name,      --物料名称
    inputBusiReceive.receive,               --接收
    inputBusiSell.sell,                     --销售
    inputHistoryRecommend.recommend_list,   --过去四天实际下单数
    inputHistoryRecommend.sale_out_list,    --过去四天销售出库
    inputInventoryFusion.inventory,         --实时库存,包含可替换物料集
    inputInventoryFusion.trans_inventory,   --在途库存信息json,包含可替换物料集
    inputInventoryFusion.out_sale,          --出库销售
    inputInventoryFusion.residue,           --剩余库存
    inputInventoryFusion.material_unit      --实时库存单位
from store_material_info 
left join inputBusiReceive --签收
on store_material_info.pos_store_id = inputBusiReceive.shop_id 
    and store_material_info.material_code = inputBusiReceive.material_code
left join inputBusiSell -- 销售
on store_material_info.pos_store_id = inputBusiSell.shop_id 
    and store_material_info.material_code = inputBusiSell.material_code
left join inputHistoryRecommend
on store_material_info.pos_store_id = inputHistoryRecommend.shop_id 
    and store_material_info.material_code = inputHistoryRecommend.material_code
left join inputInventoryFusion
on store_material_info.pos_store_id = inputInventoryFusion.pos_store_id 
    and store_material_info.material_code = inputInventoryFusion.material_code


;