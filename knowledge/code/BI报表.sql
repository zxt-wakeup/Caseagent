--odps sql 
--********************************************************************--
--创建时间:2023-01-28 15:22:11
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


SELECT *
FROM alg_prd.ads_dish_recommend_hot_list_di
WHERE ds = 20230128
;


SELECT *
FROM alg_prd.dwd_forecast_dish_calssify_basedata_fix_di
WHERE ds = 20230123
and store_code IN ('112598','104086','106432','107322','119751','111113')
AND dish_type_children_code = '4567'
;

WITH tb AS (
SELECT list_code
      ,list_name
      ,list_level
      ,adb_time
      ,version
      ,ds
      ,COUNT(1) AS cnt_dish_code
      ,COUNT(distinct dish_code) AS dist_dish_code
      ,SUM(sales_qty) AS sales_qty
FROM alg_prd.ads_dish_recommend_hot_list_di
WHERE ds <= '${curdate}'
  AND ds >= '${bizdate}'
GROUP BY list_code,list_name,list_level,adb_time,version,ds
)
SELECT tb1.list_code
      ,tb1.list_name
      ,tb1.list_level
      ,tb1.adb_time
      ,tb1.version
      ,tb1.cnt_dish_code
      ,tb1.sales_qty
      ,IF(NVL(tb2.cnt_dish_code,0) = 0,0,ROUND(tb1.cnt_dish_code/tb2.cnt_dish_code - 1,2)) AS dish_ftn
      ,IF(NVL(tb2.sales_qty,0) = 0,0,ROUND(tb1.sales_qty/tb2.sales_qty - 1,2)) AS sales_qty_ftn

FROM tb AS tb1
LEFT JOIN tb AS tb2
       ON tb1.list_code = tb2.list_code
      AND tb2.ds = '${bizdate}'
WHERE tb1.ds = '${curdate}'
;

drop table alg_prd_dev.ads_dish_recommend_hot_list_verify_di;
drop table alg_prd.ads_dish_recommend_hot_list_verify_di;

CREATE TABLE IF NOT EXISTS alg_prd.ads_dish_recommend_hot_list_verify_di(
	list_code STRING COMMENT '榜单id',
	list_name STRING COMMENT '榜单名称',
	list_level STRING COMMENT '榜单级别（3门店、2区域、1全国）',
	adb_time STRING COMMENT '业务时间',
	version STRING COMMENT '版本号',
	cnt_dish_code DOUBLE COMMENT '菜品数量',
	sales_qty DOUBLE COMMENT '菜品销量',
	dish_ftn DOUBLE COMMENT '菜品数量波动率',
	sales_qty_ftn DOUBLE COMMENT '菜品销量波动率',
	etl_time STRING COMMENT '数据写入时间'
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('comment'='输出热门榜单菜品校验表');



SELECT * FROM alg_prd.ads_dish_recommend_constant_label_verify_di
WHERE ds = 20230120
;


WITH itm_dish_h AS (    ------4点取菜品维度表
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
                    FROM udi.src_pcm_pro_dish_hi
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
                        FROM udi.src_pcm_pro_dish_standard_hi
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
                                FROM udi.src_pcm_pro_dish_type_hf
                            WHERE ds = ${bizdate}
                                AND parent_id != '0'
                        )last
                        WHERE rn = 1
                    ) t1
            LEFT JOIN (SELECT id,dish_type_code
                        FROM(SELECT id,dish_type_code
                                ,ROW_NUMBER() OVER(PARTITION BY id ORDER BY ts DESC) AS rn
                                FROM udi.src_pcm_pro_dish_type_hf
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
                    FROM udi.src_pcm_pro_dish_hi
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
                                FROM udi.src_pcm_pro_dish_type_hf
                            WHERE ds = ${bizdate}
                                AND parent_id != '0'
                        )last
                        WHERE rn = 1
                    ) t1
            LEFT JOIN (SELECT id,dish_type_code
                        FROM(SELECT id,dish_type_code
                                ,ROW_NUMBER() OVER(PARTITION BY id ORDER BY ts DESC) AS rn
                                FROM udi.src_pcm_pro_dish_type_hf
                            WHERE ds = ${bizdate}
                                AND parent_id = '0'
                        )last
                        WHERE rn = 1
                        ) t2
            ON      t1.parent_id = t2.id
        ) t3
