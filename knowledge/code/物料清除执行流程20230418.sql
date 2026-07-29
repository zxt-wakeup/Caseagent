-- 需求：根据数据中台从SAP获取最新的门店已扩充且未删除且库存不为0的物料数据，对现有库存表数据做交集，删掉交集范围之外的库存记录（删掉由于旧逻辑不完善多创建的记录）；一次性动作，一次处理之后至少可以维持两年；

-- 操作步骤：
-- 1.进入udi空间，拉取 src_chain_scm_inventory_df,src_caiwu_marc_df,src_caiwu_mard_df ，按照bizdate抽取最新数据
-- 2.设置需要清除门店清单，执行第一段SQL
-- 3.第一段SQL执行完，执行第二段SQL（拼接 update 语句）
-- 4.导出结果给赵洋
***********1**************
drop table uat.c_xiao_dou_20230425;
SELECT COUNT(1) FROM uat.c_xiao_dou_20230425
CREATE TABLE IF NOT EXISTS uat.c_xiao_dou_20230425 LIFECYCLE 3 AS 
WITH tb AS (SELECT b.shop_id,b.sap_code
FROM (SELECT sap_product_code
        ,unit_no
        ,customer_code
    FROM (SELECT sap_product_code
                ,unit_no
                ,customer_code
                ,ROW_NUMBER() OVER(PARTITION BY sap_product_code,unit_no,customer_code ORDER BY order_code) AS rn
            FROM udi.ods_supc_gyl_t_hi_order_item_df
            WHERE ds = '${bizdate}' 
            AND REPLACE(SUBSTR(create_time,1,10),'-','') >= '20230124')
    WHERE rn = 1) AS a
JOIN (    select customer_code
                ,shop_id
                ,sap_code
            FROM udi.ods_chain_scm_customer_product_rel_df 
            WHERE ds = MAX_PT('udi.ods_chain_scm_customer_product_rel_df')
        group by customer_code
                    ,shop_id
                    ,sap_code) AS b 
    ON a.customer_code = b.customer_code
    AND a.sap_product_code = b.sap_code
WHERE  EXISTS(SELECT 1 FROM udi.ods_chain_scm_inventory_df AS c 
                    WHERE b.shop_id = c.shop_id
                      AND b.sap_code = c.material_code
                      AND c.ds = MAX_PT('udi.ods_chain_scm_inventory_df')))
SELECT info2.bukrs -- 公司编码
        ,info.werks -- 工厂代码
        ,t_inventory.material_code AS MATNR -- 物料编码
        ,conn.store_name
        ,(CASE 
            WHEN t_inventory.surplus_available_stock > t_limit2.labst THEN t_limit2.labst
            ELSE t_inventory.surplus_available_stock
         END) AS MENGE_PD -- 库存值
        ,t_inventory.material_unit_code AS MSEHI1 -- 单位code
        ,'${bizdate}' AS pdate -- 盘点日期
        ,GETDATE()
FROM(
    -- 盘点快照
    SELECT shop_id,material_code
            ,(CASE 
                WHEN surplus_available_stock < 0 THEN 0 
                ELSE surplus_available_stock
             END) AS surplus_available_stock -- 剩余可用库存
            ,material_unit_code -- 单位编码
    FROM udi_dev.src_chain_scm_inventory_df 
    WHERE ds = '${bizdate}'
)t_inventory
LEFT OUTER JOIN(
    SELECT sap_store_id AS sap_store_code,pos_store_id,store_name
    FROM cmdm.dim_pub_store_basic_lite 
    WHERE ds = MAX_PT('cmdm.dim_pub_store_basic_lite')
)conn
ON t_inventory.shop_id = conn.pos_store_id
LEFT OUTER JOIN(
    SELECT bwkey,werks
    FROM udi.ods_caiwu_t001w_df
    WHERE ds = MAX_PT('udi.ods_caiwu_t001w_df')
)info 
ON conn.sap_store_code = info.bwkey
LEFT OUTER JOIN(
    SELECT bwkey,bukrs
    FROM udi.ods_caiwu_t001k_df
    WHERE ds = MAX_PT('udi.ods_caiwu_t001k_df')
)info2
ON conn.sap_store_code = info2.bwkey
LEFT OUTER JOIN(
    SELECT werks AS sap_store_code
            ,replace(matnr,'00000000000','') AS material_code
    FROM udi_dev.src_caiwu_marc_df 
    WHERE ds = '${bizdate}'
        AND mandt = '800'
        AND lvorm != 'X'
)t_limit
ON conn.sap_store_code = t_limit.sap_store_code 
    AND t_inventory.material_code = t_limit.material_code
