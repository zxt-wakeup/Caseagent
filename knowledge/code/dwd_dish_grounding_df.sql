--odps sql 
--********************************************************************--
--创建时间:2024-03-26 15:04:13
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH 


tb_fgd AS (SELECT store_code,store_old_code,dish_code,material_code,material_name,standard_name,stock_usage
                ,stock_unit_code,stock_unit --物料单位
                ,dish_unicode,standard_relate_id,materia_relate_id,priority
            FROM (SELECT a.store_code,a.store_old_code,a.dish_code,b.material_code,b.material_name,b.standard_name,b.stock_usage
                    ,b.stock_unit_code,b.stock_unit --物料单位
                    ,b.dish_unicode,b.standard_relate_id  ,materia_relate_id,priority
                    ,ROW_NUMBER() OVER(PARTITION BY a.store_code,a.store_old_code,dish_unicode,b.material_code ORDER BY CAST (b.stock_usage AS INT) DESC) rn1
                FROM 
                    (
                        SELECT pos_store_id,store_code,store_old_code,dish_code,bom_relate_id
                        FROM alg_prd.dwd_bom_relate_view_df
                        where ds = MAX_PT('alg_prd.dwd_bom_relate_view_df')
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
                -- AND a.rn = 1
                -- AND b.rn = 1
                )
    WHERE rn1 = 1)

    ------------------正式计算-------------------------------

INSERT OVERWRITE TABLE alg_prd.dwd_dish_grounding_df PARTITION (ds = '${bizhs}')
select  
上架类型, 
id,审核状态,stand_store_id, a.store_name,class1_name,class2_name,class3_code,class3_name,a.dish_code,dish_name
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
stand_store_id, store_name,class1_name,class2_name,class3_code,class3_name,dish_name,dish_code
,a.submit_name, a.submit_position, submit_dept,reporting_time  提交时间,
cast(a.shelf_time as string) 上架时间
from udi.src_chain_scm_wf_dish_shelf_shop_df_reminder  a 

left join (select distinct foreign_key, store_name,stand_store_id  
from  udi.src_chain_scm_wf_price_shelf_shop_df_reminder
 where dr='0' and ds='${bizhs}') b 
on a.id=b.foreign_key

where 
reporting_time>
case when SUBSTR('${bizhs}',9,2)='09' then concat(CONCAT_WS('-',SUBSTR('${bizhs}',1,4),SUBSTR('${bizhs}',5,2),SUBSTR('${bizhs}',7,2)),' 00:00:00') 
else concat(CONCAT_WS('-',SUBSTR('${bizhs}',1,4),SUBSTR('${bizhs}',5,2),SUBSTR('${bizhs}',7,2)),' 09:30:00') end
and reporting_time<=concat(concat(CONCAT_WS('-',SUBSTR('${bizhs}',1,4),SUBSTR('${bizhs}',5,2),SUBSTR('${bizhs}',7,2)),concat(' ',SUBSTR('${bizhs}',9,2))),':30:00')

and a.dr='0' and ds='${bizhs}'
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

shop_code,shop_name,level_one_name,level_two_name,level_three_code,level_three_name,dish_name,dish_code 
 ,a.create_user_name, a.job_name ,depart_name
-- ,a.shelf_time shangjia_time
,submit_time  提交时间 ,'-' 上架时间
from udi.src_chain_scm_wf_largess_df  a 

left join (select distinct shelve_id, shop_name,shop_code 
 from  udi.src_chain_scm_wf_shelve_shop_common_df where dr='0' and ds='${bizhs}') b 
on a.shelve_key=b.shelve_id

where 
submit_time>
case when SUBSTR('${bizhs}',9,2)='09' then concat(CONCAT_WS('-',SUBSTR('${bizhs}',1,4),SUBSTR('${bizhs}',5,2),SUBSTR('${bizhs}',7,2)),' 00:00:00') 
else concat(CONCAT_WS('-',SUBSTR('${bizhs}',1,4),SUBSTR('${bizhs}',5,2),SUBSTR('${bizhs}',7,2)),' 09:30:00') end
and submit_time<=concat(concat(CONCAT_WS('-',SUBSTR('${bizhs}',1,4),SUBSTR('${bizhs}',5,2),SUBSTR('${bizhs}',7,2)),concat(' ',SUBSTR('${bizhs}',9,2))),':30:00')

and a.dr='0' and ds='${bizhs}'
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

shop_code,shop_name,'-' class1_name,'-' class2_name,'-' class3_code,'-' class3_name,
dish_name,dish_code,a.create_user_name, a.job_name ,depart_name
-- ,a.shelf_time shangjia_time
,submit_time  tijiao_time ,'-' 上架时间
from udi.src_chain_scm_wf_dish_report_df_remainder  a 

left join (select distinct shelve_id, shop_name,shop_code 
 from  udi.src_chain_scm_wf_shelve_shop_common_df where dr='0' and ds='${bizhs}') b 
on a.shelve_id=b.shelve_id

where 
submit_time>
case when SUBSTR('${bizhs}',9,2)='09' then concat(CONCAT_WS('-',SUBSTR('${bizhs}',1,4),SUBSTR('${bizhs}',5,2),SUBSTR('${bizhs}',7,2)),' 00:00:00') 
else concat(CONCAT_WS('-',SUBSTR('${bizhs}',1,4),SUBSTR('${bizhs}',5,2),SUBSTR('${bizhs}',7,2)),' 09:30:00') end
and submit_time<=concat(concat(CONCAT_WS('-',SUBSTR('${bizhs}',1,4),SUBSTR('${bizhs}',5,2),SUBSTR('${bizhs}',7,2)),concat(' ',SUBSTR('${bizhs}',9,2))),':30:00')
and a.dr='0' and ds='${bizhs}'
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

shop_code,shop_name,class1_name,class2_name,class3_code,class3_name,dish_name,dish_code 
 ,a.submit_name, a.submit_position  ,submit_dept
-- ,a.shelf_time shangjia_time
,reporting_time  提交时间 ,'-' 上架时间

from udi.src_chain_scm_wf_dish_extension_df  a 

left join (select distinct shelve_id, shop_name,shop_code  
from  udi.src_chain_scm_wf_shelve_shop_common_df where dr='0' and ds='${bizhs}') b 
on a.shelve_id=b.shelve_id

where 
reporting_time>
case when SUBSTR('${bizhs}',9,2)='09' then concat(CONCAT_WS('-',SUBSTR('${bizhs}',1,4),SUBSTR('${bizhs}',5,2),SUBSTR('${bizhs}',7,2)),' 00:00:00') 
else concat(CONCAT_WS('-',SUBSTR('${bizhs}',1,4),SUBSTR('${bizhs}',5,2),SUBSTR('${bizhs}',7,2)),' 09:30:00') end
and reporting_time<=concat(concat(CONCAT_WS('-',SUBSTR('${bizhs}',1,4),SUBSTR('${bizhs}',5,2),SUBSTR('${bizhs}',7,2)),concat(' ',SUBSTR('${bizhs}',9,2))),':30:00')
and a.is_delete='0' and ds='${bizhs}'
and a.approval_status <>5
)a   
left join (
    select distinct store_code,store_old_code,dish_code,material_code,material_name  from tb_fgd
) c  
on (a.stand_store_id=c.store_code OR a.stand_store_id=c.store_old_code)
and a.dish_code=c.dish_code
;