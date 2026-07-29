--odps sql 
--********************************************************************--
--创建时间:2023-03-15 10:22:43
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

---营销同事提供活动数据
套餐名称：228/238日销双人餐 套餐编号： 1000000145

套餐名称：388/398日销四人餐 套餐编号： 1000000146

这个3月1日至3月31日


---套餐详情
SELECT * FROM cmdm.dim_itm_dish
WHERE ds = 20230313
AND dish_type = '4'
AND is_delete = 'N'
AND is_sale = 'Y'
AND dish_code IN ('1000000145','1000000146')
;

---找到套餐对应销售菜品
SELECT adb_time,dish_parent_name,count(1)
FROM uds.ads_itm_mainland_dish_combo_detail_mi
WHERE ms = 202302
group by adb_time,dish_parent_name
;

SELECT dish_parent_code,dish_parent_name,convert_dish_code,convert_dish_name,standard_name
FROM uds.ads_itm_mainland_dish_combo_detail_mi
WHERE ms = 202303
group by dish_parent_code,dish_parent_name,convert_dish_code,convert_dish_name,standard_name
;



--开发数据 0215-0314
--业务日期 门店信息 双人餐订单数 双人餐销售额 四人餐订单数 四人餐销售额 整体订单数 整体销售额 套餐菜品(非套餐)数量 套餐菜品(非套餐)金额 套餐菜品(非套餐)金额占比
WITH tb AS (SELECT 
        store_code  --门店编码
        ,store_name --门店名称
        ,busi_date  --业务日期
        ,count(1) AS bill_no   --订单数
        --,COUNT(DISTINCT bill_no)
        ,SUM(bill_money) AS bill_money --订单金额
        ,ds
        ,SUM(nvl(person_cou,0)) as person_cou --就餐人数
    FROM edw_prd.dwd_trd_pos_bill_di  
    WHERE ds >= '20230215'
    and pay_status = '2'
    AND store_code IN (SELECT store_code
                        FROM
                        cmdm.dim_pub_store_basic
                        WHERE
                        ds >= '20230215'
                        AND store_status_code = 0
                        AND store_type='大陆'
                        )
    GROUP BY 
        store_code
        ,store_name
        ,busi_date
        ,ds)
