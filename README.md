# ARA 380 — Teoria dos leilões em Factor

![logo](assets/logo.svg)

**O preço nasce da disputa**

![demo](assets/demo.gif)

Um catálogo de leilão impresso, lote a lote: os quatro formatos
clássicos sobre os mesmos valores, a equivalência de receita, a
maldição do vencedor, o leilão combinatório com pagamentos VCG e a
reserva ótima de Myerson. Todo o núcleo matemático é escrito em
**Factor**, a linguagem concatenativa baseada em pilha — cada palavra
empilha, combina e bate o martelo.

![print](assets/print.png)

![gráfico](assets/grafico.svg)

## Perguntas e respostas

| Pergunta | Resposta |
|---|---|
| Valores 82, 95, 67, 110, 74: quem vence e por quanto no inglês? | Davi (110), preço sobe até **95,00** |
| E no holandês? | Davi aceita em **110,00** (aproximação contínua) |
| Lance de equilíbrio no primeiro preço, n=5, v=110? | b(v)=(n−1)/n·v = **88,00** |
| Segundo preço (Vickrey)? | Davi paga **95,00**; verdade é estratégia dominante |
| Receita média com n=5, valores U[0,1]? | (n−1)/(n+1) = **0,666667** em qualquer formato padrão |
| E[maior valor] com n=5? | n/(n+1) = **0,833333** |
| Simulação de 20.000 leilões, n=5? | primeiro preço **0,665615**, segundo preço **0,666361** |
| Maldição do vencedor: lucro do lance ingênuo? | **−0,333225** em média; ajustando −0,4, **+0,066775** |
| Combinatório A=10, B=10, AB=15: bem-estar e pagamentos VCG? | bem-estar **20**, pagamentos **5** e **5** |
| Variante A=8, B=8, AB=20? | vence o pacote, pagamento VCG **16** |
| Reserva ótima de Myerson em U[0,1]? | **0,5**; em U[20,100], **50**; exponencial taxa 2, **0,5** |

## Como rodar

Requer o Factor 0.100 (release oficial). O lançador procura, nesta
ordem: `$FACTOR_BIN`, `~/factor-ara380/factor`, `./factor/factor` e
`factor` no PATH. Atenção: `/usr/bin/factor` do coreutils **não** é a
linguagem Factor.

```sh
chmod +x bin/ara380
./bin/ara380 --version
./bin/ara380 demo
./bin/ara380 receita 10
make test
make serve   # http://127.0.0.1:3800
```

Saída real de `./bin/ara380 formatos`:

```text
LOTE 1 — Os quatro formatos, mesmos valores
Valores: Ana 82, Bruno 95, Clara 67, Davi 110, Elisa 74 (mil reais)
Inglês:        vence Davi, preço sobe até 95.00
Holandês:      vence Davi, aceita em 110.00
Primeiro preço: vence Davi, lance de equilíbrio 88.00
Segundo preço: vence Davi, paga 95.00 (Vickrey)
No segundo preço, dizer a verdade é estratégia dominante.
```

Saída real de `./bin/ara380 receita 5`:

```text
n=5  E[maior valor]=n/(n+1)=0.833333
     receita=(n-1)/(n+1)=0.666667  excedente do vencedor=0.166667
Simulação (20000 leilões, semente 380): primeiro preço 0.665615, segundo preço 0.666361
Equivalência de receita: os formatos rendem o mesmo em média.
```

## Comandos

| Comando | O que faz |
|---|---|
| `--version` | `ARA 380 1.0.0` |
| `demo` | demonstração determinística completa (47 linhas) |
| `formatos` | inglês, holandês, primeiro e segundo preço |
| `receita [n]` | equivalência de receita com n licitantes |
| `maldicao` | maldição do vencedor |
| `vcg` | leilão combinatório e pagamentos de Clarke |
| `myerson` | reserva ótima |
| `grafico` | SVG da receita esperada (stdout) |
| `pagina` | página HTML do catálogo (stdout) |
| `api <rota> [n]` | JSON: `resumo`, `formatos`, `receita`, `maldicao`, `vcg`, `myerson` |
| `testes` | 66 verificações internas em Factor |
| `ajuda` | ajuda |

