--@exclude_input=uds.ads_itm_dish_sale_shop_mi
--@exclude_input=alg_prd.src_jxc_mat_bom_black_df
--@exclude_input=udi.src_ipms_pro_bom_material_df
--@exclude_input=alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf
--@exclude_input=udi.ods_supc_gyl_t_base_organization_hh_df
--@exclude_input=cmdm.dim_pub_store_basic
--@exclude_input=alg_prd.src_feishu_extract_material_recommend_check_df
--@exclude_input=udi.src_jxc_mard_hf
--@exclude_input=alg_prd.ads_algo_material_recommend_check_df
--@exclude_input=udi.src_chain_scm_receive_bill_detail_time11_df
--@exclude_input=udi.ods_chain_scm_material_category_rel_df
--@exclude_input=udi.ods_pcm_pro_dish_df
--@exclude_input=udi.ods_supply_td_shop_df
--@exclude_input=cmdm.dim_pub_store_basic_lite
--odps sql 
--********************************************************************--
--创建时间:2023-12-19 13:33:21
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


-- 1.0 门店＋bom (门店+bom表更新昨日最新快照) 先找到门店维表
WITH md AS 
(
    SELECT  a.pos_store_id
            ,a.store_code
            ,a.store_name
            ,NVL(b.city_id,1) AS city_id
            ,1 AS cou
    FROM    cmdm.dim_pub_store_basic_lite a --门店城市维表
    LEFT JOIN udi.ods_supply_td_shop_df b
    ON      a.store_name = b.store_name
    AND     b.ds = MAX_PT('udi.ods_supply_td_shop_df')
    WHERE   a.ds = MAX_PT('cmdm.dim_pub_store_basic_lite')
    AND     a.store_type = '大陆'
)
--门店的BOM分为下面三种
,st AS 
(
    SELECT  md.pos_store_id
            ,md.store_code
            ,md.store_name
            ,bom_relate_id
            ,dish_code
            ,3 AS rn
    FROM    udi.src_aidish_pro_bom_area_df a --各门店的BOM配置详情
    JOIN    md
    ON      a.area_name = md.store_name --门店
    WHERE   a.area_type = 3
    AND     a.ds = '${bizdate}'
    AND     a.change_status = "1"
    AND     channel_code = 'POS'
    AND     a.dr = 'N'
)
,ct AS 
(
    SELECT  md.pos_store_id
            ,md.store_code
            ,md.store_name
            ,bom_relate_id
            ,dish_code
            ,2 AS rn
    FROM    udi.src_aidish_pro_bom_area_df a
    JOIN    md
    ON      a.area_code = md.city_id --城市
    WHERE   a.area_type = 2
    AND     a.ds = '${bizdate}'
    AND     a.change_status = "1"
    AND     channel_code = 'POS'
    AND     a.dr = 'N'
)
,cou AS 
(
    SELECT  md.pos_store_id
            ,md.store_code
            ,md.store_name
            ,bom_relate_id
            ,dish_code
            ,1 AS rn
    FROM    udi.src_aidish_pro_bom_area_df AS a
    JOIN    md
    ON      IF(a.area_code = '',1,1) = md.cou --全国
    WHERE   a.area_type = 1
    AND     a.ds = '${bizdate}'
    AND     a.change_status = "1"
    AND     channel_code = 'POS'
    AND     a.dr = 'N'
)
--将所有BOM都整合起来
,d_bom_old AS 
(
    SELECT  pos_store_id
            ,store_code
            ,store_name
            ,bom_relate_id
            ,dish_code
    FROM    st
    UNION ALL
    SELECT  pos_store_id
            ,store_code
            ,store_name
            ,bom_relate_id
            ,dish_code
    FROM    ct
    UNION ALL
    SELECT  pos_store_id
            ,store_code
            ,store_name
            ,bom_relate_id
            ,dish_code
    FROM    cou
)
,d_bom AS (
    SELECT pos_store_id
            ,store_code
            ,store_name
            ,bom_relate_id
            ,dish_code
    FROM d_bom_old AS d_bom
    WHERE EXISTS(SELECT 1
                    FROM cmdm.dim_itm_dish AS dish 
                    WHERE dish.ds = MAX_PT('cmdm.dim_itm_dish')
                        AND dish.is_delete = 'N' 
                        AND dish.is_sale = 'Y'
                        AND dish.dish_code = d_bom.dish_code
                        AND dish.store_name = d_bom.store_name
                    )
)