ON      t1.dish_type_relate_id = t3.relate_id)
,trd_pos_bill_h AS (   ----4点抽取支付账单事实表
                    SELECT t_pos.id	 				 									AS 	pos_id	 			--pos_id
                    ,CASE WHEN (TRIM(t_pos.member_id) = 'CUSTOMER-USE-FANS-MEMBER_PAY'
                                    OR TRIM(t_pos.member_id) =''
                                    OR LENGTH(t_pos.member_id)>30)
                                THEN NULL 
                        ELSE t_pos.member_id
                        END 			 		    									AS 	mbr_id	 			--消费会员ID
                    ,FROM_UNIXTIME(CAST(t_pos.bill_time / 1000 AS BIGINT))	 		AS  bill_time			--结账时间
                    ,t_pos.pay_status			   									AS 	pay_status	 		--账单支付状态	
                    ,t_pos.ds
                    FROM (SELECT id,member_id,bill_time,pay_status,ds
                            FROM( 
                                    SELECT id,member_id,bill_time,pay_status,ds
                                        ,ROW_NUMBER() OVER(PARTITION BY id ORDER BY ts DESC) AS rn 
                                    FROM udi.src_pos_pro_table_bill_cptj_hi
                                    WHERE ( is_aa IS NULL OR  is_aa = '' 
                                            OR ( is_aa = 'Y' AND  parent_id IS NULL)
                                            OR ( is_aa = 'Y' 	AND  parent_id = '')
                                            ) -- 对并台和AA账单进行兼容 
                                    AND ds = '${bizdate}' -- 获取最新分区数据
                                    AND dr='N' 
                                    AND pay_status='2'
                                    AND LENGTH(busi_date) >0
                                    AND substr(REPLACE(busi_date,'-',''),1,8) ='${bizdate}' --获取昨日数据
                            )last
                            WHERE rn = 1
                        ) AS t_pos --账单表
        )
,trd_order_h AS  ------4点取点餐下单表
(SELECT a.table_bill_id 										AS pos_id					-- 账单id	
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
                    FROM udi.src_pos_pro_dish_list_detail_cptj_hi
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
                            FROM udi.src_pos_pro_dish_list_detail_cptj_hi
                            WHERE ds = ${bizdate}
                            AND dr = 'N'
                    )t_src
                WHERE rn = 1
                  AND dish_type != 2)
		
    )g
    ON a.id = g.id)
SELECT zd.mbr_id
            ,REPLACE(SUBSTR(zd.bill_time,1,10),'-','') AS bill_time
            ,itm.dish_type_parent_code
            ,itm.dish_code
            ,itm.mdm_dish_id
            ,SUM(dc.quantity * itm.dish_price) AS dish_price
            ,SUM(dc.quantity) AS qty
            ,dense_rank() over (partition by zd.mbr_id 
                            order by REPLACE(SUBSTR(zd.bill_time,1,10),'-','') desc) AS rn1 --关联 账单规则
        FROM (SELECT mbr_id
                    ,bill_time
                    ,pos_id
                    --,is_empl_dining 
                    --,discount_rate  
                    ,pay_status
                    ,ds
                FROM edw_prd.dwd_trd_pos_bill_di  --支付账单事实表
                WHERE mbr_id IS NOT NULL
                  AND (is_empl_dining=0 or discount_rate >80) --去除员工餐
                  AND pay_status='2'
                  AND ds > replace(substr(dateadd(to_date('${bizdate}', 'yyyymmdd'), -3, 'mm'),1,10),'-','') --前推3个月
                  AND ds <= '${yestday}' --获取前天及之前的账单
                UNION
                 SELECT mbr_id,bill_time,pos_id,pay_status,ds FROM trd_pos_bill_h WHERE mbr_id IS NOT NULL--获取当天4点前数据
        ) AS zd
        JOIN (SELECT pos_id
                    ,dish_connect_stan_id
                    ,quantity
                FROM edw_prd.dwd_trd_order_di--点餐下单表
                WHERE ds > replace(substr(dateadd(to_date('${bizdate}', 'yyyymmdd'), -3, 'mm'),1,10),'-','') --前推3个月
                  AND ds <= '${yestday}'--获取前天及之前的账单
             UNION
              SELECT pos_id,dish_connect_stan_id,quantity FROM trd_order_h --获取当天4点前数据
        ) AS dc 
        ON dc.pos_id = zd.pos_id
        JOIN (SELECT mdm_dish_id
                    ,dish_type_parent_code
                    ,dish_code
                    ,dish_price
                    ,ds
                FROM cmdm.dim_itm_dish --菜品维度表
               WHERE ds = '${yestday}' --取前天
               UNION SELECT mdm_dish_id ,dish_type_parent_code ,dish_code ,dish_price,CAST (ds AS STRING) AS ds
                FROM itm_dish_h
        )  AS itm 
        ON dc.dish_connect_stan_id = itm.mdm_dish_id
        --AND itm.ds = '${bizdate}'
        WHERE zd.mbr_id = 'n-47495025524864'
        GROUP BY zd.mbr_id, REPLACE(SUBSTR(zd.bill_time,1,10),'-',''),itm.dish_type_parent_code,itm.dish_code
        ,itm.mdm_dish_id
