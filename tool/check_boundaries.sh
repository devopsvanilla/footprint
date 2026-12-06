#!/usr/bin/env bash
# Falha se algum pacote importar algo proibido pela regra de dependência
# (AGENTS.md, seção 2.3). Pacotes ainda não criados são ignorados.
set -euo pipefail
cd "$(dirname "$0")/.."

fail=0

check() { # <dir lib> <regex proibido> <descrição>
  local dir="$1" pattern="$2" desc="$3"
  [[ -d "$dir" ]] || return 0
  if grep -rnE --include='*.dart' "$pattern" "$dir"; then
    echo "ERRO: $dir — $desc" >&2
    fail=1
  fi
}

check packages/footprint_geometry/lib \
  "import '(package:(flutter|footprint_(sensors|render|export))|dart:(ui|io))" \
  "footprint_geometry deve ser Dart puro e não depender de outros pacotes do projeto"
check packages/footprint_sensors/lib \
  "import '(package:(flutter|footprint_sensors_native|footprint_render|footprint_export)|dart:ui)" \
  "footprint_sensors deve ser Dart puro e não conhecer a camada nativa"
check packages/footprint_export/lib \
  "import '(package:(flutter|footprint_sensors)|dart:(ui|io))" \
  "footprint_export devolve bytes/strings; sem Flutter, sensores ou I/O"
check packages/footprint_render/lib \
  "import 'package:footprint_sensors(_native)?/" \
  "footprint_render não conhece sensores"

for domain in apps/mobile/lib/features/*/domain; do
  check "$domain" "import '(package:flutter|.*/(data|presentation)/)" \
    "domain de feature não importa Flutter, data nem presentation"
done

if [[ $fail -eq 0 ]]; then echo "Fronteiras OK"; fi
exit $fail
