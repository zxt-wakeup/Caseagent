--odps sql 
--********************************************************************--
--创建时间:2025-06-30 15:51:19
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

 

-----小料台
WITH replace_material AS 
    (SELECT
        material_code,material_group_id AS material_replace_code,material_name,sap_unit_code,sap_unit_name,CAST(conversion_scale AS DOUBLE ) AS conversion_scale
    FROM alg_prd.src_jxc_scm_material_group_relation_df AS a
    WHERE ds = MAX_PT ('alg_prd.src_jxc_scm_material_group_relation_df')
    --AND material_code IN ('4025784','4027111','4027632','4043190','4721036','4043185','4000961','4742652','4781259','4019382','4027973','4044768','4027110','4043189','4717520','4025788','4018041','3001574','4025363','4027108','4043188','4001146','4043184','4043185','4000961','4025102','4027113','4043192','4027109','4043186','4027109','4027114','4735345','4233057','4043185','4000961','4025103','4027112','4043191','4027114','4735345','4233057','4043185','4000961','4000760','1000041','1012842','4022016','4023243','4041119','4736884','4022792','4030817','4712702','3013387','3013388','3004564','3004565','4712702','4022792','4030817','4055178','4001054','4051572','4700316','1012842','4022016','4023243','4041119','4736884','1000041','4000760','4022792','4712702','4030817','1000041','4055178','4001054','4051572','4700316','1012842','4022016','4023243','4041119','4736884','4022762','4023226','4219888','4024412','1012842','4022016','4023243','4041119','4736884','1000041','4043185','4000961','4028174','4774996','4000112','4022984','4042621','4047299','4057052','4038813','4022980','4126894','4043183','4018717','4000402','3001219','1012842','4022016','4023243','4041119','4736884','4043185','4000961','4042389','4034752','4742652','4781259','4019382','4027973','4044768','4044081','4020063','4016740','4025221','4027406','4027605','3001326','4024248','4024248','4041120','4742652','4781259','4019382','4027973','4057386','4044768','4043185','4000961','1012842','4022016','4023243','4041119','4736884','4043183','4018717','4000402','3001219','4043185','4000961','1012842','4022016','4023243','4041119','4736884','4028174','4774996','4000112','4022984','4042621','4047299','4000760','1000041','1012842','4022016','4023243','4041119','4736884','4043185','4000961','4043185','4000961','1012842','4022016','4023243','4041119','4736884','4742652','4781259','4019382','4027973','4044768','4027109','4043186','4027109','4023987','4023988','4039747','4039748','4055462','3725561','4001851','1000235','4100380','4026691','4219022','4710995','4716478','3000049','4055462','3725561','4057052','4038813','4022980','4126894','4054048','4762219','1000070','4759726','4740656','4725151','4050904','4050359','4045568','4045097','4034023','4047424','4017452','1012520','1000041','4016936','4024167','4025783','4027691','4027692','4027693','4034005','4038665','4046388','4055577','4027110','4043189','4717520','4027109','4043186','4027109','4025784','4027111','4027632','4043190','4721036','4025788','4018041','3001574','4043185','4000961','4025363','4027108','4043188','4025103','4027112','4043191','4022792','4030817','4712702','4000760','1000041','4022792','4030817','4712702','1012842','4022016','4023243','4041119','4736884','4055178','4001054','4051572','4700316','4055872','4054709','1000185','4020039','4020767','4020776','4021415','4027248','4043183','4018717','4000402','3001219','1012842','4022016','4023243','4041119','4736884','4043185','4000961','4031654','4035612','4036109','4703068','4016947','4018398','4000981','4779311','4057052','4038813','4022980','4126894','4054048','4762219','1000070','4759726','4740656','4725151','4050904','4050359','4045568','4045097','4034023','4047424','4017452','1012520','3001510','3002535','3002650','3004633','3006585','4024415','4050319','4712690','4055872','4054709','1000185','4020039','4020767','4020776','4021415','4027248','4054710','3000664','4024399','4024848','4027027','4054599','3001553','4022256','4024417','4726425','4124395','4502679','4704509','4758716','4056600','1012546','4019448','4759910','4703440','4782488','4022443','4218860','4058662','4056733','4052631','4049849','4000687','4001818','4003284','4022162','4022429','4027928','4032861','4032862','4032863','4044763','4044764','4100328','4216360','4235844','4733427','4745306','4723819','1000166','4018740','4020886','4026389','4027712','4044537','4044823','4047259','4100387','4700031','4716039','4730901','4227704','4727409','4742911','4028174','4774996','4000112','4022984','4042621','4047299','4742652','4781259','4019382','4027973','4044768','4043185','4000961','1000041','4022792','4030817','4712702','4055526','4000815','4002787','4023228','4713533','4023326','1500188','4001536','4028174','4774996','4000112','4022984','4042621','4047299','4043185','4000961','4055872','4054709','1000185','4020039','4020767','4020776','4021415','4027248','4026931','4000687','4001818','4003284','4022162','4022429','4027928','4032861','4032862','4032863','4044763','4044764','4100328','4216360','4235844','4733427','4745306','4053496','4053151','4058360','1700076','1700017','4003720','4723819','1000166','4018740','4020886','4026389','4027712','4044537','4047259','4100387','4700031','4716039','4730901','4227704','4727409','4742911','1012577','4003720','4019137','4025592','4100339','4709683','4715363','1000228','4028174','4774996','4000112','4022984','4042621','4047299','4043185','4000961','4027109','4043186','4027109','4025788','4018041','3001574','4022792','4030817','4712702','4023326','1500188','4001536','4051509','4054633','4054634','4027109','4043186','4027109','4001146','4043184','4027109','4043186','4027109','4027114','4735345','4233057','4043185','4000961','4028174','4774996','4000112','4022984','4042621','4047299','4000760','1012842','4022016','4023243','4041119','4736884','4046900','4049095','4050427','4027109','4043186','4027109','4022470','4033928','4118991','1012842','4022016','4023243','4041119','4736884','4219888','4022762','4023226','4024412','4506754','4051509','4050918','4224216','4219888','4022762','4023226','4024412','1012842','4022016','4023243','4041119','4736884','1000041','4023266','4054710','3000664','4024399','4024848','4027027','4025788','4018041','3001574','1012842','4022016','4023243','4041119','4736884','4001202','4001193','4732608','4100714','4022470','4033928','4118991','4219888','4022762','4023226','4024412','1012842','4022016','4023243','4041119','4736884','1000041','4023266','4054710','3000664','4024399','4024848','4027027','4043185','4000961','4765072','4506754','4219888','4022762','4023226','4024412','4715982','4003281','4000391','4100349','4707536','4783148','4728153','4031580','4000334','4002403','4027758','4028084','4033982','4100373','4200180','4202086','4231841','4715595','4717925','4057052','4038813','4022980','4054048','4034023','4050359','4045568','4047424','4740656','4759726','4762219','1012520','1000070','4045097','4017452','4050904','4058570','3053808','4054651','1013442','4027334','4019676','4041758','4039867','4035669','4031957','4028114','4027993','4024263','4022267','1013097','4000828','3724359','4025814','3717929','4004666','3714856','1013117','4045708','4052988','4055826','4055779','4055457','4744142','4102648','4025075','4017185','4006307','4004799','4044706','4023959','3726583','4003019','4057984','4044886','1001267','4021632','4019468','4004764','4054710','3000664','4024399','4024848','4027027','4020129','4035556','4001865','4055872','4054709','1000185','4020039','4020767','4020776','4021415','4027248','3005204','3005359','4100339','4709683','4715363','1000228','4022443','4218860','4058662','4056733','4052631','4049849','4001851','1000235','4100380','4026691','4219022','4710995','4716478','3000049','4028174','4774996','4000112','4022984','4042621','4047299','4043185','4000961','4022792','4030817','4712702','4765072','1012842','4022016','4023243','4041119','4736884','1000251','1000041','4765072','4020129','4035556','4001865','4219888','4022762','4023226','4024412','4506754','4001202','4001193','4732608','4100714','4728153','1012842','4022016','4023243','4041119','4736884','4054710','3000664','4024399','4024848','4027027','4057052','4038813','4022980','4054048','4034023','4050359','4045568','4047424','4740656','4759726','4762219','1012520','1000070','4045097','4017452','4050904','4728153','4005002','4018139','4023935','4057052','4038813','4022980','4054048','4034023','4050359','4045568','4047424','4740656','4759726','4762219','1012520','1000070','4045097','4017452','4050904','4058570','3053808','4054651','1013442','4027334','4019676','4041758','4039867','4035669','4031957','4028114','4027993','4024263','4022267','1013097','4000828','3724359','4025814','3717929','4004666','3714856','1013117','4052893','1013209','1013418','4000999','4000656','4027809','4028636','4031516','4100317','4216794','4700148','4715360','3002236','3005204','3005359','4054710','3000664','4024399','4024848','4027027','4020129','4035556','4001865','4055872','4054709','1000185','4020039','4020767','4020776','4021415','4027248','3026746','4003864','4041343','4790677','4025103','4027112','4043191','4028174','4774996','4000112','4022984','4042621','4047299')
    AND EXISTS(SELECT 1 
            FROM alg_prd.src_scm_material_configuration_item_df AS xlt
            WHERE xlt.ds = MAX_PT('alg_prd.src_scm_material_configuration_item_df')
              AND a.material_code = xlt.material_code
              AND xlt.dr = 'N' and xlt.config_type = 'LABEL'
            )
    AND dr = 'N'
    )
