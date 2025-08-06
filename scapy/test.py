from scapy.all import *

src_ip = "10.0.0.1"
dst_ip = "10.0.0.2"
sport = 12345
dport = 80

src_mac = "00:11:22:33:44:55"
dst_mac = "66:77:88:99:AA:BB"

eth = Ether(src=src_mac, dst=dst_mac)
ip = IP(src=src_ip, dst=dst_ip)
seq_base = 1000
ack = 1

payloads = [
    b"AAAA",   # seq 1000
    b"BBBB",   # seq 1004
    b"CCCC",   # seq 1008
    b"DDDD",   # seq 1012
]

packets = []

# 加上 Ether 层（MAC）
packets.append(eth/ip/TCP(sport=sport, dport=dport, flags="PA", seq=seq_base, ack=ack)/payloads[0])
packets.append(eth/ip/TCP(sport=sport, dport=dport, flags="PA", seq=seq_base+4, ack=ack)/payloads[1])
packets.append(eth/ip/TCP(sport=sport, dport=dport, flags="PA", seq=seq_base+12, ack=ack)/payloads[3])
packets.append(eth/ip/TCP(sport=sport, dport=dport, flags="PA", seq=seq_base+4, ack=ack)/payloads[1])  # 复发
packets.append(eth/ip/TCP(sport=sport, dport=dport, flags="PA", seq=seq_base+8, ack=ack)/payloads[2])  # 补包

# 写入 pcap
wrpcap("tcp_reassembly_mac.pcap", packets)
print("生成带 MAC 的 PCAP 文件: tcp_reassembly_mac.pcap")
