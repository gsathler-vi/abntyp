// Exemplo de projeto de pesquisa com o perfil PUC Minas
//
// Na raiz do abntyp:  typst compile --root . examples/puc-projeto-exemplo.typ
//
// O roteiro de seções é o sugerido pela PUC; os títulos ficam a seu critério. As linhas
// "ORIENTAÇÃO" lembram regras de escrita que o modelo não confere sozinho.

#import "../src/perfis/puc.typ": *

#show: dados.with(
  titulo: "Título do projeto",
  subtitulo: "subtítulo do projeto",
  autor: "Nome do Autor", // mais de um: ("Nome Um", "Nome Dois")
  instituicao: "Pontifícia Universidade Católica de Minas Gerais",
  faculdade: "Faculdade Mineira de Exemplo",
  local: "Belo Horizonte",
  ano: 2026,
  // ORIENTAÇÃO: uma frase só, com o tipo de projeto, o curso, a instituição e o grau.
  natureza: "Projeto de pesquisa apresentado ao Curso de Exemplo da Pontifícia Universidade Católica de Minas Gerais",
  objetivo: "como requisito parcial para obtenção do título de Bacharel em Exemplo.",
  orientador: "Prof. Dr. Nome do Orientador",
)
#show: projeto-pesquisa
#show: puc.with(
  documento: "projeto",
  siglas: ("ABNT": "Associação Brasileira de Normas Técnicas"),
)

#capa()
#folha-rosto()
#lista-ilustracoes()
#lista-tabelas()
#lista-siglas()
#sumario()

= Introdução

// ORIENTAÇÃO: toda seção precisa ter texto. Por isso há uma frase entre "1 INTRODUÇÃO" e
// "1.1 Tema", e outra entre "1.4 Objetivos" e "1.4.1 Objetivo geral".
Este projeto segue as normas da #sigla("ABNT"). Esta seção apresenta o tema, o problema, as hipóteses, os objetivos e a justificativa da pesquisa.

== Tema

Informe o tema do projeto.

== Problema

// ORIENTAÇÃO: formule o problema como pergunta.
Informe o problema de pesquisa.

== Hipóteses

// ORIENTAÇÃO: só se couberem na sua pesquisa. Se não, apague esta seção.
Apresente as hipóteses do estudo.

== Objetivos

Os objetivos indicam o que a pesquisa pretende alcançar.

=== Objetivo geral

Indique o objetivo geral da pesquisa.

=== Objetivos específicos

São objetivos específicos:

+ primeiro objetivo específico;
+ segundo objetivo específico.

== Justificativa

Apresente as razões, sobretudo teóricas, que justificam a pesquisa.

= Referencial teórico

Apresente os conceitos e as correntes teóricas que fundamentam o projeto @livro @capitulo. Segundo #pag(<artigo>, 107), a citação com o autor na frase tem esta forma.

= Metodologia

Indique os métodos e as técnicas que serão adotados na pesquisa.

// `recursos` e `cronograma-simples` já escrevem o título da seção.
#recursos(itens: (
  ("Material de consumo", 200),
  ("Programas de computador", 2500),
  ("Passagens e diárias", 3500),
  ("Análise estatística", 1000),
))

// Os números são os períodos marcados, contados do primeiro ao último mês.
#cronograma-simples(
  periodos: (
    "2026": ("Ago.", "Set.", "Out.", "Nov.", "Dez."),
    "2027": ("Jan.", "Fev.", "Mar.", "Abr.", "Maio", "Jun."),
  ),
  atividades: (
    "Seleção do tema",
    "Levantamento das referências",
    "Coleta e análise dos dados",
    "Redação",
    "Revisão e entrega",
  ),
  marcacoes: ((1, 2), (2, 3, 4, 5), (5, 6, 7, 8), (7, 8, 9, 10), (10, 11)),
)

#referencias(read("puc-modelos.bib"))

#apendice("A", "Roteiro da entrevista")
Texto do apêndice.