,loss AS (SELECT material_code,MAX(loss_rate),ROUND(1 - MAX(loss_rate)/100,2) AS loss_rate
                FROM udi.ods_chain_pro_dish_loss_record_df
               WHERE ds = MAX_PT('udi.ods_chain_pro_dish_loss_record_df')
                 AND loss_rate > 0
                 AND dr = 'N'
                GROUP BY material_code)
,material_change_base AS (
 SELECT a.shop_id,
         a.material_code,
         a.material_unit,
         a.material_unit_code,
         a.change_type,
         a.change_time, --变更时间
         IF(CAST(SUBSTR(a.change_time, 12, 2) AS BIGINT) >= 8,
            TO_CHAR(a.change_time, 'yyyymmdd'),
            TO_CHAR(DATEADD(a.change_time, -1, 'dd'), 'yyyymmdd')) AS busi_date,
         ROUND(NVL(old_amount, 0), 2) AS old_amount,
         ROUND(NVL(change_amount, 0), 2) AS change_amount,
         ROUND(NVL(new_amount, 0), 2) AS new_amount
    FROM udi.ods_chain_scm_material_change_record_df a
   INNER JOIN cmdm.dim_pub_store_basic b
      ON b.ds = MAX_PT("cmdm.dim_pub_store_basic")
     AND b.pos_store_id = a.shop_id
    LEFT JOIN (SELECT store_code, material_code, 'X' AS flag
                FROM alg_prd.dwd_dish_status_df
               WHERE ds = MAX_PT("alg_prd.dwd_dish_status_df")
                 AND is_sale = 'Y'
                 AND is_delete = 'N'
               GROUP BY store_code, material_code) c
      ON c.store_code = b.store_code
     AND c.material_code = a.material_code
   WHERE a.ds = MAX_PT("udi.ods_chain_scm_material_change_record_df")
     AND a.change_time >= TO_DATE('${bizdate_62}', 'yyyymmdd')
     AND a.change_time <= TO_DATE('${today+1}', 'yyyymmdd')
     AND change_type IN ('REDUCE_INVENTORY_LOSS','ADD_INVENTORY_PROFIT','ADD_ORDER_GOODS')
     AND EXISTS(SELECT 1 
            FROM alg_prd.src_scm_material_configuration_item_df AS xlt
            WHERE xlt.ds = MAX_PT('alg_prd.src_scm_material_configuration_item_df')
              AND a.material_code = xlt.material_code
              AND xlt.dr = 'N' and xlt.config_type = 'LABEL'
            )
    UNION    
--为应对盘差为0
SELECT a.shop_id      --门店id
        ,a.material_code
        ,material_unit
        ,material_unit_code
        ,'REDUCE_INVENTORY_LOSS' AS change_type
        ,CAST(a.inventory_date AS datetime) AS change_time 
        ,IF(CAST(SUBSTR(a.inventory_date, 12, 2) AS BIGINT) >= 8,
            TO_CHAR(CAST(a.inventory_date AS datetime), 'yyyymmdd'),
            TO_CHAR(DATEADD(CAST(a.inventory_date AS datetime), -1, 'dd'), 'yyyymmdd')) AS busi_date
        ,ROUND(NVL(available_stock, 0), 2) AS old_amount
        ,ROUND(NVL(change_amount, 0), 2) AS change_amount
        ,ROUND(NVL(surplus_available_stock, 0), 2) AS new_amount
    FROM udi.ods_chain_scm_inventory_count_details_df AS a
    WHERE ds = max_pt('udi.ods_chain_scm_inventory_count_details_df')
      AND REPLACE(SUBSTR(inventory_date,1,10),'-','') >= '${bizdate_62}'
      AND change_amount = 0
     AND EXISTS(SELECT 1 
            FROM alg_prd.src_scm_material_configuration_item_df AS xlt
            WHERE xlt.ds = MAX_PT('alg_prd.src_scm_material_configuration_item_df')
              AND a.material_code = xlt.material_code
              AND xlt.dr = 'N' and xlt.config_type = 'LABEL'
            )
  --AND a.shop_id = 'C13353F688000000A60000000016E000'
  --AND a.material_code = '4029159'
     --将正在销售的物料剔除 
     --AND NOT EXISTS
     --       (SELECT 1
     --                   FROM udi.ods_chain_scm_material_change_record_df d
     --               WHERE d.ds = MAX_PT("udi.ods_chain_scm_material_change_record_df")
     --                   AND a.change_time >= TO_DATE('${bizdate_62}', 'yyyymmdd')
     --                   AND change_type = 'REDUCE_SALE'
     --                   AND a.shop_id = d.shop_id
     --                   AND a.material_code = d.material_code
     --           )
    --剔除已下架的菜品
    -- AND NOT EXISTS
    --(SELECT 1
    --        FROM (SELECT pos_store_id,
    --                     dish_code,
    --                     SUM(IF(is_sale = 'Y' AND is_delete = 'N', 1, 0)) AS dish_status
    --                FROM cmdm.dim_itm_dish
    --               WHERE ds = MAX_PT("cmdm.dim_itm_dish")
    --               GROUP BY pos_store_id, dish_code) d
    --       WHERE dish_status = 0
    --         AND a.shop_id = d.pos_store_id
    --         AND NVL(SUBSTRING_INDEX(SUBSTRING_INDEX(a.dish_info, '-(', -1),
    --                                 ',',
    --                                 1),
    --                 'xxxx') = d.dish_code)
                     )
