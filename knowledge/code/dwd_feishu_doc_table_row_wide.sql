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

CREATE TABLE IF NOT EXISTS dwd_feishu_doc_table_row_wide (
    wiki_token          STRING COMMENT '知识库节点token',
    obj_type            STRING COMMENT 'wiki节点挂载资源类型',
    document_id         STRING COMMENT '文档ID',
    document_title      STRING COMMENT '文档标题',
    table_block_id      STRING COMMENT 'docx表格块ID或内嵌sheet块ID',
    source_type         STRING COMMENT '来源类型：docx_table / embedded_sheet',
    sheet_token         STRING COMMENT '内嵌sheet原始token',
    spreadsheet_token   STRING COMMENT '电子表格token',
    sheet_id            STRING COMMENT 'sheet_id',
    sheet_title         STRING COMMENT 'sheet名称',
    row_index           BIGINT COMMENT '行号，从0开始',
    col_0               STRING COMMENT '第0列，已做合并单元格纵向填充',
    col_1               STRING COMMENT '第1列，已做合并单元格纵向填充',
    col_2               STRING COMMENT '第2列，已做合并单元格纵向填充',
    col_3               STRING COMMENT '第3列，已做合并单元格纵向填充',
    col_4               STRING COMMENT '第4列，已做合并单元格纵向填充',
    col_5               STRING COMMENT '第5列，已做合并单元格纵向填充',
    col_6               STRING COMMENT '第6列，已做合并单元格纵向填充',
    col_7               STRING COMMENT '第7列，已做合并单元格纵向填充',
    col_8               STRING COMMENT '第8列，已做合并单元格纵向填充',
    col_9               STRING COMMENT '第9列，已做合并单元格纵向填充',
    col_10              STRING COMMENT '第10列，已做合并单元格纵向填充',
    col_11              STRING COMMENT '第11列，已做合并单元格纵向填充',
    col_12              STRING COMMENT '第12列，已做合并单元格纵向填充',
    col_13              STRING COMMENT '第13列，已做合并单元格纵向填充',
    col_14              STRING COMMENT '第14列，已做合并单元格纵向填充',
    col_15              STRING COMMENT '第15列，已做合并单元格纵向填充',
    col_16              STRING COMMENT '第16列，已做合并单元格纵向填充',
    col_17              STRING COMMENT '第17列，已做合并单元格纵向填充',
    col_18              STRING COMMENT '第18列，已做合并单元格纵向填充',
    col_19              STRING COMMENT '第19列，已做合并单元格纵向填充',
    row_text            STRING COMMENT '整行文本拼接，基于填充后的列值',
    row_text_raw        STRING COMMENT '原始整行文本拼接，基于未填充的单元格文本',
    is_blank_row        BIGINT COMMENT '是否空行，基于row_text_raw判断',
    is_header_row       BIGINT COMMENT '是否疑似表头行',
    is_data_row         BIGINT COMMENT '是否数据行',

    extract_time        STRING COMMENT '抽取时间'
)
PARTITIONED BY (ds STRING)
STORED AS ALIORC  
TBLPROPERTIES ('columnar.nested.type'='true',
         'comment'='飞书文档表格通用行宽表')
;



WITH cell_base AS (
    SELECT
        wiki_token,
        obj_type,
        document_id,
        document_title,

        table_block_id,

        CASE
            WHEN GET_JSON_OBJECT(table_json, '$.source_type') = 'embedded_sheet'
                THEN 'embedded_sheet'
            ELSE 'docx_table'
        END AS source_type,

        GET_JSON_OBJECT(table_json, '$.raw_sheet_token') AS sheet_token,
        GET_JSON_OBJECT(table_json, '$.spreadsheet_token') AS spreadsheet_token,
        GET_JSON_OBJECT(table_json, '$.sheet_id') AS sheet_id,
        GET_JSON_OBJECT(table_json, '$.sheet_title') AS sheet_title,

        cell_block_id,
        CAST(row_index AS BIGINT) AS row_index,
        CAST(col_index AS BIGINT) AS col_index,

        cell_text,
        TRIM(cell_text) AS cell_text_trim,

        cell_json,
        table_json,
        wiki_node_json,
        extract_time
    FROM argo_2_dev.ods_feishu_wiki_doc_table_cell_raw
    WHERE ds = '${bizdate}'
),

