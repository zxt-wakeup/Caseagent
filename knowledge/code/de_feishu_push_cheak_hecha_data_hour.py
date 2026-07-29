##@resource_reference{"font_msyh.zip"}
##@resource_reference{"pdf2img-1.0-SNAPSHOT.jar"}
import os
import importlib, sys

importlib.reload(sys)
from odps import ODPS
import time
import datetime
from datetime import timedelta
import hashlib
import requests
import sys
import json
import logging
import traceback
import csv
import uuid
import pandas as pd
from odps import options
from datetime import datetime,timedelta
import subprocess


from reportlab.lib.colors import HexColor
from reportlab.lib.enums import TA_CENTER
from reportlab.platypus import Paragraph, SimpleDocTemplate, Table, TableStyle, BaseDocTemplate, Frame, PageTemplate
from reportlab.lib.units import inch, mm, cm
from reportlab.lib import colors
from reportlab.lib.styles import getSampleStyleSheet, ParagraphStyle
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont

current_time_str = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
print(current_time_str)

options.tunnel.use_instance_tunnel = True
options.tunnel.limit_instance_tunnel = False


# importlib.reload(sys)
# sys.path.append(os.path.dirname(os.path.abspath('pdf2img-1.0-SNAPSHOT.jar')))
# sys.path.append(os.path.dirname(os.path.abspath('font_msyh.zip')))
# os.system('mkdir -p /tmp/region/')
# os.system('mv font_msyh.zip font_msyh')
# sys.path.append('/tmp/region/')
# os.system('mv pdf2img-1.0-SNAPSHOT.jar /tmp/region/')

# # 注册引入字体
# pdfmetrics.registerFont(TTFont('hei', 'font_msyh'))

# current_temp_path = '/tmp/region/'
# pdf_name = 'hecha_check.pdf'


# # 设置模板样式
# def table_model(pdf_data):
#     # 设置PDF列宽
#     width=8.2 # 总宽度
#     colWidths = (width / len(pdf_data[0])) * inch # 每列的宽度
#     dis_list = []
#     # i = 1
#     for x in pdf_data:
#         dis_list.append(x)
#     # 设置单元格格式坐标维（列，行）
#     style = [
#         ('FONTNAME', (0, 0), (-1, -1), 'hei'), # 设置字体样式
#         ('FONTSIZE',(0, 0), (-1, 0),14), # 设置首行字体大小
#         ('FONTSIZE', (0, 1), (-1, -1),12), # 设置字体大小
#         ('BACKGROUND', (0, 0), (-1, 0), HexColor('#2468a2')), # 设置第一行背景色
#         # 设置合并单元格
#         # ('SPAN', (0, 1), (0, 9)),
#         # ('SPAN', (1, 1), (1, 5)),
#         # ('SPAN', (1, 6), (1, 9)),
#         # 设置上下居中
#         ('VALIGN', (0, 0), (-1, -1), 'MIDDLE'), #
#         # 设置左右居中
#         ('ALIGN', (0, 0), (-1, -1), 'CENTER'),
#         # ('ALIGN', (2, 1), (-1, -1), 'RIGHT'),

#         ('LINEBEFORE', (0, 0), (0, -1), 0.1, colors.black), # 设置表格左边线颜色为灰色，线宽0.1
#         # 字体颜色
#         ('TEXTCOLOR', (0, 0), (-1, 0), colors.white), # 设置第一列颜色
#         # 网格颜色
#         ('GRID', (0, 0), (-1, -1), 0.5, colors.black), # 设置表格框线为黑色，线宽为0.5
#     ]

#     component_table = Table(dis_list, colWidths=colWidths,style=style)
#     component_table.hAlign=1
#     return component_table

def get_df(sql):
    o = ODPS(access_id='LTAI5tHR2kA15sReE43dyBzd',
             # 登陆账号
             secret_access_key='ivet83K57dGWyulGw2bbmtXb7HdGFB',
             # 登陆密码
             project='uat',
             # odps上的项目名称
             endpoint='http://service.cn-beijing.maxcompute.aliyun.com/api')  # 官方提供的接口
    data = []
    with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
        data = reader.to_pandas()
    get_df = pd.DataFrame(data)
    return get_df

