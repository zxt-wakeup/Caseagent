--odps sql 
--********************************************************************--
--创建时间:2025-04-03 14:28:24
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


store AS 
(
    SELECT  pos_store_id
            ,store_code
            ,sap_store_id
            ,store_name
            ,code
    FROM    cmdm.dim_pub_store_basic a
    LEFT JOIN   (
                    SELECT  code
                            ,sap_code
                    FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                    WHERE   ds = MAX_PT('udi.ods_supc_gyl_t_base_organization_hh_df')
                    AND     hh = (
                                SELECT  MAX(CAST(hh AS INT))
                                FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                                WHERE   ds = MAX_PT('udi.ods_supc_gyl_t_base_organization_hh_df')
                            ) 
                ) b
    ON      a.sap_store_id = sap_code
    WHERE   ds = MAX_PT('cmdm.dim_pub_store_basic')
    and store_name='天津十八店'
)
,material AS 
(
    SELECT   a.pos_store_id
            ,a.shop_name
            ,a.material_code
            ,a.material_name
            ,b.store_code
            ,b.code as customer_code
    FROM    alg_prd.ads_openstore_material_df A
    left JOIN store b
    ON      a.pos_store_id = b.pos_store_id
    WHERE   ds = MAX_PT('alg_prd.ads_openstore_material_df') 
    GROUP BY a.pos_store_id,a.shop_name,a.material_code,a.material_name,b.store_code,b.code
)
,recent_date as (
    SELECT 
    *,
    ROW_NUMBER() OVER (
        PARTITION BY pos_store_id,material_code
        ORDER BY recent_open_days
    ) as rn
    from (
SELECT 
    a.sap_product_code as material_code, 
    a.customer_code,
    a.create_time,
    b.pos_store_id,
    b.store_code,
    DATEDIFF(
    TO_DATE(CONCAT(SUBSTR('${today}', 1, 4), '-', SUBSTR('${today}', 5, 2), '-', SUBSTR('${today}', 7, 2))),
    TO_DATE(a.create_time)
        ) as recent_open_days
FROM (
    SELECT 
        a.order_code,
        b.customer_code,
        a.sap_product_code,
        b.create_time
    FROM (
        SELECT 
            order_code,
            sap_product_code
        FROM 
            udi.ods_supc_gyl_t_hi_order_item_hh_df
        WHERE 
            ds = ${today}
            AND hh = ${hour}
            and customer_code='0N50001048'
            and sap_product_code ='4003303'
        GROUP BY 
            order_code,
            sap_product_code

    ) a
    INNER JOIN (
        SELECT 
            order_code,
            customer_code,
            --replace(SUBSTR(create_time,1,10),'-','') as create_time
            create_time
        FROM 
            udi.ods_supc_gyl_t_hi_order_hh_df
        WHERE 
            ds = ${today}
            AND hh = ${hour}
            and customer_code='0N50001048'
    ) b
    ON 
        a.order_code = b.order_code
) a
left join material b
on a.customer_code = b.customer_code
and a.sap_product_code = b.material_code
)
)
,recent_open_days as 
(SELECT pos_store_id,material_code,recent_open_days,rn,create_time
FROM recent_date
where pos_store_id is not null
and rn = 1
)

;
select material_code,material_name,store_name,recent_open_days,recent_delivery_date1
from alg_prd.ads_algo_material_recommend_check_df
where ds='2025040311'
and material_code in ('4003303','1001579')
and store_name in ('天津十八店','西安四十二店');