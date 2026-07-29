from odps import ODPS                                                                                                           
from odps import options
import pandas as pd
import joblib
import sys
from lightgbm.sklearn import LGBMRegressor
options.tunnel.use_instance_tunnel = True
options.tunnel.limit_instance_tunnel = False
#链接odps                         
o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd', #登陆账号                                                                        
         secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB', #登陆密码                                                          
         project='uat', #odps上的项目名称                                                                                   
         endpoint='http://service.cn-beijing.maxcompute.aliyun-inc.com/api') #官方提供的接口 

#################################################################################################
#获取参数		 
import argparse


def parse_args():
	"""解析给到脚本的arguments."""
	parser = argparse.ArgumentParser(description="PythonV2 component script example.")

	# 从上游连线输入当前组件端口的输入，会通过arguments的方式传递给到执行的脚本

	# 1. 组件输入
	# - OSS的输入:
	# 来自上游组件的OSS输入，会被挂载到脚本执行的节点上， 然后挂载后的文件路径，会arguments的形式，传递给到运行的脚本。
	# 例如 "python main.py --input1 /ml/input/data/input1 "

	# - MaxComputeTable的输入:
	# MaxComputeTable的输入不支持挂载，对应的Table信息会以URI的形式，作为arguments传递给到运行脚本
	# 例如 "python main.py --input1 odps://some-project-name/tables/table
	# 对于ODPS URI形式输入，可以用示例的parse_odps_url函数解析出对应的元信息。
	parser.add_argument("--input1", type=str, default=None, help="Component input port 1.")
	parser.add_argument("--input2", type=str, default=None, help="Component input port 2.")
	parser.add_argument("--input3", type=str, default=None, help="Component input port 3.")
	parser.add_argument("--input4", type=str, default=None, help="Component input port 4.")

	# 组件输出
	# - OSS输出
	# 组件的输出端口1和输出端口2是两个OSS输出端口，可以用于下游的使用OSS路径作为输入的组件。
	# 配置组件输出任务输出路径，对应的输出目录会被挂载到 /ml/output/ 下。
	# 组件的输出端口 "OSS输出-1"和"OSS输出-2"，分别对应子目录/ml/output/output1 和 ml/output/output2。

	# - MaxComputeTable的输出
	# 组件的输出端口3和输出端口4是MaxComputeTable输出.
	# 如果当前的工作空间配置了MaxComputeProject项目，则组件传递一个临时表URI给到脚本。
	# 例如 python main.py --output3 odps://<some-project-name>/tables/<output-table-name>
	# 用户的代码可以构建对应的表，写出数据到对应表，然后通过组件连线将表传递给到下游组件。
	parser.add_argument("--output1", type=str, default=None, help="Output OSS port 1.")
	parser.add_argument("--output2", type=str, default=None, help="Output OSS port 2.")
	parser.add_argument("--output3", type=str, default=None, help="Output MaxComputeTable 1.")
	parser.add_argument("--output4", type=str, default=None, help="Output MaxComputeTable 2.")
	parser.add_argument("--bizdate", type=str, required=False, help='bizdate')

	args, _ = parser.parse_known_args()
	return args

args = parse_args()
bizdate = args.bizdate

###############################################################################################

