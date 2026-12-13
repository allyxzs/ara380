! ARA 380 — Teoria dos leilões em Factor.
! Linguagem principal: Factor.
! Catálogo de leilão: cada formato é um lote; o martelo bate nos números.
USING: combinators command-line formatting io kernel locals math
    math.functions math.order math.parser namespaces prettyprint sequences sorting
    system ;
IN: ara380

SYMBOL: estado
SYMBOL: acc-a
SYMBOL: acc-b
SYMBOL: valor-comum
SYMBOL: testes-total
SYMBOL: testes-falhas

! ---------- formatação ----------
: f6 ( x -- s ) "%.6f" sprintf ;
: f4 ( x -- s ) "%.4f" sprintf ;
: f2 ( x -- s ) "%.2f" sprintf ;
: f1 ( x -- s ) "%.1f" sprintf ;
: inteiro ( x -- s ) "%d" sprintf ;

! ---------- gerador determinístico (LCG) ----------
: semear ( -- ) 380 estado set-global ;
: rnd ( -- u )
    estado get-global 1103515245 * 12345 + 2147483648 mod
    dup estado set-global 2147483648.0 / ;

! ---------- o lote de exemplo ----------
: valores ( -- seq ) { 82 95 67 110 74 } ;
: nomes ( -- seq ) { "Ana" "Bruno" "Clara" "Davi" "Elisa" } ;
: vencedor ( seq -- i ) dup maximum swap index ;
: maior ( seq -- x ) maximum ;
: segundo-maior ( seq -- x ) sort reverse second ;
:: nome-vencedor ( seq -- s ) seq vencedor nomes nth ;

! ---------- formatos clássicos ----------
! Inglês: o preço sobe até o segundo maior desistir.
:: preco-ingles ( seq -- p ) seq segundo-maior ;
! Holandês: o preço desce e o primeiro a aceitar paga o que aceitou
! (aproximação contínua: o próprio valor do vencedor).
:: preco-holandes ( seq -- p ) seq maior ;
! Primeiro preço: lance de equilíbrio b(v) = (n-1)/n * v (uniforme).
:: lance-equilibrio ( v n -- b ) v n 1 - n / * ;
:: preco-primeiro ( seq -- p )
    seq maior seq length lance-equilibrio ;
! Segundo preço (Vickrey): lance sincero, paga o segundo maior.
:: preco-segundo ( seq -- p ) seq segundo-maior ;
! Sombreamento (bid shading) relativo: 1/n do valor.
:: sombreamento ( n -- x ) 1 n / ;

! ---------- valores analíticos, uniforme [0,1] ----------
:: e-maximo ( n -- x ) n n 1 + / ;              ! E[v(1)] = n/(n+1)
:: e-segundo ( n -- x ) n 1 - n 1 + / ;         ! E[v(2)] = (n-1)/(n+1)
:: receita-esperada ( n -- x ) n e-segundo ;    ! equivalência de receita
:: excedente-vencedor ( n -- x ) n e-maximo n receita-esperada - ;

! ---------- simulação determinística ----------
:: sim-receita ( n rodadas -- fp sp )
    semear 0.0 acc-a set-global 0.0 acc-b set-global
    rodadas [
        n [ rnd ] replicate sort reverse
        dup first n 1 - n / * acc-a get-global + acc-a set-global
        second acc-b get-global + acc-b set-global
    ] times
    acc-a get-global rodadas / acc-b get-global rodadas / ;

! Maldição do vencedor: valor comum V~U[0,1], sinais V+U[-1/2,1/2].
! Quem vence com lance ingênuo (= sinal) paga o maior ruído.
:: sim-maldicao ( n rodadas -- lucro-ingenuo lucro-ajustado )
    semear 0.0 acc-a set-global 0.0 acc-b set-global
    rodadas [
        rnd valor-comum set-global
        n [ rnd 0.5 - ] replicate maximum valor-comum get-global +
        dup valor-comum get-global swap - acc-a get-global + acc-a set-global
        0.4 - valor-comum get-global swap - acc-b get-global + acc-b set-global
    ] times
    acc-a get-global rodadas / acc-b get-global rodadas / ;
