--odps sql 
--********************************************************************--
--创建时间:2023-10-18 13:58:33
--创建者:刘杰 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
--门店维度
WITH store_information AS 
    (SELECT  
        store_code,store_name,pos_store_id AS shop_id,sap_store_id,code AS customer_code
        ,country_name,province_name,city_name,manager_region_name,store_type,store_status_name,ds,'X' AS link_flag
    FROM  
        cmdm.dim_pub_store_basic a
    LEFT JOIN   
        (SELECT  
            code,sap_code
        FROM udi.ods_supc_gyl_t_base_organization_hh_df
        WHERE   ds = MAX_PT("udi.ods_supc_gyl_t_base_organization_hh_df")
        AND hh = (SELECT  MAX(CAST(hh AS INT)) FROM udi.ods_supc_gyl_t_base_organization_hh_df WHERE ds = MAX_PT("udi.ods_supc_gyl_t_base_organization_hh_df")) 
        ) b
    ON a.sap_store_id = sap_code
    WHERE ds = MAX_PT("cmdm.dim_pub_store_basic")
    )
--物料维度
,material_information AS 
    (SELECT 
        a.material_code,material_name,category_name,parent_category_name,category_id,parent_category_id,storage_mode_label
        ,b.material_base_unit_code,b.material_base_unit_name,'X' AS link_flag
    FROM 
        (SELECT 
            material_code,material_name,category_name,parent_category_name,category_id,parent_category_id,storage_mode_label
            ,ROW_NUMBER() OVER(PARTITION BY material_code ORDER BY material_name ) rn
        FROM 
            alg_prd.ads_jxc_material_grading_df
        WHERE ds = MAX_PT("alg_prd.ads_jxc_material_grading_df")
        ) a 
    LEFT JOIN 
        (SELECT 
            material_base_unit_code ,material_code ,unit_name AS material_base_unit_name  
        FROM 
            alg_prd.dwd_jxc_scm_stock_material_unit_df a 
        LEFT JOIN 
            (SELECT 
                msehi AS unit_code ,MAX(mseht) AS unit_name 
            FROM udi.ods_caiwu_t006a_df 
            WHERE ds = MAX_PT('udi.ods_caiwu_t006a_df') AND spras = '1'
            GROUP BY msehi
            ) b 
        ON  a.material_base_unit_code = b.unit_code
        WHERE ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
        GROUP BY 
            material_base_unit_code ,material_code ,unit_name 
        ) b  
    ON  a.material_code = b.material_code
    WHERE  a.rn = 1
    )
--日期维度
,date_information AS
    (SELECT is_weekend,is_holiday,'X' AS link_flag FROM cmdm.dim_date_ya WHERE TO_CHAR(date_time,'yyyymmdd') = '${bizdate}')
--ABC品
,ABC_information AS 
    (SELECT * FROM alg_prd.dwd_algo_material_grading_wi WHERE ws = '${yesterday}') 
--蜀海开货状态
,product_rel_status AS 
    (SELECT 
        customer_code,sap_code,1 AS rel_status FROM alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf 
        WHERE ds = MAX_PT ('alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf') 
        AND ((status = 1 AND tag!=2)OR (status = 0 AND business_type = 'ZS'))
    GROUP BY 
        customer_code,sap_code
    )
--物料对应菜品信息
,dish_information AS 
    (SELECT
        store_code,material_code,
        CONCAT_WS(',', collect_list(CONCAT_WS("-",dish_unicode,is_sale,is_delete))) AS dish_information
    FROM
        alg_prd.dwd_dish_status_df WHERE ds = '${bizdate}'
    GROUP BY
        store_code,material_code)
--订货维度
,recommend_order AS 
    (SELECT SUBSTR(ds,1,8) AS ds ,store_code,material_code,recommendnum,version,forecast,leading_time,1 AS is_recommend FROM alg_prd_dev.ads_algo_material_recommend_check_df
     WHERE SUBSTR(ds,1,8) >= '${last_7}'  AND SUBSTR(ds,9,2) = 13) -- 原本为13
