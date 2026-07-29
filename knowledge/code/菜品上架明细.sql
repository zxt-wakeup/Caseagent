WITH 
md AS (SELECT a.dw_store_id store_code,a.store_name,NVL(b.city_id,1) AS city_id,1 AS cou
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
)



,tb_fgd AS (SELECT store_code,dish_code,material_code,material_name,standard_name,stock_usage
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

    ------------------正式计算-------------------------------

select  
上架类型, 
id,审核状态,stand_store_id, d.store_name,class1_name,class2_name,class3_name,a.dish_code,dish_name
,material_code,material_name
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
 where dr='0' and ds=2024032516) b 
on a.id=b.foreign_key

where 
reporting_time>
case when SUBSTR(2024032516,9,2)='09' then concat(CONCAT_WS('-',SUBSTR(2024032516,1,4),SUBSTR(2024032516,5,2),SUBSTR(2024032516,7,2)),' 00:00:00') 
else concat(CONCAT_WS('-',SUBSTR(2024032516,1,4),SUBSTR(2024032516,5,2),SUBSTR(2024032516,7,2)),' 09:30:00') end
and reporting_time<=concat(concat(CONCAT_WS('-',SUBSTR(2024032516,1,4),SUBSTR(2024032516,5,2),SUBSTR(2024032516,7,2)),concat(' ',SUBSTR(2024032516,9,2))),':30:00')

and a.dr='0' and ds=2024032516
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
 from  udi.src_chain_scm_wf_shelve_shop_common_df where dr='0' and ds=2024032516) b 
on a.shelve_key=b.shelve_id

where 
submit_time>
case when SUBSTR(2024032516,9,2)='09' then concat(CONCAT_WS('-',SUBSTR(2024032516,1,4),SUBSTR(2024032516,5,2),SUBSTR(2024032516,7,2)),' 00:00:00') 
else concat(CONCAT_WS('-',SUBSTR(2024032516,1,4),SUBSTR(2024032516,5,2),SUBSTR(2024032516,7,2)),' 09:30:00') end
and submit_time<=concat(concat(CONCAT_WS('-',SUBSTR(2024032516,1,4),SUBSTR(2024032516,5,2),SUBSTR(2024032516,7,2)),concat(' ',SUBSTR(2024032516,9,2))),':30:00')

and a.dr='0' and ds=2024032516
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
 from  udi.src_chain_scm_wf_shelve_shop_common_df where dr='0' and ds=2024032516) b 
on a.shelve_id=b.shelve_id

where 
submit_time>
case when SUBSTR(2024032516,9,2)='09' then concat(CONCAT_WS('-',SUBSTR(2024032516,1,4),SUBSTR(2024032516,5,2),SUBSTR(2024032516,7,2)),' 00:00:00') 
else concat(CONCAT_WS('-',SUBSTR(2024032516,1,4),SUBSTR(2024032516,5,2),SUBSTR(2024032516,7,2)),' 09:30:00') end
and submit_time<=concat(concat(CONCAT_WS('-',SUBSTR(2024032516,1,4),SUBSTR(2024032516,5,2),SUBSTR(2024032516,7,2)),concat(' ',SUBSTR(2024032516,9,2))),':30:00')
and a.dr='0' and ds=2024032516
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
from  udi.src_chain_scm_wf_shelve_shop_common_df where dr='0' and ds=2024032516) b 
on a.shelve_id=b.shelve_id

where 
reporting_time>
case when SUBSTR(2024032516,9,2)='09' then concat(CONCAT_WS('-',SUBSTR(2024032516,1,4),SUBSTR(2024032516,5,2),SUBSTR(2024032516,7,2)),' 00:00:00') 
else concat(CONCAT_WS('-',SUBSTR(2024032516,1,4),SUBSTR(2024032516,5,2),SUBSTR(2024032516,7,2)),' 09:30:00') end
and reporting_time<=concat(concat(CONCAT_WS('-',SUBSTR(2024032516,1,4),SUBSTR(2024032516,5,2),SUBSTR(2024032516,7,2)),concat(' ',SUBSTR(2024032516,9,2))),':30:00')
and a.is_delete='0' and ds=2024032516
and a.approval_status <>5
)a   
left join (
    select distinct store_code,dish_code,material_code,material_name  from tb_fgd
) c  
on a .stand_store_id=c.store_code
and a.dish_code=c.dish_code
inner join (
                        SELECT 
                            distinct b.store_name,b.shop_id,b.store_code
                        FROM    
                            (SELECT * FROM alg_prd.src_feishu_extract_material_recommend_check_df 
                            WHERE SUBSTR(hs,1,8) >=  '20240201' AND check_status = '已核查'
                            AND type IN ('experiment02','experiment01','cutorder') AND status IN ('0','3')
                            ) a 
                        LEFT JOIN 
                            (SELECT * FROM alg_prd.ads_algo_material_recommend_check_df 
                            WHERE SUBSTR(ds,1,8) >=  '20240201') b  
                        ON  a.data_id = b.data_id
                        where b.store_name  is not null
                            )d 
                on a.store_name=d.store_name