,material_change AS (
    SELECT 
        a.shop_id,d.store_name AS shop_name
        ,a.material_code
        ,a.material_unit AS material_unit
        ,a.material_unit_code
        ,a.change_type
        ,c.material_replace_code
        ,a.change_time
        ,a.busi_date
        ,a.old_amount AS old_amount
        ,a.change_amount AS change_amount
        ,a.new_amount AS new_amount
        ,c.conversion_scale
    FROM 
        material_change_base a 
    LEFT JOIN loss
      ON a.material_code = loss.material_code
    LEFT JOIN 
        replace_material c 
    ON a.material_code = c.material_code
    LEFT JOIN 
        (SELECT * FROM cmdm.dim_pub_store_basic WHERE ds = MAX_PT ('cmdm.dim_pub_store_basic')) d 
    ON a.shop_id = d.pos_store_id
    )
,jh_old_l AS (
    SELECT 
        shop_id,shop_name,material_code,material_unit
        ,material_unit_code,material_replace_code
        ,change_time
        ,busi_date,change_type,change_amount
        ,old_amount
        ,new_amount
    FROM 
        material_change
    WHERE NVL(material_replace_code,'X') = 'X'
    UNION ALL 
    -- 替换物料集物料
    SELECT 
        a.shop_id,a.shop_name,b.material_code
        ,MAX(b.sap_unit_name) AS material_base_unit_name
        ,MAX(b.sap_unit_code) AS material_base_unit_code
        ,a.material_replace_code
        ,MAX(a.change_time) AS change_time
        ,a.busi_date
        ,MAX(a.change_type) AS change_type
        ,ROUND(SUM(a.change_amount / b.conversion_scale),2) AS change_amount
        ,ROUND(SUM(a.old_amount / b.conversion_scale),2) AS old_amount
        ,ROUND(SUM(a.new_amount / b.conversion_scale),2) AS new_amount
    FROM 
        (SELECT 
            a.shop_id,a.shop_name,a.material_replace_code
            ,a.change_time
            ,a.busi_date,a.change_type
            ,NVL(a.change_amount*a.conversion_scale,0) AS change_amount
            ,NVL(a.old_amount*a.conversion_scale,0) AS old_amount
            ,NVL(a.new_amount*a.conversion_scale,0) AS new_amount       
        FROM 
            material_change a 
        WHERE NVL(a.material_replace_code,'X') <> 'X'
        ) a 
    LEFT JOIN 
        replace_material b  
    ON  a.material_replace_code = b.material_replace_code
    LEFT JOIN loss
    ON b.material_code = loss.material_code
    GROUP BY a.shop_id,a.shop_name,b.material_code
        ,a.material_replace_code
        ,REPLACE(REPLACE(REPLACE(a.change_time,'-',''),' ',''),':','')
        ,a.busi_date
)
,yh_m AS (
    SELECT a.shop_id
      ,a.material_code
      ,MAX(change_time) AS change_time
      ,DATEADD(MAX(change_time), -3, 'dd') AS change_time_6
FROM jh_old_l AS a
   WHERE change_type IN ('REDUCE_INVENTORY_LOSS','ADD_INVENTORY_PROFIT')
    GROUP BY  a.shop_id
      ,a.material_code
)
,yh_p AS (
    SELECT a.shop_id,a.material_code,a.change_time,change_type
FROM jh_old_l AS a
JOIN yh_m
  ON a.shop_id = yh_m.shop_id
 AND a.material_code = yh_m.material_code
 AND a.change_time < yh_m.change_time
 AND a.change_time >= yh_m.change_time_6
   WHERE change_type IN ('REDUCE_INVENTORY_LOSS','ADD_INVENTORY_PROFIT')
   --and a.shop_id = 'C133527B74000000A60000000016E000'
  --AND a.material_code = '3001683'
)
,jh_old AS (
    SELECT *
    FROM jh_old_l
    WHERE not exists(
        SELECT 1
        FROM yh_p
        WHERE jh_old_l.shop_id = yh_p.shop_id
            AND jh_old_l.material_code = yh_p.material_code
            AND jh_old_l.change_time = yh_p.change_time
            AND jh_old_l.change_type = yh_p.change_type
    )
)
--,jh_new AS (
--    SELECT
--         a.shop_id,a.shop_name,a.material_code,a.material_unit
--        ,a.material_unit_code,a.material_replace_code
--        ,a.change_time
--        ,a.busi_date,a.change_type,a.change_amount
--        ,a.old_amount
--        ,a.new_amount
--FROM jh_old AS a
--    LEFT JOIN pd_2
--           ON a.shop_id = pd_2.shop_id
--          AND a.material_code = pd_2.material_code
--    LEFT JOIN pd_1
--           ON a.shop_id = pd_1.shop_id
--          AND a.material_code = pd_1.material_code
--   WHERE a.change_time >= NVL(pd_2.change_time,TO_DATE('${bizdate_62}', 'yyyymmdd'))
--     AND a.change_time <= NVL(pd_1.change_time,TO_DATE('${today}', 'yyyymmdd'))
--)
,qh AS (
    SELECT 
        shop_id
        ,material_code
        ,change_time
        ,change_type
        ,row_number() OVER (PARTITION BY shop_id,material_code ORDER BY change_time DESC) AS rn
FROM jh_old
WHERE change_type IN ('ADD_INVENTORY_PROFIT','REDUCE_INVENTORY_LOSS')
  --AND shop_id = 'C13353F688000000A60000000016E000'
  --AND material_code = '4029159'
)
INSERT OVERWRITE TABLE alg_prd.ods_chain_scm_material_record_df PARTITION (ds = '${bizdate}')
SELECT UUID() AS data_id
      ,a.shop_id,a.shop_name,a.material_code,a.material_unit
      ,a.material_unit_code,a.material_replace_code
      ,a.change_time
      ,a.busi_date,a.change_type,a.change_amount
      ,a.old_amount
      ,a.new_amount
      ,pd_1.change_time AS change_time_old1
      ,pd_2.change_time AS change_time_old2
