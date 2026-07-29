--odps sql 
--********************************************************************--
--创建时间:2024-04-15 17:18:25
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


--创建时间（补签操作时间）
--城市
--门店名称
--操作人
--蜀海订单号
--关联单号
--物料名称
--物料编码
--补签单状态（有吗？）
--补签单来源（有吗？）
 ----总订单补签信息
WITH st AS 
    (SELECT  
        store_code,store_name,city_name,pos_store_id AS shop_id,sap_store_id,code AS customer_code
        ,country_name,province_name,manager_region_name,store_type,store_status_name,ds,'X' AS link_flag
    FROM  
        cmdm.dim_pub_store_basic a
    LEFT JOIN   
        (SELECT  
            code,sap_code
        FROM udi.ods_supc_gyl_t_base_organization_hh_df
        WHERE   ds='${today}'
        AND hh=(SELECT  MAX(CAST(hh AS INT)) FROM udi.ods_supc_gyl_t_base_organization_hh_df WHERE ds = '${today}') 
        ) b
    ON a.sap_store_id = sap_code
    WHERE ds = MAX_PT('cmdm.dim_pub_store_basic')
    )
--昨日补签订单
,rp AS 
    (SELECT 
        b.order_code,a.customer_code,b.sap_product_code,order_data,a.create_time
        ,a.order_status,b.product_name,b.gaia_product_code,a.third_order_code,a.ref_code
        ,a.creator
    FROM 
        (SELECT  
            order_code,customer_code,create_time,TO_CHAR(create_time,'yyyymmdd') AS order_data,order_status
            ,third_order_code,ref_code,creator
        FROM udi.ods_supc_gyl_t_hi_order_hh_df 
        WHERE ds='${today}'
            AND hh = (SELECT  MAX(CAST(hh AS INT)) FROM udi.ods_supc_gyl_t_hi_order_hh_df WHERE ds = '${today}') 
            AND order_type = 'SUPPLEMENT'  --补签
        ) a 
    INNER JOIN 
        (SELECT  
            order_code,sap_product_code,product_name,gaia_product_code
            -- ,nvl(real_ship_num,order_num) as real_ship_num,unit_no          
        FROM  udi.ods_supc_gyl_t_hi_order_item_hh_df 
        WHERE ds = '${today}' 
          AND hh =  (SELECT  MAX(CAST(hh AS INT)) FROM udi.ods_supc_gyl_t_hi_order_item_hh_df WHERE ds = '${today}')  
        ) b 
    ON a.order_code = b.order_code
    --GROUP BY a.customer_code,b.sap_product_code,order_data 
)
INSERT OVERWRITE TABLE alg_prd.ads_jxc_item_repair_df PARTITION (ds = '${bizdate}')
    SELECT st.city_name    --城市
          ,st.store_code   --门店编码
          ,st.store_name   --门店名称
          ,rp.creator --操作人
          ,rp.create_time   --创建时间
          ,rp.order_code    --订单编码
          ,rp.ref_code --关联单号
          ,rp.sap_product_code AS material_code --物料编码
          ,rp.product_name     AS material_name --物料名称
          --,rp.order_status  --订单状态
          ,DECODE(rp.order_status,'finish','完成','cancel','取消','process','进行中','reject','拒绝','fail','失败',rp.order_status)  --订单状态
          --,cancel.cancel_reason --取消原因
          ,IF(kpad_cn1.customer_order_id IS NOT NULL ,'KPAD','蜀海') AS source  --来源
          ,'${bizdate}' AS adb_time
    FROM st
    JOIN rp
    ON  st.customer_code = rp.customer_code 
    --AND material_information.material_code = cancel.sap_product_code
    AND rp.order_data = '${bizdate}'
    LEFT JOIN alg_prd.src_jxc_scm_sales_order_supplement_df AS kpad_cn1
      ON kpad_cn1.customer_order_id = rp.third_order_code
     AND kpad_cn1.ds = '${bizdate}'
;

