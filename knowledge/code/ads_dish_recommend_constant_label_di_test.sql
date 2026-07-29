--@exclude_input=cmdm.dim_pub_store_basic_lite
--@exclude_input=alg_prd.tb
--@exclude_input=alg_prd.itm_dish_h
--@exclude_input=alg_prd.trd_order_h
--@exclude_input=alg_prd.trd_pos_bill_h
--@exclude_input=udi.ods_pcm_pro_dish_df
--@exclude_input=udi.ods_pcm_pro_dish_type_df
--@exclude_input=edw_prd.dwd_trd_pos_bill_di
--@exclude_input=edw_prd.dwd_trd_order_di
--@exclude_input=cmdm.dim_itm_dish
--@exclude_input=udi.ods_pro_activity_config_detail_di
--odps sql 
--********************************************************************--
--创建时间:2023-07-20 14:14:21
--创建者:孙文润 
--所属主题：算法域
--功能说明：常点标签
--加工逻辑：根据配置的活动信息 以会员为最小单位查看账单常点菜品信息
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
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

,tb AS (
SELECT aa.id            AS label_code--标签id',
	  ,aa.activity_name AS label_name --标签名称',
	  ,t1.mbr_id        AS mbr_id --会员id',
	  ,t1.dish_code     AS dish_code --菜品编码',
	  ,SUM(t1.qty)     AS sales_qty --菜品销量',
      ,SUM(t1.dish_price) AS dish_price --菜品价值
      ,aa.version --版本号
	  ,aa.ds AS adb_time --业务时间',
FROM udi.ods_pro_regular_activity_di_test aa --常点标签
JOIN (SELECT zd.mbr_id
            ,REPLACE(SUBSTR(zd.bill_time,1,10),'-','') AS bill_time
            ,itm.dish_type_parent_code
            ,itm.dish_code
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
                  AND ds > replace(substr(dateadd(to_date('${bizdate}', 'yyyymmdd'), -90, 'dd'),1,10),'-','') --前推90天
                  AND ds <= '${yestday}' --获取前天及之前的账单
                UNION
                 SELECT mbr_id,bill_time,pos_id,pay_status,ds FROM trd_pos_bill_h WHERE mbr_id IS NOT NULL--获取当天4点前数据
        ) AS zd
        JOIN (SELECT pos_id
                    ,dish_connect_stan_id
                    ,quantity
                FROM edw_prd.dwd_trd_order_di--点餐下单表
                WHERE ds > replace(substr(dateadd(to_date('${bizdate}', 'yyyymmdd'), -90, 'dd'),1,10),'-','') --前推90天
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
               AND store_code IN (SELECT store_code FROM cmdm.dim_pub_store_basic_lite WHERE ds = '${yestday}' AND store_type = '大陆')
               UNION SELECT mdm_dish_id ,dish_type_parent_code ,dish_code ,dish_price,CAST (ds AS STRING) AS ds
                FROM itm_dish_h
        )  AS itm 
        ON dc.dish_connect_stan_id = itm.mdm_dish_id
        --AND itm.ds = '${bizdate}'
        --WHERE zd.mbr_id IN ('0100000053887820','0100000056023340')
        GROUP BY zd.mbr_id, REPLACE(SUBSTR(zd.bill_time,1,10),'-',''),itm.dish_type_parent_code,itm.dish_code) AS t1
  ON t1.rn1 <= aa.bill_amount
  JOIN udi.ods_pro_activity_config_detail_di bb --活动配置详情
        on aa.id=bb.activity_id 
       and bb.activity_type='regular' 
       and bb.activity_detail_type='1'
       AND bb.ds = '${curdate}' 
 join (SELECT relate_id,dish_type_code,parent_id
        FROM(SELECT relate_id,dish_type_code,parent_id
                ,ROW_NUMBER() OVER(PARTITION BY id ORDER BY ts DESC) AS rn
                FROM udi.src_pcm_pro_dish_type_hf
            WHERE ds = ${bizdate}
            )last
        WHERE rn = 1) cc --菜品类别
        on bb.dish_type_relate_id=cc.relate_id  --菜品大类关联编码关联
       --AND cc.ds = '${bizdate}' 
       AND cc.dish_type_code = t1.dish_type_parent_code  --菜品大类分类关联