--期初库存，每天上午8点
,inventory AS 
    (SELECT 
        shop_id,material_code,surplus_available_stock,ds,material_unit_code
    FROM 
        udi.src_seal_stock_scm_inventory_hf
    WHERE 
        ds = '${bizdate}'
    AND dr = 'N'
    )
--SAP大盘滚动计算库存
,sap_deal_inventory AS 
    (SELECT sap_store_id,material_code,busi_date,inventory FROM alg_prd.dwd_sap_inventory_deal_df WHERE ms = '${bizmonth}')
--今日实际下单
,real_order AS 
    (SELECT 
        a.customer_code,b.sap_product_code,order_data  
        ,cast(sum(nvl(b.real_ship_num*c.unit_molecule/c.unit_denominator,0))AS DOUBLE) as real_order         
    FROM 
        (SELECT  
            order_code,customer_code,TO_CHAR(create_time,'yyyymmdd') AS order_data
        FROM udi.ods_supc_gyl_t_hi_order_hh_df WHERE ds = '${bizdate}' AND hh = '23'
        AND order_status IN ('finish','process')
        ) a 
    INNER JOIN 
        (SELECT  
            order_code,sap_product_code ,nvl(real_ship_num,order_num) as real_ship_num,unit_no          
        FROM  udi.ods_supc_gyl_t_hi_order_item_hh_df 
        WHERE ds = '${bizdate}' AND hh = '23'
        AND item_status IN ('ready','delivery','init','receipt')
        ) b 
    ON a.order_code = b.order_code
    INNER JOIN 
        (SELECT * FROM edw_prd.dws_itm_scm_material_unit_conversion_df WHERE ds = '${bizdate}') c 
    ON b.sap_product_code = c.material_code AND b.unit_no = c.material_unit_code
    GROUP BY 
        a.customer_code,b.sap_product_code,order_data 
)
--物料出库数据
,sale AS 
    (SELECT 
        shop_id,material_code,material_base_unit_code
        ,ABS(SUM(IF(change_type_name IN ('开货收货入库'),(change_amount * unit_molecule) / unit_denominator,0))) AS add_order_goods
        ,ABS(SUM(IF(change_type_name IN ('订单销售出库'),(change_amount * unit_molecule) / unit_denominator,0))) AS reduce_sale_out
        ,ABS(SUM(IF(change_type_name IN ('领用-员工餐','领用-锅底加汤','领用-物料消耗','领用-其他','领用-外卖成本领用'),(change_amount * unit_molecule) / unit_denominator,0))) AS collect_out
    FROM udi.ods_chain_scm_material_change_record_df a 
    LEFT JOIN 
        (SELECT 
            material_base_unit_code,material_unit_code AS material_unit,material_code AS material,unit_denominator ,unit_molecule 
        FROM 
            edw_prd.dws_itm_scm_material_unit_conversion_df
        WHERE ds = '${bizdate}'
        ) b 
    ON a.material_code = b.material AND a.material_unit_code = b.material_unit
    WHERE ds = MAX_PT ('udi.ods_chain_scm_material_change_record_df')
    AND IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd')) = '${bizdate}'
    GROUP BY shop_id,material_code,material_base_unit_code
    )
--盘点数据
,inventory_count AS 
    (SELECT 
        shop_id,material_code,SUM(change_amount) AS inventory_count_change_amount
    FROM 
        udi.ods_chain_scm_inventory_count_details_df
    WHERE ds = '${bizdate}' AND REPLACE(SUBSTR(inventory_date,1,10),'-','') = '${bizdate}'
    GROUP BY shop_id,material_code
    )
--高低峰日均销
,low_high_sell AS 
    (SELECT 
        shop_id,material_code,avg_hight_dailysales,avg_low_dailysales
    FROM 
        alg_prd.ads_algo_material_avg_dailysales_df 
    WHERE 
        ds = '${bizdate}'
    )
