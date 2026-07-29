--odps sql 
--********************************************************************--
--创建时间:2023-02-24 09:38:03
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
--补数据
业务日期（昨日）+1=实际运行的日期

--下载maxcompute数据表，需要去客户端 下载目录-bin-odpscmd
use uat; --(文件空间)
tunnel download  -h=true -c=gbk -cf=true uat.heihaiheichan2 D:\Temp_require\uat.heihaiheichan2.CSV;
--CREATE TABLE uat.fg LIFECYCLE 1 AS 

--自己开表权限
grant All on src_chain_scm_receive_bill_time11_df to RAM$haidilaoyun:临时账户-09;

-- ##@resource_reference{"font_msyh.zip"}
-- ##@resource_reference{"pdf2img-1.0-SNAPSHOT.jar"}
--是资源引用的指令

--------------------------------------------------------------------------------------------------------------------sql优化排序
DISTRIBUTE by store_no sort by store_no,market_type,table_type_id,date_type,hh,mi,ds desc

--左半连接的结果集将仅包含：来自左表的记录，其中【仅包括那些与右表的连接条件匹配的记录】。右表的数据不会被包含在结果中。
Left Semi Join


split(feature,'\\|')[15]
hive里的切分函数
在这个表达式中，使用 \\| 来进行字符串分割，是因为 SQL 中也采用了 \ 作为转义字符，为了避免出现问题，需要使用两个反斜杠 \\ 来表示一个 \ 字符。

--MINUS
MINUS是一个用于集合操作的关键字，用于从第一个查询结果中排除与第二个查询结果相同的行。

--[ 代表 >=  ( 代表大于
--[1,2] 2 [1,3] 3 ... [1,30] 30 后-前+1=天数
--(1,3) 1 (1,4) 2 ... (1,30) 28 后-前-1=天数
--(1,2] 1 (1,3] 2 ... (1,30] 29 后-前=天数
--[1,2) 1 [1,3) 2 ... [1,30) 29 后-前=天数

Hive多维分析函数
—With cube：每个维度都求一个和，其余维度置于空
-With rollup：不如With cube干掉
-Grouping sets：分组聚合，其余置为空


--ARRAY_REMOVE(arr, "")：从拆分后的数组中去除空字符串元素。ARRAY_DISTINCT(arr)：对去除空字符串的数组进行去重操作，
--得到一个只包含不重复元素的新数组，SIZE(arr)：计算数组的长度，即不重复元素的数量
SIZE(ARRAY_DISTINCT(ARRAY_REMOVE(SPLIT(CONCAT_WS(',',COLLECT_LIST(if(ds>='${ds_7}',consume_store,""))),","),"")))


AND store_id NOT IN 会把空值也过滤掉
NOT IN (NULL)  则无效 ,所以 NOT IN 不能有空值
-- 如果子查询 select mbr from tablembr 运行的结果为 null，那么最外层的查询 select mbr from table where mbr not in (select mbr from tablembr) 将不会返回任何结果。

-- 在 SQL 中，当使用 NOT IN 进行子查询时，如果子查询返回的结果包括 NULL，最外层的查询将不会返回任何数据，因为 NULL 和任何值的比较结果均为未知，而不是 true 或 false。

-- 因此，如果子查询 select mbr from tablembr 运行结果为 null，外层查询将不会匹配任何 mbr 列的值，最终结果将为空。


--只能增加二级分区
--alter table my_table add partition (原来的分区名称 = 'partition_name');
--其中，p是分区键名，partition_name是要增加的分区名称。如果分区键有多个，需要在括号内用多个逗号隔开，同时指定每个分区键的值。
--执行以上命令后，新分区就会被添加到表中。可以使用show partitions命令查看表的所有分区，确保新增分区已经成功添加。
--show partitions my_table;

ROW_NUMBER() OVER(PARTITION BY COL1 ORDER BY COL2) AS COL3 

--df转为增量推数，要历史数据
--1.找到时间戳
--2.推增量


--日期date和时间日期datetime不一样
--字符串-》时间日期
SELECT CAST('2023-05-31 15:20:48' AS DATETIME);
--执行上述语句后，将得到以下结果：
2023-05-31 15:20:48
--to_date也是从20230531返回时间日期值2023-05-31 15:20:48 --to_char也是从时间日期值2023-05-31 15:20:4返回20230531
--DATE_FORMAT()将date按照format指定的格式转换为字符串
--AND (TO_CHAR(open_time,'HH:mi') > '21:59' OR TO_CHAR(open_time,'HH:mi')<= '07:00');

--时间
AVG(ROUND((UNIX_TIMESTAMP(bill_time) - UNIX_TIMESTAMP(open_time)) / 3600)) AS 单均用餐时长

--转义中文， ，切分
,split(syn_message,'\\，')[1]


--''不行，转化为空的时候方可不计数
COUNT(distinct IF(a.login_terminal = '1' ,b.city_name, NULL )) AS login_city_cnt_notpad


--过滤不明原因空值
store_name != ''


--过去30天
TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-30,'dd'),'yyyymmdd')