WHERE aa.ds = '${bizdate}'
  AND aa.ds <= REPLACE(SUBSTR(aa.end_time,1,10),'-','')
  AND aa.dr='N' 
  and aa.enable='Y' 
  AND NOT EXISTS(select 1
                  from udi.ods_pro_activity_config_detail_di bb --活动详情配置表
                  join (SELECT relate_id,dish_code
                        FROM udi.ods_pcm_pro_dish_df 
                        WHERE dr='N' 
                          AND ds = '${yestday}'
                          AND dish_type = 1
                          AND (shop_id IS NOT NULL OR LENGTH(TRIM(shop_id)) != 0)
                        UNION
                        SELECT relate_id,dish_code
                            FROM(SELECT relate_id,dish_code, ROW_NUMBER() OVER(PARTITION BY id ORDER BY ts DESC) rn
                                        FROM udi.src_pcm_pro_dish_hi
                                        WHERE ds = ${bizdate}
                                        --AND     dish_type = 1 --普通菜品
                                        AND     (shop_id IS NOT NULL OR LENGTH(TRIM(shop_id)) != 0)
                            )T02
                            WHERE rn = 1
                          --AND shop_id is null
                        --and cc.enable='Y' 
                  ) AS cc --菜品表
                      on bb.dish_relate_id=cc.relate_id 
              where bb.dr='N' 
              and bb.enable='Y' 
              and bb.activity_type='regular' 
              and bb.activity_detail_type='2'
              AND bb.ds = '${curdate}' 
              AND aa.id=bb.activity_id --与主表关联
              AND t1.dish_code = cc.dish_code --关联出菜品编码
              )  --剔除部分菜品
GROUP BY aa.id --标签id',
	  ,aa.activity_name --标签名称',
	  ,t1.mbr_id --会员id',
	  ,t1.dish_code --菜品编码',
      ,aa.version
      ,aa.ds
--ORDER BY t1.mbr_id,SUM(t1.qty) DESC
)
, cd AS (
    SELECT label_code--标签id',
	  ,label_name --标签名称',
	  ,mbr_id --会员id',
      ,version --版本号
	  ,adb_time --业务时间',
      ,dish_code
      ,CAST(sales_qty AS INT) AS sales_qty
      ,CAST(dish_price AS INT) AS dish_price
      ,row_number() OVER (PARTITION BY label_code,label_name,version,adb_time,mbr_id ORDER BY CAST(sales_qty AS INT) DESC,CAST(dish_price AS INT) DESC,dish_code DESC) AS rn
    FROM tb 
    --WHERE mbr_id IN ('0100000053650257')
)
FROM cd
INSERT OVERWRITE TABLE alg_prd.ads_dish_recommend_constant_label_di_test PARTITION (ds= '${bizdate}')
SELECT label_code--标签id',
	  ,label_name --标签名称',
	  ,mbr_id --会员id',
	  ,'[' || WM_CONCAT(',','{"dishCode":"' || dish_code || 
                                     '","dishCount":"' || sales_qty || 
                                     '","dishPrice":"' || dish_price ||
                                     '","rn":"' || rn || '"}') || ']' AS dish_json
      ,version --版本号
	  ,adb_time --业务时间',
	  ,GETDATE() AS etl_time --数据写入时间'
GROUP BY label_code,label_name,mbr_id,version,adb_time
INSERT OVERWRITE TABLE alg_prd.ads_dish_recommend_constant_label_log_di_test PARTITION (ds= '${bizdate}')
SELECT label_code--标签id',
	  ,label_name --标签名称',
      ,mbr_id
	  ,dish_code
	  ,sales_qty
	  ,dish_price
	  ,version
	  ,adb_time
	  ,GETDATE() AS etl_time --数据写入时间'
;