! E[maior ruído] analítico para U[-1/2,1/2]: (n-1)/(2(n+1)).
:: e-maior-ruido ( n -- x ) n 1 - 2 n 1 + * / ;

! ---------- Myerson: reserva ótima ----------
! Uniforme [a,b]: valor virtual phi(v) = 2v - b; reserva = max(a, b/2).
:: reserva-uniforme ( a b -- r ) a b 2 / max ;
:: valor-virtual-uniforme ( v b -- phi ) 2 v * b - ;
! Exponencial de taxa lambda: phi(v) = v - 1/lambda; reserva = 1/lambda.
:: reserva-exponencial ( lambda -- r ) 1 lambda / ;

! ---------- leilão combinatório e VCG/Clarke ----------
! Itens A e B; pacotes 0=A, 1=B, 2=AB. Tabela: valor por licitante/pacote.
: tabela-1 ( -- t ) { { 10 0 10 } { 0 10 10 } { 0 0 15 } } ;
: tabela-2 ( -- t ) { { 8 0 8 } { 0 8 8 } { 0 0 20 } } ;
: candidatas ( -- seq )
    { { { 0 0 } { 1 1 } } { { 2 2 } } { { 0 0 } } { { 1 1 } }
      { { 0 2 } } { { 1 2 } } { } } ;
:: valor-pacote ( tabela licitante pacote -- v )
    licitante tabela nth pacote swap nth ;
:: bem-estar ( tabela alocacao -- w )
    alocacao [ first2 tabela rot rot valor-pacote ] map sum ;
:: melhor-alocacao ( tabela -- alocacao w )
    candidatas [ tabela swap bem-estar ] map
    dup maximum swap index
    dup candidatas nth swap drop
    dup tabela swap bem-estar ;
:: bem-estar-sem ( tabela excluido -- w )
    candidatas [ [ first excluido = not ] filter ]
    map [ tabela swap bem-estar ] map maximum ;
:: bem-estar-outros ( tabela alocacao excluido -- w )
    alocacao [ first excluido = not ] filter
    [ first2 tabela rot rot valor-pacote ] map sum ;
! Pagamento de Clarke/VCG do licitante i na alocação eficiente.
:: pagamento-vcg ( tabela i -- p )
    tabela melhor-alocacao drop
    tabela i bem-estar-sem
    swap tabela swap i bem-estar-outros - ;

! ---------- textos ----------
: linha ( s -- ) print ;

:: texto-formatos ( -- )
    "LOTE 1 — Os quatro formatos, mesmos valores" linha
    "Valores: Ana 82, Bruno 95, Clara 67, Davi 110, Elisa 74 (mil reais)" linha
    valores nome-vencedor valores preco-ingles f2
    "Inglês:        vence %s, preço sobe até %s" printf nl
    valores nome-vencedor valores preco-holandes f2
    "Holandês:      vence %s, aceita em %s" printf nl
    valores nome-vencedor valores preco-primeiro f2
    "Primeiro preço: vence %s, lance de equilíbrio %s" printf nl
    valores nome-vencedor valores preco-segundo f2
    "Segundo preço: vence %s, paga %s (Vickrey)" printf nl
    "No segundo preço, dizer a verdade é estratégia dominante." linha ;

:: texto-receita ( n -- )
    n inteiro n e-maximo f6
    "n=%s  E[maior valor]=n/(n+1)=%s" printf nl
    n receita-esperada f6 n excedente-vencedor f6
    "     receita=(n-1)/(n+1)=%s  excedente do vencedor=%s" printf nl
    n 20000 sim-receita swap f6 swap f6
    "Simulação (20000 leilões, semente 380): primeiro preço %s, segundo preço %s"
    printf nl
    "Equivalência de receita: os formatos rendem o mesmo em média." linha ;

