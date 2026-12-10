# Packet Tracer: VLAN, маршрутизация и ACL

Работайте локально, не в Codespaces. Официальный ресурс: https://www.netacad.com/resources/lab-downloads . Используйте доступную преподавателю совместимую версию Packet Tracer. Файл `.pkt` создаётся вручную; SVG — схема, не готовый проект. Симулятор не подключён к реальной сети Codespaces.

## Сначала выберите компанию

Откройте [индивидуальные параметры](../VARIANTS.md) и [матрицу проверок S2-03](../tasks/S2-03.md). На PC/Server в Desktop → IP Configuration задайте адрес, маску /24 и свой шлюз. На SRV → Services → HTTP включите HTTP. Для PC–Switch и Switch–Router используйте Copper Straight-Through; Switch–Switch и прямой PC–Router — Copper Cross-Over либо Auto (Automatically Choose Connection Type). На 2960 команды trunk encapsulation не нужны. Проверьте реальные имена интерфейсов (`show ip interface brief`) и состояние линков.

### TechStore

[Магазин: кассы, администрация, серверная](../assets/s2_ts-network.svg). Устройства: R1 (1941), SW1 (2960), PC-CASH, PC-ADMIN, SRV.

- PC-CASH Fa0 ↔ SW1 Fa0/1 (VLAN 10)
- PC-ADMIN Fa0 ↔ SW1 Fa0/3 (VLAN 20)
- SRV Fa0 ↔ SW1 Fa0/5 (VLAN 30)
- SW1 Gi0/1 ↔ R1 Gi0/0 (10,20,30)

Два расширенных ACL inbound: на R1 Gi0/0.10 и Gi0/0.20. В каждом сначала разрешите нужные протоколы к конкретному SRV (TCP 80; у администратора также ICMP), затем запретите оставшийся IP-трафик к серверной и другому рабочему VLAN, завершите permit ip any any. Не фильтруйте ответы SRV на серверном подинтерфейсе.

До ACL: Оба PC: HTTP и ping к SRV; ping между PC в обоих направлениях; ping собственного шлюза.

### LogiTrans

[Склад и диспетчерская: два коммутатора](../assets/s2_lt-network.svg). Устройства: R1 (1941), SW1 и SW2 (2960), PC-WH, PC-DISP, SRV.

- PC-WH Fa0 ↔ SW1 Fa0/2 (VLAN 30)
- PC-DISP Fa0 ↔ SW2 Fa0/4 (VLAN 30)
- SRV Fa0 ↔ SW2 Fa0/6 (VLAN 40)
- SW1 Gi0/1 ↔ SW2 Gi0/2 (30,40)
- SW2 Gi0/1 ↔ R1 Gi0/0 (30,40)

Создайте VLAN 30 и 40 на обоих SW; оба trunk пропускают 30,40. Расширенный ACL inbound на R1 Gi0/0.30: разрешите TCP 80 к SRV, запретите оставшийся IP-трафик к VLAN 40, завершите permit ip any any. Не используйте ACL на trunk коммутаторов для этой задачи.

До ACL: Оба PC: HTTP и ping к SRV; ping между PC через межкоммутаторный trunk; ping собственного шлюза.

### ServicePro

[Сервис: инженерная сеть и гостевой интерфейс](../assets/s2_sp-network.svg). Устройства: R1 (1941), SW1 (2960), PC-ENG1, PC-ENG2, PC-GUEST, SRV.

- PC-ENG1 Fa0 ↔ SW1 Fa0/3 (VLAN 50)
- PC-ENG2 Fa0 ↔ SW1 Fa0/5 (VLAN 50)
- SRV Fa0 ↔ SW1 Fa0/7 (VLAN 60)
- PC-GUEST Fa0 ↔ R1 Gi0/1 (отдельная подсеть, без VLAN)
- SW1 Gi0/1 ↔ R1 Gi0/0 (50,60)

Два расширенных ACL inbound: R1 Gi0/0.50 — HTTP к SRV разрешён, остальное к VLAN 60 запрещено; R1 Gi0/1 — запрет IP из гостевой подсети к VLAN 50 и 60. Оба списка завершите permit ip any any, чтобы сохранить доступ к своему шлюзу. На Gi0/1 задайте обычный IP и no shutdown; encapsulation dot1Q не используется.

До ACL: Оба инженера и гость: HTTP и ping к SRV; гость ping обоих инженеров и своего шлюза; инженеры ping друг друга.

