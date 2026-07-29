--odps sql 
--********************************************************************--
--创建时间:2023-08-14 19:21:51
--创建者:刘杰 
--所属主题：
--功能说明：
--加工逻辑：
--影响说明：
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--

--- 算法运营开货偏移量
WITH algo_recommend AS 
    (SELECT 
        shopid AS shop_id,shopname,material_code,material_name,store_code,forecast1,forecast2,forecast3,claim_loss_ratio,leading_time,unitmolecule,unitdenominator
        ,ds,(recommendnum * unitmolecule / unitdenominator) AS recommendnum_algo,version,status
    FROM 
        (SELECT 
            shopid,shopname,material_code,material_name,store_code,unitmolecule,unitdenominator
            ,ds,recommendnum,recommendunit,recommendunitcode,version,status
            ,GET_JSON_OBJECT(calc_log,'$.fc_inv.leading_time') AS leading_time
            ,NVL(GET_JSON_OBJECT(calc_log,'$.tgt_inv.claim_ratio.claim_ratio.claim_loss_ratio'),0) + 1 AS claim_loss_ratio
            ,get_json_object(GET_JSON_OBJECT(GET_JSON_OBJECT(calc_log,'$.tgt_inv.fc_list'),'$.'||TO_CHAR(DATEADD(TO_DATE(ds,'yyyymmdd'),2,'dd'),'yyyymmdd')), '$[0]')   AS forecast1
            ,get_json_object(GET_JSON_OBJECT(GET_JSON_OBJECT(calc_log,'$.tgt_inv.fc_list'),'$.'||TO_CHAR(DATEADD(TO_DATE(ds,'yyyymmdd'),2,'dd'),'yyyymmdd')), '$[0]') * 1.2 AS forecast2
            ,get_json_object(GET_JSON_OBJECT(GET_JSON_OBJECT(calc_log,'$.tgt_inv.fc_list'),'$.'||TO_CHAR(DATEADD(TO_DATE(ds,'yyyymmdd'),2,'dd'),'yyyymmdd')), '$[0]') * 1.4 AS forecast3
            ,ROW_NUMBER() OVER(PARTITION BY shopid,material_code,ds ORDER BY version DESC) rn 
        FROM 
            alg_prd.ads_material_recommend_num_di 
        WHERE
            ds >= '20230806'
        AND ds <= '20230903'
        AND version LIKE ds||'14%' 
        AND shopname IN ('北京十一店','北京十九店','北京九十三店','北京三店','北京十七店','北京三十五店','北京五十五店','北京四十三店','北京五十店','北京五十一店','西安四十七店','西安十一店','西安三十八店')
        AND status IN (0,3)
        AND GET_JSON_OBJECT(calc_log,'$.route_categories') IN ('底料')
        )
     WHERE rn = 1 
    )
