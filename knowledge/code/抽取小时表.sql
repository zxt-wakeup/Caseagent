--odps sql 
--********************************************************************--
--创建时间:2023-01-09 09:40:03
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


SELECT zd.mbr_id
            ,REPLACE(SUBSTR(zd.bill_time,1,10),'-','') AS bill_time
            ,itm.dish_type_parent_code
            ,itm.dish_code
            ,SUM(dc.quantity * itm.dish_price) AS dish_price
            ,SUM(dc.quantity) AS qty
            ,dense_rank() over (partition by zd.mbr_id 
                            order by REPLACE(SUBSTR(zd.bill_time,1,10),'-','') desc) AS rn1 --关联 账单规则
        FROM edw_prd.dwd_trd_pos_bill_di AS zd  --支付账单事实表
        JOIN edw_prd.dwd_trd_order_di AS dc --点餐下单表
        ON dc.pos_id = zd.pos_id
        AND dc.ds > replace(substr(dateadd(to_date('${bizdate}', 'yyyymmdd'), -3, 'mm'),1,10),'-','') --前推3个月
        AND dc.ds <= '${bizdate}'
        JOIN cmdm.dim_itm_dish AS itm --菜品维度表
        ON dc.dish_connect_stan_id = itm.mdm_dish_id
        --AND itm.ds = '${bizdate}'
        AND itm.ds = (SELECT MAX(ds)
                        FROM cmdm.dim_itm_dish
                        WHERE ds <= '${bizdate}') --应对凌晨取数取不到的问题
        WHERE zd.mbr_id IS NOT NULL
        AND (zd.is_empl_dining=0 or zd.discount_rate >80) --去除员工餐
        AND zd.pay_status='2'
        AND zd.ds > replace(substr(dateadd(to_date('${bizdate}', 'yyyymmdd'), -3, 'mm'),1,10),'-','') --前推3个月
        AND zd.ds <= '${bizdate}'
        --AND zd.mbr_id IN ('0100000053887820','0100000056023340')
        GROUP BY zd.mbr_id, REPLACE(SUBSTR(zd.bill_time,1,10),'-',''),itm.dish_type_parent_code,itm.dish_code



-----菜品维度表
SELECT mdm_dish_id
      ,dish_type_parent_code
      ,dish_code
      ,dish_price
      ,ds
FROM cmdm.dim_itm_dish AS itm --菜品维度表


SELECT concat(trim(t2.standard_id),'-',trim(t1.dish_id),'-',trim(t1.shop_id)) mdm_dish_id
      ,t4.dish_type_parent_code           --菜品大类编码
        ,t1.dish_code                       --菜品统一编码
        ,t2.dish_price                      --菜品单价
        ,${bizdate} AS ds

FROM (SELECT id AS dish_id
            ,shop_id
            ,dish_code
            ,relate_id
            ,dish_type_relate_id
        FROM(
                SELECT id
                    ,shop_id
                    ,dish_code
                    ,relate_id
                    ,dish_type_relate_id
                        , ROW_NUMBER() OVER(PARTITION BY id ORDER BY ts DESC) rn
                    FROM udi_dev.src_pcm_pro_dish_hi
                    WHERE ds = ${bizdate}
                    AND     dish_type = 1 --普通菜品
                    AND     (shop_id IS NOT NULL OR LENGTH(TRIM(shop_id)) != 0)
        )T02
        WHERE rn = 1) t1
JOIN    (SELECT  id AS standard_id
                ,dish_relate_id
                ,shop_id
                ,dish_price
                FROM(
                        SELECT  id,dish_relate_id,shop_id,dish_price
                            , ROW_NUMBER() OVER(PARTITION BY id ORDER BY ts DESC) rn
                        FROM udi_dev.src_pcm_pro_dish_standard_hi
                        WHERE ds = ${bizdate} 
                )T02
                WHERE rn = 1
        ) t2
ON      t1.relate_id = t2.dish_relate_id
AND     t1.shop_id = t2.shop_id
LEFT JOIN (SELECT  t1.relate_id
                    ,t2.dish_type_code  dish_type_parent_code --大类编码
            FROM    (SELECT relate_id,dish_type_code,parent_id
                        FROM(SELECT relate_id,dish_type_code,parent_id
                                ,ROW_NUMBER() OVER(PARTITION BY id ORDER BY ts DESC) AS rn
                                FROM udi_dev.src_pcm_pro_dish_type_hf
                            WHERE ds = ${bizdate}
                                AND parent_id != '0'
                        )last
                        WHERE rn = 1
                    ) t1
            LEFT JOIN (SELECT id,dish_type_code
                        FROM(SELECT id,dish_type_code
                                ,ROW_NUMBER() OVER(PARTITION BY id ORDER BY ts DESC) AS rn
                                FROM udi_dev.src_pcm_pro_dish_type_hf
                            WHERE ds = ${bizdate}
                                AND parent_id = '0'
                        )last
                        WHERE rn = 1
                        ) t2
            ON      t1.parent_id = t2.id
        ) t4
ON      t1.dish_type_relate_id = t4.relate_id


UNION ALL
--套餐
SELECT  concat(trim(t1.dish_id),'-',trim(t1.shop_id)) mdm_dish_id
        ,t3.dish_type_parent_code 
        ,t1.dish_code
        ,t1.combo_dish_price as dish_price
        ,${bizdate} AS ds