,tb2 AS (SELECT store_code  --门店编码
            ,busi_date  
            ,ds
            ,count(distinct bill_no) AS bill_no --帐单数
            ,SUM(actual_price) AS actual_price  --账单总金额
            ,count(distinct CASE WHEN dish_code = '1000000145' THEN bill_no ELSE NULL END) AS bill_no_2 --帐单数
            ,SUM(CASE WHEN dish_code = '1000000145' THEN actual_price ELSE 0 END) AS actual_price_2     --账单总金额
            ,count(distinct CASE WHEN dish_code = '1000000146' THEN bill_no ELSE NULL END) AS bill_no_4 --帐单数
            ,SUM(CASE WHEN dish_code = '1000000146' THEN actual_price ELSE 0 END) AS actual_price_4     --账单总金额
            ,SUM(CASE WHEN dish_code IN ('1060061','90000258','70000630','1060062','90001014','9010232'
                                        ,'70002045','9040051','9020442','9060100','90001000','70001468'
                                        ,'9040055','70002898','10020073','90000514','90000578','90000100'
                                        ,'10020041','10030307','11010252','3010027','12010001','12010006')
                    THEN actual_price ELSE 0 END) AS actual_price_l     --账单总金额
            ,SUM(CASE WHEN dish_code = '1060061'   THEN actual_price ELSE 0 END) AS actual_price_1060061
            ,SUM(CASE WHEN dish_code = '90000258'  THEN actual_price ELSE 0 END) AS actual_price_90000258 
            ,SUM(CASE WHEN dish_code = '70000630'  THEN actual_price ELSE 0 END) AS actual_price_70000630 
            ,SUM(CASE WHEN dish_code = '1060062'   THEN actual_price ELSE 0 END) AS actual_price_1060062 
            ,SUM(CASE WHEN dish_code = '90001014'  THEN actual_price ELSE 0 END) AS actual_price_90001014 
            ,SUM(CASE WHEN dish_code = '9010232'   THEN actual_price ELSE 0 END) AS actual_price_9010232  
            ,SUM(CASE WHEN dish_code = '70002045'  THEN actual_price ELSE 0 END) AS actual_price_70002045 
            ,SUM(CASE WHEN dish_code = '9040051'   THEN actual_price ELSE 0 END) AS actual_price_9040051  
            ,SUM(CASE WHEN dish_code = '9020442'   THEN actual_price ELSE 0 END) AS actual_price_9020442  
            ,SUM(CASE WHEN dish_code = '9060100'   THEN actual_price ELSE 0 END) AS actual_price_9060100  
            ,SUM(CASE WHEN dish_code = '90001000'  THEN actual_price ELSE 0 END) AS actual_price_90001000 
            ,SUM(CASE WHEN dish_code = '70001468'  THEN actual_price ELSE 0 END) AS actual_price_70001468 
            ,SUM(CASE WHEN dish_code = '9040055'   THEN actual_price ELSE 0 END) AS actual_price_9040055  
            ,SUM(CASE WHEN dish_code = '70002898'  THEN actual_price ELSE 0 END) AS actual_price_70002898 
            ,SUM(CASE WHEN dish_code = '10020073'  THEN actual_price ELSE 0 END) AS actual_price_10020073 
            ,SUM(CASE WHEN dish_code = '90000514'  THEN actual_price ELSE 0 END) AS actual_price_90000514 
            ,SUM(CASE WHEN dish_code = '90000578'  THEN actual_price ELSE 0 END) AS actual_price_90000578 
            ,SUM(CASE WHEN dish_code = '90000100'  THEN actual_price ELSE 0 END) AS actual_price_90000100 
            ,SUM(CASE WHEN dish_code = '10020041'  THEN actual_price ELSE 0 END) AS actual_price_10020041 
            ,SUM(CASE WHEN dish_code = '10030307'  THEN actual_price ELSE 0 END) AS actual_price_10030307 
            ,SUM(CASE WHEN dish_code = '11010252'  THEN actual_price ELSE 0 END) AS actual_price_11010252 
            ,SUM(CASE WHEN dish_code = '3010027'   THEN actual_price ELSE 0 END) AS actual_price_3010027  
            ,SUM(CASE WHEN dish_code = '12010001'  THEN actual_price ELSE 0 END) AS actual_price_12010001 
            ,SUM(CASE WHEN dish_code = '12010006'  THEN actual_price ELSE 0 END) AS actual_price_12010006 
        FROM edw_prd.dwd_trd_order_di 
        where ds >= '20230215' 
            and is_combo_detail = 'N' --不取套餐明细数据
            AND dish_type IN ('1', '3', '4') 
            AND pos_id IN(SELECT pos_id FROM edw_prd.dwd_trd_pos_bill_di WHERE ds >= '20230215' and pay_status='2' )
            AND dish_code IN ('1000000145','1000000146'
                             ,'1060061','90000258','70000630','1060062','90001014','9010232'
                             ,'70002045','9040051','9020442','9060100','90001000','70001468'
                             ,'9040055','70002898','10020073','90000514','90000578','90000100'
                             ,'10020041','10030307','11010252','3010027','12010001','12010006')
        GROUP BY store_code,busi_date,ds)

