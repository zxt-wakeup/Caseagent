
drop table if  EXISTS alg_prd_dev.package_start_hood_0401;
CREATE table if not EXISTS alg_prd_dev.package_start_hood_0401 as
WITH table1 AS (
    SELECT
        store_code,
        store_name,
        ROUND(COUNT(1) / 100, 2) AS pos_cnt_ratio
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= 20260315
      AND ds <= 20260330
      AND account_money > 0
    GROUP BY store_code, store_name
),

tmp1 AS (
    SELECT '保定一店,北京八十八店,北京二十二店,北京九十一店,北京六十一店,北京七十二店,北京十七店,北京四十五店,北京五十八店,北京五十三店,北京新八店,北京一百店,常熟五店,成都八店,成都三十四店,成都十店,成都十三店,东莞十四店,佛山一店,福州十一店,广州三店,广州三十店,广州新十三店,广州五店,广州五十七店,贵阳四店,哈尔滨三店,哈尔滨一店,杭州二十五店,杭州三十九店,杭州一店,合肥九店,合肥新十三店,济南六店,济南十店,济南十七店,开封三店,昆明七店,兰州九店,乐山二店,临沂五店,南昌五店,南京三十七店,南京二十一店,南京六店,南宁六店,宁波四店,攀枝花二店,迁安一店,青岛四店,清远一店,泉州二店,厦门十六店,上海二十四店,上海二十一店,上海九十八店,上海九十店,上海九十七店,上海七十店,上海十二店,上海四十二店,上海一百一十二店,深圳二十六店,深圳六十二店,深圳三十六店,沈阳新一店,石家庄四店,苏州三店,太原二店,天津二十店,天津三店,天津三十九店,天津三十五店,芜湖二店,武汉二店,武汉二十八店,武汉二十六店,武汉二十五店,武汉六十店,武汉三十六店,武汉三十四店,武汉十二店,武汉十七店,武汉四店,武汉四十八店,武汉五店,武汉五十一店,西安二十七店,西安四十七店,西安五十八店,西安五十九店,西安五十三店,徐州四店,烟台新一店,扬州四店,玉溪一店,张家港一店,长春新四店,长沙八店,长沙二十八店,长沙三十三店,长沙五店,长沙一店,郑州三十二店,郑州十八店,重庆六店,重庆四店,重庆一店,北京新三十五店,沈阳十二店,怀化二店,深圳新十三店,厦门四店' AS store_str
),

table2 AS (
    SELECT store_name
    FROM tmp1
    LATERAL VIEW EXPLODE(SPLIT(store_str, ',')) t AS store_name
),

tmp2 AS (
    SELECT '北京三十九店,广州一店,上海一店,武汉七店,杭州四十五店' AS store_str
),

table3 AS (
    SELECT store_name
    FROM tmp2
    LATERAL VIEW EXPLODE(SPLIT(store_str, ',')) t AS store_name
),

end_rate AS (
    SELECT
        a.store_code,
        a.store_name,
        a.pos_cnt_ratio,
        CASE
            WHEN b.store_name IS NOT NULL THEN 1.1
            WHEN c.store_name IS NOT NULL THEN 3.7
            ELSE 1
        END AS rate
    FROM table1 a
    LEFT JOIN table2 b
        ON a.store_name = b.store_name
    LEFT JOIN table3 c
        ON a.store_name = c.store_name
),

end_rate1 AS (
    SELECT
        1 AS tag,
        store_code,
        store_name,
        pos_cnt_ratio,
        rate,
        pos_cnt_ratio * rate AS end_rate
    FROM end_rate
),

total_rate AS (
    SELECT
        1 AS tag,
        SUM(end_rate) AS sum_end_rate
    FROM end_rate1
),

forecast_data AS (
    SELECT 1 AS tag, 20260402 AS ds, 116188.00 AS forecast_qty UNION ALL
    SELECT 1 AS tag, 20260403 AS ds, 115710.50 AS forecast_qty UNION ALL
    SELECT 1 AS tag, 20260404 AS ds, 113807.00 AS forecast_qty UNION ALL
    SELECT 1 AS tag, 20260405 AS ds, 109256.00 AS forecast_qty UNION ALL
    SELECT 1 AS tag, 20260406 AS ds, 102676.00 AS forecast_qty UNION ALL
    SELECT 1 AS tag, 20260407 AS ds, 98434.33 AS forecast_qty UNION ALL
    SELECT 1 AS tag, 20260408 AS ds, 92791.67 AS forecast_qty UNION ALL
    SELECT 1 AS tag, 20260409 AS ds, 80474.33 AS forecast_qty UNION ALL
    SELECT 1 AS tag, 20260410 AS ds, 68722.33 AS forecast_qty UNION ALL
    SELECT 1 AS tag, 20260411 AS ds, 60781.00 AS forecast_qty UNION ALL
    SELECT 1 AS tag, 20260412 AS ds, 62488.33 AS forecast_qty UNION ALL
    SELECT 1 AS tag, 20260413 AS ds, 61538.67 AS forecast_qty UNION ALL
    SELECT 1 AS tag, 20260414 AS ds, 58844.33 AS forecast_qty UNION ALL
    SELECT 1 AS tag, 20260415 AS ds, 56957.00 AS forecast_qty
)
,
table22 as (
SELECT
    f.ds,
    e.store_code,
    e.store_name,
    e.pos_cnt_ratio,
    e.rate,
    e.end_rate,
    t.sum_end_rate,
    f.forecast_qty,
    ROUND(f.forecast_qty * e.end_rate / t.sum_end_rate, 2) AS alloc_qty,
    1000001329 as package_dish_code
FROM forecast_data f
JOIN end_rate1 e
    ON f.tag = e.tag
JOIN total_rate t
    ON f.tag = t.tag
ORDER BY f.ds, alloc_qty DESC),
pack_dish as( -- 获取第五人格各个菜
  SELECT
  package_dish_code,dish_unicode,dish_name,SUM(real_qty) as sum_qty,1 as flag
 FROM alg_prd.dwd_pg_regularly_task_di
    where ds > '20260325' and package_dish_code='1000001329'
    and package_dish_name like "%第五人格%"
     GROUP BY package_dish_code,dish_unicode,dish_name)
