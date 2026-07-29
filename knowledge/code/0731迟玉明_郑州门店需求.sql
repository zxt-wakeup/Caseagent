CPCKH("FRCKH-CPCKH", "成品菜开货", "FRCKH-CPCKH", "成品菜开货",2),

TGKH("FRCKH-TCKH", "团餐开货", "FRCKH-TCKH", "团餐开货",3),

YGCKH("FRCKH-YGCKH", "员工餐开货", "FRCKH-YGCKH", "员工餐开货",4),

ZGKH("FRCKH-ZGKC", "直购开货", "FRCKH-ZGKC", "直购开货",5),

RCKH("RCKH", "常规要货", "RCKH", "常规要货",1),

DZLKC("FRCKH-DZLKC", "大宗零库存", "FRCKH-DZLKC", "大宗零库存", 6),

PQLKC("FRCKH-PQDZLKC", "片区零库存", "FRCKH-PQDZLKC", "片区零库存", 7),

DZZH("FRCKH-DZZHKH", "大宗杂货(已营业门店)", "FRCKH-DZZHKH", "大宗杂货(已营业门店)", 8),
NDZZHKH("FRCKH-NDZZHKH", "大宗杂货(未营业门店)", "FRCKH-NDZZHKH", "大宗杂货(未营业门店)", 9),

gyl_t_hi_order#order_storage_type
gyl_t_hi_order_item

CANCEL("cancel", "已取消"),
DELIVERY("delivery", "配送中"),
FAIL("fail", "下单失败"),
INIT("init", "待处理"),
READY("ready", "备货中"),
RECEIPT("receipt", "已签收"),
REJECT("reject", "已驳回"),
gyl_t_hi_order#order_status


----郑州所有门店开货种类数
    SELECT  mat_type.parent_category_name AS "种类名称"
            ,COUNT(DISTINCT b.sap_product_code) AS "开货种类"
            ,COUNT(DISTINCT a.customer_name) AS "门店数"            
    FROM    (
                SELECT  order_code
                        ,customer_code
                        ,create_time
                        ,customer_name
                        ,TO_CHAR(create_time,'yyyymmdd') AS order_data
                        ,order_status
                FROM    udi.ods_supc_gyl_t_hi_order_hh_df
                WHERE   ds = '${today}'
                AND     hh = (
                            SELECT  MAX(CAST(hh AS INT))
                            FROM    udi.ods_supc_gyl_t_hi_order_hh_df
                            WHERE   ds = '${today}'
                        )
                AND     order_status <> 'cancel'
                AND     order_storage_type NOT IN ('FRCKH-DZZHKH','FRCKH-NDZZHKH') --剔除大宗杂货
                AND     customer_name LIKE '%郑州%'
                AND     TO_CHAR(create_time,'yyyymmdd') LIKE '202506%'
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
                ) b
    ON      a.order_code = b.order_code --GROUP BY a.customer_code,b.sap_product_code,order_data 
    JOIN udi.ods_chain_scm_material_category_rel_df AS mat_type
    ON b.sap_product_code = mat_type.material_code
    AND mat_type.ds = MAX_PT('udi.ods_chain_scm_material_category_rel_df')
