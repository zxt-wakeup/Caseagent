--odps sql 
--********************************************************************--
--创建时间:2026-04-23 09:58:25
--创建者:骆云鹏-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--

-- CREATE TABLE IF NOT EXISTS ads_beef_dish_part_rule_di (
--     store_code              STRING COMMENT '门店编码',
--     store_name              STRING COMMENT '门店名称',
--     pos_store_id            STRING COMMENT 'POS门店ID',
--     dish_code               STRING COMMENT '菜品编码',
--     dish_unicode            STRING COMMENT '菜品规格唯一编码',
--     dish_name               STRING COMMENT '菜品名称，来自手工部位规则',
--     part_class              STRING COMMENT '部位分类：explicit明确主部位，substitute可替代主部位，other其他部位',
--     part_code               STRING COMMENT '部位名称或分摊类别，如嫩肉、吊龙、肥胼、雪花、匙柄、可替代主部位等',
--     beef_gram_per_serving   DOUBLE COMMENT '单份菜品对应牛肉克重，单位g；单部位菜取BOM规格克重，多部位菜取黄卡拆分克重',
--     rule_version            STRING COMMENT '规则版本，用于区分通用规则、门店特例规则、BOM规则版本等',
--     weight_source           STRING COMMENT '克重来源',
--     bom_area_level          STRING COMMENT 'BOM区域层级：门店级BOM、城市级BOM、全国级BOM、未命中BOM、其他BOM',
--     bom_relate_id           STRING COMMENT '命中的BOM关联ID，用于追溯BOM区域和规格明细',
--     bom_area_type           BIGINT COMMENT 'BOM区域类型：3门店级，2城市级，1全国级',
--     etl_time                DATETIME COMMENT '数据加工时间'
-- )
-- PARTITIONED BY (ds STRING)
-- STORED AS ALIORC
-- TBLPROPERTIES (
--     'columnar.nested.type'='true',
--     'comment'='鲜切牛肉门店菜品部位克重规则表'
-- );


INSERT OVERWRITE TABLE argo_2.ads_beef_dish_part_rule_di PARTITION (ds='${bizdate}')