LEFT OUTER JOIN(
    SELECT werks AS sap_store_code
            ,replace(matnr,'00000000000','') AS material_code
            ,labst
    FROM udi_dev.src_caiwu_mard_df 
    WHERE ds = '${bizdate}'
        AND mandt = '800'
        AND labst != 0
)t_limit2
ON conn.sap_store_code = t_limit2.sap_store_code 
    AND t_inventory.material_code = t_limit2.material_code
WHERE conn.store_name IN (
'北京十九店','北京三店','北京十六店','北京七十五店','北京八十七店','北京四十三店','万州一店','北京一百店','北京一百零三店','北京一百零八店','北京一百零四店','北京七十一店','北京七十七店','北京七十三店','北京七十九店','北京七十二店','北京七十五店','北京七十四店','北京七十店','北京三十三店','北京三十九店','北京三十二店','北京三十五店','北京三十八店','北京三十六店','北京三十四店','北京三十店','北京三店','北京九十一店','北京九十三店','北京九十九店','北京九十二店','北京九十八店','北京九十四店','北京九十店','北京二十七店','北京二十三店','北京二十二店','北京二十八店','北京二十六店','北京二十四店','北京二店','北京五十一店','北京五十三店','北京五十九店','北京五十五店','北京五十八店','北京五十六店','北京五十四店','北京五十店','北京八十七店','北京八十三店','北京八十九店','北京八十二店','北京八十八店','北京八十六店','北京八十店','北京六十七店','北京六十三店','北京六十九店','北京六十八店','北京六十六店','北京六店','北京十一店','北京十七店','北京十三店','北京十九店','北京十六店','北京十四店','北京四十一店','北京四十七店','北京四十三店','北京四十五店','北京四十店','北京新八店','北京新四店','哈尔滨九店','永川一店','永州一店','西安四十店','西安三十八店','西安十八店','安康二店','庆阳一店','西安五十四店','西安十九店','咸阳五店','西安三十七店','渭南二店','西安三十四店','西安五十九店','西安四十一店','咸阳四店','渭南三店','渭南一店','西安二十三店','西安三十一店','西安四十三店','平凉一店','临汾一店','西安十四店','西安三十二店','西安五十七店','西安十一店','西安二店','西安六十四店','神木一店','西安二十九店','西安七店','西安六十七店','运城一店','西安十六店','咸阳二店','商洛一店','榆林一店','西安十三店','宝鸡三店','西安新一店','咸阳三店','西安四十八店','西安四十五店','延安一店','西安五十三店','西安六十九店','西安八店','汉中一店','西安五十八店','西安九店','乌海一店','西安六十二店','西安二十六店','咸阳一店','西安六店','西安四十二店','西安十店','铜川一店','固原一店','西安四十九店','西安三十三店','西安二十八店','西安五十二店','宝鸡一店','西安五十一店','西安十五店','西安三十五店','彬州一店','榆林二店','西安四十七店','宝鸡二店','西安二十店','西安四十六店','西安三十六店','西安十二店','西安五十五店','西安二十二店','西安六十店','西安六十五店','西安二十七店','西安十七店','西安二十四店','简阳二店','成都一店','成都二店','成都三店','成都四店','成都八店','成都九店','成都十店','成都十二店','成都十三店','成都十四店','成都十五店','成都十六店','成都十七店','成都十八店','成都十九店','成都二十店','成都二十三店','成都二十四店','成都二十七店','成都二十九店','成都三十三店','成都三十四店','成都三十五店','绵阳一店','绵阳二店','眉山一店','南充一店','自贡一店','自贡二店','德阳一店','广元一店','达州一店','泸州一店','宜宾一店','资阳一店','崇州一店','乐山二店','巴中一店','成都三十六店','成都二十八店','成都三十二店','遂宁一店','成都三十九店','彭州一店','重庆一店','重庆二店','重庆三店','重庆四店','重庆五店','重庆六店','重庆九店','重庆十店','重庆十一店','万州一店','重庆二十三店','重庆三十二店','江津一店','永川一店','银川一店','银川五店','银川四店','银川三店','银川六店','银川二店','西宁一店','西宁二店','武威一店','石嘴山一店','酒泉一店','定西一店','兰州一店','兰州四店','兰州十店','兰州三店','兰州六店','兰州九店','兰州二店','兰州八店','西宁三店','嘉兴一店','绍兴一店','宁波六店','宁波九店','宁波十六店','宁波八店','宁波十一店','宁波三店','宁波二十一店','宁波十二店','宁波一店','象山一店','宁波七店','余姚二店','宁波十八店','杭州八店','义乌三店','金华一店','嘉兴四店','杭州四十二店','绍兴二店','杭州三十二店','乐清一店','杭州四十店','玉环一店','温州二店','东阳一店','杭州十三店','衢州二店','绍兴三店','杭州二十八店','平湖一店','嘉兴五店','衢州一店','杭州二十七店','杭州三十四店','安吉一店','绍兴五店','杭州三店','嘉善一店','杭州二十五店','杭州七店','温州一店','长兴一店','余姚一店','温州五店','杭州二十四店','杭州三十一店','杭州一店','温州三店','宁波四店','义乌二店','杭州三十三店','杭州二十二店','永康一店','平湖二店','杭州十店','杭州二十三店','杭州十八店','临海一店','杭州二十六店','杭州十六店','兰溪一店','金华三店','诸暨一店','杭州五店','慈溪二店','杭州三十五店','绍兴四店','杭州十五店','舟山一店','杭州十四店','杭州四店','杭州十九店','杭州十二店','杭州十七店','杭州六店','杭州九店','平阳一店','杭州四十三店','杭州十一店','杭州三十九店','杭州二十店','杭州三十七店','杭州三十八店','奉化一店','杭州二十一店','温州七店','台州二店','湖州一店','杭州二十九店','海宁一店','义乌一店','永嘉一店','新昌一店','台州六店','慈溪一店','瑞安一店','湖州二店','嵊州二店','温州八店','仙居一店','温岭一店','嘉兴二店','湖州七店','舟山二店','诸暨二店','台州一店','常州二店','常熟一店','常州四店','常州三店','张家港一店','昆山二店','昆山一店','无锡三店','苏州三店','无锡七店','常州六店','江阴三店','苏州十五店','无锡六店','苏州十九店','苏州二店','张家港二店','江阴二店','常州一店','苏州十七店','无锡五店','苏州新一店','苏州五店','苏州十三店','苏州四店','苏州十店','苏州十六店','常熟三店','常州八店','泰兴一店','苏州十四店','张家港三店','苏州七店','苏州九店','苏州十一店','常州七店','苏州二十二店','苏州二十四店','苏州八店','无锡八店','无锡一店','常熟二店','常熟四店','常州五店','无锡二店','无锡九店','江阴一店','宜兴二店','昆山三店','苏州六店','靖江一店','宜兴一店','南通一店','南通三店','泰州一店','南通二店','启东一店','如皋一店','南通五店','泰州三店','泰州二店','盐城三店','南通六店','盐城二店','海门一店','海安一店','南通四店','南通九店','盐城六店','兴化一店','盐城一店','启东二店','盐城四店','南通七店','东台一店','盐城八店','盐城九店','合肥三店','蚌埠一店','合肥四店','合肥七店','合肥二店','合肥五店','合肥一店','合肥十店','合肥二十三店','安庆一店','合肥十一店','合肥十三店','淮南一店','合肥二十二店','合肥十七店','合肥十二店','铜陵一店','合肥十六店','合肥十五店','肥西一店','合肥九店','六安一店','肥东一店','合肥二十一店','合肥十四店','阜阳二店','宿州一店','亳州二店','宿州二店','淮北一店','蒙城一店','太和一店','安庆二店','舒城一店','庐江一店','合肥二十店','亳州一店','临泉一店','阜阳三店','阜阳一店','淮南二店','蚌埠二店','镇江一店','马鞍山一店','芜湖二店','芜湖一店','扬州二店','溧阳一店','南京十二店','丹阳一店','宿迁二店','淮安三店','扬州四店','宿迁一店','镇江二店','扬州六店','淮安二店','扬州五店','南京二十二店','南京二十店','南京二十八店','涟水一店','南京二十五店','宿迁四店','淮安一店','南京十七店','南京二店','扬中一店','南京一店','新沂一店','扬州新一店','南京二十三店','南京二十九店','南京二十一店','南京三店','南京三十店','盱眙一店','扬州三店','高邮一店','南京九店','南京五店','丹阳二店','南京十一店','南京七店','邳州一店','宝应一店','仪征一店','南京三十四店','南京二十六店','南京十六店','南京八店','南京三十二店','南京三十三店','南京十三店','南京十八店','南京二十七店','南京六店','南京二十四店','南京十五店','南京十九店','南京三十五店','扬州十店','淮安四店','马鞍山二店','芜湖三店','天长一店','宣城一店','滁州一店','滁州二店','芜湖四店','宿迁三店','东莞一店','东莞七店','东莞三店','东莞九店','东莞二店','东莞五店','东莞八店','东莞六店','东莞十一店','东莞十二店','东莞十五店','东莞十四店','东莞十店','东莞四店','中山一店','中山七店','中山九店','中山二店','中山六店','中山四店','云浮一店','佛山一店','佛山七店','佛山三店','佛山九店','佛山二十一店','佛山二十二店','佛山二十店','佛山五店','佛山八店','佛山十七店','佛山十三店','佛山十九店','佛山十二店','佛山十五店','佛山十八店','佛山四店','北京一百零二店','北京六十店','台山一店','吉安二店','吴川一店','四会一店','大理二店','天津二十九店','广州一店','广州七店','广州三十七店','广州三十三店','广州三十二店','广州三十五店','广州三十八店','广州三十六店','广州三十店','广州三店','广州九店','广州二十一店','广州二十七店','广州二十九店','广州二十二店','广州二十五店','广州二十八店','广州二十四店','广州二十店','广州二店','广州五十七店','广州五十三店','广州五十八店','广州五十店','广州五店','广州八店','广州六十七店','广州十一店','广州十七店','广州十三店','广州十九店','广州十二店','广州十五店','广州十八店','广州十六店','广州十四店','广州十店','广州四十七店','广州四十六店','广州四十四店','广州四店','廉江一店','惠州一店','惠州七店','惠州三店','惠州二店','惠州五店','惠州八店','惠州四店','揭阳一店','普宁一店','普宁二店','梅州一店','梅州三店','梅州二店','武汉三十一店','武汉二十七店','武汉六店','武汉四十六店','汕头一店','汕头三店','汕头二店','汕头五店','汕头四店','汕尾一店','江门一店','江门三店','江门二店','河源一店','深圳七店','深圳三十一店','深圳三十七店','深圳三十三店','深圳三十九店','深圳三十二店','深圳三十五店','深圳三十八店','深圳三十六店','深圳三十店','深圳三店','深圳九店','深圳二十一店','深圳二十七店','深圳二十三店','深圳二十五店','深圳二十八店','深圳二十六店','深圳二十四店','深圳二十店','深圳五十一店','深圳五十七店','深圳五十三店','深圳五店','深圳八店','深圳六十二店','深圳六十六店','深圳六十四店','深圳六店','深圳十七店','深圳十三店','深圳十九店','深圳十二店','深圳十五店','深圳十八店','深圳十四店','深圳四十二店','深圳四十六店','深圳四十店','深圳四店','深圳新一店','清远一店','清远二店','湛江一店','湛江二店','湛江四店','珠海一店','珠海二店','珠海五店','珠海六店','肇庆一店','茂名一店','茂名二店','莱西一店','鄂尔多斯一店','阳江一店','阳江二店','鹤山一店','三亚一店','三亚三店','三亚二店','三亚四店','上饶二店','九江一店','九江二店','仙游一店','儋州一店','北海一店','北海二店','南宁一店','南宁七店','南宁三店','南宁九店','南宁二店','南宁五店','南宁六店','南宁十三店','南宁十二店','南安一店','南平一店','南昌一店','南昌七店','南昌三店','南昌九店','南昌二店','南昌五店','南昌八店','南昌六店','南昌十一店','南昌十店','南昌四店','厦门一店','厦门七店','厦门三店','厦门九店','厦门二十一店','厦门二十店','厦门五店','厦门六店','厦门十一店','厦门十三店','厦门十二店','厦门十八店','厦门十六店','厦门四店','吉安一店','吕梁一店','大同一店','太原一店','太原二店','太原五店','太原八店','太原六店','太原十一店','太原十二店','太原十店','太原四店','宁德一店','安溪一店','忻州一店','惠安一店','抚州一店','攀枝花一店','攀枝花二店','新余一店','晋中一店','晋城一店','晋江一店','晋江二店','晋江四店','景德镇一店','柳州一店','柳州二店','柳州四店','桂林一店','桂林三店','桂林二店','泉州一店','泉州三店','泉州二店','泉州六店','泉州四店','海口一店','海口三店','海口二店','海口八店','海口四店','漳州三店','漳州二店','漳浦一店','玉林一店','百色一店','石狮一店','石狮二店','福州七店','福州三店','福州九店','福州二店','福州五店','福州八店','福州六店','福州十一店','福州十七店','福州十三店','福州十二店','福州十六店','福州十四店','福州十店','福州四店','福州新一店','福清一店','莆田一店','莆田三店','莆田二店','萍乡一店','西安四十四店','贵港二店','赣州一店','赣州二店','钦州一店','钦州二店','长治一店','防城港一店','霞浦一店','鹰潭一店','龙岩一店','仙桃一店','十堰一店','咸宁一店','大冶一店','天门一店','威海四店','孝感一店','孝感二店','宜昌一店','宜昌二店','恩施一店','武汉一店','武汉七店','武汉三十七店','武汉三十二店','武汉三十八店','武汉三十六店','武汉三十四店','武汉三店','武汉九店','武汉二十三店','武汉二十九店','武汉二十二店','武汉二十五店','武汉二十八店','武汉二十六店','武汉二十四店','武汉五十二店','武汉五十五店','武汉五十店','武汉五店','武汉八店','武汉十一店','武汉十七店','武汉十三店','武汉十九店','武汉十二店','武汉十五店','武汉十六店','武汉十四店','武汉十店','武汉四十七店','武汉四十三店','武汉四十二店','武汉四十八店','武汉四十四店','武汉四十店','武汉四店','荆州一店','荆州三店','荆门一店','襄阳一店','襄阳二店','襄阳四店','鄂州一店','随州一店','黄冈一店','黄石一店','黄石二店','丰县一店','丽江一店','仁怀二店','任丘一店','保定一店','保定三店','保定二店','兴义一店','凯里一店','唐山一店','唐山三店','唐山二店','唐山六店','固安一店','大理一店','天津一店','天津七店','天津三十三店','天津三十二店','天津三十五店','天津三十六店','天津三十四店','天津三十店','天津三店','天津九店','天津二十一店','天津二十七店','天津二十五店','天津二十八店','天津二十六店','天津二十四店','天津二十店','天津五店','天津六店','天津十七店','天津十三店','天津十九店','天津十二店','天津十五店','天津十八店','天津十六店','天津十店','天津四店','太仓一店','娄底一店','定州一店','容城一店','岳阳一店','岳阳二店','常德一店','常德二店','廊坊一店','廊坊二店','张家口一店','张家界一店','徐州一店','徐州三店','徐州九店','徐州五店','徐州四店','承德一店','昆明一店','昆明七店','昆明三店','昆明九店','昆明二店','昆明五店','昆明八店','昆明六店','昆明十一店','昆明十五店','昆明四店','普洱一店','曲靖一店','株洲一店','株洲二店','沧州一店','涿州一店','湘潭一店','湘潭二店','燕郊一店','燕郊二店','燕郊四店','益阳一店','石家庄一店','石家庄七店','石家庄三店','石家庄二店','石家庄五店','石家庄八店','石家庄六店','石家庄十店','石家庄四店','秦皇岛一店','秦皇岛二店','红河一店','衡水一店','衡水二店','衡阳一店','衡阳二店','贵阳一店','贵阳七店','贵阳九店','贵阳二店','贵阳五店','贵阳八店','贵阳十店','贵阳四店','迁安一店','连云港一店','连云港三店','连云港二店','连云港五店','邢台一店','邢台二店','邯郸一店','邯郸二店','邯郸五店','邵阳一店','郴州一店','都匀一店','长沙一店','长沙七店','长沙三十一店','长沙三十三店','长沙三十二店','长沙三十五店','长沙三十店','长沙三店','长沙二十一店','长沙二十七店','长沙二十三店','长沙二十九店','长沙二十二店','长沙二十八店','长沙二店','长沙五店','长沙八店','长沙六店','长沙十一店','长沙十七店','长沙十三店','长沙十二店','长沙十五店','长沙十八店','长沙十六店','长沙十店','黄骅一店','三门峡一店','上海一店','上海一百一十二店','上海一百店','上海一百零一店','上海一百零三店','上海一百零五店','上海一百零六店','上海七十一店','上海七十七店','上海七十三店','上海七十四店','上海七十店','上海七店','上海三十一店','上海三十九店','上海三十二店','上海三十五店','上海三十八店','上海三十六店','上海三十四店','上海三十店','上海九十一店','上海九十七店','上海九十三店','上海九十二店','上海九十五店','上海九十八店','上海九十店','上海二十一店','上海二十七店','上海二十九店','上海二十二店','上海二十五店','上海二十八店','上海二十六店','上海二十四店','上海二店','上海五十七店','上海五十三店','上海五十九店','上海五十二店','上海五十五店','上海五十八店','上海五店','上海八十一店','上海八十七店','上海八十二店','上海八十六店','上海六十一店','上海六十七店','上海六十三店','上海六十二店','上海六十五店','上海六十六店','上海六十四店','上海六店','上海十七店','上海十三店','上海十九店','上海十二店','上海十八店','上海十四店','上海四十一店','上海四十三店','上海四十九店','上海四十二店','上海四十五店','上海四十八店','上海四十六店','上海四店','信阳一店','信阳二店','南阳一店','南阳二店','周口一店','周口二店','商丘一店','商丘二店','安阳一店','巩义一店','平顶山二店','开封一店','开封三店','开封二店','新乡二店','新密一店','洛阳一店','洛阳三店','洛阳九店','洛阳二店','洛阳五店','济源一店','漯河一店','漯河二店','濮阳一店','焦作三店','焦作二店','禹州一店','荥阳一店','许昌一店','许昌二店','郑州七店','郑州三十一店','郑州三十七店','郑州三十二店','郑州三十五店','郑州三十四店','郑州二十一店','郑州二十七店','郑州二十三店','郑州二十九店','郑州二十二店','郑州二十五店','郑州二十八店','郑州二十六店','郑州二十四店','郑州二十店','郑州五店','郑州十一店','郑州十三店','郑州十九店','郑州十二店','郑州十五店','郑州十八店','郑州十六店','郑州十四店','郑州十店','郑州四十一店','郑州四十七店','郑州四十二店','郑州四十五店','郑州四十六店','郑州新一店','驻马店一店','驻马店二店','鹤壁一店','东营二店','临沂一店','临沂二店','临沂五店','临沂四店','丹东一店','兰陵一店','包头一店','吉林二店','呼伦贝尔一店','呼和浩特一店','呼和浩特二店','呼和浩特五店','呼和浩特四店','哈尔滨一店','哈尔滨七店','哈尔滨三店','哈尔滨二店','哈尔滨五店','哈尔滨八店','哈尔滨四店','四平一店','大庆一店','大连一店','大连三店','大连二店','大连五店','大连六店','大连四店','威海一店','威海二店','寿光一店','平度一店','延吉一店','德州三店','德州二店','招远一店','日照一店','日照二店','本溪一店','松原一店','沈阳七店','沈阳九店','沈阳二店','沈阳五店','沈阳八店','沈阳十一店','沈阳十店','沈阳四店','沈阳新一店','泰安一店','泰安二店','济南一店','济南七店','济南三店','济南九店','济南二店','济南五店','济南八店','济南六店','济南十一店','济南十七店','济南十三店','济南十二店','济南十店','济南四店','济宁一店','济宁三店','济宁二店','济宁五店','淄博一店','淄博五店','滕州一店','滨州一店','潍坊一店','潍坊二店','烟台一店','烟台三店','烟台二店','烟台六店','烟台四店','牡丹江一店','盘锦一店','聊城一店','聊城二店','胶州一店','莒县一店','菏泽一店','菏泽二店','诸城一店','赤峰一店','通化一店','邹城一店','鄂尔多斯二店','铁岭一店','锦州一店','长春一店','长春三店','长春二店','长春五店','长春六店','长春新四店','青岛七店','青岛三店','青岛二十二店','青岛二店','青岛五店','青岛八店','青岛六店','青岛十一店','青岛十三店','青岛十五店','青岛十八店','青岛十六店','青岛十四店','青岛十店','青岛四店','青州一店','鞍山一店','鞍山二店','齐齐哈尔一店','龙口一店','上海八十九店','保定五店','保定四店','北京二十一店','北京八十五店','北京六十一店','北京六十五店','厦门十四店','哈尔滨十店','天津三十一店','太原十三店','武汉五十一店','汨罗一店','漳州四店','苍南一店','贵港一店','郑州三十九店','吉林一店','吉首二店','天津十四店','张家口二店','文山一店','昆明十四店','洛阳四店','海口六店','淄博三店','淄博二店','淄博四店','湘潭三店','漳州一店','潍坊三店','荆门二店','萍乡二店'
)
AND (t_limit.material_code IS NULL OR t_limit2.material_code is NULL)
AND NOT EXISTS(SELECT 1 FROM tb WHERE t_inventory.shop_id = tb.shop_id AND t_inventory.material_code = tb.sap_code)
;

