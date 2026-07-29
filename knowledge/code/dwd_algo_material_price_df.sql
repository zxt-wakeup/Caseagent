--@exclude_input=alg_prd.src_gyl_t_sap_shop_dict_df
--odps sql 
--********************************************************************--
--创建时间:2025-01-15 10:47:10
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE TABLE alg_prd.dwd_algo_material_price_df PARTITION (ds = '${todayhh}')
SELECT customer_id,
       product_id,
       price
FROM (    
    SELECT (CASE WHEN cc.code is null then b.customer_id else cc.code END) as customer_id,
        b.product_id
        , c.price--,'hy' as source
        from alg_prd.src_jxc_gyl_t_customer_product_supply_rel_df b
        inner join alg_prd.src_jxc_gyl_t_hy_sale_price_df c 
                on b.product_id=c.sku_id 
                and b.cooperate_business_id=c.factory_code 
                and c.status=1 
                and REPLACE(SUBSTR(c.start_time,1,10),'-','') <= '${today}' AND REPLACE(SUBSTR(c.end_time,1,10),'-','') >= '${today}'
                and c.tenant_code = 'shsc' 
                AND c.ds = MAX_PT('alg_prd.src_jxc_gyl_t_hy_sale_price_df')
        LEFT JOIN alg_prd.src_jxc_gyl_t_base_organization_df AS cc
               ON cc.parent_code = b.customer_id
              AND cc.ds = MAX_PT('alg_prd.src_jxc_gyl_t_base_organization_df')
              AND b.customer_type = '2'
        WHERE b.ds = MAX_PT('alg_prd.src_jxc_gyl_t_customer_product_supply_rel_df')
        --AND (b.customer_id ='0N50001631' or b.customer_id in(select parent_code from gyl_t_base_organization  where code='0N50001631'))
        --and b.product_id in(select source_code from gyl_t_customer_product_rel WHERE customer_code = '0N50001631' AND sap_code = '4042091')
        and b.customer_type IN ('2', '3') and b.is_default=1
    UNION 
    select b.customer_id, b.product_id
    ,(case when a.sap_cust_code is null then e.price else d.price end) as price--,'sh' as source
        FROM ( 
            SELECT (CASE WHEN cc.code is null then b.customer_id else cc.code END) as customer_id
                  ,b.product_id,b.cooperate_business_id
            FROM alg_prd.src_jxc_gyl_t_customer_product_supply_rel_df b 
        LEFT JOIN alg_prd.src_jxc_gyl_t_base_organization_df AS cc
               ON cc.parent_code = b.customer_id
              AND cc.ds = MAX_PT('alg_prd.src_jxc_gyl_t_base_organization_df')
              AND b.customer_type = '2'
        WHERE b.ds = MAX_PT('alg_prd.src_jxc_gyl_t_customer_product_supply_rel_df')
          and b.customer_type IN ('2', '3') and b.is_default=1) AS b
        left join alg_prd.src_gyl_t_sap_shop_dict_df AS a
          ON a.shop_id = b.customer_id
         AND a.ds = MAX_PT('alg_prd.src_gyl_t_sap_shop_dict_df')
        left join alg_prd.src_jxc_gyl_t_shsc_sale_price_df d 
        on b.product_id=d.sku_id 
        and b.cooperate_business_id=d.factory_code 
        and d.status=1 
        --and  d.start_time <= '2024-12-16 00:00:00' AND d.end_time >= '2024-12-16 00:00:00' 
        and REPLACE(SUBSTR(d.start_time,1,10),'-','') <= '${today}' AND REPLACE(SUBSTR(d.end_time,1,10),'-','') >= '${today}'
        and d.cust_code = a.sap_cust_code 
        AND d.ds = MAX_PT('alg_prd.src_jxc_gyl_t_shsc_sale_price_df')
        left join alg_prd.src_jxc_gyl_t_shsc_sale_price_df e 
               on b.product_id=e.sku_id 
              and b.cooperate_business_id=e.factory_code 
              and e.status=1 
              --and  e.start_time <= '2024-12-16 00:00:00' AND e.end_time >= '2024-12-16 00:00:00' 
              and REPLACE(SUBSTR(e.start_time,1,10),'-','') <= '${today}' AND REPLACE(SUBSTR(e.end_time,1,10),'-','') >= '${today}'
              and e.cust_code is null
              AND e.ds = MAX_PT('alg_prd.src_jxc_gyl_t_shsc_sale_price_df')
)
WHERE NVL(price,0) > 0
;
