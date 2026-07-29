--odps sql 
--********************************************************************--
--创建时间:2023-09-08 13:43:57
--创建者:刘杰 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH sale AS 
    (SELECT 
            shop_id,a.material_code,material_base_unit_code
            ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
            AS busi_date
            ,CAST(ABS(SUM((change_amount * unit_molecule) / unit_denominator)) AS DOUBLE) as out_sale 
        FROM udi.ods_chain_scm_material_change_record_df a 
        LEFT JOIN 
            (SELECT 
                * 
            FROM 
                alg_prd.dwd_jxc_scm_stock_material_unit_df
            WHERE ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
            ) b 
        ON a.material_code = b.material_code AND a.material_unit_code = b.material_unit_code
        WHERE a.ds = MAX_PT ('udi.ods_chain_scm_material_change_record_df')
        AND change_type IN ( 'REDUCE_SALE','SCM_COLLECT_TYPE_02','SCM_COLLECT_TYPE_06','SCM_COLLECT_TYPE_07')
        AND change_time >= CONCAT(TO_CHAR(TO_DATE('${bizdate}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
        AND change_time < CONCAT(TO_CHAR(TO_DATE('${today}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
        GROUP BY shop_id,a.material_code,material_base_unit_code
        ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
    )
select * from sale
where shop_id = '4010F6F09A77ACE2000163E06628F014'
AND material_code = '3005374';
,replace AS 
    (SELECT
        material_code,MAX(material_group_id) AS material_replace_code
        FROM alg_prd.src_jxc_scm_material_group_relation_df
        WHERE ds = MAX_PT ('alg_prd.src_jxc_scm_material_group_relation_df')
        AND dr = 'N' and material_code = '3005374'
        GROUP BY material_code
    )
,store AS 
    (SELECT  
        pos_store_id,store_code ,sap_store_id,store_name, code,1 AS flag
    FROM    
        cmdm.dim_pub_store_basic a
    LEFT JOIN   
        (SELECT  
            code,sap_code
        FROM    
            udi.ods_supc_gyl_t_base_organization_hh_df
        WHERE   
            ds = MAX_PT ('udi.ods_supc_gyl_t_base_organization_hh_df')
        AND     
            hh = (SELECT MAX(CAST(hh AS INT)) FROM udi.ods_supc_gyl_t_base_organization_hh_df WHERE ds = MAX_PT ('udi.ods_supc_gyl_t_base_organization_hh_df')) 
        ) b
    ON  a.sap_store_id = sap_code
    WHERE   
        ds = MAX_PT('cmdm.dim_pub_store_basic')
        AND pos_store_id = '4010F6F09A77ACE2000163E06628F014'
    )
--蜀海可开货
,customer_product AS 
    (SELECT 
        customer_code,sap_code FROM alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf 
        WHERE ds = MAX_PT ('alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf') 
        AND ((status = 1 AND tag!=2)OR (status = 0 AND business_type = 'ZS'))
        and customer_code = '0N50000413' and sap_code = '3005374'
    GROUP BY 
        customer_code,sap_code
    )
--上次到货时间和数量
,last_open AS 
    (SELECT 
    shop_id,material_code,material_base_unit_code,change_time,change_amount
FROM 
    (SELECT 
            shop_id,a.material_code,material_base_unit_code,change_time,(change_amount * unit_molecule) / unit_denominator AS change_amount
            ,ROW_NUMBER() OVER(PARTITION BY shop_id,a.material_code ORDER BY change_time DESC) AS rn 
        FROM udi.ods_chain_scm_material_change_record_df a 
        LEFT JOIN 
            (SELECT 
                * 
            FROM 
                alg_prd.dwd_jxc_scm_stock_material_unit_df
            WHERE ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
            ) b 
        ON a.material_code = b.material_code AND a.material_unit_code = b.material_unit_code
        WHERE a.ds = MAX_PT ('udi.ods_chain_scm_material_change_record_df')
        AND change_type IN ( 'ADD_ORDER_GOODS')
        AND change_time >= CONCAT(TO_CHAR(TO_DATE('${bizdate-10}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
        )
    WHERE rn = 1)
--近1月物料开货记录
,order AS
    (SELECT 
        customer_code,sap_product_code,last_order_time,CAST(order_num AS DOUBLE ) AS order_num,receiver_time
    FROM 
        (SELECT 
            a.customer_code,b.sap_product_code
            ,a.create_time AS last_order_time
            ,(NVL(real_ship_num,order_num) * unit_molecule) / unit_denominator AS order_num
            ,NVL(receiver_time,create_time) AS receiver_time
            ,ROW_NUMBER() OVER(PARTITION BY a.customer_code,b.sap_product_code ORDER BY a.create_time DESC) rn 
        FROM 
            (SELECT  
                order_code,customer_code,create_time ,receiver_time
            FROM udi.ods_supc_gyl_t_hi_order_hh_df 
            WHERE ds= MAX_PT ('udi.ods_supc_gyl_t_hi_order_hh_df')
            AND hh IN  (SELECT MAX(hh) FROM udi.ods_supc_gyl_t_hi_order_hh_df WHERE ds = MAX_PT ('udi.ods_supc_gyl_t_hi_order_hh_df'))
            ) a 
        INNER JOIN 
            (SELECT  
                order_code,sap_product_code,unit_no,real_ship_num,order_num
            FROM  udi.ods_supc_gyl_t_hi_order_item_hh_df 
            WHERE ds= MAX_PT ('udi.ods_supc_gyl_t_hi_order_item_hh_df')
            AND hh IN  (SELECT MAX(hh) FROM udi.ods_supc_gyl_t_hi_order_item_hh_df WHERE ds = MAX_PT ('udi.ods_supc_gyl_t_hi_order_item_hh_df'))
            AND NVL(real_ship_num,order_num) > 0
            ) b 
        ON a.order_code = b.order_code
        INNER JOIN 
            (SELECT 
                * 
            FROM 
                alg_prd.dwd_jxc_scm_stock_material_unit_df
            WHERE ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
            ) c 
        ON b.sap_product_code = c.material_code AND b.unit_no = c.material_unit_code
        )
    WHERE rn = 1
    ) 
, replace_sale AS 
    (SELECT 
        shop_id,b.material_replace_code,SUM(out_sale) AS out_sale
    FROM 
        sale a 
    INNER JOIN 
        replace b 
    ON  a.material_code = b.material_code
    GROUP BY 
        shop_id,b.material_replace_code
    )
,material_out AS 
    (SELECT 
        a.shop_id,b.material_code,a.out_sale,a.material_replace_code,NVL(e.last_order_time,'1994-01-01 00:00:00') AS last_order_time
        ,ROW_NUMBER() OVER(PARTITION BY a.shop_id,a.material_replace_code ORDER BY NVL(e.last_order_time,'1994-01-01 00:00:00')) rn 
    FROM replace_sale a 
    LEFT JOIN 
        replace b
    ON  a.material_replace_code = b.material_replace_code
    INNER JOIN
        store c  
    ON  a.shop_id = c.pos_store_id
    INNER JOIN 
        customer_product d 
    ON  c.code = d.customer_code AND b.material_code = d.sap_code
    LEFT JOIN 
        order e 
    ON  c.code = e.customer_code AND b.material_code = e.sap_product_code
    )
--到货后的出库量
,order_out AS 
    (SELECT 
            a.shop_id,a.material_code,d.change_amount AS order_num,d.change_time AS receiver_time
            ,CAST(ABS(SUM((a.change_amount * unit_molecule) / unit_denominator)) AS DOUBLE) as out_sum 
        FROM udi.ods_chain_scm_material_change_record_df a 
        INNER JOIN 
            (SELECT 
                * 
            FROM 
                alg_prd.dwd_jxc_scm_stock_material_unit_df
            WHERE ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
            ) b 
        ON a.material_code = b.material_code AND a.material_unit_code = b.material_unit_code
        INNER JOIN 
            store c
        ON a.shop_id = c.pos_store_id
        INNER JOIN 
            last_open d 
        ON  a.material_code = d.material_code AND a.shop_id = d.shop_id
        AND a.change_time > d.change_time
        WHERE a.ds = MAX_PT ('udi.ods_chain_scm_material_change_record_df')
        AND change_type IN ( 'REDUCE_SALE','SCM_COLLECT_TYPE_02','SCM_COLLECT_TYPE_06','SCM_COLLECT_TYPE_07')
        GROUP BY a.shop_id,a.material_code,d.change_amount,d.change_time
    )
INSERT OVERWRITE TABLE alg_prd.dwd_material_out_bound_df PARTITION (ds = '${today}')
SELECT 
    a.shop_id,a.material_code,a.out_sale,b.order_num,b.receiver_time,b.out_sum,NVL(b.order_num - b.out_sum,0) AS residue
FROM 
    (SELECT 
        shop_id,material_code,out_sale
    FROM 
        material_out a 
    WHERE a.rn = 1
    UNION ALL
    SELECT 
        shop_id,material_code,out_sale
    FROM sale 
    WHERE material_code NOT IN (SELECT material_code FROM replace)
    ) a 
LEFT JOIN 
    order_out b
ON a.shop_id = b.shop_id AND a.material_code = b.material_code
;
