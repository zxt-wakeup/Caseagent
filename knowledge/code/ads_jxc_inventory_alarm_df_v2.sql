--@exclude_input=alg_prd.src_jxc_scm_open_goods_shop_material_df
--@exclude_input=alg_prd.ads_jxc_scm_open_new_cycle_configuration_df
--@exclude_input=alg_prd.inventory
--@exclude_input=alg_prd.tb
--@exclude_input=alg_prd.tb2
--@exclude_input=alg_prd.pd
--@exclude_input=alg_prd.ads_jxc_material_grading_df
--@exclude_input=udi.src_chain_scm_inventory_count_details_time11_df
--@exclude_input=alg_prd.ods_jxc_inventory_whitelist_df
--@exclude_input=cmdm.dim_pub_store_basic
--@exclude_input=alg_prd.src_scm_white_list_common_configuration_shop_df
--@exclude_input=alg_prd.src_jxc_scm_open_goods_shop_material_df
--@exclude_input=alg_prd.src_jxc_scm_open_goods_shop_category_df
--@exclude_input=alg_prd.src_jxc_scm_material_category_rel_df
--@exclude_input=alg_prd.src_jxc_scm_material_unit_conversion_df
--@exclude_input=alg_prd.src_jxc_scm_unit_df

--odps sql 
--********************************************************************--
--创建时间:2023-10-08 15:03:12
--创建者:孙文润 
--所属主题：(进销存)
--功能说明：（盘点报警提醒）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
----试点门店
WITH 
st_mat AS (SELECT x.pos_store_id AS shop_id,-----开货配置店物料
                x.shop_name,
                x.material_code,
                z.material_name
                FROM
                    (
                    ---单独配置物料
                    SELECT
                        a.shop_id AS pos_store_id,
                        a.shop_name,
                        a.material_code
                    FROM
                        alg_prd.src_jxc_scm_open_goods_shop_material_df a
                    WHERE
                        a.deleted = 0 
                        AND a.ds = MAX_PT('alg_prd.src_jxc_scm_open_goods_shop_material_df')
                    UNION
                    ----配置物料分类
                    SELECT
                        c.shop_id,
                        c.shop_name,
                        d.material_code
                    FROM
                        alg_prd.src_jxc_scm_open_goods_shop_category_df c
                        INNER JOIN alg_prd.src_jxc_scm_material_category_rel_df d 
                                ON c.category_id = d.category_id 
                            AND d.ds = MAX_PT('alg_prd.src_jxc_scm_material_category_rel_df')
                    WHERE c.deleted = 0 
                        AND c.type = 0 
                        AND c.ds = MAX_PT('alg_prd.src_jxc_scm_open_goods_shop_category_df')
                    ) X
                    --INNER JOIN ( SELECT * FROM alg_prd.ads_jxc_scm_open_new_cycle_configuration_df
                    --                    WHERE ds = MAX_PT('alg_prd.ads_jxc_scm_open_new_cycle_configuration_df')
                    --            ) q ON x.pos_store_id = q.pos_store_id 
                    --AND x.material_code = q.material_code
                    LEFT JOIN alg_prd.src_jxc_scm_material_unit_conversion_df z
                            ON x.material_code = z.material_code
                        AND z.ds = MAX_PT('alg_prd.src_jxc_scm_material_unit_conversion_df')
                    LEFT JOIN alg_prd.src_jxc_scm_unit_df w 
                            ON z.material_base_unit_code = w.unit_code 
                        AND w.ds = MAX_PT('alg_prd.src_jxc_scm_unit_df')
                WHERE
                    NOT EXISTS (
                            SELECT
                                1 
                            FROM
                                alg_prd.src_jxc_scm_open_goods_shop_material_df y
                            WHERE
                                x.pos_store_id = y.shop_id 
                                AND x.material_code = y.material_code 
                                AND y.black_list_status = 1 
                                AND y.deleted = 0 
                                AND y.ds = MAX_PT('alg_prd.src_jxc_scm_open_goods_shop_material_df')
                                ) 
                GROUP BY
                    x.pos_store_id,
                    x.shop_name,
                    x.material_code,
                    z.material_name
)
,tb AS (SELECT receive_bill_id,material_id --未收货
            ,MAX(NVL(receive_time,'9999-01-01 00:00:00')) AS receive_time
	from udi.src_chain_scm_receive_bill_detail_time11_df --收货单明细
    WHERE ds = '${bizdate}'
        --AND receive_time IS NULL
        --AND receive_bill_id = '1726642210845945856'
        AND ((open_bill_status!="cancel" and consignment_order_id is null) or (consignment_order_item_status!="CANCEL" and consignment_order_id is not null ))
	group by receive_bill_id,material_id
)
,tb2 AS (   
        SELECT   info.store_code --门店编码
                    ,info.store_name  --门店名称
                    ,detail.material_id --物料编码 
                    ,MAX(NVL(receiving_time,'9999-01-01 00:00:00')) AS receive_time
            FROM tb AS detail --获取最大收货时间
            JOIN(
                select * 
                from udi.src_chain_scm_receive_bill_time11_df 
                WHERE ds = '${bizdate}'
                AND REPLACE(SUBSTR(receive_date,1,10),'-','') = '${bizdate}'
            )main 
            ON main.receive_bill_id = detail.receive_bill_id 
            LEFT OUTER JOIN(
                SELECT pos_store_id -- pos门店
                    ,store_code --门店编码
                    ,store_name  --门店名称
                FROM cmdm.dim_pub_store_basic
                WHERE ds = '${bizdate}'
            )info
            ON main.shop_id = info.pos_store_id
            GROUP BY info.store_code --门店编码
                    ,info.store_name  --门店名称
                    ,detail.material_id --物料编码 
)
,inventory AS (-- 计算门店提交的盘点物料全集
                SELECT shop_id -- pos门店id
                        ,MIN(inventory_date) AS inventory_date_early -- 盘点最早开始时间
                        ,MAX(inventory_date) AS inventory_date_last -- 盘点最晚开始时间
                        ,material_code -- 当日盘点物料
                FROM udi.src_chain_scm_inventory_count_details_time11_df AS a--获取当日盘点物料
                WHERE ds = '${bizdate}'
                    --AND shop_name = '北京七十五店'
                    AND REPLACE(SUBSTR(inventory_date,1,10),'-','') = TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),1,'dd'),'yyyymmdd')
                GROUP BY shop_id,material_code)
