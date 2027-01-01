// Perfil PUC Minas: elementos do trabalho acadêmico (lote 1 da matriz).
//
// Capa, folha de rosto, folha de aprovação, errata, listas de ilustrações, glossário e
// índice. Mesmos nomes e parâmetros do abntyp. Os IDs entre colchetes são as linhas da
// matriz de decisões; o que não aparece aqui fica como no abntyp.

#import "../core/metadata.typ" as _meta
#import "../core/page.typ": abre-anverso, marcar-folha-rosto
#import "../core/spacing.typ": abnt-leading
#import "../core/sorting.typ": sort-key
#import "../core/dates.typ": format-date
#import "../elements/title-page.typ": _ja-citada
#import "../elements/toc.typ" as _toc
#import "../elements/index.typ" as _index
#import "../text/headings.typ": titulo-sem-num
#import "../templates/technical-report.typ" as _relatorio
#import "comum.typ": _nao-no-artigo, _tipo-certo

// ---------------------------------------------------------------------------
// Capa, folha de rosto e folha de aprovação
// ---------------------------------------------------------------------------

// Valor dado na chamada ou, na falta, o de `dados()` (dentro de `context`).
#let _dado = _meta._resolve

// Nomes dos autores: `autor` com um nome ou uma lista de nomes; ou `autores`, de `dados()`.
#let _nomes(autor) = {
  let a = _dado(autor, "autor")
  if a == none { a = _dado(none, "autores", fallback: ()) }
  let lista = if type(a) == array { a } else { (a,) }
  lista.map(x => if type(x) == dictionary { x.at("nome", default: x.at("name", default: none)) } else { x })
}

// Autores com as iniciais maiúsculas, como foram escritos, um por linha [T03].
#let _autores(autor) = _nomes(autor).join(linebreak())

// Título e subtítulo na mesma linha, em negrito; só o título em MAIÚSCULAS [T04].
#let _titulo(titulo, subtitulo) = {
  set par(justify: false)
  if titulo != none { strong[#upper(titulo)#if subtitulo not in (none, "") [: #subtitulo]] }
}

// Cidade e ano no fim da folha, com as iniciais maiúsculas [T05].
#let _cidade-e-ano(local, ano) = {
  (local, if ano != none { _meta._str-safe(ano) }).filter(x => x != none).join(linebreak())
}

// Natureza do trabalho: recuo de 8 cm, tamanho 12, espaço simples [T09].
#let _natureza(..partes) = align(right, box(width: 8cm, align(left, {
  set par(leading: abnt-leading(1), spacing: abnt-leading(1), first-line-indent: 0pt, justify: true)
  partes.pos().filter(p => p != none).join()
})))

