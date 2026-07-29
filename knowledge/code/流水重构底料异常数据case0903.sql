SELECT store_name
      ,parent_category_name
      ,category_name
      ,material_code
      ,material_name
      ,reduce_last1 AS "昨日出库"
      ,sell_num_low AS "低峰出库"
      ,sell_num_hight AS "高峰出库"
      ,max_qty AS "近30天最大出库"
FROM alg_prd.ads_algo_material_recommend_check_df
WHERE ds = '2025090211'
  AND store_name = '临沂二店'
;

SELECT store_name
      ,parent_category_name
      ,category_name
      ,material_code
      ,material_name
      ,reduce_last1 AS "昨日出库"
      ,sell_num_low AS "低峰出库"
      ,sell_num_hight AS "高峰出库"
      ,max_qty AS "近30天最大出库"
FROM alg_prd_dev.ads_algo_material_recommend_check_df
WHERE ds = '2025090211'
  AND store_name = '临沂二店'
;

SELECT *
FROM alg_prd_dev.dws_chain_scm_material_change_record_df
WHERE ds = '20250902'
  AND shop_name = '沈阳二店'
  AND material_code = '3004565'
;
SELECT *
FROM alg_prd.dws_chain_scm_material_change_record_df
WHERE ds = '20250902'
  AND shop_name = '沈阳二店'
  AND material_code = '3004565'
;
SELECT *
FROM udi.ods_chain_scm_material_change_record_df AS a
WHERE ds = '20250901'
  AND shop_name = '沈阳二店'
  AND material_code = '3004565' 
     AND a.change_time >= TO_DATE('${today-60}', 'yyyymmdd')
     AND a.change_type = 'REDUCE_SALE'
;





-----菜品BOM对应物料信息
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
    AND channel_code IN ('POS','SFWM')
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
    AND channel_code IN ('POS','SFWM')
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
    AND channel_code IN ('POS','SFWM')
    AND a.dr ='N')
,d_bom AS (
    SELECT store_code,bom_relate_id,dish_code,rn FROM st --门店
    UNION ALL
    SELECT store_code,bom_relate_id,dish_code,rn FROM ct
    UNION ALL
    SELECT store_code,bom_relate_id,dish_code,rn FROM cou
)
------损耗率
,loss AS (SELECT dish_code,material_code,updated_time,use_rate
            FROM (
                SELECT dish_code,material_code,updated_time
                ,row_number() OVER (PARTITION BY dish_code,material_code ORDER BY updated_time DESC) AS rn
                ,ROUND(1 - loss_rate/100,4) AS use_rate
                FROM udi.ods_chain_pro_dish_loss_record_df
               WHERE ds = MAX_PT('udi.ods_chain_pro_dish_loss_record_df')
                 AND loss_rate > 0
                 AND dr = 'N'
                 --AND dish_code = '90002575'
                 --AND material_code = '4733427'
            )
            WHERE rn = 1
                )
