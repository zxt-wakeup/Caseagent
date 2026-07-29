--门店信息
SELECT  store_code
        ,store_name
        ,pos_store_id
        ,sap_store_id
        ,city_name
        ,code AS customer_code
        ,store_no
        ,a.*
FROM    cmdm.dim_pub_store_basic a
LEFT JOIN   (
                SELECT  code
                        ,sap_code
                FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                WHERE   ds = '${bizdate}'
                AND     hh = (
                            SELECT  MAX(CAST(hh AS INT))
                            FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                            WHERE   ds = '${bizdate}'
                        ) 
            ) b 
ON      a.sap_store_id = sap_code
WHERE   ds = MAX_PT('cmdm.dim_pub_store_basic')
-- AND code = '0N30000062'
AND store_name IN ('儋州一店','天津十六店','北京十六店','北京五十三店')
;

--物料分类
SELECT  *
FROM    udi.ods_chain_scm_material_category_rel_df
WHERE   ds = '20230318'
AND     material_code IN ('4020832')
;
--物料出库
SELECT  shop_id
        ,material_code
        ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT) >= 8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(DATEADD(change_time,-1,'dd'),'yyyymmdd')) AS busi_date
        ,material_unit
        ,ROUND(SUM(NVL(change_amount,0)),2) AS sale_quantity
        ,change_type
        ,change_type_name
FROM    udi.ods_chain_scm_material_change_record_df
WHERE   ds = MAX_PT("udi.ods_chain_scm_material_change_record_df") 
--AND change_type = 'REDUCE_SALE' 
AND     change_time BETWEEN '2024-02-01 08:00:00' AND '2024-02-29 08:00:00'
AND     shop_name = '北京八十二店'
AND     material_code IN ('4017472') 
GROUP BY shop_id
         ,material_code
         ,material_unit
         ,change_type
         ,change_type_name
         ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT) >= 8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(DATEADD(change_time,-1,'dd'),'yyyymmdd'))
;

SELECT  *
FROM    udi.ods_chain_scm_material_change_record_df
WHERE   ds = MAX_PT("udi.ods_chain_scm_material_change_record_df") 
--AND change_type = 'REDUCE_SALE' 
AND     change_time BETWEEN '2023-06-19 08:00:00' AND '2023-06-20 08:00:00'
AND     shop_name = '西安二十九店'
AND     material_code = '4029156'
;
select a.data_time,
       a.id,
       a.shop_id,
       a.shop_name,
       a.shop_code,
       a.material_code,
       a.material_name,
       a.material_unit,
       a.material_unit_code,
       a.change_amount,
       a.old_amount,
       a.new_amount,
       a.change_type,
       a.change_type_name,
       a.change_time,
       a.extend_item_id,
       a.platform,
       a.create_time,
       a.update_time,
       a.etl_time,
       a.adb_time,
       a.refund_lock_inventory,
       a.seal_order_lock_inventory,
       a.surplus_available_stock
from uds.ads_itm_material_change_record_di a

where a.ds=to_char(dateadd(getdate(),-1,'dd'),'yyyymmdd')
    AND  a.material_code = '4029156'
    AND a.shop_id = '404EC3403C7CD7B9000163E06628F015'
    and adb_time >= '20230611'
    and change_type = 'REDUCE_SALE'

--物料属性
SELECT  sap_code
        ,sku_name
        ,GET_JSON_OBJECT(sku_properties,'$.baseProp.storageMode')
FROM    udi.gyl_t_product_sku_3
WHERE   ds = '20230403'
;

--在途数据
SELECT  a.customer_code -- 客户编码
        ,b.sap_product_code -- 物料编码
        ,a.delivery_date -- 交货日期
        ,b.real_ship_num -- 实发数量
        ,b.unit_no -- 物料开货单位编码
        ,b.item_status
        ,receiver_time
        ,last_modifier_time
        ,a.order_code
        ,product_name
        ,order_status
