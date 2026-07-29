(select b.customer_id, b.product_id, c.price,'hy' as source
        from gyl_t_customer_product_supply_rel b
        inner join gyl_t_hy_sale_price c on b.product_id=c.sku_id and b.cooperate_business_id=c.factory_code 
                and c.status=1 
                and c.start_time <= '2024-12-16 00:00:00' AND c.end_time >= '2024-12-16 00:00:00' 
                and c.tenant_code = 'shsc' 
        where
        (b.customer_id ='0N50001631' or b.customer_id in(select parent_code from gyl_t_base_organization  where code='0N50001631'))
        and b.product_id in(select source_code from gyl_t_customer_product_rel WHERE customer_code = '0N50001631' AND sap_code = '4042091')
        and b.customer_type IN ('2', '3') and b.is_default=1
        order by b.customer_type desc, c.create_time desc limit 1)
union all       
(select b.customer_id, b.product_id,
(
        case when a.sap_cust_code is null then d.price else e.price end
) as price,'sh' as source
        from gyl_t_customer_product_supply_rel b
        left join gyl_t_sap_shop_dict a on a.shop_id='0N50001631'
        left join gyl_t_shsc_sale_price d on b.product_id=d.sku_id and b.cooperate_business_id=d.factory_code 
                        and d.status=1 
                        and  d.start_time <= '2024-12-16 00:00:00' AND d.end_time >= '2024-12-16 00:00:00' 
                        and d.cust_code = a.sap_cust_code 
        left join gyl_t_shsc_sale_price e on b.product_id=e.sku_id and b.cooperate_business_id=e.factory_code 
                        and e.status=1 
                        and  e.start_time <= '2024-12-16 00:00:00' AND e.end_time >= '2024-12-16 00:00:00' 
                        and e.cust_code is null
        where
        (b.customer_id ='0N50001631' or b.customer_id in(select parent_code from gyl_t_base_organization  where code='0N50001631'))
        and b.product_id in(select source_code from gyl_t_customer_product_rel WHERE customer_code = '0N50001631' AND sap_code = '4042091')
        and b.customer_type IN ('2', '3') and b.is_default=1
        order by b.customer_type desc, d.create_time desc,e.create_time desc limit 1);