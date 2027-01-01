// Perfil PUC Minas: regras comuns a mais de um tipo de documento (lote 0 da matriz).
//
// Este arquivo não existe no abntyp original. Os IDs entre colchetes (ex.: [G09]) são
// as linhas da matriz de decisões. O que não aparece aqui fica como no abntyp.
// Use `puc.typ`, que reúne este arquivo e o abntyp inteiro.

#import "../core/setup.typ": _numeracao-secoes, _abnt-titulo, _titulo-sticky, _vao
#import "../core/page.typ": abre-anverso, abnt-fator-titulo
#import "../core/spacing.typ": abnt-leading, abnt-top-edge, abnt-bottom-edge
#import "../core/lists.typ": numeracao-enum
#import "../core/sorting.typ": remove-accents
#import "../elements/toc.typ": _titulo-pre
#import "../elements/toc.typ" as _toc
#import "../text/tables.typ" as _tables
#import "../text/figures.typ" as _figures
#import "citacoes.typ": _regras-citacoes

// ---------------------------------------------------------------------------
// Seções e sumário
// ---------------------------------------------------------------------------

// Destaque de cada nível, usado no título [G09-G12] e no sumário [G28]:
// primária MAIÚSCULAS e negrito; secundária negrito; terciária negrito e itálico;
// quaternária itálico; quinária sem destaque.
#let _destaque(nivel, corpo) = text(
  weight: if nivel <= 3 { "bold" } else { "regular" },
  style: if nivel in (3, 4) { "italic" } else { "normal" },
  corpo,
)

#let _regras-secoes(body) = {
  // A primária já sai certa no abntyp; as outras trocam só o destaque.
  let secao(nivel) = it => context _titulo-sticky(
    _destaque(nivel, _abnt-titulo(it)),
    k: abnt-fator-titulo.get(),
  )
  show heading.where(level: 2): secao(2)
  show heading.where(level: 3): secao(3)
  show heading.where(level: 4): secao(4)
  show heading.where(level: 5): secao(5)

  // Seção dentro de apêndice ou anexo sai sem número; sem isto, continuaria a contagem do último
  // capítulo ("2.3"). O apêndice põe a contagem em zero, e o que começa por zero não é numerado.
  set heading(numbering: (..n) => if n.pos().first() != 0 { _numeracao-secoes(..n) })
  show heading.where(level: 1): it => {
    it
    let nome = repr(it.supplement)
    if it.numbering == none and ("[Apêndice " in nome or "[Anexo " in nome) { counter(heading).update(0) }
  }
  body
}

// Nota de rodapé em título: no sumário, nas listas e no título repetido da tabela longa ela não
// pode sair de novo, porque gastaria um número. `troca` diz o que fica no lugar de cada nota.
#let _troca-notas(c, troca) = {
  if type(c) != content { return c }
  if c.func() == footnote { troca(c) } else if c.has("children") and repr(c.func()) == "sequence" {
    c.children.map(x => _troca-notas(x, troca)).join()
  } else { c }
}
#let _titulo-repetido = state("puc-titulo-repetido", false)
#let _repete(c) = { _titulo-repetido.update(true); c; _titulo-repetido.update(false) }

