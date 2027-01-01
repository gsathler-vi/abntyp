// Perfil PUC Minas: projeto de pesquisa (lote 2 da matriz).
//
// Mesmos nomes do abntyp. A capa, a folha de rosto e o glossário são os do trabalho
// acadêmico [P01, P02, P16]; recursos e cronograma mantêm o formato do abntyp [P09, P11, P12].

#import "../core/metadata.typ" as _meta
#import "../templates/thesis.typ": normas-abnt
#import "../templates/research-project.typ" as _projeto
#import "../templates/technical-report.typ": _lista
#import "comum.typ": moeda, aplica-perfil, _enumeracao
#import "elementos.typ": capa, folha-rosto, glossario
#import "referencias.typ": referencias

/// Projeto de pesquisa. Os dados podem vir aqui, como no abntyp, ou em `dados()`, como no
/// trabalho acadêmico. Aceita também `faculdade`, `programa`, `natureza` e `objetivo`.
/// Em `tipo-projeto` vai a frase inteira da folha de rosto, com o nome da instituição, que
/// assim não se repete [P02].
///
/// Glossário, apêndices, anexos e índice podem ser escritos no fim do texto ou passados pelos
/// parâmetros, para saírem depois das referências automáticas.
#let projeto-pesquisa(
  titulo: none, subtitulo: none, autor: none, instituicao: none, faculdade: none,
  programa: none, local: none, ano: auto, tipo-projeto: none, natureza: none,
  objetivo: none, orientador: none, coorientador: none, rotulo-orientador: none,
  rotulo-coorientador: none, coordenador: none, volume: none, frente-verso: false,
  paginacao: "auto", pagina-inicial: 1, fonte: "Times New Roman", arquivo-bibliografia: none,
  titulo-bibliografia: "REFERÊNCIAS", glossario: none, apendices: none, anexos: none,
  indice: none, enumeracao: "abnt", reiniciar-notas: false,
  body,
) = {
  show: _meta.dados.with(
    titulo: titulo, subtitulo: subtitulo, autor: autor, instituicao: instituicao,
    faculdade: faculdade, programa: programa, local: local,
    // Como no abntyp, o ano atual se os dados vieram aqui e o ano não
    ano: if ano != auto { ano } else if titulo not in (none, "") { datetime.today().year() },
    natureza: if natureza != none { natureza } else { tipo-projeto }, objetivo: objetivo,
    orientador: orientador, coorientador: coorientador, rotulo-orientador: rotulo-orientador,
    rotulo-coorientador: rotulo-coorientador, volume: volume,
  )
  if coordenador != none { _meta.abnt-metadata.update(m => m + (coordenador: coordenador)) }
  show: normas-abnt.with(
    fonte: fonte, frente-verso: frente-verso, paginacao: paginacao, pagina-inicial: pagina-inicial,
    enumeracao: enumeracao, reiniciar-notas: reiniciar-notas,
  )
  _enumeracao.update(enumeracao)
  body
  if (arquivo-bibliografia, glossario, apendices, anexos, indice).any(x => x != none) {
    show: aplica-perfil.with(documento: "projeto", enumeracao: enumeracao)
    if arquivo-bibliografia != none { referencias(arquivo-bibliografia, titulo: titulo-bibliografia) }
    glossario
    apendices
    anexos
    indice
  }
}

/// Capa e folha de rosto do projeto: as mesmas do trabalho acadêmico [P01, P02].
#let project-cover(..args) = capa(..args)
#let project-title-page(tipo-projeto: none, natureza: none, ..args) = folha-rosto(
  natureza: if natureza != none { natureza } else { tipo-projeto },
  ..args,
)