:: texto-maldicao ( -- )
    5 e-maior-ruido f6
    "LOTE 3 — Maldição do vencedor" linha
    "Valor comum, 5 licitantes, sinais com ruído U[-0,5; 0,5]." linha
    "E[maior ruído] = (n-1)/(2(n+1)) = %s" printf nl
    5 20000 sim-maldicao swap f6 swap f6
    "Lucro médio simulado: lance ingênuo %s, lance ajustado (-0,4) %s"
    printf nl
    "Quem vence tende a ter superestimado: é a maldição do vencedor." linha ;

:: texto-vcg ( -- )
    "LOTE 4 — Leilão combinatório (itens A e B) e pagamentos VCG" linha
    "Licitante 1 quer A (10), licitante 2 quer B (10), licitante 3 quer AB (15)." linha
    tabela-1 melhor-alocacao nip f2
    "Alocação eficiente: A para 1, B para 2; bem-estar %s" printf nl
    tabela-1 0 pagamento-vcg f2 tabela-1 1 pagamento-vcg f2
    "Pagamentos de Clarke: licitante 1 paga %s, licitante 2 paga %s" printf nl
    "Variante: A vale 8, B vale 8, AB vale 20 para o licitante 3." linha
    tabela-2 melhor-alocacao nip f2 tabela-2 2 pagamento-vcg f2
    "Vence o pacote AB; bem-estar %s, pagamento VCG %s" printf nl
    "Cada um paga o dano que causa aos outros: verdade vira dominante." linha ;

:: texto-myerson ( -- )
    "LOTE 5 — Reserva ótima de Myerson" linha
    0.5 1 valor-virtual-uniforme f6
    "Uniforme [0,1]: valor virtual phi(v)=2v-1; phi(0,5)=%s" printf nl
    0 1 reserva-uniforme f6
    "Reserva ótima em [0,1]: %s (metade do teto)" printf nl
    20 100 reserva-uniforme f2
    "Uniforme [20,100]: reserva ótima %s" printf nl
    2 reserva-exponencial f6
    "Exponencial de taxa 2: reserva ótima 1/lambda = %s" printf nl
    "Abaixo da reserva, o virtual é negativo: melhor não vender." linha ;

:: demo ( -- )
    "ARA 380 — Teoria dos leilões" linha
    "O preço nasce da disputa" linha
    "" linha
    texto-formatos
    "" linha
    "LOTE 2 — Equivalência de receita" linha
    2 texto-receita
    5 texto-receita
    10 texto-receita
    "" linha
    texto-maldicao
    "" linha
    texto-vcg
    "" linha
    texto-myerson
    "" linha
    "Martelo batido: quatro formatos, uma receita média." linha ;

:: ajuda ( -- )
    "ARA 380 — Teoria dos leilões em Factor" linha
    "Uso: ara380 <comando> [argumento]" linha
    "  --version      versão" linha
    "  demo           demonstração determinística" linha
    "  formatos       inglês, holandês, primeiro e segundo preço" linha
    "  receita [n]    equivalência de receita com n licitantes" linha
    "  maldicao       maldição do vencedor" linha
    "  vcg            leilão combinatório e pagamentos de Clarke" linha
    "  myerson        reserva ótima" linha
    "  grafico        SVG da receita esperada (stdout)" linha
    "  pagina         página HTML do catálogo (stdout)" linha
    "  api <rota> [n] JSON: resumo, formatos, receita, maldicao, vcg, myerson" linha
    "  testes         verificações internas" linha
    "  ajuda          esta ajuda" linha ;

