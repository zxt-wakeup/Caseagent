--odps sql 
--********************************************************************--
--创建时间:2025-08-07 13:59:14
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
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
,loss AS (SELECT dish_code,shop_id,material_code,MAX(loss_rate),ROUND(1 - MAX(loss_rate)/100,2) AS loss_rate
                FROM udi.ods_chain_pro_dish_loss_record_df
               WHERE ds = MAX_PT('udi.ods_chain_pro_dish_loss_record_df')
                 AND loss_rate > 0
                 AND dr = 'N'
                GROUP BY dish_code,shop_id,material_code) 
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
                --AND a.rn = 1
                -- AND b.rn = 1
                )
        --WHERE store_code = '106883'
        --  AND dish_unicode = '1012414'
)
,ls AS (
---库存流水清单
SELECT a.shop_id,
       a.material_code,
       a.material_name,
       a.material_unit,
       a.material_unit_code,
       change_type,
       tb_fgd.materia_relate_id,
       tb_fgd.bom_relate_id,
       NVL(SUBSTRING_INDEX(SUBSTRING_INDEX(a.dish_info, '-(', -1),',', 1),'xxxx') dish_code,
       REGEXP_EXTRACT(a.dish_info,'.*?\\((\\d+),(\\d+)\\).*',2) dish_unicode,
       SUM(a.dish_num) AS dish_num,  --菜品售卖份数
       IF(CAST(SUBSTR(change_time, 12, 2) AS BIGINT) >= 8,
          TO_CHAR(change_time, 'yyyymmdd'),
          TO_CHAR(DATEADD(change_time, -1, 'dd'), 'yyyymmdd')) AS busi_date,
       ROUND(SUM(NVL(change_amount, 0)), 2) AS change_amount,
       a.shop_name
FROM udi.ods_chain_scm_material_change_record_df a
JOIN tb_fgd
  ON a.shop_id = tb_fgd.shop_id
 AND a.material_code = tb_fgd.material_code
 AND REGEXP_EXTRACT(a.dish_info,'.*?\\((\\d+),(\\d+)\\).*',2) = tb_fgd.dish_unicode
WHERE a.change_type = 'REDUCE_SALE'
  AND a.ds = MAX_PT("udi.ods_chain_scm_material_change_record_df")
  AND a.change_time >= TO_DATE('${today-60}', 'yyyymmdd')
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
  --AND a.shop_name = '郑州七店'
  --AND a.material_code = '4027761'
  --AND NVL(SUBSTRING_INDEX(SUBSTRING_INDEX(a.dish_info, '-(', -1),',', 1),'xxxx') = '90003727'
   GROUP BY a.shop_id,
            a.material_code,
            a.material_name,
            a.material_unit,
            a.material_unit_code,
            change_type,
            NVL(SUBSTRING_INDEX(SUBSTRING_INDEX(a.dish_info, '-(', -1),',', 1),'xxxx'),
            REGEXP_EXTRACT(a.dish_info,'.*?\\((\\d+),(\\d+)\\).*',2),
            IF(CAST(SUBSTR(change_time, 12, 2) AS BIGINT) >= 8,
               TO_CHAR(change_time, 'yyyymmdd'),
               TO_CHAR(DATEADD(change_time, -1, 'dd'), 'yyyymmdd')),
       a.shop_name
       ,tb_fgd.materia_relate_id,
       tb_fgd.bom_relate_id
)
,bom_cot AS (
    SELECT ls.shop_id,
       ls.materia_relate_id,
       ls.bom_relate_id,
       ls.dish_code,
       ls.dish_unicode,
       SUM(ls.dish_num) AS dish_num,  --菜品售卖份数
       ls.busi_date,
       ls.shop_name
FROM ls
GROUP BY ls.shop_id,
       ls.materia_relate_id,
       ls.bom_relate_id,
       ls.dish_code,
       ls.dish_unicode,
       ls.busi_date,
       ls.shop_name
)
INSERT OVERWRITE TABLE alg_prd.dws_chain_scm_material_change_record_new_df PARTITION (ds = '${bizdate}')
SELECT a.shop_id,
       MAX(a.shop_name) AS shop_name,
       tb_fgd.material_code,
       MAX(tb_fgd.material_name) AS material_name,
       c.material_unit_code,
       MAX(c.material_unit_name) AS material_unit_name,
       WM_CONCAT('|',a.materia_relate_id) AS materia_relate_id,
       WM_CONCAT('|',a.bom_relate_id) AS bom_relate_id,
       WM_CONCAT('|',a.dish_code) AS dish_code,
       WM_CONCAT('|',a.dish_unicode) AS dish_unicode,
       WM_CONCAT('|',dish_num) AS dish_num,--菜品售卖份数
       SUM(CAST (a.dish_num / NVL(loss.loss_rate,1) * NVL(stock_usage,0) * IF(NVL(unit_denominator,0)=0,0,NVL(unit_molecule,0)/unit_denominator)AS FLOAT)) AS change_amount,
       a.busi_date
FROM bom_cot AS a
JOIN tb_fgd
  ON a.shop_id = tb_fgd.shop_id
 --AND a.material_code = tb_fgd.material_code
 AND a.dish_unicode = tb_fgd.dish_unicode
 AND a.materia_relate_id = tb_fgd.materia_relate_id
 AND a.bom_relate_id = tb_fgd.bom_relate_id
LEFT JOIN loss
 ON loss.dish_code = a.dish_code
AND loss.material_code = tb_fgd.material_code
AND loss.shop_id = tb_fgd.shop_id
LEFT JOIN alg_prd.dwd_jxc_scm_stock_material_unit_df AS c --基本单位
ON tb_fgd.material_code = c.material_code
AND tb_fgd.stock_unit_code = c.material_unit_code
AND c.ds = max_pt('alg_prd.dwd_jxc_scm_stock_material_unit_df') 
GROUP BY a.shop_id,
       tb_fgd.material_code,
       c.material_unit_code,
       a.busi_date
;