,dish_name AS 
(
SELECT  
dish_code,
max(dish_name) as dish_name
FROM    udi.ods_pcm_pro_dish_df
WHERE   ds = MAX_PT('udi.ods_pcm_pro_dish_df')
GROUP BY dish_code
)

-- 2.0 bom+物料(bom+物料表 昨日快照 ) 找物料名称等
,mat AS 
(
    SELECT  b.bom_relate_id
            ,a.material_name AS bom_name
            ,c.category_name
            ,b.material_code
            ,MAX(b.material_name) AS material_name
    FROM    (
                SELECT  relate_id
                        ,MAX(material_name) AS material_name
                FROM    udi.src_ipms_pro_bom_material_df --bom物料集
                WHERE   ds = MAX_PT('udi.src_ipms_pro_bom_material_df')
                AND     dr = 'N'
                GROUP BY relate_id
            ) a
    LEFT JOIN  (
                    SELECT  bom_relate_id
                            ,materia_relate_id
                            ,material_code
                            ,material_name
                    FROM    udi.src_aidish_pro_bom_stock_consume_df --库存消耗 主表
                    WHERE   ds = '${bizdate}'
                    AND     status = 'Y'
                    AND     dr = 'N'
                ) b
    ON      a.relate_id = b.materia_relate_id
    LEFT JOIN   (
                    SELECT  material_code
                            ,MAX(category_name) AS category_name
                    FROM    udi.ods_chain_scm_material_category_rel_df
                    WHERE   ds = MAX_PT("udi.ods_chain_scm_material_category_rel_df")
                    GROUP BY material_code
                ) c
    ON      b.material_code = c.material_code
    GROUP BY b.bom_relate_id
             ,a.material_name
             ,c.category_name
             ,b.material_code
)

-- 3.0 门店+物料（13点拿之前的数据，所以，门店 + 物料会超前半天）
,sh as (
--最近收货、收货量、昨日到货、近一周开货量
SELECT 
cal_day
,a.shop_id
,a.material_id
,receive_time_recent
,ROUND(nvl(receive_num_recent,0),2) AS receive_num_recent
-- ,ROUND(nvl(receive_num_bizdate,0),2) AS  receive_num_bizdate
,ROUND(nvl(receive_num_week,0),2) AS receive_num_week
,a.unit_type
FROM 
(
SELECT  
        '${bizdate}' AS cal_day
        ,shop_id
        ,material_id
        ,receive_time AS receive_time_recent
        ,receive_num AS receive_num_recent
        ,unit_type
FROM 
(
SELECT  shop_id
        ,material_id
        ,receive_time
        ,receive_num
        ,unit_type
        ,ROW_NUMBER() OVER(PARTITION BY shop_id,material_id ORDER BY receive_time DESC ) AS rn 
FROM 
(
SELECT  shop_id
        ,material_id
        ,SUBSTR(receive_time,1,10) AS receive_time
        ,SUM(receive_num) AS receive_num
        ,unit_type
FROM    (
            SELECT  material_id
                    ,receive_bill_id
                    ,nvl(receive_time,'-') AS receive_time
                    ,NVL(receive_num,0) AS receive_num
                    ,unit_type
            FROM    udi.src_chain_scm_receive_bill_detail_time11_df --收货单明细 
            WHERE   ds = MAX_PT("udi.src_chain_scm_receive_bill_detail_time11_df") --每小时跑一次
            AND     (
                        (
                                    open_bill_status != "cancel"
                                    AND     consignment_order_id IS NULL
                        )
                        OR      (
                                    consignment_order_item_status != "CANCEL"
                                    AND     consignment_order_id IS NOT NULL
                        )
            )
        ) a
JOIN    (
            SELECT  shop_id
                    ,receive_bill_id
            FROM    udi.src_chain_scm_receive_bill_time11_df --收货主表 --依赖13.跑的（22.也跑一次但不依赖不管）
            WHERE   ds = '${bizdate}'
        ) b
ON      a.receive_bill_id = b.receive_bill_id
GROUP BY shop_id
         ,material_id
         ,SUBSTR(receive_time,1,10)
         ,unit_type 
))
WHERE rn = 1
) a   
LEFT JOIN  --近一周
(
SELECT  shop_id
        ,material_id
        ,SUM(receive_num) AS receive_num_week
        ,unit_type
FROM    (
            SELECT  material_id
                    ,receive_bill_id
                    ,nvl(receive_time,'-') AS receive_time
                    ,NVL(receive_num,0) AS receive_num
                    ,unit_type
                    ,REPLACE(SUBSTR(receive_time,1,10),'-','')
            FROM    udi.src_chain_scm_receive_bill_detail_time11_df --收货单明细 
            WHERE   ds = MAX_PT("udi.src_chain_scm_receive_bill_detail_time11_df")
            AND     (
                        (
                                    open_bill_status != "cancel"
                                    AND     consignment_order_id IS NULL
                        )
                        OR      (
                                    consignment_order_item_status != "CANCEL"
                                    AND     consignment_order_id IS NOT NULL
                        )
            )
            AND REPLACE(SUBSTR(receive_time,1,10),'-','') BETWEEN TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-5,'dd'),'yyyymmdd') AND TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),1,'dd'),'yyyymmdd')
        ) a