GROUP BY  mat_type.parent_category_name
;
--郑州智能开货门店6月份开货种类数
WITH 
tb AS (SELECT  x.pos_store_id,
                    x.shop_name,
                    x.material_code,
                    z.material_name
                FROM
                    (
                    ---单独配置物料
                    SELECT
                        a.shop_id AS pos_store_id,
                        a.shop_name,
                        a.material_code
                    FROM
                        alg_prd.src_jxc_scm_open_goods_shop_material_df a
                    WHERE
                        a.deleted = 0 
                        AND a.ds = MAX_PT('alg_prd.src_jxc_scm_open_goods_shop_material_df')
                    UNION
                    ----配置物料分类
                    SELECT
                        c.shop_id,
                        c.shop_name,
                        d.material_code
                    FROM
                        alg_prd.src_jxc_scm_open_goods_shop_category_df c
                        INNER JOIN alg_prd.src_jxc_scm_material_category_rel_df d 
                                ON c.category_id = d.category_id 
                            AND d.ds = MAX_PT('alg_prd.src_jxc_scm_material_category_rel_df')

                    WHERE c.deleted = 0 
                        AND c.type = 0 
                        AND c.ds = MAX_PT('alg_prd.src_jxc_scm_open_goods_shop_category_df')
                    ) X
                    LEFT JOIN alg_prd.src_jxc_scm_material_unit_conversion_df z
                            ON x.material_code = z.material_code
                        AND z.ds = MAX_PT('alg_prd.src_jxc_scm_material_unit_conversion_df')
                    LEFT JOIN alg_prd.src_jxc_scm_unit_df w 
                            ON z.material_base_unit_code = w.unit_code 
                        AND w.ds = MAX_PT('alg_prd.src_jxc_scm_unit_df')
                WHERE
                    NOT EXISTS (
                            SELECT
                                1 
                            FROM
                                alg_prd.src_jxc_scm_open_goods_shop_material_df y
                            WHERE
                                x.pos_store_id = y.shop_id 
                                AND x.material_code = y.material_code 
                                AND y.black_list_status = 1 
                                AND y.deleted = 0 
                                AND y.ds = MAX_PT('alg_prd.src_jxc_scm_open_goods_shop_material_df')
                                ) 
                GROUP BY
                    x.pos_store_id,
                    x.shop_name,
                    x.material_code,
                    z.material_name
)
,st AS 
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
)
SELECT  mat_type.parent_category_name AS "种类名称"
            ,COUNT(DISTINCT b.sap_product_code) AS "开货种类"
            ,COUNT(DISTINCT a.customer_name) AS "门店数"            
    FROM    (
                SELECT  order_code
                        ,customer_code
                        ,create_time
                        ,customer_name
                        ,TO_CHAR(create_time,'yyyymmdd') AS order_data
                        ,order_status
                FROM    udi.ods_supc_gyl_t_hi_order_hh_df
                WHERE   ds = '${today}'
                AND     hh = (
                            SELECT  MAX(CAST(hh AS INT))
                            FROM    udi.ods_supc_gyl_t_hi_order_hh_df
                            WHERE   ds = '${today}'
                        )
                AND     order_status <> 'cancel'
                AND     order_storage_type NOT IN ('FRCKH-DZZHKH','FRCKH-NDZZHKH') --剔除大宗杂货
                AND     customer_name LIKE '%郑州%'
                AND     TO_CHAR(create_time,'yyyymmdd') LIKE '202506%'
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
                ) b
    ON      a.order_code = b.order_code --GROUP BY a.customer_code,b.sap_product_code,order_data 
    JOIN udi.ods_chain_scm_material_category_rel_df AS mat_type
    ON b.sap_product_code = mat_type.material_code
    AND mat_type.ds = MAX_PT('udi.ods_chain_scm_material_category_rel_df')
    JOIN st
      ON a.customer_code = st.customer_code
    AND st.store_name LIKE '%郑州%'
    JOIN tb
    ON b.sap_product_code = tb.material_code
    AND st.shop_id = tb.pos_store_id
GROUP BY  mat_type.parent_category_name
;

---郑州菜品转物料售卖金额

