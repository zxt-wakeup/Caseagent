--odps sql 
--********************************************************************--
--创建时间:2023-06-19 16:00:57
--创建者:李越-数据组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
SELECT
ds,store_code
FROM
cmdm.dim_pub_store_basic
WHERE
ds >= '20220812' AND ds <= '20220815';

SELECT
    store_code
    ,time_region
    ,store_table_cou
    FROM
    (
        SELECT
        a.store_code
        ,b.time_region
        ,REGEXP_REPLACE(
        CONCAT_WS(
        ',',
        SORT_ARRAY(
            COLLECT_LIST(CONCAT_WS(':', a.ds, NVL(b.real_qty,'0')))
        )
        ),
        '\\d{8}:',
        ''
        ) AS store_table_cou
        ,SUM(NVL(b.real_qty,'0')) sum_tab
    FROM
        (SELECT
            ds,store_code
        FROM
            cmdm.dim_pub_store_basic
        WHERE
            ds >= '${ds_begin}' AND ds <= '${ds_end}'
        ) a
    LEFT JOIN
        (SELECT
            ds
            ,store_code
            ,if(time_region!="22:00-(次)07:59","day","night") AS time_region
            ,SUM(real_qty) AS real_qty
        FROM
            alg_prd.ods_forecast_table_basedata_fix_di a
        WHERE
            ds >= '${ds_begin}' AND ds <= '${ds_end}'
        GROUP BY
            ds
            ,store_code
            ,if(time_region!="22:00-(次)07:59","day","night")
        ) b
    ON a.ds = b.ds
    AND a.store_code = b.store_code
    GROUP BY
        a.store_code
        ,b.time_region
    ) tab
WHERE
    tab.sum_tab > 0