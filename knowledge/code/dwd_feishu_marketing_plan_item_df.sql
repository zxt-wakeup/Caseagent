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

-- CREATE TABLE IF NOT EXISTS dwd_feishu_marketing_plan_item_df ( 
--     doc_month              STRING COMMENT '方案月份',
--     doc_token              STRING COMMENT '飞书文档token',
--     doc_url                STRING COMMENT '飞书文档链接',
--     doc_title              STRING COMMENT '文档标题',

--     section_title          STRING COMMENT '章节标题',
--     sub_title              STRING COMMENT '二级标题',
--     table_index            BIGINT COMMENT '来源表格序号',
--     table_block_id         STRING COMMENT '来源表格block_id或sheet block_id',
--     source_type            STRING COMMENT '来源类型，docx_table/embedded_sheet',
--     sheet_title            STRING COMMENT '内嵌sheet名称',
--     source_row_index       BIGINT COMMENT '来源表格行号',

--     date_type              STRING COMMENT '日期类型，如工作日、全周',
--     time_period            STRING COMMENT '时段，如午餐、全天',
--     people_num_text        STRING COMMENT '适用人数原文',
--     people_group           STRING COMMENT '适用人群',
--     product_name           STRING COMMENT '商品名称',
--     planned_price          DOUBLE COMMENT '划线价',
--     sale_price             DOUBLE COMMENT '售价',
--     discount_rate_text     STRING COMMENT '券面折扣率',
--     use_rule_text          STRING COMMENT '使用规则',
--     sale_start_text        STRING COMMENT '售卖开始原文',
--     sale_end_text          STRING COMMENT '售卖结束原文',
--     verify_valid_text      STRING COMMENT '核销有效期原文',
--     sale_platform          STRING COMMENT '售卖平台',

--     sale_start_date        STRING COMMENT '售卖开始日期，yyyymmdd',
--     sale_end_date          STRING COMMENT '售卖结束日期，yyyymmdd',
--     verify_start_date      STRING COMMENT '核销开始日期，yyyymmdd',
--     verify_end_date        STRING COMMENT '核销结束日期，yyyymmdd',

--     is_package_activity    BIGINT COMMENT '是否套餐类活动',
--     package_people_num     BIGINT COMMENT '套餐人数',
--     is_ip_collab_activity  BIGINT COMMENT '是否IP联名活动',
--     is_gift_activity       BIGINT COMMENT '是否赠品或周边活动',

--     raw_row_text           STRING COMMENT '原始行文本',
--     parse_status           STRING COMMENT '解析状态，success/partial/failed',
--     parse_msg              STRING COMMENT '解析说明',
--     update_time            DATETIME COMMENT '更新时间'
-- )
-- PARTITIONED BY (ds STRING)
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
--          'comment'='飞书营销方案商品/套餐配置明细表')
-- ;



WITH block_base AS (
    SELECT
        document_id,
        block_id,
        parent_id,
        block_type_name,
        CAST(block_order AS BIGINT) AS block_order,
        TRIM(block_text) AS block_text
    FROM argo_2_dev.ods_feishu_wiki_doc_block_raw
    WHERE ds = '${bizdate}'
),

table_block AS (
    SELECT
        document_id,
        block_id AS table_block_id,
        block_order AS table_order
    FROM block_base
    WHERE block_type_name IN ('table', 'sheet')
),

section_candidate AS (
    SELECT
        t.document_id,
        t.table_block_id,
        t.table_order,
        b.block_text AS section_title,
        ROW_NUMBER() OVER (
            PARTITION BY t.document_id, t.table_block_id
            ORDER BY b.block_order DESC
        ) AS rn
    FROM table_block t
    JOIN block_base b
      ON t.document_id = b.document_id
     AND b.block_order < t.table_order
    WHERE COALESCE(b.block_text, '') <> ''
      AND (
             b.block_text RLIKE '常规店铺页售卖'
          OR b.block_text RLIKE '直播间等平台活动专区售卖'
          OR b.block_text RLIKE '^[0-9]+[\\.、]\\s*'
      )
),

