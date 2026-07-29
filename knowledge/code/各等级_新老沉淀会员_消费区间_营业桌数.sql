--odps sql 
--********************************************************************--
--创建时间:2023-06-28 14:52:56
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--DROP TABLE uat.level_old_new_pos_table_num;

CREATE TABLE  uat.level_old_new_pos_table_num LIFECYCLE 1 AS 

----考核营业桌数折算后:天-门店名-会员
WITH table_num_assess AS 
(
SELECT 
ds
,store_name
,mbr_id
,range
,SUM(
            CASE    WHEN t_scope.discount_code IN (69,88) OR t_scope.discount_scope IN (100,88) THEN t_scope.busi_table_cou
                    WHEN t_scope.discount_scope IN (80) THEN t_scope.busi_table_cou * 0.9
                    WHEN t_scope.discount_scope IN (70) THEN t_scope.busi_table_cou * 0.7 
                    ELSE 0 
            END
        ) AS table_num_assess    -- 营业桌数(考核)
FROM 
(
SELECT 
                    ds
                    ,store_name
                    ,mbr_id
                    ,CASE    WHEN t_pos.is_empl_dining = '1' AND t_pos.is_ustu_discount != '1' AND t_pos.discount_rate <= 50 THEN 50
                             WHEN t_pos.is_empl_dining = '1' AND t_pos.is_ustu_discount != '1' AND t_pos.discount_rate <= 80 AND t_pos.discount_rate > 50 THEN 80
                             WHEN t_pos.is_ustu_discount = '1' AND t_pos.discount_rate <= 69 THEN 69
                             WHEN t_pos.is_ustu_discount = '1' AND t_pos.discount_rate <= 88 AND t_pos.discount_rate > 69 THEN 88
                             WHEN t_pos.is_empl_dining != '1' AND t_pos.is_ustu_discount != '1' AND t_pos.discount_rate <= 90 AND t_pos.discount_rate > 0 THEN 90 
                             ELSE -1 
                     END AS discount_code    -- 折扣率(50员工餐5折,80员工餐8折,69大学生69折,88大学生88折,90其他9折,-1其他)
                    ,CASE    when ( t_pos.is_ustu_discount != '1' AND NVL(t_pos.rate,0) >= 1 ) OR ( t_pos.is_ustu_discount = '1' AND t_pos.discount_rate IS NULL ) THEN 100
                             WHEN t_pos.is_ustu_discount != '1' AND NVL(t_pos.rate,0) >= 0.88 AND NVL(t_pos.rate,0) < 1 THEN 88
                             WHEN t_pos.is_ustu_discount != '1' AND NVL(t_pos.rate,0) >= 0.8 AND NVL(t_pos.rate,0) < 0.88 THEN 80
                             WHEN t_pos.is_ustu_discount != '1' AND NVL(t_pos.rate,0) >= 0.7 AND NVL(t_pos.rate,0) < 0.8 THEN 70
                             WHEN t_pos.is_ustu_discount != '1' AND NVL(t_pos.rate,0) < 0.7 THEN 00 
                             ELSE NULL 
                     END AS discount_scope    -- 折扣范围(实收金额/原始金额，100:无折扣,88:88折-无折扣,8:8折-88折,7:7折--8折,0:7折及一下,null其他)
                     ,busi_table_cou
                     ,CASE WHEN actual_bill_money BETWEEN 0 AND 149 THEN '0-150元'
                           WHEN actual_bill_money BETWEEN 150 AND 299 THEN '150-300元'
                           WHEN actual_bill_money BETWEEN 300 AND 499 THEN '300-500元'
                           WHEN actual_bill_money BETWEEN 500 AND 799 THEN '500-800元'
                           ELSE  '800元以上'
                      END AS range
FROM 
(
SELECT 
ds
,store_name    -- 门店名称
,mbr_id
,discount_rate    -- 账单折扣率
,is_empl_dining    -- 是否员工餐
,is_ustu_discount    -- 是否大学支付宝
,actual_bill_money / NULLIF(bill_origin_money,0) AS rate    -- 账单实际折扣率(实收金额/原始金额)
,CASE    WHEN is_take_out_table = '1' THEN 0 ELSE CASE
         WHEN bill_origin_money >= 50 AND bill_origin_money != NVL(goods_money,0) THEN CASE
         WHEN bill_origin_money >= 300 AND NVL(busi_table_cou,0) = 0 THEN 1 
         ELSE NVL(busi_table_cou,0) 
 END ELSE 0 END END AS busi_table_cou    -- 营业桌数(考核折合前)
,NVL(actual_bill_money,0) AS actual_bill_money   -- 营业收入(含税)(账单应付款-赠卡金额-积分抵现金额-现金券金额)
FROM    edw_prd.dwd_trd_pos_bill_di
WHERE   ds BETWEEN  '20230101' AND '20230531'
AND     pay_status = '2'
AND     store_type = '大陆'
AND     store_name LIKE '%北京%'
) t_pos 
) t_scope
GROUP BY ds,store_name,mbr_id,range
)
,mbr AS (
SELECT  mbr_id
        ,mbr_level_name
        ,ds
        ,reg_time
        ,CASE WHEN reg_time BETWEEN '2023-01-01 00:00:00' AND '2023-05-31 23:59:59' THEN '新会员'
        WHEN reg_time BETWEEN '2022-08-01 00:00:00' AND '2022-12-31 23:59:59' THEN '老会员'
        ELSE '沉淀会员' END AS mbr_tag
FROM    cmdm.dim_mbr_basic
WHERE   ds BETWEEN  '20230101' AND '20230531'
and     mbr_status_code = '0'
AND     mbr_level_code IN ('1','2','3','4')
)
,real_tabs_num AS 
(
SELECT 
store_name
,real_tabs_num
FROM 
cmdm.dim_pub_store_basic
WHERE ds='20230531'
AND 	
city_name = '北京市'
)

SELECT 
a.store_name
,a.ds 
,b.mbr_level_name
,a.range
,b.mbr_tag
,SUM(a.table_num_assess) AS table_num_assess
,c.real_tabs_num
FROM 
table_num_assess a 
JOIN 
mbr b   
ON 
a.ds = b.ds 
AND 
a.mbr_id = b.mbr_id
LEFT JOIN
real_tabs_num c  
ON a.store_name = c.store_name
GROUP BY 
a.store_name
,a.ds 
,b.mbr_level_name
,a.range
,b.mbr_tag
,c.real_tabs_num
ORDER BY a.store_name,a.ds,b.mbr_level_name,a.range,b.mbr_tag
