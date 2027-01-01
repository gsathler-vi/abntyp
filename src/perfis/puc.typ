// Perfil PUC Minas do abntyp
//
// Uso (no lugar do import do abntyp):
//
//   #import "abntyp/src/perfis/puc.typ": *
//   #show: dados.with(...)
//   #show: normas-abnt.with(...)
//   #show: puc.with(siglas: ("ABNT": "Associação Brasileira de Normas Técnicas"))
//
// `puc` vem sempre DEPOIS de `normas-abnt` (ou de `artigo`, `relatorio`, `projeto-pesquisa`).
// Este arquivo traz o abntyp inteiro e troca só o que a matriz de decisões mandou trocar.

#import "../../lib.typ": *
#import "comum.typ": *
#import "elementos.typ": *
#import "projeto.typ": *
#import "relatorio.typ": *
#import "artigo.typ": *
#import "referencias.typ": referencias, abnt-bibliography
#import "citacoes.typ": citar, pag, citar-autor, citar-anos, apud, citar-apud, citacao-curta, citacao-longa, epigrafe-secao, grifo-nosso, cautor, capud, ccurta, clonga, gnosso
#import "../templates/thesis.typ" as _tese

/// Aplica as regras da PUC Minas.
/// - documento: "trabalho" (padrão), "projeto", "relatorio" ou "artigo"
/// - siglas: dicionário sigla -> nome completo, usado por `sigla()` e `lista-siglas()`
/// - numerar-equacoes: "rotuladas" (padrão: só as que têm rótulo), "todas" ou "nenhuma"
/// - enumeracao: "abnt" (padrão) ou "latex", como em `normas-abnt`; aqui ou lá, tanto faz
/// - chamada: "autor-data" (padrão), "numerica", com o número entre parênteses, ou "expoente"
/// - pendencias: quadro depois das referências com os dados que faltam no .bib, só se faltar
///   algum; `false` na versão final
/// Em `enumeracao`, `chamada` e `pendencias`, `auto` mantém o que já foi escolhido.
#let puc(
  documento: "trabalho",
  siglas: (:),
  numerar-equacoes: "rotuladas",
  enumeracao: auto,
  chamada: auto,
  pendencias: auto,
  body,
) = aplica-perfil(
  documento: documento,
  siglas: siglas,
  numerar-equacoes: numerar-equacoes,
  enumeracao: enumeracao,
  chamada: chamada,
  pendencias: pendencias,
  body,
)

/// `normas-abnt` do abntyp. Com `arquivo-bibliografia`, a lista do fim é a do perfil; aceita um
/// arquivo ou mais, como em `(read("zotero.bib"), read("complementos.bib"))`.
#let normas-abnt(
  arquivo-bibliografia: none, titulo-bibliografia: "REFERÊNCIAS", enumeracao: "abnt", ..args, body,
) = {
  show: _tese.normas-abnt.with(enumeracao: enumeracao, ..args)
  _enumeracao.update(enumeracao)
  // As notas de rodapé só recebem as regras que valem desde o começo do documento. Sem estas duas
  // aqui, a citação na nota sairia sem forma, e a sigla, sem o nome completo
  show: _regras-citacoes
  show: _regras-siglas
  body
  if arquivo-bibliografia != none {
    show: aplica-perfil.with(enumeracao: enumeracao)
    referencias(arquivo-bibliografia, titulo: titulo-bibliografia)
  }
}

// Outros nomes que o abntyp dá às mesmas funções
#let abntcc = normas-abnt
#let abnt-outline(espacamento: auto) = sumario(espacamento: espacamento, quebra: false)
#let siglas = lista-siglas
#let rosto = folha-rosto
