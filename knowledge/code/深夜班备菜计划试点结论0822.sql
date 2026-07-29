WITH tb AS ( --整份名称和销量切换成半份
        SELECT a.store_code
              ,a.store_name
              ,a.dish_type_parent_name
              ,a.dish_type_children_name              
              ,a.dish_code
              ,a.dish_unicode
              ,a.dish_name
              ,IF(a.standard_name = '整份','半份',a.standard_name) AS standard_name
              ,a.data_time
              ,a.ds
              ,IF(a.standard_name = '整份',a.qty*2,qty) AS qty
              ,IF(a.standard_name = '整份',a.re_qty*2,qty) AS re_qty
            FROM alg_prd.ads_dish_night_plan_di AS a 
            WHERE a.ds > 0
              AND a.store_code IN ('102080','100704')
              AND a.standard_name = '整份'
)
,le AS (
SELECT a.ds
    ,a.store_code
    ,a.store_name
    ,a.dish_type_parent_name
    ,a.dish_type_children_name              
    ,a.dish_code
    ,a.dish_unicode
    ,a.dish_name
    ,a.standard_name
    ,a.data_time
    ,IF(NVL(a.qty,0) + NVL(tb.qty,0) > 0 AND NVL(a.qty,0) + NVL(tb.qty,0) < 1,1,ROUND(NVL(a.qty,0) + NVL(tb.qty,0),0)) AS qty
    ,NVL(a.re_qty,0) + NVL(tb.re_qty,0) AS rel_qty
    FROM alg_prd.ads_dish_night_plan_di AS a
    LEFT JOIN tb
            ON a.store_code = tb.store_code
            AND a.dish_code = tb.dish_code
            AND a.standard_name = tb.standard_name
            AND a.ds = tb.ds
    WHERE a.standard_name <> '整份'
        AND (
        (a.ds >= 20240813
        AND a.ds <= 20240820
        AND a.store_code = '102080'
        AND a.dish_code IN ('03010013','09040492','09010311','09030119','09040049',
                            '09040051','09030481','09040197','09040432','10010025',
                            '10020069','10020073','10030307','90002079','70002045',
                            '03010025','70002898','90000578','90002246','90003728',
                            '90004029')
                            )
        OR (a.ds >= 20240725
        AND a.ds <= 20240820
        AND a.store_code = '100704'
                AND a.dish_code IN ('10010337','10020031'
                                ,'10030155','90000100','90000578'
                                ,'70000277','70002338','90003698','10020051','10020053'
                                ,'10020560','10030312','70000950','90003966','90003728'
                                ,'90003543','09010311','09020448','09060089','09040069','09060100'))
                            )

)
SELECT store_code
    ,store_name
    ,dish_type_parent_name
    ,dish_type_children_name              
    ,dish_code
    ,dish_unicode
    ,MAX(dish_name)
    ,standard_name
    ,COUNT(1) AS "数据量"
    ,SUM(IF(ABS(NVL(qty,0) - NVL(rel_qty,0)) <= 5,1,0)) AS "一致（5）"
    ,SUM(IF(NVL(qty,0) - NVL(rel_qty,0) > 5,1,0)) AS "过多（5）"
    ,SUM(IF(NVL(rel_qty,0) - NVL(qty,0) > 5,1,0)) AS "过少（5）"
    ,SUM(IF(ABS(NVL(qty,0) - NVL(rel_qty,0)) <= 10,1,0)) AS "一致（10）"
    ,SUM(IF(NVL(qty,0) - NVL(rel_qty,0) > 10,1,0)) AS "过多（10）"
    ,SUM(IF(NVL(rel_qty,0) - NVL(qty,0) > 10,1,0)) AS "过少（10）"
FROM le
GROUP BY store_code
    ,store_name
    ,dish_type_parent_name
    ,dish_type_children_name              
    ,dish_code
    ,dish_unicode
    ,standard_name
;