FROM    (
            SELECT  order_code -- 订单编码
                    ,customer_code -- 顾客编码
                    ,delivery_date -- 交货日期
                    ,receiver_time
                    ,last_modifier_time
                    ,customer_name
                    ,order_status
            FROM    udi.ods_supc_gyl_t_hi_order_hh_df
            WHERE   ds = ${today}
            AND     hh = ${hour}
            AND     customer_code = '0N50001211' --AND delivery_date >= TO_DATE('20230417','yyyymmdd')
            --AND receiver_time < DATEADD(TO_DATE(${today},'yyyymmdd'),${hour}+1,'hh')
        ) a
INNER JOIN  (
                SELECT  order_code -- 订单编码
                        ,sap_product_code -- 物料编码
                        ,item_status -- 物料状态
                        ,NVL(real_ship_num,0) AS real_ship_num -- 实收数量
                        ,unit_no -- 物料开货单位编码
                        ,product_name
                FROM    udi.ods_supc_gyl_t_hi_order_item_hh_df
                WHERE   ds = ${today}
                AND     hh = ${hour} --AND item_status ='receipt'  -- 已签收
            ) b
ON      a.order_code = b.order_code
WHERE   sap_product_code = '4733327'
AND     customer_code = '0N50001211'
;

--盘点记录
SELECT  shop_id
        ,SUBSTR(REPLACE(inventory_date,'-',''),1,8) AS inventory_date
        ,material_code
        ,SUBSTR(REPLACE(inventory_date,'-',''),1,8)
        ,sorting_inventory
        ,change_amount
FROM    (
            SELECT  shop_id
                    ,inventory_date
                    ,sorting_inventory
                    ,change_amount
                    ,material_code
                    ,SUBSTR(REPLACE(inventory_date,'-',''),1,8)
                    ,ROW_NUMBER() OVER (PARTITION BY SUBSTR(REPLACE(inventory_date,'-',''),1,8),shop_id,material_code ORDER BY inventory_date DESC ) rn
            FROM    udi.ods_chain_scm_inventory_count_details_df
            WHERE   ds = MAX_PT('udi.ods_chain_scm_inventory_count_details_df')
            AND     shop_id = 'EB436C8EC0000000B0C000000014B001' --AND material_code = '90000563'
        ) 
WHERE   rn = 1
;
--
SELECT  
        a.shopname
        ,a.material_name
        ,a.material_code
        ,GET_JSON_OBJECT(a.calc_log,"$.route_categories")
        ,a.recommendnum AS 旧推荐值
        ,b.recommendnum AS 新推荐值
        ,a.business_type
        ,b.business_type
        ,a.status
        ,b.status
        ,a.calc_log
        ,b.calc_log
FROM    (
            SELECT  *
            FROM    alg_prd.ads_material_recommend_num_di
            WHERE   ds = 'result'
            -- AND   
            -- shopname = '北京六十店'
            -- AND material_code = '4016895'
            -- WHERE   ds = '20240829'
            -- AND SUBSTR(version,9,2) = '10'
        ) a
LEFT JOIN   (
                SELECT  *
                FROM    alg_prd_dev.ads_material_recommend_num_di
                WHERE   ds = 'result'
            -- AND   
            -- shopname = '天津三店'
            -- AND material_code = '4043764'
            --ds = '20230816'
            --AND version = '20230816151717'
            ) b
ON      a.shopid = b.shopid
AND     a.material_code = b.material_code
WHERE  ( 
    (ABS(a.recommendnum - NVL(b.recommendnum,0)) >0) 
OR 
(GET_JSON_OBJECT(a.calc_log,"$.route_categories") <> GET_JSON_OBJECT(b.calc_log,"$.route_categories"))
OR a.business_type <> NVL(a.business_type,'X')
OR GET_JSON_OBJECT(a.calc_log,'$.tgt_inv.next_order_date') <> GET_JSON_OBJECT(b.calc_log,'$.tgt_inv.next_order_date')
OR a.recommendunit <> b.recommendunit
OR a.status <> b.status
)
limit 300
;

SELECT  *
                FROM    alg_prd.ads_material_recommend_num_di
                WHERE   ds = 'result'
AND shopname = '杭州三十八店' AND material_code = '3005058';

WITH list1 AS 
(
    SELECT  *
    FROM    alg_prd_dev.ads_material_recommend_num_di
    WHERE   ds = 'result'
    AND shopname = '西安十一店'
)
, list2 AS 
(
    SELECT  *
    FROM    alg_prd.ads_material_recommend_num_di
    WHERE   ds = 'result'

)
SELECT  list1.*,list2.calc_log
FROM    list1
LEFT JOIN 
    list2
