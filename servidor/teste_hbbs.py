"""Faz o papel dos dois PCs contra o hbbs: A (escritorio, 127.0.0.1) pede a ligacao com B (cliente, 127.0.0.2).

uso: teste_hbbs.py <chave publica> [--original]   (--original: o hbbs sem a mudanca; os testes de UDP tem de falhar)
"""
import socket, sys, time
import rendezvous_pb2 as r

CHAVE = sys.argv[1]
ORIGINAL = "--original" in sys.argv
HBBS = ("127.0.0.1", 21116)
ID_B = "123456789"
A, B = "127.0.0.1", "127.0.0.2"


def udp(ip):
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    s.bind((ip, 0))
    s.settimeout(3)
    return s


def manda_udp(s, **campo):
    s.sendto(r.RendezvousMessage(**campo).SerializeToString(), HBBS)


def le_udp(s, tipo):
    fim = time.time() + 3
    while time.time() < fim:
        try:
            m = r.RendezvousMessage.FromString(s.recvfrom(2000)[0])
        except socket.timeout:
            return None
        if m.WhichOneof("union") == tipo:
            return getattr(m, tipo)
    return None


class Tcp:
    def __init__(self, ip):
        self.s = socket.create_connection(HBBS, timeout=3, source_address=(ip, 0))
        self.b = b""

    def manda(self, **campo):
        d = r.RendezvousMessage(**campo).SerializeToString()
        n = len(d)
        if n <= 0x3F:
            c = bytes([n << 2])
        elif n <= 0x3FFF:
            c = ((n << 2) | 1).to_bytes(2, "little")
        else:
            c = ((n << 2) | 2).to_bytes(3, "little")
        self.s.sendall(c + d)

    def _n(self, n):
        while len(self.b) < n:
            p = self.s.recv(4096)
            if not p:
                raise ConnectionError("fechou")
            self.b += p
        x, self.b = self.b[:n], self.b[n:]
        return x

    def le(self, tipo):
        try:
            h = self._n(1)
            t = (h[0] & 3) + 1
            h += self._n(t - 1)
            m = r.RendezvousMessage.FromString(self._n(int.from_bytes(h, "little") >> 2))
        except (socket.timeout, ConnectionError):
            return None
        return getattr(m, tipo) if m.WhichOneof("union") == tipo else None


def endereco(b):
    n = int.from_bytes(b, "little")
    tm = (n >> 17) & 0xFFFFFFFF
    ip = (((n >> 49) - tm) & 0xFFFFFFFF).to_bytes(4, "little")
    return ".".join(map(str, ip)), ((n & 0xFFFFFF) - (tm & 0xFFFF)) & 0xFFFF


falhas = []


def confere(nome, certo, so_novo=False):
    esperado = not (ORIGINAL and so_novo)
    ok = bool(certo) == esperado
    print(("ok    " if ok else "FALHOU"), nome, "" if esperado else "(o original nao faz mesmo)")
    if not ok:
        falhas.append(nome)


# B se registra
b = udp(B)
manda_udp(b, register_peer=r.RegisterPeer(id=ID_B))
confere("registro de B", le_udp(b, "register_peer_response") is not None)
manda_udp(b, register_pk=r.RegisterPk(id=ID_B, uuid=b"teste-uuid", pk=b"x" * 32))
p = le_udp(b, "register_pk_response")
confere("chave de B aceita", p is not None and p.result == 0)
manda_udp(b, register_peer=r.RegisterPeer(id=ID_B))
p = le_udp(b, "register_peer_response")
confere("B no ar", p is not None and not p.request_pk)

# 1) a porta UDP de A
a = udp(A)
manda_udp(a, test_nat_request=r.TestNatRequest())
p = le_udp(a, "test_nat_response")
confere("a porta UDP vista de fora", p is not None and p.port == a.getsockname()[1], so_novo=True)

# teste de NAT por TCP, como sempre
t = Tcp(A)
t.manda(test_nat_request=r.TestNatRequest())
p = t.le("test_nat_response")
confere("a porta TCP vista de fora", p is not None and p.port == t.s.getsockname()[1])


def pedido(**mais):
    t = Tcp(A)
    t.manda(punch_hole_request=r.PunchHoleRequest(
        id=ID_B, nat_type=1, licence_key=CHAVE, version="1.5.3", **mais))
    return t


# 2 e 3) ligacao direta por UDP
t = pedido(udp_port=a.getsockname()[1])
ph = le_udp(b, "punch_hole")
confere("B recebe o pedido", ph is not None and endereco(ph.socket_addr) == t.s.getsockname())
confere("o pedido leva a porta UDP de A", ph is not None and ph.udp_port == a.getsockname()[1], so_novo=True)
novo = udp(B)
for _ in range(3):  # o programa manda 3 vezes
    manda_udp(novo, punch_hole_sent=r.PunchHoleSent(
        socket_addr=ph.socket_addr, id=ID_B, relay_server="r", nat_type=1, version="1.5.3"))
p = t.le("punch_hole_response")
confere("A recebe a resposta por TCP", p is not None, so_novo=True)
confere("a resposta diz que e UDP, com a porta de B",
        p is not None and p.is_udp and endereco(p.socket_addr) == novo.getsockname(), so_novo=True)
confere("a resposta vem assinada", p is not None and len(p.pk) > 64, so_novo=True)
confere("repetida nao chega duas vezes", t.le("punch_hole_response") is None)

# programa antigo (sem porta UDP): ligacao por TCP, como sempre
t = pedido()
ph = le_udp(b, "punch_hole")
confere("pedido antigo chega a B sem porta UDP", ph is not None and ph.udp_port == 0)
tb = Tcp(B)
tb.manda(punch_hole_sent=r.PunchHoleSent(
    socket_addr=ph.socket_addr, id=ID_B, relay_server="r", nat_type=1, version="1.5.3"))
p = t.le("punch_hole_response")
confere("resposta antiga, por TCP", p is not None and not p.is_udp and endereco(p.socket_addr) == tb.s.getsockname())

# porta invalida nao passa
t = pedido(udp_port=70000)
ph = le_udp(b, "punch_hole")
confere("porta invalida e descartada", ph is not None and ph.udp_port == 0)

# repasse pelo servidor, como sempre
t = Tcp(A)
t.manda(request_relay=r.RequestRelay(id=ID_B, uuid="u1", relay_server="r", licence_key=CHAVE))
rr = le_udp(b, "request_relay")
confere("pedido de repasse chega a B", rr is not None and rr.uuid == "u1")
tb = Tcp(B)
tb.manda(relay_response=r.RelayResponse(socket_addr=rr.socket_addr, uuid="u1", relay_server="r", id=ID_B, version="1.5.3"))
p = t.le("relay_response")
confere("resposta do repasse chega a A", p is not None and p.uuid == "u1" and len(p.pk) > 64)

# chave errada e ID que nao existe
t = Tcp(A)
t.manda(punch_hole_request=r.PunchHoleRequest(id=ID_B, licence_key="errada", udp_port=5000))
p = t.le("punch_hole_response")
confere("chave errada e recusada", p is not None and p.failure == 3)
t = Tcp(A)
t.manda(punch_hole_request=r.PunchHoleRequest(id="999999999", licence_key=CHAVE))
p = t.le("punch_hole_response")
confere("ID que nao existe", p is not None and not p.socket_addr and p.failure == 0)

print("FALHAS:", falhas or "nenhuma")
sys.exit(1 if falhas else 0)