cell_full AS (
    SELECT
        wiki_token,
        obj_type,
        document_id,
        document_title,

        table_block_id,
        source_type,

        sheet_token,
        spreadsheet_token,
        sheet_id,
        sheet_title,

        cell_block_id,
        row_index,
        col_index,

        cell_text,
        cell_text_trim,

        CASE
            WHEN cell_text_trim IS NOT NULL AND cell_text_trim <> '' THEN cell_text_trim
            ELSE LAST_VALUE(
                CASE
                    WHEN cell_text_trim IS NOT NULL AND cell_text_trim <> '' THEN cell_text_trim
                    ELSE NULL
                END,
                TRUE
            ) OVER (
                PARTITION BY
                    document_id,
                    table_block_id,
                    source_type,
                    COALESCE(sheet_id, ''),
                    col_index
                ORDER BY row_index
                ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
            )
        END AS cell_text_filled,

        CASE
            WHEN cell_text_trim IS NULL OR cell_text_trim = '' THEN 1
            ELSE 0
        END AS is_blank_cell,

        CASE
            WHEN cell_text_trim IS NOT NULL AND cell_text_trim <> '' THEN 1
            ELSE 0
        END AS is_filled,

        cell_json,
        table_json,
        wiki_node_json,
        extract_time
    FROM cell_base
),