JOIN    (
            SELECT  shop_id
                    ,receive_bill_id
            FROM    udi.src_chain_scm_receive_bill_time11_df --收货主表
            WHERE   ds = '${bizdate}'
        ) b
ON      a.receive_bill_id = b.receive_bill_id
GROUP BY shop_id
         ,material_id
         ,unit_type  
) c  
on a.shop_id = c.shop_id AND a.material_id = c.material_id
)
,kb AS (
SELECT 
store_code
,material_code
,ROUND(trans_inventory_all,2) AS trans_inventory_all --今日在途
,ROUND(add_last1,2) AS  add_last1
,ROUND(open_num_low,2) AS open_num_low
,ROUND(open_num_high,2) AS open_num_high
,ROUND(reduce_last1,2) AS reduce_last1
FROM 
alg_prd.ads_algo_material_recommend_check_df
WHERE 
ds = MAX_PT("alg_prd.ads_algo_material_recommend_check_df")
)
,hb AS (
----海豹期初库存
SELECT  shop_id
        ,material_code
        ,surplus_available_stock AS hb_kc
FROM    alg_prd.dws_stock_goods_inventory_snapshot_hh_df
WHERE   ds = MAX_PT("alg_prd.dws_stock_goods_inventory_snapshot_hh_df")
)
,sap AS (
--sap期初库存
SELECT 
pos_store_id
,material_code
,labst
FROM 
(
SELECT  werks AS sap_store_code
        ,REPLACE(matnr,'00000000000','') AS material_code
        ,labst
FROM    udi.src_jxc_mard_hf
WHERE   hs = MAX_PT("udi.src_jxc_mard_hf")
AND     mandt = 800
) a 
LEFT JOIN 
(
SELECT
pos_store_id
,store_code	
,sap_store_id
FROM    cmdm.dim_pub_store_basic_lite --门店城市维表
WHERE ds = MAX_PT("cmdm.dim_pub_store_basic_lite") 
) b  
ON a.sap_store_code = b.sap_store_id
)
,znkhmd AS (
--有的就是智能开货门店
SELECT  DISTINCT b.store_name
FROM    (
            SELECT  *
            FROM    alg_prd.src_feishu_extract_material_recommend_check_df
            WHERE   SUBSTR(hs,1,8) = '${bizdate}'
        ) a
JOIN    (
            SELECT  *
            FROM    alg_prd.ads_algo_material_recommend_check_df
            WHERE   SUBSTR(ds,1,8) = '${bizdate}'
        ) b
ON      a.data_id = b.data_id
)
,sku AS (
--蜀海sku
SELECT  b.store_code
        ,a.sap_code AS material_code
        ,sku_code
        ,sku_name
FROM    (
            SELECT  customer_code
                    ,sap_code
                    ,sku_code
                    ,sku_name
            FROM    alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf
            WHERE   ds = MAX_PT('alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf')
            AND     status = 1
            GROUP BY customer_code
                     ,sap_code
                     ,sku_code
                     ,sku_name
        ) a
JOIN    (
            SELECT  store_code
                    ,pos_store_id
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
        ) b
ON      a.customer_code = b.code
)
,if_sj AS (
SELECT
  pos_store_id,
  store_name,
  dish_code,
  dish_name,
  is_delete,
  is_sale,
  dish_type_children_name
 FROM cmdm.dim_itm_dish
 WHERE ds = MAX_PT('cmdm.dim_itm_dish') 
 AND is_delete = 'N'
 AND is_sale = 'Y'
 AND dish_type_children_name NOT IN ("底料调料","底料及礼盒","方便菜肴","即食火锅","捞冰室","手调饮品","特色周边","自选类") 
)
,zh AS (
    SELECT store_code,
    dish_code,
    SUM(CASE 
		WHEN standard_name = '半份' or standard_name = '拼锅' THEN pay_quantity/2 
        WHEN standard_name = '四宫格' or standard_name = '小锅' THEN pay_quantity/4
		ELSE pay_quantity
	END)                                     AS zh_qty
FROM uds.ads_itm_dish_sale_shop_mi
WHERE ms = MAX_PT('uds.ads_itm_dish_sale_shop_mi')
  AND busi_date = '${bizdate}'
GROUP BY store_code,
    dish_code
)
INSERT OVERWRITE TABLE alg_prd.dwd_jxc_bom_warning_di PARTITION (ds='${bizdate}') 
SELECT  
'${bizdate}' AS cal_day
,IF (znkhmd.store_name IS NOT NULL ,'是'，'否') AS if_znkhmd
,d_bom.store_name
,d_bom.dish_code
,dish_name.dish_name
,mat.bom_name
,mat.category_name
,mat.material_code
,mat.material_name
,IF(sku.sku_name IS null,'不可开货','可开货') AS if_kh
,sh.receive_time_recent
,sh.receive_num_recent
,kb.trans_inventory_all --今日在途
,kb.add_last1
,sh.receive_num_week
,kb.open_num_low
,kb.open_num_high
,kb.reduce_last1
,hb.hb_kc
,sap.labst
,sh.unit_type
,zh.zh_qty
FROM    mat
LEFT JOIN    d_bom
ON      d_bom.bom_relate_id = mat.bom_relate_id
LEFT JOIN dish_name
ON      d_bom.dish_code = dish_name.dish_code
LEFT JOIN    sh
on      d_bom.pos_store_id = sh.shop_id AND mat.material_code = sh.material_id
LEFT JOIN    kb
on      d_bom.store_code = kb.store_code AND mat.material_code = kb.material_code
LEFT JOIN    hb
on      d_bom.pos_store_id = hb.shop_id AND mat.material_code = hb.material_code
LEFT JOIN    sap
on      d_bom.pos_store_id = sap.pos_store_id AND mat.material_code = sap.material_code
LEFT  JOIN    znkhmd
on      d_bom.store_name = znkhmd.store_name
LEFT JOIN sku
on      d_bom.store_code = sku.store_code AND mat.material_code = sku.material_code
LEFT JOIN    if_sj
on      d_bom.pos_store_id = if_sj.pos_store_id AND d_bom.dish_code = if_sj.dish_code
LEFT JOIN zh 
       ON d_bom.store_code = zh.store_code
      AND d_bom.dish_code = zh.dish_code
WHERE mat.material_code 
        NOT IN (SELECT split_part(txzt_text,',',1) 
            FROM (SELECT REPLACE(REPLACE(REPLACE(REPLACE(txzt_text,'[',''),'\'',''),']',''),' ','') AS txzt_text
                        FROM alg_prd.src_jxc_mat_bom_black_df 
                        WHERE ds = MAX_PT('alg_prd.src_jxc_mat_bom_black_df')))
AND NVL(d_bom.dish_code,'') NOT IN (SELECT dish_code
            FROM cmdm.dim_itm_dish 
            WHERE ds = MAX_PT('cmdm.dim_itm_dish')
            AND dish_type_children_name IN ('底料调料','底料及礼盒','方便菜肴','即食火锅','捞冰室','手调饮品','特色周边'))
--AND d_bom.store_name = '重庆一店'
;
