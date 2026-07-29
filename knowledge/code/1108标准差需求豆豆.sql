drop table alg_prd_Dev.dd_1108;
create table alg_prd_Dev.dd_1108 AS 
SELECT store_code AS "门店编码"
      ,store_name AS "门店名称"
      ,material_code AS "物料编码"
      ,material_name AS "物料名称"
      ,biz_date AS "业务日期"
      ,sale_avg AS "均值"
      ,sale_standard AS "标准差"
FROM (
        SELECT a.store_code,st.store_name,a.material_code,a.material_name,a.biz_date,a.sale_avg,a.sale_standard
            ,row_number() OVER (PARTITION BY a.store_code, a.material_code,a.biz_date ORDER BY a.ds DESC) AS rn
        FROM alg_prd.dwd_forecast_dish_psd_di AS a
        LEFT JOIN cmdm.dim_pub_store_basic AS st 
                ON st.ds = MAX_PT('cmdm.dim_pub_store_basic')
            AND a.store_code = st.store_code
        LEFT JOIN alg_prd.ads_jxc_material_grading_df AS ma
                ON ma.ds = MAX_PT('alg_prd.ads_jxc_material_grading_df')
            AND a.material_code = ma.material_code
        WHERE a.ds >= 20231005
        AND st.store_name IN ('西安二店','西安十一店','西安十五店','西安二十六店'
                            ,'西安二十九店','西安三十三店','西安三十八店','西安四十二店'
                            ,'西安四十七店','西安五十八店','西安六店','西安九店','西安十店'
                            ,'西安十三店','西安十七店','西安十九店','西安二十店','西安二十二店'
                            ,'西安二十三店','西安二十七店','西安三十四店','西安三十六店'
                            ,'西安三十七店','西安四十六店','西安四十八店','西安五十三店'
                            ,'西安五十五店','西安六十店','西安六十四店','宝鸡一店','北京三店'
                            ,'北京十一店','北京十七店','北京十九店','北京三十五店','北京四十三店'
                            ,'北京五十店','北京五十一店','北京五十五店','北京九十三店','北京八十二店'
                            ,'西安二十八店','北京七十五店','沧州一店','黄骅一店','秦皇岛二店'
                            ,'唐山二店','唐山三店','唐山一店','天津八店','天津二十八店','天津二十店'
                            ,'天津二十六店','天津二十四店','天津二十五店','天津二十一店','天津九店'
                            ,'天津六店','天津七店','天津三店','天津三十店','天津三十二店','天津三十三店'
                            ,'天津三十四店','天津三十五店','天津十八店','天津十店','天津十二店'
                            ,'天津十六店','天津十七店','天津十五店','天津四店','天津五店','西安四十九店'
                            )
        AND ma.parent_category_id = 'C25A97FCD00000008E0000000035700A'
)
WHERE rn = 1
;

drop table alg_prd_Dev.dd_1108;
create table alg_prd_Dev.dd_1108 AS 
SELECT store_code AS "门店编码"
      ,store_name AS "门店名称"
      ,material_code AS "物料编码"
      ,material_name AS "物料名称"
      ,biz_date AS "业务日期"
      ,sale_avg AS "均值"
      ,sale_standard AS "标准差"
FROM (
        SELECT a.store_code,st.store_name,a.material_code,a.material_name,a.biz_date,a.sale_avg,a.sale_standard
            ,row_number() OVER (PARTITION BY a.store_code, a.material_code,a.biz_date ORDER BY a.ds DESC) AS rn
        FROM alg_prd.dwd_forecast_dish_psd_di_cdd_1108 AS a
        LEFT JOIN cmdm.dim_pub_store_basic AS st 
                ON st.ds = MAX_PT('cmdm.dim_pub_store_basic')
            AND a.store_code = st.store_code
        LEFT JOIN alg_prd.ads_jxc_material_grading_df AS ma
                ON ma.ds = MAX_PT('alg_prd.ads_jxc_material_grading_df')
            AND a.material_code = ma.material_code
        WHERE a.ds >= 20231005
        AND st.store_name IN ('西安二店','西安十一店','西安十五店','西安二十六店'
                            ,'西安二十九店','西安三十三店','西安三十八店','西安四十二店'
                            ,'西安四十七店','西安五十八店','西安六店','西安九店','西安十店'
                            ,'西安十三店','西安十七店','西安十九店','西安二十店','西安二十二店'
                            ,'西安二十三店','西安二十七店','西安三十四店','西安三十六店'
                            ,'西安三十七店','西安四十六店','西安四十八店','西安五十三店'
                            ,'西安五十五店','西安六十店','西安六十四店','宝鸡一店','北京三店'
                            ,'北京十一店','北京十七店','北京十九店','北京三十五店','北京四十三店'
                            ,'北京五十店','北京五十一店','北京五十五店','北京九十三店','北京八十二店'
                            ,'西安二十八店','北京七十五店','沧州一店','黄骅一店','秦皇岛二店'
                            ,'唐山二店','唐山三店','唐山一店','天津八店','天津二十八店','天津二十店'
                            ,'天津二十六店','天津二十四店','天津二十五店','天津二十一店','天津九店'
                            ,'天津六店','天津七店','天津三店','天津三十店','天津三十二店','天津三十三店'
                            ,'天津三十四店','天津三十五店','天津十八店','天津十店','天津十二店'
                            ,'天津十六店','天津十七店','天津十五店','天津四店','天津五店','西安四十九店'
                            )
        AND ma.parent_category_id = 'C25A97FCD00000008E0000000035700A'
)
WHERE rn = 1
;




SELECT COUNT(1),COUNT(DISTINCT material_code)
FROM alg_prd.ads_jxc_material_grading_df
WHERE ds = MAX_PT('alg_prd.ads_jxc_material_grading_df')
;


SELECT store_code,store_name
FROM cmdm.dim_pub_store_basic 
WHERE ds = 20231107
  AND store_name IN (
      '上海一店','上海二店','上海五店','上海十四店','上海六店','上海七店','上海十二店','上海十三店'
      ,'上海二十二店','上海四十二店','上海三十八店','上海五十三店','上海五十五店','上海四十三店'
      ,'上海六十三店','上海五十九店','上海七十一店','上海六十六店','上海七十店','上海七十七店'
      ,'上海九十店','上海九十五店','上海一百零五店','上海九十八店','上海九十七店','上海一百一十二店'
      ,'天津六店','天津三店','天津四店','天津五店','天津一店','天津七店','天津九店','天津八店'
      ,'天津十店','天津二十店','天津三十店','天津二十八店','南京一店','南京二店','南京三店'
      ,'南京六店','南京七店','南京八店','南京九店','南京十一店','南京十七店','南京二十一店'
      ,'南京二十五店','南京三十四店','南京二十六店','南京三十店'
  )
;