,table2 as (SELECT
  id,
  relate_id,
  bom_relate_id,
  material_name,
  material_code,
  updated_name,
  updated_time,
  updated_code,
  dr,
  change_status,
  channel_code,
  taste_relate_id,
  bom_material_type,
  deduct_id,
  ds
 FROM udi.src_pos_pro_bom_material_df
 WHERE ds = '${bizdate}' 
 and dr = 'Y'
) 
,tb_fgd_old AS ( 
    SELECT tb_fgd.store_code,tb_fgd.shop_id,tb_fgd.dish_code,tb_fgd.material_code
                ,tb_fgd.material_name,tb_fgd.standard_name,tb_fgd.stock_usage
                ,tb_fgd.stock_unit_code,tb_fgd.stock_unit --物料单位
                ,tb_fgd.dish_unicode,tb_fgd.standard_relate_id
                ,tb_fgd.materia_relate_id
                ,tb_fgd.priority
                ,tb_fgd.bom_relate_id
                ,c.unit_denominator
                ,c.unit_molecule
            FROM (SELECT a.store_code,a.shop_id,a.dish_code,b.material_code,b.material_name,b.standard_name,b.stock_usage
                    ,b.stock_unit_code,b.stock_unit --物料单位
                    ,b.dish_unicode,b.standard_relate_id  ,materia_relate_id,priority
                    ,a.bom_relate_id
                    --,RANK() OVER(PARTITION BY a.store_code,dish_unicode,standard_relate_id,materia_relate_id,b.material_code ORDER BY CAST (b.stock_usage AS INT) DESC) rn1
                FROM 
                    (SELECT 
                        a.store_code,st.pos_store_id AS shop_id,a.bom_relate_id,a.dish_code
                        ,ROW_NUMBER() OVER(PARTITION BY a.store_code,dish_code ORDER BY rn DESC) rn 
                    FROM 
                        d_bom AS a
                        JOIN cmdm.dim_pub_store_basic AS st  
                          ON a.store_code = st.store_code
                        AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
                    ) a 
                INNER JOIN 
                    (SELECT 
                        bom_relate_id,materia_relate_id,material_code,material_name,standard_name,standard_relate_id
                        ,stock_usage,stock_unit,stock_unit_code,dish_unicode
                        ,priority
                        -- ,ROW_NUMBER() OVER(PARTITION BY dish_unicode,materia_relate_id ORDER BY CAST (priority AS INT) DESC) rn1
                    FROM 
                        udi.src_aidish_pro_bom_stock_consume_df AS a
                    WHERE 
                        ds = MAX_PT('udi.src_aidish_pro_bom_stock_consume_df') AND status = 'Y' AND dr ='N'
                        --AND bom_relate_id = '6B3FE4B7165D0BAC0000000012178000'
                        --AND dish_unicode = '77908'
                        --下面口味
                        and not EXISTS  (
                        select 1 from table2
                        where a.materia_relate_id = table2.relate_id
                        )
                        --上面口味
                    ) b
                ON  a.bom_relate_id = b.bom_relate_id
                AND a.rn = 1
                -- AND b.rn = 1
                ) AS tb_fgd
                JOIN alg_prd.dwd_jxc_scm_stock_material_unit_df AS c --基本单位
                ON tb_fgd.material_code = c.material_code
                AND tb_fgd.stock_unit_code = c.material_unit_code
                AND c.ds = max_pt('alg_prd.dwd_jxc_scm_stock_material_unit_df')
  --WHERE rn1 = 1 
  --WHERE tb_fgd.store_code = '105798'
  --AND tb_fgd.material_code = '3727917' 
)
,tb_fgd_qc AS (
    SELECT tb_fgd.shop_id,tb_fgd.material_code,tb_fgd.dish_unicode
    FROM tb_fgd_old AS tb_fgd
    GROUP BY tb_fgd.shop_id,tb_fgd.material_code,tb_fgd.dish_unicode HAVING count(1) = 1
)
,tb_fgd AS (
    SELECT *
    FROM tb_fgd_old
    WHERE EXISTS(
        SELECT 1 
        FROM tb_fgd_qc
        WHERE tb_fgd_old.shop_id = tb_fgd_qc.shop_id
          AND tb_fgd_old.material_code = tb_fgd_qc.material_code
          AND tb_fgd_old.dish_unicode = tb_fgd_qc.dish_unicode
    )
)
--,ods_chain_scm_material_change_record_df_new AS (
SELECT a.shop_id,
       a.material_code,
    a.material_unit,
    a.material_unit_code,
    change_type,
    a.dish_info,
    NVL(SUBSTRING_INDEX(SUBSTRING_INDEX(a.dish_info, '-(', -1),',', 1),'xxxx') dish_code,
    REGEXP_EXTRACT(a.dish_info,'.*?\\((\\d+),(\\d+)\\).*',2) AS dish_unicode,
    a.dish_num,
    change_time,
    IF(a.dish_info NOT LIKE '%口味%',IF(NVL(CAST (a.dish_num / NVL(loss.use_rate,1) * NVL(tb_fgd.stock_usage,0) * IF(NVL(unit_denominator,0)=0,0,NVL(unit_molecule,0)/unit_denominator)AS FLOAT),0)<=0 
     ,ABS(change_amount)
     ,CAST (a.dish_num / NVL(loss.use_rate,1) * NVL(tb_fgd.stock_usage,0) * IF(NVL(unit_denominator,0)=0,0,NVL(unit_molecule,0)/unit_denominator)AS FLOAT))
     ,ABS(change_amount)) AS change_amount
     ,a.dish_num / NVL(loss.use_rate,1) * NVL(tb_fgd.stock_usage,0) * IF(NVL(unit_denominator,0)=0,0,NVL(unit_molecule,0)/unit_denominator) AS xkj
     ,NVL(unit_molecule,0) AS "分子"
     ,unit_denominator AS "分母"
     ,NVL(loss.use_rate,1) AS "损耗"
     ,bom_relate_id
     ,NVL(tb_fgd.stock_usage,0) AS "扣减"
     ,change_amount AS ys_1,
    new_amount    
FROM udi.ods_chain_scm_material_change_record_df AS a
LEFT JOIN loss
 ON loss.dish_code = NVL(SUBSTRING_INDEX(SUBSTRING_INDEX(a.dish_info, '-(', -1),',', 1),'xxxx')
AND loss.material_code = a.material_code
--AND loss.shop_id = a.shop_id
LEFT JOIN tb_fgd
  ON a.shop_id = tb_fgd.shop_id
 AND a.material_code = tb_fgd.material_code
 AND REGEXP_EXTRACT(a.dish_info,'.*?\\((\\d+),(\\d+)\\).*',2) = tb_fgd.dish_unicode
WHERE a.ds = MAX_PT("udi.ods_chain_scm_material_change_record_df")
     AND a.change_time >= TO_DATE('${today-60}', 'yyyymmdd')
     --AND a.change_time <= TO_DATE('${bizdate}', 'yyyymmdd')
     AND a.change_type = 'REDUCE_SALE'
     AND NOT EXISTS
   (SELECT 1
            FROM (SELECT pos_store_id,
                         dish_code,
                         SUM(IF(is_sale = 'Y' AND is_delete = 'N', 1, 0)) AS dish_status
                    FROM cmdm.dim_itm_dish
                   WHERE ds = MAX_PT("cmdm.dim_itm_dish")
                   GROUP BY pos_store_id, dish_code) d
           WHERE dish_status = 0
             AND a.shop_id = d.pos_store_id
             AND NVL(SUBSTRING_INDEX(SUBSTRING_INDEX(a.dish_info, '-(', -1),
                                     ',',
                                     1),
                     'xxxx') = d.dish_code)
AND a.shop_name IN ('淮安一店')
AND a.material_code = '3727917' 
--AND a.shop_name = '南昌八店'
--AND a.material_code IN ('3724469','4032762')
  --AND NVL(SUBSTRING_INDEX(SUBSTRING_INDEX(a.dish_info, '-(', -1),
  --                                   ',',
  --                                   1),
  --                   'xxxx') IN ('90001027','70001476','70000906','09040055','90005840')
)
,replace_material AS 
    (SELECT
        material_code,material_group_id AS material_replace_code,material_name,sap_unit_code,sap_unit_name,CAST(conversion_scale AS DOUBLE ) AS conversion_scale
    FROM alg_prd.src_jxc_scm_material_group_relation_df
    WHERE ds = MAX_PT ('alg_prd.src_jxc_scm_material_group_relation_df')
    AND dr = 'N'
    )