SELECT --tb.store_code AS "门店编码"
      --,tb.store_name AS "门店名称"
      --,tb.ds AS "业务日期"
      --,tb.bill_no AS "账单总数量"
      --,tb.bill_money AS "账单总金额"
      --,tb2.bill_no_2 AS "双人餐帐单数"
      --,tb2.actual_price_2 AS "双人餐金额"
      --,tb2.bill_no_4 AS "四人餐帐单数"
      --,tb2.actual_price_4 AS "四人餐金额"
      --,actual_price_l AS "非套餐(套餐内)菜品金额"
      --,ROUND(actual_price_l/bill_money,2) AS "非套餐(套餐内)菜品占比"

       tb.ds AS "业务日期"
      ,SUM(tb.bill_no) AS "账单总数量"
      ,SUM(tb.bill_money) AS "账单总金额"
      ,SUM(tb2.bill_no_2) AS "双人餐帐单数"
      ,SUM(tb2.actual_price_2) AS "双人餐金额"
      ,SUM(tb2.bill_no_4) AS "四人餐帐单数"
      ,SUM(tb2.actual_price_4) AS "四人餐金额"
      ,SUM(actual_price_l) AS "非套餐(套餐内)菜品金额"
      ,ROUND(SUM(actual_price_l)/SUM(bill_money)*100,2) AS "非套餐(套餐内)菜品占比"
      ,ROUND(SUM(actual_price_1060061) /SUM(bill_money)*100,2) AS actual_price_1060061 
      ,ROUND(SUM(actual_price_90000258)/SUM(bill_money)*100,2) AS actual_price_90000258
      ,ROUND(SUM(actual_price_70000630)/SUM(bill_money)*100,2) AS actual_price_70000630
      ,ROUND(SUM(actual_price_1060062) /SUM(bill_money)*100,2) AS actual_price_1060062 
      ,ROUND(SUM(actual_price_90001014)/SUM(bill_money)*100,2) AS actual_price_90001014
      ,ROUND(SUM(actual_price_9010232) /SUM(bill_money)*100,2) AS actual_price_9010232 
      ,ROUND(SUM(actual_price_70002045)/SUM(bill_money)*100,2) AS actual_price_70002045
      ,ROUND(SUM(actual_price_9040051) /SUM(bill_money)*100,2) AS actual_price_9040051 
      ,ROUND(SUM(actual_price_9020442) /SUM(bill_money)*100,2) AS actual_price_9020442 
      ,ROUND(SUM(actual_price_9060100) /SUM(bill_money)*100,2) AS actual_price_9060100 
      ,ROUND(SUM(actual_price_90001000)/SUM(bill_money)*100,2) AS actual_price_90001000
      ,ROUND(SUM(actual_price_70001468)/SUM(bill_money)*100,2) AS actual_price_70001468
      ,ROUND(SUM(actual_price_9040055) /SUM(bill_money)*100,2) AS actual_price_9040055 
      ,ROUND(SUM(actual_price_70002898)/SUM(bill_money)*100,2) AS actual_price_70002898
      ,ROUND(SUM(actual_price_10020073)/SUM(bill_money)*100,2) AS actual_price_10020073
      ,ROUND(SUM(actual_price_90000514)/SUM(bill_money)*100,2) AS actual_price_90000514
      ,ROUND(SUM(actual_price_90000578)/SUM(bill_money)*100,2) AS actual_price_90000578
      ,ROUND(SUM(actual_price_90000100)/SUM(bill_money)*100,2) AS actual_price_90000100
      ,ROUND(SUM(actual_price_10020041)/SUM(bill_money)*100,2) AS actual_price_10020041
      ,ROUND(SUM(actual_price_10030307)/SUM(bill_money)*100,2) AS actual_price_10030307
      ,ROUND(SUM(actual_price_11010252)/SUM(bill_money)*100,2) AS actual_price_11010252
      ,ROUND(SUM(actual_price_3010027) /SUM(bill_money)*100,2) AS actual_price_3010027 
      ,ROUND(SUM(actual_price_12010001)/SUM(bill_money)*100,2) AS actual_price_12010001
      ,ROUND(SUM(actual_price_12010006)/SUM(bill_money)*100,2) AS actual_price_12010006
FROM tb
LEFT JOIN tb2
     ON tb.ds = tb2.ds 
    AND tb.store_code = tb2.store_code 
GROUP BY tb.ds
; 


        

SELECT split_part('[["["活动名称", "活动套餐dish_code", "活动套餐名称", "活动开始时间", "活动结束时间", "平均折扣力度"]"]]',',',1)
      ,split_part('[["["活动名称", "活动套餐dish_code", "活动套餐名称", "活动开始时间", "活动结束时间", "平均折扣力度"]"]]',',',2,2)
      ,split_part('[["["活动名称", "活动套餐dish_code", "活动套餐名称", "活动开始时间", "活动结束时间", "平均折扣力度"]"]]',',',3,3)
      ,split_part('[["["活动名称", "活动套餐dish_code", "活动套餐名称", "活动开始时间", "活动结束时间", "平均折扣力度"]"]]',',',4,4)
      ,split_part('[["["活动名称", "活动套餐dish_code", "活动套餐名称", "活动开始时间", "活动结束时间", "平均折扣力度"]"]]',',',5,5)
      ,split_part('[["["活动名称", "活动套餐dish_code", "活动套餐名称", "活动开始时间", "活动结束时间", "平均折扣力度"]"]]',',',6,6)
;