--增加表字段
alter table udi_dev.src_chain_scm_collect_df 
  add columns (sap_batch_id  STRING COMMENT '过账id'
            ,description STRING comment '领用描述'
            ,creator_code STRING comment '领用人code'
            ,charge_against_status STRING comment '领用状态:0,未冲销（已领用），1:已冲销'
            ,collect_status STRING comment '冲销状态:0,已过账，1:未过账   2:计入成本');


TRUNCATE TABLE 只删除表中的数据
DROP TABLE 会删除整张表及其元数据


--不写udi、udi_dev的在开发里是开发，在生产里是生产



--查看当前表结构及其类型
DESCRIBE table_name;

--返回第一个非null值
SELECT COALESCE(col1, 'default_value') AS col1_new FROM my_table;
--前面为null返回后面
SELECT NVL(param1,param2)
--一一映射
SELECT DECODE(city_name,'澳门','820000','台湾','710000','香港','810000',pro_id)


--类似于udtf，将c的全部数据用py方法转化成一系列字段
select transform(c.*) using 'python row_number_call_speed_stat.py'
as store_code,market_type,table_type_id,date_type,result;


--快捷建表语句
CREATE TABLE AS ;
SHOW CREATE TABLE A ; 


CREATE TABLE IF NOT EXISTS alg_prd_dev.ods_new_dish_add_df
(
    store_code               STRING
    ,store_name              STRING
    ,dish_code               STRING
    ,dish_unicode            STRING
    ,dish_name               STRING
    ,sx_effect_time          STRING
    ,dish_type_children_code STRING
    ,dish_type_children_name STRING
    ,area_city_name          STRING
    ,area_city_id            STRING
    ,pro_name                STRING
    ,pro_id                  STRING
    ,day_of_week             STRING
)
COMMENT 'TABLE COMMENT'
PARTITIONED BY (ds STRING)
;




--删除分区
alter table alg_prd.src_new_dish_add_df drop if exists PARTITION (ds = '20230406') ;

-- 修改表字段
ALTER TABLE alg_prd.dwd_anticheat_staff_white_list_df1 CHANGE manager_name mbr_level STRING COMMENT '会员等级';


--A表中找不在B表中存在的数据
SELECT * FROM A WHERE NOT EXISTS (SELECT 1 FROM B WHERE A.ziduan = B.ziduan);


--炸裂函数
SELECT
id
,shop
FROM 
udi.ods_ipms_wf_task_record_df 
LATERAL VIEW explode(split(shop_name,',')) tmp as shop
WHERE ds=TO_CHAR(DATEADD(GETDATE(),-1,'dd'),'yyyymmdd');


--解析json
SELECT  shopid
        ,GET_JSON_OBJECT(calc_log,'$.tgt_inv.target_inventory') AS safe_inventory
FROM    alg_prd.ads_material_recommend_num_di
WHERE   ds = 'result';


--向增量表中插入以前的数据
--INSERT OVERWRITE TABLE udi.src_ipms_wf_task_msg_di PARTITION (ds = '20230225')
SELECT
  id,
  company_id,
  bill_id,
  bill_type,
  title,
  old_content,
  content,
  ts,
  dr,
  creator_id,
  create_time,
  modifier_id,
  modify_time
 FROM udi_dev.src_ipms_wf_task_msg_di
 WHERE ds = '20230226';