,material_change_base AS(
 SELECT a.shop_id,
         a.material_code,
         a.material_unit,
         a.material_unit_code,
         change_type,
         a.dish_code,
         IF(CAST(SUBSTR(change_time, 12, 2) AS BIGINT) >= 8,
            TO_CHAR(change_time, 'yyyymmdd'),
            TO_CHAR(DATEADD(change_time, -1, 'dd'), 'yyyymmdd')) AS busi_date,
         ROUND(SUM(NVL(change_amount, 0)), 2) AS change_amount,
         ROUND(SUM(NVL(new_amount, 0)), 2) AS new_amount         
    FROM ods_chain_scm_material_change_record_df_new a
   INNER JOIN cmdm.dim_pub_store_basic b
      ON b.ds = MAX_PT("cmdm.dim_pub_store_basic")
     AND b.pos_store_id = a.shop_id
    --LEFT JOIN (SELECT store_code, material_code, 'X' AS flag
    --            FROM alg_prd.dwd_dish_status_df
    --           WHERE ds = MAX_PT("alg_prd.dwd_dish_status_df")
    --             AND is_sale = 'Y'
    --             AND is_delete = 'N'
    --           GROUP BY store_code, material_code) c
    --  ON c.store_code = b.store_code
    -- AND c.material_code = a.material_code
   --WHERE a.ds = MAX_PT("udi.ods_chain_scm_material_change_record_df")
   --  AND a.change_time >= TO_DATE('${today-60}', 'yyyymmdd')
   --  AND NOT EXISTS
   --(SELECT 1
   --         FROM (SELECT pos_store_id,
   --                      dish_code,
   --                      SUM(IF(is_sale = 'Y' AND is_delete = 'N', 1, 0)) AS dish_status
   --                 FROM cmdm.dim_itm_dish
   --                WHERE ds = MAX_PT("cmdm.dim_itm_dish")
   --                GROUP BY pos_store_id, dish_code) d
   --        WHERE dish_status = 0
   --          AND a.shop_id = d.pos_store_id
   --          AND NVL(SUBSTRING_INDEX(SUBSTRING_INDEX(a.dish_info, '-(', -1),
   --                                  ',',
   --                                  1),
   --                  'xxxx') = d.dish_code)
WHERE a.shop_id = 'D39B36023C0000008800000000140020'
AND a.material_code = '3727917'-- select * from cmdm.dim_pub_store_basic where ds = 20250922;
   GROUP BY a.shop_id,
            a.material_code,
            a.material_unit,
            a.material_unit_code,
            change_type,
            a.dish_code,
            IF(CAST(SUBSTR(change_time, 12, 2) AS BIGINT) >= 8,
               TO_CHAR(change_time, 'yyyymmdd'),
               TO_CHAR(DATEADD(change_time, -1, 'dd'), 'yyyymmdd')))