#let _texto-da-natureza(natureza, objetivo, instituicao, area) = {
  if natureza != none { natureza }
  if objetivo != none [ #objetivo]
  if instituicao != none and not _ja-citada(instituicao, natureza, objetivo) { linebreak(); instituicao }
  if area != none { linebreak(); [Área de concentração: #area] }
}

/// Capa. Instituição em MAIÚSCULAS [T01]; faculdade, programa, autor e cidade com as
/// iniciais maiúsculas [T02, T03, T05]; só o título e o subtítulo em negrito [T04].
///
/// O título fica sempre no meio da altura da página, e os autores, no meio do espaço entre
/// a instituição e o título, sejam quantos forem [T06]. Só quando os autores não cabem ali
/// o título desce, o mínimo necessário.
///
/// Vários autores: `dados(autor: ("Nome Um", "Nome Dois"))`.
#let capa(
  instituicao: none, faculdade: none, programa: none, autor: none, titulo: none,
  subtitulo: none, volume: none, local: none, ano: none,
) = {
  set page(numbering: none)
  context {
    let instituicao = _dado(instituicao, "instituicao")
    let volume = _dado(volume, "volume")
    set align(center)
    set par(justify: false, first-line-indent: 0pt)

    let alto = (
      if instituicao != none { upper(instituicao) },
      _dado(faculdade, "faculdade"),
      _dado(programa, "programa"),
    ).filter(x => x != none).join(linebreak())
    let autores = _autores(autor)
    let meio = {
      _titulo(_dado(titulo, "titulo"), _dado(subtitulo, "subtitulo"))
      if volume != none { parbreak(); [v. #volume] }
    }
    let pe = _cidade-e-ano(_dado(local, "local"), _dado(ano, "ano"))

    layout(tam => {
      let altura(x) = measure(width: tam.width, x).height
      let folga = 1.5 * 1.15em.to-absolute() // uma linha, no mínimo, em volta dos autores
      let precisa = altura(alto) + altura(autores) + 2 * folga
      let metade = (tam.height - altura(meio)) / 2
      grid(
        columns: 100%,
        rows: (calc.max(metade, precisa), auto, 1fr),
        { alto; v(1fr); autores; v(1fr) },
        meio,
        align(bottom, pe),
      )
    })
  }
  pagebreak()
}

// "Orientador: Ana" ou, com uma lista, "Orientadores: Ana e Bia"
#let _com-rotulo(rotulo, nomes, plural) = if type(nomes) != array or nomes.len() == 1 { [#rotulo: #_relatorio._lista(nomes).first()] } else {
  [#if rotulo in ("Orientador", "Coorientador", "Coordenador") { plural } else { rotulo }: #nomes.join(", ", last: " e ")]
}

/// Folha de rosto, com os destaques da PUC [T03, T04, T05]. Mesmos parâmetros do abntyp.
#let folha-rosto(
  autor: none, titulo: none, subtitulo: none, natureza: none, objetivo: none,
  instituicao: none, area: none, orientador: none, coorientador: none,
  rotulo-orientador: none, rotulo-coorientador: none, coordenador: none, volume: none,
  local: none, ano: none,
) = {
  abre-anverso()
  set page(numbering: none)
  context {
    let orientador = _dado(orientador, "orientador")
    let coorientador = _dado(coorientador, "coorientador")
    let coordenador = _dado(coordenador, "coordenador")
    let volume = _dado(volume, "volume")
    set par(first-line-indent: 0pt)

    // A marca da contagem de páginas vai na linha do autor, para não ocupar uma linha
    align(center, marcar-folha-rosto() + _autores(autor))
    v(1fr)
    align(center, _titulo(_dado(titulo, "titulo"), _dado(subtitulo, "subtitulo")))
    if volume != none { align(center)[v. #volume] }
    v(2cm)
    _natureza(
      _texto-da-natureza(
        _dado(natureza, "natureza"), _dado(objetivo, "objetivo"),
        _dado(instituicao, "instituicao"), _dado(area, "area"),
      ),
      if orientador != none {
        linebreak()
        linebreak()
        _com-rotulo(_dado(rotulo-orientador, "rotulo-orientador", fallback: "Orientador"), orientador, "Orientadores")
      },
      if coorientador != none {
        linebreak()
        _com-rotulo(_dado(rotulo-coorientador, "rotulo-coorientador", fallback: "Coorientador"), coorientador, "Coorientadores")
      },
      if coordenador != none {
        linebreak()
        if orientador == none and coorientador == none { linebreak() }
        _com-rotulo("Coordenador", coordenador, "Coordenadores")
      },
    )
    v(1fr)
    align(center, _cidade-e-ano(_dado(local, "local"), _dado(ano, "ano")))
  }
  pagebreak()
}

/// Folha de aprovação. Sem o título "BANCA EXAMINADORA" [T16]; cada membro em uma linha,
/// "Prof. Dr. Nome - PUC Minas (Orientador)" [T17]; cidade e data da defesa no pé [T18].
/// - banca: lista de `(titulacao: "Prof. Dr.", nome: "...", instituicao: "PUC Minas",
///   funcao: "Orientador")` ou de textos prontos
/// - data: data da defesa, em texto ("10 de março de 2026") ou `datetime`; sem ela sai o
///   espaço para preencher depois da defesa
#let folha-aprovacao(
  autor: none, titulo: none, subtitulo: none, natureza: none, objetivo: none,
  instituicao: none, area: none, local: none, data: none, banca: (),
) = {
  let banca = _relatorio._lista(banca) // um membro só
  abre-anverso()
  set page(numbering: none)
  context {
    set par(leading: abnt-leading(1), spacing: abnt-leading(1), first-line-indent: 0pt)

    align(center, _autores(autor))
    v(1fr)
    align(center, _titulo(_dado(titulo, "titulo"), _dado(subtitulo, "subtitulo")))
    v(1.5cm)
    _natureza(_texto-da-natureza(
      _dado(natureza, "natureza"), _dado(objetivo, "objetivo"),
      _dado(instituicao, "instituicao"), _dado(area, "area"),
    ))
    v(1cm)

    // Banca grande: espaço menor para caber, como no abntyp; linha e nome não se separam
    let vao = if banca.len() > 4 { 0.9cm } else { 1.5cm }
    for m in banca {
      align(center, block(breakable: false, above: vao, below: 0pt, {
        set par(justify: false)
        line(length: 10cm, stroke: 0.5pt)
        if type(m) == dictionary {
          (m.at("titulacao", default: none), m.at("nome", default: none)).filter(x => x != none).join[ ]
          if "instituicao" in m { " - " + m.instituicao }
          if "funcao" in m { " (" + m.funcao + ")" }
        } else { m }
      }))
    }
    v(1fr)

    let quando = if type(data) == datetime { format-date(data) }
      else if data != none { data }
      else [#box(width: 1cm, repeat[\_]) de #box(width: 3cm, repeat[\_]) de #box(width: 1.5cm, repeat[\_])]
    align(center, (_dado(local, "local"), quando).filter(x => x != none).join[, ])
  }
  pagebreak()
}

/// Errata do abntyp, com as células centralizadas e colunas iguais, como no modelo [T15].
#let errata(itens: (), ..args) = {
  show table: it => if it.align == center { it } else {
    table(columns: (1fr,) * 4, stroke: 0.5pt, inset: 6pt, align: center, ..it.children)
  }
  _relatorio.errata(itens: _relatorio._lista(itens), ..args) // também com um erro só
}

// ---------------------------------------------------------------------------
// Listas de ilustrações
// ---------------------------------------------------------------------------

// Plural do nome da ilustração, para o título da lista: Figura -> Figuras, Imagem -> Imagens
#let _plural(nome) = {
  if nome.ends-with("m") { nome.slice(0, -1) + "ns" }
  else if nome.ends-with("al") { nome.slice(0, -1) + "is" }
  else if nome.ends-with("el") { nome.slice(0, -2) + "éis" }
  else if nome.ends-with("ão") { nome.slice(0, -3) + "ões" }
  else if nome.ends-with("r") or nome.ends-with("z") { nome + "es" }
  else if nome.ends-with("s") { nome }
  else { nome + "s" }
}

#let _nome-do-tipo(tipo) = {
  let s = query(figure.where(kind: tipo)).first().supplement
  _index._texto-plano(s)
}

/// Listas de ilustrações, uma para cada tipo [T27]. `#lista-ilustracoes()` já faz todas:
/// figuras, gráficos, quadros, mapas etc., na ordem em que os tipos aparecem no texto, cada
/// uma com o seu título (LISTA DE FIGURAS, LISTA DE GRÁFICOS...). Tipo sem ilustração não
/// gera lista, e tabelas têm a sua própria (`#lista-tabelas()`).
/// - tipo: faz só a lista desse tipo; `"todas"` junta tudo em uma lista, como no abntyp
/// - titulo: troca o título, quando há um só tipo
#let lista-ilustracoes(tipo: auto, titulo: auto) = {
  let tipo = _tipo-certo(tipo)
  if tipo == "todas" {
    return _toc.lista-ilustracoes(tipo: "todas", titulo: if titulo == auto { "LISTA DE ILUSTRAÇÕES" } else { titulo })
  }
  if tipo != auto and titulo != auto { return _toc.lista-ilustracoes(tipo: tipo, titulo: titulo) }
  if tipo == auto [#metadata(none)<puc-listas>]
  context {
    let tipos = if tipo == auto {
      query(figure).map(f => f.kind).filter(k => k not in (table, "parte", raw)).dedup()
    } else {
      let k = if tipo == "imagem" { image } else { tipo }
      if query(figure.where(kind: k)).len() > 0 { (k,) } else { () }
    }
    for k in tipos {
      let t = if titulo != auto and tipos.len() == 1 { titulo } else { "LISTA DE " + upper(_plural(_nome-do-tipo(k))) }
      _toc.lista-ilustracoes(tipo: k, titulo: t)
    }
  }
}

/// Lista de quadros. Não sai se `#lista-ilustracoes()` já a tiver feito.
#let lista-quadros() = context {
  if query(<puc-listas>).len() == 0 { _toc.lista-quadros() }
}

