#!/usr/bin/env python3


import sys
import struct
from argparse import ArgumentParser, ArgumentDefaultsHelpFormatter
from fcntl import ioctl
from loguru import logger
from scapy.layers.inet import IP, TCP


MAX_PACKET_SIZE = 1500

# ioctl command
TUNSETIFF = 0x400454CA

# ioctl flags
IFF_TUN = 0x0001
IFF_NO_PI = 0x1000

# TCP flags
F_FIN = 1
F_SYN = 2
F_RST = 4
F_PSH = 8
F_ACK = 16
F_URG = 32


def main():
    parser = ArgumentParser(
        description="Open / close a TCP connection and send some data from the user space using a TUN device and Scapy",
        formatter_class=ArgumentDefaultsHelpFormatter
    )
    parser.add_argument("dest_addr", help="Destination address")
    parser.add_argument("dest_port", type=int, help="Destination port")
    parser.add_argument("--src-addr", default="192.168.56.3", help="Source address")
    parser.add_argument("--src-port", type=int, default=4711, help="Source port")
    parser.add_argument("--tun-device", default="tun0", help="TUN device to use")
    args = parser.parse_args()

    tun = open("/dev/net/tun", "r+b", buffering=0)
    ioctl(tun, TUNSETIFF, struct.pack("16sH22s", args.tun_device.encode(), IFF_TUN | IFF_NO_PI, b""))

    state = 'CLOSED'
    while True:
        logger.info(f"State = {state}")

        if state == 'CLOSED':
            input("Press ENTER to send SYN packet...")
            local_seq_num = 0
            pkt = IP(src=args.src_addr, dst=args.dest_addr) \
                / TCP(sport=args.src_port, dport=args.dest_port, flags='S', seq=local_seq_num)
            tun.write(bytes(pkt))
            state = 'SYN_SENT'
            logger.debug(f"SYN packet sent: {pkt}")

        elif state == 'SYN_SENT':
            pkt = IP(tun.read(MAX_PACKET_SIZE))
            logger.debug(f"Packet received: {pkt}")
            if pkt.dport == args.src_port and pkt.flags == F_SYN | F_ACK:
                local_seq_num += 1
                remote_seq_num = pkt.seq
                state = 'SYN_RECV'
                logger.info(f"SYN/ACK packet received, remote sequence number = {remote_seq_num}")

        elif state == 'SYN_RECV':
            input("Press ENTER to send ACK packet...")
            pkt = IP(src=args.src_addr, dst=args.dest_addr) \
                / TCP(sport=args.src_port, dport=args.dest_port, flags='A', seq=local_seq_num, ack=remote_seq_num + 1)
            tun.write(bytes(pkt))
            state = 'ESTABLISHED'
            logger.debug(f"ACK packet sent: {pkt}")

        elif state == 'ESTABLISHED':
            input("Press ENTER to send data packet...")


main()
