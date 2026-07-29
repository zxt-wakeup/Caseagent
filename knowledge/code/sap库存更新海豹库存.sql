DROP TABLE liuj_inven_sap_001;
CREATE TABLE liuj_inven_sap_001 LIFECYCLE 10 AS
WITH base AS 
    (
SELECT
	a.id,a.shop_id,a.material_code
FROM
	(SELECT * FROM alg_prd.src_seal_stock_scm_inventory_12_df WHERE ds = '20231101') AS a
	LEFT JOIN (SELECT * FROM udi.src_chain_scm_material_category_rel_df WHERE ds = '20231030') AS b ON a.material_code = b.material_code
WHERE b.parent_category_name!="酒水" and a.shop_name not in (

'北京一百店',
'北京一百零三店',
'北京一百零二店',
'北京一百零五店',
'北京一百零八店',
'北京一百零四店',
'北京七十一店',
'北京七十七店',
'北京七十三店',
'北京七十九店',
'北京七十二店',
'北京七十五店',
'北京七十四店',
'北京七十店',
'北京三十三店',
'北京三十九店',
'北京三十二店',
'北京三十五店',
'北京三十八店',
'北京三十店',
'北京三店',
'北京九十一店',
'北京九十三店',
'北京九十九店',
'北京九十二店',
'北京九十八店',
'北京九十四店',
'北京九十店',
'北京二十一店',
'北京二十七店',
'北京二十三店',
'北京二十八店',
'北京二十六店',
'北京二十四店',
'北京二店',
'北京五十一店',
'北京五十三店',
'北京五十九店',
'北京五十五店',
'北京五十八店',
'北京五十六店',
'北京五十四店',
'北京五十店',
'北京八十七店',
'北京八十三店',
'北京八十九店',
'北京八十二店',
'北京八十八店',
'北京八十六店',
'北京八十店',
'北京六十一店',
'北京六十七店',
'北京六十三店',
'北京六十九店',
'北京六十五店',
'北京六十八店',
'北京六十六店',
'北京六十店',
'北京六店',
'北京十一店',
'北京十七店',
'北京十三店',
'北京十九店',
'北京十六店',
'北京十四店',
'北京四十一店',
'北京四十七店',
'北京四十三店',
'北京四十五店',
'北京四十店',
'北京新八店',
'北京新四店',
'上饶二店',
'鹰潭一店',
'仁怀二店',
'南昌五店',
'南昌一店',
'贵阳一店',
'贵阳二店',
'贵阳四店',
'赣州二店',
'吉安一店',
'南昌六店',
'贵阳五店',
'抚州一店',
'九江一店',
'南昌十店',
'萍乡一店',
'萍乡二店',
'南昌二店',
'景德镇一店',
'新余一店',
'九江二店',
'兴义一店',
'凯里一店',
'南昌七店',
'南昌三店',
'南昌九店',
'南昌八店',
'南昌十一店',
'南昌四店',
'吉安二店',
'贵阳七店',
'贵阳九店',
'贵阳八店',
'赣州一店',
'都匀一店',
'唐山三店',
'天津十店',
'天津二十八店',
'天津六店',
'天津十二店',
'天津十五店',
'天津十三店',
'天津二十四店',
'天津三十店',
'天津三十三店',
'天津八店',
'天津五店',
'唐山一店',
'天津三十五店',
'天津九店',
'天津三十一店',
'天津三十六店',
'天津四店',
'秦皇岛一店',
'天津七店',
'唐山六店',
'天津三店',
'天津十六店',
'天津十八店',
'天津二十一店',
'天津十九店',
'天津三十二店',
'天津十七店',
'天津二十店',
'迁安一店',
'任丘一店',
'天津二十七店',
'天津二十五店',
'天津二十六店',
'唐山二店',
'沧州一店',
'秦皇岛二店',
'天津一店',
'黄骅一店',
'西安三十三店'

)  and  id not in (

select id from (SELECT * FROM alg_prd.src_seal_stock_scm_inventory_12_df WHERE ds = '20231101') as a LEFT JOIN (SELECT * FROM udi.src_chain_scm_material_category_rel_df WHERE ds = '20231030') AS b ON a.material_code = b.material_code
where a.shop_name in (
"西安十一店",
"西安二十六店",
"西安二店",
"西安三十三店",
"西安三十八店",
"西安四十二店",
"西安四十七店",
"西安五十八店",
"西安六店",
"西安九店",
"西安十店",
"西安十三店",
"西安十七店",
"西安十九店",
"西安二十店",
"西安二十二店",
"西安二十三店",
"西安二十七店",
"西安三十四店",
"西安三十六店",
"西安三十七店",
"西安四十六店",
"西安四十八店",
"西安五十三店",
"西安五十五店",
"西安六十店",
"西安六十四店",
"宝鸡一店",
"西安二十八店",
"渭南三店",
"西安四十九店",
"北京三店",
"北京十一店",
"北京十七店",
"北京十九店",
"北京三十五店",
"北京四十三店",
"北京五十店",
"北京五十一店",
"北京五十五店",
"北京九十三店",
"北京七十五店",
"北京八十二店",
"沧州一店",
"黄骅一店",
"秦皇岛二店",
"唐山一店",
"唐山二店",
"唐山三店",
"天津三店",
"天津四店",
"天津五店",
"天津六店",
"天津七店",
"天津八店",
"天津九店",
"天津十店",
"天津十二店",
"天津十五店",
"天津十六店",
"天津十七店",
"天津十八店",
"天津二十店",
"天津二十一店",
"天津二十四店",
"天津二十五店",
"天津二十六店",
"天津二十八店",
"天津三十店",
"天津三十二店",
"天津三十三店",
"天津三十四店",
"天津三十五店"


) and b.parent_category_name="火锅底料"

) and id not in (


select id from (SELECT * FROM alg_prd.src_seal_stock_scm_inventory_12_df WHERE ds = '20231101') as a LEFT JOIN (SELECT * FROM udi.src_chain_scm_material_category_rel_df WHERE ds = '20231030') AS b ON a.material_code = b.material_code
where a.shop_name in (
"西安十一店",
"西安二十六店",
"西安二店",
"西安三十三店",
"西安三十八店",
"西安四十二店",
"西安四十七店",
"西安五十八店",
"西安六店",
"西安九店",
"西安十店",
"西安十三店",
"西安十七店",
"西安十九店",
"西安二十店",
"西安二十二店",
"西安二十三店",
"西安二十七店",
"西安三十四店",
"西安三十六店",
"西安三十七店",
"西安四十六店",
"西安四十八店",
"西安五十三店",
"西安五十五店",
"西安六十店",
"西安六十四店",
"宝鸡一店",
"西安二十八店",
"渭南三店",
"西安四十九店",
"北京三店",
"北京十一店",
"北京十七店",
"北京十九店",
"北京三十五店",
"北京四十三店",
"北京五十店",
"北京五十一店",
"北京五十五店",
"北京九十三店",
"北京七十五店",
"北京八十二店",
"沧州一店",
"黄骅一店",
"秦皇岛二店",
"唐山一店",
"唐山二店",
"唐山三店",
"天津三店",
"天津四店",
"天津五店",
"天津六店",
"天津七店",
"天津八店",
"天津九店",
"天津十店",
"天津十二店",
"天津十五店",
"天津十六店",
"天津十七店",
"天津十八店",
"天津二十店",
"天津二十一店",
"天津二十四店",
"天津二十五店",
"天津二十六店",
"天津二十八店",
"天津三十店",
"天津三十二店",
"天津三十三店",
"天津三十四店",
"天津三十五店"


) and b.parent_category_name="火锅底料"



) and id not in (


select id from (SELECT * FROM alg_prd.src_seal_stock_scm_inventory_12_df WHERE ds = '20231101') as a LEFT JOIN (SELECT * FROM udi.src_chain_scm_material_category_rel_df WHERE ds = '20231030') AS b ON a.material_code = b.material_code
where a.shop_name in (
"北京二十六店",
"北京六十店",
"北京六十一店",
"北京八十二店",
"北京一百零三店",
"天津三十店",
"天津六店",
"天津八店",
"天津二十四店",
"天津二十八店"


) and b.parent_category_name="冷冻"




) and id not in (


select id from (SELECT * FROM alg_prd.src_seal_stock_scm_inventory_12_df WHERE ds = '20231101') as a LEFT JOIN (SELECT * FROM udi.src_chain_scm_material_category_rel_df WHERE ds = '20231030') AS b ON a.material_code = b.material_code
where a.shop_name in (

"北京二十六店",
"北京六十店",
"北京六十一店",
"北京八十二店",
"天津三十店",
"天津六店",
"天津八店",
"天津二十四店",
"天津二十八店"


) and b.parent_category_name="果蔬"


)and id not in (


select id from (SELECT * FROM alg_prd.src_seal_stock_scm_inventory_12_df WHERE ds = '20231101') as a LEFT JOIN (SELECT * FROM udi.src_chain_scm_material_category_rel_df WHERE ds = '20231030') AS b ON a.material_code = b.material_code
where a.shop_name in (

"北京二十六店",
"北京六十店",
"北京六十一店",
"北京八十二店",
"天津三十店",
"天津六店",
"天津八店",
"天津二十四店",
"天津二十八店"


) and b.parent_category_name="常温"




) and id not in (


select id from (SELECT * FROM alg_prd.src_seal_stock_scm_inventory_12_df WHERE ds = '20231101') as a LEFT JOIN (SELECT * FROM udi.src_chain_scm_material_category_rel_df WHERE ds = '20231030') AS b ON a.material_code = b.material_code
where a.shop_name in (

"北京二十六店",
"北京六十店",
"北京六十一店",
"北京八十二店",
"北京一百零三店",
"天津三十店",
"天津六店",
"天津八店",
"天津二十四店",
"天津二十八店"


) and b.parent_category_name="保鲜"




)
    )