FROM jh_old AS a
    LEFT JOIN qh AS pd_2
           ON a.shop_id = pd_2.shop_id
          AND a.material_code = pd_2.material_code
          AND pd_2.rn = 2
    LEFT JOIN qh AS pd_1
           ON a.shop_id = pd_1.shop_id
          AND a.material_code = pd_1.material_code
          AND pd_1.rn = 1
   --WHERE a.change_time >= NVL(pd_2.change_time,TO_DATE('${bizdate_62}', 'yyyymmdd'))
   --  AND a.change_time <= NVL(pd_1.change_time,TO_DATE('${today}', 'yyyymmdd'))
;




-----小料台 无物料集
WITH replace_material AS 
    (SELECT
        material_code,material_group_id AS material_replace_code,material_name,sap_unit_code,sap_unit_name,CAST(conversion_scale AS DOUBLE ) AS conversion_scale
    FROM alg_prd.src_jxc_scm_material_group_relation_df AS a
    WHERE ds = MAX_PT ('alg_prd.src_jxc_scm_material_group_relation_df')
    --AND material_code IN ('4025784','4027111','4027632','4043190','4721036','4043185','4000961','4742652','4781259','4019382','4027973','4044768','4027110','4043189','4717520','4025788','4018041','3001574','4025363','4027108','4043188','4001146','4043184','4043185','4000961','4025102','4027113','4043192','4027109','4043186','4027109','4027114','4735345','4233057','4043185','4000961','4025103','4027112','4043191','4027114','4735345','4233057','4043185','4000961','4000760','1000041','1012842','4022016','4023243','4041119','4736884','4022792','4030817','4712702','3013387','3013388','3004564','3004565','4712702','4022792','4030817','4055178','4001054','4051572','4700316','1012842','4022016','4023243','4041119','4736884','1000041','4000760','4022792','4712702','4030817','1000041','4055178','4001054','4051572','4700316','1012842','4022016','4023243','4041119','4736884','4022762','4023226','4219888','4024412','1012842','4022016','4023243','4041119','4736884','1000041','4043185','4000961','4028174','4774996','4000112','4022984','4042621','4047299','4057052','4038813','4022980','4126894','4043183','4018717','4000402','3001219','1012842','4022016','4023243','4041119','4736884','4043185','4000961','4042389','4034752','4742652','4781259','4019382','4027973','4044768','4044081','4020063','4016740','4025221','4027406','4027605','3001326','4024248','4024248','4041120','4742652','4781259','4019382','4027973','4057386','4044768','4043185','4000961','1012842','4022016','4023243','4041119','4736884','4043183','4018717','4000402','3001219','4043185','4000961','1012842','4022016','4023243','4041119','4736884','4028174','4774996','4000112','4022984','4042621','4047299','4000760','1000041','1012842','4022016','4023243','4041119','4736884','4043185','4000961','4043185','4000961','1012842','4022016','4023243','4041119','4736884','4742652','4781259','4019382','4027973','4044768','4027109','4043186','4027109','4023987','4023988','4039747','4039748','4055462','3725561','4001851','1000235','4100380','4026691','4219022','4710995','4716478','3000049','4055462','3725561','4057052','4038813','4022980','4126894','4054048','4762219','1000070','4759726','4740656','4725151','4050904','4050359','4045568','4045097','4034023','4047424','4017452','1012520','1000041','4016936','4024167','4025783','4027691','4027692','4027693','4034005','4038665','4046388','4055577','4027110','4043189','4717520','4027109','4043186','4027109','4025784','4027111','4027632','4043190','4721036','4025788','4018041','3001574','4043185','4000961','4025363','4027108','4043188','4025103','4027112','4043191','4022792','4030817','4712702','4000760','1000041','4022792','4030817','4712702','1012842','4022016','4023243','4041119','4736884','4055178','4001054','4051572','4700316','4055872','4054709','1000185','4020039','4020767','4020776','4021415','4027248','4043183','4018717','4000402','3001219','1012842','4022016','4023243','4041119','4736884','4043185','4000961','4031654','4035612','4036109','4703068','4016947','4018398','4000981','4779311','4057052','4038813','4022980','4126894','4054048','4762219','1000070','4759726','4740656','4725151','4050904','4050359','4045568','4045097','4034023','4047424','4017452','1012520','3001510','3002535','3002650','3004633','3006585','4024415','4050319','4712690','4055872','4054709','1000185','4020039','4020767','4020776','4021415','4027248','4054710','3000664','4024399','4024848','4027027','4054599','3001553','4022256','4024417','4726425','4124395','4502679','4704509','4758716','4056600','1012546','4019448','4759910','4703440','4782488','4022443','4218860','4058662','4056733','4052631','4049849','4000687','4001818','4003284','4022162','4022429','4027928','4032861','4032862','4032863','4044763','4044764','4100328','4216360','4235844','4733427','4745306','4723819','1000166','4018740','4020886','4026389','4027712','4044537','4044823','4047259','4100387','4700031','4716039','4730901','4227704','4727409','4742911','4028174','4774996','4000112','4022984','4042621','4047299','4742652','4781259','4019382','4027973','4044768','4043185','4000961','1000041','4022792','4030817','4712702','4055526','4000815','4002787','4023228','4713533','4023326','1500188','4001536','4028174','4774996','4000112','4022984','4042621','4047299','4043185','4000961','4055872','4054709','1000185','4020039','4020767','4020776','4021415','4027248','4026931','4000687','4001818','4003284','4022162','4022429','4027928','4032861','4032862','4032863','4044763','4044764','4100328','4216360','4235844','4733427','4745306','4053496','4053151','4058360','1700076','1700017','4003720','4723819','1000166','4018740','4020886','4026389','4027712','4044537','4047259','4100387','4700031','4716039','4730901','4227704','4727409','4742911','1012577','4003720','4019137','4025592','4100339','4709683','4715363','1000228','4028174','4774996','4000112','4022984','4042621','4047299','4043185','4000961','4027109','4043186','4027109','4025788','4018041','3001574','4022792','4030817','4712702','4023326','1500188','4001536','4051509','4054633','4054634','4027109','4043186','4027109','4001146','4043184','4027109','4043186','4027109','4027114','4735345','4233057','4043185','4000961','4028174','4774996','4000112','4022984','4042621','4047299','4000760','1012842','4022016','4023243','4041119','4736884','4046900','4049095','4050427','4027109','4043186','4027109','4022470','4033928','4118991','1012842','4022016','4023243','4041119','4736884','4219888','4022762','4023226','4024412','4506754','4051509','4050918','4224216','4219888','4022762','4023226','4024412','1012842','4022016','4023243','4041119','4736884','1000041','4023266','4054710','3000664','4024399','4024848','4027027','4025788','4018041','3001574','1012842','4022016','4023243','4041119','4736884','4001202','4001193','4732608','4100714','4022470','4033928','4118991','4219888','4022762','4023226','4024412','1012842','4022016','4023243','4041119','4736884','1000041','4023266','4054710','3000664','4024399','4024848','4027027','4043185','4000961','4765072','4506754','4219888','4022762','4023226','4024412','4715982','4003281','4000391','4100349','4707536','4783148','4728153','4031580','4000334','4002403','4027758','4028084','4033982','4100373','4200180','4202086','4231841','4715595','4717925','4057052','4038813','4022980','4054048','4034023','4050359','4045568','4047424','4740656','4759726','4762219','1012520','1000070','4045097','4017452','4050904','4058570','3053808','4054651','1013442','4027334','4019676','4041758','4039867','4035669','4031957','4028114','4027993','4024263','4022267','1013097','4000828','3724359','4025814','3717929','4004666','3714856','1013117','4045708','4052988','4055826','4055779','4055457','4744142','4102648','4025075','4017185','4006307','4004799','4044706','4023959','3726583','4003019','4057984','4044886','1001267','4021632','4019468','4004764','4054710','3000664','4024399','4024848','4027027','4020129','4035556','4001865','4055872','4054709','1000185','4020039','4020767','4020776','4021415','4027248','3005204','3005359','4100339','4709683','4715363','1000228','4022443','4218860','4058662','4056733','4052631','4049849','4001851','1000235','4100380','4026691','4219022','4710995','4716478','3000049','4028174','4774996','4000112','4022984','4042621','4047299','4043185','4000961','4022792','4030817','4712702','4765072','1012842','4022016','4023243','4041119','4736884','1000251','1000041','4765072','4020129','4035556','4001865','4219888','4022762','4023226','4024412','4506754','4001202','4001193','4732608','4100714','4728153','1012842','4022016','4023243','4041119','4736884','4054710','3000664','4024399','4024848','4027027','4057052','4038813','4022980','4054048','4034023','4050359','4045568','4047424','4740656','4759726','4762219','1012520','1000070','4045097','4017452','4050904','4728153','4005002','4018139','4023935','4057052','4038813','4022980','4054048','4034023','4050359','4045568','4047424','4740656','4759726','4762219','1012520','1000070','4045097','4017452','4050904','4058570','3053808','4054651','1013442','4027334','4019676','4041758','4039867','4035669','4031957','4028114','4027993','4024263','4022267','1013097','4000828','3724359','4025814','3717929','4004666','3714856','1013117','4052893','1013209','1013418','4000999','4000656','4027809','4028636','4031516','4100317','4216794','4700148','4715360','3002236','3005204','3005359','4054710','3000664','4024399','4024848','4027027','4020129','4035556','4001865','4055872','4054709','1000185','4020039','4020767','4020776','4021415','4027248','3026746','4003864','4041343','4790677','4025103','4027112','4043191','4028174','4774996','4000112','4022984','4042621','4047299')
    AND EXISTS(SELECT 1 
            FROM alg_prd.src_scm_material_configuration_item_df AS xlt
            WHERE xlt.ds = MAX_PT('alg_prd.src_scm_material_configuration_item_df')
              AND a.material_code = xlt.material_code
              AND xlt.dr = 'N' and xlt.config_type = 'LABEL'
            )
    AND dr = 'N'
    )
