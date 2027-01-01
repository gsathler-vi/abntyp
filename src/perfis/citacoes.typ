// Perfil PUC Minas: citações no texto (lote 6 da matriz).
//
// `@chave` continua sendo o do Typst: o editor completa a chave e avisa se ela não existe.
// O que muda é a forma. Cada chamada vira um marcador de texto com a chave e a página, e uma
// regra troca os marcadores vizinhos pela chamada pronta. É isso que transforma `@a @b` em
// (Alves, 2001; Brasil, 2011) e, no mesmo autor, em (Dreyfuss, 1989, 1991) [C10, C11].
//
// Autor, ano e número de cada obra vêm de `referencias()`, no fim do documento.

#import "bib.typ": conteudo, italico, texto-de, rx
#import "referencias.typ": _chamada, _consulta, _citadas, _montada, _pendencias
#import "../core/setup.typ": _vao
#import "../core/page.typ": abnt-fator-titulo
#import "../core/spacing.typ": abnt-leading, abnt-top-edge, abnt-bottom-edge
#import "../references/citation.typ" as _cit
#import "../text/quotes.typ": _trim-body

// ---------------------------------------------------------------------------
// Chamada pronta
// ---------------------------------------------------------------------------

#let _abre = "\u{E000}"
#let _fecha = "\u{E001}"
#let _separa = "\u{E002}"
#let _sem-parenteses = "\u{E003}" // no começo da localização: dentro de outro parêntese (apud)
#let _re-marcadores = rx("\u{E000}[^\u{E001}]*\u{E001}(?:[ \u{A0}]*\u{E000}[^\u{E001}]*\u{E001})*")

// `slide` em itálico [C28]
#let _localizacao(s) = if type(s) == str { conteudo(s.replace(rx("\bslides?\b"), m => italico(m.text))) } else { s }