-- 规则和未来销量预测
WITH beef_dish_part_map_rule AS (
    SELECT
        t.store_code,
        t.dish_code,
        t.dish_unicode_list,
        t.dish_name,
        t.part_class,
        t.part_code,
        t.effective_start_date,
        t.effective_end_date,
        t.is_active,
        t.rule_version
    FROM (
        -- explicit：明确主部位-吊龙
        SELECT '*','90004294','1008702,1009059,1014720','精选鲜切牛吊龙','explicit','吊龙','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90006679','1013987','甄选鲜切牛吊龙','explicit','吊龙','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90001866','1003921','鲜切吊龙','explicit','吊龙','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90008544','1018282','平凉红牛·鲜切牛吊龙','explicit','吊龙','20200101','20991231',1,'v_bom_weight_part_manual'
        -- explicit：明确主部位-嫩肉
        UNION ALL SELECT '*','90006681','1013989','鲜切牛嫩肉','explicit','嫩肉','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90001871','1003927','鲜切嫩肉','explicit','嫩肉','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90007441','1015846','超满足鲜切嫩肉','explicit','嫩肉','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90008547','1018286','平凉红牛·鲜切牛嫩肉','explicit','嫩肉','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90004633','1010175','乐享九宫格一人餐','explicit','嫩肉','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90005520','1011691','一米长盘盛宴鲜切嫩牛肉','explicit','嫩肉','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90004292','1008700,1009061,1014724,1020016','优选鲜切嫩牛肉','explicit','嫩肉','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90005794','1012342','优选鲜切嫩牛肉(活动专用)','explicit','嫩肉','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90005971','1012659','优选鲜切嫩牛肉(赠送)','explicit','嫩肉','20200101','20991231',1,'v_bom_weight_part_manual'
        -- explicit：明确主部位-肥胼
        UNION ALL SELECT '*','90004293','1008701,1009060,1014722','臻选鲜切牛肥胼','explicit','肥胼','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90006680','1013988','鲜切牛肥胼','explicit','肥胼','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90001872','1003928','鲜切肥胼','explicit','肥胼','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90008549','1018302','平凉红牛·鲜切牛肥胼','explicit','肥胼','20200101','20991231',1,'v_bom_weight_part_manual'
        -- 三拼：拆成吊龙、肥胼、嫩肉
        UNION ALL SELECT '*','90004338','1008820,1009126','畅享鲜切牛三拼','explicit','吊龙','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90004338','1008820,1009126','畅享鲜切牛三拼','explicit','肥胼','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90004338','1008820,1009126','畅享鲜切牛三拼','explicit','嫩肉','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90004875','1010714,1014714','臻选鲜切牛三拼','explicit','吊龙','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90004875','1010714,1014714','臻选鲜切牛三拼','explicit','肥胼','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90004875','1010714,1014714','臻选鲜切牛三拼','explicit','嫩肉','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90005387','1011472','尊萃鲜切牛三拼','explicit','吊龙','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90005387','1011472','尊萃鲜切牛三拼','explicit','肥胼','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90005387','1011472','尊萃鲜切牛三拼','explicit','嫩肉','20200101','20991231',1,'v_bom_weight_part_manual'
        -- 四拼：拆成吊龙、肥胼、嫩肉、匙肉
        UNION ALL SELECT '*','90006841','1014271','鲜切牛四拼/云南黄牛·牛四拼','explicit','吊龙','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90006841','1014271','鲜切牛四拼/云南黄牛·牛四拼','explicit','肥胼','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90006841','1014271','鲜切牛四拼/云南黄牛·牛四拼','explicit','嫩肉','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90006841','1014271','鲜切牛四拼/云南黄牛·牛四拼','other','花趾','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90005932','1012564','一米长盘盛宴鲜切牛四拼','explicit','吊龙','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90005932','1012564','一米长盘盛宴鲜切牛四拼','explicit','肥胼','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90005932','1012564','一米长盘盛宴鲜切牛四拼','explicit','嫩肉','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90005932','1012564','一米长盘盛宴鲜切牛四拼','other','花趾','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90001875','1003931','一次吃全牛肉拼盘/霸气鲜切牛肉拼盘','explicit','吊龙','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90001875','1003931','一次吃全牛肉拼盘/霸气鲜切牛肉拼盘','explicit','肥胼','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90001875','1003931','一次吃全牛肉拼盘/霸气鲜切牛肉拼盘','explicit','嫩肉','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90001875','1003931','一次吃全牛肉拼盘/霸气鲜切牛肉拼盘','other','匙肉','20200101','20991231',1,'v_bom_weight_part_manual'
        -- other：明确其他部位-雪花
        UNION ALL SELECT '*','90004495','1009306','臻选鲜切牛雪花','other','雪花','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90001873','1003929','精选鲜切牛雪花','other','雪花','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90008577','1018348','平凉红牛·鲜切牛雪花','other','雪花','20200101','20991231',1,'v_bom_weight_part_manual'
        -- other：明确其他部位-匙柄
        UNION ALL SELECT '*','90004499','1009310','臻选鲜切牛匙柄','other','匙柄','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90001870','1003926','鲜切匙柄','other','匙柄','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90008546','1018285','平凉红牛·鲜切牛匙柄','other','匙柄','20200101','20991231',1,'v_bom_weight_part_manual'
        -- other：明确其他部位-匙肉
        UNION ALL SELECT '*','90004500','1009311','臻选鲜切牛匙肉','other','匙肉','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90001868','1003923','鲜切匙肉','other','匙肉','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90008545','1018283','平凉红牛·鲜切牛匙肉','other','匙肉','20200101','20991231',1,'v_bom_weight_part_manual'
        -- other：明确其他部位-花趾
        UNION ALL SELECT '*','90004496','1009307','臻选鲜切牛花趾','other','花趾','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90001874','1003930','鲜切牛花趾','other','花趾','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90008550','1018303','平凉红牛·鲜切牛花趾','other','花趾','20200101','20991231',1,'v_bom_weight_part_manual'
        -- other：明确其他部位-胸口
        UNION ALL SELECT '*','90004497','1009308','臻选鲜切胸口朥','other','胸口','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','70001216','1003376,1003377,78526','鲜切胸口朥','other','胸口','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90008576','1018347','平凉红牛·鲜切胸口朥','other','胸口','20200101','20991231',1,'v_bom_weight_part_manual'
        -- substitute：可替代主部位，后续仍按主部位2:1:1逻辑分摊
        UNION ALL SELECT '*','90005543','1011742','嫩牛+骨头锅','substitute','可替代主部位','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90009004','1019046,1020017','鲜切牛肉萌趣儿童餐','substitute','可替代主部位','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90007856','1016692','窝蛋鲜牛肉','substitute','可替代主部位','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90008060','1017220','木姜子鲜牛肉','substitute','可替代主部位','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90007424','1015761','沙姜鲜切牛肉','substitute','可替代主部位','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90007409','1015753','孜然鲜切牛肉','substitute','可替代主部位','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90007557','1016166','铁板牛肉蛋炒饭','substitute','可替代主部位','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90008487','1018089','茉莉木姜鲜牛肉','substitute','可替代主部位','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90004669','1010274,1014363,1014370,1014613','烤鲜牛肉串','substitute','可替代主部位','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90002013','1004214,1014220,1014221','鲜牛肉丸','substitute','可替代主部位','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90002014','1004215','鲜牛筋丸','substitute','可替代主部位','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90007851','1016682','鲜切肥牛','substitute','可替代主部位','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90004507','1009322','臻选鲜牛肉丸','substitute','可替代主部位','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90007804','1016634','一米长盘鲜牛肉','substitute','可替代主部位','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90008483','1018060','薄荷鲜牛肉','substitute','可替代主部位','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90008488','1018090','百香果鲜牛肉','substitute','可替代主部位','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90008018','1017172','双椒鲜牛肉','substitute','可替代主部位','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90008442','1017954','罗勒鲜切牛肉','substitute','可替代主部位','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90008404','1017877','一米长盘鲜牛肉(原价)','substitute','可替代主部位','20200101','20991231',1,'v_bom_weight_part_manual'
        UNION ALL SELECT '*','90008953','1018985','鲜黄牛肉','substitute','可替代主部位','20200101','20991231',1,'v_bom_weight_part_manual'
        -- 门店特例：北京十一店孜然/沙姜使用匙柄
        UNION ALL SELECT '100995','90007409','1015753','孜然鲜切牛肉','other','匙柄','20200101','20991231',1,'v_store_override_shibing'
        UNION ALL SELECT '100995','90007424','1015761','沙姜鲜切牛肉','other','匙柄','20200101','20991231',1,'v_store_override_shibing'
    ) t(
        store_code,
        dish_code,
        dish_unicode_list,
        dish_name,
        part_class,
        part_code,
        effective_start_date,
        effective_end_date,
        is_active,
        rule_version
    )
),
org_mapping AS (
    -- 门店编码映射，并给 BOM 区域匹配提供 city_id
    SELECT
        CAST(store_code AS STRING) AS store_code,
        CAST(store_old_code AS STRING) AS store_old_code,
        CAST(pos_store_id AS STRING) AS pos_store_id,
        TRIM(store_name) AS store_name,
        customer_code,
        CAST(NVL(city_code, 1) AS STRING) AS city_id
    FROM argo_2.ads_algo_gyl_base_organization_day_df
    WHERE ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
      AND pos_store_id IS NOT NULL
      AND store_code IS NOT NULL
),
target_store AS (
    -- 当前试点范围：北京 + 天津，中台门店清单
    SELECT DISTINCT
        TRIM(store_name) AS store_name
    FROM argo_2.src_feishu_argo_mid_store_df
    WHERE ds = MAX_PT('argo_2.src_feishu_argo_mid_store_df')
      AND flag = '是'
      AND store_name IS NOT NULL
      AND store_name LIKE '%北京%'

    UNION

    SELECT DISTINCT
        TRIM(store_name) AS store_name
    FROM argo_2.src_feishu_argo_mid_store_df
    WHERE ds = MAX_PT('argo_2.src_feishu_argo_mid_store_df')
      AND flag = '是'
      AND store_name IS NOT NULL
      AND store_name LIKE '%天津%'
),
-- 1. 展开手工部位规则
beef_dish_part_rule_base AS (
    SELECT
        t.store_code AS rule_store_code,
        t.dish_code,
        TRIM(u.dish_unicode) AS dish_unicode,
        t.dish_name,
        t.part_class,
        t.part_code,
        t.effective_start_date,
        t.effective_end_date,
        t.is_active,
        t.rule_version
    FROM beef_dish_part_map_rule t
    LATERAL VIEW EXPLODE(SPLIT(t.dish_unicode_list, ',')) u AS dish_unicode
    WHERE TRIM(u.dish_unicode) <> ''
      AND t.is_active = 1
      AND '${bizdate}' BETWEEN t.effective_start_date AND t.effective_end_date
),
-- 1.1 门店级规则与通用规则拆分，避免通用规则 join 后再过滤
beef_dish_part_rule_store AS (
    SELECT
        rule_store_code,
        dish_code,
        dish_unicode,
        dish_name,
        part_class,
        part_code,
        effective_start_date,
        effective_end_date,
        is_active,
        rule_version
    FROM beef_dish_part_rule_base
    WHERE rule_store_code <> '*'
),
beef_dish_part_rule_common AS (
    SELECT
        rule_store_code,
        dish_code,
        dish_unicode,
        dish_name,
        part_class,
        part_code,
        effective_start_date,
        effective_end_date,
        is_active,
        rule_version
    FROM beef_dish_part_rule_base
    WHERE rule_store_code = '*'
),
beef_target_material AS (
    -- 鲜切牛肉相关 BOM 物料
    SELECT '1000538' AS material_code
    UNION ALL SELECT '1013438'
    UNION ALL SELECT '4023815'
    UNION ALL SELECT '4061244'
),
beef_rule_dish AS (
    -- 手工规则涉及的目标菜品范围
    SELECT DISTINCT
        dish_code,
        dish_unicode
    FROM beef_dish_part_rule_base
),
beef_store_dish_status AS (
    -- 门店菜品在售状态只用 pos_store_id + dish_unicode
    SELECT DISTINCT
        store_code,
        pos_store_id,
        dish_unicode
    FROM (
        SELECT
            CAST(store_code AS STRING) AS store_code,
            CAST(pos_store_id AS STRING) AS pos_store_id,
            CAST(dish_unicode AS STRING) AS dish_unicode,
            ROW_NUMBER() OVER (
                PARTITION BY
                    CAST(pos_store_id AS STRING),
                    CAST(dish_unicode AS STRING)
                ORDER BY ds DESC
            ) AS rn,
            is_sale,
            is_delete
        FROM argo_2.dwd_dish_status_df
        WHERE ds = MAX_PT('argo_2.dwd_dish_status_df')
          AND material_code IN (SELECT material_code FROM beef_target_material)
          AND pos_store_id IS NOT NULL
          AND dish_unicode IS NOT NULL
    ) t
    WHERE rn = 1
      AND is_sale = 'Y'
      AND is_delete = 'N'
),
beef_store_dish_scope AS (
    -- 用真实门店-菜品在售范围驱动，只按 dish_unicode 命中手工规则
    -- 只保留北京/天津试点门店；dish_code 从 beef_dish_part_rule_base 中带出
    SELECT DISTINCT
        m.store_code,
        m.store_old_code,
        m.store_name,
        s.pos_store_id,
        m.customer_code,
        m.city_id,
        r.dish_code,
        s.dish_unicode
    FROM beef_store_dish_status s
    JOIN org_mapping m
      ON s.pos_store_id = m.pos_store_id
    JOIN target_store ts
      ON TRIM(m.store_name) = ts.store_name
    JOIN beef_rule_dish r
      ON s.dish_unicode = r.dish_unicode
),
store_override_key AS (
    -- 哪些门店-菜品-unicode 存在门店级规则
    SELECT DISTINCT
        s.store_code,
        s.pos_store_id,
        r.dish_code,
        r.dish_unicode
    FROM beef_store_dish_scope s
    JOIN beef_dish_part_rule_store r
      ON s.store_code = r.rule_store_code
     AND s.dish_code = r.dish_code
     AND s.dish_unicode = r.dish_unicode
),
target_rule_store AS (
    -- 门店级规则
    SELECT
        s.store_code,
        s.store_old_code,
        s.store_name,
        s.pos_store_id,
        s.customer_code,
        s.city_id,
        r.rule_store_code,
        r.dish_code,
        r.dish_unicode,
        r.dish_name,
        r.part_class,
        r.part_code,
        r.effective_start_date,
        r.effective_end_date,
        r.is_active,
        r.rule_version
    FROM beef_store_dish_scope s
    JOIN beef_dish_part_rule_store r
      ON s.store_code = r.rule_store_code
     AND s.dish_code = r.dish_code
     AND s.dish_unicode = r.dish_unicode

    UNION ALL

    -- 通用规则：只在不存在门店级 override 时使用，基于真实门店-菜品在售范围
    SELECT
        s.store_code,
        s.store_old_code,
        s.store_name,
        s.pos_store_id,
        s.customer_code,
        s.city_id,
        r.rule_store_code,
        r.dish_code,
        r.dish_unicode,
        r.dish_name,
        r.part_class,
        r.part_code,
        r.effective_start_date,
        r.effective_end_date,
        r.is_active,
        r.rule_version
    FROM beef_store_dish_scope s
    JOIN beef_dish_part_rule_common r
      ON s.dish_code = r.dish_code
     AND s.dish_unicode = r.dish_unicode
    LEFT JOIN store_override_key o
      ON s.store_code = o.store_code
     AND s.pos_store_id = o.pos_store_id
     AND s.dish_code = o.dish_code
     AND s.dish_unicode = o.dish_unicode
    WHERE o.pos_store_id IS NULL
),
rule_active_part_base AS (
    SELECT
        store_code,
        store_old_code,
        store_name,
        pos_store_id,
        customer_code,
        city_id,
        dish_code,
        dish_unicode,
        dish_name,
        part_class,
        part_code,
        effective_start_date,
        effective_end_date,
        is_active,
        rule_version,
        COUNT(1) OVER (
            PARTITION BY
                store_code,
                pos_store_id,
                dish_code,
                dish_unicode
        ) AS part_row_cnt
    FROM target_rule_store
),
-- 3. 三拼/四拼黄卡部位克重
beef_part_weight_override_rule AS (
    -- 仅保留多部位菜品的黄卡部位拆分克重。单部位多规格菜品不在这里手工维护克重，统一通过 BOM 规格表的 dish_unicode 命中。
    SELECT
        dish_code,
        dish_unicode,
        part_code,
        CAST(part_gram_per_serving AS DOUBLE) AS part_gram_per_serving,
        rule_remark
    FROM (
        -- 单品多规格：优先按 dish_unicode 维护克重，避免同 dish_code 下多规格共用同一 BOM 克重
        SELECT '90009004','1019046','可替代主部位',50,'鲜切牛肉萌趣儿童餐'
        UNION ALL SELECT '90009004','1020017','可替代主部位',50,'鲜切牛肉萌趣儿童餐'
        UNION ALL SELECT '90004669','1010274','可替代主部位',40,'烤鲜牛肉串'
        UNION ALL SELECT '90004669','1014363','可替代主部位',40,'烤鲜牛肉串'
        UNION ALL SELECT '90004669','1014370','可替代主部位',40,'烤鲜牛肉串'
        UNION ALL SELECT '90004669','1014613','可替代主部位',40,'烤鲜牛肉串'

        UNION ALL SELECT '90001875','1003931','吊龙',50,'一次吃全牛肉拼盘/霸气鲜切牛肉拼盘'
        UNION ALL SELECT '90001875','1003931','肥胼',50,'一次吃全牛肉拼盘/霸气鲜切牛肉拼盘'
        UNION ALL SELECT '90001875','1003931','嫩肉',50,'一次吃全牛肉拼盘/霸气鲜切牛肉拼盘'
        UNION ALL SELECT '90001875','1003931','匙肉',50,'一次吃全牛肉拼盘/霸气鲜切牛肉拼盘'

        UNION ALL SELECT '90004338','1008820','吊龙',70,'畅享鲜切牛三拼'
        UNION ALL SELECT '90004338','1008820','肥胼',70,'畅享鲜切牛三拼'
        UNION ALL SELECT '90004338','1008820','嫩肉',70,'畅享鲜切牛三拼'
        UNION ALL SELECT '90004338','1009126','吊龙',70,'畅享鲜切牛三拼'
        UNION ALL SELECT '90004338','1009126','肥胼',70,'畅享鲜切牛三拼'
        UNION ALL SELECT '90004338','1009126','嫩肉',70,'畅享鲜切牛三拼'

        UNION ALL SELECT '90004875','1010714','吊龙',50,'臻选鲜切牛三拼'
        UNION ALL SELECT '90004875','1010714','肥胼',50,'臻选鲜切牛三拼'
        UNION ALL SELECT '90004875','1010714','嫩肉',50,'臻选鲜切牛三拼'

        UNION ALL SELECT '90004875','1014714','吊龙',70,'臻选鲜切牛三拼'
        UNION ALL SELECT '90004875','1014714','肥胼',70,'臻选鲜切牛三拼'
        UNION ALL SELECT '90004875','1014714','嫩肉',70,'臻选鲜切牛三拼'

        UNION ALL SELECT '90005387','1011472','吊龙',55,'尊萃鲜切牛三拼'
        UNION ALL SELECT '90005387','1011472','肥胼',55,'尊萃鲜切牛三拼'
        UNION ALL SELECT '90005387','1011472','嫩肉',100,'尊萃鲜切牛三拼'

        UNION ALL SELECT '90005932','1012564','吊龙',50,'一米长盘盛宴鲜切牛四拼'
        UNION ALL SELECT '90005932','1012564','肥胼',50,'一米长盘盛宴鲜切牛四拼'
        UNION ALL SELECT '90005932','1012564','嫩肉',100,'一米长盘盛宴鲜切牛四拼'
        UNION ALL SELECT '90005932','1012564','花趾',50,'一米长盘盛宴鲜切牛四拼'

        UNION ALL SELECT '90006841','1014271','吊龙',50,'鲜切牛四拼/云南黄牛·牛四拼'
        UNION ALL SELECT '90006841','1014271','肥胼',50,'鲜切牛四拼/云南黄牛·牛四拼'
        UNION ALL SELECT '90006841','1014271','嫩肉',100,'鲜切牛四拼/云南黄牛·牛四拼'
        UNION ALL SELECT '90006841','1014271','花趾',50,'鲜切牛四拼/云南黄牛·牛四拼'
    ) t(
        dish_code,
        dish_unicode,
        part_code,
        part_gram_per_serving,
        rule_remark
    )
),
-- 4. BOM 区域只负责判断 bom_relate_id 的适用范围；菜品规格克重在 BOM 规格表按 dish_unicode 命中
beef_bom_area_base AS (
    SELECT
        CAST(area_code AS STRING) AS area_code,
        area_name,
        CAST(bom_relate_id AS STRING) AS bom_relate_id,
        area_type,
        bom_type,
        bom_sort
    FROM udi.src_aidish_pro_bom_area_df
    WHERE ds = MAX_PT('udi.src_aidish_pro_bom_area_df')
      AND change_status = '1'
      AND channel_code IN ('SFWM', 'POS', '315')
      AND dr = 'N'
      AND bom_relate_id IS NOT NULL
),
beef_bom_material_scope AS (
    -- 先从 BOM 规格表按 dish_unicode 收敛到当前规则涉及的菜品规格。
    -- 这里是单品多规格克重的核心来源，不再用 dish_code 级 BOM 克重兜底。
    SELECT
        CAST(bm.bom_relate_id_b AS STRING) AS bom_relate_id,
        CAST(bm.dish_unicode AS STRING) AS dish_unicode,
        CAST(bm.material_code AS STRING) AS material_code,
        bm.material_name_b AS material_name,
        CASE
            WHEN CAST(bm.stock_usage AS DOUBLE) > 0
             AND CAST(bm.stock_usage AS DOUBLE) < 10
            THEN CAST(bm.stock_usage AS DOUBLE)

            WHEN CAST(bm.stock_usage AS DOUBLE) >= 10
            THEN CAST(bm.stock_usage AS DOUBLE) / 1000.0

            ELSE NULL
        END AS serving_weight_kg,
        CAST(bm.stock_usage AS DOUBLE) AS stock_usage_raw
    FROM udi.src_pos_pro_bom_material_pro_bom_stock_consume_df bm
    JOIN (
        SELECT DISTINCT
            dish_unicode
        FROM rule_active_part_base
    ) r
      ON CAST(bm.dish_unicode AS STRING) = r.dish_unicode
    WHERE bm.ds = MAX_PT('udi.src_pos_pro_bom_material_pro_bom_stock_consume_df')
      AND bm.material_code IN ('1000538', '1013438', '4023815', '4061244')
      AND bm.bom_relate_id_b IS NOT NULL
      AND bm.dish_unicode IS NOT NULL
      AND CAST(bm.stock_usage AS DOUBLE) > 0
),
beef_bom_material_key AS (
    -- 候选 BOM 命中只需要 bom_relate_id + dish_unicode 去重键，避免因多个物料明细放大候选行
    SELECT DISTINCT
        bom_relate_id,
        dish_unicode
    FROM beef_bom_material_scope
),
beef_bom_hit_candidate AS (
    -- 门店级 BOM：area_type = 3，使用 pos_store_id 匹配区域，再用 bom_relate_id + dish_unicode 确认规格明细存在
    SELECT
        r.store_code,
        r.store_old_code,
        r.store_name,
        r.pos_store_id,
        r.customer_code,
        r.city_id,
        r.dish_code,
        r.dish_unicode,
        r.dish_name,
        a.bom_relate_id,
        a.area_code,
        a.area_name,
        a.area_type,
        a.bom_type,
        a.bom_sort
    FROM (
        SELECT DISTINCT
            store_code,
            store_old_code,
            store_name,
            pos_store_id,
            customer_code,
            city_id,
            dish_code,
            dish_unicode,
            dish_name
        FROM rule_active_part_base
    ) r
    JOIN beef_bom_area_base a
      ON r.pos_store_id = a.area_code
    JOIN beef_bom_material_key bm
      ON a.bom_relate_id = bm.bom_relate_id
     AND r.dish_unicode = bm.dish_unicode
    WHERE a.area_type = 3

    UNION ALL

    -- 城市级 BOM：area_type = 2，使用 city_id 匹配区域，再用 bom_relate_id + dish_unicode 确认规格明细存在
    SELECT
        r.store_code,
        r.store_old_code,
        r.store_name,
        r.pos_store_id,
        r.customer_code,
        r.city_id,
        r.dish_code,
        r.dish_unicode,
        r.dish_name,
        a.bom_relate_id,
        a.area_code,
        a.area_name,
        a.area_type,
        a.bom_type,
        a.bom_sort
    FROM (
        SELECT DISTINCT
            store_code,
            store_old_code,
            store_name,
            pos_store_id,
            customer_code,
            city_id,
            dish_code,
            dish_unicode,
            dish_name
        FROM rule_active_part_base
    ) r
    JOIN beef_bom_area_base a
      ON r.city_id = a.area_code
    JOIN beef_bom_material_key bm
      ON a.bom_relate_id = bm.bom_relate_id
     AND r.dish_unicode = bm.dish_unicode
    WHERE a.area_type = 2

    UNION ALL

    -- 全国级 BOM：area_type = 1。先用 dish_unicode 命中规格明细，再通过 bom_relate_id 回到全国级区域，避免无条件展开全国 BOM。
    SELECT
        r.store_code,
        r.store_old_code,
        r.store_name,
        r.pos_store_id,
        r.customer_code,
        r.city_id,
        r.dish_code,
        r.dish_unicode,
        r.dish_name,
        a.bom_relate_id,
        a.area_code,
        a.area_name,
        a.area_type,
        a.bom_type,
        a.bom_sort
    FROM (
        SELECT DISTINCT
            store_code,
            store_old_code,
            store_name,
            pos_store_id,
            customer_code,
            city_id,
            dish_code,
            dish_unicode,
            dish_name
        FROM rule_active_part_base
    ) r
    JOIN beef_bom_material_key bm
      ON r.dish_unicode = bm.dish_unicode
    JOIN beef_bom_area_base a
      ON bm.bom_relate_id = a.bom_relate_id
    WHERE a.area_type = 1
),
beef_bom_hit_final AS (
    -- 同一门店菜品规格如果同时命中门店级/城市级/全国级，优先取 area_type 最大
    SELECT
        store_code,
        store_old_code,
        store_name,
        pos_store_id,
        customer_code,
        city_id,
        dish_code,
        dish_unicode,
        dish_name,
        bom_relate_id,
        area_code,
        area_name,
        area_type,
        bom_type,
        bom_sort
    FROM (
        SELECT
            *,
            ROW_NUMBER() OVER (
                PARTITION BY
                    pos_store_id,
                    dish_code,
                    dish_unicode
                ORDER BY
                    area_type DESC,
                    bom_sort DESC,
                    bom_relate_id DESC
            ) AS rn
        FROM beef_bom_hit_candidate
    ) t
    WHERE rn = 1
),
-- 5. 从命中的 bom_relate_id 中，按 dish_unicode 取牛肉 BOM 明细
beef_bom_material_raw AS (
    SELECT
        f.store_code,
        f.store_old_code,
        f.store_name,
        f.pos_store_id,
        f.customer_code,
        f.city_id,
        f.dish_code,
        f.dish_unicode,
        f.dish_name,
        f.bom_relate_id,
        f.area_code,
        f.area_name,
        f.area_type,
        f.bom_type,
        f.bom_sort,
        bm.material_code,
        bm.material_name,
        bm.serving_weight_kg,
        bm.stock_usage_raw
    FROM beef_bom_hit_final f
    JOIN beef_bom_material_scope bm
      ON f.bom_relate_id = bm.bom_relate_id
     AND f.dish_unicode = bm.dish_unicode
),
beef_bom_material_one AS (
    -- 同一个命中 BOM 内，同一物料如果多条，取 stock_usage 最大
    SELECT
        store_code,
        store_old_code,
        store_name,
        pos_store_id,
        customer_code,
        city_id,
        dish_code,
        dish_unicode,
        dish_name,
        bom_relate_id,
        area_code,
        area_name,
        area_type,
        bom_type,
        bom_sort,
        material_code,
        material_name,
        serving_weight_kg,
        stock_usage_raw
    FROM (
        SELECT
            *,
            ROW_NUMBER() OVER (
                PARTITION BY
                    pos_store_id,
                    dish_code,
                    dish_unicode,
                    material_code
                ORDER BY
                    serving_weight_kg DESC,
                    area_type DESC,
                    bom_sort DESC,
                    bom_relate_id DESC
            ) AS rn
        FROM beef_bom_material_raw
        WHERE serving_weight_kg > 0
    ) t
    WHERE rn = 1
),
-- 6. 可替换物料：1000538 / 1013438 二选一
beef_replace_material_ranked AS (
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY
                pos_store_id,
                dish_code,
                dish_unicode
            ORDER BY
                CASE
                    WHEN material_code = '1000538' THEN 1
                    WHEN material_code = '1013438' THEN 2
                    ELSE 9
                END ASC,
                serving_weight_kg DESC,
                bom_sort DESC,
                bom_relate_id DESC
        ) AS replace_rn
    FROM beef_bom_material_one
    WHERE material_code IN ('1000538', '1013438')
),
beef_replace_one AS (
    SELECT
        store_code,
        store_name,
        pos_store_id,
        dish_code,
        dish_unicode,
        material_code AS replace_material_code,
        material_name AS replace_material_name,
        serving_weight_kg AS replace_beef_kg_per_serving,
        serving_weight_kg * 1000 AS replace_beef_g_per_serving,
        bom_relate_id,
        area_code,
        area_name,
        area_type,
        bom_sort
    FROM beef_replace_material_ranked
    WHERE replace_rn = 1
),
beef_replace_detail AS (
    SELECT
        store_code,
        pos_store_id,
        dish_code,
        dish_unicode,
        COUNT(DISTINCT material_code) AS replace_material_cnt,
        CONCAT_WS(',', SORT_ARRAY(COLLECT_LIST(material_code))) AS replace_material_code_list,
        SUM(serving_weight_kg * 1000) AS replace_material_sum_g,
        CONCAT_WS(
            ';',
            SORT_ARRAY(
                COLLECT_LIST(
                    CONCAT(
                        material_code,
                        ':',
                        CAST(ROUND(serving_weight_kg * 1000, 6) AS STRING),
                        'g'
                    )
                )
            )
        ) AS replace_material_detail
    FROM (
        SELECT DISTINCT
            store_code,
            pos_store_id,
            dish_code,
            dish_unicode,
            material_code,
            serving_weight_kg
        FROM beef_bom_material_one
        WHERE material_code IN ('1000538', '1013438')
    ) x
    GROUP BY
        store_code,
        pos_store_id,
        dish_code,
        dish_unicode
),
-- 7. 其他牛肉物料：4023815 / 4061244 累加
beef_other_material_agg AS (
    SELECT
        store_code,
        pos_store_id,
        dish_code,
        dish_unicode,
        MAX(bom_relate_id) AS bom_relate_id,
        MAX(area_code) AS area_code,
        MAX(area_name) AS area_name,
        MAX(area_type) AS area_type,
        MAX(bom_sort) AS bom_sort,
        SUM(serving_weight_kg) AS other_beef_kg_per_serving,
        SUM(serving_weight_kg * 1000) AS other_beef_g_per_serving,
        COUNT(DISTINCT material_code) AS other_beef_material_cnt,
        CONCAT_WS(',', SORT_ARRAY(COLLECT_LIST(material_code))) AS other_beef_material_code_list,
        CONCAT_WS(
            ';',
            SORT_ARRAY(
                COLLECT_LIST(
                    CONCAT(
                        material_code,
                        ':',
                        CAST(ROUND(serving_weight_kg * 1000, 6) AS STRING),
                        'g'
                    )
                )
            )
        ) AS other_beef_material_detail
    FROM (
        SELECT DISTINCT
            store_code,
            pos_store_id,
            dish_code,
            dish_unicode,
            bom_relate_id,
            area_code,
            area_name,
            area_type,
            bom_sort,
            material_code,
            serving_weight_kg
        FROM beef_bom_material_one
        WHERE material_code IN ('4023815', '4061244')
    ) x
    GROUP BY
        store_code,
        pos_store_id,
        dish_code,
        dish_unicode
),
-- 8. 汇总整份菜品牛肉 BOM 重量
beef_bom_key AS (
    SELECT
        store_code,
        pos_store_id,
        dish_code,
        dish_unicode
    FROM beef_replace_one

    UNION

    SELECT
        store_code,
        pos_store_id,
        dish_code,
        dish_unicode
    FROM beef_other_material_agg
),
beef_bom_total AS (
    SELECT
        k.store_code,
        k.pos_store_id,
        k.dish_code,
        k.dish_unicode,
        r.replace_material_code,
        r.replace_material_name,
        r.replace_beef_kg_per_serving,
        r.replace_beef_g_per_serving,
        rd.replace_material_cnt,
        rd.replace_material_code_list,
        rd.replace_material_sum_g,
        rd.replace_material_detail,
        o.other_beef_kg_per_serving,
        o.other_beef_g_per_serving,
        o.other_beef_material_cnt,
        o.other_beef_material_code_list,
        o.other_beef_material_detail,
        NVL(r.replace_beef_kg_per_serving, 0)
            + NVL(o.other_beef_kg_per_serving, 0) AS total_beef_kg_per_serving,
        NVL(r.replace_beef_g_per_serving, 0)
            + NVL(o.other_beef_g_per_serving, 0) AS total_beef_g_per_serving,
        COALESCE(r.bom_relate_id, o.bom_relate_id) AS bom_relate_id,
        COALESCE(r.area_code, o.area_code) AS area_code,
        COALESCE(r.area_name, o.area_name) AS area_name,
        COALESCE(r.area_type, o.area_type) AS area_type,
        COALESCE(r.bom_sort, o.bom_sort) AS bom_sort,
        CASE
            WHEN r.dish_unicode IS NOT NULL AND o.dish_unicode IS NOT NULL THEN '替换组+其他牛肉物料'
            WHEN r.dish_unicode IS NOT NULL AND o.dish_unicode IS NULL THEN '仅替换组'
            WHEN r.dish_unicode IS NULL AND o.dish_unicode IS NOT NULL THEN '仅其他牛肉物料'
            ELSE '无牛肉BOM'
        END AS bom_beef_source_type
    FROM beef_bom_key k
    LEFT JOIN beef_replace_one r
      ON k.store_code = r.store_code
     AND k.pos_store_id = r.pos_store_id
     AND k.dish_code = r.dish_code
     AND k.dish_unicode = r.dish_unicode
    LEFT JOIN beef_replace_detail rd
      ON k.store_code = rd.store_code
     AND k.pos_store_id = rd.pos_store_id
     AND k.dish_code = rd.dish_code
     AND k.dish_unicode = rd.dish_unicode
    LEFT JOIN beef_other_material_agg o
      ON k.store_code = o.store_code
     AND k.pos_store_id = o.pos_store_id
     AND k.dish_code = o.dish_code
     AND k.dish_unicode = o.dish_unicode
),
-- 9. 最终区域/门店/菜品/部位规则
beef_dish_part_rule AS (
    SELECT
        r.store_code,
        r.store_old_code,
        r.store_name,
        r.pos_store_id,
        r.customer_code,
        r.city_id,
        r.dish_code,
        r.dish_unicode,
        r.dish_name,
        r.part_class,
        r.part_code,
        r.part_row_cnt,
        o.part_gram_per_serving AS override_part_gram_per_serving,
        o.rule_remark AS override_rule_remark,
        b.bom_relate_id,
        b.area_code AS bom_area_code,
        b.area_name AS bom_area_name,
        b.area_type AS bom_area_type,
        b.bom_sort,
        CASE
            WHEN b.area_type = 3 THEN '门店级BOM'
            WHEN b.area_type = 2 THEN '城市级BOM'
            WHEN b.area_type = 1 THEN '全国级BOM'
            WHEN b.area_type IS NULL THEN '未命中BOM'
            ELSE '其他BOM'
        END AS bom_area_level,
        b.replace_material_code,
        b.replace_material_name,
        b.replace_beef_g_per_serving,
        b.replace_beef_kg_per_serving,
        b.replace_material_cnt,
        b.replace_material_code_list,
        b.replace_material_sum_g,
        b.replace_material_detail,
        b.other_beef_g_per_serving,
        b.other_beef_kg_per_serving,
        b.other_beef_material_cnt,
        b.other_beef_material_code_list,
        b.other_beef_material_detail,
        b.total_beef_g_per_serving,
        b.total_beef_kg_per_serving,
        b.bom_beef_source_type,
        CASE
            WHEN o.part_gram_per_serving IS NOT NULL
                THEN o.part_gram_per_serving
            WHEN r.part_row_cnt = 1
                THEN b.total_beef_g_per_serving
            ELSE NULL
        END AS beef_gram_per_serving,
        CASE
            WHEN o.part_gram_per_serving IS NOT NULL
                THEN 'yellow_card_part_override'
            WHEN b.dish_unicode IS NULL
                THEN 'missing_bom_weight'
            WHEN r.part_row_cnt = 1
                THEN 'bom_single_part_weight_by_bom_area'
            WHEN r.part_row_cnt > 1
                THEN 'multi_part_need_yellow_card'
            ELSE 'unknown'
        END AS weight_source,
        r.effective_start_date,
        r.effective_end_date,
        r.is_active,
        r.rule_version,
        GETDATE() AS etl_time
    FROM rule_active_part_base r
    LEFT JOIN beef_bom_total b
      ON r.store_code = b.store_code
     AND r.pos_store_id = b.pos_store_id
     AND r.dish_code = b.dish_code
     AND r.dish_unicode = b.dish_unicode
    LEFT JOIN beef_part_weight_override_rule o
      ON r.dish_code = o.dish_code
     AND r.dish_unicode = o.dish_unicode
     AND r.part_code = o.part_code
),
rule_active AS (
    -- 最终门店-菜品-部位-克重规则，已经完成：
    -- 1）北京/天津试点门店过滤
    -- 2）门店级规则覆盖通用规则
    -- 3）BOM按门店级/城市级/全国级命中
    -- 4）BOM规格表按 dish_unicode 命中克重
    -- 5）三拼/四拼黄卡部位克重优先
    SELECT
        store_code,
        store_name,
        pos_store_id,
        dish_code,
        dish_unicode,
        dish_name,
        part_class,
        part_code,
        CAST(beef_gram_per_serving AS DOUBLE) AS beef_gram_per_serving,
        rule_version,
        weight_source,
        bom_area_level,
        CAST(bom_relate_id AS STRING) AS bom_relate_id,
        bom_area_type
    FROM beef_dish_part_rule
    WHERE beef_gram_per_serving IS NOT NULL
)

SELECT
    store_code,
    store_name,
    pos_store_id,
    dish_code,
    dish_unicode,
    dish_name,
    part_class,
    part_code,
    beef_gram_per_serving,
    rule_version,
    weight_source,
    bom_area_level,
    bom_relate_id,
    bom_area_type,
    GETDATE() AS etl_time
FROM rule_active
;