# def myMainPageFrame(canvas, doc):
#     "The page frame used for all PDF documents."
#     canvas.saveState()
#     canvas.setFont('hei', 9)
#     pageNumber = canvas.getPageNumber()
#     # if pageNumber > 0:
#     #     canvas.drawString(10*cm, cm, str(pageNumber))
#     canvas.restoreState()

# # 创建PDF类
# class MyDocTemplate(BaseDocTemplate):
#     "The document template used for all PDF documents."
#     _invalidInitArgs = ('pageTemplates')
#     def __init__(self, filename,lenth,**kw):
#         height = lenth*0.83
#         frame1 = Frame(x1=0*mm, y1=0*mm, width=21*cm, height=height*cm,leftPadding=1*mm)
#         self.allowSplitting = 0
#         BaseDocTemplate.__init__(self, filename,topMargin=5*mm,)
#         template = PageTemplate('normal', [frame1],myMainPageFrame,pagesize=(21*cm,height*cm))#
#         self.addPageTemplates(template)


# def data2pdf(pdf_data,doc_name):
#     Style = getSampleStyleSheet()
#     Style.add(ParagraphStyle(fontName='hei', name='hei', leading=30, fontSize=9))  # 自己增加新注册字体
#     # leading  # 此属性是设置行距
#     # spaceAfter 段落间距
#     # TA_CENTER 文本居中
#     table_title_style = ParagraphStyle(name='TableTitleStyle',fontName='hei',fontSize=20,leading=30,spaceAfter=10,alignment=TA_CENTER,)

#     z = table_model(pdf_data)
#     print(z)

#     lenth = len(pdf_data)+3
#     print(lenth)
#     pdf = MyDocTemplate(doc_name,lenth)
#     pdf.multiBuild([Paragraph(str(todayhh)+'订货量',table_title_style),z])


# # 读取dataworks临时目录中的文件，上传飞书云端，并获取img_key
# def get_imgkey(pdfpath,pdfname,data_list):
#     # 将数据写入pdf中
#     doc_name = pdfpath+pdfname
#     data2pdf(data_list,doc_name)
#     # pdf写入完成后，对datawork进行截图并上传云端
#     execute = "java -jar /tmp/region/pdf2img-1.0-SNAPSHOT.jar {} {}".format(pdfpath,pdfname)
#     output = subprocess.Popen(execute, shell=True, stdout=subprocess.PIPE)
#     res = str(output.stdout.read(), 'utf-8')
#     res_list=res.split('\n') 
#     return res_list[1]


class sendMsg():
    def __init__(self, url):
        self.url = url

    def send_feishu_group(self, data):
        # webhook
        header = {
            "Content-type": "application/json; charset=utf-8"
        }
        
        max_retries = 3
        retry_delay = 1  # 初始延迟时间（秒）
        
        for attempt in range(max_retries):
            try:
                res = requests.post(self.url, data, headers=header)
                
                if res.status_code == 200:
                    print(f"消息发送成功，状态码: {res.status_code}")
                    return 'ok'
                else:
                    print(f"请求失败，尝试第 {attempt + 1}/{max_retries} 次")
                    print(f"客户端错误，状态码: {res.status_code}")
                    print(f"请求URL: {self.url}")
                    print(f"响应内容: {res.text}")
                    try:
                        error_detail = res.json()
                        print(f"错误详情: {error_detail}")
                    except:
                        pass
            except:
                pass   
            # 如果不是最后一次尝试，则等待后重试
            if attempt < max_retries - 1:
                # 指数退避策略：每次重试等待时间加倍
                print(f"等待 {retry_delay} 秒后重试...")
                time.sleep(retry_delay)

    def gen_feishu_msg(self, list_data, todayhh):
        
        # data = {
        #     "msg_type": "post",
        #     "content": {
        #         "post": {
        #             "zh_cn": {
        #                 "title": f"核查数据准确性校验 {todayhh}",
        #                 "content": list_data
        #             }
        #         }
        #     }
        # }

        data = {
        "msg_type": "interactive",
        "card": {
                "schema": "2.0",
                "config": {
                    "update_multi": True,
                    "locales": [
                        "en_us"
                    ],
                    "style": {
                        "text_size": {
                            "normal_v2": {
                                "default": "normal",
                                "pc": "normal",
                                "mobile": "heading"
                            }
                        }
                    }
                },
                "body": {
                    "direction": "vertical",
                    "padding": "12px 12px 12px 12px",
                    "elements": list_data
                },
                "header": {
                    "title": {
                        "tag": "plain_text",
                        "content": "核查数据准确性校验"
                    },
                    "subtitle": {
                        "tag": "plain_text",
                        "content": ""
                    },
                    "template": "blue",
                    "padding": "12px 12px 12px 12px"
                }
            }
        }
        print(data)
        return json.dumps(data, ensure_ascii=True).encode("utf-8")

    def send_feishu_msg(self, list_data, todayhh):
        jsonArr = self.gen_feishu_msg(list_data, todayhh)
        print(jsonArr)
        # 飞书群webhook
        self.send_feishu_group(jsonArr)

    def push_img(self, data_list):
        img_key = get_imgkey(current_temp_path,pdf_name,data_list)
        # 发送明细数据
        header = {
            "Content-type": "application/json; charset=utf-8"
        }
        body={
            'msg_type':'image',
            'content':{
                "image_key": img_key
            }
        }
        response = requests.post(url=self.url, data=json.dumps(body,ensure_ascii=True).encode("utf-8"), headers=header)
        time.sleep(3)
        print(body)
        print(response.json())

    