// Entradas do sumário: destaque igual ao das seções [G28], espaço simples com uma linha
// em branco antes de cada primária [G29], pontilhado e página sem destaque [G30].
// Coluna única de títulos, inclusive os sem número, como no abntyp [G31].
#let _regras-sumario(body, profundidade: 5, espacamento: auto) = context {
  let fator = if espacamento in (auto, "simples") { 1 } else { 1.5 }
  let entrelinha = abnt-leading(fator)

  let larguras = query(heading.where(outlined: true))
    .filter(t => t.numbering != none and (profundidade == none or t.level <= profundidade))
    .map(t => {
      let ind = numbering(t.numbering, ..counter(heading).at(t.location()))
      if ind in (none, "") { 0pt } else { measure(_destaque(t.level, ind)).width }
    })
  let largura = calc.max(0pt, ..larguras)

  set par(leading: entrelinha, spacing: entrelinha, justify: false)

  show outline.entry: it => {
    let el = it.element
    // Parte ("Parte 1: Título"): como no abntyp, sem coluna de número
    let parte = el.func() == figure
    let nivel = if parte { 1 } else { it.level }
    let corpo = _troca-notas(it.body(), n => none)
    let titulo = if parte { [#it.prefix(): #upper(corpo)] }
      else if nivel == 1 { upper(corpo) }
      else { corpo }
    block(
      above: entrelinha + if nivel == 1 { fator * 1.15em } else { 0pt },
      below: entrelinha,
      link(el.location(), grid(
        columns: (if parte { 0pt } else { largura }, 1fr, auto),
        column-gutter: (if parte or largura == 0pt { 0pt } else { 0.4em }, 0.35em),
        align: (left + top, left + top, right + bottom),
        if not parte { _destaque(nivel, it.prefix()) },
        [#_destaque(nivel, titulo) #box(width: 1fr, it.fill)],
        it.page(),
      )),
    )
  }
  body
}

/// Sumário com o destaque das seções da PUC, em espaço simples [G28, G29, G30].
/// Mesmos parâmetros do `sumario()` do abntyp; `espacamento: "1.5"` volta à entrelinha 1,5.
/// - quebra: página nova depois do sumário (padrão: sim)
#let sumario(titulo: "SUMÁRIO", profundidade: 5, espacamento: auto, quebra: true) = {
  abre-anverso()
  _titulo-pre(titulo)
  show: _regras-sumario.with(profundidade: profundidade, espacamento: espacamento)
  outline(
    title: none,
    target: selector(heading).or(figure.where(kind: "parte")),
    depth: profundidade,
    indent: 0pt,
  )
  if quebra { pagebreak() }
}

// ---------------------------------------------------------------------------
// Alíneas e subalíneas
// ---------------------------------------------------------------------------

// Medidas do modelo da PUC: cada nível anda 0,63 cm; a letra da alínea começa a 0,63 cm
// da margem e o texto a 1,27 cm [G22]; a subalínea começa a 1,27 cm e o texto a 1,9 cm [G24].
#let _passo-alinea = 0.635cm
// Espaço entre o marcador e o texto. Fica fora do marcador, para valer também com outra numeração,
// como em `#set enum(numbering: "1.")`
#let _folga-alinea = 0.3em

// O recuo vai dentro do próprio marcador, porque o `indent` do Typst vale igual para
// todos os níveis. Marcador mais largo que o passo (ex.: "mm)") empurra o texto.
#let _marcador(corpo, recuo: 0cm) = context {
  let largura = calc.max(_passo-alinea - _folga-alinea.to-absolute(), measure(corpo).width)
  h(recuo) + box(width: largura, align(left, corpo))
}

// Estilo das alíneas dado ao modelo, como em `normas-abnt(enumeracao: "latex")`
#let _enumeracao = state("puc-enumeracao", "abnt")

#let _regras-alineas(body, enumeracao: "abnt") = {
  set enum(
    indent: 0pt,
    body-indent: _folga-alinea,
    full: true,
    number-align: start + top,
    numbering: (..n) => context _marcador(
      numeracao-enum(if enumeracao == auto { _enumeracao.get() } else { enumeracao })(..n),
      recuo: if n.pos().len() == 1 { _passo-alinea } else { 0cm },
    ),
  )
  // Itens com `-` dentro de uma alínea são subalíneas: travessão [G23] e mesmo recuo
  show enum: set list(marker: _marcador[---], indent: 0pt, body-indent: _folga-alinea)
  body
}

/// Alíneas em um trecho, com os recuos da PUC (o perfil já as aplica no documento todo).
#let alineas(body) = _regras-alineas(body)

/// Subalíneas soltas (itens `-`), com travessão e os recuos da PUC [G23, G24].
#let subalineas(body) = {
  set list(
    marker: (_marcador(recuo: 2 * _passo-alinea)[---], _marcador[---]),
    indent: 0pt,
    body-indent: _folga-alinea,
  )
  body
}

// ---------------------------------------------------------------------------
// Ilustrações, quadros e tabelas
// ---------------------------------------------------------------------------

