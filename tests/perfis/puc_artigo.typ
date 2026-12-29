// Documento de teste das regras do perfil PUC que mudam no artigo (G34)
#import "../../src/perfis/puc.typ": *
#show: artigo.with(titulo: "Artigo", autores: ((name: "Autor"),), resumo: [R.], palavras-chave: ("a","b","c"))
#show: puc.with(documento: "artigo", siglas: (
  "ABNT": "Associação Brasileira de Normas Técnicas",
  "ONG": ("organização não governamental", "organizações não governamentais"),
  "SUS": "Sistema Único de Saúde",
))


= Primária com #sigla("ABNT")
Texto da #sigla("ABNT") e outra vez #sigla("ABNT"). As #sigla("ONG", plural: true) e a #sigla("ONG"). O #sigla("SUS").

== Secundária
Texto da secundária.
=== Terciária
Texto da terciária.
==== Quaternária
Texto da quaternária.
===== Quinária
Texto da quinária.

== Secundária com um título bem comprido, escrito assim para ocupar mais de uma linha da página
Alíneas:

+ primeira alínea, com texto comprido o bastante para passar de uma linha e mostrar o alinhamento da segunda;
+ segunda alínea:
  - subalínea com travessão, também comprida o bastante para passar de uma linha e mostrar o alinhamento;
    - terceiro nível;
+ terceira alínea:
  + subalínea numerada;
+ quarta alínea.

= Ilustrações
Equações:

$ a^2 + b^2 = c^2 $

$ E = m c^2 $ <eq:energia>

$ F = m a $ <eq:forca>

A @eq:energia e a @eq:forca.

#container(titulo: "Retângulo", fonte: "o autor")[#rect(width: 8cm, height: 2cm)]

#container(titulo: "Curta", tipo: "tabela", fonte: "o autor")[
  #tabela(columns: (1fr, 1fr), table.vline(x: 1), [Alfa], [Beta], [um], [dois])
]

#container(titulo: "Longa", tipo: "tabela", fonte: "o autor")[
  #tabela(columns: 2, [Coluna A], [Coluna B], ..range(90).map(i => ([a#i], [b#i])).flatten())
] <tab:longa>

A @tab:longa.

#titulo-sem-num[Referências]
Fim.