// Chamadas vizinhas -> texto. Cada item: chave, forma e localização.
// forma: "p" entre parênteses, "s" sem parênteses, "f" autor na frase, "a" só ano, "n" só nome
#let _escreve(itens) = {
  let consulta = _consulta.final()
  assert(consulta != none, message: "há citações no texto, mas falta a lista: escreva #referencias(read(\"arquivo.bib\")) no fim")
  let sistema = _chamada.final()
  let numerica = sistema != "autor-data"
  let obras = consulta(_citadas(numerica), numerica)
  for (chave, ..) in itens {
    assert(chave in obras, message: "a chave <" + chave + "> não está no .bib; confira se foi escrita como no arquivo")
  }
  let itens = itens.map(((chave, forma, onde)) => (chave: chave, forma: forma, onde: onde, ..obras.at(chave)))

  let liga(o, corpo) = link(label("ref:" + o.chave), corpo)
  let com-onde(o) = if o.onde not in (none, "") { [, #_localizacao(o.onde)] }

  // Obras de um mesmo parêntese
  let parentese(lista) = {
    if numerica {
      let lista = lista.sorted(key: o => o.numero)
      if sistema == "expoente" {
        // A página fica na linha: feto”6, p. 41 (2.3)
        return lista.map(o => super(liga(o, str(o.numero))) + com-onde(o)).join(super[, ])
      }
      return lista.map(o => liga(o, str(o.numero)) + com-onde(o)).join(if lista.any(o => o.onde not in (none, "")) [; ] else [, ])
    }
    // Ordem alfabética, a mesma da lista [C11]; mesmo autor, anos em ordem e separados por
    // vírgula [C10], a não ser que alguma traga a página
    let autores = lista.sorted(key: o => o.numero).map(o => o.pessoa).dedup()
    let grupos = ()
    for pessoa in autores {
      let dele = lista.filter(o => o.pessoa == pessoa).sorted(key: o => o.ano)
      if dele.all(o => o.onde in (none, "")) { grupos.push(dele) } else { grupos += dele.map(o => (o,)) }
    }
    grupos.map(g => {
      liga(g.first(), conteudo(g.first().nome + ", " + g.first().ano))
      com-onde(g.first())
      for o in g.slice(1) { [, ]; liga(o, conteudo(o.ano)) }
    }).join[; ]
  }
  let na-frase(lista) = {
    let o = lista.first()
    if numerica {
      return liga(o, conteudo(o.frase)) + if sistema == "expoente" { parentese(lista) } else { [ (#parentese(lista))] }
    }
    let anos = lista.sorted(key: o => o.ano).map(o => liga(o, conteudo(o.ano)) + com-onde(o)).join[, ]
    [#liga(o, conteudo(o.frase)) (#anos)]
  }

  // Vizinhas do mesmo tipo saem juntas; a mesma obra repetida conta uma vez
  let grupos = ()
  for o in itens {
    let g = if grupos.len() > 0 { grupos.last() }
    let junta = g != none and g.first().forma == o.forma and (o.forma in ("p", "s") or o.forma == "f" and g.first().pessoa == o.pessoa)
    if junta {
      if o.onde not in (none, "") or g.all(x => x.chave != o.chave) { grupos.last().push(o) }
    } else { grupos.push((o,)) }
  }
  grupos.map(g => {
    let o = g.first()
    if o.forma == "p" { if sistema == "expoente" { h(0pt, weak: true) + parentese(g) } else { [(#parentese(g))] } } // o expoente encosta na palavra
      else if o.forma == "s" { parentese(g) }
      else if o.forma == "f" { na-frase(g) }
      else if o.forma == "n" { liga(o, conteudo(o.frase)) }
      else { liga(o, if numerica { str(o.numero) } else { conteudo(o.ano) }) + com-onde(o) }
  }).join[ ]
}

/// Troca as chamadas do Typst pelas da PUC.
/// - chamada: "autor-data", "numerica" ou "expoente" [C25]
/// - pendencias: se o quadro de dados que faltam no .bib aparece
/// `auto` mantém o que já foi escolhido.
#let _regras-citacoes(body, chamada: auto, pendencias: auto) = {
  if pendencias != auto { _pendencias.update(pendencias) }
  if chamada != auto {
    assert(
      chamada in ("autor-data", "numerica", "expoente"),
      message: "puc(chamada:) aceita \"autor-data\", \"numerica\" ou \"expoente\"",
    )
    _chamada.update(chamada)
  }
  show cite: it => {
    let chave = str(it.key)
    if it.form == none { return }
    // Nota de referência: a referência inteira [C24]
    if it.form == "full" {
      return context {
        let consulta = _consulta.final()
        let numerica = _chamada.final() != "autor-data"
        if consulta != none { conteudo(_montada(consulta(_citadas(numerica), numerica).at(chave).registro)) }
      }
    }
    let forma = ("normal": "p", "prose": "f", "author": "n", "year": "a").at(it.form)
    let onde = texto-de(it.supplement)
    // Fórmula ou figura na localização: não cabe no marcador, e a chamada sai sozinha
    if onde == none { return context _escreve(((chave, forma, it.supplement),)) }
    if onde.starts-with(_sem-parenteses) { forma = "s"; onde = onde.slice(_sem-parenteses.len()) }
    text(_abre + chave + _separa + forma + _separa + onde + _fecha)
  }
  show _re-marcadores: it => context _escreve(
    it.text.split(_abre).slice(1).map(m => m.split(_fecha).first().split(_separa)),
  )
  body
}

// ---------------------------------------------------------------------------
// Funções de citação, com os nomes do abntyp
// ---------------------------------------------------------------------------

// Onde está o trecho: volume, tomo e seção antes da página [C18]; tradução e grifo no fim [C20]
#let _onde(volume: none, tomo: none, secao: none, pagina: none, localizacao: none, traducao: none, grifo: none) = {
  let pagina = if type(pagina) == str { pagina.replace(rx("^pp?\. ?"), "") } else { pagina } // "p. 45" já traz o "p."
  let partes = (
    if volume != none [v. #volume], if tomo != none [t. #tomo], if secao != none [seç. #secao],
    if pagina != none [p. #pagina], if localizacao != none [#localizacao],
    if traducao != none [tradução #traducao], if grifo != none [grifo #grifo],
  ).filter(p => p != none)
  if partes.len() > 0 { partes.join[, ] }
}

// Dá nome aos valores soltos, na ordem: ("Silva", 2023, 45) ou (<chave>, 45), porque o ano da
// <chave> está no .bib. Valor a mais ou nome que não existe (`página:`, com acento) para com aviso:
// o Typst aceitaria calado, e a página sumiria da citação.
#let _com-nome(funcao, nomes, args, soltos: auto) = {
  let soltos = if soltos == auto { args.pos() } else { soltos }
  let anterior = none
  for (nome, valor) in nomes {
    let e-ano-da-chave = nome.starts-with("ano") and type(anterior) == label
    let serve = soltos.len() > 0 and (nome != "pagina" or type(soltos.first()) != label) // <chave> não é página
    if valor == none and not e-ano-da-chave and serve {
      valor = soltos.remove(0)
      nomes.insert(nome, valor)
    }
    if not e-ano-da-chave { anterior = valor }
  }
  let sobra = args.named().keys()
  assert(sobra.len() == 0, message: funcao + "(): não existe o parâmetro " + sobra.join(", ") + "; os nomes vão sem acento, como em pagina: 45")
  assert(soltos.len() == 0, message: funcao + "(): há um valor a mais: " + repr(soltos.at(0, default: none)) + "; a página vai em pagina: 45")
  nomes
}

/// (Silva, 2023, p. 45). `autor` é a `<chave>` do .bib; em texto, vale para obra fora do .bib:
/// `#citar("Silva", 2023, pagina: 45)`.
/// - volume, tomo, secao, pagina, localizacao: onde está o trecho
/// - grifo: "nosso" ou "próprio"; traducao: "nossa" ou "própria"
#let citar(
  autor: none, ano: none, pagina: none, volume: none, tomo: none, secao: none, localizacao: none,
  grifo: none, traducao: none, ..args,
) = {
  let (autor, ano, pagina) = _com-nome("citar", (autor: autor, ano: ano, pagina: pagina), args)
  let onde = _onde(volume: volume, tomo: tomo, secao: secao, pagina: pagina, localizacao: localizacao, traducao: traducao, grifo: grifo)
  if type(autor) == label { cite(autor, supplement: onde) } else {
    let partes = (autor, ano, onde).filter(p => p not in (none, ""))
    [(#partes.map(p => [#p]).join[, ])]
  }
}

/// Autor na frase: `#pag(<silva2023>, 45)` escreve Silva (2023, p. 45).
/// - autor: outra grafia para o nome, só nesta chamada
#let pag(
  chave, autor: none, pagina: none, volume: none, tomo: none, secao: none, localizacao: none, grifo: none, traducao: none, ..args,
) = {
  let pagina = _com-nome("pag", (pagina: pagina), args).pagina
  let onde = _onde(volume: volume, tomo: tomo, secao: secao, pagina: pagina, localizacao: localizacao, traducao: traducao, grifo: grifo)
  if autor == none { cite(chave, form: "prose", supplement: onde) } else {
    [#autor (#cite(chave, form: "year", supplement: onde))]
  }
}

/// O mesmo que `pag`, também para obra fora do .bib: `#citar-autor("Silva", 2023, pagina: 45)`.
#let citar-autor(
  autor: none, ano: none, pagina: none, volume: none, tomo: none, secao: none, localizacao: none,
  grifo: none, traducao: none, ..args,
) = {
  let (autor, ano, pagina) = _com-nome("citar-autor", (autor: autor, ano: ano, pagina: pagina), args)
  let onde = _onde(volume: volume, tomo: tomo, secao: secao, pagina: pagina, localizacao: localizacao, traducao: traducao, grifo: grifo)
  if type(autor) == label { cite(autor, form: "prose", supplement: onde) } else {
    [#autor (#ano#if onde != none [, #onde])]
  }
}

/// Várias obras do mesmo autor: (Dreyfuss, 1989, 1991) ou, com `frase: true`, Dreyfuss (1989,
/// 1991). Escrever `@dreyfuss1989 @dreyfuss1991` dá no mesmo [C10].
#let citar-anos(frase: false, ..chaves) = {
  chaves.pos().map(k => cite(k, form: if frase { "prose" } else { "normal" })).join[ ]
}

/// Citação de citação [C21]: `#apud("Freire", 1994, <oliveira2021>, 25)` escreve
/// (Freire, 1994 apud Oliveira; Costa, 2021, p. 25). Só a obra consultada vai para a lista.
#let apud(
  autor-original, ano-original, chave-consultada, pagina: none, pagina-original: none, localizacao-original: none,
  localizacao: none, frase: false, ..args,
) = {
  let pagina = _com-nome("apud", (pagina: pagina), args).pagina
  let original = _onde(pagina: pagina-original, localizacao: localizacao-original)
  let onde = _onde(pagina: pagina, localizacao: localizacao)
  let consultada = cite(chave-consultada, supplement: [#_sem-parenteses#onde])
  let ano = [#ano-original#if original != none [, #original]]
  if frase [#autor-original (#ano #emph[apud] #consultada)] else [(#autor-original, #ano #emph[apud] #consultada)]
}

/// O mesmo com os quatro dados por extenso; `autor-secundario` aceita `<chave>`.
#let citar-apud(
  autor-original: none, ano-original: none, autor-secundario: none, ano-secundario: none,
  pagina-original: none, localizacao-original: none, pagina: none, localizacao: none, frase: false, ..args,
) = {
  let (autor-original, ano-original, autor-secundario, ano-secundario, pagina) = _com-nome("citar-apud", (
    autor-original: autor-original, ano-original: ano-original,
    autor-secundario: autor-secundario, ano-secundario: ano-secundario, pagina: pagina,
  ), args)
  if type(autor-secundario) == label {
    apud(
      autor-original, ano-original, autor-secundario, ..if pagina != none { (pagina,) },
      pagina-original: pagina-original, localizacao-original: localizacao-original, localizacao: localizacao, frase: frase,
    )
  } else {
    _cit.citar-apud(
      autor-original, ano-original, autor-secundario, ano-secundario, pagina-original: pagina-original,
      localizacao-original: localizacao-original, pagina: pagina, localizacao: localizacao, frase: frase,
    )
  }
}

// Texto e fonte das citações diretas: aceitam ("Silva", 2023, 45)[texto] e (<chave>, pagina: 45)[texto]
#let _dados-da-citacao(funcao, nomeados, args) = {
  let (..soltos, corpo) = args.pos()
  let (autor, ano, pagina) = nomeados
  let d = nomeados + _com-nome(funcao, (autor: autor, ano: ano, pagina: pagina), args, soltos: soltos)
  (corpo: _trim-body(corpo), fonte: d.pairs().filter(((_, v)) => v != none).to-dict())
}

/// Citação direta curta, de até três linhas, entre aspas. As aspas de dentro viram simples
/// sozinhas [C13]. `#citacao-curta(<silva2023>, pagina: 45)[texto]`
#let citacao-curta(
  autor: none, ano: none, pagina: none, volume: none, tomo: none, secao: none, localizacao: none,
  grifo: none, traducao: none, ..args,
) = {
  let (corpo, fonte) = _dados-da-citacao("citacao-curta", (
    autor: autor, ano: ano, pagina: pagina, volume: volume, tomo: tomo, secao: secao,
    localizacao: localizacao, grifo: grifo, traducao: traducao,
  ), args)
  [\u{201C}]
  {
    show "\u{201C}": "\u{2018}"
    show "\u{201D}": "\u{2019}"
    show smartquote.where(double: true): smartquote(double: false)
    corpo
  }
  [\u{201D}]
  if fonte.len() > 0 { [ ]; citar(..fonte) }
}

/// Citação direta longa, com mais de três linhas: recuo de 4 cm, tamanho 10, espaço simples e
/// sem aspas [C14], com uma linha em branco antes e depois [C15].
/// `#citacao-longa(<silva2023>, pagina: 45)[texto]`
/// - ponto: põe o ponto final depois da chamada
#let citacao-longa(
  autor: none, ano: none, pagina: none, volume: none, tomo: none, secao: none, localizacao: none,
  grifo: none, traducao: none, ponto: true, ..args,
) = {
  let (corpo, fonte) = _dados-da-citacao("citacao-longa", (
    autor: autor, ano: ano, pagina: pagina, volume: volume, tomo: tomo, secao: secao,
    localizacao: localizacao, grifo: grifo, traducao: traducao,
  ), args)
  context {
    let vao = _vao(abnt-fator-titulo.get()) // a mesma dos títulos e das ilustrações [G50]
    block(above: vao, below: vao, width: 100%, inset: (left: 4cm), {
      set text(size: 10pt, top-edge: abnt-top-edge, bottom-edge: abnt-bottom-edge)
      set par(leading: abnt-leading(1), spacing: abnt-leading(1), first-line-indent: 0pt, justify: true)
      corpo
      if fonte.len() > 0 { [ ]; citar(..fonte); if ponto [.] }
    })
  }
}

/// Epígrafe na abertura de uma seção, logo abaixo do título [C26, T22]. Tem a forma da citação
/// longa, com a chamada no fim: `#epigrafe-secao(<freire1996>, pagina: 25)[texto]`
#let epigrafe-secao(..args) = citacao-longa(..args)

/// Destaque seu em uma citação: negrito [C27]. Indique no fim com `grifo: "nosso"`.
#let grifo-nosso(texto) = strong(texto)

// Nomes curtos
#let cautor = citar-autor
#let capud = citar-apud
#let ccurta = citacao-curta
#let clonga = citacao-longa
#let gnosso = grifo-nosso
