#!/usr/bin/env python3
"""Tünel benzetimi: UDP aktarıcı, belirli boyuttan büyük datagramları sessizce düşürür
(yol MTU'su küçük bir tünel gibi) ve isteğe bağlı gecikme ekler.
Kullanım: udp_role.py <dinle_port> <hedef_port> <azami_bayt> <süre_sn> [tek_yön_gecikme_ms]
Örnek: sunucu 7855'te, botlar --join=127.0.0.1 --port=7859 ile bağlanır:
    python3 tools/udp_role.py 7859 7855 1000 48 60
Bitince gidip gelen/düşen datagram sayısını ve en büyük boyutları yazar."""
import select, socket, sys, time

listen_port, target_port, limit, duration = int(sys.argv[1]), int(sys.argv[2]), int(sys.argv[3]), float(sys.argv[4])
delay = float(sys.argv[5]) / 1000.0 if len(sys.argv) > 5 else 0.0   # tek yön gecikme (ms)
queue = []  # (gönderim zamanı, soket, veri, adres)
front = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
front.bind(("127.0.0.1", listen_port))
backs = {}      # istemci adresi -> sunucuya giden soket
by_sock = {}    # soket -> istemci adresi
stats = {"up": 0, "down": 0, "drop_up": 0, "drop_down": 0, "max_up": 0, "max_down": 0}
end = time.time() + duration
while time.time() < end:
    socks = [front] + list(by_sock)
    now = time.time()
    while queue and queue[0][0] <= now:
        _, qs, qd, qa = queue.pop(0)
        qs.sendto(qd, qa)
    r, _, _ = select.select(socks, [], [], 0.002 if queue else 0.5)
    for s in r:
        data, addr = s.recvfrom(65535)
        if s is front:
            b = backs.get(addr)
            if b is None:
                b = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
                b.bind(("127.0.0.1", 0))
                backs[addr] = b
                by_sock[b] = addr
            stats["max_up"] = max(stats["max_up"], len(data))
            if len(data) > limit:
                stats["drop_up"] += 1
                continue
            stats["up"] += 1
            queue.append((time.time() + delay, b, data, ("127.0.0.1", target_port)))
        else:
            stats["max_down"] = max(stats["max_down"], len(data))
            if len(data) > limit:
                stats["drop_down"] += 1
                continue
            stats["down"] += 1
            queue.append((time.time() + delay, front, data, by_sock[s]))
print("[Röle] " + " ".join("%s=%d" % kv for kv in stats.items()), flush=True)