--***********2**************
drop table uat.c_xiao_dou_20230425_sql;
CREATE TABLE uat.c_xiao_dou_20230425_sql LIFECYCLE 3 AS 
SELECT t1.bukrs,
        t1.werks,
        t1.matnr,
        t1.menge_pd,
        t1.msehi1,
        t1.pdate
        ,t1.store_name
        ,t2.pos_store_id
        ,CONCAT('delete from scm_inventory where shop_id = "',t2.pos_store_id,'" and material_code = "',t1.matnr,'";')
FROM uat.c_xiao_dou_20230425 t1
LEFT OUTER JOIN cmdm.dim_pub_store_basic_lite t2
    ON t1.werks = t2.sap_store_id
WHERE t2.ds = MAX_PT('cmdm.dim_pub_store_basic_lite');

SELECT COUNT(1) FROM uat.c_xiao_dou_20230425_sql;

***********自测程序**************
SELECT *
FROM(
    SELECT werks AS sap_store_code
            ,replace(matnr,'00000000000','') AS material_code
    FROM udi_dev.src_caiwu_marc_df 
    WHERE ds = '${bizdate}'
        AND mandt = '800'
        AND lvorm != 'X'
        AND werks = '1154'
)t1
INNER JOIN(
    SELECT werks AS sap_store_code
            ,replace(matnr,'00000000000','') AS material_code
            ,labst
    FROM udi_dev.src_caiwu_mard_df 
    WHERE ds = '${bizdate}'
        AND mandt = '800'
        AND labst != 0
        AND  werks = '1154'
)t2
ON t1.sap_store_code = t2.sap_store_code
    AND t1.material_code = t2.material_code 