sql_tab = """
WITH table_base AS 
    (SELECT   
        store_code
        ,ds
        ,if(time_region!="22:00-(次)07:59","day","night") AS time_region
        ,sum(busi_table_cou) as qty
        ,1 AS flg
    FROM 
        edw_prd.dwd_trd_pos_bill_di 
    WHERE 
        ds>='20200101'
    AND pay_status=2
    GROUP BY store_code,ds,if(time_region!="22:00-(次)07:59","day","night")
    )
,date_ya1 AS 
    (SELECT 
       date_time,day_of_week AS wk,other_holiday_type+10 AS holiday,1 AS holiday_day 
       ,ROW_NUMBER() OVER(PARTITION BY other_holiday_type,calendar_year ORDER BY date_time) AS rn 
       ,ROW_NUMBER() OVER(PARTITION BY other_holiday_type,calendar_year ORDER BY date_time DESC) AS rn1 
       ,1 AS flg
       FROM cmdm.dim_date_ya WHERE other_holiday_type NOT IN (1,8)
    UNION ALL 
    SELECT 
       a.date_time,a.day_of_week,a.holiday_type AS holiday,IF(b.holiday_name IS NOT NULL,1,0) AS holiday_day
       ,ROW_NUMBER() OVER(PARTITION BY holiday_type,calendar_year ORDER BY date_time) AS rn
       ,ROW_NUMBER() OVER(PARTITION BY holiday_type,calendar_year ORDER BY date_time DESC) AS rn1
       ,1 AS flg
    FROM cmdm.dim_date_ya a
    LEFT JOIN cmdm.dim_pub_day b
    ON TO_CHAR(a.date_time,'yyyy-mm-dd') = b.cur_day
    AND b.ys IN ('2020','2021','2022','2023','2024') AND b.holiday_name IN ('清明节','劳动节','端午节','中秋节','国庆节','元旦','春节')
    WHERE a.holiday_type IN ('3','4','5','6','7','10','8','9')   
    )
,date_ya4 AS 
    (SELECT date_time,day_of_week AS wk,0 AS holiday,0 AS holiday_day,day_of_week AS rn,1 AS flg 
    FROM cmdm.dim_date_ya WHERE day_of_week IN ('6','7') AND is_working_day = 1
    AND date_time NOT IN (SELECT date_time FROM date_ya1)
    )
,date_ya5 AS 
    (SELECT 
        date_time,7 AS wk,-1 AS holiday,0 AS holiday_day,7 AS rn,1 AS flg 
    FROM cmdm.dim_date_ya 
    WHERE day_of_week IN ('6') 
    AND is_working_day = 0
    AND DATEADD(date_time,1,'dd') IN (SELECT date_time FROM cmdm.dim_date_ya WHERE day_of_week IN ('7') AND is_working_day = 1)
    AND date_time NOT IN (SELECT date_time FROM date_ya1)
    AND date_time NOT IN (SELECT date_time FROM date_ya4)
    )

,date_ya AS 
    (SELECT date_time,wk,holiday,holiday_day,rn,flg FROM date_ya1
     UNION ALL
     SELECT date_time,wk,holiday,holiday_day,rn,flg FROM date_ya4
     UNION ALL
     SELECT date_time,wk,holiday,holiday_day,rn,flg FROM date_ya5
     )
,store_data AS 
    (SELECT
        store_code
        ,area_city_id
        ,CASE WHEN area_level = '一线城市' THEN 'a'
     WHEN area_level = '新一线城市' THEN 'b'
     WHEN area_level = '二线城市' THEN 'c'
     WHEN area_level = '三线城市' THEN 'd'
     WHEN area_level = '四线城市' THEN 'e'
     WHEN area_level = '五线城市' THEN 'f'
    ELSE 0 END AS area_level
        ,pro_id
        ,if(mj_store_id is not null,1,0) as mj
    FROM
        cmdm.dim_pub_store_basic
    WHERE
        ds = max_pt('cmdm.dim_pub_store_basic')
    AND store_type='大陆'   
    )
SELECT 
    a.ds,TO_CHAR(b.date_time,'yyyymmdd') AS flag,a.store_code,a.time_region,c.area_city_id,c.area_level,c.pro_id,c.mj,d.day_of_week
    ,b.rn,b.holiday,b.holiday_day,a.qty
FROM 
    table_base a
INNER JOIN 
    date_ya b
ON  a.flg = b.flg
AND DATEDIFF(b.date_time,TO_DATE(a.ds,'yyyymmdd'),'dd') <=13
AND a.ds <= TO_CHAR(b.date_time,'yyyymmdd')
INNER JOIN 
    store_data c 
ON  a.store_code = c.store_code
INNER JOIN 
    cmdm.dim_date_ya d
ON  a.ds = TO_CHAR(d.date_time,'yyyymmdd')
WHERE TO_CHAR(b.date_time,'yyyymmdd') <= {bizdate}
ORDER BY a.store_code,a.ds
""".format(bizdate = bizdate)
sql_income = """
WITH table_base AS 
    (SELECT
        store_code,
        time_region,
        buss_income_total AS qty,
        ds,
        1 AS flg
    FROM alg_prd.ods_forecast_sale_basedata_di
    WHERE ds >= '20200101' 
    )
,date_ya1 AS 
    (SELECT 
       date_time,day_of_week AS wk,other_holiday_type+10 AS holiday,1 AS holiday_day 
       ,ROW_NUMBER() OVER(PARTITION BY other_holiday_type,calendar_year ORDER BY date_time) AS rn 
       ,ROW_NUMBER() OVER(PARTITION BY other_holiday_type,calendar_year ORDER BY date_time DESC) AS rn1 
       ,1 AS flg
       FROM cmdm.dim_date_ya WHERE other_holiday_type NOT IN (1,8)
    UNION ALL 
    SELECT 
       a.date_time,a.day_of_week,a.holiday_type AS holiday,IF(b.holiday_name IS NOT NULL,1,0) AS holiday_day
       ,ROW_NUMBER() OVER(PARTITION BY holiday_type,calendar_year ORDER BY date_time) AS rn
       ,ROW_NUMBER() OVER(PARTITION BY holiday_type,calendar_year ORDER BY date_time DESC) AS rn1
       ,1 AS flg
    FROM cmdm.dim_date_ya a
    LEFT JOIN cmdm.dim_pub_day b
    ON TO_CHAR(a.date_time,'yyyy-mm-dd') = b.cur_day
    AND b.ys IN ('2020','2021','2022','2023','2024') AND b.holiday_name IN ('清明节','劳动节','端午节','中秋节','国庆节','元旦','春节')
    WHERE a.holiday_type IN ('3','4','5','6','7','10','8','9')  
    )
,date_ya2 AS 
     (SELECT b.date_time,b.day_of_week AS wk ,a.holiday,0 AS holiday_day,0 AS rn,1 AS flg
    FROM date_ya1 a
    INNER JOIN 
    cmdm.dim_date_ya b 
    ON a.date_time = DATEADD(b.date_time,1,'dd')
    WHERE rn = 1
    AND b.date_time NOT IN (SELECT date_time FROM date_ya1)
     )
,date_ya3 AS 
    (SELECT b.date_time,b.day_of_week AS wk ,a.holiday,0 AS holiday_day,9 AS rn,1 AS flg
    FROM date_ya1 a
    INNER JOIN 
    cmdm.dim_date_ya b 
    ON a.date_time = DATEADD(b.date_time,-1,'dd')
    WHERE rn1 = 1
    AND b.date_time NOT IN (SELECT date_time FROM date_ya2)
    AND b.date_time NOT IN (SELECT date_time FROM date_ya1)
    )
,date_ya4 AS 
    (SELECT date_time,day_of_week AS wk,0 AS holiday,0 AS holiday_day,day_of_week AS rn,1 AS flg 
    FROM cmdm.dim_date_ya WHERE day_of_week IN ('6','7') AND is_working_day = 1
    AND date_time NOT IN (SELECT date_time FROM date_ya1)
    AND date_time NOT IN (SELECT date_time FROM date_ya2)
    AND date_time NOT IN (SELECT date_time FROM date_ya3)
    )
,date_ya5 AS 
    (SELECT 
        date_time,7 AS wk,-1 AS holiday,0 AS holiday_day,7 AS rn,1 AS flg 
    FROM cmdm.dim_date_ya 
    WHERE day_of_week IN ('6') 
    AND is_working_day = 0
    AND DATEADD(date_time,1,'dd') IN (SELECT date_time FROM cmdm.dim_date_ya WHERE day_of_week IN ('7') AND is_working_day = 1)
    AND date_time NOT IN (SELECT date_time FROM date_ya1)
    AND date_time NOT IN (SELECT date_time FROM date_ya2)
    AND date_time NOT IN (SELECT date_time FROM date_ya3)
    AND date_time NOT IN (SELECT date_time FROM date_ya4)
    )

,date_ya AS 
    (SELECT date_time,wk,holiday,holiday_day,rn,flg FROM date_ya1
     UNION ALL
     SELECT date_time,wk,holiday,holiday_day,rn,flg FROM date_ya2
     UNION ALL
     SELECT date_time,wk,holiday,holiday_day,rn,flg FROM date_ya3
     UNION ALL
     SELECT date_time,wk,holiday,holiday_day,rn,flg FROM date_ya4
     UNION ALL
     SELECT date_time,wk,holiday,holiday_day,rn,flg FROM date_ya5
     )
,store_data AS 
    (SELECT
        store_code
        ,area_city_id
        ,CASE WHEN area_level = '一线城市' THEN 'a'
     WHEN area_level = '新一线城市' THEN 'b'
     WHEN area_level = '二线城市' THEN 'c'
     WHEN area_level = '三线城市' THEN 'd'
     WHEN area_level = '四线城市' THEN 'e'
     WHEN area_level = '五线城市' THEN 'f'
    ELSE 0 END AS area_level
        ,pro_id
        ,if(mj_store_id is not null,1,0) as mj
    FROM
        cmdm.dim_pub_store_basic
    WHERE
        ds = max_pt('cmdm.dim_pub_store_basic')
    AND store_type='大陆'   
    )
SELECT 
    a.ds,TO_CHAR(b.date_time,'yyyymmdd') AS flag,a.store_code,a.time_region,c.area_city_id,c.area_level,c.pro_id,c.mj,d.day_of_week
    ,b.rn,b.holiday,b.holiday_day,a.qty
FROM 
    table_base a
INNER JOIN 
    date_ya b
ON  a.flg = b.flg
AND DATEDIFF(b.date_time,TO_DATE(a.ds,'yyyymmdd'),'dd') <=13
AND a.ds <= TO_CHAR(b.date_time,'yyyymmdd')
INNER JOIN 
    store_data c 
ON  a.store_code = c.store_code
INNER JOIN 
    cmdm.dim_date_ya d
ON  a.ds = TO_CHAR(d.date_time,'yyyymmdd')
WHERE TO_CHAR(b.date_time,'yyyymmdd') <= {bizdate}
ORDER BY a.store_code,a.ds
""".format(bizdate = bizdate)
sql_dish = """
WITH table_base AS 
    (SELECT 
        a.store_code
        ,a.dish_type_children_code
        ,SUM(b.quantity) AS qty
        ,ds
        ,1 AS flg
    FROM
        (SELECT
            store_code,dish_type_children_code,mdm_dish_id
        FROM cmdm.dim_itm_dish
        WHERE is_delete = 'N' 
          AND dish_type IN ('1','2')
          AND ds = MAX_PT('cmdm.dim_itm_dish')
          AND dish_type_children_code IN ('-888','0301','0901','0902','0903','0904','1001',
                                '1002','1003','1101','1103','1104','1301','1402','1403',
                                '1406','1407','3452','4567','4568','4876','50','7789')
        ) a 
    INNER JOIN 
        (SELECT 
            dish_connect_stan_id,ds,store_code,SUM(quantity) AS quantity
        FROM edw_prd.dwd_trd_order_di 
        WHERE 
            ds >= '20200101'
        AND (is_combo_detail IS NULL OR is_combo_detail = 'N')
        AND dish_type IN ('1', '3', '4')
        AND pos_id IN (SELECT pos_id FROM edw_prd.dwd_trd_pos_bill_di WHERE ds >= '20200101' AND pay_status='2')
        GROUP BY dish_connect_stan_id,ds,store_code
        ) b
    ON a.mdm_dish_id=b.dish_connect_stan_id
    GROUP BY 
        a.store_code,a.dish_type_children_code,b.ds 
    )
,date_ya1 AS 
    (SELECT 
       date_time,day_of_week AS wk,other_holiday_type+10 AS holiday,1 AS holiday_day 
       ,ROW_NUMBER() OVER(PARTITION BY other_holiday_type,calendar_year ORDER BY date_time) AS rn 
       ,ROW_NUMBER() OVER(PARTITION BY other_holiday_type,calendar_year ORDER BY date_time DESC) AS rn1 
       ,1 AS flg
       FROM cmdm.dim_date_ya WHERE other_holiday_type NOT IN (1,8)
    UNION ALL 
    SELECT 
       a.date_time,a.day_of_week,a.holiday_type AS holiday,IF(b.holiday_name IS NOT NULL,1,0) AS holiday_day
       ,ROW_NUMBER() OVER(PARTITION BY holiday_type,calendar_year ORDER BY date_time) AS rn
       ,ROW_NUMBER() OVER(PARTITION BY holiday_type,calendar_year ORDER BY date_time DESC) AS rn1
       ,1 AS flg
    FROM cmdm.dim_date_ya a
    LEFT JOIN cmdm.dim_pub_day b
    ON TO_CHAR(a.date_time,'yyyy-mm-dd') = b.cur_day
    AND b.ys IN ('2020','2021','2022','2023','2024') AND b.holiday_name IN ('清明节','劳动节','端午节','中秋节','国庆节','元旦','春节')
    WHERE a.holiday_type IN ('3','4','5','6','7','10','8','9')  
    )
,date_ya2 AS 
     (SELECT b.date_time,b.day_of_week AS wk ,a.holiday,0 AS holiday_day,0 AS rn,1 AS flg
    FROM date_ya1 a
    INNER JOIN 
    cmdm.dim_date_ya b 
    ON a.date_time = DATEADD(b.date_time,1,'dd')
    WHERE rn = 1
    AND b.date_time NOT IN (SELECT date_time FROM date_ya1)
     )
,date_ya3 AS 
    (SELECT b.date_time,b.day_of_week AS wk ,a.holiday,0 AS holiday_day,9 AS rn,1 AS flg
    FROM date_ya1 a
    INNER JOIN 
    cmdm.dim_date_ya b 
    ON a.date_time = DATEADD(b.date_time,-1,'dd')
    WHERE rn1 = 1
    AND b.date_time NOT IN (SELECT date_time FROM date_ya2)
    AND b.date_time NOT IN (SELECT date_time FROM date_ya1)
    )
,date_ya4 AS 
    (SELECT date_time,day_of_week AS wk,0 AS holiday,0 AS holiday_day,day_of_week AS rn,1 AS flg 
    FROM cmdm.dim_date_ya WHERE day_of_week IN ('6','7') AND is_working_day = 1
    AND date_time NOT IN (SELECT date_time FROM date_ya1)
    AND date_time NOT IN (SELECT date_time FROM date_ya2)
    AND date_time NOT IN (SELECT date_time FROM date_ya3)
    )
,date_ya5 AS 
    (SELECT 
        date_time,7 AS wk,-1 AS holiday,0 AS holiday_day,7 AS rn,1 AS flg 
    FROM cmdm.dim_date_ya 
    WHERE day_of_week IN ('6') 
    AND is_working_day = 0
    AND DATEADD(date_time,1,'dd') IN (SELECT date_time FROM cmdm.dim_date_ya WHERE day_of_week IN ('7') AND is_working_day = 1)
    AND date_time NOT IN (SELECT date_time FROM date_ya1)
    AND date_time NOT IN (SELECT date_time FROM date_ya2)
    AND date_time NOT IN (SELECT date_time FROM date_ya3)
    AND date_time NOT IN (SELECT date_time FROM date_ya4)
    )

,date_ya AS 
    (SELECT date_time,wk,holiday,holiday_day,rn,flg FROM date_ya1
     UNION ALL
     SELECT date_time,wk,holiday,holiday_day,rn,flg FROM date_ya2
     UNION ALL
     SELECT date_time,wk,holiday,holiday_day,rn,flg FROM date_ya3
     UNION ALL
     SELECT date_time,wk,holiday,holiday_day,rn,flg FROM date_ya4
     UNION ALL
     SELECT date_time,wk,holiday,holiday_day,rn,flg FROM date_ya5
     )
,store_data AS 
    (SELECT
        store_code
        ,area_city_id
        ,CASE WHEN area_level = '一线城市' THEN 'a'
     WHEN area_level = '新一线城市' THEN 'b'
     WHEN area_level = '二线城市' THEN 'c'
     WHEN area_level = '三线城市' THEN 'd'
     WHEN area_level = '四线城市' THEN 'e'
     WHEN area_level = '五线城市' THEN 'f'
    ELSE 0 END AS area_level
        ,pro_id
        ,if(mj_store_id is not null,1,0) as mj
    FROM
        cmdm.dim_pub_store_basic
    WHERE
        ds = max_pt('cmdm.dim_pub_store_basic')
    AND store_type='大陆'   
    )
SELECT 
    a.ds,TO_CHAR(b.date_time,'yyyymmdd') AS flag,a.store_code,a.dish_type_children_code,c.area_city_id,c.area_level,c.pro_id,c.mj,d.day_of_week
    ,b.rn,b.holiday,b.holiday_day,a.qty
FROM 
    table_base a
INNER JOIN 
    date_ya b
ON  a.flg = b.flg
AND DATEDIFF(b.date_time,TO_DATE(a.ds,'yyyymmdd'),'dd') <=13
AND a.ds <= TO_CHAR(b.date_time,'yyyymmdd')
INNER JOIN 
    store_data c 
ON  a.store_code = c.store_code
INNER JOIN 
    cmdm.dim_date_ya d
ON  a.ds = TO_CHAR(d.date_time,'yyyymmdd')
WHERE TO_CHAR(b.date_time,'yyyymmdd') <= {bizdate}
ORDER BY a.store_code,a.ds
""".format(bizdate = bizdate)
sql_tab_pred = """
WITH date_ya1 AS 
    (SELECT 
       date_time,day_of_week AS wk,other_holiday_type+10 AS holiday,1 AS holiday_day 
       ,ROW_NUMBER() OVER(PARTITION BY other_holiday_type,calendar_year ORDER BY date_time) AS rn 
       ,ROW_NUMBER() OVER(PARTITION BY other_holiday_type,calendar_year ORDER BY date_time DESC) AS rn1 
       ,1 AS flg
       FROM cmdm.dim_date_ya WHERE other_holiday_type NOT IN (1,8)
    UNION ALL 
    SELECT 
       a.date_time,a.day_of_week,a.holiday_type AS holiday,IF(b.holiday_name IS NOT NULL,1,0) AS holiday_day
       ,ROW_NUMBER() OVER(PARTITION BY holiday_type,calendar_year ORDER BY date_time) AS rn
       ,ROW_NUMBER() OVER(PARTITION BY holiday_type,calendar_year ORDER BY date_time DESC) AS rn1
       ,1 AS flg
    FROM cmdm.dim_date_ya a
    LEFT JOIN cmdm.dim_pub_day b
    ON TO_CHAR(a.date_time,'yyyy-mm-dd') = b.cur_day
    AND b.ys IN ('2020','2021','2022','2023','2024') AND b.holiday_name IN ('清明节','劳动节','端午节','中秋节','国庆节','元旦','春节')
    WHERE a.holiday_type IN ('3','4','5','6','7','10','8','9')  
    )
,date_ya4 AS 
    (SELECT date_time,day_of_week AS wk,0 AS holiday,0 AS holiday_day,day_of_week AS rn,1 AS flg 
    FROM cmdm.dim_date_ya WHERE day_of_week IN ('6','7') AND is_working_day = 1
    AND date_time NOT IN (SELECT date_time FROM date_ya1)
    )
,date_ya5 AS 
    (SELECT 
        date_time,7 AS wk,-1 AS holiday,0 AS holiday_day,7 AS rn,1 AS flg 
    FROM cmdm.dim_date_ya 
    WHERE day_of_week IN ('6') 
    AND is_working_day = 0
    AND DATEADD(date_time,1,'dd') IN (SELECT date_time FROM cmdm.dim_date_ya WHERE day_of_week IN ('7') AND is_working_day = 1)
    AND date_time NOT IN (SELECT date_time FROM date_ya1)
    AND date_time NOT IN (SELECT date_time FROM date_ya4)
    )

,date_ya AS 
    (SELECT date_time,wk,holiday,holiday_day,rn,flg FROM date_ya1
     UNION ALL
     SELECT date_time,wk,holiday,holiday_day,rn,flg FROM date_ya4
     UNION ALL
     SELECT date_time,wk,holiday,holiday_day,rn,flg FROM date_ya5
     )
,store_data AS 
    (SELECT
        store_code
        ,area_city_id
        ,CASE WHEN area_level = '一线城市' THEN 'a'
     WHEN area_level = '新一线城市' THEN 'b'
     WHEN area_level = '二线城市' THEN 'c'
     WHEN area_level = '三线城市' THEN 'd'
     WHEN area_level = '四线城市' THEN 'e'
     WHEN area_level = '五线城市' THEN 'f'
    ELSE 0 END AS area_level
        ,pro_id
        ,if(mj_store_id is not null,1,0) as mj
    FROM
        cmdm.dim_pub_store_basic
    WHERE
        ds = max_pt('cmdm.dim_pub_store_basic')
    AND store_type='大陆'   
    )
,table_base1 AS 
    (SELECT   
        store_code
        ,ds
        ,if(time_region!="22:00-(次)07:59","day","night") AS time_region
        ,sum(busi_table_cou) as qty
        ,1 AS flg
    FROM 
        edw_prd.dwd_trd_pos_bill_di 
    WHERE  ds <= {bizdate} AND ds >= TO_CHAR(DATEADD(TO_DATE({bizdate},'yyyymmdd'),-13,'dd'),'yyyymmdd')
    AND ds IN (SELECT TO_CHAR(date_time,'yyyymmdd') FROM cmdm.dim_date_ya WHERE day_of_week >= 6)
    AND pay_status=2
    GROUP BY store_code,ds,if(time_region!="22:00-(次)07:59","day","night")
    )
,table_base AS 
  (SELECT store_code,time_region,median(qty) med,1 AS flg FROM table_base1 GROUP BY store_code,time_region
  )
SELECT TO_CHAR(a.date_time,'yyyymmdd') AS ds,b.store_code,b.time_region,c.area_city_id,c.area_level,c.pro_id,c.mj,a.rn,a.holiday,a.holiday_day
    ,b.med
FROM date_ya a
INNER JOIN table_base b ON a.flg = b.flg
INNER JOIN store_data c ON b.store_code = c.store_code
WHERE a.date_time >= DATEADD(TO_DATE({bizdate},'yyyymmdd'),1,'dd')
AND a.date_time < DATEADD(TO_DATE({bizdate},'yyyymmdd'),25,'dd')
""".format(bizdate = bizdate)
sql_income_pred = """
WITH date_ya1 AS 
    (SELECT 
       date_time,day_of_week AS wk,other_holiday_type+10 AS holiday,1 AS holiday_day 
       ,ROW_NUMBER() OVER(PARTITION BY other_holiday_type,calendar_year ORDER BY date_time) AS rn 
       ,ROW_NUMBER() OVER(PARTITION BY other_holiday_type,calendar_year ORDER BY date_time DESC) AS rn1 
       ,1 AS flg
       FROM cmdm.dim_date_ya WHERE other_holiday_type NOT IN (1,8)
    UNION ALL 
    SELECT 
       a.date_time,a.day_of_week,a.holiday_type AS holiday,IF(b.holiday_name IS NOT NULL,1,0) AS holiday_day
       ,ROW_NUMBER() OVER(PARTITION BY holiday_type,calendar_year ORDER BY date_time) AS rn
       ,ROW_NUMBER() OVER(PARTITION BY holiday_type,calendar_year ORDER BY date_time DESC) AS rn1
       ,1 AS flg
    FROM cmdm.dim_date_ya a
    LEFT JOIN cmdm.dim_pub_day b
    ON TO_CHAR(a.date_time,'yyyy-mm-dd') = b.cur_day
    AND b.ys IN ('2020','2021','2022','2023','2024') AND b.holiday_name IN ('清明节','劳动节','端午节','中秋节','国庆节','元旦','春节')
    WHERE a.holiday_type IN ('3','4','5','6','7','10','8','9')   
    )
,date_ya2 AS 
     (SELECT b.date_time,b.day_of_week AS wk ,a.holiday,0 AS holiday_day,0 AS rn,1 AS flg
    FROM date_ya1 a
    INNER JOIN 
    cmdm.dim_date_ya b 
    ON a.date_time = DATEADD(b.date_time,1,'dd')
    WHERE rn = 1
    AND b.date_time NOT IN (SELECT date_time FROM date_ya1)
     )
,date_ya3 AS 
    (SELECT b.date_time,b.day_of_week AS wk ,a.holiday,0 AS holiday_day,9 AS rn,1 AS flg
    FROM date_ya1 a
    INNER JOIN 
    cmdm.dim_date_ya b 
    ON a.date_time = DATEADD(b.date_time,-1,'dd')
    WHERE rn1 = 1
    AND b.date_time NOT IN (SELECT date_time FROM date_ya2)
    AND b.date_time NOT IN (SELECT date_time FROM date_ya1)
    )
,date_ya4 AS 
    (SELECT date_time,day_of_week AS wk,0 AS holiday,0 AS holiday_day,day_of_week AS rn,1 AS flg 
    FROM cmdm.dim_date_ya WHERE day_of_week IN ('6','7') AND is_working_day = 1
    AND date_time NOT IN (SELECT date_time FROM date_ya1)
    AND date_time NOT IN (SELECT date_time FROM date_ya2)
    AND date_time NOT IN (SELECT date_time FROM date_ya3)
    )
,date_ya5 AS 
    (SELECT 
        date_time,7 AS wk,-1 AS holiday,0 AS holiday_day,7 AS rn,1 AS flg 
    FROM cmdm.dim_date_ya 
    WHERE day_of_week IN ('6') 
    AND is_working_day = 0
    AND DATEADD(date_time,1,'dd') IN (SELECT date_time FROM cmdm.dim_date_ya WHERE day_of_week IN ('7') AND is_working_day = 1)
    AND date_time NOT IN (SELECT date_time FROM date_ya1)
    AND date_time NOT IN (SELECT date_time FROM date_ya2)
    AND date_time NOT IN (SELECT date_time FROM date_ya3)
    AND date_time NOT IN (SELECT date_time FROM date_ya4)
    )

,date_ya AS 
    (SELECT date_time,wk,holiday,holiday_day,rn,flg FROM date_ya1
     UNION ALL
     SELECT date_time,wk,holiday,holiday_day,rn,flg FROM date_ya2
     UNION ALL
     SELECT date_time,wk,holiday,holiday_day,rn,flg FROM date_ya3
     UNION ALL
     SELECT date_time,wk,holiday,holiday_day,rn,flg FROM date_ya4
     UNION ALL
     SELECT date_time,wk,holiday,holiday_day,rn,flg FROM date_ya5
     )
,store_data AS 
    (SELECT
        store_code
        ,area_city_id
        ,CASE WHEN area_level = '一线城市' THEN 'a'
     WHEN area_level = '新一线城市' THEN 'b'
     WHEN area_level = '二线城市' THEN 'c'
     WHEN area_level = '三线城市' THEN 'd'
     WHEN area_level = '四线城市' THEN 'e'
     WHEN area_level = '五线城市' THEN 'f'
    ELSE 0 END AS area_level
        ,pro_id
        ,if(mj_store_id is not null,1,0) as mj
    FROM
        cmdm.dim_pub_store_basic
    WHERE
        ds = max_pt('cmdm.dim_pub_store_basic')
    AND store_type='大陆'   
    )
,table_base AS 
    (SELECT
        store_code,
        time_region,
        median(buss_income_total) AS med,
        1 AS flg
    FROM alg_prd.ods_forecast_sale_basedata_di
    WHERE  ds <= {bizdate} AND ds >= TO_CHAR(DATEADD(TO_DATE({bizdate},'yyyymmdd'),-13,'dd'),'yyyymmdd')
    AND ds IN (SELECT TO_CHAR(date_time,'yyyymmdd') FROM cmdm.dim_date_ya WHERE day_of_week >= 6)
    GROUP BY store_code,time_region
    )
SELECT TO_CHAR(a.date_time,'yyyymmdd') AS ds,b.store_code,b.time_region,c.area_city_id,c.area_level,c.pro_id,c.mj,a.rn,a.holiday,a.holiday_day
    ,b.med
FROM date_ya a
INNER JOIN table_base b ON a.flg = b.flg
INNER JOIN store_data c ON b.store_code = c.store_code
WHERE a.date_time >= DATEADD(TO_DATE({bizdate},'yyyymmdd'),1,'dd')
AND a.date_time < DATEADD(TO_DATE({bizdate},'yyyymmdd'),6,'dd') 
""".format(bizdate = bizdate)
sql_dish_pred = """
WITH date_ya1 AS 
    (SELECT 
       date_time,day_of_week AS wk,other_holiday_type+10 AS holiday,1 AS holiday_day 
       ,ROW_NUMBER() OVER(PARTITION BY other_holiday_type,calendar_year ORDER BY date_time) AS rn 
       ,ROW_NUMBER() OVER(PARTITION BY other_holiday_type,calendar_year ORDER BY date_time DESC) AS rn1 
       ,1 AS flg
       FROM cmdm.dim_date_ya WHERE other_holiday_type NOT IN (1,8)
    UNION ALL 
    SELECT 
       a.date_time,a.day_of_week,a.holiday_type AS holiday,IF(b.holiday_name IS NOT NULL,1,0) AS holiday_day
       ,ROW_NUMBER() OVER(PARTITION BY holiday_type,calendar_year ORDER BY date_time) AS rn
       ,ROW_NUMBER() OVER(PARTITION BY holiday_type,calendar_year ORDER BY date_time DESC) AS rn1
       ,1 AS flg
    FROM cmdm.dim_date_ya a
    LEFT JOIN cmdm.dim_pub_day b
    ON TO_CHAR(a.date_time,'yyyy-mm-dd') = b.cur_day
    AND b.ys IN ('2020','2021','2022','2023','2024') AND b.holiday_name IN ('清明节','劳动节','端午节','中秋节','国庆节','元旦','春节')
    WHERE a.holiday_type IN ('3','4','5','6','7','10','8','9')    
    )
,date_ya2 AS 
     (SELECT b.date_time,b.day_of_week AS wk ,a.holiday,0 AS holiday_day,0 AS rn,1 AS flg
    FROM date_ya1 a
    INNER JOIN 
    cmdm.dim_date_ya b 
    ON a.date_time = DATEADD(b.date_time,1,'dd')
    WHERE rn = 1
    AND b.date_time NOT IN (SELECT date_time FROM date_ya1)
     )
,date_ya3 AS 
    (SELECT b.date_time,b.day_of_week AS wk ,a.holiday,0 AS holiday_day,9 AS rn,1 AS flg
    FROM date_ya1 a
    INNER JOIN 
    cmdm.dim_date_ya b 
    ON a.date_time = DATEADD(b.date_time,-1,'dd')
    WHERE rn1 = 1
    AND b.date_time NOT IN (SELECT date_time FROM date_ya2)
    AND b.date_time NOT IN (SELECT date_time FROM date_ya1)
    )
,date_ya4 AS 
    (SELECT date_time,day_of_week AS wk,0 AS holiday,0 AS holiday_day,day_of_week AS rn,1 AS flg 
    FROM cmdm.dim_date_ya WHERE day_of_week IN ('6','7') AND is_working_day = 1
    AND date_time NOT IN (SELECT date_time FROM date_ya1)
    AND date_time NOT IN (SELECT date_time FROM date_ya2)
    AND date_time NOT IN (SELECT date_time FROM date_ya3)
    )
,date_ya5 AS 
    (SELECT 
        date_time,7 AS wk,-1 AS holiday,0 AS holiday_day,7 AS rn,1 AS flg 
    FROM cmdm.dim_date_ya 
    WHERE day_of_week IN ('6') 
    AND is_working_day = 0
    AND DATEADD(date_time,1,'dd') IN (SELECT date_time FROM cmdm.dim_date_ya WHERE day_of_week IN ('7') AND is_working_day = 1)
    AND date_time NOT IN (SELECT date_time FROM date_ya1)
    AND date_time NOT IN (SELECT date_time FROM date_ya2)
    AND date_time NOT IN (SELECT date_time FROM date_ya3)
    AND date_time NOT IN (SELECT date_time FROM date_ya4)
    )

,date_ya AS 
    (SELECT date_time,wk,holiday,holiday_day,rn,flg FROM date_ya1
     UNION ALL
     SELECT date_time,wk,holiday,holiday_day,rn,flg FROM date_ya2
     UNION ALL
     SELECT date_time,wk,holiday,holiday_day,rn,flg FROM date_ya3
     UNION ALL
     SELECT date_time,wk,holiday,holiday_day,rn,flg FROM date_ya4
     UNION ALL
     SELECT date_time,wk,holiday,holiday_day,rn,flg FROM date_ya5
     )
,store_data AS 
    (SELECT
        store_code
        ,area_city_id
        ,CASE WHEN area_level = '一线城市' THEN 'a'
     WHEN area_level = '新一线城市' THEN 'b'
     WHEN area_level = '二线城市' THEN 'c'
     WHEN area_level = '三线城市' THEN 'd'
     WHEN area_level = '四线城市' THEN 'e'
     WHEN area_level = '五线城市' THEN 'f'
    ELSE 0 END AS area_level
        ,pro_id
        ,if(mj_store_id is not null,1,0) as mj
    FROM
        cmdm.dim_pub_store_basic
    WHERE
        ds = max_pt('cmdm.dim_pub_store_basic')
    AND store_type='大陆'   
    )
,table_base1 AS 
    (SELECT 
        a.store_code
        ,a.dish_type_children_code
        ,SUM(b.quantity) AS qty
        ,ds
        ,1 AS flg
    FROM
        (SELECT
            store_code,dish_type_children_code,mdm_dish_id
        FROM cmdm.dim_itm_dish
        WHERE is_delete = 'N' 
          AND dish_type IN ('1','2')
          AND ds = max_pt('cmdm.dim_itm_dish')
          AND dish_type_children_code IN ('-888','0301','0901','0902','0903','0904','1001',
                                '1002','1003','1101','1103','1104','1301','1402','1403',
                                '1406','1407','3452','4567','4568','4876','50','7789')
        ) a 
    INNER JOIN 
        (SELECT 
            dish_connect_stan_id,ds,store_code,SUM(quantity) AS quantity
        FROM edw_prd.dwd_trd_order_di 
        WHERE  ds <= {bizdate} AND ds >= TO_CHAR(DATEADD(TO_DATE({bizdate},'yyyymmdd'),-13,'dd'),'yyyymmdd')
        AND ds IN (SELECT TO_CHAR(date_time,'yyyymmdd') FROM cmdm.dim_date_ya WHERE day_of_week >= 6)
        AND (is_combo_detail IS NULL OR is_combo_detail = 'N')
        AND dish_type IN ('1', '3', '4')
        AND pos_id IN (SELECT pos_id FROM edw_prd.dwd_trd_pos_bill_di WHERE ds >= '20220917' AND pay_status='2')
        GROUP BY dish_connect_stan_id,ds,store_code
        ) b
    ON a.mdm_dish_id=b.dish_connect_stan_id
    GROUP BY 
        a.store_code,a.dish_type_children_code,b.ds 
    )
,table_base AS 
  (SELECT store_code,dish_type_children_code,median(qty) med,1 AS flg FROM table_base1 GROUP BY store_code,dish_type_children_code
  )
SELECT TO_CHAR(a.date_time,'yyyymmdd') AS ds,b.store_code,b.dish_type_children_code,c.area_city_id,c.area_level,c.pro_id,c.mj,a.rn,a.holiday,a.holiday_day
    ,b.med
FROM date_ya a
INNER JOIN table_base b ON a.flg = b.flg
INNER JOIN store_data c ON b.store_code = c.store_code
WHERE a.date_time >= DATEADD(TO_DATE({bizdate},'yyyymmdd'),1,'dd')
AND a.date_time < DATEADD(TO_DATE({bizdate},'yyyymmdd'),6,'dd')
""".format(bizdate = bizdate)