--nvl()
--get_json_object()
SELECT 
bill_id
,old_content
,nvl(GET_JSON_OBJECT(old_content,'$.dishCode'),GET_JSON_OBJECT(old_content,'$.posNewProVoList[0].dishCode')) AS dish_Code
,nvl(GET_JSON_OBJECT(old_content,'$.shopDishDetail[0].shopId'),GET_JSON_OBJECT(old_content,'$.posNewProVoList[0].shopId')) AS shopId
FROM 
udi.src_ipms_wf_task_msg_di 
WHERE   ds >= TO_CHAR(DATEADD(GETDATE(),-3,'mm'),'yyyymmdd')
AND     ds <= TO_CHAR(DATEADD(GETDATE(),-1,'dd'),'yyyymmdd') ;



--多行转单列函数
SELECT  new_dish_id
        ,dish_code
        ,dish_name
        ,CONCAT_WS(',',COLLECT_SET(shop_name)) AS shop_name
        ,COUNT(shop_name) AS "上新门店数量"
        ,sx_create_time
        ,CASE   WHEN sx_status = 6 THEN 'POS处理成功'
                WHEN sx_status = 0 THEN '待执行'
                WHEN sx_status = 1 THEN '失败'
                WHEN sx_status = 2 THEN '成功'
                WHEN sx_status = 3 THEN '启动'
                WHEN sx_status = 4 THEN '暂停'
                WHEN sx_status = 5 THEN '停止'
                ELSE '异常'
        END AS sx_status
        ,ds
FROM    alg_prd.dws_new_dish_shelve_df
WHERE   ds = ${bizdate}
AND     TO_CHAR(sx_create_time,'yyyymmdd') = ds
GROUP BY new_dish_id
         ,dish_code
         ,dish_name
         ,sx_create_time
         ,sx_status
         ,ds
ORDER BY sx_create_time DESC



DATE_FORMAT(FROM_UNIXTIME(CAST(dts_bill_time AS BIGINT)/1000), 'yyyy-MM-dd') AS converted_date --flinksql mysql
CAST(dts_bill_time/1000 AS BIGINT) 和CAST(dts_bill_time AS BIGINT)/1000 一样？

--时间戳转化为日期
SELECT  id
        ,product_name
        ,status
        ,FROM_UNIXTIME() AS create_time
        ,FROM_UNIXTIME(CAST( COLUMN  / 1000 AS BIGINT)) AS effect_time --,dish_code
        ,shop
        ,task_type
FROM    udi.ods_ipms_wf_task_record_df --定时任务主表的shop关联店品表store_name，dish_code关联产品表dish_code
LATERAL VIEW EXPLODE(SPLIT(shop_name,',')) tmp AS shop
WHERE   ds = TO_CHAR(DATEADD(GETDATE(),-1,'dd'),'yyyymmdd')
AND     task_type = 01 --10为上架---1新产品上架  ？？？？？？？？？？？？？？？？？？？？？？？？？？？
AND     status = 6 --2成功6最终状态
AND     dr = 'N'


---菜品销量预测，找酒水，模型为final，找前一天的数据有真实值和预测值，并且根据前2天的数据推断。
SELECT  
        store_code--门店id
        ,dish_unicode--菜品唯一短编码，与其上构成唯一id
        ,dish_name
        ,ds
        ,sum(forecast_qty) AS forecast_qty
        ,sum(real_qty) AS real_qty
        ,AVG(forecast_qty) AS 平均预测值
        ,AVG(real_qty) AS 平均实际值
        ,SUM(IF(forecast_qty>real_qty,forecast_qty-real_qty,0))/SUM(real_qty) AS 正向偏差率
        ,SUM(IF(forecast_qty<real_qty,real_qty-forecast_qty,0))/SUM(real_qty) AS 逆向偏差率
        ,SUM(ABS(real_qty-forecast_qty))/SUM(real_qty) AS 综合偏差率
        ,SUM(IF(forecast_qty-real_qty>5 AND (forecast_qty-real_qty)/real_qty>0.2,1,0))/COUNT(1) AS 正向badcase率
        ,SUM(IF(real_qty-forecast_qty>5 AND (real_qty-forecast_qty)/real_qty>0.2,1,0))/COUNT(1) AS 逆向badcase率
        ,SUM(IF(ABS(real_qty-forecast_qty)>5 AND ABS(real_qty-forecast_qty)/real_qty>0.2,1,0))/COUNT(1) AS 综合badcase率