,mard AS 
    (SELECT * FROM udi.src_jxc_mard_hf WHERE hs = MAX_PT ('udi.src_jxc_mard_hf') AND werks = lgort)
,store AS 
    (SELECT  store_code
        ,store_name
        ,pos_store_id
        ,sap_store_id
        ,city_name
        ,code AS customer_code
        ,store_no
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
WHERE   ds = MAX_PT('cmdm.dim_pub_store_basic'))
SELECT 
    --a.id,NVL(c.labst,0) AS labst
    COUNT(1)
FROM 
    base a 
LEFT JOIN 
    store b 
ON  a.shop_id = b.pos_store_id 
LEFT JOIN 
    mard c 
ON b.sap_store_id = c.werks AND a.material_code = CAST(matnr AS INT )


;








SELECT COUNT(1) FROM liuj_inven_sap_001
;

SELECT * FROM udi.src_jxc_mard_hf WHERE hs = MAX_PT ('udi.src_jxc_mard_hf') 
AND werks = '2861' AND CAST(matnr AS int) = '8702983'
;

SELECT material_name FROM liuj_inven_sap_001
WHERE labst IS NULL
GROUP BY material_name
;

SELECT material_name FROM alg_prd.src_seal_stock_scm_inventory_12_df WHERE ds = '20231101'
AND id IN (SELECT id FROM liuj_inven_sap_001
WHERE labst IS NULL)
GROUP BY material_name
;