--,material_change AS (
    SELECT 
        a.shop_id,d.store_name AS shop_name,a.material_code,a.material_unit AS material_unit,a.material_unit_code,a.change_type
        ,c.material_replace_code,a.busi_date,a.dish_code,loss.use_rate
        ,(a.change_amount * NVL(loss.use_rate,1)) AS change_amount
        ,(a.new_amount * NVL(loss.use_rate,1)) AS new_amount
        ,c.conversion_scale
        ,a.change_amount AS "原始扣减"
        ,NVL(loss.use_rate,1) AS "损耗率"
    FROM 
        material_change_base a 
    LEFT JOIN loss
      ON a.material_code = loss.material_code AND a.dish_code = loss.dish_code
    LEFT JOIN 
        replace_material c 
    ON a.material_code = c.material_code
    LEFT JOIN 
        (SELECT * FROM cmdm.dim_pub_store_basic WHERE ds = MAX_PT ('cmdm.dim_pub_store_basic')) d 
    ON a.shop_id = d.pos_store_id
),
--- A,B 为可替换物料，A有销量。
--- B有销量，B替换物料集销量的损耗率取B有销量菜品损耗率最大值
loss_1 AS (
    SELECT shop_id,material_code,MAX(use_rate) use_rate
    FROM material_change 
    GROUP BY shop_id,material_code
),
--- B无销量，B所对应菜品有销量，则取有销量菜品损耗率最大值
loss_2 AS (
    SELECT  
        shop_id,material_code,MAX(a.use_rate) use_rate
    FROM loss a
    INNER JOIN 
        (SELECT shop_id,dish_code,MAX(use_rate) use_rate
        FROM material_change 
        GROUP BY shop_id,dish_code) b
    ON a.dish_code=b.dish_code
    GROUP BY material_code,shop_id
),
--- B无销量，B所对应菜品无销量，菜品在售，取B对应所有在售菜品损耗率最大值。
loss_3 AS (
    SELECT  
        shop_id,material_code,MAX(use_rate) use_rate
    FROM loss a
    INNER JOIN 
        (SELECT pos_store_id shop_id,
                dish_code
        FROM cmdm.dim_itm_dish
        WHERE ds = MAX_PT("cmdm.dim_itm_dish") and is_sale = 'Y' AND is_delete = 'N'
        GROUP BY pos_store_id, dish_code) b
    ON a.dish_code=b.dish_code
    GROUP BY material_code,shop_id
)

