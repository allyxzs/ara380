#!/bin/sh
# Testes de integração do ARA 380.
set -eu
cd "$(dirname "$0")/.."
falhas=0
total=0
conferir() {
    total=$((total + 1))
    if [ "$1" = "$2" ]; then
        :
    else
        falhas=$((falhas + 1))
        echo "FALHOU: $3 (esperado [$2], obtido [$1])"
    fi
}
contem() {
    total=$((total + 1))
    case "$1" in
        *"$2"*) : ;;
        *) falhas=$((falhas + 1)); echo "FALHOU: $3 não contém [$2]" ;;
    esac
}

conferir "$(./bin/ara380 --version)" "ARA 380 1.0.0" "versão"
demo=$(./bin/ara380 demo)
contem "$demo" "vence Davi, preço sobe até 95.00" "demo inglês"
contem "$demo" "lance de equilíbrio 88.00" "demo primeiro preço"
contem "$demo" "receita=(n-1)/(n+1)=0.666667" "demo receita"
contem "$demo" "primeiro preço 0.665615, segundo preço 0.666361" "demo simulação"
contem "$demo" "lance ingênuo -0.333225" "demo maldição"
contem "$demo" "licitante 1 paga 5.00, licitante 2 paga 5.00" "demo VCG"
contem "$demo" "pagamento VCG 16.00" "demo VCG variante"
contem "$demo" "Reserva ótima em [0,1]: 0.500000" "demo Myerson"
contem "$(./bin/ara380 formatos)" "Segundo preço: vence Davi, paga 95.00" "formatos"
contem "$(./bin/ara380 receita 10)" "receita=(n-1)/(n+1)=0.818182" "receita 10"
contem "$(./bin/ara380 maldicao)" "E[maior ruído]" "maldição"
contem "$(./bin/ara380 vcg)" "bem-estar 20.00" "vcg"
contem "$(./bin/ara380 myerson)" "reserva ótima 50.00" "myerson"
contem "$(./bin/ara380 api resumo)" '"linguagem":"Factor"' "api resumo"
contem "$(./bin/ara380 api receita 5)" '"receita_esperada":0.666667' "api receita"
contem "$(./bin/ara380 api vcg)" '"pagamento_1":5.00' "api vcg"
contem "$(./bin/ara380 pagina)" "Catálogo" "página"
contem "$(./bin/ara380 ajuda)" "grafico" "ajuda"

# grafico.svg gerado pelo núcleo deve ser byte-idêntico ao versionado
./bin/ara380 grafico > /tmp/ara380-grafico-teste.svg
total=$((total + 1))
if ! cmp -s /tmp/ara380-grafico-teste.svg assets/grafico.svg; then
    falhas=$((falhas + 1)); echo "FALHOU: grafico.svg difere do gerado"
fi

# testes internos em Factor (66 verificações)
./bin/ara380 testes > /tmp/ara380-testes-teste.txt
contem "$(cat /tmp/ara380-testes-teste.txt)" "66/66" "testes Factor"

echo "Integração: $((total - falhas))/$total passaram"
[ "$falhas" -eq 0 ]