WITH 
znmd AS (SELECT  x.pos_store_id,
                    x.shop_name,
                    x.material_code,
                    z.material_name
                FROM
                    (
                    ---单独配置物料
                    SELECT
                        a.shop_id AS pos_store_id,
                        a.shop_name,
                        a.material_code
                    FROM
                        alg_prd.src_jxc_scm_open_goods_shop_material_df a
                    WHERE
                        a.deleted = 0 
                        AND a.ds = MAX_PT('alg_prd.src_jxc_scm_open_goods_shop_material_df')
                    UNION
                    ----配置物料分类
                    SELECT
                        c.shop_id,
                        c.shop_name,
                        d.material_code
                    FROM
                        alg_prd.src_jxc_scm_open_goods_shop_category_df c
                        INNER JOIN alg_prd.src_jxc_scm_material_category_rel_df d 
                                ON c.category_id = d.category_id 
                            AND d.ds = MAX_PT('alg_prd.src_jxc_scm_material_category_rel_df')

                    WHERE c.deleted = 0 
                        AND c.type = 0 
                        AND c.ds = MAX_PT('alg_prd.src_jxc_scm_open_goods_shop_category_df')
                    ) X
                    LEFT JOIN alg_prd.src_jxc_scm_material_unit_conversion_df z
                            ON x.material_code = z.material_code
                        AND z.ds = MAX_PT('alg_prd.src_jxc_scm_material_unit_conversion_df')
                    LEFT JOIN alg_prd.src_jxc_scm_unit_df w 
                            ON z.material_base_unit_code = w.unit_code 
                        AND w.ds = MAX_PT('alg_prd.src_jxc_scm_unit_df')
                WHERE
                    NOT EXISTS (
                            SELECT
                                1 
                            FROM
                                alg_prd.src_jxc_scm_open_goods_shop_material_df y
                            WHERE
                                x.pos_store_id = y.shop_id 
                                AND x.material_code = y.material_code 
                                AND y.black_list_status = 1 
                                AND y.deleted = 0 
                                AND y.ds = MAX_PT('alg_prd.src_jxc_scm_open_goods_shop_material_df')
                                ) 
                GROUP BY
                    x.pos_store_id,
                    x.shop_name,
                    x.material_code,
                    z.material_name
)
,sto AS(
    SELECT b.store_code
    FROM znmd AS a
    JOIN cmdm.dim_pub_store_basic AS b
      ON a.pos_store_id = b.pos_store_id
    AND b.ds = MAX_PT('cmdm.dim_pub_store_basic')
    group by b.store_code
),
------门店区域BOM
md AS (SELECT a.store_code,a.pos_store_id,a.store_name,NVL(b.city_id,1) AS city_id,1 AS cou
         FROM cmdm.dim_pub_store_basic_lite a
         LEFT JOIN udi.ods_supply_td_shop_df AS b
            ON a.store_name = b.store_name
           AND b.ds = MAX_PT('udi.ods_supply_td_shop_df')
         WHERE a.ds = MAX_PT('cmdm.dim_pub_store_basic_lite')
           AND a.store_type = '大陆')
,st AS (
    SELECT --门店
        md.store_code,md.store_name,bom_relate_id,dish_code
        ,3 AS rn --将门店级别设置为3
    FROM 
        udi.src_aidish_pro_bom_area_df AS a --bom区域
    JOIN md
    ON a.area_code = md.pos_store_id
    WHERE a.area_type = 3 --在BOM区域表中查找出门店级别
    AND a.ds = '${bizdate}' 
    AND a.change_status = "1" 
    --AND a.nation_code = 'CN'
    AND channel_code = 'POS'
    AND a.dr ='N')
,ct AS (SELECT --城市
        md.store_code,bom_relate_id,dish_code
        ,2 AS rn
    FROM 
        udi.src_aidish_pro_bom_area_df AS a
    JOIN md
    ON a.area_code = md.city_id
    WHERE a.area_type = 2
    AND a.ds = '${bizdate}'
    AND a.change_status = "1" 
    --AND a.nation_code = 'CN'
    AND channel_code = 'POS'
    AND a.dr ='N')
,cou AS (SELECT --全国
        md.store_code,bom_relate_id,dish_code
        ,1 AS rn 
    FROM 
        udi.src_aidish_pro_bom_area_df AS a
    JOIN md
    ON IF(a.area_code = '',1,1) = md.cou
    WHERE a.area_type = 1
    AND a.ds = '${bizdate}'
    AND a.change_status = "1" 
    --AND a.nation_code = 'CN'
    AND channel_code = 'POS'
    AND a.dr ='N')