,loss AS (SELECT material_code,MAX(loss_rate),ROUND(1 - MAX(loss_rate)/100,2) AS loss_rate
                FROM udi.ods_chain_pro_dish_loss_record_df
               WHERE ds = MAX_PT('udi.ods_chain_pro_dish_loss_record_df')
                 AND loss_rate > 0
                 AND dr = 'N'
                GROUP BY material_code)
,material_change_base AS (
 SELECT a.shop_id,
         a.material_code,
         a.material_unit,
         a.material_unit_code,
         a.change_type,
         a.change_time, --变更时间
         IF(CAST(SUBSTR(a.change_time, 12, 2) AS BIGINT) >= 8,
            TO_CHAR(a.change_time, 'yyyymmdd'),
            TO_CHAR(DATEADD(a.change_time, -1, 'dd'), 'yyyymmdd')) AS busi_date,
         ROUND(NVL(old_amount, 0), 2) AS old_amount,
         ROUND(NVL(change_amount, 0), 2) AS change_amount,
         ROUND(NVL(new_amount, 0), 2) AS new_amount
    FROM udi.ods_chain_scm_material_change_record_df a
   INNER JOIN cmdm.dim_pub_store_basic b
      ON b.ds = MAX_PT("cmdm.dim_pub_store_basic")
     AND b.pos_store_id = a.shop_id
    LEFT JOIN (SELECT store_code, material_code, 'X' AS flag
                FROM alg_prd.dwd_dish_status_df
               WHERE ds = MAX_PT("alg_prd.dwd_dish_status_df")
                 AND is_sale = 'Y'
                 AND is_delete = 'N'
               GROUP BY store_code, material_code) c
      ON c.store_code = b.store_code
     AND c.material_code = a.material_code
   WHERE a.ds = MAX_PT("udi.ods_chain_scm_material_change_record_df")
     AND a.change_time >= TO_DATE('${bizdate_62}', 'yyyymmdd')
     AND a.change_time <= TO_DATE('${today+1}', 'yyyymmdd')
     AND change_type IN ('REDUCE_INVENTORY_LOSS','ADD_INVENTORY_PROFIT','ADD_ORDER_GOODS')
     AND EXISTS(SELECT 1 
            FROM alg_prd.src_scm_material_configuration_item_df AS xlt
            WHERE xlt.ds = MAX_PT('alg_prd.src_scm_material_configuration_item_df')
              AND a.material_code = xlt.material_code
              AND xlt.dr = 'N' and xlt.config_type = 'LABEL'
            )
    UNION    
--为应对盘差为0
SELECT a.shop_id      --门店id
        ,a.material_code
        ,material_unit
        ,material_unit_code
        ,'REDUCE_INVENTORY_LOSS' AS change_type
        ,CAST(a.inventory_date AS datetime) AS change_time 
        ,IF(CAST(SUBSTR(a.inventory_date, 12, 2) AS BIGINT) >= 8,
            TO_CHAR(CAST(a.inventory_date AS datetime), 'yyyymmdd'),
            TO_CHAR(DATEADD(CAST(a.inventory_date AS datetime), -1, 'dd'), 'yyyymmdd')) AS busi_date
        ,ROUND(NVL(available_stock, 0), 2) AS old_amount
        ,ROUND(NVL(change_amount, 0), 2) AS change_amount
        ,ROUND(NVL(surplus_available_stock, 0), 2) AS new_amount
    FROM udi.ods_chain_scm_inventory_count_details_df AS a
    WHERE ds = max_pt('udi.ods_chain_scm_inventory_count_details_df')
      AND REPLACE(SUBSTR(inventory_date,1,10),'-','') >= '${bizdate_62}'
      AND change_amount = 0
     AND EXISTS(SELECT 1 
            FROM alg_prd.src_scm_material_configuration_item_df AS xlt
            WHERE xlt.ds = MAX_PT('alg_prd.src_scm_material_configuration_item_df')
              AND a.material_code = xlt.material_code
              AND xlt.dr = 'N' and xlt.config_type = 'LABEL'
            )
                     ),