INNER JOIN(
    SELECT material_code
    FROM udi_dev.src_chain_scm_inventory_df
    WHERE ds = '${bizdate}' AND shop_name = '北京五十四店'   
)t3
ON t1.material_code = t3.material_code;


SELECT *
    FROM udi_dev.src_chain_scm_inventory_df
    WHERE ds = '${bizdate}' AND shop_name = '北京十六店';



tunnel download  -h=true -c=gbk -cf=true c_xiao_dou_20230425_sql C:/Users/sunwr/Desktop/sunwr/c_xiao_dou_20230425_sql.csv;


SELECT * FROM udi.ods_chain_scm_white_shop_list_receive_df WHERE ds = 20230419;


SELECT * FROM udi.ods_chain_scm_inventory_df AS c
                                WHERE c.shop_id = 'C133531DE4000000A60000000016E000'
              AND c.material_code = '4024178'
                                AND c.ds = MAX_PT('udi.ods_chain_scm_inventory_df')
----明细回填数据 用近20天盘点数据 回刷
DROP TABLE alg_prd.act_swr_0427;
CREATE TABLE alg_prd.act_swr_0427 AS 
WITH tb AS (SELECT a.shop_id,a.material_code
            FROM udi.ods_chain_scm_inventory_count_details_df AS a
            WHERE  NOT EXISTS(SELECT 1 FROM udi.ods_chain_scm_inventory_df AS c 
                                WHERE a.shop_id = c.shop_id
                                AND a.material_code = c.material_code
                                AND c.ds = MAX_PT('udi.ods_chain_scm_inventory_df'))
              AND a.ds = MAX_PT('udi.ods_chain_scm_inventory_count_details_df')
              AND replace(SUBSTR(a.inventory_date,1,10),'-','') >= '20230410' 
                                )
