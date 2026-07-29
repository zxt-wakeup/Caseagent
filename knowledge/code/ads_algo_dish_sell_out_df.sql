--@exclude_input=udi.ods_chain_scm_material_change_record_df
--@exclude_input=udi.src_aidish_pro_bom_stock_consume_df
--@exclude_input=alg_prd.interval
--@exclude_input=alg_prd.dish_itm
--@exclude_input=alg_prd.store
--@exclude_input=alg_prd.busi
--@exclude_input=alg_prd.sell_out
--@exclude_input=udi.src_aidish_pro_bom_area_df
--@exclude_input=alg_prd.bom
--odps sql 
--********************************************************************--
--创建时间:2023-02-23 10:58:22
--创建者:刘杰 
--所属主题：
--功能说明：
--加工逻辑：
--影响说明：
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH dish_itm AS 
    (SELECT
        store_code,dish_id,dish_code,dish_type_parent_code,dish_type_parent_name,dish_name
    FROM cmdm.dim_itm_dish
    WHERE  
        is_delete = 'N' 
    AND is_sale = 'Y'
    AND dish_type_parent_code IS NOT NULL
    AND dish_type_parent_code <> '9876'
    AND 
        ds = MAX_PT ('cmdm.dim_itm_dish')
    GROUP BY 
        store_code,dish_id,dish_code,dish_type_parent_code,dish_type_parent_name,dish_name
    )
, sell_out AS 
    (SELECT 
        shop_id,dish_id,create_time,IF(dr = 'Y',ts,TO_DATE('00010000','yyyymmdd')) AS ts,creator_id
    FROM
        (SELECT 
            shop_id					--门店pk
            ,dish_id
            ,dr
            ,reason
            ,creator_id
            ,FROM_UNIXTIME(CAST(create_time / 1000 AS BIGINT)) AS create_time
            ,FROM_UNIXTIME(CAST(ts / 1000 AS BIGINT)) AS ts
            ,ROW_NUMBER() OVER(PARTITION BY shop_id,dish_id ORDER BY create_time) AS rn
        FROM udi.ods_pos_pro_sell_out_df 	--记录门店菜品的实时沽清状态
        WHERE ds = ${bizdate} 
        AND FROM_UNIXTIME(CAST(create_time / 1000 AS BIGINT)) >= CONCAT(TO_CHAR(TO_DATE('${bizdate}','yyyymmdd'),'yyyy-mm-dd'),' 08:00:00')
        AND FROM_UNIXTIME(CAST(create_time / 1000 AS BIGINT)) < CONCAT(TO_CHAR(TO_DATE('${today}','yyyymmdd'),'yyyy-mm-dd'),' 08:00:00')
        AND (dr = 'N' OR (dr = 'Y' AND DATEDIFF(FROM_UNIXTIME(CAST(ts / 1000 AS BIGINT)),FROM_UNIXTIME(CAST(create_time / 1000 AS BIGINT)),'mi') > 5))
        )
    WHERE rn = 1   
    )
,store AS 
    (SELECT 
        store_code,store_name,pos_store_id,sap_store_id,city_name,store_status_name
    FROM 
        cmdm.dim_pub_store_basic 
    WHERE 
        ds = MAX_PT('cmdm.dim_pub_store_basic')
    AND store_status_name = '营业'
    )
,interval AS 
    (SELECT 
        shop_id,material_code,new_amount,change_time
    FROM 
        (SELECT 
            shop_id,material_code,new_amount,change_time,
            ROW_NUMBER() OVER(PARTITION BY shop_id,material_code ORDER BY change_time) AS rn
        FROM
            udi.ods_chain_scm_material_change_record_df
        WHERE 
            ds = MAX_PT ('udi.ods_chain_scm_material_change_record_df')
        AND REPLACE(change_time,'-','') >= CONCAT('${bizdate}',' ','08:00:00')
        AND REPLACE(change_time,'-','') < CONCAT('${today}',' ','08:00:00')
        AND new_amount <= 0
        )
    WHERE rn = 1
    )
