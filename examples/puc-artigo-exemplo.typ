// Exemplo de artigo científico com o perfil PUC Minas
//
// Na raiz do abntyp:  typst compile --root . examples/puc-artigo-exemplo.typ
//
// As linhas "ORIENTAÇÃO" lembram regras que o modelo não confere sozinho. Antes de enviar o
// artigo, confira as normas da revista: o projeto gráfico final é do editor.

#import "../src/perfis/puc.typ": *

#show: artigo.with(
  titulo: "Título do artigo",
  subtitulo: "subtítulo do artigo",
  titulo-en: "Article title",
  subtitulo-en: "article subtitle",
  // ORIENTAÇÃO: o currículo traz titulação, unidade e e-mail, e sai em nota de rodapé.
  autores: (
    (nome: "Nome da Autora", curriculo: [Doutora em Exemplo. Professora da PUC Minas. E-mail: autora\@exemplo.br.]),
    (nome: "Nome do Autor", curriculo: [Mestre em Exemplo. Pesquisador da PUC Minas. E-mail: autor\@exemplo.br.]),
  ),
  // ORIENTAÇÃO: resumo em parágrafo único, de 100 a 250 palavras, com objetivo, método,
  // resultados e conclusões; de 3 a 5 palavras-chave.
  resumo: [
    Este texto ocupa o lugar do resumo. Ele apresenta o objetivo, o método, os resultados e as conclusões do artigo em um único parágrafo.
  ],
  palavras-chave: ("primeira palavra", "segunda palavra", "terceira palavra"),
  // Resumo em outro idioma: opcional. Para espanhol, francês ou italiano, acrescente
  // outro-idioma: "es", "fr" ou "it".
  resumo-en: [
    This text takes the place of the abstract. It presents the aim, the method, the results and the conclusions of the article in a single paragraph.
  ],
  palavras-chave-en: ("first word", "second word", "third word"),
  // As datas de submissão e aprovação e o DOI são informados pela revista. Não preencha ao
  // escrever. Depois do aceite: submissao: "...", aprovacao: "...", doi: "...".
)
#show: puc.with(
  documento: "artigo",
  siglas: ("ABNT": "Associação Brasileira de Normas Técnicas"),
)

= Introdução

Apresente o assunto, os objetivos da pesquisa e o que for necessário para situar o tema. Este artigo segue as normas da #sigla("ABNT"). O artigo não tem lista de siglas: cada uma é explicada na primeira vez em que aparece, e depois sai só a #sigla("ABNT").

= Desenvolvimento

Exponha o assunto de forma ordenada, com apoio na literatura @artigo @livro. Segundo #pag(<dissertacao>, 30), a citação com o autor na frase tem esta forma. O título desta seção e as suas divisões ficam a seu critério.

== Seção secundária

O título das ilustrações fica à esquerda, como na @fig:exemplo.

#container(titulo: "Um retângulo", fonte: "Elaborado pelos autores (2026).")[
  #rect(width: 7cm, height: 2.5cm, fill: luma(230))
] <fig:exemplo>

=== Seção terciária

// ORIENTAÇÃO: toda seção precisa de texto; não comece direto por uma ilustração.
A @tab:exemplo resume os resultados.

#container(titulo: "Resultados por grupo (dados fictícios)", tipo: "tabela", fonte: "Elaborado pelos autores (2026).")[
  #tabela(columns: 3,
    [Grupo], [Antes], [Depois],
    [A], [10,4], [17,7],
    [B], [24,2], [28,0],
  )
] <tab:exemplo>

= Considerações finais

Retome os objetivos ou as hipóteses e apresente as considerações finais.

#referencias(read("puc-modelos.bib"))

#apendice("A", "Roteiro da entrevista")

Texto do apêndice.

#anexo("A", "Parecer do comitê de ética")

Texto do anexo.

// Opcional; é sempre o último elemento.
#agradecimentos-artigo[
  Agradecemos às pessoas que contribuíram para este artigo.
]