,d_bom AS (
    SELECT store_code,bom_relate_id,dish_code,rn FROM st --门店
    UNION ALL
    SELECT store_code,bom_relate_id,dish_code,rn FROM ct
    UNION ALL
    SELECT store_code,bom_relate_id,dish_code,rn FROM cou
)
------优先级
, priority AS (
    SELECT store_code,material_code,dish_unicode,materia_relate_id 
        FROM alg_prd.dwd_material_relate_priority_df
    WHERE ds = MAX_PT ("alg_prd.dwd_material_relate_priority_df")
    AND rn = 1
) 
,tb_fgd AS (SELECT store_code,dish_code,dish_unicode,material_code
            FROM (SELECT a.store_code,a.dish_code,b.material_code,b.material_name,b.standard_name,b.stock_usage
                    ,b.stock_unit_code,b.stock_unit --物料单位
                    ,b.dish_unicode,b.standard_relate_id  ,materia_relate_id,priority
                    ,ROW_NUMBER() OVER(PARTITION BY a.store_code,dish_unicode,b.material_code ORDER BY CAST (b.stock_usage AS INT) DESC) rn1
                FROM 
                    (SELECT 
                        store_code,bom_relate_id,dish_code
                        ,ROW_NUMBER() OVER(PARTITION BY store_code,dish_code ORDER BY rn DESC) rn 
                    FROM 
                        d_bom
                    ) a 
                INNER JOIN 
                    (SELECT 
                        bom_relate_id,materia_relate_id,material_code,material_name,standard_name,standard_relate_id
                        ,stock_usage,stock_unit,stock_unit_code,dish_unicode
                        ,priority
                        -- ,ROW_NUMBER() OVER(PARTITION BY dish_unicode,materia_relate_id ORDER BY CAST (priority AS INT) DESC) rn1
                    FROM 
                        udi.src_aidish_pro_bom_stock_consume_df 
                    WHERE 
                        ds = '${bizdate}' AND status = 'Y' AND dr ='N'
                    ) b
                ON  a.bom_relate_id = b.bom_relate_id
                AND a.rn = 1
                -- AND b.rn = 1
                )
    WHERE rn1 = 1
    GROUP BY store_code,dish_code,material_code,dish_unicode
    )
,mat_hz AS (
        SELECT tb_fgd.store_code
                ,tb_fgd.dish_unicode
                --,tb_fgd.material_code
                ,COUNT(DISTINCT mat_type.parent_category_name) AS mat_type_cnt
            FROM tb_fgd
                JOIN udi.ods_chain_scm_material_category_rel_df AS mat_type
                ON tb_fgd.material_code = mat_type.material_code
                AND mat_type.ds = MAX_PT('udi.ods_chain_scm_material_category_rel_df')
            WHERE tb_fgd.store_code IN (SELECT store_code 
                                        FROM cmdm.dim_pub_store_basic 
                                        WHERE ds = MAX_PT('cmdm.dim_pub_store_basic')
                                        AND store_name LIKE '%郑州%'
                                        )
            GROUP BY tb_fgd.store_code
                ,tb_fgd.dish_unicode
)
,mat_hz1 AS (
        SELECT tb_fgd.store_code
                ,tb_fgd.dish_unicode
                ,mat_type.parent_category_name
            FROM tb_fgd
                JOIN udi.ods_chain_scm_material_category_rel_df AS mat_type
                ON tb_fgd.material_code = mat_type.material_code
                AND mat_type.ds = MAX_PT('udi.ods_chain_scm_material_category_rel_df')
            WHERE tb_fgd.store_code IN (SELECT store_code 
                                        FROM cmdm.dim_pub_store_basic 
                                        WHERE ds = MAX_PT('cmdm.dim_pub_store_basic')
                                        AND store_name LIKE '%郑州%'
                                        )
            GROUP BY tb_fgd.store_code
                ,tb_fgd.dish_unicode
                ,mat_type.parent_category_name
)
,mat_ty AS (
    SELECT mat_hz1.store_code
      ,mat_hz1.dish_unicode
      ,mat_hz1.parent_category_name
      ,mat_hz.mat_type_cnt
FROM mat_hz1
JOIN mat_hz
  ON mat_hz1.store_code = mat_hz.store_code
   AND mat_hz1.dish_unicode = mat_hz.dish_unicode
)
,pay AS (
    SELECT a.store_code
      ,a.dish_unicode
      ,SUM(pay_money) AS pay_money
FROM uds.ads_itm_dish_sale_shop_mi AS a
JOIN alg_prd.dwd_dish_basck_classify_df AS b
  ON a.dish_code = b.dish_code
 AND a.store_code = b.store_code
 AND b.ds = MAX_PT('alg_prd.dwd_dish_basck_classify_df')
WHERE a.ms = '202506'
  AND a.store_name LIKE '%郑州%'
group by a.store_code
      ,a.dish_unicode
)
SELECT mat_ty.parent_category_name
      ,SUM(pay.pay_money/mat_type_cnt) AS "实收金额"