material_change AS 
    (SELECT 
        a.shop_id,d.store_name AS shop_name
        ,a.material_code
        ,a.material_unit AS material_unit
        ,a.material_unit_code
        ,a.change_type
        ,c.material_replace_code
        ,a.change_time
        ,a.busi_date
        ,a.old_amount AS old_amount
        ,a.change_amount AS change_amount
        ,a.new_amount AS new_amount
        ,c.conversion_scale
    FROM 
        material_change_base a 
    LEFT JOIN loss
      ON a.material_code = loss.material_code
    LEFT JOIN 
        replace_material c 
    ON a.material_code = c.material_code
    LEFT JOIN 
        (SELECT * FROM cmdm.dim_pub_store_basic WHERE ds = MAX_PT ('cmdm.dim_pub_store_basic')) d 
    ON a.shop_id = d.pos_store_id
    )
,jh_old_l AS (
    SELECT 
        shop_id,shop_name,material_code,material_unit
        ,material_unit_code,material_replace_code
        ,change_time
        ,busi_date,change_type,change_amount
        ,old_amount
        ,new_amount
    FROM 
        material_change
    --WHERE NVL(material_replace_code,'X') = 'X'
)
,yh_m AS (
    SELECT a.shop_id
      ,a.material_code
      ,MAX(change_time) AS change_time
      ,DATEADD(MAX(change_time), -3, 'dd') AS change_time_6
FROM jh_old_l AS a
   WHERE change_type IN ('REDUCE_INVENTORY_LOSS','ADD_INVENTORY_PROFIT')
    GROUP BY  a.shop_id
      ,a.material_code
)
,yh_p AS (
    SELECT a.shop_id,a.material_code,a.change_time,change_type
FROM jh_old_l AS a
JOIN yh_m
  ON a.shop_id = yh_m.shop_id
 AND a.material_code = yh_m.material_code
 AND a.change_time < yh_m.change_time
 AND a.change_time >= yh_m.change_time_6
   WHERE change_type IN ('REDUCE_INVENTORY_LOSS','ADD_INVENTORY_PROFIT')
   --and a.shop_id = 'C133527B74000000A60000000016E000'
  --AND a.material_code = '3001683'
)
,jh_old AS (
    SELECT *
    FROM jh_old_l
    WHERE not exists(
        SELECT 1
        FROM yh_p
        WHERE jh_old_l.shop_id = yh_p.shop_id
            AND jh_old_l.material_code = yh_p.material_code
            AND jh_old_l.change_time = yh_p.change_time
            AND jh_old_l.change_type = yh_p.change_type
    )
)
,qh AS (
    SELECT 
        shop_id
        ,material_code
        ,change_time
        ,change_type
        ,row_number() OVER (PARTITION BY shop_id,material_code ORDER BY change_time DESC) AS rn
FROM jh_old
WHERE change_type IN ('ADD_INVENTORY_PROFIT','REDUCE_INVENTORY_LOSS')
)
INSERT OVERWRITE TABLE alg_prd.ods_chain_scm_material_record_df_one PARTITION (ds = '${bizdate}')
SELECT UUID() AS data_id
      ,a.shop_id,a.shop_name,a.material_code,a.material_unit
      ,a.material_unit_code,a.material_replace_code
      ,a.change_time
      ,a.busi_date,a.change_type,a.change_amount
      ,a.old_amount
      ,a.new_amount
      ,pd_1.change_time AS change_time_old1
      ,pd_2.change_time AS change_time_old2