def check(msg, hh):
    
    feishu_msg_list = []
    feishu_msg_list.append(
        {
            "tag": "markdown",
            "content": f"**{todayhh} 核查数据校验**：推送完成时间:{current_time_str}\n",
            "text_align": "left",
            "text_size": "normal_v2",
            "margin": "0px 0px 0px 0px"
        }
    )
    # feishu_msg_list.append(
    #     {"tag": "text",
    #     "text": f"\n推送完成时间:{current_time_str}"})
    
    title = '核查下发各物料类别数量'
    data_list_wl = get_df(check_sql[title])
    data_list_wl = '\n'.join(
        [f"* {name}:  {count}" for name, count in
         zip(data_list_wl['parent_category_name'], data_list_wl['cnt'])])
    # feishu_msg_list.append({
    #     "tag": "text",
    #     "text": f"1. {title}: \n" + data_list_wl}) 
    feishu_msg_list.append(
        {
            "tag": "markdown",
            "content": f"""---
**{title}**:  
{data_list_wl}
            """,
            "text_align": "left",
            "text_size": "normal_v2",
            "margin": "0px 0px 0px 0px"
        }
    )

    title = '核查数据data_status分布状态'
    data_list_wl = get_df(check_sql[title])
    data_list_wl = '\n'.join(
        [f"* {name}:  {count}" for name, count in
         zip(data_list_wl['data_status'], data_list_wl['cnt'])])
    feishu_msg_list.append(
        {
            "tag": "markdown",
            "content": f"""---
**{title}**:  
{data_list_wl}
            """,
            "text_align": "left",
            "text_size": "normal_v2",
            "margin": "0px 0px 0px 0px"
        }
    )

    title = '核查下发开货门店数(包括今日不开货)'
    data_list_wl = get_df(check_sql[title])
    hc_pos_store_id_cnt = data_list_wl['hc_pos_store_id_cnt'].iloc[0]
    # feishu_msg_list.append({
    #     "tag": "text",
    #     "text": f"\n\n3. {title}: " + str(hc_pos_store_id_cnt)}) 
    feishu_msg_list.append(
        {
            "tag": "markdown",
            "content": f"""---
**{title}**:  {hc_pos_store_id_cnt}
            """,
            "text_align": "left",
            "text_size": "normal_v2",
            "margin": "0px 0px 0px 0px"
        }
    )

    title = '核查下发开货门店数'
    data_list_wl = get_df(check_sql[title])
    hc_pos_store_id_cnt = data_list_wl['hc_pos_store_id_cnt'].iloc[0] 
    feishu_msg_list.append(
        {
            "tag": "markdown",
            "content": f"""---
**{title}**:  {hc_pos_store_id_cnt}
            """,
            "text_align": "left",
            "text_size": "normal_v2",
            "margin": "0px 0px 0px 0px"
        }
    )

    title = '店物料种类数'
    data_list_wl = get_df(check_sql[title])
    materia_group_cnt = data_list_wl['materia_group_cnt'].iloc[0] 
    feishu_msg_list.append(
        {
            "tag": "markdown",
            "content": f"""---
**{title}**:  {materia_group_cnt}
            """,
            "text_align": "left",
            "text_size": "normal_v2",
            "margin": "0px 0px 0px 0px"
        }
    )

    title = '核查下发的店物料种类数'
    data_list_wl = get_df(check_sql[title])
    hc_materia_group_cnt = data_list_wl['hc_materia_group_cnt'].iloc[0]
    feishu_msg_list.append(
        {
            "tag": "markdown",
            "content": f"""---
**{title}**:  {hc_materia_group_cnt}
            """,
            "text_align": "left",
            "text_size": "normal_v2",
            "margin": "0px 0px 0px 0px"
        }
    )

    title = '核查下发的异常店物料集数量/核查总店物料集数量'
    data_list_wl = get_df(check_sql[title])
    error_cnt = data_list_wl['error_cnt'].iloc[0]
    total_cnt = data_list_wl['total_cnt'].iloc[0]
    error_rate = data_list_wl['error_rate'].iloc[0]
    # feishu_msg_list.append({
    #     "tag": "text",
    #     "text": f"\n\n7. {title}" + f"\n 核查下发的异常店物料集数量: " + str(error_cnt) + 
    #             f"\n 核查总店物料集数量: " + str(total_cnt) +
    #             f"\n 核查下发的异常店物料集数量/核查总店物料集数量: " + str(error_rate)}) 
    feishu_msg_list.append(
        {
            "tag": "markdown",
            "content": f"""---
**{title}**:  
- 核查下发的异常店物料集数量:   {hc_materia_group_cnt}
- 核查总店物料集数量:   {total_cnt}
- 核查下发的异常店物料集数量/核查总店物料集数量:    {error_rate}
            """,
            "text_align": "left",
            "text_size": "normal_v2",
            "margin": "0px 0px 0px 0px"
        }
    )        

    title = '某一个物料集的异常的门店数/总异常店物料集种类数'
    data_list_wl = get_df(check_sql[title])
    res_str = ''
    for index, row in data_list_wl.iterrows():
        res_str += f"* material_replace_code:{row['material_replace_code']}     异常门店数:{row['error_store_cnt']} 异常占比:{row['error_rate']} \n"

    # feishu_msg_list.append({
    #     "tag": "text",
    #     "text": f"\n\n8. {title}: \n" + res_str}) 
    feishu_msg_list.append(
        {
            "tag": "markdown",
            "content": f"""---
**{title}**:  
{res_str}
            """,
            "text_align": "left",
            "text_size": "normal_v2",
            "margin": "0px 0px 0px 0px"
        }
    )
    
    title = '订货量'
    data_list_wl = get_df(check_sql[title])
    data_list_wl = data_list_wl[['parent_category_name','recommendnum_now','ds','recommendnum_old','diff','rate']].values.tolist()
    data_list = [['物料类别','今日总订货量','历史日期','历史订货量','差值','变化率']]
    rows = []
    values = []
    for data in data_list_wl:
        values.append(
            {
                "parent_category_name": str(data[0]),
                "ds": str(data[2]),
                "recommendnum_old": float(data[3])
            })
        # rows.append(
        #     {
        #         "parent_category_name": str(data[0]),
        #         "recommendnum_now": str(data[1]),
        #         "ds": str(data[2]),
        #         "recommendnum_old": str(data[3]),
        #         "diff": str(data[4]),
        #         "rate": str(data[5]),
        #     }
        # )
        # data_temp = [str(data[0]),str(data[1]),str(data[2]),str(data[3]),str(data[4]),str(data[5])]
        # data_list.append(data_temp)
    feishu_msg_list.append(
        {
            "tag": "markdown",
            "content": f"""---
**{title}**:  
            """,
            "text_align": "left",
            "text_size": "normal_v2",
            "margin": "0px 0px 0px 0px"
        }
    )
    feishu_msg_list.append(
        {
                "tag": "chart",
                "chart_spec": {
                    "type": "bar",
                    "data": {
                        "values": values
                    },
                    "xField": [
                        "ds",
                        "parent_category_name"
                    ],
                    "yField": "recommendnum_old",
                    "seriesField": "parent_category_name",
                    "legends": {
                        "visible": True ,
                        "orient": "bottom"
                    }
                },
                "preview": True ,
                "color_theme": "brand",
                "height": "auto",
                "margin": "0px 0px 0px 0px"
            }
    )
    # feishu_msg_list.append(
    #     {
    #             "tag": "table",
    #             "columns": [
    #                 {
    #                     "data_type": "text",
    #                     "name": "parent_category_name",
    #                     "display_name": "物料类别",
    #                     "horizontal_align": "left",
    #                     "width": "16%"
    #                 },
    #                 {
    #                     "data_type": "text",
    #                     "name": "recommendnum_now",
    #                     "display_name": "今日总订货量",
    #                     "horizontal_align": "left",
    #                     "width": "20%"
    #                 },
    #                 {
    #                     "data_type": "text",
    #                     "name": "ds",
    #                     "display_name": "历史日期",
    #                     "horizontal_align": "left",
    #                     "width": "20%"
    #                 },
    #                 {
    #                     "data_type": "text",
    #                     "name": "recommendnum_old",
    #                     "display_name": "历史订货量",
    #                     "horizontal_align": "left",
    #                     "width": "16%"
    #                 },
    #                 {
    #                     "data_type": "text",
    #                     "name": "diff",
    #                     "display_name": "差值",
    #                     "horizontal_align": "left",
    #                     "width": "16%"
    #                 },
    #                 {
    #                     "data_type": "text",
    #                     "name": "rate",
    #                     "display_name": "变化率",
    #                     "horizontal_align": "left",
    #                     "width": "auto"
    #                 }
    #             ],
    #             "rows": rows,
    #             "row_height": "low",
    #             "header_style": {
    #                 "background_style": "none",
    #                 "bold": True,
    #                 "lines": 1
    #             },
    #             "page_size": 50,
    #             "margin": "0px 0px 0px 0px"
    #         }
    # )
    print(feishu_msg_list)

    msg.send_feishu_msg(feishu_msg_list, todayhh)

    # title = '订货量'
    # data_list_wl = get_df(check_sql[title])
    # data_list_wl = data_list_wl[['parent_category_name','recommendnum_now','ds','recommendnum_old','diff','rate']].values.tolist()
    # data_list = [['物料类别','今日总订货量','历史日期','历史订货量','差值','变化率']]
    # for data in data_list_wl:
    #     data_temp = [str(data[0]),str(data[1]),str(data[2]),str(data[3]),str(data[4]),str(data[5])]
    #     data_list.append(data_temp)

    # msg.push_img(data_list)
    
    
    # res_str = ''
    # for index, row in data_list_wl.iterrows():
    #     res_str += f"   {row['parent_category_name']}:今日总订货量{row['recommendnum_now']} 订货量({row['ds']}):{row['recommendnum_old']} 差异:{row['diff']} 差异率:{row['rate']} \n"

    # feishu_msg_list.append({
    #     "tag": "text",
    #     "text": f"\n9. {title}: \n" + res_str}) 
   


