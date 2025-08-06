import requests
from urllib.parse import urlparse
import socket
import subprocess
import time
import os
import signal

# 用户配置
IMAGE_URL = "http://http.cat/404.jpg"  # 用有效 HTTP 图片测试链接替换
PCAP_FILE = "image_download.pcap"
IMAGE_FILE = "downloaded_image.jpg"
INTERFACE = "eth0"  # 网卡名：Linux常为 eth0/wlan0，macOS为 en0/lo0

def parse_url_info(url):
    parsed = urlparse(url)
    host = parsed.hostname
    port = parsed.port or (80 if parsed.scheme == 'http' else 443)
    ip = socket.gethostbyname(host)
    return host, ip, port

def start_tcpdump(ip, port, iface, pcap_file):
    print(f"[+] 启动 tcpdump 抓包：IP={ip}, PORT={port}")
    cmd = [
        "sudo", "tcpdump",
        "-B", "4096",
        "-i", iface,
        "-w", pcap_file
    ]
    proc = subprocess.Popen(cmd, preexec_fn=os.setsid)
    return proc

def stop_tcpdump(proc):
    print("[+] 停止 tcpdump 抓包")
    os.killpg(os.getpgid(proc.pid), signal.SIGINT)  # 用 Ctrl+C 信号停止

def download_image(url, filename):
    print(f"[+] 正在下载图片：{url}")
    headers = {"User-Agent": "Mozilla/5.0"}
    resp = requests.get(url, headers=headers, timeout=10)
    with open(filename, "wb") as f:
        f.write(resp.content)
    print(f"[+] 图片保存至: {filename}")

if __name__ == "__main__":
    host, ip, port = parse_url_info(IMAGE_URL)
    print(f"[+] 下载目标：{host} ({ip}:{port})")

    # 启动 tcpdump 抓包
    tcpdump_proc = start_tcpdump(ip, port, INTERFACE, PCAP_FILE)
    time.sleep(5.0)  # 等待 tcpdump 就绪

    try:
        download_image(IMAGE_URL, IMAGE_FILE)
    finally:
        stop_tcpdump(tcpdump_proc)

    print(f"[+] 报文已保存到: {PCAP_FILE}")