--近30天最大销量
,sell_max_30 AS 
    (SELECT 
        shop_id,material_code,MAX(NVL(sell_num,0)) AS sell_max_30
    FROM
        (SELECT 
            shop_id,material_code,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
            AS busi_date,ABS(CAST(SUM((change_amount * unit_molecule) / unit_denominator) AS DOUBLE)) as sell_num 
        FROM udi.ods_chain_scm_material_change_record_df a 
        LEFT JOIN 
            (SELECT material_unit_code AS material_unit,material_code AS material,unit_denominator ,unit_molecule 
            FROM alg_prd.dwd_jxc_scm_stock_material_unit_df WHERE ds = '${bizdate}'
            ) b 
        ON a.material_code = b.material AND a.material_unit_code = b.material_unit
        WHERE ds = MAX_PT ('udi.ods_chain_scm_material_change_record_df') AND change_type = 'REDUCE_SALE'
        AND change_time >= CONCAT(TO_CHAR(TO_DATE(REPLACE(SUBSTR(DATEADD(TO_DATE(${today},'yyyymmdd'),-1,'mm'),1,10),'-',''),'yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
        GROUP BY shop_id,material_code
        ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
        )
    GROUP BY 
        shop_id,material_code
    ) 
--近七天均销
,avg_out AS 
    (SELECT 
        shop_id,material_code,AVG(ABS(sale_quantity)) AS sale_quantity
    FROM 
        (
    SELECT  shop_id
        ,material_code
        ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT) >= 8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(DATEADD(change_time,-1,'dd'),'yyyymmdd')) AS busi_date
        ,ROUND(SUM(NVL(change_amount,0)),2) AS sale_quantity
    FROM    udi.ods_chain_scm_material_change_record_df
    WHERE   ds = MAX_PT("udi.ods_chain_scm_material_change_record_df") 
    AND change_type = 'REDUCE_SALE' 
    AND change_time >= DATEADD(TO_DATE('${last_7}','yyyymmdd'),8,'hh')
    AND change_time <= DATEADD(TO_DATE('${today}','yyyymmdd'),8,'hh')
    GROUP BY shop_id
            ,material_code
            ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT) >= 8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(DATEADD(change_time,-1,'dd'),'yyyymmdd'))
    )
    GROUP BY shop_id,material_code
    )

,recommend_by_yy as 
    (SELECT  b.store_code
            ,b.material_code
            ,SUBSTR(hs,1,8) recommend_date
            ,leading_time
            ,SUM(NVL(a.recommend,0)*spec_proportion)  as  base_recommend
    FROM    
        (SELECT data_id,
                        bussiness_type,
                        source_code,
                        status,
                        version,
                        check_status,
                        recommend,
                        recommend_unit,
                        deliver_date,
                        primary_cause,
                        secondary_cause,
                        is_sell_out,
                        notes,
                        check_result,
                        sheet_token,
                        sheet_id,
                        hs,
                        type FROM alg_prd.src_feishu_extract_material_recommend_check_df
        WHERE SUBSTR(hs,1,8) >= '${last_7}'  AND ( SUBSTR(hs,9,2) = '17' OR SUBSTR(hs,9,2) = '10')
        AND check_status = '已核查'
        AND type IN ('experiment02','experiment01','cutorder','vegetable') AND status IN ('0','3')
        UNION 
        SELECT data_id,
                        bussiness_type,
                        source_code,
                        status,
                        version,
                        IF(check_status = 2,'已核查','未核查') AS check_status,
                        recommend,
                        recommend_unit,
                        deliver_date,
                        primary_cause,
                        secondary_cause,
                        is_sell_out,
                        notes,
                        check_result,
                        sheet_token,
                        sheet_id,
                        hs,
                        type FROM alg_prd.dwd_seal_stock_extract_check_df_transfer
        WHERE SUBSTR(hs,1,8) >= '${last_7}'  AND ( SUBSTR(hs,9,2) = '17' OR SUBSTR(hs,9,2) = '10')
        AND check_status = '2'
        AND type IN ('experiment02','experiment01','cutorder','vegetable') AND status IN ('0','3')
        ) a 
    LEFT JOIN 
        (SELECT * FROM alg_prd_dev.ads_algo_material_recommend_check_df 
        WHERE SUBSTR(ds,1,8)  >= '${last_7}') b  
    ON  a.data_id = b.data_id 
    group BY  b.store_code
            ,b.material_code
            ,SUBSTR(hs,1,8) 
            ,leading_time
    )
