from odps import ODPS, options
from datetime import datetime, timedelta
import requests
import json
import time


API_URL = 'https://ipms.haidilao.com/hdl/app/seal/stock/ieos/order/recommend/check/api/insert'
API_TOKEN = '757aaa4ca24449539732ee4a286e5be2'

FEISHU_WEBHOOK_URL = 'https://open.feishu.cn/open-apis/bot/v2/hook/00d2adbd-60d5-40d4-bfa2-2fda77b2b6ab'

ODPS_ACCESS_ID = 'LTAI5tHR2kA15sReE43dyBzd'
ODPS_SECRET_ACCESS_KEY = 'ivet83K57dGWyulGw2bbmtXb7HdGFB'
ODPS_PROJECT = 'uat'
ODPS_ENDPOINT = 'http://service.cn-beijing.maxcompute.aliyun.com/api'
ODPS_INSERT_ENDPOINT = 'http://service.cn-beijing.maxcompute.aliyun-inc.com/api'


def get_odps_client(endpoint=ODPS_ENDPOINT):
    options.tunnel.use_instance_tunnel = True
    options.tunnel.limit_instance_tunnel = False

    return ODPS(
        access_id=ODPS_ACCESS_ID,
        secret_access_key=ODPS_SECRET_ACCESS_KEY,
        project=ODPS_PROJECT,
        endpoint=endpoint
    )


def insert_data(today, version, type1):
    time_str = datetime.now().strftime('%Y-%m-%d %H:%M:%S')
    o = get_odps_client(endpoint=ODPS_INSERT_ENDPOINT)

    d1 = [[version, time_str]]

    o.write_table(
        'alg_prd.de_seal_pushed_version_record',
        d1,
        partition=f'hs={today},type={type1}',
        create_partition=True
    )

    print('insert success')


def get_access_token():
    app_id = "cli_a3cb85acb1fc900d"
    app_secret = "r9ghVWi6lRgl1HmVRflBHhDpFnY0E5xP"
    url_app = "https://open.feishu.cn/open-apis/auth/v3/app_access_token/internal"

    header_app = {"content-type": "application/json; charset=utf-8"}
    post_data_app = {
        "app_id": app_id,
        "app_secret": app_secret
    }

    r_app = requests.post(url_app, post_data_app, header_app)
    tenant_access_token = r_app.json()['tenant_access_token']

    return tenant_access_token


def sendMsg(AccessToken, open_id, msg):
    url = "https://open.feishu.cn/open-apis/im/v1/messages"
    params = {"receive_id_type": "open_id"}

    msgContent = {
        "text": msg,
    }

    req = {
        "receive_id": open_id,
        "msg_type": "text",
        "content": json.dumps(msgContent)
    }

    payload = json.dumps(req)

    header = {
        "content-type": "application/json; charset=utf-8",
        "Authorization": "Bearer " + AccessToken
    }

    requests.request("POST", url, params=params, headers=header, data=payload)


def send_feishu_group_msg(title, msg):
    current_time_str = datetime.now().strftime("%Y-%m-%d %H:%M:%S")

    data = {
        "msg_type": "post",
        "content": {
            "post": {
                "zh_cn": {
                    "title": title,
                    "content": [
                        [
                            {
                                "tag": "text",
                                "text": msg
                            },
                            {
                                "tag": "text",
                                "text": f"\n推送完成时间：{current_time_str}"
                            }
                        ]
                    ]
                }
            }
        }
    }

    headers = {
        "Content-type": "application/json; charset=utf-8"
    }

    requests.post(
        FEISHU_WEBHOOK_URL,
        data=json.dumps(data, ensure_ascii=False).encode("utf-8"),
        headers=headers
    )


def fetch_check_info(ds):
    o = get_odps_client()

    sql = f"""
        SELECT
            COUNT(1) AS cnt,
            COUNT(DISTINCT version) AS version_cnt,
            MAX(version) AS version,
            MAX(ds) AS ds
        FROM argo_2_dev.ads_algo_material_recommend_check_df
        WHERE ds = {ds}
    """

    print(sql)

    with o.execute_sql(sql).open_reader(tunnel=True, limit=False) as reader:
        for record in reader:
            return {
                "cnt": int(record["cnt"]),
                "version_cnt": int(record["version_cnt"]),
                "version": record["version"],
                "ds": str(record["ds"])
            }

    return {
        "cnt": 0,
        "version_cnt": 0,
        "version": None,
        "ds": str(ds)
    }


def process_time_for(ds, s1, is_early=False):
    year, month, day = int(ds[:4]), int(ds[4:6]), int(ds[6:8])
    hour, minute = map(int, s1.split(':'))

    dt = datetime(year, month, day, hour, minute)

    if is_early:
        dt += timedelta(days=1)

    return dt.strftime('%Y-%m-%d %H:%M:%S')