FROM pay
JOIN mat_ty
  ON mat_ty.store_code = pay.store_code
   AND mat_ty.dish_unicode = pay.dish_unicode
WHERE EXISTS(SELECT 1 FROM sto WHERE mat_ty.store_code = sto.store_code)
GROUP BY mat_ty.parent_category_name
;


---郑州菜品售卖总金额
WITH 
znmd AS (SELECT  x.pos_store_id,
                    x.shop_name,
                    x.material_code,
                    z.material_name
                FROM
                    (
                    ---单独配置物料
                    SELECT
                        a.shop_id AS pos_store_id,
                        a.shop_name,
                        a.material_code
                    FROM
                        alg_prd.src_jxc_scm_open_goods_shop_material_df a
                    WHERE
                        a.deleted = 0 
                        AND a.ds = MAX_PT('alg_prd.src_jxc_scm_open_goods_shop_material_df')
                    UNION
                    ----配置物料分类
                    SELECT
                        c.shop_id,
                        c.shop_name,
                        d.material_code
                    FROM
                        alg_prd.src_jxc_scm_open_goods_shop_category_df c
                        INNER JOIN alg_prd.src_jxc_scm_material_category_rel_df d 
                                ON c.category_id = d.category_id 
                            AND d.ds = MAX_PT('alg_prd.src_jxc_scm_material_category_rel_df')

                    WHERE c.deleted = 0 
                        AND c.type = 0 
                        AND c.ds = MAX_PT('alg_prd.src_jxc_scm_open_goods_shop_category_df')
                    ) X
                    LEFT JOIN alg_prd.src_jxc_scm_material_unit_conversion_df z
                            ON x.material_code = z.material_code
                        AND z.ds = MAX_PT('alg_prd.src_jxc_scm_material_unit_conversion_df')
                    LEFT JOIN alg_prd.src_jxc_scm_unit_df w 
                            ON z.material_base_unit_code = w.unit_code 
                        AND w.ds = MAX_PT('alg_prd.src_jxc_scm_unit_df')
                WHERE
                    NOT EXISTS (
                            SELECT
                                1 
                            FROM
                                alg_prd.src_jxc_scm_open_goods_shop_material_df y
                            WHERE
                                x.pos_store_id = y.shop_id 
                                AND x.material_code = y.material_code 
                                AND y.black_list_status = 1 
                                AND y.deleted = 0 
                                AND y.ds = MAX_PT('alg_prd.src_jxc_scm_open_goods_shop_material_df')
                                ) 
                GROUP BY
                    x.pos_store_id,
                    x.shop_name,
                    x.material_code,
                    z.material_name
)
,sto AS(
    SELECT b.store_code
          ,MAX(b.store_name) AS store_name
    FROM znmd AS a
    JOIN cmdm.dim_pub_store_basic AS b
      ON a.pos_store_id = b.pos_store_id
    AND b.ds = MAX_PT('cmdm.dim_pub_store_basic')
    group by b.store_code
)
SELECT dish_code,dish_name,SUM(pay_money)
FROM uds.ads_itm_dish_sale_shop_mi AS a 
WHERE ms = '202506'
  --AND store_name LIKE '%郑州%'
  AND EXISTS(SELECT 1 FROM sto WHERE a.store_code = sto.store_code AND sto.store_name like '%郑州%')
  AND NOT EXISTS (SELECT 1 FROM alg_prd.dwd_dish_basck_classify_df AS b 
            WHERE  a.store_code = b.store_code
            AND a.dish_code = b.dish_code
                    AND b.ds = MAX_PT('alg_prd.dwd_dish_basck_classify_df'))