! ---------- gráfico SVG ----------
:: barra-svg ( n -- s )
    n receita-esperada 260 * :> altura
    70 n 2 - 52 * + :> x
    330 altura - :> y
    n e-maximo 260 * :> altura-max
    330 altura-max - :> y-max
    x y altura
    "<rect x=\"%d\" y=\"%.1f\" width=\"30\" height=\"%.1f\" fill=\"#7a2e2e\"/>" sprintf
    x 15 + y-max
    "<circle cx=\"%d\" cy=\"%.1f\" r=\"4\" fill=\"#1f3a5f\"/>" sprintf append
    x 15 + n
    "<text x=\"%d\" y=\"352\" text-anchor=\"middle\" font-size=\"13\" fill=\"#333\">%d</text>" sprintf append ;

:: grafico ( -- s )
    { "<?xml version=\"1.0\" encoding=\"UTF-8\"?>"
      "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"820\" height=\"460\" viewBox=\"0 0 820 460\">"
      "<rect width=\"820\" height=\"460\" fill=\"#f7f1e3\"/>"
      "<rect x=\"18\" y=\"18\" width=\"784\" height=\"424\" fill=\"none\" stroke=\"#7a2e2e\" stroke-width=\"2\"/>"
      "<text x=\"410\" y=\"58\" text-anchor=\"middle\" font-family=\"Georgia,serif\" font-size=\"26\" fill=\"#2b2118\">Receita esperada por número de licitantes</text>"
      "<text x=\"410\" y=\"84\" text-anchor=\"middle\" font-family=\"Georgia,serif\" font-size=\"15\" fill=\"#5a4a38\">barras: receita (n-1)/(n+1) · pontos: E[maior valor] n/(n+1) · valores U[0,1]</text>"
      "<line x1=\"60\" y1=\"330\" x2=\"760\" y2=\"330\" stroke=\"#2b2118\" stroke-width=\"2\"/>"
      "<line x1=\"60\" y1=\"70\" x2=\"60\" y2=\"330\" stroke=\"#2b2118\" stroke-width=\"1\"/>"
    } concat
    11 <iota> [ 2 + barra-svg ] map concat append
    { "<text x=\"410\" y=\"388\" text-anchor=\"middle\" font-family=\"Georgia,serif\" font-size=\"15\" fill=\"#5a4a38\">número de licitantes n</text>"
      "<text x=\"410\" y=\"420\" text-anchor=\"middle\" font-family=\"Georgia,serif\" font-size=\"14\" fill=\"#7a2e2e\">ARA 380 · catálogo de leilões · lote gráfico</text>"
      "</svg>"
    } concat append ;

