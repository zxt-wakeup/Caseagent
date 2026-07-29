--odps sql 
--********************************************************************--
--创建时间:2023-06-07 16:49:10
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


SELECT * FROM alg_prd.dwd_jxc_meals_chain_df WHERE ds = '${bizdate}'



INSERT INTO TABLE alg_prd.dwd_jxc_meals_chain_df PARTITION (ds = '20230529')
SELECT '202304'
      ,'1002'
      ,'北京八十一店'
      ,CAST('13.0' AS float)
      ,CAST('10.0' AS float)
      ,'lm'
      ,'18131648435'
      ,'后堂经理'
      ,CAST('0.3' AS float)
      ,666
;

--所有门店在职离职人员
SELECT  ds
       ,store_code
       ,store_name
       ,SUM(IF(empl_status = '在职',1,0)) AS zj_cnt --在职人数
FROM cmdm.dim_per_emp_staff
WHERE ds = REPLACE(SUBSTR(lastday(to_date('${bizmon}','yyyymmdd')),1,10),'-','')
AND is_main_employ = '1'
AND store_type = '大陆'
GROUP BY ds
        ,store_code
        ,store_name
;

-- 获取上一个月的最后一天
SELECT DATE_TRUNC('MONTH',ADD_MONTHS(NOW(),-1)) - INTERVAL 1 DAY;
-- 获取上个月的最后一天
SELECT DATE_SUB(LAST_DAY(DATE_SUB(NOW(), INTERVAL 1 MONTH)), INTERVAL 0 DAY);

SELECT REPLACE(SUBSTR(lastday(to_date('${bizmon}','yyyymm')),1,10),'-','')
;



--------------------
WITH tb AS (
select 
substr(budat,1,6) pzgzrq,--凭证过账日期,
--ds,
zc_dpt03t store_name,--三级部门名称,
zt_racct   zzkm,--总账科目描述,
-- matnr 物料编码 ,
-- zt_matnr 物料名称,
-- dish_name,
-- sgtxt 项目文本,
--sum(menge) 领用数量,
sum(value1)  je--金额
from uds.ads_fin_view_zd_fymx1_mi a  --全量刷新表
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
zc_dpt03t,
zt_racct
)
,zz AS (SELECT store_code
       ,store_name
       ,SUM(IF(empl_status = '在职',1,0))
       ,SUM(IF(empl_status = '在职',1,0))/SUBSTR(REPLACE(SUBSTR(lastday(to_date('${bizmon}','yyyymm')),1,10),'-',''),7,2) AS zj_cnt --在职人数
FROM cmdm.dim_per_emp_staff
WHERE ds >= '${bizmon}' || '01'
  AND ds <= REPLACE(SUBSTR(lastday(to_date('${bizmon}','yyyymm')),1,10),'-','')
AND is_main_employ = '1'
AND store_type = '大陆'
GROUP BY store_code
        ,store_name)
SELECT tb1.store_name AS "门店名称"
      ,tb1.je AS "5月金额"
      ,tb2.je AS "4月金额"
      ,ROUND((tb1.je - tb2.je)/tb2.je*100,2) AS "总体涨幅"
      ,zz.zj_cnt
FROM tb AS tb1
LEFT JOIN zz
       ON tb1.store_name = zz.store_name
LEFT JOIN tb AS tb2
       ON tb1.store_name = tb2.store_name
      AND tb2.pzgzrq = '202304'
WHERE tb1.pzgzrq = '202305'
;

SELECT '${bizmon}' || '01',REPLACE(SUBSTR(lastday(to_date('${bizmon}','yyyymm')),1,10),'-','')