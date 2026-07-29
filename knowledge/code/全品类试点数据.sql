--odps sql 
--********************************************************************--
--创建时间:2023-09-25 14:44:39
--创建者:刘杰 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

CREATE TABLE uat.liujie_001 LIFECYCLE 1 AS     

WITH sale AS 
    (SELECT 
            shop_id,material_code,material_base_unit_code
            ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=12,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
            AS busi_date
            ,CAST(SUM((change_amount * unit_molecule) / unit_denominator) AS DOUBLE) as open_num_today -- 本期购进
        FROM udi.ods_chain_scm_material_change_record_df a 
        LEFT JOIN 
            (SELECT 
                material_base_unit_code,material_unit_code AS material_unit,material_code AS material,unit_denominator ,unit_molecule 
            FROM 
                edw_prd.dws_itm_scm_material_unit_conversion_df
            WHERE ds = MAX_PT('edw_prd.dws_itm_scm_material_unit_conversion_df')
            ) b 
        ON a.material_code = b.material AND a.material_unit_code = b.material_unit
        WHERE ds = MAX_PT ('udi.ods_chain_scm_material_change_record_df')
        AND change_type = 'REDUCE_SALE'
        AND change_time >= CONCAT(TO_CHAR(TO_DATE('20230701','yyyymmdd'),'yyyy-mm-dd'),' ','12:00:00')
        GROUP BY shop_id,material_code,material_base_unit_code
        ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=12,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
    )
,inventory AS 
    (SELECT 
        shop_id,material_code,surplus_available_stock,ds,material_unit_code,material_name,shop_name
    FROM 
        alg_prd.src_seal_stock_scm_inventory_12_df
    WHERE 
        ds >= '20230706'
    AND ds <= '20230924'
    AND shop_name IN ('北京九十五店','北京六十五店','北京八十五店','北京六店','北京十六店','北京新八店','北京十一店','北京三十三店','北京三十八店','北京八十店',
'北京三店','北京八十三店','北京九十九店','北京四十五店','北京九十二店','北京五十五店','北京一百零四店','北京五十九店','北京五十三店','北京八十九店',
'北京五十六店','北京四十三店','北京六十六店','北京七十九店','北京一百零八店','北京五十一店','北京六十三店','北京四十一店','北京七十五店','北京一百店',
'北京八十七店','北京一百零二店','北京八十三店','北京八十二店','北京六十店','北京六十一店')
    )
,category AS 
(SELECT 
        material_code,category_name,parent_category_name,category_id,parent_category_id
    FROM 
        udi.src_chain_scm_material_category_rel_df
    WHERE ds = MAX_PT ('udi.src_chain_scm_material_category_rel_df'))
,material_list AS 
    (SELECT 
            shopid,material_code,shopname
        FROM 
            alg_prd.ads_material_recommend_num_di 
        WHERE
        ds = '20230910'  
        AND version = '20230910093252'
        AND shopname IN ('北京八十二店')
        AND status IN (0,3)
    GROUP BY 
        shopid,material_code,shopname
    )

SELECT 
    a.ds AS 日期
    ,CASE WHEN a.shop_name IN ('北京八十二店') THEN '试点门店1'
    WHEN a.shop_name IN ('北京六十店','北京六十一店') THEN '试点门店2'
    WHEN a.shop_name IN ('北京八十三店') THEN '对标店'
    else '北京均值店' end 门店分类
    ,a.shop_name
    ,c.category_name AS 物料分类
    ,a.material_name
    ,NVL(a.surplus_available_stock,0) AS 期初库存
    ,ABS(NVL(b.open_num_today,0)) AS 销量
    ,NVL(a.surplus_available_stock,0) - ABS(NVL(b.open_num_today,0)) AS 偏差值
FROM 
    material_list x
LEFT JOIN 
    inventory a
ON x.material_code = a.material_code
LEFT JOIN 
    sale b 
ON  a.shop_id = b.shop_id AND a.material_code = b.material_code 
AND a.ds = b.busi_date
LEFT JOIN 
    category c  
ON  x.material_code = c.material_code
WHERE 
    NVL(a.surplus_available_stock,0) > 0
;