todayhh = args['todayhh']
hh = args['hh']

print(f"todayhh: {todayhh}")
print(f"hh: {hh}")

check_sql = {
    "核查下发各物料类别数量": """
         SELECT parent_category_name,count(1) as cnt
         from  alg_prd.ads_algo_material_recommend_check_df 
         where ds='{todayhh}_old'  and is_distribute='是' and is_order_day='是'
         and parent_category_name is not null and parent_category_name !='成品菜'
         group by parent_category_name
         order by cnt desc
        """.format(todayhh=todayhh),

    "核查数据data_status分布状态": """
            SELECT data_status,count(1) as cnt
            from  alg_prd.ads_algo_material_recommend_check_df 
            where ds='{todayhh}_old'  and is_distribute='是' and is_order_day='是'
            and data_status is not null and parent_category_name !='成品菜'
            group by data_status
            order by cnt desc
           """.format(todayhh=todayhh),
    
    # "应开货门店数": """
    #     SELECT 
    #         count(distinct pos_store_id) pos_store_id_cnt
    #     FROM 
    #     (
    #         SELECT
    #         pos_store_id,
    #         material_code
    #         FROM alg_prd.ads_scm_order_freq_conf_df
    #         WHERE hs = {todayhh}
    #             and JSON_EXISTS(JSON_PARSE(order_date_source),'$."{today}"')
    #         GROUP BY pos_store_id,
    #         material_code
    #     )a 
    #     LEFT ANTI JOIN 
    #     (
    #         SELECT  *
    #         FROM alg_prd.src_jxc_scm_open_goods_shop_material_df Y
    #         where ds=MAX_PT('alg_prd.src_jxc_scm_open_goods_shop_material_df')
    #             AND y.black_list_status = 1
    #             AND y.deleted = 0
    #     )b ON a.pos_store_id=b.shop_id AND  a.material_code=b.material_code
    #     """.format(todayhh=todayhh, today=todayhh[:8]),

    "核查下发开货门店数(包括今日不开货)":"""
         SELECT  COUNT(DISTINCT shop_id) hc_pos_store_id_cnt
         from  alg_prd.ads_algo_material_recommend_check_df 
         where ds='{todayhh}_old'  and is_distribute='是'
         and parent_category_name is not null and parent_category_name !='成品菜'
        """.format(todayhh=todayhh),

    "核查下发开货门店数":"""
         SELECT  COUNT(DISTINCT shop_id) hc_pos_store_id_cnt
         from  alg_prd.ads_algo_material_recommend_check_df 
         where ds='{todayhh}_old'  and is_distribute='是' and is_order_day='是'
         and parent_category_name is not null and parent_category_name !='成品菜'
        """.format(todayhh=todayhh),
    
    
    "店物料种类数": """
        SELECT count(1) materia_group_cnt
        FROM 
        (
        SELECT a.store_code,a.materia_group_code
        FROM alg_prd.ads_algo_yy_config_category_details a
        INNER JOIN 
        (
            select *
            from alg_prd.ads_algo_freq_store_category_detail b
            where b.ds = {todayhh}
        )b ON a.store_code=b.store_code and a.materia_group_code=b.materia_group_code
        INNER JOIN 
        (
            SELECT *
            FROM 
            alg_prd.ads_scm_order_freq_conf_df
            WHERE hs=MAX_PT('alg_prd.ads_scm_order_freq_conf_df')
            and JSON_EXISTS(JSON_PARSE(order_date_source),'$."{today}"')
        )c ON a.pos_store_id=c.pos_store_id and a.material_code=c.material_code
        and  a.ds = {todayhh}
        GROUP BY a.store_code,a.materia_group_code
        )a
        """.format(today=todayhh[:8], todayhh=todayhh),
    
     "核查下发的店物料种类数": """
        SELECT 
            COUNT(1) hc_materia_group_cnt
        FROM 
        (
            SELECT store_code,COALESCE(material_replace_code, material_code) material_replace_code
            from  alg_prd.ads_algo_material_recommend_check_df 
            where ds='{todayhh}_old' and SUBSTR(ds,9,2) in (10,11,13,14)  and is_distribute='是' 
            and parent_category_name !='成品菜' and is_order_day='是'
            GROUP BY store_code,COALESCE(material_replace_code, material_code)
        )a
        """.format(todayhh=todayhh),

    "核查下发的异常店物料集数量/核查总店物料集数量": """
        SELECT 
            error_cnt,total_cnt,round(error_cnt/total_cnt,4) as error_rate
        FROM 
        (
            SELECT 
            (SELECT 
            COUNT(1) cnt
            FROM 
            (
                SELECT store_code,COALESCE(material_replace_code, material_code) material_replace_code
                from  alg_prd.ads_algo_material_recommend_check_df 
                where ds='{todayhh}_old' and SUBSTR(ds,9,2) in (10,11,13,14)  and is_distribute='是' 
                and parent_category_name !='成品菜' and is_order_day='是'
                and replace_material_status not like '%正常%' and status in (1,2)
                GROUP BY store_code,COALESCE(material_replace_code, material_code)
            )a )  as error_cnt,
            (SELECT 
            COUNT(1) cnt
            FROM 
            (
                SELECT store_code,COALESCE(material_replace_code, material_code) material_replace_code
                from  alg_prd.ads_algo_material_recommend_check_df 
                where ds='{todayhh}_old' and SUBSTR(ds,9,2) in (10,11,13,14)  and is_distribute='是' 
                and parent_category_name !='成品菜' and is_order_day='是'
                GROUP BY store_code,COALESCE(material_replace_code, material_code)
            )a) total_cnt
        )
        """.format(todayhh=todayhh),
    
    "某一个物料集的异常的门店数/总异常店物料集种类数": """
        WITH base as (
            SELECT store_code,COALESCE(material_group_name, material_replace_code, a.material_code) material_replace_code
            from  alg_prd.ads_algo_material_recommend_check_df a
            LEFT JOIN 
            (
                SELECT
                a.material_code,
                max(a.material_group_id) material_group_id,
                max(b.group_name) material_group_name
                FROM alg_prd.src_jxc_scm_material_group_relation_df a
                left join 
                (select *
                from alg_prd.src_jxc_scm_material_group_df
                where ds=MAX_PT('alg_prd.src_jxc_scm_material_group_df')
                and dr = 'N') b
                on a.material_group_id=b.id
                WHERE a.ds = MAX_PT('alg_prd.src_jxc_scm_material_group_relation_df')
                and a.dr='N'
                GROUP BY a.material_code
            )b ON a.material_code=b.material_code
            where ds='{todayhh}_old' and SUBSTR(ds,9,2) in (10,11,13,14)  and is_distribute='是' 
            and parent_category_name !='成品菜' and is_order_day='是'
            and replace_material_status not like '%正常%' and status in (1,2)
            GROUP BY store_code,COALESCE(material_group_name, material_replace_code, a.material_code)
        )

        SELECT material_replace_code,
            count(distinct store_code) error_store_cnt,
            round(count(distinct store_code)/(
                SELECT 
                    COUNT(1) cnt
                FROM base
            ),2) AS error_rate
        from base
        GROUP BY material_replace_code
        ORDER BY error_store_cnt DESC
        limit 10
        """.format(todayhh=todayhh),
    
    "订货量": """
        SELECT 
             a.parent_category_name,ROUND(recommendnum_now,2) recommendnum_now,round(recommendnum_old,2) recommendnum_old
            ,ROUND(recommendnum_now-recommendnum_old,2) AS diff
            ,ROUND((recommendnum_now-recommendnum_old)/ recommendnum_old,2) AS rate
            ,b.ds
        FROM 
        (
            SELECT parent_category_name,ds
                ,SUM(recommendnum) recommendnum_now
            FROM  alg_prd.ads_algo_material_recommend_check_df 
            where 
                ds='{todayhh}_old'
                and SUBSTR(ds,9,2) in (10,11,13,14) and is_distribute='是' and is_order_day='是'
                and parent_category_name !='成品菜'
            GROUP BY parent_category_name,ds
            ORDER BY parent_category_name,ds
        )a 
        LEFT JOIN 
        (
            SELECT parent_category_name
                ,SUM(recommendnum) recommendnum_old,ds
            FROM  alg_prd.ads_algo_material_recommend_check_df 
            where
                ds like '%_old' 
                and SUBSTR(ds,1,8)>TO_CHAR(DATE_SUB(TO_DATE(SUBSTR({todayhh},1,8), 'yyyymmdd'), 7),'yyyymmdd')  
                and SUBSTR(ds,9,2) in (11) and is_distribute='是' and is_order_day='是'
                and parent_category_name !='成品菜' 
            GROUP BY parent_category_name,ds
            ORDER BY parent_category_name,ds
        )b ON a.parent_category_name=b.parent_category_name
        ORDER BY a.parent_category_name,b.ds
        """.format(todayhh=todayhh)
}
    