group by dish_code,dish_name
;
---菜品BOM对应物料
WITH  
md AS (SELECT a.store_code,a.pos_store_id,a.store_name,NVL(b.city_id,1) AS city_id,1 AS cou
         FROM cmdm.dim_pub_store_basic_lite a
         LEFT JOIN udi.ods_supply_td_shop_df AS b
            ON a.store_name = b.store_name
           AND b.ds = MAX_PT('udi.ods_supply_td_shop_df')
         WHERE a.ds = MAX_PT('cmdm.dim_pub_store_basic_lite')
           AND a.store_type = '大陆')
,st AS (
    SELECT --门店
        md.store_code,md.store_name,bom_relate_id,dish_code
        ,3 AS rn --将门店级别设置为3
    FROM 
        udi.src_aidish_pro_bom_area_df AS a --bom区域
    JOIN md
    ON a.area_code = md.pos_store_id
    WHERE a.area_type = 3 --在BOM区域表中查找出门店级别
    AND a.ds = '${bizdate}' 
    AND a.change_status = "1" 
    --AND a.nation_code = 'CN'
    AND channel_code = 'POS'
    AND a.dr ='N')
,ct AS (SELECT --城市
        md.store_code,bom_relate_id,dish_code
        ,2 AS rn
    FROM 
        udi.src_aidish_pro_bom_area_df AS a
    JOIN md
    ON a.area_code = md.city_id
    WHERE a.area_type = 2
    AND a.ds = '${bizdate}'
    AND a.change_status = "1" 
    --AND a.nation_code = 'CN'
    AND channel_code = 'POS'
    AND a.dr ='N')
,cou AS (SELECT --全国
        md.store_code,bom_relate_id,dish_code
        ,1 AS rn 
    FROM 
        udi.src_aidish_pro_bom_area_df AS a
    JOIN md
    ON IF(a.area_code = '',1,1) = md.cou
    WHERE a.area_type = 1
    AND a.ds = '${bizdate}'
    AND a.change_status = "1" 
    --AND a.nation_code = 'CN'
    AND channel_code = 'POS'
    AND a.dr ='N')
,d_bom AS (
    SELECT store_code,bom_relate_id,dish_code,rn FROM st --门店
    UNION ALL
    SELECT store_code,bom_relate_id,dish_code,rn FROM ct
    UNION ALL
    SELECT store_code,bom_relate_id,dish_code,rn FROM cou
)
------优先级
, priority AS (
    SELECT store_code,material_code,dish_unicode,materia_relate_id 
        FROM alg_prd.dwd_material_relate_priority_df
    WHERE ds = MAX_PT ("alg_prd.dwd_material_relate_priority_df")
    AND rn = 1
) 
,tb_fgd AS (SELECT store_code,dish_code,dish_unicode,material_code,MAX(material_name) AS material_name
            FROM (SELECT a.store_code,a.dish_code,b.material_code,b.material_name,b.standard_name,b.stock_usage
                    ,b.stock_unit_code,b.stock_unit --物料单位
                    ,b.dish_unicode,b.standard_relate_id  ,materia_relate_id,priority
                    ,ROW_NUMBER() OVER(PARTITION BY a.store_code,dish_unicode,b.material_code ORDER BY CAST (b.stock_usage AS INT) DESC) rn1
                FROM 
                    (SELECT 
                        store_code,bom_relate_id,dish_code
                        ,ROW_NUMBER() OVER(PARTITION BY store_code,dish_code ORDER BY rn DESC) rn 
                    FROM 
                        d_bom
                    ) a 
                INNER JOIN 
                    (SELECT 
                        bom_relate_id,materia_relate_id,material_code,material_name,standard_name,standard_relate_id
                        ,stock_usage,stock_unit,stock_unit_code,dish_unicode
                        ,priority
                        -- ,ROW_NUMBER() OVER(PARTITION BY dish_unicode,materia_relate_id ORDER BY CAST (priority AS INT) DESC) rn1
                    FROM 
                        udi.src_aidish_pro_bom_stock_consume_df 
                    WHERE 
                        ds = '${bizdate}' AND status = 'Y' AND dr ='N'
                    ) b
                ON  a.bom_relate_id = b.bom_relate_id
                AND a.rn = 1
                -- AND b.rn = 1
                )
    WHERE rn1 = 1
    GROUP BY store_code,dish_code,material_code,dish_unicode
    )
        SELECT tb_fgd.dish_unicode
                ,tb_fgd.material_code
                ,MAX(material_name)
                ,mat_type.parent_category_name
            FROM tb_fgd
                JOIN udi.ods_chain_scm_material_category_rel_df AS mat_type
                ON tb_fgd.material_code = mat_type.material_code
                AND mat_type.ds = MAX_PT('udi.ods_chain_scm_material_category_rel_df')
            WHERE tb_fgd.store_code IN (SELECT store_code 
                                        FROM cmdm.dim_pub_store_basic 
                                        WHERE ds = MAX_PT('cmdm.dim_pub_store_basic')
                                        AND store_name LIKE '%郑州%'
                                        )
            GROUP BY  tb_fgd.dish_unicode
                ,tb_fgd.material_code
                ,mat_type.parent_category_name