// Uma linha em branco na entrelinha do documento, a mesma dos títulos [G50] (dentro de `context`).
#let _linha-em-branco() = _vao(abnt-fator-titulo.get())

// Colunas do texto (artigo em duas colunas)
#let _colunas = state("puc-colunas", 1)

// Largura e altura da área de texto da página atual (chamar dentro de `context`).
#let _area-de-texto() = {
  let m = page.margin
  let lado(nome, padrao) = {
    let v = if type(m) == dictionary { m.at(nome, default: padrao) } else { m }
    if type(v) == relative { v.length } else if type(v) == length { v } else { padrao }
  }
  let (a, b) = if type(m) == dictionary and "inside" in m { ("inside", "outside") } else { ("left", "right") }
  // Página deitada: o Typst não troca `width` e `height`
  let (folha-l, folha-a) = if page.flipped { (page.height, page.width) } else { (page.width, page.height) }
  let largura = folha-l - lado(a, 3cm) - lado(b, 2cm)
  let n = _colunas.get()
  // 4% é o espaço que `columns()` deixa entre as colunas
  (largura * (1 - 0.04 * (n - 1)) / n, folha-a - lado("top", 3cm) - lado("bottom", 2cm))
}

// `tabela()` entrega os seus argumentos marcados com <puc-tabela>, e quem desenha é a regra
// da figura em volta, que sabe se a tabela cabe na página e qual é o título.
#let _args-da-tabela(it) = it.body.children.first().value

// Tabela que cabe em uma página. Sem o rodapé do abntyp, que estica até a margem a tabela
// de colunas automáticas.
#let _tabela-inteira(it) = _tables.tabela(.._args-da-tabela(it), continuacao: false)

// Tabela maior que a página [G45].
#let _tabela-dividida(it, titulo: none, lado: center) = context {
  // Onde estamos: a página e, no artigo em colunas, a coluna dela
  let n = _colunas.get()
  let (coluna, _) = _area-de-texto()
  let onde(l) = if n == 1 { l.page() } else {
    let p = l.position()
    p.page * n + calc.clamp(calc.floor((p.x - 3cm + coluna * 0.04) / (coluna * 1.04)), 0, n - 1)
  }

  // Primeira e última páginas (ou colunas): de onde este trecho começa até a marca que o encerra.
  // (Sem contador por tabela: ele custaria mais uma passagem de layout.)
  let inicio = here()
  let paginas() = {
    let fim = query(selector(<puc-fim-tabela>).after(inicio))
    let primeira = onde(inicio)
    (primeira, if fim.len() > 0 { onde(fim.first().location()) } else { primeira })
  }

  // O Typst reserva para o cabeçalho a altura que ele tem na primeira página. Por isso a faixa do
  // título tem a mesma altura em todas; na primeira, vazia, ela sobe para cima do título já escrito
  let faixa = if titulo == none { 0pt } else {
    measure(width: _area-de-texto().first(), pad(bottom: 0.65em, titulo)).height
  }
  v(-faixa)
  grid(
    columns: 100%,
    align: lado,
    grid.header(block(width: 100%, height: faixa, context {
      let (primeira, _) = paginas()
      if titulo != none and onde(here()) > primeira { _repete(titulo) }
    })),
    grid(
      grid.header(align(right, context {
        let (primeira, ultima) = paginas()
        let aqui = onde(here())
        if primeira != ultima {
          let palavra = if aqui == primeira { "(continua)" }
            else if aqui == ultima { "(conclusão)" }
            else { "(continuação)" }
          // `place`: em tabela estreita a palavra sai inteira, sem hifenizar nem alargar a coluna
          let palavra = text(size: 10pt, hyphenate: false, palavra)
          place(right, box(width: measure(palavra).width, palavra))
          block(height: 7pt + 0.3em)
        }
      })),
      {
        // O abntyp escreve as três palavras no pé da tabela; aqui elas vão no alto, como nos
        // exemplos do IBGE. Do rodapé dele fica só o traço de fecho.
        show regex("^\((continua|continuação|conclusão)\)$"): none
        _tables.tabela(.._args-da-tabela(it))
        [#metadata(none)<puc-fim-tabela>]
      },
    ),
  )
}