,pd AS (
    SELECT TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),1,'dd'),'yyyymmdd') AS adb_time -- 业务日期
              ,main.store_name -- 门店名称
              ,main.store_code -- 门店编码
              ,main.manager_fmy_name -- 家族长
              ,main.manager_region_name -- 大区经理
              ,bmd.own_category_name --盘点物料分类
              ,bmd.material_code --盘点物料
              ,bmd.material_name --盘点物料
              ,inventory.inventory_date_last --最晚盘点时间
              ,CAST(inventory2.sorting_inventory AS DOUBLE) AS sorting_inventory --最晚盘点剩余库存
              ,num.total_less_amonut -- 盘亏差异
              ,num.total_more_amonut -- 盘盈差异
              ,ABS(num.total_less_amonut) + ABS(num.total_more_amonut) AS total_diff -- 盘盈差异
              ,GETDATE() AS etl_time
              ,main.store_status_code -- 门店营业状态
              ,bmd.is_ct AS city_name -- 城市名称
            FROM(
                -- 存储全量门店信息
                SELECT pos_store_id -- pos门店id
                        ,store_code -- 门店名称
                        ,store_name -- 门店编码
                        ,manager_fmy_name -- 管理家族长姓名
                        ,manager_region_name -- 管理大区姓名
                        ,manager_name -- 店经理姓名
                        ,store_status_code -- 营业状态
                        ,city_name -- 城市名称
                FROM cmdm.dim_pub_store_basic 
                WHERE ds = '${bizdate}'
                    AND store_type = '大陆' 
            )main
            JOIN (SELECT b.shop_name AS store_name
                        ,b.city_name AS is_ct
                        ,c.material_code
                        ,b.own_category_name
                        ,MAX(c.material_name) AS material_name
                    FROM alg_prd.src_jxc_scm_stock_task_new_df AS a
                    JOIN alg_prd.src_jxc_scm_stock_task_shop_new_df AS b
                    ON b.ds = '${bizdate}'
                    AND a.task_code = b.task_code
                    AND b.task_status IN ('6','7','11') --6:未开始 7:进行中 11:已超时
                    JOIN alg_prd.ads_jxc_material_grading_df AS c
                    ON b.own_category_id = c.parent_category_id
                    AND c.ds = MAX_PT('alg_prd.ads_jxc_material_grading_df')
                    WHERE a.task_type = '日常盘点'
                    AND a.ds = '${bizdate}'
                    AND REPLACE(SUBSTR(a.task_begin_time,1,10),'-','') = '${today}'
                    AND EXISTS(SELECT 1
                                FROM st_mat
                                WHERE b.shop_id = st_mat.shop_id
                                AND c.material_code = st_mat.material_code
                                )
                    GROUP BY b.shop_name
                        ,b.city_name
                        ,c.material_code
                        ,b.own_category_name
                ) AS bmd
              ON main.store_name = bmd.store_name
            LEFT OUTER JOIN inventory
             ON main.pos_store_id = inventory.shop_id
            AND bmd.material_code = inventory.material_code
            LEFT OUTER JOIN(
                -- 计算门店提交的盘点物料剩余
                SELECT shop_id -- pos门店id
                        ,material_code -- 当日盘点物料
                        ,sorting_inventory
                FROM udi.src_chain_scm_inventory_count_details_time11_df AS aa
                WHERE ds = '${bizdate}'
                    --AND shop_name = '北京四十五店'
                    AND EXISTS(SELECT 1
                                FROM inventory AS bb
                                WHERE aa.shop_id = bb.shop_id
                                  AND aa.material_code = bb.material_code
                                  AND aa.inventory_date = bb.inventory_date_last
                                )
                    --AND shop_id = 'C133541920000000A60000000016E000'
                    AND REPLACE(SUBSTR(inventory_date,1,10),'-','') = TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),1,'dd'),'yyyymmdd')
            )inventory2
             ON main.pos_store_id = inventory2.shop_id
            AND bmd.material_code = inventory2.material_code
            LEFT OUTER JOIN(
                -- 计算门店盘盈盘亏数量总和
                SELECT temp.shop_id,temp.material_code
                        ,ROUND(SUM(CASE 
                                WHEN temp.total_change_amonut < 0 THEN total_change_amonut
                                ELSE 0
                            END),2) AS total_less_amonut -- 盘亏差异
                        ,ROUND(SUM(CASE 
                                WHEN temp.total_change_amonut > 0 THEN total_change_amonut
                                ELSE 0
                            END),2) AS total_more_amonut -- 盘盈差异
                FROM(
                    SELECT shop_id
                            ,material_code
                            ,SUM(CAST(change_amount AS DOUBLE)) AS total_change_amonut -- 总盘亏盘盈(变化量)
                    FROM udi.src_chain_scm_inventory_count_details_time11_df
                    WHERE ds = MAX_PT('udi.src_chain_scm_inventory_count_details_time11_df')
                    --AND shop_name = '北京四十五店'
                        AND REPLACE(SUBSTR(inventory_date,1,10),'-','') = TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),1,'dd'),'yyyymmdd')
                    GROUP BY shop_id
                            ,material_code
                )temp
                GROUP BY temp.shop_id,temp.material_code
            )num 
            ON main.pos_store_id = num.shop_id
            AND bmd.material_code = num.material_code
        WHERE (own_category_name IN ('火锅底料','保鲜','常温','冷冻','果蔬')
            OR (own_category_name = '酒水'
                AND main.store_name IN ('西安二十六店','西安三十八店',
                                        '西安三十三店','西安四十二店','西安二十九店','西安十九店',
                                        '西安二十店','西安三十四店',
                                        '西安十三店','西安十七店','西安二十三店','西安二十七店','西安三十七店',
                                        '西安四十八店','西安五十五店','西安六十店','西安六十四店','宝鸡一店',
                                        '西安二十八店','北京八十二店','北京一百零八店','北京三店',
                                        '北京十七店','北京十九店','北京三十五店','北京五十店','北京五十一店',
                                        '北京五十五店','北京九十三店','北京七十五店','天津六店','天津八店','天津二十四店',
                                        '天津二十八店','天津三十店','唐山二店','天津三店','天津九店','天津十店',
                                        '天津十二店','天津二十店','天津二十五店','天津三十三店','天津三十四店',
                                        '黄骅一店','唐山一店','唐山三店','天津四店','天津五店','天津七店',
                                        '天津十六店','天津十七店','天津十八店','天津二十一店','天津二十六店','天津三十二店',
                                        '天津三十五店',
                                        ----------1205第二批-----------
                                        '秦皇岛一店','天津十九店',
                                        '天津十三店',
                                        '天津二十七店','天津三十一店','武汉三十七店',
                                        ----------0119第三批-----------
                                        '重庆一店','重庆二店','重庆三店','重庆四店','重庆五店','重庆六店','重庆九店'
                                        ,'重庆十店','重庆十一店','重庆二十三店','重庆三十二店',
                                        ---------0410第四批-----------
                                        '杭州八店','杭州二店','杭州二十八店','杭州二十店','杭州二十二店','杭州二十九店'
                                        ,'杭州二十六店','杭州二十七店','杭州二十三店','杭州二十四店','杭州二十五店'
                                        ,'杭州二十一店','杭州九店','杭州六店','杭州七店','杭州三店','杭州三十八店'
                                        ,'杭州三十二店','杭州三十九店','杭州三十七店','杭州三十三店','杭州三十四店'
                                        ,'杭州三十五店','杭州三十一店','杭州十八店','杭州十店','杭州十二店','杭州十九店'
                                        ,'杭州十六店','杭州十七店','杭州十三店','杭州十四店','杭州十五店','杭州十一店'
                                        ,'杭州四店','杭州四十店','杭州四十二店','杭州四十三店','杭州五店'
                                        )
                )
            )
)
INSERT OVERWRITE TABLE alg_prd.ads_jxc_inventory_alarm_df_v2 PARTITION (ds = '${bizdate}')
SELECT pd.adb_time -- 业务日期
      ,pd.store_code -- 门店编码
      ,pd.store_name -- 门店名称
      ,pd.manager_fmy_name -- 家族长
      ,pd.manager_region_name -- 大区经理
      ,pd.own_category_name --盘点物料分类
      ,pd.material_code --盘点物料编码
      ,pd.material_name --盘点物料名称
      ,pd.inventory_date_last --最晚盘点时间
      ,pd.sorting_inventory   --最晚盘点剩余库存
      ,pd.total_less_amonut -- 盘亏差异
      ,pd.total_more_amonut -- 盘盈差异
      ,pd.total_diff -- 盘盈差异
      ,pd.store_status_code -- 门店营业状态
      ,pd.city_name -- 城市名称
      ,IF(tb2.material_id IS NOT NULL,1,0) AS if_case --是否盘点早于收货
      ,CASE 
      WHEN pd.store_name IN ('仙桃一店','十堰一店','食满天十堰品牌一店','咸宁二店','大冶一店','潜水肴天门品牌一店',
                            '孝感一店','孝感二店','宜昌一店','宜昌三店','宜昌二店','恩施一店','武汉一店','武汉七店',
                            '武汉三十二店','武汉三十八店','武汉三十六店','武汉三十四店','食满天武汉品牌一店','武汉九店',
                            '武汉二十三店','武汉二十九店','武汉二十二店','武汉二十五店','武汉二十八店','武汉二十六店',
                            '武汉二店','武汉五十一店','武汉五十二店','武汉五十五店','武汉五店','武汉八店','艺迪武汉品牌一店',
                            '武汉六十二店','武汉六十店','武汉十一店','武汉十七店','武汉十三店','武汉十二店','武汉十五店',
                            '武汉十六店','武汉十店','武汉四十七店','武汉四十三店','武汉四十二店','武汉四十八店',
                            '武汉四十四店','武汉四十店','武汉四店','荆州一店','捞得发荆州品牌一店','荆门一店',
                            '荆门二店','襄阳一店','襄阳二店','襄阳五店','鄂州一店','随州一店','黄冈一店','黄石一店','黄石二店') THEN '谢姐'
      WHEN pd.store_name IN ('临泉一店','亳州一店','亳州二店','六安一店','六安二店','新派合肥品牌一店','合肥七店','合肥三店',
                            '合肥九店','合肥二十一店','合肥二十三店','合肥二十二店','合肥二十五店','艺迪合肥品牌一店',
                            '合肥二十店','合肥二店','合肥十一店','合肥十七店','合肥十二店','儒睿合肥品牌一店','合肥十八店',
                            '合肥十四店','合肥十店','合肥四店','海昇合肥品牌一店','天长一店','太和一店','安庆一店','安庆二店',
                            '宣城一店','宿州一店','宿州二店','庐江一店','淮北一店','淮南一店','滁州一店','滁州二店','肥东一店',
                            '肥西一店','舒城一店','芜湖一店','芜湖三店','芜湖二店','芜湖四店','乐尝蒙城品牌一店','蚌埠一店',
                            '铜陵一店','阜阳一店','阜阳二店','霍邱一店','马鞍山一店','马鞍山二店') THEN '黄哥'
      WHEN pd.store_name IN ('任丘一店','保定一店','保定三店','保定二店','保定五店','保定四店','唐山六店',
                            '固安一店','天津三十七店','天津三十九店','天津三十八店','天津三十六店',
                            '天津二十七店','定州一店','容城一店','廊坊二店','张家口一店','承德一店',
                            '武安一店','金儒沧州品牌一店','涿州一店','燕郊一店','石家庄一店','石家庄七店',
                            '石家庄三店','石家庄二店','石家庄五店','石家庄六店','石家庄十店','石家庄四店',
                            '秦皇岛二店','衡水一店','衡水二店','迁安一店','遵化一店','邢台一店','邢台二店',
                            '邯郸一店','邯郸二店','邯郸五店','黄骅一店') THEN '陈哥'
      WHEN pd.store_name IN ('乐山二店','南充一店','宜宾一店','崇州一店','广元一店','德阳一店','成都一店',
                            '成都三十三店','成都三十九店','成都三十六店','成都三十四店','成都三店',
                            '成都九店','成都二十七店','成都二十三店','成都二十九店','成都二十八店',
                            '成都二十八店子店','成都二十四店','成都二十店','成都八店','成都十七店',
                            '成都十三店','成都十九店','成都十二店','成都十五店','成都十八店',
                            '成都十六店','成都十四店','成都十店','成都四店','攀枝花二店','泸州一店',
                            '眉山一店','简阳二店','绵阳一店','绵阳二店','自贡二店','达州一店','遂宁新一店') THEN '王哥'
      WHEN pd.store_name IN ('赤峰一店','吉林一店','吉林二店','哈尔滨一店','哈尔滨七店','哈尔滨三店',
                            '哈尔滨二店','哈尔滨五店','哈尔滨八店','哈尔滨四店','大庆一店','延吉一店',
                            '松原一店','牡丹江一店','齐齐哈尔一店','乌海一店','包头一店','呼和浩特一店',
                            '呼和浩特二店','呼和浩特四店','巴彦淖尔一店','鄂尔多斯一店','鄂尔多斯二店',
                            '丹东一店','四平一店','大连一店','大连三店','大连二店','大连五店','大连六店',
                            '大连四店','沈阳七店','沈阳二店','沈阳五店','沈阳八店','沈阳六店','沈阳十一店',
                            '沈阳十店','沈阳四店','沈阳新一店','盘锦一店','营口一店','通化一店','通辽一店',
                            '锦州一店','长春一店','长春三店','长春二店','长春五店','长春六店','长春新四店','鞍山二店') THEN '邵老师东北内蒙'
      WHEN pd.store_name IN ('东营二店','临沂一店','临沂二店','临沂五店','临沂四店','兰陵一店','寿光一店','德州三店',
                            '德州二店','枣庄二店','泰安一店','泰安二店','济南一店','宸海记济南品牌一店','济南三店',
                            '济南九店','济南五店','济南八店','济南六店','济南十一店','济南十七店','济南十三店',
                            '济南十二店','济南十八店','济南十店','济南四店','济宁一店','济宁三店','济宁二店','济宁五店',
                            '淄博一店','淄博二店','淄博五店','淄博四店','滕州一店','滨州一店','聊城一店','聊城二店',
                            '菏泽一店','菏泽二店','邹城一店','青州一店','威海一店','威海二店','威海四店','平度一店',
                            '招远一店','日照一店','日照二店','潍坊一店','潍坊二店','潍坊五店','烟台三店','烟台二店',
                            '烟台六店','烟台四店','烟台新一店','胶州一店','莒县一店','诸城一店','青岛七店','青岛三店',
                            '青岛二十二店','青岛二店','青岛五店','青岛八店','青岛六店','青岛十一店','青岛十三店',
                            '青岛十五店','青岛十八店','青岛十四店','青岛十店','青岛四店','龙口一店','仙桃一店','十堰一店',
                            '食满天十堰品牌一店','咸宁二店','大冶一店','潜水肴天门品牌一店','孝感一店','孝感二店',
                            '宜昌一店','宜昌三店','宜昌二店','恩施一店','武汉一店','武汉七店','武汉三十二店','武汉三十八店',
                            '武汉三十六店','武汉三十四店','食满天武汉品牌一店','武汉九店','武汉二十三店','武汉二十九店',
                            '武汉二十二店','武汉二十五店','武汉二十八店','武汉二十六店','武汉二店','武汉五十一店',
                            '武汉五十二店','武汉五十五店','武汉五店','武汉三十七店','武汉八店','艺迪武汉品牌一店',
                            '武汉六十二店','武汉六十店','武汉十一店','武汉十七店','武汉十三店','武汉十二店','武汉十五店',
                            '武汉十六店','武汉十店','武汉四十七店','武汉四十三店','武汉四十二店','武汉四十八店',
                            '武汉四十四店','武汉四十店','武汉四店','荆州一店','捞得发荆州品牌一店','荆门一店','荆门二店',
                            '襄阳一店','襄阳二店','襄阳五店','鄂州一店','随州一店','黄冈一店','黄石一店','黄石二店') THEN '杨哥'
      WHEN pd.store_name IN ('三亚一店','三亚三店','三亚二店','三亚四店','儋州一店','海口一店','海口三店','海口九店',
                            '海口二店','海口八店','海口六店','海口四店','南安一店','厦门一店','厦门七店','厦门三店',
                            '厦门九店','厦门二十一店','厦门五店','厦门六店','厦门十一店','厦门十三店','厦门十二店',
                            '厦门十八店','众乐汇厦门品牌一店','厦门十四店','厦门四店','漳州三店','漳州二店','漳浦一店',
                            '龙海一店','揭阳一店','普宁一店','普宁二店','梅州一店','梅州三店','梅州二店','汕头一店',
                            '汕头三店','汕头二店','汕头五店','汕头四店','潮州一店','东莞一店','东莞七店','东莞三店',
                            '东莞九店','东莞二店','东莞六店','东莞十一店','东莞十七店','东莞十五店','东莞十六店',
                            '东莞十四店','东莞四店','河源一店','韶关一店','中山一店','中山七店','中山九店','中山二店',
                            '中山六店','中山四店','清远一店','清远二店','珠海一店','珠海二店','珠海五店','珠海六店',
                            '东莞五店','东莞八店','六番茄东莞品牌一店','东莞十店','惠州一店','惠州七店','惠州三店',
                            '惠州五店','惠州八店','惠州十店','惠州四店','惠州新二店','汕尾一店','盛世耀汕尾品牌一店',
                            '深圳七店','深圳三十一店','深圳三十七店','深圳三十三店','深圳三十九店','深圳三十二店',
                            '深圳三十五店','深圳三十八店','深圳三十六店','深圳三十店','深圳三店','深圳九店',
                            '深圳二十一店','深圳二十七店','深圳二十三店','深圳二十五店','深圳二十八店','深圳二十六店',
                            '深圳二十四店','深圳二十店','深圳五十一店','深圳五十七店','深圳五十三店','深圳五店',
                            '深圳八店','深圳六十二店','深圳六十六店','候万来深圳品牌一店','深圳六店','深圳十七店',
                            '深圳十三店','深圳十九店','深圳十二店','深圳十五店','深圳十八店','深圳十四店',
                            '深圳四十二店','深圳四十六店','深圳四十店','深圳四店','深圳新一店') THEN '张小军v2'
      WHEN pd.store_name IN ('丹阳一店','丹阳二店','南京一店','南京七店','和海南京品牌二店','南京三十三店','和海南京品牌三店',
                            '南京三十五店','南京三十六店','南京三十四店','和海南京品牌一店','南京三店','南京九店','南京二十一店',
                            '南京二十七店','南京二十三店','南京二十九店','南京二十二店','南京二十五店','南京二十八店','南京二十六店',
                            '南京二十四店','南京二十店','南京二店','南京五店','南京八店','南京六店','南京十一店','南京十七店',
                            '南京十三店','和海南京品牌四店','南京十二店','南京十五店','南京十八店','南京十六店','扬中一店','扬州三店',
                            '扬州二店','扬州五店','扬州六店','扬州四店','扬州新一店','溧阳一店','镇江二店','镇江新一店','兴化一店',
                            '泰州一店','泰州三店','泰州二店','会丰泰州品牌一店','宜兴一店','宜兴二店','常州一店','常州七店','常州三店',
                            '常州二店','常州五店','常州八店','常州六店','常州四店','无锡一店','无锡七店','无锡九店','无锡二店',
                            '无锡五店','无锡八店','无锡六店','无锡新三店','江阴一店','江阴三店','江阴二店','泰兴一店','靖江一店',
                            '宝应一店','宿迁一店','客毅文沭阳品牌一店','宿迁二店','宿迁四店','徐州三店','徐州十一店','新沂一店',
                            '泗阳一店','涟水一店','淮安一店','淮安三店','淮安二店','淮安四店','盱眙一店','众乐汇睢宁品牌一店',
                            '邳州一店','高邮一店','丰县一店','徐州一店','徐州九店','徐州五店','徐州四店','沛县新一店') THEN '张哥区'
      WHEN pd.store_name IN ('东台一店','南通七店','南通三店','南通九店','南通二店','南通五店','南通六店','南通四店','启东一店',
                            '启东二店','太仓一店','如东一店','如皋一店','海安一店','海门一店','盐城二店','盐城六店','盐城四店',
                            '常熟一店','常熟三店','常熟二店','常熟四店','张家港一店','张家港三店','张家港二店','昆山一店',
                            '昆山三店','昆山二店','苏州七店','苏州三店','苏州九店','苏州二十二店','苏州二十六店','苏州二十四店',
                            '苏州二店','苏州五店','苏州八店','苏州六店','苏州十一店','苏州十七店','苏州十三店','苏州十九店',
                            '苏州十五店','苏州十六店','苏州十四店','苏州十店','苏州四店','苏州新一店','盐城一店','盐城三店',
                            '盐城八店','盐城十店','连云港一店','连云港三店','连云港二店','连云港五店') THEN '李姐区'
      WHEN pd.store_name IN ('临海一店','乐清一店','仙居一店','仙游一店','南平一店','台州一店','台州二店','台州六店','嘉兴二店',
                            '嘉兴五店','嘉兴四店','嘉善一店','奉化一店','宁德一店','宁波一店','宁波九店','宁波二十一店','宁波八店',
                            '宁波六店','宁波十一店','宁波十二店','宁波十八店','宁波十六店','宁波四店','安吉一店','嵊州二店',
                            '平湖一店','平湖二店','惠安一店','慈溪一店','慈溪二店','新昌一店','晋江一店','晋江二店','晋江四店',
                            '杭州一店','杭州七店','杭州三十一店','杭州三十七店','杭州三十三店','杭州三十九店','杭州三十二店',
                            '杭州三十五店','杭州三十八店','杭州三十四店','杭州三店','杭州九店','杭州二十一店','杭州二十七店',
                            '杭州二十三店','杭州二十九店','杭州二十二店','杭州二十五店','杭州二十八店','杭州二十六店',
                            '杭州二十四店','杭州二十店','杭州二店','杭州五店','杭州八店','杭州六店','杭州十一店','杭州十七店',
                            '杭州十三店','杭州十九店','杭州十二店','杭州十五店','杭州十八店','杭州十六店','杭州十四店',
                            '杭州十店','杭州四十三店','杭州四十二店','杭州四十店','泉州一店','泉州三店','泉州二店','泉州六店',
                            '泉州四店','海宁一店','温岭一店','湖州一店','湖州七店','湖州二店','石狮一店','石狮二店','福州七店',
                            '福州九店','福州二店','福州五店','福州八店','福州六店','福州十七店','福州十二店','福州十六店',
                            '福州十四店','福州十店','福州四店','福州新一店','福清一店','绍兴一店','绍兴三店','绍兴二店',
                            '绍兴五店','绍兴四店','罗源一店','舟山一店','莆田一店','莆田三店','诸暨一店','象山一店',
                            '长兴一店','霞浦一店','杭州四十四店') THEN '郭姐区'
      WHEN pd.store_name IN ('厦门五店','龙海一店','南安一店','厦门二十一店','漳州二店','海口六店','厦门十八店','三亚四店','海口四店','漳州三店',
                            '厦门九店','厦门六店','海口八店','儋州一店','海口九店','厦门十六店','厦门四店','三亚一店','南安一店','厦门十四店',
                            '厦门十三店','海口一店','厦门七店','厦门十四店','厦门十六店','漳州二店','漳州三店','儋州一店','海口二店','海口三店',
                            '厦门五店','厦门七店','三亚四店','厦门十八店','海口九店','海口一店','三亚一店','厦门十一店','厦门十三店','厦门十二店',
                            '漳浦一店','厦门九店','海口八店','厦门十二店','龙海一店','厦门六店','厦门一店','厦门二十一店','厦门四店','三亚四店',
                            '厦门十一店','海口二店','海口三店','海口四店','漳浦一店','三亚一店','海口二店','三亚一店') THEN '张小军区'
      WHEN pd.store_name IN ('苍南一店','永康一店','温州五店','金华三店','义乌三店','温州七店','衢州一店','永嘉一店',
                                   '义乌二店','温州三店','衢州二店','瑞安一店','义乌一店','温州一店','温州八店','平阳一店',
                                   '兰溪一店','温州二店','金华一店') THEN '宝山区'
      WHEN pd.store_name IN ('宜春新一店','萍乡一店','仁怀二店','凯里一店','贵阳一店','贵阳七店','贵阳九店','贵阳二店',
                            '贵阳五店','贵阳八店','贵阳四店','都匀一店','兴义一店','今嗨捞上饶品牌一店','上饶二店','九江一店',
                            '九江二店','南昌一店','南昌七店','南昌三店','南昌九店','南昌二店','南昌五店','南昌八店',
                            '南昌六店','南昌十一店','南昌十店','南昌四店','吉安一店','吉安二店','抚州一店','新余一店',
                            '景德镇一店','赣州一店','赣州二店','鹰潭一店') THEN '王姐区' 
      WHEN pd.store_name IN ('广州三店','佛山一店','佛山七店','佛山三店','佛山九店','佛山二十一店','佛山二十二店','佛山二十店','佛山五店',
                            '佛山八店','佛山十七店','佛山十三店','佛山十九店','佛山十五店','佛山十八店','佛山四店','四会一店','广州一店',
                            '广州七店','广州三十七店','广州三十三店','广州三十二店','广州三十五店','广州三十八店','广州三十六店','广州三十店',
                            '广州二十一店','广州二十七店','广州二十九店','广州二十二店','广州二十五店','广州二十八店','广州二十四店',
                            '广州二十店','广州二店','广州五十七店','广州五十三店','广州五十八店','广州五十店','广州八店','广州六十七店',
                            '广州六十八店','广州十一店','广州十七店','广州十三店','广州十九店','广州十二店','广州十五店','广州十八店',
                            '广州十六店','广州十四店','广州十店','广州四十七店','广州四十六店','广州四十四店','广州四店','云浮一店',
                            '台山一店','江门一店','江门三店','江门二店','肇庆一店','肇庆二店','茂名一店','茂名二店','阳江一店','鹤山一店',
                            '吴川一店','廉江一店','湛江一店','湛江二店','湛江四店') THEN '徐姐区' 
      WHEN pd.store_name IN ('北京六十一店','北京五十一店','北京一百店','北京一百零二店','北京一百零五店','北京七十五店','北京三十三店',
                            '北京三十八店','北京三十店','北京三店','北京九十九店','北京九十二店','北京九十五店','北京二十二店',
                            '北京五十五店','北京八十七店','北京八十三店','北京八十九店','北京八十八店','北京八十六店','北京六十三店',
                            '北京六十五店','北京六十六店','北京十一店','北京十九店','北京四十一店','北京四十三店','北京四十五店',
                            '北京二十六店','北京一百三十三店') THEN '邵老师区' 
      WHEN pd.store_name IN ('长沙三十六店','晋城一店','长治一店') THEN '朱姐区' 
      WHEN area IN ('福州区','海南区','南宁区','厦门区') THEN '海南区' 
      WHEN area IN ('兰州区','郑州区') THEN '苗哥区'
      WHEN area IN ('太原区','西安区') THEN '朱姐区' 
      WHEN area IN ('杭州区','宁波区') THEN '杭州区' 
      ELSE area END AS warehouse
FROM pd
LEFT JOIN tb2
       ON pd.store_code = tb2.store_code
      AND pd.material_code = tb2.material_id
      AND tb2.receive_time > pd.inventory_date_last
LEFT JOIN udi.ods_chain_scm_white_shop_list_receive_df AS c
       ON pd.store_name = c.shop_name
      AND c.ds = MAX_PT('udi.ods_chain_scm_white_shop_list_receive_df')
;