,bom AS 
    (SELECT 
        b.material_code,a.dish_code
    FROM 
        (SELECT 
            bom_relate_id,dish_code
            ,ROW_NUMBER() OVER(PARTITION BY dish_code ORDER BY area_type DESC,bom_sort desc) rn 
        FROM 
            udi.src_aidish_pro_bom_area_df 
        WHERE
            ds = '${bizdate}' AND change_status = "1" AND dr ='N'
        --AND a.nation_code = 'CN'
        AND channel_code = 'POS'
        ) a 
    INNER JOIN 
        (SELECT 
            bom_relate_id,material_code
        FROM 
            udi.src_aidish_pro_bom_stock_consume_df 
        WHERE 
            ds = '${bizdate}' AND status = 'Y' AND dr ='N'
        GROUP BY 
            bom_relate_id,material_code
        ) b
    ON  a.bom_relate_id = b.bom_relate_id AND a.rn = 1
    GROUP BY 
        b.material_code,a.dish_code
    )
, busi AS 
    (SELECT 
        dish_code,store_code,quantity,order_dish_time_ex
	FROM edw_prd.dwd_trd_order_di 
    WHERE 
        ds = '${bizdate}'
	AND (is_combo_detail IS NULL OR is_combo_detail = 'N')
	AND dish_type IN ('1', '3', '4')
	AND pos_id IN(
	    SELECT pos_id FROM edw_prd.dwd_trd_pos_bill_di WHERE ds = '${bizdate}' and pay_status='2'
                )
    AND dish_abnormal_status = 'retreat' 
    )
INSERT OVERWRITE TABLE alg_prd.ads_algo_dish_sell_out_df PARTITION (ds = '${bizdate}')
SELECT
    UUID()
    ,'${bizdate}'
    ,a.store_code
    ,store_name
    ,store_status_name
    ,dish_type_parent_name
    ,dish_type_parent_code
    ,a.dish_code
    ,dish_name
    ,IF(is_sell_out>0,'是','否') AS is_sell_out
    ,change_time
    ,SUM(NVL(quantity,0)) AS quantity
    ,creator_id
    ,create_time
    ,ts
    ,TO_DATE('${bizdate}','yyyymmdd')
    ,GETDATE()
FROM    
    (
    SELECT 
        '${bizdate}'
        ,c.store_code
        ,c.store_name
        ,c.store_status_name
        ,a.dish_type_parent_name
        ,a.dish_type_parent_code
        ,a.dish_code
        ,a.dish_name
        ,SUM(IF(d.new_amount IS NOT NULL,1,0)) AS is_sell_out
        ,MIN(change_time) AS change_time
        ,e.create_time
        ,e.creator_id
        ,e.ts
    FROM 
        dish_itm a 
    LEFT JOIN 
        bom b 
    ON  a.dish_code = b.dish_code
    INNER JOIN 
        store c
    ON  a.store_code = c.store_code
    LEFT JOIN 
        interval d 
    ON  c.pos_store_id = d.shop_id
    AND b.material_code = d.material_code
    LEFT JOIN 
        sell_out e 
    ON  c.pos_store_id = e.shop_id  
    AND a.dish_id = e.dish_id
    GROUP BY 
        c.store_code
        ,c.store_name
        ,c.store_status_name
        ,a.dish_type_parent_name
        ,a.dish_type_parent_code
        ,a.dish_code
        ,a.dish_name
        ,e.create_time
        ,e.creator_id
        ,e.ts
    ) a
LEFT JOIN 
    busi b 
ON a.store_code = b.store_code AND a.dish_code = b.dish_code
AND DATEDIFF(a.change_time,DATEADD(TO_DATE('${bizdate}','yyyymmdd'),8,'hh'),'mi') < DATEDIFF(NVL(b.order_dish_time_ex,DATEADD(TO_DATE('${bizdate}','yyyymmdd'),8,'hh')),DATEADD(TO_DATE('${bizdate}','yyyymmdd'),8,'hh'),'mi')
AND DATEDIFF(NVL(a.create_time,DATEADD(TO_DATE('${today}','yyyymmdd'),8,'hh')),DATEADD(TO_DATE('${bizdate}','yyyymmdd'),8,'hh'),'mi') > DATEDIFF(NVL(b.order_dish_time_ex,DATEADD(TO_DATE('${bizdate}','yyyymmdd'),8,'hh')),DATEADD(TO_DATE('${bizdate}','yyyymmdd'),8,'hh'),'mi')
GROUP BY
    a.store_code
    ,store_name
    ,store_status_name
    ,dish_type_parent_name
    ,dish_type_parent_code
    ,a.dish_code
    ,dish_name
    ,IF(is_sell_out>0,'是','否')
    ,change_time
    ,creator_id
    ,create_time
    ,ts

;