sub_title_candidate AS (
    SELECT
        t.document_id,
        t.table_block_id,
        t.table_order,
        b.block_text AS sub_title,
        ROW_NUMBER() OVER (
            PARTITION BY t.document_id, t.table_block_id
            ORDER BY b.block_order DESC
        ) AS rn
    FROM table_block t
    JOIN block_base b
      ON t.document_id = b.document_id
     AND b.block_order < t.table_order
    WHERE COALESCE(b.block_text, '') <> ''
      AND (
             b.block_text RLIKE '套餐及菜品券'
          OR b.block_text RLIKE '套餐'
          OR b.block_text RLIKE '菜品券'
      )
),

table_context AS (
    SELECT
        t.document_id,
        t.table_block_id,
        t.table_order,
        s.section_title,
        st.sub_title
    FROM table_block t
    LEFT JOIN section_candidate s
      ON t.document_id = s.document_id
     AND t.table_block_id = s.table_block_id
     AND s.rn = 1
    LEFT JOIN sub_title_candidate st
      ON t.document_id = st.document_id
     AND t.table_block_id = st.table_block_id
     AND st.rn = 1
),

row_src AS (
    SELECT
        CASE
            WHEN r.document_title RLIKE '[0-9]{4}年[0-9]{1,2}月'
            THEN CONCAT(
                REGEXP_EXTRACT(r.document_title, '([0-9]{4})年([0-9]{1,2})月', 1),
                LPAD(REGEXP_EXTRACT(r.document_title, '([0-9]{4})年([0-9]{1,2})月', 2), 2, '0')
            )
            ELSE SUBSTR('${bizdate}', 1, 6)
        END AS doc_month,

        CASE
            WHEN r.document_title RLIKE '[0-9]{4}年[0-9]{1,2}月'
            THEN REGEXP_EXTRACT(r.document_title, '([0-9]{4})年([0-9]{1,2})月', 1)
            ELSE SUBSTR('${bizdate}', 1, 4)
        END AS doc_year,

        r.document_id,
        r.document_title,

        ctx.section_title,
        ctx.sub_title,
        ctx.table_order,

        r.table_block_id,
        r.source_type,
        r.sheet_title,
        r.row_index,

        TRIM(r.col_0)  AS col_0,
        TRIM(r.col_1)  AS col_1,
        TRIM(r.col_2)  AS col_2,
        TRIM(r.col_3)  AS col_3,
        TRIM(r.col_4)  AS col_4,
        TRIM(r.col_5)  AS col_5,
        TRIM(r.col_6)  AS col_6,
        TRIM(r.col_7)  AS col_7,
        TRIM(r.col_8)  AS col_8,
        TRIM(r.col_9)  AS col_9,
        TRIM(r.col_10) AS col_10,
        TRIM(r.col_11) AS col_11,
        TRIM(r.col_12) AS col_12,

        r.row_text,

        REGEXP_REPLACE(TRIM(r.col_5), '¥|￥|元| ', '') AS planned_price_text,
        REGEXP_REPLACE(TRIM(r.col_6), '¥|￥|元| ', '') AS sale_price_text

    FROM argo_2_dev.dwd_feishu_doc_table_row_wide r
    JOIN table_context ctx
      ON r.document_id = ctx.document_id
     AND r.table_block_id = ctx.table_block_id
    WHERE r.ds = '${bizdate}'
      AND r.is_data_row = 1

      -- 通过 doc_block_raw 定位目标章节
	   AND COALESCE(ctx.section_title, '') RLIKE '常规店铺页售卖|直播间等平台活动专区售卖'
	   AND COALESCE(ctx.sub_title, '') RLIKE '套餐及菜品券'

      -- 只解析该章节下的主活动售卖表：
      -- 日期 | 时段 | 适用人数 | 适用人群 | 商品名称 | 划线价 | 售价 ...
      AND COALESCE(TRIM(r.col_0), '') RLIKE '工作日|全周|周末|节假日'
      AND COALESCE(TRIM(r.col_2), '') RLIKE '[0-9]+人|[0-9]+大[0-9]+小'
      AND COALESCE(TRIM(r.col_4), '') <> ''

      -- 排除残留表头 / 模板行
      AND COALESCE(TRIM(r.col_4), '') NOT IN ('商品名称', '套餐名称', '产品名称', '单品名称')
      AND COALESCE(TRIM(r.col_4), '') NOT LIKE '%合计%'
      AND COALESCE(TRIM(r.col_4), '') NOT LIKE '%备注%'
),

