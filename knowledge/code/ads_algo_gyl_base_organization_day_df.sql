--odps sql 
--********************************************************************--
--create time:2025-09-22 14:32:23
--********************************************************************--
with store AS 
(
    SELECT  nvl(s.store_new_code,a.stand_store_id) AS store_code
            ,nvl(s.store_new_name,a.store_name) AS store_name
            ,s.store_old_name as store_old_name
            ,a.shop_id as pos_store_id
            ,NVL(s.sap_new_code,a.sap_shop_code) AS sap_store_id
            ,code AS customer_code
            ,s.store_new_attribute
            ,nation_name
            ,nation_code
            ,prov_id
            ,a.city_id as city_code
            ,a.city_name
            ,prov_name
            ,b.arrival_period
            ,a.yc_brand_code
            ,a.yc_brand_name
            ,a.join_type
            ,a.sale_status
            ,a.sale_status_name
            ,store_old_code
            ,logistic_code
            ,logistic_name
    FROM    udi.src_supply_td_shop_hf a
    LEFT JOIN udi.manual_feishu_jm_store_mapping AS s
    ON      s.lose_date IS NULL
    AND     a.stand_store_id = s.store_new_code

    LEFT JOIN   (
                    SELECT  code
                            ,sap_code
                            ,arrival_period
                    FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                    WHERE   ds = MAX_PT('udi.ods_supc_gyl_t_base_organization_hh_df')
                    AND     hh = (
                                SELECT  MAX(CAST(hh AS INT))
                                FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                                WHERE   ds = MAX_PT('udi.ods_supc_gyl_t_base_organization_hh_df')
                            ) 
                    and sap_code is not null
                ) b
    ON      NVL(s.sap_new_code,a.sap_shop_code) = sap_code
    WHERE   pt = MAX_PT('udi.src_supply_td_shop_hf')
    and a.sap_shop_code <> ''
)
INSERT OVERWRITE TABLE argo_2.ads_algo_gyl_base_organization_day_df PARTITION (ds = '${todayhh}')

 select a.store_code
        ,a.store_name
        ,a.store_old_name
        ,a.pos_store_id
        ,a.sap_store_id
        ,customer_code
        ,store_new_attribute
        ,nation_name
        ,nation_code
        ,nvl(a.city_code,area_city_id) as city_code
        ,area_level as city_level
        ,a.city_name
        ,c.area
        ,nvl(a.prov_id,pro_id) as prov_code
        ,prov_name
        ,manager_region_name
        ,arrival_period 
        ,yc_brand_code
        ,yc_brand_name
        ,join_type
        ,store_old_code
        ,logistic_code
        ,logistic_name
        ,CAST(sale_status AS INT) as sale_status
        ,sale_status_name
        from store a 
        left join (select * from  cmdm.dim_pub_store_basic
        where ds = MAX_PT('cmdm.dim_pub_store_basic')
        ) b on a.pos_store_id = b.pos_store_id
        LEFT JOIN (
        SELECT shop_id,area,shop_name FROM 
        udi.ods_chain_scm_white_shop_list_receive_df
        WHERE ds=MAX_PT('udi.ods_chain_scm_white_shop_list_receive_df')
        ) c ON a.pos_store_id = c.shop_id
        ;






-- ALTER TABLE argo_2.ads_algo_gyl_base_organization_day_df 
-- ADD COLUMN sale_status_name INT COMMENT '营业状态名称';
-- drop table if EXISTS argo_2_dev.ads_algo_gyl_base_organization_day_df ;

--  CREATE TABLE IF NOT EXISTS argo_2.ads_algo_gyl_base_organization_day_df(
-- 	store_code STRING COMMENT '门店编码',
-- 	store_name STRING COMMENT '门店名称',
--     store_old_name STRING COMMENT '门店旧名称',
--     pos_store_id STRING COMMENT 'POS门店编码',
--     sap_store_id STRING COMMENT 'SAP门店编码',
--     customer_code STRING COMMENT '蜀海门店编码',
--     store_new_attribute STRING COMMENT '门店属性（加盟-自营）',
--     nation_name STRING COMMENT '地区名称',
--     nation_code STRING COMMENT '地区编码',
--     city_code STRING COMMENT '城市编码',
--     city_level STRING COMMENT '城市级别',
--     city_name STRING COMMENT '城市名称',
--     area STRING COMMENT '区域名称',
--     prov_code STRING COMMENT '省份编码',
--     prov_name STRING COMMENT '省份名称',
--     manager_region_name STRING COMMENT '大区经理名称',
--     arrival_period STRING COMMENT '到货周期',
--     yc_brand_code STRING COMMENT '品牌编码',
--     yc_brand_name STRING COMMENT '品牌名称',
--     join_type STRING  COMMENT '加盟类型',
--     store_old_code STRING COMMENT '加盟店新门店编码',
--     logistic_code STRING COMMENT '门店对应的物流中心id',
--     logistic_name STRING COMMENT '物流区域名称',
--     sale_status INT COMMENT '营业状态：0营业，1暂停营业（含翻新及其他原因），2永久停业（搬迁），3未开业',
--     sale_status_name STRING COMMENT '营业状态名称'
-- )
-- COMMENT '门店编码基本信息表-关联三方门店'
-- PARTITIONED BY (ds STRING COMMENT '日期分区')
-- LIFECYCLE 365
-- ;