FROM    alg_prd.ads_forecast_dish_sale_evaluation_all_di
WHERE   ds >= TO_CHAR(DATEADD(GETDATE(),-3,'mm'),'yyyymmdd')
AND     ds <= TO_CHAR(DATEADD(GETDATE(),-1,'dd'),'yyyymmdd')
AND     model = 'final'
AND     calc_date_t = '2'
AND     dish_type_children_name='酒水'
GROUP BY store_code,dish_unicode,dish_name,ds
ORDER BY ds DESC
;


select * from tbl where pt=max_pt('myproject.tbl');
--等效于如下语句。
select * from tbl where pt = (select max(pt) from myproject.tbl)
;


--增加字段调顺序
--------1.添加列
alter table alg_prd.dwd_forecast_dish_calssify_features_di 
  add columns (cycle_ratio STRING comment '全城桌数同比*'
            ,rise_ratio STRING comment '全城门店上升比例*'
            ,decline_ratio STRING comment '全城门店下降比例*'
            ,sum2 STRING comment '求和2*'
            ,sum9 STRING comment '求和8,9*'
            ,trend2 STRING comment 'sum2/sum9*');
--------2.更改列顺序
alter table alg_prd.dwd_forecast_dish_calssify_features_di 
  change cycle_ratio cycle_ratio STRING after qty;



--业务：数据怎么来的，业务上有什么动作，会在业务表里产生什么样的数据，表产生原理

--不常用但高效函数：

--返回{"a":1,"b":2}。
select to_json(named_struct('a', 1, 'b', 2));

--返回{test1:1, test2:2}。
select str_to_map('test1&1-test2&2','-','&');

--计算ARRAY数组array('a','b')中的元素数目。命令示例如下。
--返回2。
select size(array('a','b'));

--返回[3,2]删除数组中的某些数
select array_remove(array(3, 2, 1), 1);
--返回1。
select coalesce(null,null,1,null,3,5,7);

--返回[10, 20, 20]。
select slice(array(10, 20, 20, null, null, 30), 1, 3);

select posexplode(array('a','c','f','b'));
--返回结果如下。
+------------+------------+
| pos        | val        |
+------------+------------+
| 0          | a          |
| 1          | c          |
| 2          | f          |
| 3          | b          |
+------------+------------+


--返回abcdefgh12。用字符串12将字符串abcdefgh向右补足到10位。命令示例如下。
select rpad('abcdefgh', 10, '12');

--计算字符e在字符串Tech on the net中的位置。命令示例如下。放大查看复制代码
--返回2。
select instr('Tech on the net', 'e')

--示例1：查找字符串ab在字符串abc,hello,ab,c中的位置。命令示例如下。放大查看复制代码
--返回3。
select find_in_set('ab', 'abc,hello,ab,c');

--计算字符串aabc出现在abcde中的字符个数。命令示例如下。放大查看复制代码
--返回4。
select char_matchcount('aabc','abcde');

--将所有职工根据部门按薪水（sal）从高到低切分为3组，并获得职工自己所在组的序号。命令示例如下：放大查看复制代码
select deptno, ename, sal, ntile(3) over (partition by deptno order by sal desc) as nt3 from emp;

--x
select count_if(sal > 1000), count_if(sal <=1000) from emp;


DECIMAL函数是一种用于将字符串或其他数据类型转换为十进制数的函数
例如：SELECT DECIMAL('10.5') AS decimal_number;


---------------------------------------------------------------------------------------------------------------------------------------------------MYSQL: 
--1.0
STR_TO_DATE('2023-08-02 00:00:00', '%Y-%m-%d %H:%i:%s') AS converted_datetime
DATE_FORMAT(DATE_SUB(CURDATE(), INTERVAL 3 MONTH), '%Y%m') AS formatted_date;

--2.0
DELETE FROM ads_mbr_maintain_detail_mi WHERE SUBSTR(adb_time, 1, 6) = '${curmonth}' 
   OR  (SELECT MAX(STR_TO_DATE(adb_time, '%Y%m%d'))
      FROM ads_mbr_maintain_detail_mi) >= (
      SELECT DATE_SUB(MAX(STR_TO_DATE(adb_time, '%Y%m%d')), INTERVAL 90 DAY)
      FROM ads_mbr_maintain_detail_mi
   );

--3.0
SELECT date_format(DATE_SUB(adb_time,-7),'%X%v') AS adb_week
date_format函数对该日期进行格式化，输出结果为'202335'，表示2023年的第35周。