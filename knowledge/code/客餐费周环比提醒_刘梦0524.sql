--odps sql 
--********************************************************************--
--创建时间:2023-05-24 17:21:44
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
门店名称
T-1月客餐费用
T月客餐费用
环比百分比≥20%
T-1月，月促销使用情况:未有效（有效定义为：促销时长5min以上或者促销出1份以上）使用过促销功能（促销成功的）的门店
提醒岗位:四大经理（店经理、大堂经理、后堂经理、值班经理）
提醒文案:上周本门店无促销活动，全国共计×家门店正在进行促销（取上周促销门店总数），有效降低了废弃， 请本周重点关注门店实际促销需求，并合理使用~
提醒时间:每周一中午11：00


SELECT 
FROM uds.ads_pub_store_basic_df
WHERE ds = MAX_PT('uds.ads_pub_store_basic_df')


SELECT store_name
            ,manager_region_name
            ,manager_name
            ,manager_phone
        FROM uds.ads_pub_store_basic_df
        WHERE ds = {bizdate}
        AND manager_name IS NOT NULL
        AND store_type = '大陆'

--用三级部门编码，主数据表的 sap_store_code
SELECT 
SUBSTR(budat,1,6) 凭证过账日期,
zc_dpt03k,
ba.manager_name,
ba.manager_phone,
--ds,
zc_dpt03t 三级部门名称,
zt_racct   总账科目描述,
-- matnr 物料编码 ,
-- zt_matnr 物料名称,
-- dish_name,
-- sgtxt 项目文本,
sum(menge) 领用数量,
sum(value1)  金额

from uds.ads_fin_view_zd_fymx1_mi a  --全量刷新表
JOIN uds.ads_pub_store_basic_df AS ba  
  ON a.zc_dpt03k = ba.sap_store_code
 AND ba.ds = MAX_PT('uds.ads_pub_store_basic_df')
left join (
              SELECT distinct material_code, material_name
            --   ,
            --    dish_code,standard_name,stock_usage
            --     ,stock_unit_code,stock_unit --物料单位
            --     ,dish_unicode,standard_relate_id
              FROM (SELECT a.dish_code,b.material_code,b.material_name,b.standard_name,b.stock_usage
                    ,b.stock_unit_code,b.stock_unit --物料单位
                    ,b.dish_unicode,b.standard_relate_id
                    ,ROW_NUMBER() OVER(PARTITION BY dish_unicode,b.material_code ORDER BY CAST (b.stock_usage AS INT) DESC) rn1
                FROM 
                    (SELECT 
                        bom_relate_id,dish_code
                        ,ROW_NUMBER() OVER(PARTITION BY dish_code ORDER BY area_type DESC) rn 
                    FROM 
                        udi.src_aidish_pro_bom_area_df 
                    WHERE
                        ds = '${bizdate}' AND change_status = "1" AND dr ='N'
                    ) a 
                INNER JOIN 
                    (SELECT 
                        bom_relate_id,materia_relate_id,material_code,material_name,standard_name,standard_relate_id
                        ,stock_usage,stock_unit,stock_unit_code,dish_unicode
                    FROM 
                        udi.src_aidish_pro_bom_stock_consume_df 
                    WHERE 
                        ds = '${bizdate}' AND status = 'Y' AND dr ='N'
                    ) b
                ON  a.bom_relate_id = b.bom_relate_id
                AND a.rn = 1)
                WHERE rn1 = 1
         ) b
on CAST(matnr as int ) = cast(b.material_code as int)
--  --取菜品名称
--  left join  (select distinct dish_code ,dish_name from cmdm.dim_itm_dish
--              where ds='${bizdate}') c   
-- on b.dish_code = c.dish_code

 WHERE ms>='202304'
 and  zt_racct='员工餐' 
 AND sgtxt like '%公共组领用商品%'
 and  b.material_code is not null and  b.material_name not like '%员工%'
group by substr(budat,1,6),
zc_dpt03k,
ba.manager_name,
ba.manager_phone,
zc_dpt03t,
zt_racct
;


SELECT store_code,store_name,employ_name,employ_phone,job_name
FROM edw_prd.dwd_per_emp_staff_df
WHERE ds = 20230523
  AND job_name IN ('大堂经理','后堂经理','值班经理')
  AND empl_status = '在职'
;