row_base AS (
    SELECT
        wiki_token,
        obj_type,
        document_id,
        document_title,

        table_block_id,
        source_type,

        MAX(sheet_token) AS sheet_token,
        MAX(spreadsheet_token) AS spreadsheet_token,
        sheet_id,
        MAX(sheet_title) AS sheet_title,

        row_index,

        MAX(CASE WHEN col_index = 0 THEN cell_text_filled END) AS col_0,
        MAX(CASE WHEN col_index = 1 THEN cell_text_filled END) AS col_1,
        MAX(CASE WHEN col_index = 2 THEN cell_text_filled END) AS col_2,
        MAX(CASE WHEN col_index = 3 THEN cell_text_filled END) AS col_3,
        MAX(CASE WHEN col_index = 4 THEN cell_text_filled END) AS col_4,
        MAX(CASE WHEN col_index = 5 THEN cell_text_filled END) AS col_5,
        MAX(CASE WHEN col_index = 6 THEN cell_text_filled END) AS col_6,
        MAX(CASE WHEN col_index = 7 THEN cell_text_filled END) AS col_7,
        MAX(CASE WHEN col_index = 8 THEN cell_text_filled END) AS col_8,
        MAX(CASE WHEN col_index = 9 THEN cell_text_filled END) AS col_9,
        MAX(CASE WHEN col_index = 10 THEN cell_text_filled END) AS col_10,
        MAX(CASE WHEN col_index = 11 THEN cell_text_filled END) AS col_11,
        MAX(CASE WHEN col_index = 12 THEN cell_text_filled END) AS col_12,
        MAX(CASE WHEN col_index = 13 THEN cell_text_filled END) AS col_13,
        MAX(CASE WHEN col_index = 14 THEN cell_text_filled END) AS col_14,
        MAX(CASE WHEN col_index = 15 THEN cell_text_filled END) AS col_15,
        MAX(CASE WHEN col_index = 16 THEN cell_text_filled END) AS col_16,
        MAX(CASE WHEN col_index = 17 THEN cell_text_filled END) AS col_17,
        MAX(CASE WHEN col_index = 18 THEN cell_text_filled END) AS col_18,
        MAX(CASE WHEN col_index = 19 THEN cell_text_filled END) AS col_19,

        CONCAT_WS(
            '|',
            COALESCE(MAX(CASE WHEN col_index = 0 THEN cell_text_filled END), ''),
            COALESCE(MAX(CASE WHEN col_index = 1 THEN cell_text_filled END), ''),
            COALESCE(MAX(CASE WHEN col_index = 2 THEN cell_text_filled END), ''),
            COALESCE(MAX(CASE WHEN col_index = 3 THEN cell_text_filled END), ''),
            COALESCE(MAX(CASE WHEN col_index = 4 THEN cell_text_filled END), ''),
            COALESCE(MAX(CASE WHEN col_index = 5 THEN cell_text_filled END), ''),
            COALESCE(MAX(CASE WHEN col_index = 6 THEN cell_text_filled END), ''),
            COALESCE(MAX(CASE WHEN col_index = 7 THEN cell_text_filled END), ''),
            COALESCE(MAX(CASE WHEN col_index = 8 THEN cell_text_filled END), ''),
            COALESCE(MAX(CASE WHEN col_index = 9 THEN cell_text_filled END), ''),
            COALESCE(MAX(CASE WHEN col_index = 10 THEN cell_text_filled END), ''),
            COALESCE(MAX(CASE WHEN col_index = 11 THEN cell_text_filled END), ''),
            COALESCE(MAX(CASE WHEN col_index = 12 THEN cell_text_filled END), ''),
            COALESCE(MAX(CASE WHEN col_index = 13 THEN cell_text_filled END), ''),
            COALESCE(MAX(CASE WHEN col_index = 14 THEN cell_text_filled END), ''),
            COALESCE(MAX(CASE WHEN col_index = 15 THEN cell_text_filled END), ''),
            COALESCE(MAX(CASE WHEN col_index = 16 THEN cell_text_filled END), ''),
            COALESCE(MAX(CASE WHEN col_index = 17 THEN cell_text_filled END), ''),
            COALESCE(MAX(CASE WHEN col_index = 18 THEN cell_text_filled END), ''),
            COALESCE(MAX(CASE WHEN col_index = 19 THEN cell_text_filled END), '')
        ) AS row_text,

        CONCAT_WS(
            '|',
            COALESCE(MAX(CASE WHEN col_index = 0 THEN cell_text_trim END), ''),
            COALESCE(MAX(CASE WHEN col_index = 1 THEN cell_text_trim END), ''),
            COALESCE(MAX(CASE WHEN col_index = 2 THEN cell_text_trim END), ''),
            COALESCE(MAX(CASE WHEN col_index = 3 THEN cell_text_trim END), ''),
            COALESCE(MAX(CASE WHEN col_index = 4 THEN cell_text_trim END), ''),
            COALESCE(MAX(CASE WHEN col_index = 5 THEN cell_text_trim END), ''),
            COALESCE(MAX(CASE WHEN col_index = 6 THEN cell_text_trim END), ''),
            COALESCE(MAX(CASE WHEN col_index = 7 THEN cell_text_trim END), ''),
            COALESCE(MAX(CASE WHEN col_index = 8 THEN cell_text_trim END), ''),
            COALESCE(MAX(CASE WHEN col_index = 9 THEN cell_text_trim END), ''),
            COALESCE(MAX(CASE WHEN col_index = 10 THEN cell_text_trim END), ''),
            COALESCE(MAX(CASE WHEN col_index = 11 THEN cell_text_trim END), ''),
            COALESCE(MAX(CASE WHEN col_index = 12 THEN cell_text_trim END), ''),
            COALESCE(MAX(CASE WHEN col_index = 13 THEN cell_text_trim END), ''),
            COALESCE(MAX(CASE WHEN col_index = 14 THEN cell_text_trim END), ''),
            COALESCE(MAX(CASE WHEN col_index = 15 THEN cell_text_trim END), ''),
            COALESCE(MAX(CASE WHEN col_index = 16 THEN cell_text_trim END), ''),
            COALESCE(MAX(CASE WHEN col_index = 17 THEN cell_text_trim END), ''),
            COALESCE(MAX(CASE WHEN col_index = 18 THEN cell_text_trim END), ''),
            COALESCE(MAX(CASE WHEN col_index = 19 THEN cell_text_trim END), '')
        ) AS row_text_raw,

        MAX(extract_time) AS extract_time
    FROM cell_full
    GROUP BY
        wiki_token,
        obj_type,
        document_id,
        document_title,
        table_block_id,
        source_type,
        sheet_id,
        row_index
),