## Web e API

`make serve` sobe um despachante Python mínimo em **127.0.0.1:3800**
(o núcleo é todo Factor; o despachante só repassa rotas). A página é
o catálogo impresso: papel creme, serifada, números de lote.

- `GET /` — página do catálogo
- `GET /api/resumo`, `/api/formatos`, `/api/maldicao`, `/api/vcg`,
  `/api/myerson` — JSON
- `GET /api/receita?n=5` — JSON com simulação (`n` de 2 a 50; fora
  disso, 400)
- rota desconhecida: 404; método diferente de GET: 405

Exemplo real de `GET /api/receita?n=5`:

```json
{"n":5,"e_maior_valor":0.833333,"receita_esperada":0.666667,"sim_primeiro_preco":0.665615,"sim_segundo_preco":0.666361}
```

## A matemática, lote a lote

**Lote 1 — formatos.** Inglês e segundo preço param no segundo maior
valor; o holandês, na aproximação contínua, cobra o valor do
vencedor; no primeiro preço o equilíbrio simétrico com valores
U[0,1] é sombrear o lance: b(v) = (n−1)/n · v.

**Lote 2 — equivalência de receita.** Sob valores privados
independentes, neutralidade ao risco e simetria, todo formato padrão
rende o mesmo em média: E[receita] = (n−1)/(n+1), enquanto
E[maior valor] = n/(n+1). A simulação determinística (LCG próprio,
semente 380, 20.000 leilões) confirma: n=5 rende 0,665615 no
primeiro preço e 0,666361 no segundo, contra 0,666667 analíticos.

**Lote 3 — maldição do vencedor.** Com valor comum e sinais ruidosos,
vencer é má notícia: o vencedor tende a ter o maior ruído
(E[maior ruído] = (n−1)/(2(n+1)) = 0,333333 para n=5). Lance ingênuo
perde 0,333225 em média na simulação; sombrear 0,4 vira o jogo para
+0,066775.

**Lote 4 — combinatório e VCG.** Itens A e B, pacotes A, B e AB. O
código enumera as alocações candidatas, escolhe a de maior bem-estar
e cobra de cada vencedor o pagamento de Clarke: o dano causado aos
outros. A=10, B=10, AB=15 → bem-estar 20, pagamentos 5 e 5.

**Lote 5 — Myerson.** A reserva ótima zera o valor virtual:
φ(v) = 2v − b no uniforme [a,b] (reserva max(a, b/2)) e
φ(v) = v − 1/λ no exponencial (reserva 1/λ).

## Testes

```sh
make test
```

66 verificações internas em Factor (âncoras analíticas, simulações
com semente fixa conferidas independentemente, VCG por enumeração,
gráfico/página/API) e testes de integração em shell, incluindo o
`grafico.svg` byte-idêntico ao gerado pelo núcleo.

## Estrutura

```text
bin/ara380            lançador (localiza o Factor)
src/ara380.factor     núcleo completo em Factor
src/web.py            despachante web mínimo (127.0.0.1:3800)
tests/testes.sh       integração
tools/make_gifs.py    gera demo.gif e print.png da demo real
assets/               logo.svg, grafico.svg, demo.gif, print.png
```

## Ressalvas honestas

- O holandês é a aproximação contínua (preço = valor do vencedor);
  com relógio discreto o preço pararia um degrau acima.
- A equivalência de receita vale sob as hipóteses clássicas
  (valores privados independentes, simetria, neutralidade ao risco);
  aversão ao risco, por exemplo, favorece o primeiro preço.
- O combinatório é didático: dois itens, três licitantes, alocações
  enumeradas — o problema geral de determinação de vencedores é NP-difícil.
- Cada invocação recompila o fonte Factor (~2 s); a simulação de
  20.000 leilões é o custo dominante dos comandos `receita`/`demo`.
- O ajuste de −0,4 na maldição do vencedor é ilustrativo, não o
  lance de equilíbrio exato do modelo de valor comum.

## Licença

MIT © 2026 allyxzs. Veja [LICENSE](LICENSE).