;







------------------------

WITH itm_dish_h AS (    ------4点取菜品维度表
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
                    FROM udi.src_pcm_pro_dish_hi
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
                        FROM udi.src_pcm_pro_dish_standard_hi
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
                                FROM udi.src_pcm_pro_dish_type_hf
                            WHERE ds = ${bizdate}
                                AND parent_id != '0'
                        )last
                        WHERE rn = 1
                    ) t1
            LEFT JOIN (SELECT id,dish_type_code
                        FROM(SELECT id,dish_type_code
                                ,ROW_NUMBER() OVER(PARTITION BY id ORDER BY ts DESC) AS rn
                                FROM udi.src_pcm_pro_dish_type_hf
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
                    FROM udi.src_pcm_pro_dish_hi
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
                                FROM udi.src_pcm_pro_dish_type_hf
                            WHERE ds = ${bizdate}
                                AND parent_id != '0'
                        )last
                        WHERE rn = 1
                    ) t1
            LEFT JOIN (SELECT id,dish_type_code
                        FROM(SELECT id,dish_type_code
                                ,ROW_NUMBER() OVER(PARTITION BY id ORDER BY ts DESC) AS rn
                                FROM udi.src_pcm_pro_dish_type_hf
                            WHERE ds = ${bizdate}
                                AND parent_id = '0'
                        )last
                        WHERE rn = 1
                        ) t2
            ON      t1.parent_id = t2.id
        ) t3
ON      t1.dish_type_relate_id = t3.relate_id)
SELECT mdm_dish_id
                    ,dish_type_parent_code
                    ,dish_code
                    ,dish_price
                    ,ds
FROM (SELECT mdm_dish_id
                    ,dish_type_parent_code
                    ,dish_code
                    ,dish_price
                    ,ds
                FROM cmdm.dim_itm_dish --菜品维度表
               WHERE ds = '${yestday}' --取前天
               UNION SELECT mdm_dish_id ,dish_type_parent_code ,dish_code ,dish_price,CAST (ds AS STRING) AS ds
                FROM itm_dish_h
        )  AS itm 
 WHERE itm.mdm_dish_id = '441A91173653A36C000163E06628F000-441A91173053A36C000163E06628F000-4348F0705469D122000163E06628F011'
;


 SELECT *
                FROM cmdm.dim_itm_dish --菜品维度表
               WHERE ds = '${yestday}' --取前天 
               AND mdm_dish_id = '441A91173653A36C000163E06628F000-441A91173053A36C000163E06628F000-4348F0705469D122000163E06628F011'
;

SELECT * FROM cmdm.dim_pub_store_basic_lite WHERE ds = '${yestday}' AND store_type = '大陆'
;


SELECT * FROM alg_prd.algo_smartorder_order_task_hi
WHERE ds = 20230129
;


SELECT count(distinct mbr_id),COUNT(1) FROM alg_prd.ads_dish_recommend_constant_label_di
where ds = 20230120
;