// Há uma ilustração neste conteúdo?
#let _tem-figura(c) = type(c) == content and (
  c.func() == figure or c.at("children", default: ()).any(_tem-figura) or _tem-figura(c.at("child", default: none))
)

#let _lado-ilustracao = state("puc-lado-ilustracao", center)

// Título centralizado [G33] ou, no artigo, à esquerda [G34]. No artigo a ilustração também
// vai à esquerda, como nos modelos da PUC, para o título acompanhar a margem dela.
#let _regras-ilustracoes(body, lado: center) = {
  _lado-ilustracao.update(lado)
  // Uma linha em branco antes e depois [G50]. O espaço vai num bloco em volta, e não em
  // `set block`, que mudaria também os blocos de dentro da ilustração.
  // Lado a lado com `stack`: cada ilustração pede a largura toda, e a segunda cairia fora da página.
  // Em colunas iguais, as duas cabem.
  show stack.where(dir: ltr): it => {
    if not it.children.any(_tem-figura) { return it }
    let partes = it.children.filter(c => type(c) == content)
    grid(columns: (1fr,) * partes.len(), column-gutter: if it.spacing == none { 0.5cm } else { it.spacing }, ..partes)
  }
  show figure: it => {
    if it.kind == "parte" { return it }
    set align(lado)
    // Ilustração dentro de outra: sai direto, com o seu título e a sua fonte. Aplicar de novo as
    // regras da de fora não teria fim ("maximum show rule depth exceeded")
    show figure: dentro => if dentro.location() == it.location() { dentro } else {
      block(width: 100%, {
        // O título vai como texto: a regra dos títulos mediria outra vez a ilustração de fora
        let t = dentro.caption
        if t != none { block(below: 0.65em, text(size: 12pt, context [#dentro.supplement #dentro.counter.display(dentro.numbering)~— #t.body])) }
        dentro.body
      })
    }
    context {
      let vao = _linha-em-branco()
      if it.placement == none { block(width: 100%, above: vao, below: vao, it) } else {
        set place(clearance: vao)
        it
      }
    }
  }
  // Só se divide a tabela maior que a página (IBGE cap. 8) [G45]; a que cabe em uma página
  // fica inteira, com título e fonte, e vai para a seguinte se for preciso. O quadro também.
  let inteira-se-couber(it) = context {
    let (largura, altura) = _area-de-texto()
    let inteira = { show <puc-tabela>: _tabela-inteira; it }
    if measure(width: largura, inteira).height > altura {
      show <puc-tabela>: _tabela-dividida.with(titulo: it.caption, lado: lado)
      it
    } else if it.placement == none {
      let vao = _linha-em-branco()
      block(breakable: false, width: 100%, above: vao, below: vao, inteira)
    } else { inteira }
  }
  show figure.where(kind: table): inteira-se-couber
  show figure.where(kind: "quadro"): inteira-se-couber
  show figure.caption: it => align(lado, it)
  // Título em 12 em todos os documentos [G36, R13]
  show figure.caption: set text(size: 12pt)
  // Conteúdo de quadros e tabelas em tamanho 10 [G41, P14]
  show table: set text(size: 10pt)
  // Só a ilustração muda de lado: dentro das células, o alinhamento segue o do abntyp
  show table: it => if lado == center { it } else { block({ set align(center); it }) }
  body
}

// Nome escrito no título de cada tipo de ilustração, para a lista do tipo sair certa [T27].
#let _nomes-de-tipo = (
  "desenho": "Desenho", "esquema": "Esquema", "fluxograma": "Fluxograma", "fotografia": "Fotografia",
  "grafico": "Gráfico", "mapa": "Mapa", "organograma": "Organograma", "planta": "Planta",
  "retrato": "Retrato",
)

// "Gráfico" e "gráfico" valem "grafico", e "figura", "imagem": cada grafia a mais teria a sua
// própria numeração e a sua própria lista.
#let _tipo-certo(tipo) = {
  if type(tipo) == array { return tipo.map(_tipo-certo) }
  if type(tipo) != str { return tipo }
  let t = lower(remove-accents(tipo))
  if t == "figura" { "imagem" } else { t }
}

// Há uma `#tabela(...)` neste conteúdo?
#let _tem-tabela(c) = type(c) == content and (
  c.at("label", default: none) == <puc-tabela>
    or c.at("children", default: ()).any(_tem-tabela)
    or _tem-tabela(c.at("child", default: none)) or _tem-tabela(c.at("body", default: none))
)

