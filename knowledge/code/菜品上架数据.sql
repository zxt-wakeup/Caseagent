WITH 
md AS (SELECT a.pos_store_id store_code,a.store_name,NVL(b.city_id,1) AS city_id,1 AS cou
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
    ON a.area_name = md.store_name
    WHERE a.area_type = 3 --在BOM区域表中查找出门店级别
    AND a.ds = MAX_PT('udi.src_aidish_pro_bom_area_df')
    AND a.change_status = "1" 
    --AND a.nation_code = 'CN'
    AND channel_code = 'POS'
    AND a.dr ='N'
    )
,ct AS (SELECT --城市
        md.store_code,bom_relate_id,dish_code
        ,2 AS rn
    FROM 
        udi.src_aidish_pro_bom_area_df AS a
    JOIN md
    ON a.area_code = md.city_id
    WHERE a.area_type = 2
    AND a.ds = MAX_PT ( ' udi.src_aidish_pro_bom_area_df')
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
    AND a.ds =  MAX_PT ( ' udi.src_aidish_pro_bom_area_df')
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
),tb_fgd AS (SELECT store_code,dish_code,material_code,material_name,standard_name,stock_usage
                ,stock_unit_code,stock_unit --物料单位
                ,dish_unicode,standard_relate_id,materia_relate_id,priority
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
                        ds =  MAX_PT ( 'udi.src_aidish_pro_bom_stock_consume_df') AND status = 'Y' AND dr ='N'
                    ) b
                ON  a.bom_relate_id = b.bom_relate_id
                AND a.rn = 1
                -- AND b.rn = 1
                )
    WHERE rn1 = 1)