// ---------------------------------------------------------------------------
// Glossário e índice
// ---------------------------------------------------------------------------

// Relatório: texto contínuo, sem página nova entre as partes [R11]
#let _texto-continuo = state("puc-texto-continuo", false)

/// Glossário em espaço simples, com uma linha em branco entre os termos [T34].
/// - quebra: página nova depois do glossário (padrão: sim; no relatório, não)
#let glossario(itens, quebra: auto) = {
  _nao-no-artigo("glossário")
  titulo-sem-num[GLOSSÁRIO]
  set par(first-line-indent: 0pt, leading: abnt-leading(1), spacing: abnt-leading(1) + 1.15em)
  for (termo, definicao) in itens.pairs().sorted(key: p => sort-key(p.at(0))) {
    // Sem `par[...]`, que apagaria lista e fórmula destacada de dentro da definição
    [*#termo:* #definicao]
    parbreak()
  }
  if quebra == true { pagebreak(weak: true) }
  if quebra == auto { context if not _texto-continuo.get() { pagebreak(weak: true) } }
}

/// Índice em página própria e presente no sumário [T39], em uma coluna, sem letras
/// separadoras [T38]. O título precisa dizer o assunto [T37]: use `rotulo-tipo:`
/// ("DE ASSUNTOS") ou as funções prontas, como `indice-assuntos()`. Páginas seguidas saem
/// com hífen [T40]. Os outros parâmetros são os do abntyp.
#let indice(titulo: "ÍNDICE", rotulo-tipo: none, colunas: 1, cabecalhos-letras: false, canto: none, ..args) = {
  _nao-no-artigo("índice")
  let completo = if rotulo-tipo != none { titulo + " " + rotulo-tipo } else { titulo }
  let sem-titulo = titulo in (none, "")
  // Só "ÍNDICE": o abntyp para e explica
  if not sem-titulo and rotulo-tipo == none and upper(_index._texto-plano(titulo)).trim() in ("ÍNDICE", "INDICE") {
    panic("indice(): o título deve dizer a função e/ou conteúdo do índice (NBR 6034 6.4); use indice-assuntos() ou rotulo-tipo: \"DE ASSUNTOS\"")
  }
  let corpo = {
    if not sem-titulo {
      pagebreak(weak: true)
      titulo-sem-num(completo)
    }
    _index.indice(titulo: none, colunas: colunas, cabecalhos-letras: cabecalhos-letras, ..args)
  }
  if canto == none { corpo } else {
    set page(foreground: _index._indice-canto(canto))
    corpo
  }
}

#let indice-assuntos(..args) = indice(rotulo-tipo: "DE ASSUNTOS", ..args)
#let indice-onomastico(..args) = indice(rotulo-tipo: "ONOMÁSTICO", ..args)
#let indice-autores(..args) = indice(rotulo-tipo: "DE AUTORES", ..args)
#let indice-geral(..args) = indice(rotulo-tipo: "GERAL", ..args)