--应签未签订单
,deal_receive_order AS 
    (SELECT 
        a.customer_code,b.sap_product_code  
        ,cast(sum(nvl(b.real_ship_num*c.unit_molecule/c.unit_denominator,0))AS DOUBLE) as deal_receive_order_nums         
    FROM 
        (SELECT  
            order_code,customer_code,TO_CHAR(create_time,'yyyymmdd') AS order_data,receiver_time,delivery_date
        FROM udi.ods_supc_gyl_t_hi_order_hh_df WHERE ds = '${bizdate}' AND hh = '11'
        AND order_status IN ('process') AND TO_CHAR(delivery_date,'yyyymmdd') < '${bizdate}'
        ) a 
    INNER JOIN 
        (SELECT  
            order_code,sap_product_code ,nvl(real_ship_num,order_num) as real_ship_num,unit_no          
        FROM  udi.ods_supc_gyl_t_hi_order_item_hh_df 
        WHERE ds = '${bizdate}' AND hh = '23'
        AND item_status IN ('ready','delivery','init','receipt')
        ) b 
    ON a.order_code = b.order_code
    INNER JOIN 
        (SELECT * FROM edw_prd.dws_itm_scm_material_unit_conversion_df WHERE ds = '${bizdate}') c 
    ON b.sap_product_code = c.material_code AND b.unit_no = c.material_unit_code
    GROUP BY 
        a.customer_code,b.sap_product_code 
)
--------------------------

INSERT OVERWRITE TABLE alg_prd_dev.ads_seal_stock_all_index_di_add_for_test PARTITION (ds = '${bizdate}')
SELECT
    UUID() AS data_id
    ,TO_DATE('${bizdate}','yyyymmdd') AS adb_time
    ,GETDATE() AS etl_time
    ,store_information.store_name
    ,store_information.store_code
    ,store_information.shop_id
    ,store_information.sap_store_id
    ,store_information.customer_code
    ,store_information.country_name
    ,store_information.province_name
    ,store_information.city_name
    ,store_information.manager_region_name
    ,store_information.store_type
    ,store_information.store_status_name
    ,material_information.material_code
    ,material_information.material_name
    ,material_information.parent_category_name
    ,material_information.parent_category_id
    ,material_information.category_name
    ,material_information.category_id
    ,material_information.storage_mode_label
    ,material_information.material_base_unit_name
    ,material_information.material_base_unit_code
    ,ABC_information.is_abc
    ,NVL(product_rel_status.rel_status,0) AS rel_status
    ,dish_information.dish_information
    ,date_information.is_weekend
    ,date_information.is_holiday
    ,NVL(recommend_order.is_recommend,0) AS is_recommend
    ,2 AS is_hx
    ,recommend_order.forecast
    ,recommend_order.version
    ,recommend_order.recommendnum
    ,NVL(real_order.real_order,0) AS real_order
    ,NVL(inventory.surplus_available_stock,0) + NVL(deal_receive_order.deal_receive_order_nums,0) AS inventory
    ,ROUND(NVL(sap_deal_inventory.inventory,0),2) AS sap_deal_inventory
    ,ROUND(NVL(inventory_count.inventory_count_change_amount,0),2) AS inventory_count_change_amount
    ,ROUND(NVL(low_high_sell.avg_hight_dailysales,0),2) AS avg_hight_dailysales
    ,ROUND(NVL(low_high_sell.avg_low_dailysales,0),2) AS avg_low_dailysales
    ,ROUND(NVL(sell_max_30.sell_max_30,0),2) AS sell_max_30
    ,ROUND(NVL(sale.add_order_goods ,0),2) AS add_order_goods
    ,ROUND(NVL(sale.reduce_sale_out ,0),2) AS reduce_sale_out
    ,ROUND(NVL(sale.collect_out ,0),2) AS collect_out
    ,NVL(order_date_recommend.recommendnum,0) AS order_date_recommend 
    ,NVL(order_date_real.real_order,0) AS order_date_real_order
    ,NVL(inventory.surplus_available_stock,0) + NVL(deal_receive_order.deal_receive_order_nums,0) + (NVL(order_date_recommend.recommendnum,0) - NVL(order_date_real.real_order,0)) AS simulation_inventory
    ,NVL(avg_out.sale_quantity,0) AS avg_sale
    ,TO_CHAR(DATEADD(TO_DATE(store_information.ds,'yyyymmdd'),-(INT(NVL(order_date_recommend.leading_time,1)+1)),'dd'),'yyyymmdd') AS order_data
    ,NVL(order_date_recommend_byyy.base_recommend,0) AS order_date_recommend_byyy
    ,NVL(recommend_byyy.base_recommend,0) AS recommend_byyy