--INSERT OVERWRITE TABLE alg_prd_dev.dws_chain_scm_material_change_record_df PARTITION (ds = '${bizdate}')
-- 非替换物理集物料
SELECT 
    UUID(),shop_id,shop_name,material_code,material_unit,material_unit_code,material_replace_code
    ,busi_date,change_type,sum(change_amount) change_amount,sum(new_amount) new_amount
FROM 
    material_change
WHERE NVL(material_replace_code,'X') = 'X'
GROUP BY shop_id,shop_name,material_code,material_unit,material_unit_code,material_replace_code
    ,busi_date,change_type
UNION ALL 
-- 替换物料集物料
SELECT 
    UUID(),a.shop_id,a.shop_name,b.material_code,b.sap_unit_name AS material_base_unit_name,b.sap_unit_code AS material_base_unit_code,a.material_replace_code
    ,a.busi_date,a.change_type
    ,ROUND(a.change_amount / b.conversion_scale/if(
        loss_1.use_rate is NOT NULL,loss_1.use_rate,
        if(loss_2.use_rate is NOT NULL,loss_2.use_rate,
            if(loss_3.use_rate is NOT NULL,loss_3.use_rate,
                1
            )
        )
    ),2) AS change_amount
    ,ROUND(a.new_amount / b.conversion_scale/if(
        loss_1.use_rate is NOT NULL,loss_1.use_rate,
        if(loss_2.use_rate is NOT NULL,loss_2.use_rate,
            if(loss_3.use_rate is NOT NULL,loss_3.use_rate,
                1
            )
        )
    ),2) AS new_amount
FROM 
    (SELECT 
        a.shop_id,a.shop_name,a.material_replace_code
        ,a.busi_date,a.change_type
        ,SUM(NVL(a.change_amount*a.conversion_scale,0)) AS change_amount
        ,SUM(NVL(a.new_amount*a.conversion_scale,0)) AS new_amount
    FROM 
        material_change a 
    WHERE NVL(a.material_replace_code,'X') <> 'X'
    GROUP BY 
        a.shop_id,a.shop_name,a.material_replace_code
        ,a.busi_date,a.change_type
    ) a 
LEFT JOIN 
    replace_material b  
ON  a.material_replace_code = b.material_replace_code
LEFT JOIN loss_1
ON b.material_code = loss_1.material_code and a.shop_id = loss_1.shop_id
LEFT JOIN loss_2
ON b.material_code = loss_2.material_code and a.shop_id = loss_2.shop_id
LEFT JOIN loss_3
ON b.material_code = loss_3.material_code and a.shop_id = loss_3.shop_id
;
WHERE a.shop_name = '南昌八店'
  AND b.material_code = '4044706'
;
SELECT *
FROM alg_prd_dev.dws_chain_scm_material_change_record_df
WHERE ds = '${bizdate}'
AND shop_name = '南昌八店'
--AND shop_name IN ('西安三十四店','西安三十六店','西安四十四店','西安四十五店','西安四十八店','西安五十七店','西安五十八店','西安五十四店','西安六十九店','西安七店','西安十四店','西安十五店','西安二十四店','西安二十九店','西安三十二店','南昌八店','南昌二店','南昌九店','南昌六店','南昌七店','南昌三店','南昌十店','南昌十一店','南昌四店','南昌五店','南昌一店','长沙一店','长沙七店','长沙三十三店','长沙三十二店','长沙三十五店','长沙三店','长沙二十一店','长沙二十七店','长沙二十三店','长沙二十九店','长沙二十二店','长沙二十八店')
--AND material_code IN ('1013209','3002311','3002557','3002683','3003437','3004564','3004565','3004631','3004752','3005054','3005204','3005881','4001081','4019307','4019850','4024967','4027691','4027719','4032762','4043712','4044706','4045731','4046627','4046928','4049643','4728153','4733325','3003436','3004774','3005055','3005058','3005880','3724469','4006307','4042675','4046388','4050664')
AND material_code IN ('3724469','4032762')
;