! ---------- página HTML ----------
:: pagina ( -- s )
    { "<!DOCTYPE html><html lang=\"pt-BR\"><head><meta charset=\"utf-8\">"
      "<title>ARA 380 — Catálogo de leilões</title><style>"
      "body{background:#f7f1e3;color:#2b2118;font-family:Georgia,serif;margin:0;padding:32px}"
      ".catalogo{max-width:760px;margin:0 auto;border:2px solid #7a2e2e;padding:36px 44px;background:#fbf6ea}"
      "h1{text-align:center;font-size:34px;margin:4px 0} .slogan{text-align:center;font-style:italic;color:#7a2e2e}"
      "h2{border-bottom:1px solid #b39b78;padding-bottom:4px;margin-top:30px}"
      "table{border-collapse:collapse;width:100%} td,th{border-bottom:1px dotted #b39b78;padding:6px 8px;text-align:left}"
      ".lote{letter-spacing:2px;color:#7a2e2e;font-size:13px} button{background:#7a2e2e;color:#fbf6ea;border:0;padding:8px 16px;font-family:Georgia,serif;cursor:pointer}"
      "input{width:60px;padding:6px;font-family:Georgia,serif} pre{background:#f1e7d0;padding:12px;white-space:pre-wrap}"
      "</style></head><body><div class=\"catalogo\">"
      "<p class=\"lote\" style=\"text-align:center\">CATÁLOGO · SESSÃO ÚNICA · LOTS 380</p>"
      "<h1>ARA 380 — Teoria dos leilões</h1>"
      "<p class=\"slogan\">O preço nasce da disputa</p>"
    } concat
    "<h2>Lote 1 — Os quatro formatos</h2><p>Valores (mil reais): Ana 82, Bruno 95, Clara 67, Davi 110, Elisa 74.</p><table><tr><th>Formato</th><th>Vencedor</th><th>Preço</th></tr>"
    append
    valores nome-vencedor valores preco-ingles f2
    "<tr><td>Inglês</td><td>%s</td><td>%s</td></tr>" sprintf append
    valores nome-vencedor valores preco-holandes f2
    "<tr><td>Holandês</td><td>%s</td><td>%s</td></tr>" sprintf append
    valores nome-vencedor valores preco-primeiro f2
    "<tr><td>Primeiro preço</td><td>%s</td><td>%s</td></tr>" sprintf append
    valores nome-vencedor valores preco-segundo f2
    "<tr><td>Segundo preço (Vickrey)</td><td>%s</td><td>%s</td></tr></table>" sprintf append
    { "<h2>Lote 2 — Equivalência de receita</h2>"
      "<p>Licitantes com valores U[0,1]: receita média (n-1)/(n+1) em qualquer formato padrão.</p>"
      "<label>Licitantes n: <input id=\"n\" type=\"number\" value=\"5\" min=\"2\" max=\"50\"></label> "
      "<button onclick=\"consultar()\">Bater o martelo</button><pre id=\"saida\">—</pre>"
      "<h2>Lote 3 — VCG e Myerson</h2>"
      "<p>Combinatório: A=10, B=10, AB=15 → bem-estar 20, pagamentos de Clarke 5 e 5. "
      "Reserva ótima de Myerson em U[0,1]: 0,5.</p>"
      "<script>async function consultar(){const n=document.getElementById('n').value;"
      "const r=await fetch('/api/receita?n='+n);const j=await r.json();"
      "document.getElementById('saida').textContent=JSON.stringify(j,null,2);}</script>"
      "</div></body></html>"
    } concat append ;

! ---------- API JSON ----------
:: api-resumo ( -- s )
    "{\"projeto\":\"ARA 380\",\"dominio\":\"teoria dos leilões\",\"linguagem\":\"Factor\",\"slogan\":\"O preço nasce da disputa\"}" ;
:: api-formatos ( -- s )
    valores nome-vencedor valores preco-ingles f2
    valores preco-holandes f2 valores preco-primeiro f2
    valores preco-segundo f2
    "{\"vencedor\":\"%s\",\"ingles\":%s,\"holandes\":%s,\"primeiro_preco\":%s,\"segundo_preco\":%s}"
    sprintf ;
:: api-receita ( n -- s )
    n inteiro n e-maximo f6 n receita-esperada f6
    n 20000 sim-receita swap f6 swap f6
    "{\"n\":%s,\"e_maior_valor\":%s,\"receita_esperada\":%s,\"sim_primeiro_preco\":%s,\"sim_segundo_preco\":%s}"
    sprintf ;
:: api-maldicao ( -- s )
    5 e-maior-ruido f6 5 20000 sim-maldicao swap f6 swap f6
    "{\"n\":5,\"e_maior_ruido\":%s,\"lucro_ingenuo\":%s,\"lucro_ajustado\":%s}"
    sprintf ;
:: api-vcg ( -- s )
    tabela-1 melhor-alocacao nip f2 tabela-1 0 pagamento-vcg f2
    tabela-1 1 pagamento-vcg f2 tabela-2 2 pagamento-vcg f2
    "{\"bem_estar\":%s,\"pagamento_1\":%s,\"pagamento_2\":%s,\"pagamento_pacote_variante\":%s}"
    sprintf ;
:: api-myerson ( -- s )
    0 1 reserva-uniforme f6 20 100 reserva-uniforme f2
    2 reserva-exponencial f6
    "{\"reserva_uniforme_0_1\":%s,\"reserva_uniforme_20_100\":%s,\"reserva_exponencial_taxa_2\":%s}"
    sprintf ;