def read(sql):
    reader = o.execute_sql(sql).open_reader()
    data = [] 
    for record in reader:
        data.append([record[i] for i in range(len(record))])
    df = pd.DataFrame(data)
    return df

def pred(df_base,df_pred,type,name):
    df_pred.columns=["ds","store_code","class","city","city_level","province","mj","rn","holiday","holiday_day","med"]
    df_pred["mj"]=df_pred["mj"].astype("int")
    df_pred["holiday"]=df_pred["holiday"].astype("int")
    df_pred["holiday_day"]=df_pred["holiday_day"].astype("int")
    df_pred["rn"]=df_pred["rn"].astype("int")

    df_base.columns=["ds","flag","store_code","class","city","city_level","province","mj","wk","rn","holiday","holiday_day","y"]
    df_base["y"]=df_base["y"].astype(type)
    df_base1 = df_base[df_base["wk"]>=6][["y","class","flag","store_code"]]
    df_base1 = df_base1.groupby(["flag","store_code","class"])["y"].median()
    df = df_base[df_base["ds"]==df_base["flag"]]
    df = df.merge(df_base1, on=['flag', 'store_code',"class"], how='left')
    df["mj"]=df["mj"].astype("int")
    df["holiday"]=df["holiday"].astype("int")
    df["holiday_day"]=df["holiday_day"].astype("int")
    df["rn"]=df["rn"].astype("int")
    df.columns=["ds","flag","store_code","class","city","city_level","province","mj","wk","rn","holiday","holiday_day","y","med"]
    df = df.fillna(0,inplace=False)

    #特征转码
    dic_store = {}
    dic_city = {}
    dic_level = {}
    dic_province = {}
    dic_class = {}
    l_a = list(df["store_code"].unique())
    for i in range(len(l_a)):
        dic_store[l_a[i]]=i
    l = list(df["city"].unique())
    for i in range(len(l)):
        dic_city[l[i]]=i
    l = list(df["city_level"].unique())
    for i in range(len(l)):
        dic_level[l[i]]=i
    l = list(df["province"].unique())
    for i in range(len(l)):
        dic_province[l[i]]=i
    l = list(df["class"].unique())
    for i in range(len(l)):
        dic_class[l[i]]=i

    df["store_code"]=df["store_code"].apply(lambda x:dic_store[x])
    df["city"]=df["city"].apply(lambda x:dic_city[x])
    df["city_level"]=df["city_level"].apply(lambda x:dic_level[x])
    df["province"]=df["province"].apply(lambda x:dic_province[x])
    df["class"]=df["class"].apply(lambda x:dic_class[x])
    x = df[["store_code","class","city","city_level","province","mj","holiday","holiday_day","rn","med"]]
    y = list(df["y"])


    #lgb模型
    early_stopping_rounds = 1000
    eval_metric = 'mse'
    lgb_model = LGBMRegressor(boosting_type='gbdt',
                              objective='regression',
                              n_estimators=5000,
                              feature_fraction=0.8,
                              bagging_fraction=0.8,
                              learning_rate=0.01,
                              max_depth=7,
                              num_leaves=2**10-1,
                              reg_alpha=0.01,
                              reg_lambda=0.01,
                              n_jobs=15,
                              metric='mse')
    lgb_model.fit(x, y,verbose=200,
                      early_stopping_rounds=early_stopping_rounds,
                      eval_set=[(x, y)], 
                      categorical_feature = ["store_code","class","city","city_level","province","holiday","holiday_day","rn"],
                      eval_metric=eval_metric
                      )
    joblib.dump(lgb_model, 'modle_'+name+bizdate+'.pkl')
    lgb_model.n_estimators= lgb_model.best_iteration_

    df_store = pd.DataFrame(l_a)
    df_store.columns = ["store_code"]    
    df_pred = df_pred.merge(df_store, on=['store_code'], how='inner')
    log = "store_code:"+df_pred["store_code"]+"-class:"+df_pred["class"]+"-city:"+df_pred["city"]+"-city_level:"+df_pred["city_level"]+"-province:"+df_pred["province"]+"-mj:"+df_pred["mj"].astype("str")+"-holiday:"+df_pred["holiday"].astype("str")+"-holiday_day:"+df_pred["holiday_day"].astype("str")+"-med:"+df_pred["med"].astype("str")+"-rn:"+df_pred["rn"].astype("str")
    logs = list(log)
    key = df_pred["store_code"]+"|"+df_pred["class"]+"|"+df_pred["ds"]
    keys = list(key)
    df_pred["store_code"]=df_pred["store_code"].apply(lambda x:dic_store[x])
    df_pred["city"]=df_pred["city"].apply(lambda x:dic_city[x])
    df_pred["city_level"]=df_pred["city_level"].apply(lambda x:dic_level[x])
    df_pred["province"]=df_pred["province"].apply(lambda x:dic_province[x])
    df_pred["class"]=df_pred["class"].apply(lambda x:dic_class[x])
    x_pred = df_pred[["store_code","class","city","city_level","province","mj","holiday","holiday_day","rn","med"]]
    y_pred=lgb_model.predict(x_pred)
    cnt= len(y_pred)
    list1 = []
    for i in range(cnt):
        if y_pred[i]>0:
            list2 = keys[i].split('|')
            list2.append(y_pred[i])
            list2.append(logs[i])
            list2.append('modle_'+name+bizdate+'.pkl')
            list1.append(list2)
    return list1

