
----损耗率表
SELECT *
FROM udi.ods_chain_pro_dish_loss_record_df
WHERE ds = '20250827'
      --AND shop_id = '44F46045880F6F71000163E06628F021'
      AND material_code = '1013209'

----重构流水明细
SELECT *
FROM alg_prd.dws_chain_scm_material_change_record_new_df
WHERE ds = 20250827
      AND shop_id = '44F46045880F6F71000163E06628F021'
      AND material_code = '1013209'
;


SELECT
            shop_id,
            material_code,
            max(replace_yesterday_out) as change_amount
            FROM alg_prd_dev.ods_change_record_static_hf
            WHERE ds = '${todayhh}' and replace_yesterday_out is not null
              AND shop_id = '44F46045880F6F71000163E06628F021'
            GROUP BY shop_id,material_code

SELECT shop_id,material_code,avg_hight_dailysales,avg_low_dailysales
FROM 
    alg_prd_dev.ads_algo_material_avg_dailysales_fix_df 
WHERE 
    ds = MAX_PT ('alg_prd_dev.ads_algo_material_avg_dailysales_fix_df')
      AND shop_id = '44F46045880F6F71000163E06628F021'
;

--create table uat.hc_cs_0828 AS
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
WHERE ds = '2025082811'
  AND store_name = '郑州十八店'
  AND material_code = '1013209'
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
WHERE ds = '2025082811'
  AND store_name = '郑州十八店'
  AND material_code = '1013209'
;



-----------------------------------------------------------



--odps sql 
--********************************************************************--
--创建时间:2024-06-06 15:13:57
--创建者:刘杰 
--所属主题：
--功能说明：库存流水天级别汇总（替换物料处理加和）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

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
,loss AS (SELECT dish_code,material_code,updated_time,loss_rate
            FROM (
                SELECT dish_code,material_code,updated_time
                ,row_number() OVER (PARTITION BY dish_code,material_code ORDER BY updated_time DESC) AS rn
                ,ROUND(1 - loss_rate/100,2) AS loss_rate
                FROM udi.ods_chain_pro_dish_loss_record_df
               WHERE ds = MAX_PT('udi.ods_chain_pro_dish_loss_record_df')
                 AND loss_rate > 0
                 AND dr = 'N'
                 --AND dish_code = '03010019'
                 --AND material_code = '4733427'
            )
            WHERE rn = 1
                ) 
,tb_fgd AS (
    SELECT store_code,shop_id,dish_code,material_code
                ,material_name,standard_name,stock_usage
                ,stock_unit_code,stock_unit --物料单位
                ,dish_unicode,standard_relate_id
                ,materia_relate_id
                ,priority
                ,bom_relate_id
            FROM (SELECT a.store_code,a.shop_id,a.dish_code,b.material_code,b.material_name,b.standard_name,b.stock_usage
                    ,b.stock_unit_code,b.stock_unit --物料单位
                    ,b.dish_unicode,b.standard_relate_id  ,materia_relate_id,priority
                    ,a.bom_relate_id
                    --,ROW_NUMBER() OVER(PARTITION BY a.store_code,dish_unicode,b.material_code ORDER BY CAST (b.stock_usage AS INT) DESC) rn1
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
                        udi.src_aidish_pro_bom_stock_consume_df 
                    WHERE 
                        ds = '${bizdate}' AND status = 'Y' AND dr ='N'
                    ) b
                ON  a.bom_relate_id = b.bom_relate_id
                AND a.rn = 1
                -- AND b.rn = 1
                )
        --WHERE store_code = '106883'
        --  AND dish_unicode = '1012414'
)
--,ods_chain_scm_material_change_record_df_new AS (
SELECT a.shop_id,
       a.material_code,
       a.material_unit,
       a.material_unit_code,
       change_type,
       NVL(SUBSTRING_INDEX(SUBSTRING_INDEX(a.dish_info, '-(', -1),',', 1),'xxxx') dish_code,
       REGEXP_EXTRACT(a.dish_info,'.*?\\((\\d+),(\\d+)\\).*',2) AS dish_unicode,
       a.dish_num,
       change_time,
       --NVL(loss.loss_rate,1) AS loss,
       --loss.dish_code,
       --a.dish_info,
       --NVL(SUBSTRING_INDEX(SUBSTRING_INDEX(a.dish_info, '-(', -1),',', 1),'xxxx'),
       CAST (a.dish_num / NVL(loss.loss_rate,1) * NVL(stock_usage,0) * IF(NVL(unit_denominator,0)=0,0,NVL(unit_molecule,0)/unit_denominator)AS FLOAT) AS change_amount,
       change_amount AS ys_1,
       new_amount    
FROM udi.ods_chain_scm_material_change_record_df AS a
JOIN tb_fgd
  ON a.shop_id = tb_fgd.shop_id
 AND a.material_code = tb_fgd.material_code
 AND REGEXP_EXTRACT(a.dish_info,'.*?\\((\\d+),(\\d+)\\).*',2) = tb_fgd.dish_unicode
LEFT JOIN loss
 ON loss.dish_code = NVL(SUBSTRING_INDEX(SUBSTRING_INDEX(a.dish_info, '-(', -1),',', 1),'xxxx')
AND loss.material_code = tb_fgd.material_code
LEFT JOIN alg_prd.dwd_jxc_scm_stock_material_unit_df AS c --基本单位
ON tb_fgd.material_code = c.material_code
AND tb_fgd.stock_unit_code = c.material_unit_code
AND c.ds = max_pt('alg_prd.dwd_jxc_scm_stock_material_unit_df')
WHERE a.ds = MAX_PT('udi.ods_chain_scm_material_change_record_df')
     AND a.change_time >= TO_DATE('${today-60}', 'yyyymmdd')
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
  AND a.shop_name = '杭州二十一店'
  AND a.material_code = '4043945'
  --AND a.shop_name = '郑州十八店'
  --AND a.material_code = '1013209'
  --AND a.shop_name = '广州十七店'
  --AND a.material_code = '4001219'
  AND NVL(SUBSTRING_INDEX(SUBSTRING_INDEX(a.dish_info, '-(', -1),
                                     ',',
                                     1),
                     'xxxx') IN ('90007228','90002159','90004686','90001027','70001476','03010025'
        ,'09040055','90000569','70002901','13010040','13040284','90001147','90000258','01060064','70000906')
)
,replace_material AS 
    (SELECT
        material_code,material_group_id AS material_replace_code,material_name,sap_unit_code,sap_unit_name,CAST(conversion_scale AS DOUBLE ) AS conversion_scale
    FROM alg_prd.src_jxc_scm_material_group_relation_df
    WHERE ds = MAX_PT ('alg_prd.src_jxc_scm_material_group_relation_df')
    AND dr = 'N'
    )