FROM jh_old AS a
    LEFT JOIN qh AS pd_2
           ON a.shop_id = pd_2.shop_id
          AND a.material_code = pd_2.material_code
          AND pd_2.rn = 2
    LEFT JOIN qh AS pd_1
           ON a.shop_id = pd_1.shop_id
          AND a.material_code = pd_1.material_code
          AND pd_1.rn = 1
   --WHERE a.change_time >= NVL(pd_2.change_time,TO_DATE('${bizdate_62}', 'yyyymmdd'))
   --  AND a.change_time <= NVL(pd_1.change_time,TO_DATE('${today}', 'yyyymmdd'))

;

------------------无盘点 物料集
WITH tb AS (
    SELECT
        data_id,
        shop_id,
        shop_name,
        material_code,
        material_unit_name,
        material_unit_code,
        material_replace_code,
        change_time,
        busi_date,
        change_type,
        change_amount,
        old_amount,
        new_amount,
        change_time_old1,
        change_time_old2
    FROM alg_prd.ods_chain_scm_material_record_df
    WHERE ds = '${bizdate}'
      AND busi_date >= '${bizdate_30}'
)
,tb2 AS (
    SELECT
        data_id,
        shop_id,
        shop_name,
        material_code,
        material_unit_name,
        material_unit_code,
        material_replace_code,
        change_time,
        busi_date,
        change_type,
        change_amount,
        old_amount,
        new_amount,
        change_time_old1,
        change_time_old2
    FROM tb
    WHERE change_time_old2 = change_time
      AND change_amount = 0
)
INSERT OVERWRITE TABLE alg_prd.ods_chain_scm_material_record_df_not_inventory PARTITION (ds = '${bizdate}',type = 'all')
SELECT data_id,
    shop_id,
    shop_name,
    material_code,
    material_unit_name,
    material_unit_code,
    material_replace_code,
    change_time,
    busi_date,
    change_type,
    change_amount,
    old_amount,
    new_amount,
    change_time_old1,
    change_time_old2,
    '消耗品策略(无盘点记录)' AS lg
