--@exclude_input=udi.ods_chain_scm_bill_project_df
--@exclude_input=udi.ods_chain_scm_collect_df
--@exclude_input=udi.ods_chain_scm_material_change_record_df
--@exclude_input=cmdm.dim_pub_store_basic
--@exclude_input=cmdm.dim_date_ya
--odps sql 
--********************************************************************--
--创建时间:2023-03-03 17:16:24
--创建者:孙文润 
--所属主题：算法域
--功能说明：计算领用物料占比
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


--工作日非工作日逻辑
--WITH dm AS (SELECT to_char(date_add(date_time,-3),'yyyymmdd') AS dm_day
--                  ,IF(holiday_type = 1 AND day_of_week <> 5,1,0) AS holiday_type --1工作日 0 非工作日
--              FROM cmdm.dim_date_ya) --工作日 非工作日 区分
--SELECT dm1.dm_day,dm1.holiday_type --工作日非工作日buffer
--                        ,to_char(date_add(to_date(dm1.dm_day,'yyyymmdd'),3),'yyyymmdd') AS date_ds
--                        FROM dm AS dm1
--                        JOIN dm AS dm2
--                        ON dm1.holiday_type = dm2.holiday_type
--                        AND dm2.dm_day = '${bizdate}'
--;

WITH dm AS (SELECT to_char(date_add(date_time,-2),'yyyymmdd') AS dm_day
                  ,IF(holiday_type = 1 AND day_of_week <> 5,1,0) AS holiday_type --1工作日 0 非工作日
              FROM cmdm.dim_date_ya) --工作日 非工作日 区分
,tb AS (SELECT dish_code,material_code,material_name,standard_name,stock_usage
                ,stock_unit_code,stock_unit --物料单位
                ,dish_unicode,standard_relate_id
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
                        --AND a.nation_code = 'CN'
                        AND channel_code = 'POS'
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
    WHERE rn1 = 1)
,buf1 AS (SELECT  shop_id,material_code,
                SUM(IF(change_type_name = '盘亏出库',ABS(change_amount), 0))/SUM(IF(change_type_name NOT IN ('开货收货入库'),ABS(change_amount), 0))
                AS loss_ratio
            FROM udi.ods_chain_scm_material_change_record_df AS a
            JOIN (SELECT dm1.dm_day,dm1.holiday_type --工作日非工作日buffer
                        ,to_char(date_add(to_date(dm1.dm_day,'yyyymmdd'),2),'yyyymmdd') AS date_ds
                        FROM dm AS dm1
                        JOIN dm AS dm2
                        ON dm1.holiday_type = dm2.holiday_type
                        AND dm2.dm_day = '${bizdate}') AS tm
                   ON REPLACE(SUBSTR(a.change_time,1,10),'-','') = tm.date_ds
            WHERE ds = '${bizdate}'
            AND material_code IN (SELECT distinct material_code
                                    FROM tb 
                                    WHERE dish_unicode IN (SELECT distinct dish_unicode
                                                            FROM cmdm.dim_itm_dish 
                                                            WHERE ds = '${bizdate}'
                                                            AND dish_type_children_code = '2203'))  --先只限制手作茶物料 2203
            --AND change_type_name = '盘亏出库'
                AND a.change_time 
                BETWEEN CONCAT(TO_CHAR(TO_DATE('${biz_30}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00') 
                AND CONCAT(TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),1,'dd'),'yyyy-mm-dd'),' ','08:00:00')
            GROUP BY shop_id,material_code)
,buf AS (SELECT  tb1.shop_id
                ,tb1.material_code
                ,IF(tb1.material_code = '4769583',0.3,tb1.loss_ratio) AS loss_ratio
                ,bs.store_code
                ,bs.store_name
            FROM buf1 AS tb1
            JOIN cmdm.dim_pub_store_basic AS bs
            ON bs.pos_store_id = tb1.shop_id
            AND bs.ds = MAX_PT('cmdm.dim_pub_store_basic')
            WHERE loss_ratio > 0)
,tb1 AS (SELECT main.shop_id
      ,main.material_code
      ,main.material_unit_code
      ,SUM(CASE
              WHEN type.take_type_code IN ('SCM_COLLECT_TYPE_02','SCM_COLLECT_TYPE_06','SCM_COLLECT_TYPE_07')
                OR main.general_ledger_code IN ('SCM_COLLECT_TYPE_01','SCM_COLLECT_TYPE_02','SCM_COLLECT_TYPE_03','SCM_COLLECT_TYPE_04','SCM_COLLECT_TYPE_05') THEN main.collect_number
              ELSE 0
           END*NVL(c.unit_molecule,0)/c.unit_denominator) AS ly
    FROM(
        SELECT shop_id -- 门店id
                ,material_code -- 物料编码
                ,general_ledger_code -- 领用大类编码
                ,collect_number -- 领用数量
                ,material_unit_code
        FROM udi.ods_chain_scm_collect_df AS a
        JOIN (SELECT dm1.dm_day,dm1.holiday_type --工作日非工作日buffer
                    ,to_char(date_add(to_date(dm1.dm_day,'yyyymmdd'),2),'yyyymmdd') AS date_ds
                    FROM dm AS dm1
                    JOIN dm AS dm2
                    ON dm1.holiday_type = dm2.holiday_type
                    AND dm2.dm_day = '${bizdate}') AS tm
               ON REPLACE(SUBSTR(a.collect_time,1,10),'-','') = tm.date_ds
        WHERE ds = MAX_PT('udi.ods_chain_scm_collect_df')
                AND collect_time 
                    BETWEEN CONCAT(TO_CHAR(TO_DATE('${biz_30}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00') 
                    AND CONCAT(TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),1,'dd'),'yyyy-mm-dd'),' ','08:00:00')
    --BETWEEN CONCAT(TO_CHAR(TO_DATE('${bizdate}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00') 
    --AND CONCAT(TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),1,'dd'),'yyyy-mm-dd'),' ','08:00:00')
    )main 
    LEFT OUTER JOIN(
        SELECT code -- 领用小类编码
                ,name -- 领用小类名称
                ,take_type_code -- 领用大类编码
        FROM udi.ods_chain_scm_bill_project_df 
        WHERE ds = MAX_PT('udi.ods_chain_scm_bill_project_df')
    )type 
    ON main.general_ledger_code = type.code
    JOIN alg_prd.dwd_jxc_scm_stock_material_unit_df AS c --基本单位
     ON main.material_code = c.material_code
    AND c.ds = max_pt('alg_prd.dwd_jxc_scm_stock_material_unit_df')
    AND main.material_unit_code = c.material_unit_code
    GROUP BY  main.shop_id
            ,main.material_code
            ,main.material_unit_code)
