// Perfil PUC Minas: relatório técnico e/ou científico (lote 3 da matriz).
//
// Mesmos nomes e parâmetros do abntyp, com a aparência dos modelos da PUC. Resumo,
// agradecimentos, código e referências do relatório continuam os do abntyp.

#import "../core/setup.typ": _abnt-titulo, _titulo-sticky
#import "../core/page.typ": abre-anverso, abnt-definir-pagina-inicial, abnt-frente-verso, marcar-folha-rosto, marcar-ficha, abnt-fator-titulo
#import "../core/spacing.typ": abnt-leading
#import "../core/identifiers.typ": format-issn
#import "../core/metadata.typ": abnt-metadata
#import "../templates/technical-report.typ" as _rel
#import "comum.typ": _enumeracao, _regras-citacoes, _regras-siglas
#import "elementos.typ": _titulo, _cidade-e-ano, _texto-continuo
#import "referencias.typ": referencias

// O .bib dado a `relatorio()`, e se `referencias-relatorio()` já o imprimiu
#let _bibliografia = state("puc-relatorio-bib", none)
#let _bibliografia-impressa = state("puc-relatorio-bib-impressa", false)

/// Relatório técnico. Recebe os mesmos dados do `relatorio()` do abntyp, com três mudanças:
/// - texto contínuo: nenhuma seção abre página, nem referências, glossário, apêndices ou
///   anexos [R11]; só o índice e o formulário de identificação ficam em página própria;
/// - `@rotulo` de seção primária escreve "Seção 2", e não "Capítulo 2" [R12];
/// - o título das ilustrações sai em 12, como nos outros documentos [R13].
#let relatorio(
  reiniciar-notas: false, arquivo-bibliografia: none, titulo-bibliografia: "REFERÊNCIAS", ..args, body,
) = {
  show: _rel.relatorio.with(reiniciar-notas: reiniciar-notas, ..args)
  _enumeracao.update(args.named().at("enumeracao", default: "abnt"))
  // As notas de rodapé só recebem as regras que valem desde o começo do documento. Sem estas duas
  // aqui, a citação na nota sairia sem forma, e a sigla, sem o nome completo
  show: _regras-citacoes
  show: _regras-siglas
  // Os mesmos dados para `capa()` e `folha-rosto()`, que os leem de `dados()` e sairiam em branco
  let d = args.named()
  abnt-metadata.update(m => m + (
    titulo: d.at("titulo", default: none), subtitulo: d.at("subtitulo", default: none),
    instituicao: d.at("instituicao", default: none), local: d.at("local", default: none),
    ano: d.at("ano", default: m.at("ano", default: datetime.today().year())), volume: d.at("volume", default: none),
    autor: _rel._lista(d.at("autores", default: none)).map(_rel._autor-nome),
  ).pairs().filter(((_, v)) => v not in (none, "", ())).to-dict())
  _bibliografia.update((arquivo: arquivo-bibliografia, titulo: titulo-bibliografia))
  _texto-continuo.update(true)
  show heading.where(level: 1): set heading(supplement: "Seção")
  show heading.where(level: 1): it => {
    if reiniciar-notas and it.numbering != none { counter(footnote).update(0) }
    let titulo = text(weight: "bold", _abnt-titulo(it, caixa-alta: true))
    context _titulo-sticky(
      if it.numbering == none { align(center, titulo) } else { titulo },
      k: abnt-fator-titulo.get(),
    )
  }
  body
  // As referências automáticas saem aqui dentro, para também não abrirem página. Se você já
  // chamou `referencias-relatorio()`, vale o lugar em que chamou.
  if arquivo-bibliografia != none {
    context if not _bibliografia-impressa.get() { referencias(arquivo-bibliografia, titulo: titulo-bibliografia) }
  }
}