FROM tb AS a
WHERE NOT EXISTS( --找出无盘点的数据
        SELECT 1
        FROM tb AS b
        WHERE a.shop_id = b.shop_id
          AND a.material_code = b.material_code
          AND b.change_type IN ('REDUCE_INVENTORY_LOSS','ADD_INVENTORY_PROFIT')
)
UNION
SELECT data_id,
    shop_id,
    shop_name,
    material_code,
    material_unit_name,
    material_unit_code,
    material_replace_code,
    change_time,
    busi_date,
    change_type,
    change_amount,
    old_amount,
    new_amount,
    change_time_old1,
    change_time_old2,
    '消耗品策略(最近盘差为0)' AS lg
FROM tb AS a
WHERE EXISTS( --找出最近盘差为0的数据
        SELECT 1
        FROM tb2 AS b
        WHERE a.shop_id = b.shop_id
          AND a.material_code = b.material_code
)
  AND change_type = ('ADD_ORDER_GOODS')
;


------------------无盘点 单物料
WITH tb AS (
    SELECT
        data_id,
        shop_id,
        shop_name,
        material_code,
        material_unit_name,
        material_unit_code,
        material_replace_code,
        change_time,
        busi_date,
        change_type,
        change_amount,
        old_amount,
        new_amount,
        change_time_old1,
        change_time_old2
    FROM alg_prd.ods_chain_scm_material_record_df_one
    WHERE ds = '${bizdate}'
      AND busi_date >= '${bizdate_30}'
)
,tb2 AS (
    SELECT
        data_id,
        shop_id,
        shop_name,
        material_code,
        material_unit_name,
        material_unit_code,
        material_replace_code,
        change_time,
        busi_date,
        change_type,
        change_amount,
        old_amount,
        new_amount,
        change_time_old1,
        change_time_old2
    FROM tb
    WHERE change_time_old2 = change_time
      AND change_amount = 0
)
INSERT OVERWRITE TABLE alg_prd.ods_chain_scm_material_record_df_not_inventory PARTITION (ds = '${bizdate}',type = 'one')
SELECT data_id,
    shop_id,
    shop_name,
    material_code,
    material_unit_name,
    material_unit_code,
    material_replace_code,
    change_time,
    busi_date,
    change_type,
    change_amount,
    old_amount,
    new_amount,
    change_time_old1,
    change_time_old2,
    '消耗品策略(无盘点记录)' AS lg
FROM tb AS a
WHERE NOT EXISTS( --找出无盘点的数据
        SELECT 1
        FROM tb AS b
        WHERE a.shop_id = b.shop_id
          AND a.material_code = b.material_code
          AND b.change_type IN ('REDUCE_INVENTORY_LOSS','ADD_INVENTORY_PROFIT')
)
UNION
SELECT data_id,
    shop_id,
    shop_name,
    material_code,
    material_unit_name,
    material_unit_code,
    material_replace_code,
    change_time,
    busi_date,
    change_type,
    change_amount,
    old_amount,
    new_amount,
    change_time_old1,
    change_time_old2,
    '消耗品策略(最近盘差为0)' AS lg
FROM tb AS a
WHERE EXISTS( --找出最近盘差为0的数据
        SELECT 1
        FROM tb2 AS b
        WHERE a.shop_id = b.shop_id
          AND a.material_code = b.material_code
)
  AND change_type = ('ADD_ORDER_GOODS')
;