-----开货配置店物料
,tb AS (SELECT  x.pos_store_id,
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
    ------------------正式计算-------------------------------

select  
上架类型, 
id,审核状态,stand_store_id, d.store_name,class1_name,class2_name,class3_name,a.dish_code,dish_name
,material_code,material_name,
if_open,
if_replace_open
,submit_name, submit_position, submit_dept,  提交时间,
上架时间
from 
(

select
'门店上架' 上架类型, 
a.id,
 case  approval_status  
 when  0 then '未提交'
 when 1 then '待审核'
 when  2 then '审核中'  
 when 6 then '审核通过'
 when 3 then '审核不通过'
 end    审核状态,
stand_store_id, store_name,class1_name,class2_name,class3_name,dish_name,dish_code
,a.submit_name, a.submit_position, submit_dept,reporting_time  提交时间,
cast(a.shelf_time as string) 上架时间
from udi.src_chain_scm_wf_dish_shelf_shop_df_reminder  a 

left join (select distinct foreign_key, store_name,stand_store_id  
from  udi.src_chain_scm_wf_price_shelf_shop_df_reminder
 where dr='0' and ds='${bizdatehh}') b 
on a.id=b.foreign_key

where 
reporting_time>
case when SUBSTR('${bizdatehh}',9,2)='08' then concat(CONCAT_WS('-',SUBSTR('${bizdatehh}',1,4),SUBSTR('${bizdatehh}',5,2),SUBSTR(REPLACE(REPLACE(DATEADD(TO_DATE(SUBSTR('${bizdatehh}',1,8),'yyyymmdd'),-1,'dd'),1,10),'-',''),7,2)),' 17:00:00') 
else concat(CONCAT_WS('-',SUBSTR('${bizdatehh}',1,4),SUBSTR('${bizdatehh}',5,2),SUBSTR('${bizdatehh}',7,2)),' 08:00:00') end
and a.dr='0' and ds='${bizdatehh}'
and  approval_status<>3

union all  


select 
'赠品上架' 上架类型, 
a.id,
case status
when  0 then '未提交'
when 1 then '待审核'
when  2 then '审核中'  
when 4 then '审核通过'
when 3 then '审核不通过'
end    审核状态,

shop_code,shop_name,level_one_name,level_two_name,level_three_name,dish_name,dish_code 
 ,a.create_user_name, a.job_name ,depart_name
-- ,a.shelf_time shangjia_time
,submit_time  提交时间 ,'-' 上架时间
from udi.src_chain_scm_wf_largess_df  a 

left join (select distinct shelve_id, shop_name,shop_code 
 from  udi.src_chain_scm_wf_shelve_shop_common_df where dr='0' and ds='${bizdatehh}') b 
on a.shelve_key=b.shelve_id

where 
submit_time>
case when SUBSTR('${bizdatehh}',9,2)='08' then concat(CONCAT_WS('-',SUBSTR('${bizdatehh}',1,4),SUBSTR('${bizdatehh}',5,2),SUBSTR(TO_CHAR(DATEADD(TO_DATE(SUBSTR('${bizdatehh}',1,8),'yyyymmdd'),-1,'dd'),'yyyymmdd'),7,2)),' 17:00:00') 
else concat(CONCAT_WS('-',SUBSTR('${bizdatehh}',1,4),SUBSTR('${bizdatehh}',5,2),SUBSTR('${bizdatehh}',7,2)),' 08:00:00') end

and a.dr='0' and ds='${bizdatehh}'
and  a.status <>3

union ALL 

select 
'新品上架' 上架类型, 
a.id,
case status
when  0 then '未提交'
when 1 then '待审核'
when  2 then '审核中'  
when 6 then '审核通过'
when 3 then '审核不通过'
when 7 then '归档'
end    审核状态,

shop_code,shop_name,'-' class1_name,'-' class2_name,'-' class3_name,
dish_name,dish_code,a.create_user_name, a.job_name ,depart_name
-- ,a.shelf_time shangjia_time
,submit_time  tijiao_time ,'-' 上架时间
from udi.src_chain_scm_wf_dish_report_df_remainder  a 

left join (select distinct shelve_id, shop_name,shop_code 
 from  udi.src_chain_scm_wf_shelve_shop_common_df where dr='0' and ds='${bizdatehh}') b 
on a.shelve_id=b.shelve_id

where 
submit_time>
case when SUBSTR('${bizdatehh}',9,2)='08' then concat(CONCAT_WS('-',SUBSTR('${bizdatehh}',1,4),SUBSTR('${bizdatehh}',5,2),SUBSTR(TO_CHAR(DATEADD(TO_DATE(SUBSTR('${bizdatehh}',1,8),'yyyymmdd'),-1,'dd'),'yyyymmdd'),7,2)),' 17:00:00') 
else concat(CONCAT_WS('-',SUBSTR('${bizdatehh}',1,4),SUBSTR('${bizdatehh}',5,2),SUBSTR('${bizdatehh}',7,2)),' 08:00:00') end

and a.dr='0' and ds='${bizdatehh}'
and a.status <>3

UNION  ALL 

select 
'新品推广' 上架类型, 
a.id,
case approval_status
when  0 then '未发起'
when 1 then '未提交'
when  2 then '待审核'  
when 4 then '审核通过'
when 3 then '审核中'
when 5 then '审核不通过'
end    审核状态,

shop_code,shop_name,class1_name,class2_name,class3_name,dish_name,dish_code 
 ,a.submit_name, a.submit_position  ,submit_dept
-- ,a.shelf_time shangjia_time
,reporting_time  提交时间 ,'-' 上架时间

from udi.src_chain_scm_wf_dish_extension_df  a 

left join (select distinct shelve_id, shop_name,shop_code  
from  udi.src_chain_scm_wf_shelve_shop_common_df where dr='0' and ds='${bizdatehh}') b 
on a.shelve_id=b.shelve_id

where 
reporting_time>
case when SUBSTR('${bizdatehh}',9,2)='08' then concat(CONCAT_WS('-',SUBSTR('${bizdatehh}',1,4),SUBSTR('${bizdatehh}',5,2),SUBSTR(TO_CHAR(DATEADD(TO_DATE(SUBSTR('${bizdatehh}',1,8),'yyyymmdd'),-1,'dd'),'yyyymmdd'),7,2)),' 17:00:00') 
else concat(CONCAT_WS('-',SUBSTR('${bizdatehh}',1,4),SUBSTR('${bizdatehh}',5,2),SUBSTR('${bizdatehh}',7,2)),' 08:00:00') end

and a.is_delete='0' and ds='${bizdatehh}'
and a.approval_status <>5
)a   
left join (
    select tb_fgd.store_code,tb_fgd.dish_code,tb_fgd.material_code,tb_fgd.material_name
          ,IF(tb.material_code IS NOT NULL,'是','否') AS if_open
          ,IF(b.material_code IS NOT NULL,'是','否') AS if_replace_open
      from tb_fgd    
    LEFT JOIN tb 
      ON tb_fgd.store_code = tb.pos_store_id
     AND tb_fgd.material_code = tb.material_code
    LEFT JOIN 
        (SELECT
            material_code,MAX(material_group_id) AS material_replace_code
        FROM alg_prd.src_jxc_scm_material_group_relation_df
        WHERE ds = MAX_PT ('alg_prd.src_jxc_scm_material_group_relation_df')
        AND dr = 'N'
        GROUP BY material_code
        ) b  
    ON  tb_fgd.material_code = b.material_code
    GROUP BY tb_fgd.store_code,tb_fgd.dish_code,tb_fgd.material_code,tb_fgd.material_name
          ,IF(tb.material_code IS NOT NULL,'是','否')
          ,IF(b.material_code IS NOT NULL,'是','否')
) c  
on a .stand_store_id=c.store_code
and a.dish_code=c.dish_code
inner join (
                        SELECT 
                            distinct b.store_name,b.shop_id,b.store_code
                        FROM    
                            (SELECT * FROM alg_prd.dwd_seal_stock_extract_check_df_transfer 
                            WHERE SUBSTR(hs,1,8) >=  '20240201' AND check_status = '2'
                            AND type IN ('experiment02','experiment01','cutorder') AND status IN ('0','3')
                            ) a 
                        LEFT JOIN 
                            (SELECT * FROM alg_prd.ads_algo_material_recommend_check_df 
                            WHERE SUBSTR(ds,1,8) >=  '20240201') b  
                        ON  a.data_id = b.data_id
                        where b.store_name  is not null
                        
  AND b.shop_id IN (SELECT  shop_id
                FROM    alg_prd.src_scm_white_list_common_configuration_shop_df
                WHERE   ds = MAX_PT ('alg_prd.src_scm_white_list_common_configuration_shop_df')
                AND     config_id = 10062
                AND     dr = 'N')
                            )d 
                on a.store_name=d.store_name
WHERE (NOT EXISTS(
               SELECT 1
                FROM alg_prd.dwd_dish_basck_classify_df AS b
                WHERE ds = MAX_PT('alg_prd.dwd_dish_basck_classify_df')
                AND category_id IN ('47','34','41','44','43','45','42')
                -- AND a.store_code = b.store_code
                AND a.dish_code = b.dish_code
            )
        OR a.dish_code IN ('14010035','14010200','14010063','14010193','14010201','11010030','14010217','90002543','14010186','70003029','90005116','90005124','90005125','90005126','90005127','90005129','90005130','90005131','90005132','90005133','90005134','90005135','90005136','90005137','90005138','90005139','90005140','90005141','90005142','90005143','90005144','90005145','90005146','90005147','90005148','90005149','90005150','90005151','90005152','90005153','90005154','90005155','90005156','90005157','90005158','90005159','90005328','90005329','90005330','90005331','90005332','90005334','90005335','90005336','90005337','90005338','90005339','90005340','90005341','90005342','90005459','90005460','90005461','90005532','90005533','90005534','90005535','90005536','90005537','90005538','90005539','90005540','90005541','90005781','90005852')
    );