,tb2 AS (SELECT sap_code,base_unit_code,base_unit_name
        FROM (SELECT sap_code,base_unit_code,base_unit_name,ROW_NUMBER() OVER(PARTITION BY sap_code ORDER BY base_unit_code,base_unit_name) AS rn
                    FROM udi.gyl_t_product_sku_3
                    WHERE ds = 20230426)
        WHERE rn = 1)
SELECT shop_code,shop_name,shop_id,province_name,province_code,city_name,city_code,material_code,
              material_name,material_unit_code,material_unit,goods_name,goods_code,mapping_goods_py_full,mapping_goods_py_short,
       CONCAT('INSERT INTO `seal_stock`.`scm_inventory` (`shop_code`,	`shop_name`,	`shop_id`,	`province_name`,	`province_code`,	`city_name`,	`city_code`,	`depots_name`,	`depots_code`,	`material_code`,	`material_name`,	`material_unit_code`,	`material_unit`,	`goods_name`,	`goods_code`,	`total_inventory`,	`surplus_available_stock`,	`loss_inventory`,	`differences_inventory`,	`refund_lock_inventory`,	`refund_inventory`,	`status`,	`dr`,	`creator`,	`modifier`,	`mapping_goods_py_full`,	`mapping_goods_py_short`,	`version`,	`available_stock`,	`seal_order_lock_inventory`)VALUES	(\'',shop_code,'\','
             ,'\'',shop_name,'\','
             ,'\'',shop_id,'\','
             ,'\'',province_name,'\','
             ,'\'',province_code,'\','
             ,'\'',city_name,'\','
             ,'\'',city_code,'\','
             ,'\'默认物料分库\','
             ,'\'0\','
             ,'\'',material_code,'\','
             ,'\'',material_name,'\','
             ,'\'',NVL(material_unit_code,tb2.base_unit_code),'\','
             ,'\'',NVL(material_unit,tb2.base_unit_name),'\','
             ,'\'',NVL(goods_name,''),'\','
             ,'\'',goods_code,'\','
             ,'0.00,'
             ,'0.00,'
             ,'0.00,'
             ,'0.00,'
             ,'0.00,'
             ,'0.00,'
             ,'\'0\','
             ,'\'N\','
             ,'\'admin\','
             ,'\'admin\','
             ,'\'',mapping_goods_py_full,'\','
             ,'\'',mapping_goods_py_short,'\','
             ,'1,'
             ,'0.00,'
             ,'0.00'
             ,');'
             )
