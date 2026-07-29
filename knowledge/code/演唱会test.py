'''PyODPS 3
请确保不要使用从 MaxCompute下载数据来处理。下载数据操作常包括Table/Instance的open_reader以及 DataFrame的to_pandas方法。 
推荐使用 PyODPS DataFrame（从 MaxCompute 表创建）和MaxCompute SQL来处理数据。
更详细的内容可以参考：https://help.aliyun.com/document_detail/90481.html
'''

# 得到每个演唱会的基本信息
import requests
from selenium import webdriver
from selenium.webdriver.common.by import By
# 等待页面加载
# time.sleep(3)
# print('success')
from bs4 import BeautifulSoup
import time

# 发送请求到演唱会详情页
concert_url = "https://ticketmaster.sg/categories/concerts?type=table" # "https://ticketmaster.sg/activity/detail/24sg_charlieputh"

headers = {
    "User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/117.0.0.0 Safari/537.36",
    "Cookie": "session_id=abc123; other_key=value;",
}
concert_response = requests.get(concert_url, headers=headers)

# 检查请求是否成功
if concert_response.status_code == 200:
    # 使用BeautifulSoup解析演唱会详情页HTML
    concert_soup = BeautifulSoup(concert_response.text, 'html.parser')
    
    # 找到所有演唱会的链接或数据
    # 假设每个演唱会信息都在一个<a>标签中，并且有一个特定的class
    # concert_links = concerts_container.find_all('div', class_='data')

    concert_name = concert_soup.find_all('div', class_='text-bold pt-1 pb-1')
    concert_time = concert_soup.find_all('div', class_='text-small date')
    concert_location = concert_soup.find_all('div', class_='text-small text-med-light')

    for i in range(len(concert_time)):
        print(f'演唱会名称: {concert_name[i].get_text().strip()}') # \n \t
        print(f'演唱会时间: {concert_time[i].get_text()}')
        print(f'演唱会地点: {concert_location[i].get_text()}')
        print('---------------')

else:
    print(f'演唱会详情页请求失败，状态码：{concert_response.status_code}')



# # 设置 WebDriver
# driver = webdriver.Chrome()  # 确保安装了 ChromeDriver
# def get_loc(concert_url):
#   # 打开网页
#   driver.get(concert_url)

#   # 等待页面加载
#   time.sleep(3)

#   location = driver.find_element(By.XPATH, '/html/body/div[1]/div[1]/section[1]/div[3]/div/div/div/div[2]/p/span[3]').text
#   print(f'演唱会地点: {location}')

# # 目标URL
# url = 'https://ticketmaster.sg/categories/concerts'

# headers = {'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.124 Safari/537.36'}
# response = requests.get(url, headers=headers)

# # 检查请求是否成功
# if response.status_code == 200:
#     # 使用BeautifulSoup解析HTML
#     soup = BeautifulSoup(response.text, 'html.parser')
    
#     # 根据网页结构找到演唱会数据的容器，这里需要根据实际页面结构来确定
#     # 假设演唱会数据在一个class为"concerts-container"的div中
#     concerts_container = soup.find('div', class_='row listing-container')
    
#     # 找到所有演唱会的链接或数据
#     # 假设每个演唱会信息都在一个<a>标签中，并且有一个特定的class
#     # concert_links = concerts_container.find_all('div', class_='data')

#     concert_links = concerts_container.find_all('a')
    
#     # 遍历链接并打印或处理数据
#     for link in concert_links:
#         concert_name = link.get_text()  # 获取演唱会名称
#         concert_url = link['href']  # 获取演唱会详情页的URL
#         print(f'演唱会名称: {concert_name}')
#         print(f'演唱会详情页URL: {concert_url}')
#         get_loc(concert_url)
#         print('------')
        
#         # 这里可以添加代码来进一步爬取每个演唱会详情页的数据
# else:
#     print('请求失败，状态码：', response.status_code)