--@exclude_input=udi.ods_supc_gyl_t_hi_order_item_hh_df
--@exclude_input=udi.ods_supc_gyl_t_hi_order_hh_df
--@exclude_input=udi.ods_supc_gyl_t_base_organization_hh_df
--@exclude_input=cmdm.dim_pub_store_basic
--odps sql 
--********************************************************************--
--创建时间:2024-04-11 15:25:47
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
SET odps.sql.type.system.odps2 = true
;

----总订单取消信息
WITH st AS 
(
    SELECT  store_code
            ,store_name
            ,city_name
            ,pos_store_id AS shop_id
            ,sap_store_id
            ,code AS customer_code
            ,country_name
            ,province_name
            ,manager_region_name
            ,store_type
            ,store_status_name
            ,ds
            ,'X' AS link_flag
    FROM    cmdm.dim_pub_store_basic a
    LEFT JOIN   (
                    SELECT  code
                            ,sap_code
                    FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                    WHERE   ds = '${today}'
                    AND     hh = (
                                SELECT  MAX(CAST(hh AS INT))
                                FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                                WHERE   ds = '${today}'
                            ) 
                ) b
    ON      a.sap_store_id = sap_code
    WHERE   ds = MAX_PT('cmdm.dim_pub_store_basic')
) --昨日取消订单
,cancel AS 
(
    SELECT  b.order_code
            ,a.customer_code
            ,b.sap_product_code
            ,order_data
            ,a.create_time
            ,b.cancel_person
            ,a.order_status
            ,b.cancel_reason
            ,b.product_name
            ,b.gaia_product_code
    FROM    (
                SELECT  order_code
                        ,customer_code
                        ,create_time
                        ,TO_CHAR(create_time,'yyyymmdd') AS order_data
                        ,order_status
                FROM    udi.ods_supc_gyl_t_hi_order_hh_df
                WHERE   ds = '${today}'
                AND     hh = (
                            SELECT  MAX(CAST(hh AS INT))
                            FROM    udi.ods_supc_gyl_t_hi_order_hh_df
                            WHERE   ds = '${today}'
                        ) 
            ) a
    INNER JOIN  (
                    SELECT  order_code
                            ,sap_product_code
                            ,product_name
                            ,gaia_product_code
                            ,cancel_person
                            ,cancel_reason -- ,nvl(real_ship_num,order_num) as real_ship_num,unit_no          
                    FROM    udi.ods_supc_gyl_t_hi_order_item_hh_df
                    WHERE   ds = '${today}'
                    AND     hh = (
                                SELECT  MAX(CAST(hh AS INT))
                                FROM    udi.ods_supc_gyl_t_hi_order_item_hh_df
                                WHERE   ds = '${today}'
                            ) 
                    AND     item_status = 'cancel' --取消订单
                ) b
    ON      a.order_code = b.order_code --GROUP BY a.customer_code,b.sap_product_code,order_data 
)
INSERT OVERWRITE TABLE alg_prd.ads_jxc_item_cancel_df PARTITION (ds = '${bizdate}')
SELECT  st.city_name --城市
        ,st.store_code --门店编码
        ,st.store_name --门店名称
        ,cancel.cancel_person --取消人
        ,cancel.create_time --创建时间
        ,cancel.order_code --订单编码
        ,cancel.sap_product_code AS material_code --物料编码
        ,cancel.product_name AS material_name --物料名称
        ,DECODE(cancel.order_status,'finish','完成','cancel','取消','process','进行中','reject','拒绝','fail','失败',cancel.order_status) --订单状态
        ,cancel.cancel_reason --取消原因
        ,IF(kpad_cn1.sh_orderid IS NOT NULL OR kpad_cn2.sh_orderid IS NOT NULL,'KPAD','蜀海') AS source --来源
        ,'${bizdate}' AS adb_time
FROM    st
JOIN    cancel
ON      st.customer_code = cancel.customer_code --AND material_information.material_code = cancel.sap_product_code
AND     cancel.order_data = '${bizdate}' --昨天取消的
LEFT JOIN alg_prd.src_jxc_scm_order_cancel_list_df AS kpad_cn1 --kpad整单取消
ON      kpad_cn1.sh_orderid = cancel.order_code
AND     kpad_cn1.cancel_type = 'order'
AND     kpad_cn1.ds = '${bizdate}'
LEFT JOIN alg_prd.src_jxc_scm_order_cancel_list_df AS kpad_cn2 --kpad部分取消
ON      kpad_cn2.sh_orderid = cancel.order_code
AND     kpad_cn2.cancel_type IS NULL
AND     kpad_cn2.product_id = cancel.gaia_product_code
AND     kpad_cn2.ds = '${bizdate}'
;

SELECT  *
FROM    alg_prd.ads_jxc_item_cancel_df
WHERE   ds IS NOT NULL
AND     order_code IN ('D240410033063','D240414028537')
;