drop table uat.ls_0919_dev;
CREATE TABLE uat.ls_0919_dev AS 
SELECT *
FROM alg_prd_dev.dws_chain_scm_material_change_record_df
WHERE ds = '${bizdate}'
AND shop_name = '淮安一店'
--AND shop_name IN ('西安三十四店','西安三十六店','西安四十四店','西安四十五店','西安四十八店','西安五十七店','西安五十八店','西安五十四店','西安六十九店','西安七店','西安十四店','西安十五店','西安二十四店','西安二十九店','西安三十二店','南昌八店','南昌二店','南昌九店','南昌六店','南昌七店','南昌三店','南昌十店','南昌十一店','南昌四店','南昌五店','南昌一店','长沙一店','长沙七店','长沙三十三店','长沙三十二店','长沙三十五店','长沙三店','长沙二十一店','长沙二十七店','长沙二十三店','长沙二十九店','长沙二十二店','长沙二十八店')
--AND material_code IN ('4021653','4032762','4044706','4047361','4052640','4053232','4054597','3024466','3724469','4006307','4027761','4032397','4050664','4055111')
AND material_code = '3727917'
;

CREATE TABLE uat.ls_0918 AS 
SELECT *
FROM alg_prd.dws_chain_scm_material_change_record_df
WHERE ds = '${bizdate}'
--AND shop_name = '南昌八店'
AND shop_name IN ('西安三十四店','西安三十六店','西安四十四店','西安四十五店','西安四十八店','西安五十七店','西安五十八店','西安五十四店','西安六十九店','西安七店','西安十四店','西安十五店','西安二十四店','西安二十九店','西安三十二店','南昌八店','南昌二店','南昌九店','南昌六店','南昌七店','南昌三店','南昌十店','南昌十一店','南昌四店','南昌五店','南昌一店','长沙一店','长沙七店','长沙三十三店','长沙三十二店','长沙三十五店','长沙三店','长沙二十一店','长沙二十七店','长沙二十三店','长沙二十九店','长沙二十二店','长沙二十八店')
AND material_code IN ('4021653','4032762','4044706','4047361','4052640','4053232','4054597','3024466','3724469','4006307','4027761','4032397','4050664','4055111')
;

SELECT *
FROM alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf
WHERE ds = 20250917
  AND sap_code = '4000966'

select 
            b.sap_code AS sap_store_id,
            a.sap_code AS material_code,
            a.source_code,
            a.unit_name,
            a.unit_code,
            NVL(min_quantity,0) AS min_quantity,
            a.business_type,
            sku_properties,
            NVL(GET_JSON_OBJECT(sku_properties,'$.baseProp.storageModeLabel'),"") AS storage_mode_label,
            NVL(GET_JSON_OBJECT(sku_properties,'$.baseProp.jiqDay'),"") AS jiqDay,
            a.tag,
            a.sku_type,
            a.storage_type,
            a.status,
            a.customer_code
        from 
        alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf a 
        inner join 
        udi.src_gyl_t_base_organization_df b 
        ON a.customer_code = b.code 
        inner join 
        udi.gyl_t_product_sku_3 c 
        on a.source_code = c.source_code  
        where
        a.ds = MAX_PT('alg_prd.ods_sealstock_gyl_t_customer_product_rel_hf')
        AND b.ds = MAX_PT('udi.src_gyl_t_base_organization_df')
        AND c.ds = MAX_PT('udi.gyl_t_product_sku_3')
        AND c.conversion_sku_id is not null
        AND b.sap_code = '3101'
        AND a.sap_code = '4000966'