,real_recommend AS 
    (SELECT 
    d.sap_code          -- sap门店编码
    ,d.customer_code    -- 客户编码
    ,f.store_code       -- 门店编码 
    ,f.pos_store_id AS shopId   -- pos门店id
    ,d.sap_product_code AS material_code    -- 物料编码
    ,d.create_date                    
    ,cast(sum(nvl(d.real_ship_num*e.unit_molecule/e.unit_denominator,0))AS DOUBLE) as onTheWayNum  -- 在途数量
FROM (
    SELECT 
        c.sap_code          -- sap门店编码
        ,c.short_name       -- 门店简称
        ,a.customer_code    -- 客户编码
        ,b.sap_product_code -- 物料编码
        ,a.create_date    -- 交货日期
        ,b.real_ship_num    -- 实发数量
        ,b.unit_no          -- 物料开货单位编码
    FROM (
        SELECT  
            order_code      -- 订单编码
            ,customer_code  -- 顾客编码
            ,TO_CHAR(create_time,'yyyymmdd')  AS create_date
        FROM udi.ods_supc_gyl_t_hi_order_hh_df 
        WHERE ds=MAX_PT ('udi.ods_supc_gyl_t_hi_order_hh_df')
        AND hh=(SELECT MAX(hh) FROM udi.ods_supc_gyl_t_hi_order_hh_df WHERE ds=MAX_PT ('udi.ods_supc_gyl_t_hi_order_hh_df'))
        AND create_time >= TO_DATE('20230729','yyyymmdd') 
        ) a 
    INNER JOIN (
        SELECT  
            order_code          -- 订单编码
            ,sap_product_code   -- 物料编码
            ,item_status        -- 物料状态
            ,nvl(real_ship_num,order_num) as real_ship_num  -- 实收数量
            ,unit_no            -- 物料开货单位编码
        FROM  udi.ods_supc_gyl_t_hi_order_item_hh_df 
        WHERE  ds=MAX_PT ('udi.ods_supc_gyl_t_hi_order_item_hh_df')
        AND hh=(SELECT MAX(hh) FROM udi.ods_supc_gyl_t_hi_order_hh_df WHERE ds=MAX_PT ('udi.ods_supc_gyl_t_hi_order_item_hh_df'))
        ) b 
    ON a.order_code = b.order_code
    INNER JOIN (
        SELECT  
            code            -- 顾客编码
            ,sap_code       -- sap门店编码
            ,short_name     -- 门店简称
            ,level          -- 门店级别
        FROM  udi.ods_supc_gyl_t_base_organization_hh_df 
        WHERE  ds=MAX_PT ('udi.ods_supc_gyl_t_base_organization_hh_df')
        AND hh=(SELECT MAX(hh) FROM udi.ods_supc_gyl_t_hi_order_hh_df WHERE ds=MAX_PT ('udi.ods_supc_gyl_t_base_organization_hh_df'))
        ) c 
    ON a.customer_code = c.code
    ) d 
LEFT JOIN (
    SELECT 
        DISTINCT 
        material_code               -- 物料编码
        ,material_name              -- 物料名称
        ,material_base_unit_code    -- 物料基本单位
        ,t2.unit_name               -- 物料基本单位名称
        ,material_unit_code         -- 物料开货单位编码
        ,unit_denominator           -- 开货单位转基本单位分母
        ,unit_molecule              -- 开货单位转基本单位分子
    FROM edw_prd.dws_itm_scm_material_unit_conversion_df t1
    LEFT JOIN (
        SELECT 
            unit_code   -- 基本单位编码
            ,unit_name  -- 基本单位名称
        FROM (
            SELECT 
                unit_code,unit_name,ROW_NUMBER() OVER(PARTITION BY unit_code ORDER BY unit_name) AS rn  
            FROM (
                SELECT 
                    msehi AS unit_code -- 单位编码
                    ,mseht AS unit_name -- 单位名称
                FROM udi.ods_chain_t006a_df 
                WHERE ds = MAX_PT('udi.ods_chain_t006a_df')
                AND spras = '1'
                GROUP BY msehi,mseht
                )a
            )b
        WHERE rn=1
    ) t2 
    ON t1.material_base_unit_code = t2.unit_code
    WHERE ds=MAX_PT('edw_prd.dws_itm_scm_material_unit_conversion_df')
    ) e 
ON d.sap_product_code = e.material_code
AND d.unit_no = e.material_unit_code
INNER JOIN (
    SELECT 
        pos_store_id    -- pos门店id
        ,store_code     -- 门店编码
        ,store_name     -- 门店名称
        ,sap_store_id   -- sap门店id
    FROM cmdm.dim_pub_store_basic 
    WHERE ds = MAX_PT('cmdm.dim_pub_store_basic ')
    ) f 
ON d.sap_code = f.sap_store_id
GROUP BY 
    d.sap_code
    ,d.customer_code
    ,f.store_code
    ,f.pos_store_id
    ,d.sap_product_code
    ,d.create_date
)
,sale AS 
    (SELECT 
            shop_id,material_code,material_base_unit_code
            ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=12,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
            AS busi_date
            ,CAST(SUM((change_amount * unit_molecule) / unit_denominator) AS DOUBLE) as open_num_today -- 本期购进
        FROM udi.ods_chain_scm_material_change_record_df a 
        LEFT JOIN 
            (SELECT 
                material_base_unit_code,material_unit_code AS material_unit,material_code AS material,unit_denominator ,unit_molecule 
            FROM 
                edw_prd.dws_itm_scm_material_unit_conversion_df
            WHERE ds = MAX_PT('edw_prd.dws_itm_scm_material_unit_conversion_df')
            ) b 
        ON a.material_code = b.material AND a.material_unit_code = b.material_unit
        WHERE ds = MAX_PT ('udi.ods_chain_scm_material_change_record_df')
        AND change_type IN ( 'REDUCE_SALE','SCM_COLLECT_TYPE_02','SCM_COLLECT_TYPE_06','SCM_COLLECT_TYPE_07')
        AND change_time >= CONCAT(TO_CHAR(TO_DATE('20230729','yyyymmdd'),'yyyy-mm-dd'),' ','12:00:00')
        GROUP BY shop_id,material_code,material_base_unit_code
        ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=12,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
    )
,inventory AS 
    (SELECT 
        shop_id,material_code,surplus_available_stock,ds,material_unit_code
    FROM 
        alg_prd.src_seal_stock_scm_inventory_12_df
    WHERE 
        ds >= '20230729'
    )