/// Igual ao `container()` do abntyp, com três diferenças:
/// - o nome da ilustração vem do tipo: `tipo: "grafico"` escreve "Gráfico 1" (também "mapa",
///   "fotografia", "fluxograma", "organograma", "esquema", "desenho", "planta" e "retrato"); outro
///   nome sai como foi escrito. Sem `tipo:`, `#tabela(...)` é tabela, e o resto, figura [T27];
/// - o título usa toda a largura do texto, como nos modelos da PUC, e não só a da
///   ilustração [G33, G34]; `largura-titulo:` limita;
/// - a fonte e as notas começam na margem esquerda da ilustração, também na tabela [G38].
#let container(
  body, tipo: auto, suplemento: auto, fonte: auto, origem: none, explicacao: none,
  nota: none, largura-titulo: auto, titulo: none, ..args,
) = {
  let titulo = _troca-notas(titulo, n => if n.has("label") { n } else { context if not _titulo-repetido.get() { n } })
  let escrito = tipo
  let tipo = if tipo != auto { _tipo-certo(tipo) } else if _tem-tabela(body) { "tabela" } else { "imagem" }
  let suplemento = if suplemento == auto and type(tipo) == str and tipo not in ("imagem", "tabela", "quadro") {
    _nomes-de-tipo.at(tipo, default: upper(escrito.first()) + escrito.slice(escrito.first().len()))
  } else { suplemento }
  let origem = if fonte not in (auto, none) { fonte } else { origem }
  // Sem fonte: o abntyp para e explica
  if fonte == auto and origem == none { return _figures.container(body, tipo: tipo, titulo: titulo, ..args) }

  let rodape = layout(area => {
    let ilustracao = calc.min(area.width, measure(width: area.width, { show <puc-tabela>: _tabela-inteira; body }).width)
    let recuo = if _lado-ilustracao.get() == center { (area.width - ilustracao) / 2 } else { 0pt }
    // Na largura da ilustração; se ela for muito estreita, até 6 cm
    let largura = calc.min(area.width - recuo, calc.max(ilustracao, 6cm))
    set text(size: 10pt, top-edge: abnt-top-edge, bottom-edge: abnt-bottom-edge)
    set par(leading: abnt-leading(1), spacing: abnt-leading(1), first-line-indent: 0pt)
    let linha(acima, corpo) = block(
      width: 100%, inset: (left: recuo, right: area.width - recuo - largura), above: acima, below: 0pt, align(left, corpo),
    )
    if origem != none { linha(0pt, [#block[Fonte: #origem]<puc-fonte>]) }
    if explicacao != none { linha(0.4em, explicacao) }
    if nota != none { linha(0.4em, [Nota: #nota]) }
  })
  let corpo = if tipo in ("tabela", table) { body } else {
    // Corpo na largura do texto: é dela que o abntyp tira a largura do título
    context align(center, block(width: if largura-titulo == auto { 100% } else { largura-titulo }, align(_lado-ilustracao.get(), body)))
  }
  _figures.container(
    { corpo; if (origem, explicacao, nota).any(x => x != none) { block(above: 0.6em, below: 0pt, width: 100%, rodape) } },
    tipo: tipo, suplemento: suplemento, fonte: none, titulo: titulo, ..args,
  )
}

/// Tabela IBGE. Aceita tudo o que a `tabela()` do abntyp aceita. Se for maior que a página,
/// divide-se sozinha: cada página repete o título e o cabeçalho e traz, no alto à direita,
/// "(continua)", "(continuação)" ou "(conclusão)" [G45]; o traço de fecho sai só no fim.
/// Traço vertical, quando for preciso destacar partes: `table.vline(x: 1)` [G43].
#let tabela(..args) = {
  // Um `table.hline()` final sem traço definido faz a `tabela()` do abntyp parar com erro
  let itens = args.pos()
  if itens.len() > 0 and type(itens.last()) == content and itens.last().func() == table.hline and not itens.last().has("stroke") {
    itens.last() = table.hline(stroke: 1pt)
  }
  let args = arguments(..args.named(), ..itens)
  if args.named().at("continuacao", default: true) {
    [#block({ metadata(args); _tables.tabela(..args) })<puc-tabela>]
  } else { _tables.tabela(..args) }
}

// ---------------------------------------------------------------------------
// Equações
// ---------------------------------------------------------------------------

// Destacadas na margem esquerda [G47]; número entre parênteses à direita [G46].
// - "rotuladas": numera só a equação que tem rótulo (a que o texto menciona), que é o
//   "se necessário" da norma; "todas"; ou "nenhuma".
#let _regras-equacoes(body, numerar: "rotuladas") = {
  assert(
    numerar in ("rotuladas", "todas", "nenhuma"),
    message: "puc(numerar-equacoes:) aceita \"rotuladas\", \"todas\" ou \"nenhuma\"",
  )
  set math.equation(numbering: if numerar == "nenhuma" { none } else { "(1)" })
  show math.equation.where(block: true): set align(left)
  // Uma linha em branco antes e depois [G50]
  show math.equation.where(block: true): it => context {
    set block(spacing: _linha-em-branco())
    it
  }
  show math.equation.where(block: true): it => {
    if numerar != "rotuladas" or it.numbering == none or it.has("label") { return it }
    // Sem rótulo: sai sem número e não gasta a contagem
    counter(math.equation).update(n => n - 1)
    math.equation(block: true, numbering: none, it.body)
  }
  body
}

// ---------------------------------------------------------------------------
// Valores em reais [P10]
// ---------------------------------------------------------------------------

/// Valor monetário com ponto de milhar e duas casas: `#moeda(2500.5)` escreve "2.500,50".
/// - simbolo: `#moeda(2500.5, simbolo: true)` escreve "R$ 2.500,50"
#let moeda(valor, simbolo: false) = {
  let d = calc.round(decimal(str(valor)), digits: 2)
  let (inteiro, centavos) = {
    let p = str(calc.abs(d)).split(".")
    (p.first(), if p.len() > 1 { p.at(1) } else { "" })
  }
  while centavos.len() < 2 { centavos += "0" }
  let grupos = ()
  while inteiro.len() > 3 {
    grupos.insert(0, inteiro.slice(-3))
    inteiro = inteiro.slice(0, -3)
  }
  let sinal = if d < 0 { "-" } else { "" }
  (if simbolo { "R$\u{a0}" } else { "" }) + sinal + (inteiro, ..grupos).join(".") + "," + centavos
}

// ---------------------------------------------------------------------------
// Siglas [G48]
// ---------------------------------------------------------------------------

#let _siglas-definidas = state("puc-siglas", (:))
#let _siglas-usadas = state("puc-siglas-usadas", ())

// Definição: texto, ou (singular, plural)
#let _extenso(def, plural) = {
  if type(def) != array { def } else { def.at(if plural { 1 } else { 0 }) }
}

/// Sigla. Na primeira vez sai o nome completo com a sigla entre parênteses; depois, só a
/// sigla. A contagem recomeça na Introdução: a sigla usada no resumo é explicada de novo
/// no texto. Em títulos de seção, títulos de ilustração, sumário e listas sai só a sigla. Na nota
/// de rodapé e na fonte da ilustração ela é explicada se ainda não tiver sido, mas isso não dispensa
/// a explicação no texto.
/// Os nomes são dados uma vez, em `puc(siglas: ("ABNT": "Associação Brasileira de ..."))`.
/// - plural: `#sigla("ONG", plural: true)` escreve "ONGs"; para o nome no plural, defina
///   a sigla com os dois: `"ONG": ("organização não governamental", "organizações não governamentais")`
#let sigla(chave, plural: false) = [#text(chave + if plural { "s" })<puc-sigla>]

#let _regras-siglas(body, siglas: (:)) = {
  if siglas != (:) { _siglas-definidas.update(siglas) }
  let escreve(it, a-parte: false) = context {
    let definidas = _siglas-definidas.final() // vale também para o resumo do artigo, que vem antes
    let plural = it.text not in definidas and it.text.ends-with("s")
    let chave = if plural { it.text.slice(0, -1) } else { it.text }
    assert(
      chave in definidas,
      message: "sigla(\"" + chave + "\"): falta o nome completo; informe em puc(siglas: (\"" + chave + "\": \"...\"))",
    )
    let no-texto = query(selector(heading.where(level: 1)).before(here())).any(h => h.numbering != none)
    let marca = (chave, no-texto, a-parte)
    let usadas = _siglas-usadas.get()
    let nova = marca not in usadas and (not a-parte or (chave, no-texto, false) not in usadas)
    // Atualiza sempre, para o documento estabilizar em menos passagens
    _siglas-usadas.update(u => if marca in u { u } else { u + (marca,) })
    if nova { [#_extenso(definidas.at(chave), plural) (#it.text)] } else { it.text }
  }
  show <puc-sigla>: escreve
  let a-parte(it) = { show <puc-sigla>: escreve.with(a-parte: true); it }
  show footnote.entry: a-parte
  show <puc-fonte>: a-parte
  // Fora do texto corrido, só a sigla, sem contar como a primeira vez
  let curta(it) = { show <puc-sigla>: s => s.text; it }
  show heading: curta
  show figure.caption: curta
  show outline: it => _repete(curta(it))
  body
}

// Tipo de documento em curso, e aviso do que o artigo não tem [A09, A10]
#let _documento = state("puc-documento", none)
#let _nao-no-artigo(nome) = context assert(
  _documento.get() != "artigo",
  message: "o artigo não tem " + nome + ": os pós-textuais são referências, apêndices, anexos e, se houver, agradecimentos; as siglas são explicadas na primeira vez (matriz, A09 e A10)",
)

/// Lista de abreviaturas e siglas. Sem itens, monta-se com as siglas escritas por
/// `sigla()`, em ordem alfabética; com itens, é a do abntyp.
#let lista-siglas(..args) = {
  _nao-no-artigo("lista de siglas")
  if args.pos().len() > 0 { _toc.lista-siglas(..args) } else { context {
    let definidas = _siglas-definidas.final()
    let usadas = _siglas-usadas.final().map(m => m.first()).dedup()
    let itens = (:)
    for s in usadas { itens.insert(s, _extenso(definidas.at(s), false)) }
    _toc.lista-siglas(itens, ..args.named())
  } }
}

// ---------------------------------------------------------------------------
// O perfil inteiro
// ---------------------------------------------------------------------------

/// Aplica as regras comuns. É o que `puc()` faz; os modelos usam também nas partes que saem
/// antes ou depois do texto, como o resumo do artigo.
#let aplica-perfil(
  documento: "trabalho", siglas: (:), numerar-equacoes: "rotuladas", enumeracao: auto, chamada: auto,
  pendencias: auto, body,
) = {
  assert(
    documento in ("trabalho", "projeto", "relatorio", "artigo"),
    message: "puc(documento:) aceita \"trabalho\", \"projeto\", \"relatorio\" ou \"artigo\"",
  )
  // Sem isto, um `#show: puc` simples tiraria as regras do artigo sem ninguém notar [G34, A09, A10]
  context assert(
    documento == "artigo" or _documento.get() != "artigo",
    message: "este documento usa artigo(...): escreva puc.with(documento: \"artigo\")",
  )
  _documento.update(documento)
  show: _regras-secoes
  show: _regras-alineas.with(enumeracao: enumeracao)
  show: _regras-ilustracoes.with(lado: if documento == "artigo" { left } else { center })
  show: _regras-equacoes.with(numerar: numerar-equacoes)
  show: _regras-siglas.with(siglas: siglas)
  show: _regras-citacoes.with(chamada: chamada, pendencias: pendencias)
  body
}
