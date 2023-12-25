#!/bin/bash

# See https://jvns.ca/blog/2022/09/06/send-network-packets-python-tun-tap/ for more details.
ip tuntap add name tun0 mode tun user $USER
ip link set tun0 up
ip addr add 10.0.0.1 peer 10.0.0.2 dev tun0
# Allow forwarding between interfaces
echo 1 > /proc/sys/net/ipv4/ip_forward
# Allow incoming packets with the IP address of tun0 as source address
# TODO: Really necessary?
echo 1 > /proc/sys/net/ipv4/conf/tun0/accept_local
echo 0 > /proc/sys/net/ipv4/conf/tun0/rp_filter
# Allow traffic between these two inferfaces
iptables -A FORWARD -i tun0 -s 10.0.0.2 -j ACCEPT
iptables -A FORWARD -o tun0 -d 10.0.0.2 -j ACCEPT
# Masquerade outgoing packets with the IP address of the outgoing interface
iptables -t nat -A POSTROUTING -s 10.0.0.2 -j MASQUERADE