def sen_end_time(AccessToken, open_id, msg, body):
    headers = {
        'Content-Type': 'application/json',
        'Token': API_TOKEN
    }

    print(f'推送的数据为 \n {body}')

    response = requests.post(
        API_URL,
        data=json.dumps(body),
        headers=headers
    )

    print('响应数据返回为', response)

    result = {
        "http_status": response.status_code,
        "code": None,
        "msg": "",
        "data": 0,
        "raw": ""
    }

    try:
        response_data = response.json()
        print('响应数据返回为', response_data)

        result["code"] = response_data.get("code")
        result["msg"] = response_data.get("msg", "")
        result["data"] = int(response_data.get("data", 0) or 0)
        result["raw"] = json.dumps(response_data, ensure_ascii=False)
    except Exception:
        result["msg"] = response.text
        result["raw"] = response.text

    if response.status_code != 200:
        sendMsg(AccessToken, open_id, msg)
        print(f'Request failed. Status code: {response.status_code}')

    return result


def push_mes(startTime, checkGroupId, endTime, version1, checkType):
    print('开始推送')

    AccessToken = get_access_token()
    open_id = "ou_f76db15f767ed56896f46701284a7572"
    msg = "测试"

    checkGroupId = startTime.replace(":", "").replace(" ", "").replace("-", "")

    body = {
        "startTime": startTime,
        "checkGroupId": checkGroupId,
        "endTime": endTime,
        "version": version1,
        "checkType": checkType,
    }

    result = sen_end_time(AccessToken, open_id, msg, body=body)

    print('推送完成')

    return result, checkGroupId


def main():
    print('111111111')

    str_calc_date = args["today"]
    hh = args["hh"]

    try:
        todayhh = args["todayhh"]
    except Exception:
        todayhh = str(str_calc_date) + str(hh)

    ds = str(str_calc_date) + str(hh)

    print('ds 为 ', ds)
    print('222222222')

    t1 = time.time()
    check_info = fetch_check_info(ds)
    t2 = time.time()

    print(f'get data cost {t2 - t1}')

    cnt = check_info["cnt"]
    version_cnt = check_info["version_cnt"]
    version1 = check_info["version"]
    ds = check_info["ds"]

    print(f'算法应推送条目数为：{cnt}')
    print(f'版本数量为：{version_cnt}')
    print(f'版本号为：{version1}')
    print(f'ds 为：{ds}')

    if cnt > 0 and version_cnt == 1:
        print('版本号唯一')

        hh = int(ds[8:10])

        if hh == 14:
            startTime = process_time_for(ds, '10:30', is_early=True)
            checkGroupId = "ut dolore minim non eu"
            endTime = process_time_for(ds, '13:30', is_early=True)
            version = version1
            checkType = "EARLY_ORDER"

        elif hh == 11:
            startTime = process_time_for(ds, '16:30')
            checkGroupId = "ut dolore minim non eu"
            endTime = process_time_for(ds, '22:00')
            version = version1
            checkType = "NORMAL_ORDER"

        else:
            print(f'fail fail fail 当前小时为{hh},在该小时暂未配置正常或者早截单')
            return

        print(startTime, checkGroupId, endTime, version1, checkType)

        api_result, real_check_group_id = push_mes(
            startTime,
            checkGroupId,
            endTime,
            version1,
            checkType
        )

        insert_data(str_calc_date, version, checkType)

        backend_data = int(api_result.get("data", 0) or 0)
        diff_cnt = cnt - backend_data

        alarm_msg = (
            f"核查数据推送算法--后端数据量diff\n"
            f"ds：{ds}\n"
            f"checkGroupId：{real_check_group_id}\n"
            f"version：{version1}\n"
            f"checkType：{checkType}\n"
            f"算法应推送条目数：{cnt}\n"
            f"后端接口返回data：{backend_data}\n"
            f"diff数量：{diff_cnt}\n"
            f"HTTP状态码：{api_result.get('http_status')}\n"
            f"接口返回code：{api_result.get('code')}\n"
            f"接口返回msg：{api_result.get('msg')}\n"
            f"接口原始返回：{api_result.get('raw')}"
        )

        send_feishu_group_msg(
            f"{todayhh}核查数据推送算法--后端数据量diff",
            alarm_msg
        )

    else:
        print('fail fail fail 版本号不唯一或无数据，请检查，不向后端传数据')
        print(f'cnt={cnt}, version_cnt={version_cnt}, version={version1}, ds={ds}')


if __name__ == '__main__':
    main()
