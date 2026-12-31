// Exemplo de relatório técnico e/ou científico com o perfil PUC Minas
//
// Na raiz do abntyp:  typst compile --root . examples/puc-relatorio-exemplo.typ
//
// O roteiro de seções segue o modelo de sumário da PUC; os títulos ficam a seu critério.
// As linhas "ORIENTAÇÃO" lembram regras que o modelo não confere sozinho.

#import "../src/perfis/puc.typ": *

#show: relatorio.with(
  titulo: "Título do relatório",
  subtitulo: "subtítulo do relatório",
  instituicao: "Pontifícia Universidade Católica de Minas Gerais",
  endereco-instituicao: [
    Avenida Dom José Gaspar, 500 \
    Bairro Coração Eucarístico - Belo Horizonte - Minas Gerais \
    CEP: 30.535-901
  ],
  titulo-projeto: "Título do projeto a que o relatório se refere",
  // ORIENTAÇÃO: se a instituição que pediu o relatório é a mesma que o fez, não repita o
  // nome dela na autoria.
  // Aqui só os nomes; a titulação vai na equipe técnica, mais abaixo.
  autores: ("Nome da Autora", "Nome do Autor"),
  local: "Belo Horizonte",
  ano: 2026,
  // Só se houver; o que não for informado não aparece:
  numero-relatorio: "12",
  // issn: "1234-5679",
  // volume: 1,
  codigo-relatorio: "PUC-REL-2026-EX-012",
  classificacao: "Público",
)
#show: puc.with(
  documento: "relatorio",
  siglas: ("ABNT": "Associação Brasileira de Normas Técnicas"),
)

#report-cover()
#report-title-page()

// ORIENTAÇÃO: a ficha catalográfica ou o formulário de identificação (no fim deste arquivo)
// é obrigatório. Confirme com a biblioteca qual dos dois usar e apague o outro. Com a ficha:
// dados-catalogacao: image("ficha.pdf").
#report-title-page-verso(
  equipe-tecnica: (
    (funcao: "Coordenadora", nome: "Nome da Autora", titulacao: "Doutora em Exemplo"),
    (funcao: "Pesquisadores", membros: (
      (nome: "Nome do Autor", titulacao: "Mestre em Exemplo"),
      (nome: "Nome da Pesquisadora", titulacao: "Mestre em Exemplo"),
    )),
    (funcao: "Bolsistas", membros: ("Nome do Bolsista", "Nome da Bolsista")),
  ),
)

// ORIENTAÇÃO: resumo em parágrafo único, de 150 a 500 palavras, com objetivo, método,
// resultados e conclusões; de 3 a 5 palavras-chave.
#resumo-relatorio(palavras-chave: ("primeira palavra", "segunda palavra", "terceira palavra"))[
  Este texto ocupa o lugar do resumo. Ele apresenta o objetivo, o método, os resultados e as conclusões do relatório em um único parágrafo.
]

#lista-ilustracoes()
#lista-tabelas()
#lista-siglas()
#sumario()

= Introdução

Apresente os objetivos do relatório e as razões de sua elaboração. Este relatório segue as normas da #sigla("ABNT").

== Objetivos

Os objetivos indicam o que o trabalho pretendeu alcançar.

=== Objetivo geral

Indique o objetivo geral.

=== Objetivos específicos

Indique os objetivos específicos.

= Metodologia

Descreva os materiais, os procedimentos e as condições em que a pesquisa foi feita.

= Resultados

Apresente o que foi observado, de preferência com tabelas ou gráficos, como na @tab:resultados.

#container(titulo: "Resultados por grupo (dados fictícios)", tipo: "tabela", fonte: "Elaborado pelos autores (2026).")[
  #tabela(columns: 3,
    [Grupo], [Antes], [Depois],
    [A], [10,4], [17,7],
    [B], [24,2], [28,0],
  )
] <tab:resultados>

= Discussão dos resultados <sec:discussao>

Interprete os resultados e compare-os com a literatura @artigo @tese. Segundo #pag(<relatorio>), a citação com o autor na frase tem esta forma.

= Considerações finais

Sintetize os resultados discutidos na @sec:discussao, com o alcance e as consequências do estudo.

// ORIENTAÇÃO: as referências são obrigatórias se houver citações.
#referencias(read("puc-modelos.bib"))

#apendice("A", "Roteiro da entrevista")

Texto do apêndice.

#anexo("A", "Parecer do comitê de ética")

Texto do anexo.

#formulario-identificacao(
  titulo: "Título do relatório",
  subtitulo: "subtítulo do relatório",
  classificacao: "Público",
  numero-relatorio: "12",
  tipo-relatorio: "Relatório final",
  data: "dez. 2026",
  titulo-projeto: "Título do projeto a que o relatório se refere",
  autores: ("Nome da Autora", "Nome do Autor"),
  instituicao-executora: "Pontifícia Universidade Católica de Minas Gerais. Avenida Dom José Gaspar, 500, Belo Horizonte, MG",
  texto-resumo: "Este texto ocupa o lugar do resumo.",
  palavras-chave: ("primeira palavra", "segunda palavra", "terceira palavra"),
)
