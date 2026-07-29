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

CREATE TABLE IF NOT EXISTS dws_feishu_marketing_plan_item_merge_df (
    doc_month              STRING COMMENT '方案月份，yyyymm',
    doc_token              STRING COMMENT '飞书文档token',
    doc_url                STRING COMMENT '飞书文档链接',
    doc_title              STRING COMMENT '文档标题',

    sub_title              STRING COMMENT '二级标题，如套餐及菜品券',

    sale_scene_flag        STRING COMMENT '售卖场景聚合标识，如常规店铺页售卖/直播间等平台活动专区售卖',
    sale_scene_cnt         BIGINT COMMENT '覆盖售卖场景数量',

    source_table_block_ids STRING COMMENT '来源表格block_id集合',
    source_row_indexes     STRING COMMENT '来源表格行号集合',

    date_type              STRING COMMENT '日期类型，如工作日、全周',
    time_period            STRING COMMENT '时段，如午餐、全天',
    people_num_text        STRING COMMENT '适用人数原文',
    people_group           STRING COMMENT '适用人群',
    product_name           STRING COMMENT '商品名称',

    planned_price          DOUBLE COMMENT '划线价',
    sale_price             DOUBLE COMMENT '售价',
    discount_rate_text     STRING COMMENT '券面折扣率',

    use_rule_text          STRING COMMENT '使用规则',
    sale_start_text        STRING COMMENT '售卖开始原文',
    sale_end_text          STRING COMMENT '售卖结束原文',
    verify_valid_text      STRING COMMENT '核销有效期原文',
    sale_platform          STRING COMMENT '售卖平台',

    sale_start_date        STRING COMMENT '售卖开始日期，yyyymmdd',
    sale_end_date          STRING COMMENT '售卖结束日期，yyyymmdd',
    verify_start_date      STRING COMMENT '核销开始日期，yyyymmdd',
    verify_end_date        STRING COMMENT '核销结束日期，yyyymmdd',

    is_package_activity    BIGINT COMMENT '是否套餐类活动，1是0否',
    package_people_num     BIGINT COMMENT '套餐适用人数，2大1小按3人处理',
    is_ip_collab_activity  BIGINT COMMENT '是否IP/联名类活动，1是0否',
    is_gift_activity       BIGINT COMMENT '是否赠品或周边活动，1是0否',

    raw_row_text           STRING COMMENT '原始行文本集合',
    parse_status           STRING COMMENT '解析状态，success/partial/failed',
    parse_msg              STRING COMMENT '解析说明集合',
    update_time            DATETIME COMMENT '更新时间'
)
PARTITIONED BY (ds STRING)
STORED AS ALIORC
TBLPROPERTIES (
    'columnar.nested.type' = 'true',
    'comment' = '飞书营销方案商品/套餐配置合并展示表'
);



INSERT OVERWRITE TABLE argo_2_dev.dws_feishu_marketing_plan_item_merge_df PARTITION (ds='${bizdate}')
SELECT
    doc_month,
    doc_token,
    doc_url,
    doc_title,

    sub_title,

    CONCAT_WS(
        '/',
        SORT_ARRAY(COLLECT_SET(section_title))
    ) AS sale_scene_flag,

    COUNT(DISTINCT section_title) AS sale_scene_cnt,

    MIN(table_index) AS min_table_index,

    CONCAT_WS(
        ',',
        SORT_ARRAY(COLLECT_SET(table_block_id))
    ) AS source_table_block_ids,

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

    CONCAT_WS(
        ' || ',
        SORT_ARRAY(COLLECT_SET(raw_row_text))
    ) AS raw_row_text,

    CASE
        WHEN SUM(CASE WHEN parse_status <> 'success' THEN 1 ELSE 0 END) > 0
        THEN 'partial'
        ELSE 'success'
    END AS parse_status,

    CONCAT_WS(
        '；',
        SORT_ARRAY(COLLECT_SET(parse_msg))
    ) AS parse_msg,

    GETDATE() AS update_time

FROM argo_2_dev.dwd_feishu_marketing_plan_item_df
WHERE ds='${bizdate}'
GROUP BY
    doc_month,
    doc_token,
    doc_url,
    doc_title,

    sub_title,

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
    is_gift_activity;