ON list2.store_code = list1.store_code AND list2.material_code = list1.material_code
WHERE   list1.shopname = '宁波一店'
AND     list1.material_name = '可口可乐（330ML*24听/件）'
;

SELECT  *
    FROM    alg_prd.ads_material_recommend_num_di
    WHERE   ds = '20230606'
    AND version = '20230606161516'
    AND shopname = '西安三十四店';

SELECT  d.sap_code -- sap门店编码
        ,d.short_name -- 门店简称
        ,d.customer_code -- 客户编码
        ,f.store_code -- 门店编码 
        ,f.store_name AS shopName -- 门店名称
        ,f.pos_store_id AS shopId -- pos门店id
        ,d.sap_product_code AS material_code -- 物料编码
        ,e.material_name -- 物料名称
        ,d.delivery_date AS onTheWayDate -- 交货日期
        ,CAST(SUM(NVL(d.real_ship_num * e.unit_molecule / e.unit_denominator,0)) AS DOUBLE) AS onTheWayNum -- 在途数量
        ,e.material_base_unit_code AS onTheWayUnitCode -- 在途物料基本单位编码
        ,e.unit_name AS onTheWayUnit -- 在途物料基本单位名称
        ,GETDATE() AS currentDate -- 当前时间
        ,TO_CHAR(GETDATE(),'yyyymmddhh') AS version -- 数据版本
        ,GETDATE()
FROM    (
            SELECT  c.sap_code -- sap门店编码
                    ,c.short_name -- 门店简称
                    ,a.customer_code -- 客户编码
                    ,b.sap_product_code -- 物料编码
                    ,a.delivery_date -- 交货日期
                    ,b.real_ship_num -- 实发数量
                    ,b.unit_no -- 物料开货单位编码
            FROM    (
                        SELECT  order_code -- 订单编码
                                ,customer_code -- 顾客编码
                                ,delivery_date -- 交货日期
                                ,create_time
                        FROM    udi.ods_supc_gyl_t_hi_order_hh_df
                        WHERE   ds = ${today}
                        AND     hh = ${hour} -- AND delivery_date >= TO_DATE(${today},'yyyymmdd') 
                        -- AND delivery_date < DATEADD(TO_DATE(${today},'yyyymmdd'),2,'dd')
                    ) a
            INNER JOIN  (
                            SELECT  order_code -- 订单编码
                                    ,sap_product_code -- 物料编码
                                    ,item_status -- 物料状态
                                    ,NVL(real_ship_num,order_num) AS real_ship_num -- 实收数量
                                    ,unit_no -- 物料开货单位编码
                            FROM    udi.ods_supc_gyl_t_hi_order_item_hh_df
                            WHERE   ds = ${today}
                            AND     hh = ${hour}
                        ) b
            ON      a.order_code = b.order_code
            INNER JOIN  (
                            SELECT  code -- 顾客编码
                                    ,sap_code -- sap门店编码
                                    ,short_name -- 门店简称
                                    ,level -- 门店级别
                            FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                            WHERE   ds = ${today}
                            AND     hh = ${hour}
                        ) c
            ON      a.customer_code = c.code
        ) d
LEFT JOIN   (
                SELECT  DISTINCT material_code -- 物料编码
                        ,material_name -- 物料名称
                        ,material_base_unit_code -- 物料基本单位
                        ,t2.unit_name -- 物料基本单位名称
                        ,material_unit_code -- 物料开货单位编码
                        ,unit_denominator -- 开货单位转基本单位分母
                        ,unit_molecule -- 开货单位转基本单位分子
                FROM    edw_prd.dws_itm_scm_material_unit_conversion_df t1
                LEFT JOIN   (
                                SELECT  unit_code -- 基本单位编码
                                        ,unit_name -- 基本单位名称
                                FROM    (
                                            SELECT  unit_code
                                                    ,unit_name
                                                    ,ROW_NUMBER() OVER (PARTITION BY unit_code ORDER BY unit_name ) AS rn
                                            FROM    (
                                                        SELECT  msehi AS unit_code -- 单位编码
                                                                ,mseht AS unit_name -- 单位名称
                                                        FROM    udi.ods_chain_t006a_df
                                                        WHERE   ds = MAX_PT('udi.ods_chain_t006a_df')
                                                        AND     spras = '1'
                                                        GROUP BY msehi
                                                                 ,mseht
                                                    ) a
                                        ) b
                                WHERE   rn = 1
                            ) t2
                ON      t1.material_base_unit_code = t2.unit_code
                WHERE   ds = MAX_PT('edw_prd.dws_itm_scm_material_unit_conversion_df')
            ) e
