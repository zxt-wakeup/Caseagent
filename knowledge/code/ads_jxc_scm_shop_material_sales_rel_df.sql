--@exclude_input=cmdm.dim_pub_store_basic
--@exclude_input=udi.ods_caiwu_t006a_df
--@exclude_input=alg_prd.dwd_jxc_scm_stock_material_unit_df
--odps sql 
--********************************************************************--
--创建时间:2023-10-23 17:43:16
--创建者:孙文润 
--所属主题：(进销存)
--功能说明：（物料最近可开货日）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--


set odps.sql.type.system.odps2 = true;
WITH tb AS ( SELECT  
         c.sap_code
        ,sap_product_code   -- 物料编码
        ,create_time AS last_sales_order_date
        ,row_number() OVER (PARTITION BY sap_code, sap_product_code ORDER BY create_time DESC) AS rn
        ,unit_no
        ,unit_name
        ,order_code
        ,order_num
        ,id
    FROM  udi.ods_supc_gyl_t_hi_order_item_hh_df a
    INNER JOIN (
        SELECT  
            code            -- 顾客编码
            ,sap_code       -- sap门店编码
            ,short_name     -- 门店简称
            ,level          -- 门店级别
        FROM  udi.ods_supc_gyl_t_base_organization_hh_df 
        WHERE  ds=${today}
        --AND hh=${hour}
        AND hh = (SELECT MAX(CAST(hh AS INT)) FROM udi.ods_supc_gyl_t_base_organization_hh_df WHERE ds = MAX_PT ('udi.ods_supc_gyl_t_base_organization_hh_df'))
        ) c 
    ON a.customer_code = c.code
    WHERE  ds=${today}
    AND hh=(SELECT MAX(CAST(hh AS INT)) FROM udi.ods_supc_gyl_t_hi_order_item_hh_df WHERE ds = MAX_PT ('udi.ods_supc_gyl_t_hi_order_item_hh_df'))
    -- AND item_status IN ('ready','delivery','init')  -- 备货中、配送中、待处理
    )
,unit AS (SELECT 
        material_unit_code,material_code,unit_denominator ,unit_molecule,material_base_unit_code,unit_name 
    FROM 
        alg_prd.dwd_jxc_scm_stock_material_unit_df a 
    LEFT JOIN 
        (SELECT 
            msehi AS unit_code -- 单位编码
            ,MAX(mseht) AS unit_name -- 单位名称
        FROM udi.ods_caiwu_t006a_df 
        WHERE ds = MAX_PT ('udi.ods_caiwu_t006a_df')
        AND spras = '1'
        GROUP BY msehi
        ) b 
    ON  a.material_base_unit_code = b.unit_code
    WHERE 
        ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
        )

INSERT OVERWRITE TABLE alg_prd.ads_jxc_scm_shop_material_sales_rel_df PARTITION (ds = '${bizdate}')
SELECT 
        main.sap_code AS material_code,
        --MAX(sku_name) AS material_name,
        sku_name AS material_name,

        main.shop_id,
        main.shop_name,
        --MAX(last_sales_order_date) AS last_sales_order_date 
        last_sales_order_date 

       ,b.unit_no AS unit_no
       ,b.unit_name AS unit_name
       ,b.order_code AS order_code
       ,b.order_num AS order_num
       ,b.sap_code
FROM(
    SELECT *
    FROM udi.ods_chain_scm_customer_product_rel_df 
    WHERE ds = '${bizdate}'
)main
INNER JOIN (
            SELECT tb.sap_code
            ,tb.sap_product_code   -- 物料编码
            ,tb.last_sales_order_date
            ,tb.unit_no
            ,tb.unit_name
            ,tb.order_code
            --,tb.order_num
            ,IF(REPLACE(SUBSTR(last_sales_order_date,1,10),'-','') <= '${bizdate_90}',0
                    ,ROUND(NVL(tb.order_num * unit_molecule / unit_denominator,0),2)) AS order_num
            FROM tb
            LEFT JOIN unit
                ON tb.sap_product_code = unit.material_code
                AND tb.unit_no = unit.material_unit_code
            WHERE tb.rn = 1
    ) b 
  ON main.sap_shop_code = b.sap_code
  AND main.sap_code = b.sap_product_code
--WHERE main.shop_name = '天津六店'
  --AND main.sap_code = '1000155'
;

 SELECT  op.*
    FROM  udi.ods_supc_gyl_t_hi_order_item_hh_df AS op
    INNER JOIN (
        SELECT  
            code            -- 顾客编码
            ,sap_code       -- sap门店编码
            ,short_name     -- 门店简称
            ,level          -- 门店级别
        FROM  udi.ods_supc_gyl_t_base_organization_hh_df 
        WHERE  ds=${today}
        --AND hh=${hour}
        AND hh = (SELECT MAX(CAST(hh AS INT)) FROM udi.ods_supc_gyl_t_base_organization_hh_df WHERE ds = MAX_PT ('udi.ods_supc_gyl_t_base_organization_hh_df'))
        ) c 
    ON op.customer_code = c.code
    LEFT OUTER JOIN(
        -- 获取中台信息
        SELECT sap_shop_code -- sap门店编码
                ,shop_id -- 门店pos_id
        FROM udi.ods_aidish_td_shop_df
        WHERE ds = MAX_PT('udi.ods_aidish_td_shop_df')
    )t_pos
    ON c.sap_code = t_pos.sap_shop_code
    WHERE  op.ds = MAX_PT ('udi.ods_supc_gyl_t_hi_order_item_hh_df')
      AND op.hh=(SELECT MAX(CAST(hh AS INT)) FROM udi.ods_supc_gyl_t_hi_order_item_hh_df WHERE ds = MAX_PT ('udi.ods_supc_gyl_t_hi_order_item_hh_df'))
     

  AND  shop_id = 'C13354099C000000A60000000016E000'
  AND sap_product_code = '3004563'
  and replace(SUBSTR(create_time,1,10),'-','') >= '${bizdate_30}'  
ORDER BY create_time DESC

SELECT *
FROM cmdm.dim_pub_store_basic 
WHERE ds = MAX_PT('cmdm.dim_pub_store_basic')
   