;

----找不到BOM的菜品

WITH 
------门店区域BOM
md AS (SELECT a.store_code,a.pos_store_id,a.store_name,NVL(b.city_id,1) AS city_id,1 AS cou
         FROM cmdm.dim_pub_store_basic_lite a
         LEFT JOIN udi.ods_supply_td_shop_df AS b
            ON a.store_name = b.store_name
           AND b.ds = MAX_PT('udi.ods_supply_td_shop_df')
         WHERE a.ds = MAX_PT('cmdm.dim_pub_store_basic_lite')
           AND a.store_type = '大陆')
,st AS (
    SELECT --门店
        md.store_code,md.store_name,bom_relate_id,dish_code
        ,3 AS rn --将门店级别设置为3
    FROM 
        udi.src_aidish_pro_bom_area_df AS a --bom区域
    JOIN md
    ON a.area_code = md.pos_store_id
    WHERE a.area_type = 3 --在BOM区域表中查找出门店级别
    AND a.ds = '${bizdate}' 
    AND a.change_status = "1" 
    --AND a.nation_code = 'CN'
    AND channel_code = 'POS'
    AND a.dr ='N')
,ct AS (SELECT --城市
        md.store_code,bom_relate_id,dish_code
        ,2 AS rn
    FROM 
        udi.src_aidish_pro_bom_area_df AS a
    JOIN md
    ON a.area_code = md.city_id
    WHERE a.area_type = 2
    AND a.ds = '${bizdate}'
    AND a.change_status = "1" 
    --AND a.nation_code = 'CN'
    AND channel_code = 'POS'
    AND a.dr ='N')
,cou AS (SELECT --全国
        md.store_code,bom_relate_id,dish_code
        ,1 AS rn 
    FROM 
        udi.src_aidish_pro_bom_area_df AS a
    JOIN md
    ON IF(a.area_code = '',1,1) = md.cou
    WHERE a.area_type = 1
    AND a.ds = '${bizdate}'
    AND a.change_status = "1" 
    --AND a.nation_code = 'CN'
    AND channel_code = 'POS'
    AND a.dr ='N')