ON      d.sap_product_code = e.material_code
AND     d.unit_no = e.material_unit_code
INNER JOIN  (
                SELECT  pos_store_id -- pos门店id
                        ,store_code -- 门店编码
                        ,store_name -- 门店名称
                        ,sap_store_id -- sap门店id
                FROM    cmdm.dim_pub_store_basic
                WHERE   ds = MAX_PT('cmdm.dim_pub_store_basic ')
            ) f
ON      d.sap_code = f.sap_store_id
GROUP BY d.sap_code
         ,d.short_name
         ,d.customer_code
         ,f.store_code
         ,f.store_name
         ,f.pos_store_id
         ,d.sap_product_code
         ,e.material_name
         ,d.delivery_date
         ,e.material_base_unit_code
         ,e.unit_name
;




SELECT
  material_code,
  material_name,
  material_base_unit_code,
  material_unit_code,
  unit_denominator,
  unit_molecule,
  etl_flag,
  etl_date,
  etl_time,
  ds,
  hh
 FROM udi.ods_supply_scm_material_unit_conversion_view_hh_df
 WHERE ds = '20230502' 
 --AND hh = '18' 
 AND material_code = '4001018';



SELECT
  unit_code,
  unit_name,
  etl_flag,
  etl_date,
  etl_time,
  ds,
  hh
 FROM udi.ods_supply_scm_unit_view_hh_df
 WHERE ds = '20230502' 
 --AND hh = '18'
 and  unit_code = 'L';


SELECT
            a.shop_name,
            a.shop_id,
            a.category_name,
            a.material_code,
            a.material_name,
            a.bussiness_type,
            a.source_code,
            a.status,
            a.version,
            a.check_result,
            a.check_status,
            a.recommend,
            a.recommend_unit,
            a.recommend_base,
            a.material_base_unit,
            a.inventory,
            a.count_inventory,
            a.real_out,
            a.receive_out,
            a.real_inventory,
            a.trans_inventory_all_real,
            a.truns_inventory,
            a.low_peaks,
            a.high_peaks,
            a.max_30_sales,
            a.goods_cat,
            a.turnover_day,
            a.for_qty,
            NVL(b.response_status,0) AS response_status
        FROM 
            (SELECT * 
            FROM alg_prd.ods_feishu_material_check_hf 
            WHERE hs = max_pt("alg_prd.ods_feishu_material_check_hf")
            ) a
        LEFT JOIN 
            (SELECT *
            FROM alg_prd.dwd_feishu_material_recommend_check_df  
            WHERE ds = ${calc_data}
            AND response_status = '200'
            ) b 
        ON a.shop_id = b.shop_id AND a.material_code = b.material_code AND a.version = b.version 

;

SELECT * 
            FROM alg_prd.dwd_feishu_material_check_df 
            WHERE ds = max_pt("alg_prd.dwd_feishu_material_check_df")
;