FROM udi.ods_chain_scm_inventory_df AS c 
LEFT JOIN tb2 ON c.material_code = tb2.sap_code
WHERE EXISTS(SELECT 1 FROM tb WHERE tb.shop_id = c.shop_id
                                AND tb.material_code = c.material_code)
  AND c.ds = '20230228'
;

SELECT *
FROM udi.ods_chain_scm_inventory_df
WHERE ds >= 20230201
  AND shop_name = '渭南三店'
  AND material_code = '4000304'

SELECT sap_code,base_unit_code,base_unit_name
FROM udi.gyl_t_product_sku_3
WHERE ds = 20230423
GROUP BY sap_code,base_unit_code,base_unit_name;

--------------------------------------------------------

udi.ods_chain_scm_inventory_count_details_df












----------------------------------------------------

SELECT COUNT(1),COUNT(DISTINCT shop_id || material_code)
FROM alg_prd.act_swr_0424
WHERE material_unit_code IS NULL OR material_unit IS NULL
;


SELECT COUNT(1),COUNT(DISTINCT NVL(shop_id,'') || NVL(material_code,'') || NVL(material_unit_code,''))
FROM alg_prd.act_swr_0424 a 
WHERE exists(SELECT 1 FROM udi.ods_chain_scm_inventory_df AS c 
            WHERE a.shop_id = c.shop_id 
            AND a.material_code = c.material_code 
            AND ds = 20230423)
limit 10;

-----判断是否新增
CREATE TABLE uat.c_xiao_dou_20230425_1_sql LIFECYCLE 3 AS 
SELECT *
FROM uat.c_xiao_dou_20230425_sql AS tb 
WHERE EXISTS(SELECT 1 FROM udi.ods_chain_scm_inventory_df AS c  WHERE tb.pos_store_id = c.shop_id
                                AND tb.matnr = c.material_code
                                AND ds = 20230424
                                AND replace(substr(c.create_time,1,10),'-','') <= 20230301)
;



SELECT *
FROM udi.ods_chain_scm_inventory_df AS c 
WHERE EXISTS(SELECT 1 FROM uat.c_xiao_dou_20230425_sql AS tb WHERE tb.pos_store_id = c.shop_id
                                AND tb.matnr = c.material_code)
  AND c.ds = '20230424'