FROM    (SELECT id AS dish_id
            ,shop_id
            ,dish_code
            ,relate_id
            ,dish_type_relate_id
            ,combo_dish_price
        FROM(
                SELECT id
                    ,shop_id
                    ,dish_code
                    ,relate_id
                    ,dish_type_relate_id
                    ,combo_dish_price
                        , ROW_NUMBER() OVER(PARTITION BY id ORDER BY ts DESC) rn
                    FROM udi_dev.src_pcm_pro_dish_hi
                    WHERE ds = ${bizdate}
                    AND     dish_type = 1 --普通菜品
                    AND     (shop_id IS NOT NULL OR LENGTH(TRIM(shop_id)) != 0)
        )T02
        WHERE rn = 1) t1
LEFT JOIN (SELECT  t1.relate_id
                    ,t2.dish_type_code  dish_type_parent_code --大类编码
            FROM    (SELECT relate_id,dish_type_code,parent_id
                        FROM(SELECT relate_id,dish_type_code,parent_id
                                ,ROW_NUMBER() OVER(PARTITION BY id ORDER BY ts DESC) AS rn
                                FROM udi_dev.src_pcm_pro_dish_type_hf
                            WHERE ds = ${bizdate}
                                AND parent_id != '0'
                        )last
                        WHERE rn = 1
                    ) t1
            LEFT JOIN (SELECT id,dish_type_code
                        FROM(SELECT id,dish_type_code
                                ,ROW_NUMBER() OVER(PARTITION BY id ORDER BY ts DESC) AS rn
                                FROM udi_dev.src_pcm_pro_dish_type_hf
                            WHERE ds = ${bizdate}
                                AND parent_id = '0'
                        )last
                        WHERE rn = 1
                        ) t2
            ON      t1.parent_id = t2.id
        ) t3
ON      t1.dish_type_relate_id = t3.relate_id




-----点餐下单表
SELECT pos_id
      ,dish_connect_stan_id
      ,quantity
edw_prd.dwd_trd_order_di AS dc --点餐下单表



SELECT a.table_bill_id 										AS pos_id					-- 账单id	
      ,a.quantity 																	    -- 菜品数量
      ,g.stand_id 											AS dish_connect_stan_id     -- 菜品id
FROM (SELECT table_bill_id
            ,quantity
            ,id
            ,dish_type
            ,dish_standard_id
            ,dish_id
            ,shop_id
        FROM(
                    SELECT table_bill_id
                        ,quantity
                        ,id
                        ,dish_type
                        ,dish_standard_id
                        ,dish_id
                        ,shop_id
                        , ROW_NUMBER() OVER(PARTITION BY id ORDER BY ts DESC) AS rn
                    FROM udi_dev.src_pos_pro_dish_list_detail_cptj_hi
                    WHERE ds = ${bizdate}
                    AND dr = 'N'
            )t_src
        WHERE rn = 1) AS a
LEFT OUTER JOIN(
	SELECT id
			, (CASE 
					WHEN dish_type IN (1, 3) THEN concat(trim(dish_standard_id), '-', trim(dish_id), '-', trim(shop_id))
					WHEN dish_type = 4 THEN concat(trim(dish_id), '-', trim(shop_id))
					ELSE ''
				END) AS stand_id
	FROM (SELECT	 table_bill_id
                    ,quantity
                    ,id
                    ,dish_type
                    ,dish_standard_id
                    ,dish_id
                    ,shop_id
                FROM(
                            SELECT table_bill_id
                                ,quantity
                                ,id
                                ,dish_type
                                ,dish_standard_id
                                ,dish_id
                                ,shop_id
                                , ROW_NUMBER() OVER(PARTITION BY id ORDER BY ts DESC) AS rn
                            FROM udi_dev.src_pos_pro_dish_list_detail_cptj_hi
                            WHERE ds = ${bizdate}
                            AND dr = 'N'
                    )t_src
                WHERE rn = 1
                  AND dish_type != 2)
		
    )g
    ON a.id = g.id



-----支付账单事实表
SELECT mbr_id
      ,bill_time
      ,pos_id
      ,is_empl_dining --可忽略
      ,discount_rate  --可忽略
      ,pay_status
FROM edw_prd.dwd_trd_pos_bill_di AS zd  --支付账单事实表
;

--抽取账单昨日数据
SELECT t_pos.id	 				 									AS 	pos_id	 			--pos_id
,CASE WHEN (TRIM(t_pos.member_id) = 'CUSTOMER-USE-FANS-MEMBER_PAY'
                 OR TRIM(t_pos.member_id) =''
                 OR LENGTH(t_pos.member_id)>30)
   			 THEN NULL 
     ELSE t_pos.member_id
	 END 			 		    									AS 	mbr_id	 			--消费会员ID
,FROM_UNIXTIME(CAST(t_pos.bill_time / 1000 AS BIGINT))	 		AS  bill_time			--结账时间
,t_pos.pay_status			   									AS 	pay_status	 		--账单支付状态	
FROM (SELECT id,member_id,bill_time,pay_status
        FROM( 
                SELECT id,member_id,bill_time,pay_status
                    ,ROW_NUMBER() OVER(PARTITION BY id ORDER BY ts DESC) AS rn 
                FROM udi_dev.src_pos_pro_table_bill_cptj_hi
                WHERE ( is_aa IS NULL OR  is_aa = '' 
                        OR ( is_aa = 'Y' AND  parent_id IS NULL)
                        OR ( is_aa = 'Y' 	AND  parent_id = '')
                        ) -- 对并台和AA账单进行兼容 
                AND ds = '${bizdate}' -- 获取最新分区数据
                AND dr='N' 
                AND LENGTH(busi_date) >0
                AND substr(REPLACE(busi_date,'-',''),1,8) ='${bizdate}' --获取昨日数据
        )last
        WHERE rn = 1) AS t_pos --账单表




SELECT ts
FROM udi.SRC_PCM_PRO_DISH_DF
where ds = 20230108
order by ts desc
limit 10;