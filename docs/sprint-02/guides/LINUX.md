# Linux: пользователи, группы и права

Работаем в личном Linux Codespace с sudo. Не меняем `vscode`, права `web/public` и системные политики sudo. Пользователи и права ОС не хранятся в Git: записывайте выполненные команды в свой `linux.md`.

**Кто выполняет команду?**

```bash
whoami
id
groups
getent passwd s2operator
getent group s2readers
```

Создайте учебные записи один раз, если их ещё нет. `-m` создаёт домашний каталог, `-s` задаёт оболочку, `-aG` добавляет к дополнительной группе, не удаляя остальные.

```bash
sudo groupadd s2readers
sudo useradd -m -s /bin/bash s2operator
sudo useradd -m -s /bin/bash s2guest
sudo usermod -aG s2readers s2operator
id s2operator
```

Если записи уже создавали на занятии, проверьте их вместо повторного создания. Не выдавайте учебным пользователям sudo или реальные пароли.

**Разрешаем чтение отдельного ресурса.** Пример на новом каталоге `/opt/pm01-s2`. Если он занят другой работой, остановитесь. Подставьте собственный код вместо SP-35.

```bash
sudo mkdir -p /opt/pm01-s2
sudo chown root:s2readers /opt/pm01-s2
sudo chmod 750 /opt/pm01-s2
printf 'unit=SP-35\n' | sudo tee /opt/pm01-s2/status.txt
sudo chown root:s2readers /opt/pm01-s2/status.txt
sudo chmod 640 /opt/pm01-s2/status.txt
```

`750` даёт группе проход и чтение списка каталога. `640` даёт группе только чтение файла. Не используйте `chmod 777`.

```bash
ls -ld /opt/pm01-s2
sudo ls -l /opt/pm01-s2/status.txt
sudo -u s2operator cat /opt/pm01-s2/status.txt
sudo -u s2guest cat /opt/pm01-s2/status.txt
```

Оператор читает, гость получает `Permission denied`. Проверка от root не доказывает права обычного пользователя. Для проверки записи можно выполнить `sudo -u s2operator test -w /opt/pm01-s2/status.txt; echo $?` (ожидается 1).

**ACL.** Если `getfacl` отсутствует, установите `sudo apt-get update` и `sudo apt-get install -y acl` в Debian/Ubuntu Codespace. Если файловая система не поддерживает ACL, согласуйте демонстрацию в учебной VM.

```bash
sudo setfacl -m u:s2guest:--x /opt/pm01-s2
sudo setfacl -m u:s2guest:r-- /opt/pm01-s2/status.txt
sudo getfacl /opt/pm01-s2/status.txt
sudo -u s2guest cat /opt/pm01-s2/status.txt
```

Гость теперь читает известный файл. `+` в `ls -l` обычно указывает на расширенный механизм доступа; смотрите `getfacl`. Маска ограничивает эффективные права группы и именованных записей. Уберите только временные записи:

```bash
sudo setfacl -x u:s2guest /opt/pm01-s2/status.txt
sudo setfacl -x u:s2guest /opt/pm01-s2
sudo -u s2guest cat /opt/pm01-s2/status.txt
sudo -u s2operator cat /opt/pm01-s2/status.txt
```

Гость снова получает отказ, оператор читает. Сохраните матрицу, команды и результаты до/после в `linux.md`. Не добавляйте `/etc/shadow` или пароли.
