#!/bin/sh
# Compila e roda todos os testbenches unitários (tb/unidade/tb_*.v)
# e mostra só as linhas de resultado (TESTE OK / FALHOU / ERRO).
cd "$(dirname "$0")" || exit 1
mkdir -p build

falhas=0
for tb in tb/unidade/tb_*.v; do
    nome=$(basename "$tb" .v)
    if ! iverilog -I rtl -o "build/$nome" "$tb"; then
        echo "FALHOU: $nome (erro de compilacao)"
        falhas=$((falhas + 1))
        continue
    fi
    saida=$(vvp "build/$nome" | grep -E 'TESTE OK|FALHOU|ERRO')
    echo "$saida"
    echo "$saida" | grep -q '^TESTE OK' || falhas=$((falhas + 1))
done

[ "$falhas" -eq 0 ]