price_parsed AS (
    SELECT
        doc_month,
        doc_year,

        document_id,
        document_title,

        section_title,
        sub_title,
        table_order,

        table_block_id,
        source_type,
        sheet_title,
        row_index,

        col_0,
        col_1,
        col_2,
        col_3,
        col_4,
        col_5,
        col_6,
        col_7,
        col_8,
        col_9,
        col_10,
        col_11,
        col_12,

        row_text,

        planned_price_text,
        sale_price_text,

        CASE
            WHEN planned_price_text RLIKE '^[0-9]+(\\.[0-9]+)?$'
            THEN CAST(planned_price_text AS DOUBLE)
            ELSE NULL
        END AS planned_price,

        CASE
            WHEN sale_price_text RLIKE '^[0-9]+(\\.[0-9]+)?$'
            THEN CAST(sale_price_text AS DOUBLE)
            ELSE NULL
        END AS sale_price

    FROM row_src
),

date_parsed AS (
    SELECT
        doc_month,
        doc_year,

        document_id,
        document_title,

        section_title,
        sub_title,
        table_order,

        table_block_id,
        source_type,
        sheet_title,
        row_index,

        col_0,
        col_1,
        col_2,
        col_3,
        col_4,
        col_5,
        col_6,
        col_7,
        col_8,
        col_9,
        col_10,
        col_11,
        col_12,

        row_text,

        planned_price,
        sale_price,

        CASE
            WHEN col_9 RLIKE '^[0-9]{5}$'
            THEN TO_CHAR(
                DATEADD(
                    TO_DATE('1899-12-30', 'yyyy-mm-dd'),
                    CAST(col_9 AS BIGINT),
                    'dd'
                ),
                'yyyymmdd'
            )

            WHEN col_9 RLIKE '^[0-9]{1,2}月[0-9]{1,2}日$'
            THEN CONCAT(
                doc_year,
                LPAD(REGEXP_EXTRACT(col_9, '([0-9]{1,2})月([0-9]{1,2})日', 1), 2, '0'),
                LPAD(REGEXP_EXTRACT(col_9, '([0-9]{1,2})月([0-9]{1,2})日', 2), 2, '0')
            )

            ELSE NULL
        END AS sale_start_date,

        CASE
            WHEN col_10 RLIKE '^[0-9]{5}$'
            THEN TO_CHAR(
                DATEADD(
                    TO_DATE('1899-12-30', 'yyyy-mm-dd'),
                    CAST(col_10 AS BIGINT),
                    'dd'
                ),
                'yyyymmdd'
            )

            WHEN col_10 RLIKE '^[0-9]{1,2}月[0-9]{1,2}日$'
            THEN CONCAT(
                doc_year,
                LPAD(REGEXP_EXTRACT(col_10, '([0-9]{1,2})月([0-9]{1,2})日', 1), 2, '0'),
                LPAD(REGEXP_EXTRACT(col_10, '([0-9]{1,2})月([0-9]{1,2})日', 2), 2, '0')
            )

            ELSE NULL
        END AS sale_end_date,

        CASE
            WHEN col_11 RLIKE '核销周期同售卖周期|与售卖时间相同|同售卖周期|同售卖时间'
            THEN
                CASE
                    WHEN col_9 RLIKE '^[0-9]{5}$'
                    THEN TO_CHAR(
                        DATEADD(
                            TO_DATE('1899-12-30', 'yyyy-mm-dd'),
                            CAST(col_9 AS BIGINT),
                            'dd'
                        ),
                        'yyyymmdd'
                    )

                    WHEN col_9 RLIKE '^[0-9]{1,2}月[0-9]{1,2}日$'
                    THEN CONCAT(
                        doc_year,
                        LPAD(REGEXP_EXTRACT(col_9, '([0-9]{1,2})月([0-9]{1,2})日', 1), 2, '0'),
                        LPAD(REGEXP_EXTRACT(col_9, '([0-9]{1,2})月([0-9]{1,2})日', 2), 2, '0')
                    )

                    ELSE NULL
                END

            WHEN col_11 RLIKE '^[0-9]{5}$'
            THEN TO_CHAR(
                DATEADD(
                    TO_DATE('1899-12-30', 'yyyy-mm-dd'),
                    CAST(col_11 AS BIGINT),
                    'dd'
                ),
                'yyyymmdd'
            )

            WHEN col_11 RLIKE '^[0-9]{1,2}月[0-9]{1,2}日[-~至到—－]+[0-9]{1,2}月[0-9]{1,2}日$'
            THEN CONCAT(
                doc_year,
                LPAD(REGEXP_EXTRACT(col_11, '^([0-9]{1,2})月([0-9]{1,2})日[-~至到—－]+([0-9]{1,2})月([0-9]{1,2})日$', 1), 2, '0'),
                LPAD(REGEXP_EXTRACT(col_11, '^([0-9]{1,2})月([0-9]{1,2})日[-~至到—－]+([0-9]{1,2})月([0-9]{1,2})日$', 2), 2, '0')
            )

            WHEN col_11 RLIKE '^[0-9]{1,2}月[0-9]{1,2}日$'
            THEN CONCAT(
                doc_year,
                LPAD(REGEXP_EXTRACT(col_11, '([0-9]{1,2})月([0-9]{1,2})日', 1), 2, '0'),
                LPAD(REGEXP_EXTRACT(col_11, '([0-9]{1,2})月([0-9]{1,2})日', 2), 2, '0')
            )

            ELSE NULL
        END AS verify_start_date,

        CASE
            WHEN col_11 RLIKE '核销周期同售卖周期|与售卖时间相同|同售卖周期|同售卖时间'
            THEN
                CASE
                    WHEN col_10 RLIKE '^[0-9]{5}$'
                    THEN TO_CHAR(
                        DATEADD(
                            TO_DATE('1899-12-30', 'yyyy-mm-dd'),
                            CAST(col_10 AS BIGINT),
                            'dd'
                        ),
                        'yyyymmdd'
                    )

                    WHEN col_10 RLIKE '^[0-9]{1,2}月[0-9]{1,2}日$'
                    THEN CONCAT(
                        doc_year,
                        LPAD(REGEXP_EXTRACT(col_10, '([0-9]{1,2})月([0-9]{1,2})日', 1), 2, '0'),
                        LPAD(REGEXP_EXTRACT(col_10, '([0-9]{1,2})月([0-9]{1,2})日', 2), 2, '0')
                    )

                    ELSE NULL
                END

            WHEN col_11 RLIKE '^[0-9]{5}$'
            THEN TO_CHAR(
                DATEADD(
                    TO_DATE('1899-12-30', 'yyyy-mm-dd'),
                    CAST(col_11 AS BIGINT),
                    'dd'
                ),
                'yyyymmdd'
            )

            WHEN col_11 RLIKE '^[0-9]{1,2}月[0-9]{1,2}日[-~至到—－]+[0-9]{1,2}月[0-9]{1,2}日$'
            THEN CONCAT(
                doc_year,
                LPAD(REGEXP_EXTRACT(col_11, '^([0-9]{1,2})月([0-9]{1,2})日[-~至到—－]+([0-9]{1,2})月([0-9]{1,2})日$', 3), 2, '0'),
                LPAD(REGEXP_EXTRACT(col_11, '^([0-9]{1,2})月([0-9]{1,2})日[-~至到—－]+([0-9]{1,2})月([0-9]{1,2})日$', 4), 2, '0')
            )

            WHEN col_11 RLIKE '^[0-9]{1,2}月[0-9]{1,2}日$'
            THEN CONCAT(
                doc_year,
                LPAD(REGEXP_EXTRACT(col_11, '([0-9]{1,2})月([0-9]{1,2})日', 1), 2, '0'),
                LPAD(REGEXP_EXTRACT(col_11, '([0-9]{1,2})月([0-9]{1,2})日', 2), 2, '0')
            )

            ELSE NULL
        END AS verify_end_date

    FROM price_parsed
),