:: api ( rota n -- )
    rota {
        { "resumo" [ api-resumo print ] }
        { "formatos" [ api-formatos print ] }
        { "receita" [ n api-receita print ] }
        { "maldicao" [ api-maldicao print ] }
        { "vcg" [ api-vcg print ] }
        { "myerson" [ api-myerson print ] }
        [ drop "{\"erro\":\"rota desconhecida\"}" print ]
    } case ;

! ---------- testes internos ----------
:: perto ( a b tol -- ? ) a b - abs tol < ;
:: conferir ( ok nome -- )
    testes-total get-global 1 + testes-total set-global
    ok [ ] [ testes-falhas get-global 1 + testes-falhas set-global
              "FALHOU: " nome append print ] if ;

:: testes ( -- )
    0 testes-total set-global 0 testes-falhas set-global
    valores vencedor 3 = "vencedor Davi" conferir
    valores nome-vencedor "Davi" = "nome vencedor" conferir
    valores maior 110 = "maior 110" conferir
    valores segundo-maior 95 = "segundo 95" conferir
    valores preco-ingles 95 = "ingles 95" conferir
    valores preco-holandes 110 = "holandes 110" conferir
    valores preco-segundo 95 = "segundo preco 95" conferir
    valores preco-primeiro 88.0 0.000001 perto "primeiro preco 88" conferir
    110 5 lance-equilibrio 88.0 0.000001 perto "lance equilibrio" conferir
    100 2 lance-equilibrio 50.0 0.000001 perto "lance n=2" conferir
    100 10 lance-equilibrio 90.0 0.000001 perto "lance n=10" conferir
    5 sombreamento 0.2 0.000001 perto "sombreamento 1/5" conferir
    2 e-maximo 0.666667 0.000001 perto "E max n=2" conferir
    5 e-maximo 0.833333 0.000001 perto "E max n=5" conferir
    10 e-maximo 0.909091 0.000001 perto "E max n=10" conferir
    2 receita-esperada 0.333333 0.000001 perto "receita n=2" conferir
    5 receita-esperada 0.666667 0.000001 perto "receita n=5" conferir
    10 receita-esperada 0.818182 0.000001 perto "receita n=10" conferir
    5 excedente-vencedor 0.166667 0.000001 perto "excedente n=5" conferir
    5 20000 sim-receita drop 0.665615 0.000001 perto "sim fp n=5" conferir
    5 20000 sim-receita nip 0.666361 0.000001 perto "sim sp n=5" conferir
    2 20000 sim-receita drop 0.332896 0.000001 perto "sim fp n=2" conferir
    2 20000 sim-receita nip 0.333856 0.000001 perto "sim sp n=2" conferir
    10 20000 sim-receita drop 0.817206 0.000001 perto "sim fp n=10" conferir
    10 20000 sim-receita nip 0.818120 0.000001 perto "sim sp n=10" conferir
    5 20000 sim-receita drop 5 receita-esperada 0.01 perto
        "sim fp perto analitico" conferir
    5 20000 sim-receita nip 5 receita-esperada 0.01 perto
        "sim sp perto analitico" conferir
    5 e-maior-ruido 0.333333 0.000001 perto "E maior ruido" conferir
    2 e-maior-ruido 0.166667 0.000001 perto "E maior ruido n=2" conferir
    5 20000 sim-maldicao drop -0.333225 0.000001 perto "maldicao ingenuo" conferir
    5 20000 sim-maldicao nip 0.066775 0.000001 perto "maldicao ajustado" conferir
    5 20000 sim-maldicao drop 0 < "maldicao lucro negativo" conferir
    0 1 reserva-uniforme 0.5 0.000001 perto "myerson 0-1" conferir
    20 100 reserva-uniforme 50.0 0.000001 perto "myerson 20-100" conferir
    60 100 reserva-uniforme 60 = "myerson piso a" conferir
    0.5 1 valor-virtual-uniforme 0.0 0.000001 perto "virtual 0.5" conferir
    0.25 1 valor-virtual-uniforme -0.5 0.000001 perto "virtual 0.25" conferir
    2 reserva-exponencial 0.5 0.000001 perto "myerson exponencial" conferir
    4 reserva-exponencial 0.25 0.000001 perto "myerson exp 4" conferir
    tabela-1 melhor-alocacao nip 20 = "vcg bem-estar 20" conferir
    tabela-1 0 pagamento-vcg 5 = "vcg pagamento 1" conferir
    tabela-1 1 pagamento-vcg 5 = "vcg pagamento 2" conferir
    tabela-1 2 pagamento-vcg 0 = "vcg perdedor paga 0" conferir
    tabela-2 melhor-alocacao nip 20 = "vcg variante bem-estar" conferir
    tabela-2 2 pagamento-vcg 16 = "vcg variante pagamento 16" conferir
    tabela-1 0 bem-estar-sem 15 = "sem 1 bem-estar 15" conferir
    tabela-2 2 bem-estar-sem 16 = "sem 3 variante 16" conferir
    grafico "<svg" subseq-of? "grafico svg" conferir
    grafico "Receita esperada" subseq-of? "grafico titulo" conferir
    pagina "Catálogo" subseq-of? "pagina catalogo" conferir
    pagina "Davi" subseq-of? "pagina vencedor" conferir
    api-resumo "Factor" subseq-of? "api resumo" conferir
    api-formatos "95.00" subseq-of? "api formatos" conferir
    5 api-receita "0.666667" subseq-of? "api receita" conferir
    api-maldicao "-0.333225" subseq-of? "api maldicao" conferir
    api-vcg "5.00" subseq-of? "api vcg" conferir
    api-myerson "0.500000" subseq-of? "api myerson" conferir
    semear rnd 0.268451 0.000001 perto "rnd primeiro" conferir
    semear rnd drop rnd 0.478311 0.000001 perto "rnd segundo" conferir
    1 3 / f6 "0.333333" = "formato f6" conferir
    88.0 f2 "88.00" = "formato f2" conferir
    valores length 5 = "cinco licitantes" conferir
    { 10 20 } vencedor 1 = "vencedor simples" conferir
    { 10 20 } segundo-maior 10 = "segundo simples" conferir
    3 receita-esperada 0.5 0.000001 perto "receita n=3" conferir
    3 e-maximo 0.75 0.000001 perto "E max n=3" conferir
    testes-total get-global testes-falhas get-global - inteiro
    testes-total get-global inteiro
    "Testes Factor: %s/%s passaram" sprintf print
    testes-falhas get-global 0 > [ 1 exit ] when ;

! ---------- entrada ----------
:: argumento ( i padrao -- s )
    command-line get dup length i > [ i swap nth ] [ drop padrao ] if ;

:: main ( -- )
    0 "demo" argumento :> comando
    comando {
        { "--version" [ "ARA 380 1.0.0" print ] }
        { "versao" [ "ARA 380 1.0.0" print ] }
        { "demo" [ demo ] }
        { "formatos" [ texto-formatos ] }
        { "receita" [ 1 "5" argumento string>number >integer texto-receita ] }
        { "maldicao" [ texto-maldicao ] }
        { "vcg" [ texto-vcg ] }
        { "myerson" [ texto-myerson ] }
        { "grafico" [ grafico print ] }
        { "pagina" [ pagina print ] }
        { "api" [ 1 "resumo" argumento
                  2 "5" argumento string>number >integer api ] }
        { "testes" [ testes ] }
        { "ajuda" [ ajuda ] }
        { "help" [ ajuda ] }
        { "--help" [ ajuda ] }
        [ drop ajuda 1 exit ]
    } case ;

MAIN: main