SELECT  a.customer_code -- 客户编码
                    ,b.sap_product_code -- 物料编码
                    ,a.delivery_date -- 交货日期
                    ,b.real_ship_num -- 实发数量
                    ,b.unit_no -- 物料开货单位编码
                    ,a.create_time
            FROM    (
                        SELECT  order_code -- 订单编码
                                ,customer_code -- 顾客编码
                                ,delivery_date -- 交货日期
                                ,create_time
                        FROM    udi.ods_supc_gyl_t_hi_order_hh_df
                        WHERE   ds = ${today}
                        AND     hh = ${hour} -- AND delivery_date >= TO_DATE(${today},'yyyymmdd') 
                        -- AND delivery_date < DATEADD(TO_DATE(${today},'yyyymmdd'),2,'dd')
                        AND customer_code = '0N50001197'
                    ) a
            INNER JOIN  (
                            SELECT  order_code -- 订单编码
                                    ,sap_product_code -- 物料编码
                                    ,item_status -- 物料状态
                                    ,NVL(real_ship_num,order_num) AS real_ship_num -- 实收数量
                                    ,unit_no -- 物料开货单位编码
                            FROM    udi.ods_supc_gyl_t_hi_order_item_hh_df
                            WHERE   ds = ${today}
                            AND     hh = ${hour}
                            AND sap_product_code = '4001672'
                        ) b
            ON      a.order_code = b.order_code

;

SELECT * FROM edw_prd.dwd_trd_pos_bill_di 
WHERE ds = '20230504'
AND store_name = '北京九十二店';

SELECT 
    change_type,change_type_name