,pk_ct as(select sum_qty as sum_qty1, 1 as flag from pack_dish where dish_unicode='33510'),
ratio_get as (
SELECT package_dish_code,dish_unicode,dish_name,sum_qty,b.sum_qty1,sum_qty/b.sum_qty1 as ratio, 1 as flag from pack_dish a 
    left join pk_ct b on a.flag=b.flag)
SELECT store_code,store_name,a.ds as forecast_date,a.package_dish_code,b.dish_unicode,b.dish_name,alloc_qty,alloc_qty*b.ratio as dish_qty,pos_cnt_ratio,rate,end_rate,sum_end_rate,forecast_qty,b.ratio
 FROM table22 a
left join ratio_get b on a.package_dish_code = b.package_dish_code
where store_name not in (
    '北京新四店',
    '深圳四十六店',
    '上海四十六店',
    '乌鲁木齐一店',
    '仙居一店',
    '南宁二店',
    '南昌十一店',
    '厦门三店',
    '吉安一店',
    '吉安二店',
    '哈尔滨二店',
    '大冶一店',
    '崇州一店',
    '广州三十二店',
    '招远一店',
    '杭州二十六店',
    '杭州十九店',
    '杭州四十二店',
    '武安一店',
    '武汉六十一店',
    '武汉四十四店',
    '沧州一店',
    '深圳六十八店',
    '社区店北京一店',
    '福州六店',
    '贵阳七店',
    '贵阳五店',
    '赣州二店',
    '通辽一店',
    '郑州五十店',
    '霍邱一店'
)
;

----
SELECT * from alg_prd_dev.package_start_hood_0401;
SELECT COUNT(1) from alg_prd_dev.package_start_hood_0401;


---
SELECT store_code,package_dish_code,dish_unicode from alg_prd_dev.package_start_hood_0401;
--
drop table if EXISTS alg_prd_dev.package_start_hood_package_sale_0401;
CREATE table if not EXISTS alg_prd_dev.package_start_hood_package_sale_0401 as
WITH table1 AS (
    SELECT
        store_code,
        store_name,
        ROUND(COUNT(1) / 100, 2) AS pos_cnt_ratio
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= 20260315
      AND ds <= 20260330
      AND account_money > 0
    GROUP BY store_code, store_name
),

tmp1 AS (
    SELECT '保定一店,北京八十八店,北京二十二店,北京九十一店,北京六十一店,北京七十二店,北京十七店,北京四十五店,北京五十八店,北京五十三店,北京新八店,北京一百店,常熟五店,成都八店,成都三十四店,成都十店,成都十三店,东莞十四店,佛山一店,福州十一店,广州三店,广州三十店,广州新十三店,广州五店,广州五十七店,贵阳四店,哈尔滨三店,哈尔滨一店,杭州二十五店,杭州三十九店,杭州一店,合肥九店,合肥新十三店,济南六店,济南十店,济南十七店,开封三店,昆明七店,兰州九店,乐山二店,临沂五店,南昌五店,南京三十七店,南京二十一店,南京六店,南宁六店,宁波四店,攀枝花二店,迁安一店,青岛四店,清远一店,泉州二店,厦门十六店,上海二十四店,上海二十一店,上海九十八店,上海九十店,上海九十七店,上海七十店,上海十二店,上海四十二店,上海一百一十二店,深圳二十六店,深圳六十二店,深圳三十六店,沈阳新一店,石家庄四店,苏州三店,太原二店,天津二十店,天津三店,天津三十九店,天津三十五店,芜湖二店,武汉二店,武汉二十八店,武汉二十六店,武汉二十五店,武汉六十店,武汉三十六店,武汉三十四店,武汉十二店,武汉十七店,武汉四店,武汉四十八店,武汉五店,武汉五十一店,西安二十七店,西安四十七店,西安五十八店,西安五十九店,西安五十三店,徐州四店,烟台新一店,扬州四店,玉溪一店,张家港一店,长春新四店,长沙八店,长沙二十八店,长沙三十三店,长沙五店,长沙一店,郑州三十二店,郑州十八店,重庆六店,重庆四店,重庆一店,北京新三十五店,沈阳十二店,怀化二店,深圳新十三店,厦门四店' AS store_str
),