select * from cmdm.dim_pub_store_basic where ds = 20250916;


select * from alg_prd.src_scm_config_field_type 
                where ds =max_pt('alg_prd.src_scm_config_field_type')  
                AND id = '10013'
                
                and config_code='primersddclxs'

select * from alg_prd.src_scm_config_field_value_group where id = 60088
AND ds=2025091814
;10013
select get_json_object(config_values_json, '$.invLowNum') as invLowNum,get_json_object(config_values_json, '$.categotyDtos') as categotyDtos,get_json_object(config_values_json, '$.materialDtos') as materialDtos,get_json_object(config_values_json, '$.priority') as priority,get_json_object(config_values_json, '$.effective') as effective,get_json_object(config_values_json, '$.strategyBranch') as strategyBranch,get_json_object(config_values_json, '$.isParameter') as isParameter,get_json_object(config_values_json, '$.invNormalMinZz') as invNormalMinZz,get_json_object(config_values_json, '$.invNormalMaxZz') as invNormalMaxZz,get_json_object(config_values_json, '$.invHighGrade') as invHighGrade,get_json_object(config_values_json, '$.invHighNum') as invHighNum,get_json_object(config_values_json, '$.invLowGrade') as invLowGrade,get_json_object(config_values_json, '$.shopDtos') as shopDtos
from alg_prd.src_scm_config_field_value_group
where ds=max_pt('alg_prd.src_scm_config_field_value_group')  
and config_id in (select id from alg_prd.src_scm_config_field_type 
                where ds =max_pt('alg_prd.src_scm_config_field_type')  and config_code='primersddclxs'
                )
and status = 0
AND id = 60088
and  get_json_object(config_values_json, '$.status') = '0'

select get_json_object(config_values_json, '$.shopDtos') as shopDtos,get_json_object(config_values_json, '$.categotyDtos') as categotyDtos,get_json_object(config_values_json, '$.materialDtos') as materialDtos,get_json_object(config_values_json, '$.priority') as priority,get_json_object(config_values_json, '$.effective') as effective,get_json_object(config_values_json, '$.deliverymode') as deliverymode,get_json_object(config_values_json, '$.suppliers') as suppliers
            from alg_prd.src_scm_config_field_value_group
            where ds=max_pt('alg_prd.src_scm_config_field_value_group')  and config_id in (select id from alg_prd.src_scm_config_field_type where ds =max_pt('alg_prd.src_scm_config_field_type')  and config_code='specifysuppliers')
            and status = 0
AND id = 60088
            and  get_json_object(config_values_json, '$.status') = '0'

select *
from alg_prd.dwd_strategy_inputdata_sealstock_normal_remake
where ds=2025091819
  and pos_store_id in ('EEB9326004000000E28000000014B01F')
;

SELECT *
FROM cmdm.dim_pub_store_basic 
where ds = '${bizdate}'
  and pos_store_id in ('EEB9326004000000E28000000014B01F')

SELECT *
FROM udi.manual_feishu_jm_store_mapping
where ds = '${bizdate}'
  and pos_store_id in ('EEB9326004000000E28000000014B01F')

create table uat.hc_cs_0922 AS
SELECT store_name
      ,parent_category_name
      ,category_name
      ,material_code
      ,material_name
      ,reduce_last1 AS "昨日出库"
      ,sell_num_low AS "低峰出库"
      ,sell_num_hight AS "高峰出库"
      ,max_qty AS "近30天最大出库"
FROM alg_prd_dev.ads_algo_material_recommend_check_df
WHERE ds = '2025092211'
  --AND store_name = '南昌八店'
;
SELECT store_name
      ,parent_category_name
      ,category_name
      ,material_code
      ,material_name
      ,reduce_last1 AS "昨日出库"
      ,sell_num_low AS "低峰出库"
      ,sell_num_hight AS "高峰出库"
      ,max_qty AS "近30天最大出库"
FROM alg_prd.ads_algo_material_recommend_check_df
WHERE ds = '2025092211'
  AND store_name = '德清一店'
;
