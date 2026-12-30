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

/// Aplica as regras da PUC Minas.
/// - documento: "trabalho" (padrão), "projeto", "relatorio" ou "artigo"
/// - siglas: dicionário sigla -> nome completo, usado por `sigla()` e `lista-siglas()`
/// - numerar-equacoes: "rotuladas" (padrão: só as que têm rótulo), "todas" ou "nenhuma"
/// - enumeracao: "abnt" (padrão) ou "latex", como em `normas-abnt`
#let puc(
  documento: "trabalho",
  siglas: (:),
  numerar-equacoes: "rotuladas",
  enumeracao: "abnt",
  body,
) = {
  assert(
    documento in ("trabalho", "projeto", "relatorio", "artigo"),
    message: "puc(documento:) aceita \"trabalho\", \"projeto\", \"relatorio\" ou \"artigo\"",
  )
  show: _regras-secoes
  show: _regras-alineas.with(enumeracao: enumeracao)
  show: _regras-ilustracoes.with(lado: if documento == "artigo" { left } else { center })
  show: _regras-equacoes.with(numerar: numerar-equacoes)
  show: _regras-siglas.with(siglas: siglas)
  body
}

// Outros nomes que o abntyp dá às mesmas funções
#let abnt-outline(espacamento: auto) = sumario(espacamento: espacamento, quebra: false)
#let siglas = lista-siglas
#let rosto = folha-rosto
