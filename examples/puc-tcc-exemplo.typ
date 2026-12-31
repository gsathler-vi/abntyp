// Exemplo de trabalho acadêmico com o perfil PUC Minas
//
// Na raiz do abntyp:  typst compile --root . examples/puc-tcc-exemplo.typ
//
// As linhas "ORIENTAÇÃO" lembram regras de escrita que o modelo não confere sozinho.

#import "../src/perfis/puc.typ": *

#show: dados.with(
  titulo: "Título do trabalho",
  subtitulo: "subtítulo do trabalho",
  autor: "Nome do Autor",
  instituicao: "Pontifícia Universidade Católica de Minas Gerais",
  programa: "Programa de Pós-Graduação em Exemplo",
  local: "Belo Horizonte",
  ano: 2026,
  natureza: "Dissertação apresentada ao Programa de Pós-Graduação em Exemplo da Pontifícia Universidade Católica de Minas Gerais",
  objetivo: "como requisito parcial para obtenção do título de Mestre em Exemplo.",
  orientador: "Prof. Dr. Nome do Orientador",
  // ORIENTAÇÃO: de 3 a 5 palavras-chave.
  palavras-chave: ("primeira palavra", "segunda palavra", "terceira palavra"),
)
#show: normas-abnt

// `puc` vem depois de `normas-abnt`. As siglas são definidas uma vez, aqui.
#show: puc.with(siglas: (
  "ABNT": "Associação Brasileira de Normas Técnicas",
  "IBGE": "Instituto Brasileiro de Geografia e Estatística",
  "TIC": ("tecnologia da informação e comunicação", "tecnologias da informação e comunicação"),
))

#capa() // mais de um autor: dados(autor: ("Nome Um", "Nome Dois"))
#folha-rosto()
// #ficha-catalografica(image("ficha.pdf")) // mestrado e doutorado: PDF da biblioteca

#errata(
  referencia: [AUTOR, Nome do. *Título do trabalho*: subtítulo do trabalho. 2026. Dissertação (Mestrado em Exemplo) -- Pontifícia Universidade Católica de Minas Gerais, Belo Horizonte, 2026.],
  itens: ((folha: 16, linha: 10, errado: "auto-clavado", correto: "autoclavado"),),
)

// ORIENTAÇÃO: sem `data:`, sai o espaço para preencher depois da defesa.
#folha-aprovacao(
  data: "10 de março de 2026",
  banca: (
    (titulacao: "Prof. Dr.", nome: "Nome do Orientador", instituicao: "PUC Minas", funcao: "Orientador"),
    (titulacao: "Profa. Dra.", nome: "Nome da Professora", instituicao: "PUC Minas", funcao: "Banca Examinadora"),
    (titulacao: "Prof. Dr.", nome: "Nome do Professor", instituicao: "UFMG", funcao: "Banca Examinadora"),
  ),
)

#dedicatoria[Dedico este trabalho a quem o tornou possível.]
#agradecimentos[Agradeço a todas as pessoas que contribuíram para este trabalho.]
#epigrafe[Texto da epígrafe.][Autor, 2020, p. 10]

// ORIENTAÇÃO: resumo em parágrafo único, de 150 a 500 palavras no trabalho acadêmico,
// com objetivo, método, resultados e conclusões.
#resumo[
  Este texto ocupa o lugar do resumo. Ele apresenta o objetivo, o método, os resultados e as conclusões do trabalho em um único parágrafo.
]

#resumo-en(palavras-chave: ("first word", "second word", "third word"))[
  This text takes the place of the abstract.
]

#lista-ilustracoes() // uma lista para cada tipo: figuras, gráficos, quadros, mapas etc.
#lista-tabelas()
#lista-siglas() // monta-se com o que foi escrito com #sigla(...)
#sumario()

= Introdução

// ORIENTAÇÃO: toda seção precisa ter texto. Não ponha um título logo abaixo do outro.
Na primeira vez, a sigla aparece com o nome completo, como em #sigla("ABNT"). Daí em diante sai sozinha: #sigla("ABNT"). O plural também funciona: #sigla("TIC", plural: true).

== Seção secundária

O #idx("título de seção", subtermo: "secundário") título secundário tem só a inicial maiúscula e vai em negrito.

=== Seção terciária

O #idx("título de seção", subtermo: "terciário") terciário vai em negrito e itálico.

==== Seção quaternária

O quaternário vai em itálico.

===== Seção quinária

O quinário não tem destaque.

= Desenvolvimento

// Epígrafe na abertura de seção: opcional.
#epigrafe-secao(<livro>, pagina: 9)[Texto da epígrafe da seção, escolhido por ter relação com o assunto dela]

// `#idx("termo")` marca a página para o índice e não imprime nada.
Os #idx("alínea") assuntos sem título próprio são divididos em alíneas:

+ a primeira alínea começa com letra minúscula e termina com ponto e vírgula;
+ a segunda alínea tem subalíneas:
  - a subalínea começa com travessão;
  - a última subalínea também termina com ponto e vírgula, se houver outra alínea depois;
+ a última alínea termina com ponto.

== Citações

// As obras ficam no .bib, com uma chave cada. `@chave` cita entre parênteses; `#pag(<chave>)`
// põe o autor na frase. O `@tipo` da entrada decide a forma da referência na lista.
A citação indireta traz o autor e o ano @artigo. Várias obras cabem no mesmo parêntese @tese @lei-online. Com o autor na frase, como em #pag(<capitulo>, 16), só o ano e a página ficam entre parênteses. A de segunda mão indica as duas fontes #apud("Freire", 1994, <artigo-online>, 7).

// ORIENTAÇÃO: o ponto final vem depois da chamada, e não antes.
A citação direta de até três linhas vai entre aspas: #citacao-curta(<livro>, pagina: 45)[as aspas "de dentro" viram simples]. A de mais de três linhas sai recuada, em letra menor e sem aspas. Se você destacar um trecho, avise na chamada:

#citacao-longa(<livro-orgao-publico>, pagina: "12-13", grifo: "nosso")[
  Este trecho ocupa o lugar de uma citação longa. Ele precisa ter mais de três linhas no trabalho pronto, com recuo de quatro centímetros da margem esquerda, letra de tamanho dez e espaço simples, para que o leitor #grifo-nosso[perceba onde começa e onde termina] a transcrição
]

== Equações

Só recebe número a equação que tem rótulo, ou seja, a que o texto menciona. É o caso da @eq:pitagoras.

$ x^2 + y^2 = z^2 $ <eq:pitagoras>

$ (x^2 + y^2) / 5 = n $

== Ilustrações e tabelas

// ORIENTAÇÃO: não escreva endereço eletrônico na fonte da ilustração. Ele vai só na
// lista de referências. Em produção própria, escreva "Elaborado pelo autor (2026)."
A @fig:retangulo, o @gra:barras, o @qua:tipos e a @tab:renda mostram os títulos centralizados.

#container(titulo: "Um retângulo", fonte: "Elaborado pelo autor (2026).")[
  #rect(width: 7cm, height: 2.5cm, fill: luma(230))
] <fig:retangulo>

#container(titulo: "Três barras", tipo: "grafico", fonte: "Elaborado pelo autor (2026).")[
  #stack(dir: ltr, spacing: 0.5cm, ..(1.5cm, 2.5cm, 2cm).map(a => align(bottom, rect(width: 1.5cm, height: a, fill: luma(150)))))
] <gra:barras>

#container(titulo: "Tipos de documento", tipo: "quadro", fonte: "Elaborado pelo autor (2026).")[
  #quadro(columns: 2, [Tipo], [Norma], [Trabalho acadêmico], [NBR 14724], [Artigo], [NBR 6022])
] <qua:tipos>

#container(titulo: "Domicílios por faixa de renda (dados fictícios)", tipo: "tabela", fonte: "Elaborado pelo autor (2026).")[
  #tabela(columns: 3, table.vline(x: 1),
    [Faixa], [Cidade A], [Cidade B],
    [Até 1 salário], [10,4], [17,7],
    [De 1 a 2 salários], [24,2], [20,0],
    [Mais de 2 salários], [65,4], [62,3],
  )
] <tab:renda>

A tabela que não cabe em uma página divide-se sozinha, como na @tab:longa, conforme o #sigla("IBGE").

#container(titulo: "Uma tabela maior que a página (dados fictícios)", tipo: "tabela", fonte: "Elaborado pelo autor (2026).")[
  #tabela(columns: 2, [Item], [Valor], ..range(1, 61).map(i => ([Item #i], [#(i * 7)])).flatten())
] <tab:longa>

= Considerações finais

Fim do exemplo.#idx("alínea")

// Só entram as obras citadas. Se faltar algum dado no .bib, um quadro de pendências aparece
// depois da lista; na versão final, `puc.with(pendencias: false)` o esconde.
#referencias(read("puc-modelos.bib"))

#glossario((
  "Anexo": "texto ou documento que não foi elaborado pelo autor e que serve de fundamentação, comprovação ou ilustração.",
  "Apêndice": "texto ou documento elaborado pelo autor para complementar a sua argumentação.",
  "Alínea": "cada uma das subdivisões de um documento, indicada por uma letra minúscula seguida de parêntese.",
))

#apendice("A", "Roteiro da entrevista")
Texto do apêndice.

#anexo("A", "Parecer do comitê de ética")
Texto do anexo.

#indice-assuntos(entradas-ver: (index-see("Subtítulo", "título de seção"),))