,material_change_base AS
 (SELECT a.shop_id,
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
    LEFT JOIN (SELECT store_code, material_code, 'X' AS flag
                FROM alg_prd.dwd_dish_status_df
               WHERE ds = MAX_PT("alg_prd.dwd_dish_status_df")
                 AND is_sale = 'Y'
                 AND is_delete = 'N'
               GROUP BY store_code, material_code) c
      ON c.store_code = b.store_code
     AND c.material_code = a.material_code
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
   GROUP BY a.shop_id,
            a.material_code,
            a.material_unit,
            a.material_unit_code,
            change_type,
            a.dish_code,
            IF(CAST(SUBSTR(change_time, 12, 2) AS BIGINT) >= 8,
               TO_CHAR(change_time, 'yyyymmdd'),
               TO_CHAR(DATEADD(change_time, -1, 'dd'), 'yyyymmdd'))),
material_change AS 
    (SELECT 
        a.shop_id,d.store_name AS shop_name,a.material_code,a.material_unit AS material_unit,a.material_unit_code,a.change_type
        ,c.material_replace_code,a.busi_date,a.dish_code
        ,(a.change_amount) AS change_amount
        ,(a.new_amount) AS new_amount
        ,c.conversion_scale
    FROM 
        material_change_base a 
    LEFT JOIN 
        replace_material c 
    ON a.material_code = c.material_code
    LEFT JOIN 
        (SELECT * FROM cmdm.dim_pub_store_basic WHERE ds = MAX_PT ('cmdm.dim_pub_store_basic')) d 
    ON a.shop_id = d.pos_store_id
)
INSERT OVERWRITE TABLE alg_prd_dev.dws_chain_scm_material_change_record_df PARTITION (ds = '${bizdate}')
-- 非替换物理集物料
SELECT 
    UUID(),shop_id,shop_name,material_code,material_unit,material_unit_code,material_replace_code
    ,busi_date,change_type,sum(change_amount) change_amount,sum(new_amount) new_amount
FROM 
    material_change
WHERE NVL(material_replace_code,'X') = 'X'
  --AND shop_name = '郑州十八店'
  --AND material_code = '1013209'
GROUP BY shop_id,shop_name,material_code,material_unit,material_unit_code,material_replace_code
    ,busi_date,change_type
UNION ALL 
-- 替换物料集物料
SELECT 
    UUID(),a.shop_id,a.shop_name,b.material_code,b.sap_unit_name AS material_base_unit_name,b.sap_unit_code AS material_base_unit_code,a.material_replace_code
    ,a.busi_date,a.change_type
    ,ROUND(a.change_amount / b.conversion_scale,2) AS change_amount
    ,ROUND(a.new_amount / b.conversion_scale,2) AS new_amount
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
--WHERE a.shop_name = '郑州十八店'
--  AND b.material_code = '1013209'
;

DROP TABLE uat.bom_all_0910;
CREATE TABLE uat.bom_all_0910 AS
SELECT *
FROM alg_prd_dev.dws_chain_scm_material_change_record_df
WHERE ds = '20250909'
  AND change_amount > 0 
;SELECT COUNT(1) FROM uat.bom_all_0910

SELECT *
FROM alg_prd.dws_chain_scm_material_change_record_df
WHERE ds >= '${bizdate}'
  AND shop_name = '广州十七店'
  AND material_code = '4001219'
  AND busi_date = '20250904'
;
SELECT *
FROM alg_prd_dev.dws_chain_scm_material_change_record_df
WHERE ds = '${bizdate}'
  AND shop_name = '广州十七店'
  AND material_code = '4001219'
  AND busi_date = '20250904'
;
SELECT *
FROM alg_prd.ads_algo_material_recommend_check_df
WHERE ds = '2025090511'
  AND store_name = '广州十七店'
  AND material_code = '4001219'
  AND busi_date = '20250904'
;
----这个版本不用了