/// Referências do relatório no lugar em que você chamar, antes do glossário e dos apêndices.
/// Usa o `arquivo-bibliografia` dado a `relatorio()`.
#let referencias-relatorio() = {
  _bibliografia-impressa.update(true)
  context {
    let b = _bibliografia.get()
    assert(
      b != none and b.arquivo != none,
      message: "referencias-relatorio(): informe arquivo-bibliografia: read(\"referencias.bib\") em relatorio()",
    )
    referencias(b.arquivo, titulo: b.titulo)
  }
}

// Valor da chamada ou, na falta, o de `relatorio()` (dentro de `context`)
#let _dado(valor, chave) = _rel._ou(valor, _rel._relatorio-dados.get(), chave)

/// Capa do relatório. Instituição em MAIÚSCULAS, sem negrito; título e subtítulo em negrito
/// no meio da altura [R01]; endereço, número e ISSN em blocos separados, em 12 [R02];
/// classificação em texto simples [R04]; ano no pé, como no abntyp [R03].
#let report-cover(
  instituicao: none, endereco-instituicao: none, numero-relatorio: none, issn: none,
  titulo: none, subtitulo: none, classificacao: none, ano: none,
) = {
  set page(numbering: none)
  context {
    set align(center)
    set par(justify: false, first-line-indent: 0pt)
    set text(hyphenate: false)
    let instituicao = _dado(instituicao, "instituicao")
    let numero = _dado(numero-relatorio, "numero-relatorio")
    let issn = _dado(issn, "issn")

    let blocos = (
      if instituicao != none { upper(instituicao) },
      _dado(endereco-instituicao, "endereco-instituicao"),
      if numero != none or issn != none {
        if numero != none [Relatório n. #_rel._txt(numero)]
        if numero != none and issn != none { parbreak(); v(1.15em) }
        if issn != none [ISSN #if type(issn) == str { format-issn(issn) } else { issn }]
      },
    ).filter(b => b != none)
    let meio = _titulo(_dado(titulo, "titulo"), _dado(subtitulo, "subtitulo"))
    let classificacao = _dado(classificacao, "classificacao")
    let ano = _dado(ano, "ano")

    layout(tam => {
      let altura(x) = measure(width: tam.width, x).height
      let linha = 1.15em.to-absolute()
      let precisa = blocos.map(b => altura(b) + linha).sum(default: 0pt)
      grid(
        columns: 100%,
        rows: (calc.max((tam.height - altura(meio)) / 2, precisa), auto, 1fr),
        { blocos.join(v(1fr)); v(1fr) },
        meio,
        { v(1fr); classificacao; v(1fr); if ano != none { _rel._txt(ano) } },
      )
    })
  }
  pagebreak(weak: true)
}

/// Folha de rosto do relatório. Volume, código e classificação ficam abaixo do título, um por
/// linha, com recuo de 8 cm; só sai o que for informado [R05]. Dos autores, só os nomes: a
/// titulação, se informada, não aparece aqui [R06].
#let report-title-page(
  instituicao: none, titulo-projeto: none, titulo: none, subtitulo: none, volume: none,
  titulo-volume: none, codigo-relatorio: none, classificacao: none, autores: none,
  local: none, ano: none, pagina-inicial: none,
) = {
  set page(numbering: none)
  abre-anverso()
  if pagina-inicial != none {
    context abnt-definir-pagina-inicial(pagina-inicial, frente-verso: abnt-frente-verso.get())
  }
  context {
    set par(justify: false, first-line-indent: 0pt)
    set text(hyphenate: false)
    let instituicao = _dado(instituicao, "instituicao")
    let titulo-projeto = _dado(titulo-projeto, "titulo-projeto")
    let volume = _dado(volume, "volume")
    let titulo-volume = _dado(titulo-volume, "titulo-volume")
    let autores = _rel._lista(_dado(autores, "autores"))

    // A marca da contagem de páginas vai na primeira linha, para não ocupar uma linha
    align(center, marcar-folha-rosto() + if instituicao != none { upper(instituicao) })
    v(1fr)
    if titulo-projeto != none {
      align(center, titulo-projeto)
      v(1fr)
    }
    align(center, _titulo(_dado(titulo, "titulo"), _dado(subtitulo, "subtitulo")))

    let linhas = (
      if volume != none [Volume #_rel._txt(volume)#if titulo-volume != none [: #titulo-volume]] else { titulo-volume },
      _dado(codigo-relatorio, "codigo-relatorio"),
      _dado(classificacao, "classificacao"),
    ).filter(l => l != none)
    if linhas.len() > 0 {
      v(1cm)
      align(right, block(width: 8cm, align(left, stack(spacing: 1.6em, ..linhas))))
    }
    v(1fr)

    // Só os nomes; a titulação vai na equipe técnica [R06]
    align(center, autores.map(_rel._autor-nome).join(linebreak()))
    v(1fr)
    align(center, _cidade-e-ano(_dado(local, "local"), _dado(ano, "ano")))
  }
  pagebreak(weak: true)
}

// Pessoas da equipe reunidas por função, na ordem em que as funções aparecem
#let _equipe-por-funcao(equipe) = {
  let grupos = ()
  for m in equipe {
    let (funcao, pessoas) = if type(m) == dictionary {
      let f = m.at("funcao", default: m.at("function", default: none))
      (f, if "membros" in m { _rel._lista(m.membros) } else { (m,) })
    } else { (none, (m,)) }
    let i = if funcao == none { none } else { grupos.position(g => g.funcao == funcao) }
    if i == none { grupos.push((funcao: funcao, pessoas: pessoas)) } else { grupos.at(i).pessoas += pessoas }
  }
  grupos
}

/// Verso da folha de rosto, ou folha seguinte: equipe técnica centralizada, com cada função
/// em MAIÚSCULAS reunindo os seus nomes [R07], e ficha catalográfica.
/// - equipe-tecnica: `((funcao: "Coordenadora", nome: "Ana", titulacao: "Doutora em Física"),
///   (funcao: "Pesquisadores", membros: ((nome: "Bia", titulacao: "Mestre"), "Caio")))`.
///   Pessoas com a mesma função são reunidas.
/// - dados-catalogacao: texto da ficha ou o PDF da biblioteca: `image("ficha.pdf")`
#let report-title-page-verso(equipe-tecnica: none, dados-catalogacao: none) = {
  let equipe = _rel._lista(equipe-tecnica)
  if equipe.len() == 0 and dados-catalogacao == none { return }

  set page(numbering: none)
  // Contagem como no abntyp: em anverso, o verso é da mesma folha; em frente e verso, conta
  context if abnt-frente-verso.get() {
    place([#box(width: 0pt, height: 0pt) <abnt-nao-numerada>])
  } else { place(marcar-ficha()) }
  set par(first-line-indent: 0pt, justify: false)

  if equipe.len() > 0 {
    set align(center)
    strong[EQUIPE TÉCNICA]
    let pessoa(p) = {
      if type(p) != dictionary { return p }
      let nome = p.at("nome", default: p.at("name", default: none))
      assert(nome != none, message: "equipe-tecnica: falta a chave \"nome\" em " + repr(p))
      nome
      let t = p.at("titulacao", default: p.at("qualificacao", default: none))
      if t != none { linebreak(); t }
    }
    for g in _equipe-por-funcao(equipe) {
      block(above: 2.6em, below: 0pt, breakable: false, {
        if g.funcao != none { upper(g.funcao); linebreak() }
        pessoa(g.pessoas.first())
      })
      for p in g.pessoas.slice(1) { block(above: 1.6em, below: 0pt, breakable: false, pessoa(p)) }
    }
  }

  v(1fr)
  if dados-catalogacao != none {
    if type(dados-catalogacao) == content and dados-catalogacao.func() == image {
      set image(width: 100%)
      align(center, dados-catalogacao)
    } else {
      align(center, box(width: 12.5cm, stroke: 0.5pt, inset: 0.5cm, align(left, {
        set text(size: 10pt)
        set par(leading: abnt-leading(1), spacing: abnt-leading(1))
        dados-catalogacao
      })))
    }
  }
  pagebreak(weak: true)
}

/// Formulário de identificação, em página própria, com a disposição do Anexo A da NBR 10719 e
/// do modelo da PUC, todo em tamanho 10 [R09]. O título e a presença no sumário são os do
/// abntyp [R10]. Mesmos parâmetros do abntyp.
#let formulario-identificacao(
  titulo: none, subtitulo: none, classificacao: none, numero-relatorio: none,
  tipo-relatorio: none, data: none, titulo-projeto: none, numero-projeto: none, autores: (),
  instituicao-executora: none, instituicao-patrocinadora: none, instituicoes: (),
  texto-resumo: none, palavras-chave: (), edicao: none, paginas: none, volume: none,
  numero-classificacao: none, issn: none, tiragem: none, preco: none, distribuicao: none,
  distribuidor: none, observacoes: none,
) = {
  let autores = _rel._lista(autores)
  let palavras = _rel._lista(palavras-chave).flatten()
  let executora = if instituicao-executora != none { instituicao-executora } else if instituicoes.len() > 0 {
    _rel._lista(instituicoes).join(linebreak())
  }
  let campos = (
    titulo, classificacao, numero-relatorio, tipo-relatorio, data, titulo-projeto, numero-projeto,
    executora, instituicao-patrocinadora, texto-resumo, edicao, paginas, volume,
    numero-classificacao, issn, tiragem, preco, distribuicao, distribuidor, observacoes,
  )
  if autores.len() == 0 and palavras.len() == 0 and campos.all(x => x == none) { return }

  pagebreak(weak: true)
  heading(level: 1, numbering: none, "FORMULÁRIO DE IDENTIFICAÇÃO")
  set text(size: 10pt)
  set par(first-line-indent: 0pt, justify: false, leading: abnt-leading(1), spacing: abnt-leading(1))

  let campo(rotulo, valor, n: 4, linhas: 1) = table.cell(colspan: n, rowspan: linhas, {
    rotulo
    linebreak()
    if valor != none { _rel._txt(valor) } else { sym.space.nobreak }
  })
  table(
    columns: (1fr,) * 4,
    stroke: 0.5pt,
    inset: 5pt,
    align: left + top,
    table.cell(colspan: 4, align: center)[Dados do relatório técnico e/ou científico],
    campo("Título e subtítulo", if titulo != none and subtitulo != none [#titulo: #subtitulo] else { titulo }, n: 3, linhas: 2),
    campo("Classificação de segurança", classificacao, n: 1),
    campo("Nº", numero-relatorio, n: 1),
    campo("Tipo de relatório", tipo-relatorio, n: 3),
    campo("Data", data, n: 1),
    campo("Título do projeto/programa/plano", titulo-projeto, n: 3),
    campo("Nº", numero-projeto, n: 1),
    campo("Autor(es)", if autores.len() > 0 { autores.map(_rel._autor-nome).join(linebreak()) }),
    campo("Instituição executora e endereço completo", executora),
    campo("Instituição patrocinadora e endereço completo", instituicao-patrocinadora),
    campo("Resumo", texto-resumo),
    campo("Palavras-chave/descritores", _rel._formatar-palavras-chave(palavras)),
    campo("Edição", edicao, n: 1),
    campo("Nº de páginas", paginas, n: 1),
    campo("Nº do volume/parte", volume, n: 1),
    campo("Nº de classificação", numero-classificacao, n: 1),
    campo("ISSN", if type(issn) == str { format-issn(issn) } else { issn }, n: 2),
    campo("Tiragem", tiragem, n: 1),
    campo("Preço", preco, n: 1),
    ..if distribuicao != none {
      (campo("Distribuidor", distribuidor, n: 3), campo("Distribuição", distribuicao, n: 1))
    } else { (campo("Distribuidor", distribuidor),) },
    campo("Observações/notas", observacoes),
  )
  pagebreak(weak: true)
}