,tb2 AS (SELECT 
         a.shop_id            --POS门店ID
        ,a.shop_name          --门店名称
        ,a.material_code      --物料编码
        ,a.material_name      --物料名称
        ,a.material_unit_code --物料单位编码
        ,a.material_unit      --物料单位
        ,SUM(NVL(ABS(a.change_amount),0)*NVL(c.unit_molecule,0)/c.unit_denominator) AS sale_quantity  --dish_num
    FROM udi.ods_chain_scm_material_change_record_df AS a
    JOIN alg_prd.dwd_jxc_scm_stock_material_unit_df AS c --基本单位
     ON a.material_code = c.material_code
    AND c.ds = max_pt('alg_prd.dwd_jxc_scm_stock_material_unit_df')
    AND a.material_unit_code = c.material_unit_code
WHERE a.ds = MAX_PT('udi.ods_chain_scm_material_change_record_df')
  AND a.change_type = 'REDUCE_SALE' 
  AND a.change_time 
  BETWEEN CONCAT(TO_CHAR(TO_DATE('${biz_30}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00') 
  AND CONCAT(TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),1,'dd'),'yyyy-mm-dd'),' ','08:00:00')
GROUP BY 
     a.shop_id
    ,a.shop_name
    ,a.material_code
    ,a.material_name
    ,a.material_unit_code
    ,a.material_unit)
,wm_bf AS (SELECT tb1.shop_id          --门店id
                ,bs.store_code        --门店编码
                ,bs.store_name        --门店名称
                ,tb1.material_code    --物料编码
                ,tb2.material_name    --物料名称
                ,tb1.material_unit_code   --基本单位
                ,tb1.ly AS claim_num      --领用数量
                ,tb2.sale_quantity        --出库数量
                ,IF(tb1.ly/tb2.sale_quantity>1,1,tb1.ly/tb2.sale_quantity) AS claim_ratio --占比 领用/出库
            FROM tb1
            JOIN tb2
            ON tb1.shop_id = tb2.shop_id
            AND tb1.material_code = tb2.material_code
            JOIN cmdm.dim_pub_store_basic AS bs
            ON bs.pos_store_id = tb1.shop_id
            AND bs.ds = MAX_PT('cmdm.dim_pub_store_basic')
            WHERE tb1.ly > 0)
INSERT OVERWRITE TABLE alg_prd.ads_algo_material_claim_di PARTITION (ms = '${mo}',ds = '${today}')
SELECT  NVL(wm_bf.shop_id,buf.shop_id)               --门店id
       ,NVL(wm_bf.store_code,buf.store_code)            --门店编码
       ,NVL(wm_bf.store_name,buf.store_name)            --门店名称
       ,NVL(wm_bf.material_code,buf.material_code)   --物料编码
       ,wm_bf.material_name         --物料名称
       ,wm_bf.material_unit_code   --基本单位
       ,wm_bf.claim_num            --领用数量
       ,wm_bf.sale_quantity        --出库数量
       ,SUM(wm_bf.claim_ratio) AS claim_ratio --占比 领用/出库
       ,SUM(buf.loss_ratio) AS loss_ratio     --占比 领用/出库
       ,SUM(NVL(wm_bf.claim_ratio,0) + NVL(buf.loss_ratio,0)) AS claim_loss_ratio
FROM wm_bf
FULL JOIN buf
     ON wm_bf.shop_id = buf.shop_id
    AND wm_bf.material_code = buf.material_code
--WHERE wm_bf.store_code = '111506'
--    AND buf.store_code = '111506'
--WHERE wm_bf.shop_id = '4010F6F09A77ACE2000163E06628F014'
GROUP BY wm_bf.shop_id               --门店id
       ,wm_bf.store_code            --门店编码
       ,wm_bf.store_name            --门店名称
       ,wm_bf.material_code         --物料编码
       ,wm_bf.material_name         --物料名称
       ,wm_bf.material_unit_code   --基本单位
       ,wm_bf.claim_num            --领用数量
       ,wm_bf.sale_quantity        --出库数量
       ,buf.shop_id
       ,buf.material_code
       ,buf.store_code
       ,buf.store_name
;