check_sql_early = {
    "早截单核查数据待下发数量" : """
            SELECT parent_category_name,count(1) as count11
    from  alg_prd.ads_algo_material_recommend_check_df 
    where ds='{todayhh}_old'  and is_distribute='是'  and order_type='早截单' and is_order_day='是'
    and parent_category_name is not null and parent_category_name !='成品菜'
    group by parent_category_name;
           """.format(todayhh=todayhh),

    "早截单核查数据data_status分布状态": """
            SELECT data_status,count(1) as cnt
    from  alg_prd.ads_algo_material_recommend_check_df 
    where ds='{todayhh}_old'  and is_distribute='是'  and order_type='早截单' and is_order_day='是'
    and data_status is not null and parent_category_name !='成品菜'
    group by data_status;
           """.format(todayhh=todayhh)
}


def run(todayhh, hh):
    # url = "https://open.feishu.cn/open-apis/bot/v2/hook/d0d8ac45-b98b-4ffd-8728-32b76fea01a5"
    # url = "https://open.feishu.cn/open-apis/bot/v2/hook/f5046eeb-74e6-4c5b-a140-afa645ea607c"
    # url = "https://open.feishu.cn/open-apis/bot/v2/hook/5b27ea3e-efed-442a-8fb1-f41653e5a111"
    url = "https://open.feishu.cn/open-apis/bot/v2/hook/33c7597c-db88-4a84-a202-e85e17e9f1ec"

    msg = sendMsg(url)
    check(msg, hh)
    
run(todayhh, hh)