###############################################################################################
flag = read(sql_tab_pred)

if not flag.empty:
    df_tab_base = read(sql_tab)
    df_tab_pred = read(sql_tab_pred)
    list1 = pred(df_tab_base,df_tab_pred,int,'tab')
    #删除目标分区
    table = o.get_table('alg_prd.dwd_forecast_table_model_di')
    table.delete_partition('ds='+bizdate+',source=holiday', if_exists=True)  # 存在的时候才删除
    o.write_table('alg_prd.dwd_forecast_table_model_di', list1, partition='ds='+bizdate+',source=holiday', create_partition=True)

    #df_income_base = read(sql_income)
    #df_income_pred = read(sql_income_pred)
    #list2 = pred(df_income_base,df_income_pred,float,'income')
    ##删除目标分区
    #table = o.get_table('alg_prd.dwd_forecast_sale_model_di')
    #table.delete_partition('ds='+bizdate+',source=holiday', if_exists=True)  # 存在的时候才删除
    #o.write_table('alg_prd.dwd_forecast_sale_model_di', list2, partition='ds='+bizdate+',source=holiday', create_partition=True)

    #df_dish_base = read(sql_dish)
    #df_dish_pred = read(sql_dish_pred)
    #list3 = pred(df_dish_base,df_dish_pred,float,'dish')
    ##删除目标分区
    #table = o.get_table('alg_prd.dwd_forecast_dish_calssify_model_di')
    #table.delete_partition('ds='+bizdate+',source=holiday', if_exists=True)  # 存在的时候才删除
    #o.write_table('alg_prd.dwd_forecast_dish_calssify_model_di', list3, partition='ds='+bizdate+',source=holiday', create_partition=True)
    print("success")
else:
    print("skip")



