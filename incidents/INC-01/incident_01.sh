#!/usr/bin/env bash
# INC-01. Учебная подготовка неисправности в отдельном Codespace.
# Публикуется студентам только в момент выдачи инцидента.
set -euo pipefail

if [[ "${1:-}" != '--prepare' ]]; then
  echo 'Использование: bash incidents/INC-01/incident_01.sh --prepare' >&2
  exit 2
fi

if [[ ! -f compose.yaml || ! -d .git || ! -f .env ]]; then
  echo 'Ошибка: запустите сценарий из корня ЛИЧНОГО стенда с выбранным вариантом.' >&2
  exit 2
fi

branch="$(git branch --show-current)"
if [[ "$branch" != 'sprint-01/incident-01' ]]; then
  echo "Ошибка: текущая ветка '$branch', требуется sprint-01/incident-01." >&2
  echo 'Не запускайте сценарий в main или в основном Codespace.' >&2
  exit 2
fi

set -a
# shellcheck disable=SC1091
source .env
set +a
if [[ ! "${UNIT_CODE:-}" =~ ^(TS|LT|SP)-[0-9]{2}$ ]]; then
  echo 'Ошибка: неверный UNIT_CODE в .env.' >&2
  exit 2
fi

file="web/public/variants/${UNIT_CODE}/index.html"
url="http://127.0.0.1:8080/variants/${UNIT_CODE}/"
if [[ ! -f "$file" ]]; then
  echo "Ошибка: учебная страница не найдена: $file" >&2
  exit 2
fi

if ! docker compose ps --status running --services 2>/dev/null | grep -Fxq nginx; then
  echo 'Ошибка: сначала запустите учебный стенд и проверьте Nginx.' >&2
  exit 2
fi

initial="$(curl -sS -o /dev/null -w '%{http_code}' --max-time 10 "$url")"
if [[ "$initial" != 200 ]]; then
  echo "Ошибка: сначала нужен рабочий HTTP 200, сейчас HTTP $initial. Ничего не меняли." >&2
  exit 2
fi

# Сохраняем исходные права только для восстановления преподавателем.
state_dir="${HOME}/.local/state/pm01-incidents"
mkdir -p "$state_dir"
state="${state_dir}/INC-01-${UNIT_CODE}.mode"
if [[ -f "$state" ]]; then
  echo 'Ошибка: сценарий уже запускался в этом Codespace. Повторно ничего не меняли.' >&2
  exit 2
fi
stat -c '%a' "$file" > "$state"
chmod 000 "$file"

# Изменения прав внутри контейнеров иногда ведут себя по-разному; проверяем симптом.
# При транспортной ошибке curl тоже возвращаем исходные права.
# Иначе set -e завершит сценарий до отката.
if ! result="$(curl -sS -o /dev/null -w '%{http_code}' --max-time 10 "$url")"; then
  result="${result:-000} (ошибка соединения)"
fi
if [[ "$result" != 403 ]]; then
  chmod "$(cat "$state")" "$file"
  rm -f "$state"
  echo "Не удалось получить ожидаемый симптом: HTTP $result. Исходные права восстановлены." >&2
  exit 1
fi

printf 'INC-01 подготовлен.\nПроверьте доступность страницы подразделения, журналы и состояние сервиса.\nСохраните доказательства до исправления.\n'