## Пример на отдельной учебной сети

Пример VLAN 10/20, адреса 192.168.10.0/24 и 192.168.20.0/24; НЕ копируйте их в свой вариант. Команды IOS вводите по строкам в CLI.

```text
enable
configure terminal
vlan 10
 name CLIENTS
exit
vlan 20
 name SERVERS
exit
interface range fa0/1 - 2
 switchport mode access
 switchport access vlan 10
exit
interface fa0/3
 switchport mode access
 switchport access vlan 20
exit
interface gi0/1
 switchport mode trunk
 switchport trunk allowed vlan 10,20
exit
end
show vlan brief
show interfaces trunk
```

Access-порт относится к одной VLAN; trunk переносит кадры нескольких VLAN с метками 802.1Q. На 2960 не требуется `switchport trunk encapsulation dot1q`. Если порты не смежные, настраивайте каждый отдельно. Маршрутизатор:

```text
enable
configure terminal
interface gi0/0
 no shutdown
exit
interface gi0/0.10
 encapsulation dot1Q 10
 ip address 192.168.10.1 255.255.255.0
exit
interface gi0/0.20
 encapsulation dot1Q 20
 ip address 192.168.20.1 255.255.255.0
exit
end
show ip interface brief
show ip route
```

До ACL проверьте ping между клиентом и сервером, затем откройте `http://192.168.20.10` в браузере PC (в примере Server имеет .10). Повторите при первом таймауте ARP. После успешной маршрутизации настройте фильтр:

```text
configure terminal
ip access-list extended S2_CLIENTS
 permit tcp 192.168.10.0 0.0.0.255 host 192.168.20.10 eq 80
 deny ip 192.168.10.0 0.0.0.255 192.168.20.0 0.0.0.255
 permit ip any any
exit
interface gi0/0.10
 ip access-group S2_CLIENTS in
exit
end
show access-lists
show ip interface gi0/0.10
```

Wildcard 0.0.0.255 соответствует /24. ACL проверяется сверху вниз, первое совпадение определяет результат. `in` — при поступлении с VLAN клиентов на маршрутизатор. HTTP к серверу разрешён, ping к серверу запрещён; остальные обращения в данном примере разрешены последней строкой. Это не полноценный межсетевой экран и не двусторонняя политика. Проверьте HTTP и ping с обоих PC, проверьте счётчики (если доступны в модели). Если ACL блокирует всё, проверьте адреса, порядок строк и направление.

## Перенесите принцип на свой вариант

Демонстрационная конфигурация выше не является решением вашей задачи. В TechStore добавьте третий VLAN и подинтерфейс; в LogiTrans повторите VLAN и trunk на втором коммутаторе; в ServicePro настройте физический Gi0/1 как отдельную IP-подсеть. Для разрешения ping к конкретному серверу используйте `permit icmp <сеть-источник> 0.0.0.255 host <IP-сервера>` до запрета оставшегося IP-трафика. Для межсегментного запрета — `deny ip <сеть-источник> 0.0.0.255 <сеть-назначения> 0.0.0.255`. Угловые скобки и слова-заполнители заменяйте адресами, не вводите буквально. Проверяйте порядок и направление ACL. `permit ip any any` в конце сохраняет прочий трафик; это ограниченная учебная политика, не полноценный межсетевой экран.

### Диагностика

- На каждом SW: `show vlan brief`, `show interfaces trunk`. На R1: `show ip interface brief`, `show ip route` (все сети connected).
- Сначала проверьте маршрутизацию без фильтров. Если не работает, проверьте кабели, access VLAN, allowed VLAN, адрес/маску/шлюз, `no shutdown` и HTTP Service.
- После ACL: `show access-lists`, `show ip interface Gi0/0.<VLAN>` или `show ip interface Gi0/1`. Проверьте ожидаемые результаты из своей матрицы; используйте Simulation (ARP/ICMP/TCP/HTTP) при диагностике. Одна VLAN на двух SW не маршрутизируется через R1.
- На каждом SW и R1: `copy running-config startup-config` (Enter). File → Save As → `network.pkt`. Запишите `network.md` с проверками до/после и приложите файлы к коммиту.

Справка: https://tutorials.ptnetacad.net/help/default/connectionsLinks.htm ; https://www.cisco.com/c/en/us/td/docs/switches/lan/catalyst2960/software/release/15-2_2_se/configuration/guide/scg_2960/swacl.html (для справки по IOS используйте также документацию соответствующего устройства).