,result AS 
    (SELECT 
        TO_CHAR(DATEADD(TO_DATE(a.ds,'yyyymmdd'),(CAST((NVL(a.leading_time,1)+1) AS INT)),'dd'),'yyyymmdd') AS calc_date
        ,a.shopname
        ,a.material_name
        ,NVL(c.surplus_available_stock,0) AS inventory
        ,ABS(NVL(b.open_num_today,0)) AS sale 
        ,a.recommendnum_algo AS algo_order
        ,IF(floor(rand() * 91 + 10) % 2 = 0,ceil((a.forecast1 * a.claim_loss_ratio) * unitdenominator / unitmolecule),floor((a.forecast1 * a.claim_loss_ratio) * unitdenominator / unitmolecule)) * unitmolecule / unitdenominator AS fc_order1
        ,IF(floor(rand() * 91 + 10) % 2 = 0,ceil((a.forecast2 * a.claim_loss_ratio) * unitdenominator / unitmolecule),floor((a.forecast2 * a.claim_loss_ratio) * unitdenominator / unitmolecule)) * unitmolecule / unitdenominator AS fc_order2
        ,IF(floor(rand() * 91 + 10) % 2 = 0,ceil((a.forecast3 * a.claim_loss_ratio) * unitdenominator / unitmolecule),floor((a.forecast3 * a.claim_loss_ratio) * unitdenominator / unitmolecule)) * unitmolecule / unitdenominator AS fc_order3
        ,IF(floor(rand() * 91 + 10) % 2 = 0,ceil(NVL(ABS(e.open_num_today),0) * unitdenominator / unitmolecule),floor(NVL(ABS(e.open_num_today),0) * unitdenominator / unitmolecule)) * unitmolecule / unitdenominator AS out_order
        ,NVL(d.onTheWayNum,0) AS real_order
    FROM 
        algo_recommend a
    LEFT JOIN 
        real_recommend d 
    ON  a.store_code = d.store_code AND a.material_code = d.material_code AND a.ds = d.create_date 
    LEFT JOIN 
        sale b 
    ON  a.shop_id = b.shop_id AND a.material_code = b.material_code 
    AND a.ds = TO_CHAR(DATEADD(TO_DATE(b.busi_date,'yyyymmdd'),-(CAST((NVL(a.leading_time,1)+1) AS INT)),'dd'),'yyyymmdd')
    LEFT JOIN 
        inventory c 
    ON  a.shop_id = c.shop_id AND a.material_code = c.material_code 
    AND a.ds = TO_CHAR(DATEADD(TO_DATE(c.ds,'yyyymmdd'),-(CAST((NVL(a.leading_time,1)+1) AS INT)),'dd'),'yyyymmdd')
    LEFT JOIN 
        sale e 
    ON  a.shop_id = e.shop_id AND a.material_code = e.material_code 
    AND a.ds = TO_CHAR(DATEADD(TO_DATE(e.busi_date,'yyyymmdd'),1,'dd'),'yyyymmdd')
    )
SELECT 
    calc_date 销售日
    ,shopname 门店
    ,material_name 物料
    ,inventory 实际期初库存
    ,sale 销量
    ,inventory - sale 运营实际偏差
    ,IF(inventory + (algo_order - out_order)>0,inventory + (algo_order - real_order),0) AS 算法期初库存
    ,IF(inventory + (fc_order1 - out_order)>0,inventory + (fc_order1 - real_order),0) AS 预测法期初库存1
    ,IF(inventory + (out_order - out_order)>0,inventory + (out_order - real_order),0) AS 出库法期初库存
    ,IF(inventory + (algo_order - out_order)>0,inventory + (algo_order - real_order),0) - sale 算法偏差
    ,IF(inventory + (fc_order1 - out_order)>0,inventory + (fc_order1 - real_order),0) - sale 预测法偏差1
    ,IF(inventory + (out_order - out_order)>0,inventory + (out_order - real_order),0) - sale 出库法偏差
    ,real_order 运营实际订货量
    ,algo_order 算法订货量
    ,fc_order1 预测法订货量1
    ,out_order 出库法订货量
    ,fc_order2 预测法订货量2
    ,fc_order3 预测法订货量3
    ,IF(inventory + (fc_order2 - out_order)>0,inventory + (fc_order2 - real_order),0) AS 预测法期初库存2
    ,IF(inventory + (fc_order3 - out_order)>0,inventory + (fc_order3 - real_order),0) AS 预测法期初库存3
    ,IF(inventory + (fc_order2 - out_order)>0,inventory + (fc_order2 - real_order),0) - sale 预测法偏差2
    ,IF(inventory + (fc_order3 - out_order)>0,inventory + (fc_order3 - real_order),0) - sale 预测法偏差3


FROM 
    result 
WHERE 
    inventory > 0
;