table2 AS (
    SELECT store_name
    FROM tmp1
    LATERAL VIEW EXPLODE(SPLIT(store_str, ',')) t AS store_name
),

tmp2 AS (
    SELECT '北京三十九店,广州一店,上海一店,武汉七店,杭州四十五店' AS store_str
),

table3 AS (
    SELECT store_name
    FROM tmp2
    LATERAL VIEW EXPLODE(SPLIT(store_str, ',')) t AS store_name
),

end_rate AS (
    SELECT
        a.store_code,
        a.store_name,
        a.pos_cnt_ratio,
        CASE
            WHEN b.store_name IS NOT NULL THEN 1.1
            WHEN c.store_name IS NOT NULL THEN 3.0
            ELSE 1
        END AS rate
    FROM table1 a
    LEFT JOIN table2 b
        ON a.store_name = b.store_name
    LEFT JOIN table3 c
        ON a.store_name = c.store_name
),

end_rate1 AS (
    SELECT
        1 AS tag,
        store_code,
        store_name,
        pos_cnt_ratio,
        rate,
        pos_cnt_ratio * rate AS end_rate
    FROM end_rate
),

total_rate AS (
    SELECT
        1 AS tag,
        SUM(end_rate) AS sum_end_rate
    FROM end_rate1
),

forecast_data AS (
    SELECT 1 AS tag, 20260402 AS ds, 116188.00 AS forecast_qty UNION ALL
    SELECT 1 AS tag, 20260403 AS ds, 115710.50 AS forecast_qty UNION ALL
    SELECT 1 AS tag, 20260404 AS ds, 113807.00 AS forecast_qty UNION ALL
    SELECT 1 AS tag, 20260405 AS ds, 109256.00 AS forecast_qty UNION ALL
    SELECT 1 AS tag, 20260406 AS ds, 102676.00 AS forecast_qty UNION ALL
    SELECT 1 AS tag, 20260407 AS ds, 98434.33 AS forecast_qty UNION ALL
    SELECT 1 AS tag, 20260408 AS ds, 92791.67 AS forecast_qty UNION ALL
    SELECT 1 AS tag, 20260409 AS ds, 80474.33 AS forecast_qty UNION ALL
    SELECT 1 AS tag, 20260410 AS ds, 68722.33 AS forecast_qty UNION ALL
    SELECT 1 AS tag, 20260411 AS ds, 60781.00 AS forecast_qty UNION ALL
    SELECT 1 AS tag, 20260412 AS ds, 62488.33 AS forecast_qty UNION ALL
    SELECT 1 AS tag, 20260413 AS ds, 61538.67 AS forecast_qty UNION ALL
    SELECT 1 AS tag, 20260414 AS ds, 58844.33 AS forecast_qty UNION ALL
    SELECT 1 AS tag, 20260415 AS ds, 56957.00 AS forecast_qty
)
,
table22 as (
SELECT
    f.ds,
    e.store_code,
    e.store_name,
    e.pos_cnt_ratio,
    e.rate,
    e.end_rate,
    t.sum_end_rate,
    f.forecast_qty,
    ROUND(f.forecast_qty * e.end_rate / t.sum_end_rate, 2) AS alloc_qty,
    1000001329 as package_dish_code
FROM forecast_data f
JOIN end_rate1 e
    ON f.tag = e.tag
JOIN total_rate t
    ON f.tag = t.tag
ORDER BY f.ds, alloc_qty DESC)
SELECT store_code,store_name,ds,alloc_qty,rate,package_dish_code FROM table22
where store_name not in (
    '北京新四店',
    '深圳四十六店',
    '上海四十六店',
    '乌鲁木齐一店',
    '仙居一店',
    '南宁二店',
    '南昌十一店',
    '厦门三店',
    '吉安一店',
    '吉安二店',
    '哈尔滨二店',
    '大冶一店',
    '崇州一店',
    '广州三十二店',
    '招远一店',
    '杭州二十六店',
    '杭州十九店',
    '杭州四十二店',
    '武安一店',
    '武汉六十一店',
    '武汉四十四店',
    '沧州一店',
    '深圳六十八店',
    '社区店北京一店',
    '福州六店',
    '贵阳七店',
    '贵阳五店',
    '赣州二店',
    '通辽一店',
    '郑州五十店',
    '霍邱一店'
);


---
select * from package_start_hood_package_sale_0401;


---
SELECT
  store_code
 FROM alg_prd.dwd_forecast_dish_package_model_new_hzy_revise_di
 WHERE ds = '20260401' GROUP BY store_code;

 ---
     SELECT
        store_old_code,
        store_old_name,
        store_new_code,
        store_new_name
    FROM udi.manual_feishu_jm_store_mapping;