FROM udi.ods_chain_scm_material_change_record_df 
WHERE ds = '20230508'
AND change_time >= CONCAT(TO_CHAR(TO_DATE(REPLACE(SUBSTR(DATEADD(TO_DATE(${today},'yyyymmdd'),-1,'mm'),1,10),'-',''),'yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
GROUP BY
change_type,change_type_name 
;
SELECT CONCAT(TO_CHAR(TO_DATE(REPLACE(SUBSTR(DATEADD(TO_DATE(${today},'yyyymmdd'),-1,'mm'),1,10),'-',''),'yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00');

SELECT * FROM alg_prd.dwd_feishu_material_check_df WHERE ds = '20230718' 
;

SELECT 
        shopid,shopname,material_code,material_name,store_code
        ,orderdate,recommendnum,recommendunit,recommendunitcode,version,status,sourcecode AS source_code
        ,GET_JSON_OBJECT(calc_log,'$.tgt_inv.target_inventory') AS safe_inventory
        ,GET_JSON_OBJECT(calc_log,'$.tgt_inv.divides') AS divides
        ,GET_JSON_OBJECT(calc_log,'$.tgt_inv.safe_day') AS safe_day
        ,GET_JSON_OBJECT(calc_log,'$.fc_inv.trans_inventory_all') AS trans_inventory_all
        ,GET_JSON_OBJECT(calc_log,'$.fc_inv.real_calc_sell') AS real_calc_sell
        ,GET_JSON_OBJECT(calc_log,'$.tgt_inv.forecast') AS forecast
        ,GET_JSON_OBJECT(calc_log,'$.real_inventory') AS real_inventory
        ,GET_JSON_OBJECT(calc_log,'$.receive') AS receive
    FROM 
        alg_prd.ads_material_recommend_num_di 
    WHERE
        ds = 'result'   
;


SELECT *
FROM alg_prd.src_feishu_material_check_di 
             WHERE ds = '2023051123'
;



--历史销量

WITH table_base AS 
    (SELECT 
        
        SUM(b.quantity) AS qty
        ,ds
    FROM
        (SELECT
            store_code,dish_type_children_code,mdm_dish_id
        FROM cmdm.dim_itm_dish
        WHERE is_delete = 'N' 
          AND dish_type IN ('1','2')
          AND ds = '20220803'
          AND dish_type_parent_name IN ('酒水')
          AND store_name IN ('西安十一店','西安二十六店','西安二店','西安十五店','西安二十九店','西安三十三店','西安三十八店','西安四十二店','西安四十七店','西安五十八店')
        ) a 
    INNER JOIN 
        (SELECT 
            dish_connect_stan_id,ds,store_code,SUM(quantity) AS quantity
        FROM edw_prd.dwd_trd_order_di 
        WHERE 
            ds >= '20220515'
        AND ds <= '20220525'
        AND (is_combo_detail IS NULL OR is_combo_detail = 'N')
        AND dish_type IN ('1', '3', '4')
        AND pos_id IN (SELECT pos_id FROM edw_prd.dwd_trd_pos_bill_di WHERE ds >= '20200101' AND pay_status='2')
        GROUP BY dish_connect_stan_id,ds,store_code
        ) b
    ON a.mdm_dish_id=b.dish_connect_stan_id
    GROUP BY 
        b.ds 
    )
SELECT * FROM table_base;

SELECT 
	user_id,
    'CN' 			AS country,
    3 				AS medal_source_type,
    2 				AS medal_type,
    COUNT(1) 		AS schedule,
    MAX(gmt_create) AS gmt_modified,
    NULL 			AS note
    --,ds
FROM udi.ods_mbr_sns_user_follow_df
WHERE ds = '${bizdate}'
AND user_id = 'n-56371260'
GROUP BY user_id
;

SELECT  a.shopname
        ,a.material_name
        ,a.recommendnum AS 旧推荐值
        ,b.recommendnum AS 新推荐值
        ,b.recommendunit
        ,a.business_type
        ,GET_JSON_OBJECT(a.calc_log,"$.route_categories")
        ,GET_JSON_OBJECT(b.calc_log,"$.route_categories")
        ,GET_JSON_OBJECT(a.calc_log,"$.category_name")
        ,GET_JSON_OBJECT(b.calc_log,"$.category_name")
        ,GET_JSON_OBJECT(a.calc_log,"$.parent_category_name")
        ,GET_JSON_OBJECT(b.calc_log,"$.parent_category_name")
        ,a.calc_log
        ,b.calc_log
FROM    (
            SELECT  *
            FROM    alg_prd.ads_material_recommend_num_di
            WHERE   ds = '20230706'
            AND version = '20230706091512'
        ) a
LEFT JOIN   (
                SELECT  *
                FROM    alg_prd.ads_material_recommend_num_di
                WHERE   ds = '20230706'
                AND version = '20230706101513'
            ) b
ON      a.shopid = b.shopid
AND     a.material_code = b.material_code
WHERE   ((a.recommendnum <> b.recommendnum) OR (GET_JSON_OBJECT(a.calc_log,"$.route_categories") <> GET_JSON_OBJECT(b.calc_log,"$.route_categories")))
;

SELECT  version
            FROM    alg_prd.ads_material_recommend_num_di
            WHERE   ds = '20230706'
            group by version
;


 SELECT 
            orderdate,shopname,a.material_code,a.material_name
            ,recommendunit
            ,NVL(round(GET_JSON_OBJECT(calc_log,'$.fc_inv.inventory') ,2),'-') AS inventory
            ,NVL(GET_JSON_OBJECT(calc_log,'$.fc_inv.trans_inventory_all') ,'-') AS trans_inventory
            ,recommendnum
            ,calc_log
        FROM 
            alg_prd.ads_material_recommend_num_di a 
        WHERE
            a.ds = 'result'
        AND a.shopname IN ('上海四十九店')
        --AND GET_JSON_OBJECT(calc_log,'$.route_categories') IN ('成品菜')
        --AND status IN ('0','3')
        ORDER BY 
            a.material_code DESC
;

SELECT  shopname,material_name,material_code,recommendnum,recommendunit,version,
    ROUND(GET_JSON_OBJECT(calc_log,'$.fc_inv.beginning_inventory'),0) AS beginning_inventory,calc_log
            FROM    alg_prd.ads_material_recommend_num_di
            WHERE   ds = '20230801'
            AND shopname = '西安三十三店'
         AND version = '20230801142021'

;

 SELECT 
    *
        FROM 
            alg_prd_dev.ads_material_recommend_num_di a 
        WHERE
            a.ds = 'result'
        GROUP BY 
        status
;






SELECT  a.shopname
        ,a.material_name
        ,a.status,b.status

FROM    (
            SELECT  *
            FROM    alg_prd.ads_material_recommend_num_di
            WHERE   ds = '20230807'
            AND version = '20230807182902'
            AND status = 1
        ) a
LEFT   JOIN   (
                SELECT  *
                FROM    alg_prd.ads_material_recommend_num_di
                WHERE   ds = '20230807'
                AND version = '20230807151513'

            ) b
ON      a.shopid = b.shopid
AND     a.material_code = b.material_code
WHERE   
a.status = 1

;


SELECT  status,count(1)
            FROM    alg_prd.ads_material_recommend_num_di
            WHERE   ds = '20230807'
            AND version = '20230807151513'
            GROUP BY status