FROM 
    store_information 
INNER JOIN 
    material_information 
ON  store_information.link_flag = material_information.link_flag
LEFT JOIN 
    date_information
ON  store_information.link_flag = date_information.link_flag
LEFT JOIN 
    ABC_information
ON  store_information.shop_id = ABC_information.shop_id AND material_information.material_code = ABC_information.material_code
LEFT JOIN 
    product_rel_status
ON  store_information.customer_code = product_rel_status.customer_code AND material_information.material_code = product_rel_status.sap_code
LEFT JOIN 
    dish_information
ON  store_information.store_code = dish_information.store_code AND material_information.material_code = dish_information.material_code
LEFT JOIN 
    recommend_order
ON  store_information.store_code = recommend_order.store_code AND material_information.material_code = recommend_order.material_code
AND store_information.ds = recommend_order.ds
LEFT JOIN 
    real_order
ON  store_information.customer_code = real_order.customer_code AND material_information.material_code = real_order.sap_product_code
AND store_information.ds = real_order.order_data
LEFT JOIN 
    inventory
ON  store_information.shop_id = inventory.shop_id AND material_information.material_code = inventory.material_code
LEFT JOIN 
    inventory_count
ON  store_information.shop_id = inventory_count.shop_id AND material_information.material_code = inventory_count.material_code
LEFT JOIN 
    low_high_sell
ON  store_information.shop_id = low_high_sell.shop_id AND material_information.material_code = low_high_sell.material_code
LEFT JOIN 
    sell_max_30
ON  store_information.shop_id = sell_max_30.shop_id AND material_information.material_code = sell_max_30.material_code
LEFT JOIN 
    sale
ON  store_information.shop_id = sale.shop_id AND material_information.material_code = sale.material_code
LEFT JOIN 
    recommend_order order_date_recommend
ON  store_information.store_code = order_date_recommend.store_code AND material_information.material_code = order_date_recommend.material_code
AND store_information.ds = TO_CHAR(DATEADD(TO_DATE(order_date_recommend.ds,'yyyymmdd'),INT(NVL(order_date_recommend.leading_time,1)+1),'dd'),'yyyymmdd')
left JOIN 
    recommend_by_yy  order_date_recommend_byyy
ON  store_information.store_code = order_date_recommend_byyy.store_code AND material_information.material_code = order_date_recommend_byyy.material_code
AND store_information.ds = TO_CHAR(DATEADD(TO_DATE(order_date_recommend_byyy.recommend_date,'yyyymmdd'),INT(NVL(order_date_recommend.leading_time,1)+1),'dd'),'yyyymmdd')
left JOIN 
    recommend_by_yy  recommend_byyy
ON  store_information.store_code = recommend_byyy.store_code AND material_information.material_code = recommend_byyy.material_code
AND store_information.ds = recommend_byyy.recommend_date
LEFT JOIN 
    real_order order_date_real
ON  store_information.customer_code = order_date_real.customer_code AND material_information.material_code = order_date_real.sap_product_code
AND store_information.ds = TO_CHAR(DATEADD(TO_DATE(order_date_real.order_data,'yyyymmdd'),INT(NVL(order_date_recommend.leading_time,1)+1),'dd'),'yyyymmdd')
LEFT JOIN 
    sap_deal_inventory 
ON  store_information.sap_store_id = sap_deal_inventory.sap_store_id AND material_information.material_code = sap_deal_inventory.material_code
AND store_information.ds = sap_deal_inventory.busi_date
LEFT JOIN 
    avg_out
ON  store_information.shop_id = avg_out.shop_id AND order_date_recommend.material_code = avg_out.material_code
LEFT JOIN 
    deal_receive_order