/// Recursos do projeto, no formato do abntyp [P09, P11], com os valores em reais escritos
/// como 2.500,00 [P10]. `itens: (("Xerox", 200), ("Softwares", 2500))`; o total é somado
/// sozinho. Valor em texto sai como foi escrito e não entra na soma: nesse caso, dê `total:`.
#let recursos(titulo: "RECURSOS", itens: (), total: none) = {
  let numero(v) = type(v) in (int, float, decimal)
  // Um item só: no Typst, `(("Papel", 200))` é o mesmo que `("Papel", 200)`
  let itens = if itens.len() == 2 and type(itens.first()) != array and numero(itens.last()) { (itens,) } else { itens }
  let com-valor = itens.len() > 0 and itens.all(i => type(i) == array and i.len() > 1)
  if not com-valor { return _projeto.recursos(titulo: titulo, itens: itens, total: total) }
  assert(
    total != none or itens.all(i => numero(i.at(1))),
    message: "recursos(): há valor escrito como texto, que não dá para somar; informe `total:`",
  )
  let escrito(v) = if numero(v) { moeda(v) } else { v }
  _projeto.recursos(
    titulo: titulo,
    itens: itens.map(i => (i.at(0), escrito(i.at(1)))),
    total: escrito(if total != none { total } else { itens.map(i => decimal(str(i.at(1)))).sum() }),
  )
}

// Marcas de uma etapa: lista de verdadeiro/falso, como no abntyp, ou os números dos períodos
// (o primeiro é 1): `(1, 2, 5)`.
#let _marcas(linha, n) = {
  if linha.all(x => type(x) == bool) { return linha }
  assert(
    linha.all(x => type(x) == int and x >= 1 and x <= n),
    message: "cronograma-simples(): os períodos marcados devem ser números de 1 a " + str(n),
  )
  range(1, n + 1).map(k => k in linha)
}

/// Cronograma do projeto: quadro com um X em cada período [P12], sem título nem fonte [P11].
/// - periodos: lista, como no abntyp; ou um dicionário de anos, para o ano sair acima dos
///   meses [P13]: `("2026": ("Ago.", "Set."), "2027": ("Jan.", "Fev."))`
/// - marcacoes: uma linha por atividade, com verdadeiro/falso ou com os números dos períodos,
///   contados do primeiro ao último ano: `((1, 2), (2, 3, 4))`
#let cronograma-simples(titulo: "CRONOGRAMA", atividades: (), periodos: (), marcacoes: ()) = {
  // Um item só: no Typst, `(3)` é o número 3, e não uma lista
  let atividades = _lista(atividades)
  let por-ano = type(periodos) == dictionary
  let periodos = if por-ano { periodos.pairs().map(((ano, meses)) => (ano, _lista(meses))).to-dict() } else { _lista(periodos) }
  let marcacoes = _lista(marcacoes)
  if atividades.len() == 1 and marcacoes.all(m => type(m) != array) { marcacoes = (marcacoes,) }
  let todos = if por-ano { periodos.values().flatten() } else { periodos }
  let n = todos.len()
  let marcas = marcacoes.map(l => _marcas(_lista(l), n))
  if not por-ano {
    return _projeto.cronograma-simples(titulo: titulo, atividades: atividades, periodos: periodos, marcacoes: marcas)
  }

  heading(level: 1, titulo)
  // Muitos períodos: menos espaço nas células e rótulos na vertical
  let apertado = n > 12
  let vertical = apertado or (n > 6 and todos.any(p => str(p).len() > 4))
  let rotulo(p) = if vertical { align(center + bottom, rotate(-90deg, reflow: true, [*#p*])) } else { [*#p*] }
  context {
    let largura = calc.min(5cm, ..(calc.max(..(("Atividades",) + atividades).map(a => measure(text(size: 10pt, weight: "bold", a)).width)) + 13pt,))
    table(
      columns: (largura,) + (1fr,) * n,
      stroke: 0.5pt,
      inset: (x: if apertado { 1pt } else if n > 6 { 3pt } else { 6pt }, y: 6pt),
      align: (x, y) => if x == 0 { left } else { center },
      table.header(
        table.cell(rowspan: 2, inset: 6pt, align: left + horizon)[*Atividades*],
        ..periodos.pairs().map(((ano, meses)) => table.cell(colspan: meses.len())[*#ano*]),
        ..todos.map(rotulo),
      ),
      ..atividades.enumerate().map(((i, a)) => (
        table.cell(inset: 6pt, { set par(justify: false); a }),
        ..range(n).map(j => if marcas.at(i, default: ()).at(j, default: false) [X]),
      )).flatten(),
    )
  }
}

/// Glossário do projeto: o mesmo do trabalho acadêmico, em espaço simples [P16].
#let glossario-projeto(itens) = glossario(itens)