item_parsed AS (
    SELECT
        doc_month,

        document_id AS doc_token,
        CAST(NULL AS STRING) AS doc_url,
        document_title AS doc_title,

        section_title,
        sub_title,

        CAST(
            DENSE_RANK() OVER (
                PARTITION BY document_id, section_title, sub_title
                ORDER BY table_order, table_block_id
            ) AS BIGINT
        ) AS table_index,

        table_block_id,
        source_type,
        sheet_title,
        row_index AS source_row_index,

        col_0 AS date_type,
        col_1 AS time_period,
        col_2 AS people_num_text,
        col_3 AS people_group,
        col_4 AS product_name,

        planned_price,
        sale_price,

        col_7 AS discount_rate_text,
        REGEXP_REPLACE(col_8, '\\r|\\n|\\t', ' ') AS use_rule_text,
        col_9 AS sale_start_text,
        col_10 AS sale_end_text,
        col_11 AS verify_valid_text,
        col_12 AS sale_platform,

        sale_start_date,
        sale_end_date,
        verify_start_date,
        verify_end_date,

        CASE
            WHEN col_4 LIKE '%餐%'
              OR col_4 LIKE '%套餐%'
              OR col_4 LIKE '%双人%'
              OR col_4 LIKE '%三人%'
              OR col_4 LIKE '%四人%'
              OR col_4 LIKE '%单人%'
              OR col_4 LIKE '%家庭餐%'
            THEN 1 ELSE 0
        END AS is_package_activity,

        CASE
            WHEN col_2 RLIKE '^[0-9]+大[0-9]+小$'
            THEN CAST(REGEXP_EXTRACT(col_2, '([0-9]+)大', 1) AS BIGINT)
               + CAST(REGEXP_EXTRACT(col_2, '大([0-9]+)小', 1) AS BIGINT)

            WHEN REGEXP_EXTRACT(col_2, '([0-9]+)', 1) RLIKE '^[0-9]+$'
            THEN CAST(REGEXP_EXTRACT(col_2, '([0-9]+)', 1) AS BIGINT)

            ELSE NULL
        END AS package_people_num,

		 CASE
			 WHEN COALESCE(col_3, '') RLIKE '^(无IP|非IP)$' THEN 0
			 WHEN COALESCE(col_3, '') RLIKE 'IP粉丝|明星IP|其他IP|IP人群|联名' THEN 1
			 WHEN COALESCE(col_4, '') RLIKE '联名|×|合作|限定' THEN 1
			 ELSE 0
		 END AS is_ip_collab_activity,

        CASE
            WHEN col_4 LIKE '%赠%'
              OR col_4 LIKE '%周边%'
              OR col_4 LIKE '%礼%'
            THEN 1 ELSE 0
        END AS is_gift_activity,

        REGEXP_REPLACE(row_text, '\\r|\\n|\\t', ' ') AS raw_row_text,

        CASE
            WHEN COALESCE(col_4, '') = '' THEN 'failed'
            WHEN planned_price IS NULL OR sale_price IS NULL THEN 'partial'
            WHEN sale_start_date IS NULL OR sale_end_date IS NULL THEN 'partial'
            ELSE 'success'
        END AS parse_status,

        CASE
            WHEN COALESCE(col_4, '') = '' THEN '商品名称为空'
            WHEN planned_price IS NULL THEN CONCAT('划线价无法解析：', COALESCE(col_5, ''))
            WHEN sale_price IS NULL THEN CONCAT('售价无法解析：', COALESCE(col_6, ''))
            WHEN sale_start_date IS NULL THEN CONCAT('售卖开始日期无法解析：', COALESCE(col_9, ''))
            WHEN sale_end_date IS NULL THEN CONCAT('售卖结束日期无法解析：', COALESCE(col_10, ''))
            ELSE CAST(NULL AS STRING)
        END AS parse_msg,

        GETDATE() AS update_time

    FROM date_parsed
)

INSERT OVERWRITE TABLE argo_2_dev.dwd_feishu_marketing_plan_item_df PARTITION (ds='${bizdate}')
SELECT
    doc_month,

    doc_token,
    doc_url,
    doc_title,

    section_title,
    sub_title,

    table_index,

    table_block_id,
    source_type,
    sheet_title,
    source_row_index,

    date_type,
    time_period,
    people_num_text,
    people_group,
    product_name,

    planned_price,
    sale_price,

    discount_rate_text,
    use_rule_text,
    sale_start_text,
    sale_end_text,
    verify_valid_text,
    sale_platform,

    sale_start_date,
    sale_end_date,
    verify_start_date,
    verify_end_date,

    is_package_activity,
    package_people_num,

    is_ip_collab_activity,
    is_gift_activity,

    raw_row_text,

    parse_status,
    parse_msg,

    update_time
FROM item_parsed;