ON  store_information.customer_code = deal_receive_order.customer_code AND material_information.material_code = deal_receive_order.sap_product_code
WHERE
    store_information.store_type = '大陆' 
AND material_information.parent_category_name IN ('酒水','火锅底料','冷冻','保鲜','果蔬','菜品','常温')
AND (NVL(inventory.surplus_available_stock,0)+NVL(real_order.real_order,0)+NVL(sale.add_order_goods,0)+NVL(sale.reduce_sale_out,0)+NVL(sale.collect_out,0)) > 0 
;

-- CREATE TABLE IF NOT EXISTS alg_prd_dev.ads_seal_stock_all_index_di_add_for_test(
-- 	data_id STRING,
-- 	 adb_time STRING,
-- 	 etl_time DATETIME,
-- 	 store_name STRING COMMENT '门店名称',
-- 	 store_code STRING COMMENT '中台门店编码',
-- 	 shop_id STRING COMMENT 'pos门店编码',
-- 	 sap_store_id STRING COMMENT 'sap门店编码',
-- 	 customer_code STRING COMMENT '蜀海门店编码',
-- 	 country_name STRING COMMENT '国家',
-- 	 province_name STRING COMMENT '省',
-- 	 city_name STRING COMMENT '市',
-- 	 manager_region_name STRING COMMENT '大区',
-- 	 store_type STRING COMMENT '大陆/非大陆',
-- 	 store_status_name STRING COMMENT '营业状态',
-- 	 material_code STRING COMMENT '物料编码',
-- 	 material_name STRING COMMENT '物料名称',
-- 	 parent_category_name STRING COMMENT '物料父类名称',
-- 	 parent_category_id STRING COMMENT '物料父类编码',
-- 	 category_name STRING COMMENT '物料子类名称',
-- 	 category_id STRING COMMENT '物料父类编码',
-- 	 storage_mode_label STRING COMMENT '温区',
-- 	 material_base_unit_name STRING COMMENT '基本单位名称',
-- 	 material_base_unit_code STRING COMMENT '基本单位编码',
-- 	 is_abc STRING COMMENT 'ABC标签',
-- 	 rel_status INT COMMENT '蜀海是否可开货',
-- 	 dish_information STRING COMMENT '物料对应菜品信息',
-- 	 is_weekend INT COMMENT '是否周末',
-- 	 is_holiday INT COMMENT '是否节假日',
-- 	 is_recommend INT COMMENT '是否配置自动开货',
-- 	 is_hx INT COMMENT '是否核查（未启用，默认2）',
-- 	 forecast STRING COMMENT '物料预测数据',
-- 	 `version` STRING COMMENT '推荐订货数版本号',
-- 	 recommendnum DOUBLE COMMENT '推荐订货数',
-- 	 real_order DOUBLE COMMENT '实际下单数',
-- 	 inventory DOUBLE COMMENT '海豹系统门店库存（12点）',
-- 	 sap_deal_inventory DOUBLE COMMENT 'sap大盘推导库存（12点）',
-- 	 inventory_count_change_amount DOUBLE COMMENT '盘查数',
-- 	 avg_hight_dailysales DOUBLE COMMENT '高峰均值',
-- 	 avg_low_dailysales DOUBLE COMMENT '低峰均值',
-- 	 sell_max_30 DOUBLE COMMENT '近30天最大销量',
-- 	 add_order_goods DOUBLE COMMENT '门店收货入库',
-- 	 reduce_sale_out DOUBLE COMMENT '销售出库',
-- 	 collect_out DOUBLE COMMENT 'T领用出库',
-- 	 order_date_recommend DOUBLE COMMENT '订货日推荐订货数',
-- 	 order_date_real_order DOUBLE COMMENT '订货日实际下单数',
-- 	 simulation_inventory DOUBLE COMMENT '理论期初库存（12点）',
-- 	 avg_sale DOUBLE COMMENT '近7日均销售',
-- 	 order_data STRING COMMENT '订货日',
-- 	 order_date_recommend_byyy DOUBLE COMMENT '订货日运营推荐量',
-- 	 recommend_byyy DOUBLE COMMENT '运营推荐量'
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('comment'='进+销+存+废>0,以销售日为业务日期');