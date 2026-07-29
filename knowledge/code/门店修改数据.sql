DROP TABLE uat.liuj003;
CREATE TABLE uat.liuj003 LIFECYCLE 1 AS 
SELECT
    a.store_name
    ,a.ds
    ,a.material_code
    ,a.material_name
    ,c.parent_category_name
    ,c.category_name
    ,'' AS spec_proportion
    ,recommend_num
    ,recommend_unit
    ,actual_num
    ,actual_unit
FROM 
alg_prd.ads_algo_sales_order_item_df a 
LEFT JOIN 
    (SELECT 
        material_code,category_name,parent_category_name,category_id,parent_category_id
    FROM 
        udi.src_chain_scm_material_category_rel_df
    WHERE ds = MAX_PT ('udi.src_chain_scm_material_category_rel_df')
    ) c
ON  a.material_code = c.material_code
WHERE ds >= '20240126' AND ds <= '20240217'
AND store_name IN 
(
--     ('北京八十二店',
-- '北京六十店',
-- '北京六十一店',
-- '北京一百零三店',
-- '北京一百零八店',
-- '北京三店',
-- '北京十七店',
-- '北京十九店',
-- '北京三十五店',
-- '北京五十店',
-- '北京五十一店',
-- '北京五十五店',
-- '北京九十三店',
-- '北京七十五店',
-- '天津六店',
-- '天津八店',
-- '天津二十四店',
-- '天津二十八店',
-- '天津三十店',
-- '唐山二店',
-- '天津三店',
-- '天津九店',
-- '天津十店',
-- '天津十二店',
-- '天津二十店',
-- '天津二十五店',
-- '天津三十三店',
-- '天津三十四店',
-- '秦皇岛一店',
-- '天津二十七店',
-- '天津三十六店',
-- '天津三十一店',
-- '天津十九店',
-- '天津十三店',
-- '黄骅一店',
-- '唐山一店',
-- '唐山三店',
-- '天津四店',
-- '天津五店',
-- '天津七店',
-- '天津十六店',
-- '天津十七店',
-- '天津十八店',
-- '天津二十一店',
-- '天津二十六店',
-- '天津三十二店',
-- '天津三十五店',
-- '武汉三十七店',
'重庆一店',
'重庆二店',
'重庆三店',
'重庆四店',
'重庆五店',
'重庆六店',
'重庆九店',
'重庆十店',
'重庆十一店',
'重庆二十三店',
'重庆三十二店',
'万州一店')
AND c.parent_category_name
IN ('果蔬','保鲜','常温')
;

SELECT COUNT(1) FROm uat.liuj003;

SELECT * FROm uat.liuj003 WHERE store_name = '万州一店';