,d_bom AS (
    SELECT store_code,bom_relate_id,dish_code,rn FROM st --门店
    UNION ALL
    SELECT store_code,bom_relate_id,dish_code,rn FROM ct
    UNION ALL
    SELECT store_code,bom_relate_id,dish_code,rn FROM cou
)
------优先级
, priority AS (
    SELECT store_code,material_code,dish_unicode,materia_relate_id 
        FROM alg_prd.dwd_material_relate_priority_df
    WHERE ds = MAX_PT ("alg_prd.dwd_material_relate_priority_df")
    AND rn = 1
) 
,tb_fgd AS (SELECT store_code,dish_code,dish_unicode,material_code
            FROM (SELECT a.store_code,a.dish_code,b.material_code,b.material_name,b.standard_name,b.stock_usage
                    ,b.stock_unit_code,b.stock_unit --物料单位
                    ,b.dish_unicode,b.standard_relate_id  ,materia_relate_id,priority
                    ,ROW_NUMBER() OVER(PARTITION BY a.store_code,dish_unicode,b.material_code ORDER BY CAST (b.stock_usage AS INT) DESC) rn1
                FROM 
                    (SELECT 
                        store_code,bom_relate_id,dish_code
                        ,ROW_NUMBER() OVER(PARTITION BY store_code,dish_code ORDER BY rn DESC) rn 
                    FROM 
                        d_bom
                    ) a 
                INNER JOIN 
                    (SELECT 
                        bom_relate_id,materia_relate_id,material_code,material_name,standard_name,standard_relate_id
                        ,stock_usage,stock_unit,stock_unit_code,dish_unicode
                        ,priority
                        -- ,ROW_NUMBER() OVER(PARTITION BY dish_unicode,materia_relate_id ORDER BY CAST (priority AS INT) DESC) rn1
                    FROM 
                        udi.src_aidish_pro_bom_stock_consume_df 
                    WHERE 
                        ds = '${bizdate}' AND status = 'Y' AND dr ='N'
                    ) b
                ON  a.bom_relate_id = b.bom_relate_id
                AND a.rn = 1
                -- AND b.rn = 1
                )
    WHERE rn1 = 1
    GROUP BY store_code,dish_code,material_code,dish_unicode
    )
,mat_hz AS (
        SELECT tb_fgd.store_code
                ,tb_fgd.dish_unicode
                --,tb_fgd.material_code
                ,COUNT(DISTINCT mat_type.parent_category_name) AS mat_type_cnt
            FROM tb_fgd
                JOIN udi.ods_chain_scm_material_category_rel_df AS mat_type
                ON tb_fgd.material_code = mat_type.material_code
                AND mat_type.ds = MAX_PT('udi.ods_chain_scm_material_category_rel_df')
            WHERE tb_fgd.store_code IN (SELECT store_code 
                                        FROM cmdm.dim_pub_store_basic 
                                        WHERE ds = MAX_PT('cmdm.dim_pub_store_basic')
                                        AND store_name LIKE '%郑州%'
                                        )
            GROUP BY tb_fgd.store_code
                ,tb_fgd.dish_unicode
)
,mat_hz1 AS (
        SELECT tb_fgd.store_code
                ,tb_fgd.dish_unicode
                ,mat_type.parent_category_name
            FROM tb_fgd
                JOIN udi.ods_chain_scm_material_category_rel_df AS mat_type
                ON tb_fgd.material_code = mat_type.material_code
                AND mat_type.ds = MAX_PT('udi.ods_chain_scm_material_category_rel_df')
            WHERE tb_fgd.store_code IN (SELECT store_code 
                                        FROM cmdm.dim_pub_store_basic 
                                        WHERE ds = MAX_PT('cmdm.dim_pub_store_basic')
                                        AND store_name LIKE '%郑州%'
                                        )
            GROUP BY tb_fgd.store_code
                ,tb_fgd.dish_unicode
                ,mat_type.parent_category_name
)
,mat_ty AS (
    SELECT mat_hz1.store_code
      ,mat_hz1.dish_unicode
      ,mat_hz1.parent_category_name
      ,mat_hz.mat_type_cnt
FROM mat_hz1
JOIN mat_hz
  ON mat_hz1.store_code = mat_hz.store_code
   AND mat_hz1.dish_unicode = mat_hz.dish_unicode
)
,pay AS (
    SELECT a.store_code
      ,a.dish_unicode
      ,max(a.dish_name) AS dish_name
      ,SUM(pay_money) AS pay_money
FROM uds.ads_itm_dish_sale_shop_mi AS a
JOIN alg_prd.dwd_dish_basck_classify_df AS b
  ON a.dish_code = b.dish_code
 AND a.store_code = b.store_code
 AND b.ds = MAX_PT('alg_prd.dwd_dish_basck_classify_df')
WHERE a.ms = '202506'
  AND a.store_name LIKE '%郑州%'
group by a.store_code
      ,a.dish_unicode
)
SELECT SUM(pay_money) AS pay_money
FROM pay 
WHERE EXISTS(
    SELECT 1 
    FROM mat_ty
    WHERE mat_ty.store_code = pay.store_code
   AND mat_ty.dish_unicode = pay.dish_unicode
)
GROUP BY pay.dish_unicode
;