row_flag AS (
    SELECT
        wiki_token,
        obj_type,
        document_id,
        document_title,

        table_block_id,
        source_type,

        sheet_token,
        spreadsheet_token,
        sheet_id,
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
        col_13,
        col_14,
        col_15,
        col_16,
        col_17,
        col_18,
        col_19,

        row_text,
        row_text_raw,

        CASE
            WHEN REGEXP_REPLACE(COALESCE(row_text_raw, ''), '\\|', '') = '' THEN 1
            ELSE 0
        END AS is_blank_row,

        CASE
            WHEN row_index = 0 THEN 1

            -- 重复表头：主活动售卖表
            WHEN row_text_raw RLIKE '日期'
             AND row_text_raw RLIKE '时段'
             AND row_text_raw RLIKE '适用人数'
             AND row_text_raw RLIKE '商品名称'
             AND row_text_raw RLIKE '划线价'
             AND row_text_raw RLIKE '售价'
            THEN 1

            -- 重复表头：商品类表头
            WHEN row_text_raw RLIKE '商品名称'
             AND row_text_raw RLIKE '划线价'
             AND row_text_raw RLIKE '售价'
             AND row_text_raw RLIKE '使用规则'
            THEN 1

            -- 重复表头：套餐类表头
            WHEN row_text_raw RLIKE '套餐名称'
             AND row_text_raw RLIKE '划线价'
             AND row_text_raw RLIKE '售价'
             AND row_text_raw RLIKE '使用规则'
            THEN 1

            -- 重复表头：单品类表头
            WHEN row_text_raw RLIKE '单品名称'
             AND row_text_raw RLIKE '划线价'
             AND row_text_raw RLIKE '售价'
             AND row_text_raw RLIKE '使用规则'
            THEN 1

            -- 普通表头：命中多个表头关键词才认为是表头，避免商品名误伤
            WHEN
                (
                    CASE WHEN row_text_raw RLIKE '日期' THEN 1 ELSE 0 END
                  + CASE WHEN row_text_raw RLIKE '时段' THEN 1 ELSE 0 END
                  + CASE WHEN row_text_raw RLIKE '适用人数' THEN 1 ELSE 0 END
                  + CASE WHEN row_text_raw RLIKE '适用人群' THEN 1 ELSE 0 END
                  + CASE WHEN row_text_raw RLIKE '适用门店' THEN 1 ELSE 0 END
                  + CASE WHEN row_text_raw RLIKE '售卖渠道' THEN 1 ELSE 0 END
                  + CASE WHEN row_text_raw RLIKE '套餐名称|商品名称|单品名称|产品名称|菜品名称' THEN 1 ELSE 0 END
                  + CASE WHEN row_text_raw RLIKE '划线价' THEN 1 ELSE 0 END
                  + CASE WHEN row_text_raw RLIKE '售价' THEN 1 ELSE 0 END
                  + CASE WHEN row_text_raw RLIKE '券面折扣率|折扣' THEN 1 ELSE 0 END
                  + CASE WHEN row_text_raw RLIKE '使用规则' THEN 1 ELSE 0 END
                  + CASE WHEN row_text_raw RLIKE '售卖开始|开始售卖|售卖时间|开始预售时间' THEN 1 ELSE 0 END
                  + CASE WHEN row_text_raw RLIKE '售卖结束|结束售卖' THEN 1 ELSE 0 END
                  + CASE WHEN row_text_raw RLIKE '核销时间|核销有效期' THEN 1 ELSE 0 END
                  + CASE WHEN row_text_raw RLIKE '售卖平台|平台' THEN 1 ELSE 0 END
                ) >= 3
            THEN 1

            ELSE 0
        END AS is_header_row,

        extract_time
    FROM row_base
),

row_final AS (
    SELECT
        wiki_token,
        obj_type,
        document_id,
        document_title,

        table_block_id,
        source_type,

        sheet_token,
        spreadsheet_token,
        sheet_id,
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
        col_13,
        col_14,
        col_15,
        col_16,
        col_17,
        col_18,
        col_19,

        row_text,
        row_text_raw,

        is_blank_row,
        is_header_row,

        CASE
            WHEN is_blank_row = 0 AND is_header_row = 0 THEN 1
            ELSE 0
        END AS is_data_row,

        extract_time
    FROM row_flag
)

INSERT OVERWRITE TABLE argo_2_dev.dwd_feishu_doc_table_row_wide PARTITION (ds='${bizdate}')

SELECT
    wiki_token,
    obj_type,
    document_id,
    document_title,
    table_block_id,
    source_type,
    sheet_token,
    spreadsheet_token,
    sheet_id,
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
    col_13,
    col_14,
    col_15,
    col_16,
    col_17,
    col_18,
    col_19,
    CASE
        WHEN is_blank_row = 1 THEN ''
        ELSE row_text
    END AS row_text,
    row_text_raw,
    is_blank_row,
    is_header_row,
    is_data_row,

    extract_time
FROM row_final;










