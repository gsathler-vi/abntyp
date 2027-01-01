// Perfil PUC Minas: referências montadas a partir do .bib (lote 6 da matriz).
//
// O `@tipo` da entrada escolhe o modelo, e os campos preenchidos decidem as variações. A ordem
// dos elementos é a da NBR 6023:2025 e do guia de citações e referências da PUC Minas; os
// números entre parênteses nos comentários são as seções do guia.
//
// Para mudar uma referência, comece pela tabela `_modelos`: ela diz que função cuida de cada
// `@tipo`, e cada função lista os elementos na ordem em que saem.

#import "bib.typ": indice, entrada, _campos, nomes, limpa, limpa-endereco, idioma, data-de, data-curta, italico, negrito, endereco, sem-marcas, conteudo, texto-de, re-fasciculo, re-romano, rx, para-ordenar
#import "../core/spacing.typ": abnt-leading, abnt-top-edge, abnt-bottom-edge
#import "../references/ajustes.typ": ajustes-abnt

// ---------------------------------------------------------------------------
// Pontuação
// ---------------------------------------------------------------------------

#let _g(r, campo) = r.at(campo, default: none)
#let _vazio(s) = s in (none, "")

// Já termina em ponto, interrogação ou exclamação: "adultos?", "rev. e aum.", "et al." [F13, F42]
#let _pontuado(s) = sem-marcas(s).match(rx("[.?!…]$")) != none

/// Elementos separados por ponto.
#let _frases(..partes) = {
  let s = ""
  for p in partes.pos().flatten() {
    if _vazio(p) { continue }
    if s != "" { s += if _pontuado(s) { " " } else { ". " } }
    s += p
  }
  s
}

/// Elementos separados por vírgula; `none` se não houver nenhum.
#let _virgulas(..partes) = {
  let v = partes.pos().flatten().filter(p => not _vazio(p))
  if v.len() == 0 { none } else { v.join(", ") }
}

// ---------------------------------------------------------------------------
// Responsabilidade
// ---------------------------------------------------------------------------

// Só o começo vai em maiúsculas: BRASIL. Ministério da Saúde; SÃO PAULO (Estado) [F07];
// JOÃO PAULO II, Papa; EMMANUEL (Espírito) [F08]; CONGRESSO DE X, 3., 2010, Belém
// O ponto de abreviatura não separa as partes do nome: Escola Estadual Dr. Lucas Machado
#let _guarda-abreviatura(s) = {
  let re = rx("(^| )(Dra?|Profa?|Sra?|St[oa]|Pe|Eng|Gen|Cel|Mal|Mons|Pres|Gov|\p{Lu})\. ")
  for _ in range(2) { s = s.replace(re, m => m.captures.join() + "\u{E026} ") }
  s
}

#let _entidade(s) = {
  let s = _guarda-abreviatura(s)
  let titulos = "Papa|Santo|Santa|São|Padre|Pe\u{E026}|Dom|Frei|Madre|Irmão|Irmã|Bispo|Arcebispo|Cardeal|Beato|Beata"
  let m = s.match(rx("^(.{3,}?)( \(.*|\. .*|, (?:" + titulos + ")(?: .*)?|, (?:\d+\.|\d{4}\b).*)$"))
  (if m == none { upper(s) } else { upper(m.captures.first()) + m.captures.last() }).replace("\u{E026}", ".")
}

#let _na-lista(n) = if n.tipo == "entidade" { _entidade(n.nome) } else {
  _virgulas(upper(n.sobrenome), n.nome)
}
#let _direto(n) = if n.tipo == "entidade" { n.nome } else { (n.nome, n.sobrenome).filter(x => x != "").join(" ") }

// SILVA, Ana; COSTA, Bia et al. Saem todos os nomes; "et al." só com "and others" no .bib [F05]
#let _autoria(ns) = {
  let gente = ns.filter(n => n.tipo != "outros")
  gente.map(_na-lista).join("; ") + if gente.len() < ns.len() { " " + italico("et al.") } else { "" }
}
// Ana Silva, Bia Costa e Caio Dias
#let _por-extenso(ns) = {
  let gente = ns.filter(n => n.tipo != "outros").map(_direto)
  let outros = gente.len() < ns.len()
  (if gente.len() > 1 and not outros { gente.slice(0, -1).join(", ") + " e " + gente.last() } else { gente.join(", ") }) + if outros { " " + italico("et al.") } else { "" }
}

// `editortype` do BibLaTeX -> (abreviatura depois do nome [F09], forma por extenso depois do título)
#let _papeis = (
  organizer: ("org.", "Organizado por "), coordinator: ("coord.", "Coordenado por "),
  compiler: ("comp.", "Compilado por "), editor: ("ed.", "Editado por "),
  organizador: ("org.", "Organizado por "), coordenador: ("coord.", "Coordenado por "),
  compilador: ("comp.", "Compilado por "), "org.": ("org.", "Organizado por "),
  "coord.": ("coord.", "Coordenado por "), "comp.": ("comp.", "Compilado por "), "ed.": ("ed.", "Editado por "),
  director: ("dir.", "Direção: "), scriptwriter: ("rot.", "Roteiro: "),
  organizadora: ("org.", "Organizado por "), org: ("org.", "Organizado por "),
  coordenadora: ("coord.", "Coordenado por "), coord: ("coord.", "Coordenado por "),
  compiladora: ("comp.", "Compilado por "), comp: ("comp.", "Compilado por "),
  editora: ("ed.", "Editado por "), ed: ("ed.", "Editado por "),
  diretor: ("dir.", "Direção: "), diretora: ("dir.", "Direção: "),
)
#let _papel(r) = {
  let p = lower(r.at("editortype", default: "organizer"))
  // Texto livre ("Organizado por") vale como está
  _papeis.at(p, default: ("org.", if " " in p { r.editortype + " " } else { "Organizado por " }))
}

#let _audiovisual = ("video", "movie")

/// Autor, ou organizador no lugar dele; `none` quando a entrada é pelo título. Nos filmes e
/// vídeos a entrada é sempre pelo título (4.16).
#let _responsavel(r, orgao: true) = {
  if r.tipo in _audiovisual { return none }
  if "author" in r {
    let a = _autoria(r.author) + if "authortype" in r { " (" + r.authortype + ")" } else { "" }
    if orgao { _frases(a, _g(r, "nameaddon")) } else { a }
  } else if "editor" in r { _autoria(r.editor) + " (" + _papel(r).first() + ")" }
}

// Quem mais participou, depois do título: "Organizado por", "Tradução de" [F11, F12]
#let _participantes(r) = (
  // No vídeo da internet, o Zotero grava o canal como autor. Sai só o nome, como no guia (4.16)
  if r.tipo in _audiovisual and "author" in r {
    (if r.tipo == "video" and "url" in r and r.author.first().tipo == "entidade" { "" } else { "Direção: " }) + _por-extenso(r.author)
  },
  if "editor" in r and ("author" in r or r.tipo in _audiovisual) { _papel(r).last() + _por-extenso(r.editor) },
  // "[Adaptado da obra de] X" vem antes da tradução; "Prefácio de X", depois (4.1.3)
  if r.at("titleaddon", default: "").starts-with("[") { r.titleaddon },
  if "translator" in r { "Tradução de " + _por-extenso(r.translator) },
  if not r.at("titleaddon", default: "[").starts-with("[") { r.titleaddon },
)

// ---------------------------------------------------------------------------
// Título
// ---------------------------------------------------------------------------

// Artigos e outras palavras curtas que, no começo do título, levam junto a seguinte
#let _curtas = (
  "o", "a", "os", "as", "um", "uma", "uns", "umas", "no", "na", "nos", "nas", "de", "do", "da",
  "dos", "das", "em", "ao", "à", "aos", "às", "por", "com", "sem", "sob", "se", "e", "que", "the",
  "an", "on", "in", "of", "le", "la", "les", "el", "los", "las", "un", "une", "una", "il", "der", "die", "das",
)

// Entrada pelo título: primeira palavra em maiúsculas; com artigo ou monossílabo, também a
// seguinte: OS GRANDES clássicos [F10]
#let _abre-em-maiusculas(t) = {
  let palavras = t.split(" ")
  let n = if palavras.len() > 1 and lower(palavras.first()) in _curtas { 2 } else { 1 }
  (upper(palavras.slice(0, n).join(" ")), ..palavras.slice(n)).join(" ")
}

/// Título e subtítulo. O negrito é só do título [F04], e obra sem autor não leva negrito.
/// - base: "" (title), "book" (booktitle) ou "journal" (journaltitle)
#let _titulo(r, base: "", destaque: true, entrada: false) = {
  let t = _g(r, base + "title")
  if _vazio(t) { return none }
  let sub = _g(r, base + "subtitle")

  // "[Constituição (1988)]. Constituição da República": o colchete vem antes, sem negrito
  let antes = ""
  let m = t.match(rx("^(\[[^\]]+\]\. )(.+)$"))
  if m != none { (antes, t) = m.captures }
  if sub == none and ": " in t {
    let i = t.position(": ")
    (t, sub) = (t.slice(0, i), t.slice(i + 2))
  }
  // "Anais [...]": o corte fica fora do negrito [F32]
  let corte = ""
  let m = t.match(rx("^(.*\S)( \[(?:\.\.\.|…)\])$"))
  if m != none { (t, corte) = m.captures }

  t = if entrada { _abre-em-maiusculas(t) } else if not destaque { t }
    // Título atribuído por quem cita: colchetes sem negrito [F39]
    else if t.starts-with("[") and t.ends-with("]") { "[" + negrito(t.slice(1, -1)) + "]" }
    else { negrito(t) }
  antes + t + corte + if _vazio(sub) { "" } else { ": " + sub }
}

// ---------------------------------------------------------------------------
// Publicação
// ---------------------------------------------------------------------------

#let _com-letra(ano, letra) = {
  if letra == "" { return ano }
  let m = ano.match(rx("^(.*?\d{4})(.*)$"))
  if m != none { m.captures.join(letra) } else { ano.replace("]", letra + "]") }
}
/// Ano da obra, com a letra que distingue as do mesmo autor e ano (2010a).
#let _ano(r) = if r.data != none { _com-letra(r.data.ano, r.letra) }

/// Data completa. Sem data nenhuma sai [s. d.], como lembrete [F19], a não ser que a nota já
/// traga uma ("Registro em: 9 ago. 1979").
#let _data(r) = {
  if r.data != none { return (r.data.antes, _ano(r)).filter(x => x != "").join(" ") }
  let notas = ("note", "howpublished", "addendum", "eventdate", "location").map(k => r.at(k, default: "")).join(" ")
  if notas.match(rx("\d{4}")) == none { "[" + italico("s. d.") + "]" }
}

// [S. l.] e [s. n.]: colchetes sem itálico [F14], também quando vêm escritos no .bib
#let _latim(s) = s.replace(rx("\[(S\. l\.: s\. n\.|[Ss]\. l\.|[Ss]\. n\.)\]"), m => "[" + italico(m.captures.first()) + "]")

/// Local: Editora.
/// - sl, sn: se escreve [S. l.] e [s. n.] quando faltam. Site, programa e obra de arte não os
///   levam [F16]; em qualquer tipo, editora sem local sai "[S. l.]: Editora".
#let _imprenta(r, sl: true, sn: true, editora: auto) = {
  let opcoes = r.at("options", default: "")
  if "nosl" in opcoes { sl = false }
  if "nosn" in opcoes or "noslsn" in opcoes { sn = false }
  let local = _g(r, "location")
  let editora = if editora != auto { editora } else { _g(r, "publisher") }
  let s = if local == none and editora == none {
    if sl and sn { "[S. l.: s. n.]" } else if sl { "[S. l.]" }
  } else if local == none { "[S. l.]: " + editora } else if editora == none {
    // Local que já traz a editora ("Brasília, DF: ANA; São Paulo: CETESB") está completo
    if sn and ": " not in local { local + ": [s. n.]" } else { local }
  } else { local + ": " + editora }
  if s == none { none } else { _latim(s.replace("[S. l.]: [s. n.]", "[S. l.: s. n.]")) }
}

/// 2. ed.; 3. ed. rev. e aum.; 5th ed. [F13]
#let _edicao(r) = {
  let e = _g(r, "edition")
  if e == none { return none }
  // "3ª", "3a ed.", "3ª edição" -> 3; "3ª edição revista" -> 3. ed. revista; "3rd edition" -> 3, em inglês
  let ingles = e.match(rx("^(?i)(\d+)(?:st|nd|rd|th)(?: *(?:ed\.?|edition))?$"))
  if ingles != none { e = ingles.captures.first() } else {
    e = e.replace(rx("^(?i)(\d+) ?[.ªº°ao]* ?(?:ed\.?|edição|edicao)?$"), m => m.captures.first())
      .replace(rx("^(?i)(\d+) ?[.ªº°ao]* ?(?:edição|edicao|ed\.) "), m => m.captures.first() + ". ed. ")
  }
  if e.match(rx("^\d+$")) == none {
    return if lower(e).match(rx("\bed\b|\bedi|reimpr|tiragem")) != none { e } else { e + " ed." }
  }
  if e == "1" { return none } // a partir da segunda (4.1.4)
  if r.lingua != "en" and ingles == none { return e + ". ed." }
  let fim = if e.match(rx("1[123]$")) != none { "th" } else { ("1": "st", "2": "nd", "3": "rd").at(e.last(), default: "th") }
  e + fim + " ed."
}
#let _versao(r) = if "version" in r {
  if r.version.match(rx("^(?i)vers")) != none { r.version } else { "Versão " + r.version }
}

// "12" -> "v. 12"; "ano 131" e "v. 155, t. 101" saem como estão [F27]
#let _rotulado(rotulo, v) = if v == none { none } else if v.match(rx("^[\dIVXLCDM]+[a-z]?(?:[/.-][\dIVXLCDM]+)*$")) != none { rotulo + " " + v } else { v }
#let _volume(r) = {
  let ano = _g(r, "ano")
  _virgulas(
    if ano != none { if ano.starts-with("ano") { ano } else { "ano " + ano } },
    _rotulado("v.", _g(r, "volume")), _rotulado("t.", _g(r, "tomo")),
  )
}
#let _numero(r) = {
  // Fascículo com texto ("Edição especial") sai como está; `issue` numérico também é fascículo
  let n = _g(r, "number")
  if n == none and "issue" in r and r.issue.match(re-fasciculo) != none { n = r.issue }
  if n == none { return none }
  let n = n.replace(rx("^n\. ?"), "")
  if n.match(rx("^\p{L}+\. |^\p{L}?\p{Ll}{2}")) != none { n } else { "n. " + n }
}
#let _paginas(r) = {
  let p = _g(r, "pages")
  if p == none { return none }
  let p = p.replace(rx("\s*[–—-]+\s*"), "-")
  let m = p.match(rx("^(pp?|f|l)\. ?(.+)$")) // já com a abreviatura: "p.45"
  if m != none { return m.captures.first().replace("pp", "p") + ". " + m.captures.last() }
  let folha = r.at("bookpagination", default: r.at("pagination", default: ""))
  (if folha in ("sheet", "folio") { "f. " } else { "p. " }) + p
}
// Que parte da obra: v. 1, cap. 7, p. 143-163
#let _trecho(r) = _virgulas(_volume(r), _rotulado("cap.", _g(r, "chapter")), _paginas(r))

// ---------------------------------------------------------------------------
// Descrição, série, notas e acesso
// ---------------------------------------------------------------------------

// E-book, Podcast e blu-ray em itálico [F23]
#let _suporte(s) = if s == none { none } else {
  s.replace(rx("\b(?:[Ee]-book|[Pp]odcast|[Bb]lu-ray|[Ss]ound disc)\b"), m => italico(m.text))
}
// "3:05" e "00:03:05", como o Zotero guarda -> "3 min"
#let _minutos(s) = {
  let m = s.match(rx("^(?:(\d+):)?(\d+):(\d\d)$"))
  // Vimeo: PT01H02M57S
  if m == none and s.starts-with("PT") { m = s.match(rx("^PT(?:(\d+)H)?(?:(\d+)M)?(?:(\d+)S)?$")) }
  if m == none { return if s.match(rx("^\d+$")) != none { s + " min" } else { s } }
  let (h, min, seg) = m.captures.map(x => if x == none { 0 } else { int(x) })
  str(calc.max(1, h * 60 + min + if seg >= 30 { 1 } else { 0 })) + " min"
}

/// Descrição física: "4 v.", "1 vídeo (3 min)", "E-book". Total de páginas e dimensões só com
/// `complementos: true`, para a lista não ficar desigual [F25].
#let _descricao(r) = {
  let meio = _g(r, "howpublished")
  if "duracao" in r {
    let tempo = _minutos(r.duracao)
    if meio == none { meio = if r.tipo in _audiovisual { "1 vídeo" } else { "1 áudio" } }
    if "(" not in meio { meio += " (" + tempo + ")" }
  }
  (
    if "volumes" in r { r.volumes.replace(rx(" ?v(?:\.|ols?\.?)?$"), "") + " v." },
    if r.complementos { _virgulas(if "pagetotal" in r { r.pagetotal + if r.tipo in ("thesis", "phdthesis", "mastersthesis") { " f." } else { " p." } }, _g(r, "dimensions")) },
    _suporte(meio),
  )
}
/// (Série princípios, 40) [F22]
#let _serie(r) = {
  if "series" in r { "(" + _virgulas(r.series, _g(r, "number")) + ")" } else if r.tipo in ("report", "techreport") {
    // No relatório, o tipo e o número fazem as vezes da série: (Texto para Discussão, 2345)
    let tipo = _g(r, "type")
    if tipo != none and tipo.match(rx("^[a-z]+$")) != none { tipo = none } // "techreport", código do BibLaTeX
    let v = _virgulas(tipo, if "number" in r { if tipo == none { "n. " + r.number } else { r.number } })
    if v != none { "(" + v + ")" }
  }
}

#let _notas(r) = (
  if r.complementos and "issn" in r { "ISSN " + r.issn },
  _suporte(_g(r, "note")),
  _suporte(_g(r, "addendum")),
  if "escala" in r { if r.escala.starts-with("Escala") { r.escala } else { "Escala " + r.escala } },
  if lower(r.at("pubstate", default: "")).match(rx("prelo|press|forthcoming")) != none { "No prelo" },
  if r.complementos and "isbn" in r { "ISBN " + r.isbn },
)

#let _acesso(r) = {
  let depositos = (
    arxiv: "https://arxiv.org/abs/", jstor: "https://www.jstor.org/stable/", hdl: "https://hdl.handle.net/",
  )
  let url = _g(r, "url")
  if url == none and "doi" not in r and "eprint" in r {
    let base = depositos.at(lower(r.at("eprinttype", default: r.at("archiveprefix", default: ""))), default: none)
    if base != none { url = base + r.eprint }
  }
  // DOI sempre com o endereço completo [F24]
  let doi = _g(r, "doi")
  if doi != none { doi = "https://doi.org/" + doi.replace(rx("^(?i)(?:https?://)?(?:dx\.)?(?:doi\.org/|doi:)?"), "") }
  let mesmo = doi != none and url != none and lower(url.replace(rx("^https?://(?:dx\.)?"), "https://")) == lower(doi)
  (
    if doi != none and not mesmo { "DOI: " + endereco(doi) },
    if url != none { "Disponível em: " + endereco(if mesmo { doi } else { url }) },
    if "urldate" in r and (url != none or doi != none) { "Acesso em: " + r.urldate },
  )
}

// ---------------------------------------------------------------------------
// Modelos
// ---------------------------------------------------------------------------

/// Livro, relatório, manual, norma, enciclopédia (4.1, 4.2, 4.4, 4.5, 4.23).
#let _obra(r) = {
  let autor = _responsavel(r)
  _frases(
    autor, _titulo(r, entrada: autor == none), _participantes(r), _edicao(r), _versao(r),
    _virgulas(_imprenta(r, editora: r.at("publisher", default: r.at("institution", default: _g(r, "organization")))), _data(r)),
    if "booktitle" not in r and ("chapter" in r or r.tipo == "inbook") { _trecho(r) } else { _volume(r) },
    _descricao(r), _serie(r), _notas(r), _acesso(r),
  )
}

// Norma: o número é o título, e o nome dela, o subtítulo (4.1.1).
#let _numero-no-titulo(r) = {
  let r = r
  if "number" in r and "title" in r and r.number not in r.title {
    r.subtitle = {
      let t = (r.title, _g(r, "subtitle")).filter(x => x != none).join(": ")
      // "Informação e documentação" -> "informação e documentação", mas "ABNT" fica
      if t.match(rx("^\p{Lu}\p{Ll}")) != none { lower(t.first()) + t.slice(t.first().len()) } else { t }
    }
    r.title = r.number
    let _ = r.remove("number")
  }
  r
}

/// Capítulo, verbete, faixa: "In:" e a obra inteira (4.3, 4.4, 4.17).
#let _parte(r) = {
  let autor = _responsavel(r + if "author" not in r { (editor: ()) } else { (:) })
  if "author" not in r { autor = none }
  // Sem responsável pela obra, ela entra pelo título
  let da-obra = if "bookauthor" in r {
    let nomes = _autoria(r.bookauthor)
    if "author" in r and r.bookauthor == r.author { autor } else { nomes }
  } else if "editor" in r { _autoria(r.editor) + " (" + _papel(r).first() + ")" }
  // Blog e página não levam [S. l.: s. n.] [F16]
  let livro = r.tipo not in ("online", "misc", "audio", "music") and "url" not in r
  _frases(
    autor, _titulo(r, destaque: false, entrada: autor == none), _g(r, "titleaddon"),
    italico("In") + ": " + _frases(
      da-obra, _titulo(r, base: "book", entrada: da-obra == none), _g(r, "booktitleaddon"),
      if "translator" in r { "Tradução de " + _por-extenso(r.translator) }, _edicao(r),
      _virgulas(_imprenta(r, sl: livro, sn: livro), _data(r)),
    ),
    _trecho(r), _descricao(r), _serie(r), _notas(r), _acesso(r),
  )
}

/// Artigo de revista e matéria de jornal (4.11). Local que falta não aparece [F15].
#let _artigo(r) = {
  let autor = _responsavel(r)
  let r = r
  // Jornal: caderno e página depois da data, "Economia & Negócios, p. B1" (4.11)
  let jornal = r.at("entrysubtype", default: "") == "newspaper"
  if jornal and "caderno" not in r and "journalsubtitle" in r { r.caderno = r.remove("journalsubtitle") }
  let caderno = _g(r, "caderno")
  _frases(
    autor, _titulo(r, destaque: false, entrada: autor == none), _participantes(r + (editor: ())).slice(2),
    _virgulas(
      _titulo(r, base: "journal"), _g(r, "location"), _volume(r), _numero(r),
      if "edition" in r { "ed. " + r.edition }, _g(r, "eid"),
      if caderno == none { _paginas(r) }, _data(r),
    ),
    if caderno != none { _virgulas(caderno, _paginas(r)) },
    _descricao(r), _notas(r), _acesso(r),
  )
}

/// Revista inteira ou fascículo: título em maiúsculas (4.11) [F28].
#let _periodico(r) = {
  let t = _titulo(r, destaque: false)
  if t != none {
    let i = t.position(": ")
    t = if i == none { upper(t) } else { upper(t.slice(0, i)) + t.slice(i) }
  }
  _frases(
    t, _virgulas(_imprenta(r, sn: false), _volume(r), _numero(r), _data(r)),
    _descricao(r), _notas(r), _acesso(r),
  )
}

// "phdthesis", "Doutorado em Letras", "Master's thesis" -> Tese (Doutorado em Letras) [F30]
#let _tipo-de-tese(r) = {
  let t = r.at("type", default: r.tipo)
  let cru = lower(t)
  if "(" in t { return t }
  let curso = t.match(rx("^(?i)(?:tese|dissertação|tcc|trabalho de conclusão de curso|monografia)(?: de)?\s*[-–,:]?\s*(.*)$"))
  let curso = if curso != none { curso.captures.first() } else { t }
  // "Dissertação em Letras" -> Mestrado em Letras; "de mestrado em Letras" -> Mestrado em Letras
  let grau(padrao, tem-grau) = if tem-grau { upper(curso.first()) + curso.slice(curso.first().len()) }
    else if curso.starts-with("em ") { padrao + " " + curso } else { padrao }
  if cru.match(rx("doutorado|ph\.? ?d|phdthesis|^tese")) != none {
    return "Tese (" + grau("Doutorado", "outorado" in curso) + ")"
  }
  if cru.match(rx("mestrado|master|mathesis|^dissert")) != none {
    return "Dissertação (" + grau("Mestrado", "estrado" in curso) + ")"
  }
  if cru.match(rx("gradua|bachar|licencia|especializa|mba|bathesis|^tcc|^monog|trabalho de conc")) != none {
    let geral = lower(curso).match(rx("gradua|bachar|licencia|especializa|mba")) == none or cru == "bathesis"
    return "Trabalho de Conclusão de Curso (" + grau("Graduação", not geral) + ")"
  }
  if cru in ("thesis", "inthesis") { "Tese ou dissertação" } else { t }
}
#let _instituicao(r) = r.at("institution", default: r.at("publisher", default: _g(r, "organization")))
// Tese (Doutorado em Letras) – Universidade, Local, 2010
#let _grau(r) = {
  let inst = _instituicao(r)
  let defesa = if "eventdate" in r { r.eventdate.match(rx("\d{4}")) }
  _virgulas(
    _tipo-de-tese(r) + if inst != none { " – " + inst } else { "" }, _g(r, "location"),
    if defesa != none { defesa.text } else if r.data != none { r.data.ano },
  )
}

/// Tese, dissertação e trabalho de conclusão de curso (4.6).
#let _tese(r) = {
  let autor = _responsavel(r)
  _frases(
    autor, _titulo(r, entrada: autor == none), _participantes(r),
    if r.data == none { _data(r) } else { _ano(r) },
    _descricao(r), _grau(r), _notas(r), _acesso(r),
  )
}
/// Capítulo de tese (4.6).
#let _parte-de-tese(r) = {
  let autor = _responsavel(r)
  let folhas = r
  folhas.bookpagination = r.at("bookpagination", default: "sheet")
  _frases(
    autor, _titulo(r, destaque: false, entrada: autor == none), _g(r, "titleaddon"),
    italico("In") + ": " + _frases(
      if "bookauthor" in r { _autoria(r.bookauthor) } else { autor }, _titulo(r, base: "book"), _ano(r), _grau(r),
    ),
    _trecho(folhas), _notas(r), _acesso(r),
  )
}

#let _romano(s) = {
  let valores = (I: 1, V: 5, X: 10, L: 50, C: 100, D: 500, M: 1000)
  let v = s.clusters().map(c => valores.at(c))
  v.enumerate().map(((i, x)) => if i + 1 < v.len() and x < v.at(i + 1) { -x } else { x }).sum()
}
// "III Congresso Brasileiro de X", "3º Congresso..." e "Congresso..., 3." -> (nome, "3.")
#let _um-evento(s) = {
  let m = s.match(rx("^(.+?), (\d+\.)(.*)$"))
  if m != none { return (m.captures.first(), m.captures.at(1), m.captures.last().trim(rx("[, ]+"))) }
  let m = s.match(rx("^(\d+)\s*(?:º|°|ª|o|a|st|nd|rd|th|\.)?\s+(.+)$"))
  if m != none { return (m.captures.last(), m.captures.first() + ".", "") }
  // Só algarismo romano bem formado: "ICML Workshop" começa por sigla
  let m = s.match(rx("^([IVXLC]+)\s+(\p{Lu}.*)$"))
  if m != none and m.captures.first().match(re-romano) != none { return (m.captures.last(), str(_romano(m.captures.first())) + ".", "") }
  (s, "", "")
}

// Título dos anais: "Anais do III Congresso..." -> "Anais [...]" [F31, F32]
#let _re-anais = rx("^((?:Anais|Resumos|Caderno de resumos|Livro de resumos|Proceedings|Annals|Atas|Actas|Memorias)(?: (?i:eletrônicos|expandidos|e resumos))?)\b(.*)$")
#let _anais(t) = {
  let m = t.match(_re-anais)
  if m == none or "[" in t or ": " in t { t } else { m.captures.first() + " [...]" }
}
// Nome do evento tirado do título dos anais, quando não há `eventtitle`
#let _evento-dos-anais(t) = {
  let m = if t == none { none } else { t.match(_re-anais) }
  let m = if m != none { m.captures.last().match(rx("^\s*(?:do|da|dos|das|of the|of|del|de la)\s+(.+?)(?:\s*\[(?:\.\.\.|…)\])?$")) }
  if m == none { none } else { m.captures.first() }
}
#let _tem-evento(r) = "eventtitle" in r
// O Google Acadêmico grava a editora dos anais em `organization`
#let _editora-do-evento(r) = r.at("publisher", default: _g(r, "organization"))

/// NOME DO EVENTO, 3., 2010, Belém (4.12)
#let _evento(r) = {
  if not _tem-evento(r) { return none }
  let eventos = r.eventtitle.split("; ").map(_um-evento)
  let completo = eventos.any(((_, _, resto)) => resto != "")
  let nome = eventos.map(((nome, numero, resto)) => _virgulas(upper(nome), numero, resto)).join("; ")
  if completo { return nome }
  let numero = if eventos.last().at(1) == "" and r.tipo in ("proceedings", "inproceedings", "conference") { _g(r, "number") }
  let quando = if "eventdate" in r { r.eventdate.match(rx("\d{4}")) } else if r.data != none { r.data.ano.match(rx("\d{4}")) }
  _virgulas(
    nome, if numero != none { numero.trim(".") + "." }, if quando != none { quando.text }, _g(r, "venue"),
  )
}

/// Anais e outros documentos do evento inteiro (4.12) [F31].
#let _evento-inteiro(r) = {
  let r = r
  if "title" in r { r.title = _anais(r.title) }
  let cabeca = _evento(r)
  if cabeca == none { cabeca = _responsavel(r) }
  let final = (_descricao(r), _notas(r), _acesso(r))
  if "journaltitle" in r {
    return _frases(
      cabeca, _titulo(r, destaque: false), _titulo(r, base: "journal"),
      _virgulas(_imprenta(r, sn: false), _volume(r), _rotulado("n.", _g(r, "issue")), _data(r)), final,
    )
  }
  _frases(cabeca, _titulo(r, entrada: cabeca == none), _edicao(r), _virgulas(_imprenta(r, editora: _editora-do-evento(r)), _volume(r), _data(r)), final)
}

/// Trabalho publicado em evento (4.12) [F32].
#let _em-evento(r) = {
  let autor = _responsavel(r)
  let r = r
  if "booktitle" in r { r.booktitle = _anais(r.booktitle) }
  let cabeca = _evento(r)
  _frases(
    autor, _titulo(r, destaque: false, entrada: autor == none), _g(r, "titleaddon"),
    italico("In") + ": " + _frases(
      cabeca, _titulo(r, base: "book", entrada: false), _virgulas(_imprenta(r, editora: _editora-do-evento(r)), _data(r)),
    ),
    _trecho(r), _descricao(r), _notas(r), _acesso(r),
  )
}

/// Trabalho apresentado e não publicado (4.12) [F33].
#let _apresentado(r) = {
  let autor = _responsavel(r)
  let evento = {
    let femininos = "Conferência|Jornada|Semana|Reunião|Mostra|Oficina|Convenção|Assembleia|Feira|Sessão|Escola|Bienal|Expo"
    let (nome, numero, resto) = _um-evento(r.eventtitle)
    let quando = if "eventdate" in r { r.eventdate.match(rx("\d{4}")) } else if r.data != none { r.data.ano.match(rx("\d{4}")) }
    "Trabalho apresentado " + (if nome.match(rx("^(?:" + femininos + ")")) != none { "à " } else { "ao " }) + _virgulas(
      nome, numero, if resto != "" { resto } else if quando != none { quando.text }, if resto == "" { r.at("venue", default: _g(r, "location")) },
    )
  }
  _frases(
    autor, _titulo(r, entrada: autor == none), _participantes(r), _data(r),
    evento, _descricao(r), _notas(r), _acesso(r),
  )
}

// Onde termina a epígrafe ("Lei nº 8.080, de 19 de setembro de 1990") e começa a ementa
#let _epigrafe-e-ementa(t) = {
  let colchete = t.match(rx("^\[[^\]]+\]\. ")) // [Constituição (1988)]. Constituição da República
  for m in t.matches(". ") {
    if colchete != none and m.end <= colchete.end { continue }
    let antes = t.slice(0, m.start).split(rx("[\s(]")).last()
    if lower(antes) in ("n", "nº", "n°", "no", "art", "inc", "min", "des", "dr", "dra", "rel", "proc", "res", "dec") { continue }
    return (t.slice(0, m.start), t.slice(m.end))
  }
  (t, none)
}

/// Lei, decreto, jurisprudência, portaria, parecer (4.7 a 4.9) [F34, F35]. Se saiu em diário
/// oficial ou revista (`journaltitle`), o negrito é no nome dela; se não, no nome da lei.
#let _lei(r) = {
  let autor = _responsavel(r)
  // Tribunal: `nameaddon` ou, como a Better BibTeX grava, `institution`
  if "nameaddon" not in r and "institution" in r and r.tipo == "jurisdiction" { autor = _frases(autor, r.institution) }
  let r = r
  let em-revista = "journaltitle" in r
  if "secao" in r and "journalsubtitle" not in r {
    r.journalsubtitle = if r.secao.match(rx("^\d+$")) != none { "seção " + r.secao } else { r.secao }
  }
  let ementa = r.at("ementa", default: _g(r, "titleaddon"))
  let epigrafe = _titulo(r, destaque: not em-revista, entrada: autor == none)
  if ementa == none and "title" in r {
    let partes = _epigrafe-e-ementa(r.title + if "subtitle" in r { ": " + r.subtitle } else { "" })
    ementa = partes.last()
    let so-epigrafe = r + (title: partes.first())
    if "subtitle" in r { let _ = so-epigrafe.remove("subtitle") }
    epigrafe = _titulo(so-epigrafe, destaque: not em-revista, entrada: autor == none)
  }
  let relator = if "relator" in r { "Relator: " + r.relator } else if "relatora" in r { "Relatora: " + r.relatora }
  let corpo = _frases(epigrafe, ementa, relator)
  if "eventdate" in r { corpo = corpo.trim(".", at: end) + ", julgado em " + data-curta(r.eventdate) }
  _frases(
    autor, corpo, if "editor" in r { _papel(r).last() + _por-extenso(r.editor) }, _edicao(r),
    if em-revista {
      _virgulas(
        _titulo(r, base: "journal"), _g(r, "location"), _volume(r), _numero(r), _paginas(r), _data(r),
      )
    } else { _virgulas(_imprenta(r, sl: false, sn: false), _data(r)) },
    _descricao(r), _notas(r), _acesso(r),
  )
}

/// Patente (4.22) [F40].
#let _patente(r) = {
  let autor = _responsavel(r, orgao: false)
  let notas = r.at("note", default: "")
  _frases(
    autor, _titulo(r, entrada: autor == none),
    if "holder" in r { r.at("holderrole", default: "Depositante") + ": " + r.holder.filter(n => n.tipo != "outros").map(_direto).join("; ") },
    _g(r, "nameaddon"), _g(r, "titleaddon"), _g(r, "number"),
    if "eventdate" in r and "Depósito" not in notas { "Depósito: " + data-curta(r.eventdate) },
    if r.data != none and "Depósito" not in notas and "Concessão" not in notas { "Concessão: " + _data(r) },
    _notas(r), _acesso(r),
  )
}

/// Site, rede social, programa [F36], IA [F37], vídeo, som [F38], imagem, carta, mapa, objeto (4.10, 4.13 a
/// 4.21, 4.23) e qualquer tipo sem modelo próprio.
#let _geral(r) = {
  let autor = _responsavel(r)
  // A empresa que é também a autora do programa não se repete (OPENAI. ChatGPT. São Francisco, 2025)
  let editora = r.at("publisher", default: _g(r, "organization"))
  let repete = editora != none and "author" in r and lower(editora) == lower(_direto(r.author.first()))
  if repete and (r.tipo == "software" or "publisher" not in r) { editora = none }
  // Vídeo e som: [S. l.: s. n.], como no guia; carta: só [S. l.]; os outros, nada [F16]
  let gravado = r.tipo in ("video", "movie", "audio", "music")
  _frases(
    autor, _titulo(r, entrada: autor == none), _participantes(r), _versao(r), _edicao(r),
    _virgulas(_imprenta(r, sl: gravado or r.tipo == "letter", sn: gravado, editora: editora), _data(r)),
    _trecho(r), _descricao(r), _serie(r), _notas(r), _acesso(r),
  )
}

/// Página da internet [F36]. Com o nome do site, é como matéria de revista: título sem negrito e
/// site em negrito (Poder 360, UpToDate, 4.13); sem ele, o título é que leva o negrito.
#let _site(r) = {
  if "booktitle" in r { return _parte(r) } // blog: "In: AUTOR. Título do blog" (4.14)
  let r = r
  if "journaltitle" not in r {
    // O Zotero grava o nome do site em `titleaddon`; a Better BibTeX, em `organization`
    let site = _g(r, "organization")
    let de-titleaddon = site == none and "titleaddon" in r and r.titleaddon.match(rx(": |^(?i)(?:vers|trad|in\b|\[)")) == none
    if de-titleaddon { site = r.titleaddon }
    let repete = site != none and "author" in r and lower(site) == lower(_direto(r.author.first()))
    if site != none and not repete and "publisher" not in r and "howpublished" not in r {
      r.journaltitle = site
      if de-titleaddon { let _ = r.remove("titleaddon") }
      if "organization" in r { let _ = r.remove("organization") }
    }
  }
  if "journaltitle" in r { _artigo(r) } else { _geral(r) }
}

/// Que modelo cuida de cada `@tipo`.
#let _modelos = (
  book: _obra, mvbook: _obra, collection: _obra, mvcollection: _obra, reference: _obra, mvreference: _obra,
  report: _obra, techreport: _obra, manual: _obra, booklet: _obra, standard: _obra, // standard: ver `_numero-no-titulo`
  inbook: _parte, incollection: _parte, inreference: _parte, bookinbook: _parte, suppbook: _parte, suppcollection: _parte,
  article: _artigo, suppperiodical: _artigo, review: _artigo, periodical: _periodico,
  thesis: _tese, phdthesis: _tese, mastersthesis: _tese, inthesis: _parte-de-tese,
  proceedings: _evento-inteiro, mvproceedings: _evento-inteiro, inproceedings: _em-evento, conference: _em-evento,
  unpublished: r => if _tem-evento(r) { _apresentado(r) } else { _geral(r) }, // apostila, manuscrito
  legislation: _lei, jurisdiction: _lei, legal: _lei, legadminmaterial: _lei, constitution: _lei,
  patent: _patente,
  online: _site, electronic: _site, www: _site, webpage: _site,
  software: _geral, dataset: _geral, video: _geral, movie: _geral, audio: _geral, music: _geral,
  artwork: _geral, image: _geral, performance: _geral, letter: _geral, misc: _geral,
)

/// Modelo desta entrada: o do `@tipo`, a não ser que falte o que ele completa.
#let _modelo-de(r) = {
  let modelo = _modelos.at(r.tipo, default: _geral)
  // Sem o título da obra ou da revista, o modelo não tem o que completar
  if modelo == _parte and "booktitle" not in r { modelo = _obra }
  if modelo == _artigo and "journaltitle" not in r { modelo = _geral }
  if modelo in (_geral, _site) and "booktitle" in r { modelo = _parte }
  if modelo == _em-evento and "journaltitle" in r { modelo = _artigo }
  modelo
}

/// O que vem primeiro na referência: "evento", "autor", "organizador" ou "titulo". A ordem da lista
/// e a chamada no texto perguntam aqui, para dizerem o mesmo que a referência [F02, C07].
#let _abre-com(r) = {
  let modelo = _modelo-de(r)
  if modelo == _evento-inteiro and _tem-evento(r) { "evento" }
    else if modelo == _periodico or r.tipo in _audiovisual { "titulo" }
    else if "author" in r { "autor" }
    else if "editor" in r and modelo != _parte { "organizador" }
    else { "titulo" }
}

/// Texto da referência, com marcas de destaque e ponto final.
#let _montada(r) = {
  let s = if "referencia" in r { r.referencia } else { _modelo-de(r)(r) } // texto pronto [F43]
  let s = s.trim(at: start)
  if _pontuado(s) { s } else { s + "." }
}

// ---------------------------------------------------------------------------
// Registro de cada obra e chamadas no texto
// ---------------------------------------------------------------------------

#let _de-pessoas = ("author", "editor", "translator", "bookauthor", "holder")
#let _de-lado = ("abstract", "keywords", "file", "annotation", "date", "year", "month", "day", "origdate", "langid", "language")

#let _de-governo = ("legislation", "jurisdiction", "legal", "legadminmaterial", "constitution")

#let _registro(e, complementos: false) = {
  let lingua = idioma(e.campos)
  let r = (
    chave: e.chave, tipo: e.tipo, lingua: lingua, data: data-de(e.campos, lingua), letra: "",
    complementos: complementos, aberta: e.aberta,
  )
  for (nome, valor) in e.campos {
    if nome in _de-lado or nome in r { continue } // `letra`, `chave`... são do registro, e não do .bib
    let limpo = if nome in _de-pessoas { nomes(valor, entidades: e.tipo in _de-governo) }
      else if nome in ("url", "doi", "eprint") { limpa-endereco(valor) }
      else if nome == "urldate" { data-curta(valor) }
      else { limpa(valor, tracos: nome not in ("eventdate", "pages")) }
    // "12--13", como o BibTeX escreve intervalo
    if nome in ("volume", "number", "issue", "tomo", "chapter") { limpo = limpo.replace(rx("(\d) ?– ?(\d)"), m => m.captures.join("-")) }
    if limpo not in ("", ()) { r.insert(nome, limpo) }
  }
  // Na lei e na decisão, o resumo do Zotero é a ementa
  if e.tipo in _de-governo and "abstract" in e.campos and "ementa" not in r and "titleaddon" not in r {
    r.ementa = limpa(e.campos.abstract)
  }
  if e.tipo in ("inproceedings", "conference", "proceedings") and "eventtitle" not in r {
    let evento = _evento-dos-anais(_g(r, if e.tipo == "proceedings" { "title" } else { "booktitle" }))
    if evento != none { r.eventtitle = evento }
  }
  // "2019 IEEE Conference on X": é o ano do evento, e não o número dele
  let m = r.at("eventtitle", default: "").match(rx("^((?:19|20)\d\d)\s+(.+)$"))
  if m != none {
    r.eventtitle = m.captures.last()
    if "eventdate" not in r { r.eventdate = m.captures.first() }
  }
  if e.tipo == "standard" { _numero-no-titulo(r) } else { r }
}

// "BRASIL. Ministério da Saúde" -> "Brasil"; "São Paulo (Estado)" -> "São Paulo" [C05];
// "Congresso Brasileiro de X, 3., 2010, Belém" -> "Congresso Brasileiro de X" [C06]
#let _entidade-na-chamada(s) = {
  let s = _guarda-abreviatura(s)
  let m = s.match(rx("^(.{3,}?)(?: \(.*|\. .*|, (?:\d+\.|\d{4}\b).*)$"))
  let s = (if m == none { s } else { m.captures.first() }).replace("\u{E026}", ".")
  // Escrito todo em maiúsculas: na chamada só a inicial, menos nas siglas
  let maiusculo = s == upper(s) and s != lower(s)
  if maiusculo and (" " in s or s in ("BRASIL", "BAHIA", "PARANÁ", "CEARÁ", "GOIÁS", "PARÁ", "PIAUÍ", "SERGIPE", "ALAGOAS", "AMAZONAS")) {
    s = lower(s).split(" ").enumerate().map(((i, p)) => {
      if i > 0 and p in ("de", "do", "da", "dos", "das", "e") { p } else { upper(p.first()) + p.slice(p.first().len()) }
    }).join(" ")
  }
  s
}

// Obra sem autor: primeira palavra e [...]; com artigo ou monossílabo, também a seguinte:
// A flor [...]; título de uma palavra sai inteiro [C07]
#let _titulo-na-chamada(r) = {
  let curto = _g(r, "shorttitle")
  if curto != none and "[...]" in curto { return curto }
  let t = _titulo(r + (subtitle: ""), destaque: false)
  if t == none { return "[sem título]" }
  let i = t.position(": ")
  let palavras = sem-marcas(if i == none { t } else { t.slice(0, i) }).split(" ")
  let n = calc.min(palavras.len(), if lower(palavras.first()) in _curtas { 2 } else { 1 })
  // Título já digitado em maiúsculas (OS PERIGOS do uso): volta a "Os perigos". Sigla fica.
  let baixa(p) = p.first() + lower(p.slice(p.first().len()))
  let inicio = palavras.slice(0, n)
  if inicio.all(p => p == upper(p)) and (inicio.first().clusters().len() in (2, 3) and n == 2 or inicio.last().clusters().len() > 5) {
    inicio = inicio.enumerate().map(((i, p)) => if i == 0 { baixa(p) } else { lower(p) })
  }
  let inicio = inicio.join(" ").trim(rx("[,;.:]"), at: end)
  if n < palavras.len() { inicio + " [...]" } else { inicio }
}

/// Autor como aparece na chamada: `parenteses` (Silva; Costa) e `frase` (Silva e Costa).
/// - forma: "sobrenome" ou, para desfazer coincidência, "inicial" (Pelicioni, A.), "prenome"
///   (Barbosa, Cássio) e "completo" [C08, C09]
#let _na-chamada(r, forma: "sobrenome") = {
  let abre = _abre-com(r)
  let ns = if abre == "autor" { r.author } else if abre == "organizador" { r.editor }
  if ns == none {
    let s = if abre == "evento" { _entidade-na-chamada(r.eventtitle.split("; ").map(e => _um-evento(e).first()).join("; ")) } else { _titulo-na-chamada(r) }
    return (parenteses: s, frase: s, id: s)
  }
  let gente = ns.filter(n => n.tipo != "outros")
  // Quatro autores ou mais, ou "and others": o primeiro e et al. [C03]
  let varios = gente.len() > 3 or gente.len() < ns.len()
  if varios { gente = gente.slice(0, 1) }
  let escreve(n, frase) = {
    if n.tipo == "entidade" { return _entidade-na-chamada(n.nome) }
    let primeiro = n.nome.split(" ").first()
    let prenome = if forma == "sobrenome" or n.nome == "" { "" } else if forma == "completo" { n.nome }
      else if forma == "prenome" { primeiro } else { primeiro.first() + "." }
    if prenome == "" { n.sobrenome } else if frase { prenome + " " + n.sobrenome } else { n.sobrenome + ", " + prenome }
  }
  let fim = if varios { " " + italico("et al.") } else { "" }
  let na-frase = gente.map(n => escreve(n, true))
  (
    parenteses: gente.map(n => escreve(n, false)).join("; ") + fim,
    frase: (if na-frase.len() > 1 { na-frase.slice(0, -1).join(", ") + " e " + na-frase.last() } else { na-frase.first() }) + fim,
    id: gente.map(n => if n.tipo == "entidade" { _entidade-na-chamada(n.nome) } else { n.sobrenome + ", " + n.nome }).join("; "),
  )
}

// Ordem alfabética elemento por elemento, com os números em ordem crescente [F02]:
// BRASIL. Lei nº 9.979 / BRASIL. Lei nº 12.384 / BRASIL. Ministério da Saúde. Guia
#let _ordem(r) = {
  let elementos = if "referencia" in r and "title" not in r { (r.referencia,) } else {
    let abre = _abre-com(r)
    let autor = if abre == "evento" { (_evento(r),) } else if abre == "titulo" { () } else if abre == "autor" {
      // Só a instituição tem partes; "SILVA, A. B." é um elemento só
      (if r.author.first().tipo == "entidade" and r.author.len() == 1 { _responsavel(r, orgao: false).split(". ") } else { (_responsavel(r, orgao: false),) }) + (_g(r, "nameaddon"),)
    } else { (_responsavel(r),) }
    autor + (_titulo(r, destaque: false),)
  }
  elementos.filter(e => not _vazio(e)).map(para-ordenar) + (if r.data != none { para-ordenar(r.data.ano) } else { "" },)
}

// a, b, ... z e, passando do alfabeto, aa, bb (2.1.5) [C10]
#let _letra(i) = numbering("a", calc.rem(i, 26) + 1) * (calc.quo(i, 26) + 1)

/// Tudo o que o texto e a lista precisam saber das obras citadas, na ordem da lista.
/// - chaves: as citadas, na ordem do texto
#let _obras(ind, chaves, numerica: false, completa: false, complementos: false) = {
  let chaves = chaves.filter(k => k in ind.entradas)
  if completa { chaves += ind.ordem.filter(k => k not in chaves) }
  let rs = chaves.map(k => _registro(entrada(ind, k), complementos: complementos))
  if not numerica { rs = rs.map(r => (_ordem(r), r)).sorted(key: x => x.first()).map(x => x.last()) }

  let ano-de(r) = if r.data != none { r.data.ano.trim() } else {
    // Decisão sem data de publicação: vale o ano do julgamento, que é o que a referência mostra
    let m = r.at("eventdate", default: "").match(rx("\d{4}"))
    if m != none { m.text } else { "[" + italico("s. d.") + "]" }
  }
  let nomes = rs.map(r => _na-chamada(r))
  // Mesmo sobrenome e ano, pessoas diferentes: inicial e, se coincidir, prenome [C08]
  let grupos = (:)
  for (i, r) in rs.enumerate() {
    let g = nomes.at(i).parenteses + "|" + ano-de(r)
    grupos.insert(g, grupos.at(g, default: ()) + (i,))
  }
  for iguais in grupos.values() {
    if iguais.map(i => nomes.at(i).id).dedup().len() < 2 { continue }
    for forma in ("inicial", "prenome", "completo") {
      let novos = iguais.map(i => _na-chamada(rs.at(i), forma: forma))
      for (j, i) in iguais.enumerate() { nomes.at(i) = novos.at(j) }
      if novos.map(n => n.parenteses).dedup().len() == novos.map(n => n.id).dedup().len() { break }
    }
  }
  // Mesmo autor e ano: letras na ordem da lista [C10]
  let grupos = (:)
  for (i, r) in rs.enumerate() {
    if r.data == none { continue }
    let g = nomes.at(i).parenteses + "|" + nomes.at(i).id + "|" + ano-de(r)
    grupos.insert(g, grupos.at(g, default: ()) + (i,))
  }
  if not numerica {
    for iguais in grupos.values() {
      if iguais.len() < 2 { continue }
      for (j, i) in iguais.enumerate() { rs.at(i).letra = _letra(j) }
    }
  }

  let obras = (:)
  for (i, r) in rs.enumerate() {
    obras.insert(r.chave, (
      nome: nomes.at(i).parenteses, frase: nomes.at(i).frase,
      pessoa: nomes.at(i).parenteses + "|" + nomes.at(i).id, // Ana Silva e Bruno Silva não são o mesmo autor
      ano: _com-letra(ano-de(r), r.letra), numero: i + 1, registro: r,
    ))
  }
  obras
}

// ---------------------------------------------------------------------------
// Pendências
// ---------------------------------------------------------------------------

// O que falta em uma entrada, com o nome do campo entre parênteses.
#let _faltas(r) = {
  let modelo = _modelos.at(r.tipo, default: none)
  let falta(campos, texto) = if campos.all(c => c not in r) { (texto,) } else { () }
  // Texto pronto: o autor e o ano servem à chamada no texto
  if "referencia" in r {
    return falta(("author", "editor", "title"), "autor ou título, para a chamada no texto (author, title)") + if r.data == none { ("ano, para a chamada no texto (date)",) } else { () }
  }
  let publicacao = falta(("location",), "local (location)") + falta(("publisher", "institution", "organization"), "editora (publisher)")
  let sem = ()
  if modelo == none { sem.push("tipo @" + r.tipo + " sem modelo próprio: saiu no formato geral") }
  if r.aberta { sem.push("chave { sem fechar nesta entrada") }
  sem += falta(("title", "eventtitle"), "título (title)")
  if modelo == _obra { sem += falta(("author", "editor", "title"), "autor (author)") + publicacao }
  else if modelo == _parte { sem += falta(("booktitle",), "título da obra (booktitle)") + if "url" in r { () } else { publicacao + falta(("pages", "chapter"), "páginas (pages)") } }
  else if modelo == _artigo { sem += falta(("journaltitle",), "nome da revista (journaltitle)") + falta(("pages", "eid", "url", "doi", "note"), "páginas (pages)") }
  else if modelo in (_tese, _parte-de-tese) {
    if "(" not in r.at("type", default: "") and " em " not in r.at("type", default: "") { sem.push("grau e curso, como em type = {Tese (Doutorado em Letras)}") }
    sem += falta(("institution", "publisher", "organization"), "instituição (institution)") + falta(("location",), "local (location)")
  } else if modelo in (_evento-inteiro, _em-evento) {
    sem += falta(("eventtitle", "author").slice(0, if modelo == _em-evento { 1 } else { 2 }), "nome do evento (eventtitle)")
    if "journaltitle" not in r { sem += publicacao }
  } else if modelo == _lei {
    sem += falta(("author",), "autor, como Brasil ou Minas Gerais (author)")
    // Constituição, regimento e ofício não têm ementa
    let pede = "title" in r and r.title.match(rx("^(?i)(?:lei|decreto|medida|emenda|portaria|resolução|projeto|instrução|deliberação|circular)\b")) != none
    if pede and "ementa" not in r and "titleaddon" not in r and _epigrafe-e-ementa(r.title).last() == none { sem.push("ementa (titleaddon)") }
    if "journaltitle" not in r { sem += publicacao }
  }
  for n in (r.at("author", default: ()) + r.at("editor", default: ())).filter(n => "duvida" in n) {
    sem.push("confira o nome " + n.nome + " " + n.sobrenome + ": pessoa é {Sobrenome, Nome}; instituição, {{Nome}}")
  }
  if r.data == none and modelo != _patente and _data(r) != none { sem.push("ano (date)") }
  if "url" in r and "urldate" not in r { sem.push("data de acesso (urldate)") }
  if "urldate" in r and "url" not in r and "doi" not in r and "eprint" not in r { sem.push("endereço (url)") }
  sem
}

// ---------------------------------------------------------------------------
// Lista de referências
// ---------------------------------------------------------------------------

/// Sistema de chamada do documento: "autor-data", "numerica" ou "expoente" [C01, C25].
#let _chamada = state("puc-chamada", "autor-data")

// Se o quadro de pendências aparece; vem de `puc(pendencias:)`.
#let _pendencias = state("puc-pendencias", true)

// Função que responde pelas obras citadas; quem a guarda é `referencias()`, no fim do texto.
#let _consulta = state("puc-referencias", none)

/// Chaves citadas, na ordem do texto (dentro de `context`). Na numérica a ordem vale o número:
/// a contagem começa na Introdução, para o sumário e as listas, que repetem títulos com
/// chamadas, não passarem na frente.
#let _citadas(numerica) = {
  let todas = query(cite)
  let secoes = if numerica { query(heading.where(level: 1)).filter(h => h.numbering != none) } else { () }
  if secoes.len() > 0 { todas = query(selector(cite).after(secoes.first().location())) + todas }
  todas.map(c => str(c.key)).dedup()
}

// Estilo mínimo para a bibliografia do Typst, que fica escondida. O texto da citação só aparece se
// faltar `#show: puc`.
#let _estilo-vazio = bytes(
  "<style xmlns=\"http://purl.org/net/xbiblio/csl\" class=\"in-text\" version=\"1.0\"><info><title>puc</title><id>puc</id><updated>2026-01-01T00:00:00+00:00</updated></info><citation><layout><text value=\"[falta #show: puc]\"/></layout></citation><bibliography><layout><text value=\"x\"/></layout></bibliography></style>",
)

// Quem conhece as chaves do `@chave` é a `bibliography` do Typst: sem ela, `@silva2020` daria
// erro. Vai escondida, só com as chaves e os títulos, que o editor usa ao completar.
#let _chaves-do-typst(ind) = {
  if ind.ordem.len() == 0 { return }
  let re-titulo = rx("(?i)\btitle\s*=\s*[{\"]+([^}\"]*)")
  let re-estranho = rx("[^\p{L}\p{N} .,:;()?!-]")
  let entradas = ind.ordem.map(k => {
    let m = ind.entradas.at(k).first().corpo.match(re-titulo)
    "@misc{" + k + ", title = {" + (if m == none { k } else { m.captures.first().replace(re-estranho, "") }) + "}}"
  })
  place(hide(box(width: 0pt, height: 0pt, clip: true, bibliography(
    bytes(entradas.join("\n")), title: none, full: true, style: _estilo-vazio,
  ))))
}

#let _quadro-de-pendencias(linhas) = block(
  width: 100%, above: abnt-leading(2), below: abnt-leading(2), inset: 8pt, stroke: 1pt + red, breakable: true,
  {
    set text(size: 10pt)
    [*Pendências das referências.* Este quadro some quando os dados forem completados no .bib. Na versão final, esconda-o com `pendencias: false` no `puc.with(...)` que já está no começo do arquivo.]
    for (quem, o-que) in linhas { block(above: 6pt, below: 0pt, [#raw(quem): #o-que]) }
  },
)

/// Lista de referências, montada pelo `@tipo` de cada entrada do .bib.
///
/// ```typst
/// #referencias(read("zotero.bib"))
/// #referencias(read("zotero.bib"), read("complementos.bib"))
/// ```
///
/// - arquivos: um ou mais .bib, lidos com `read(...)`. O seguinte completa ou corrige o
///   anterior: a mesma chave soma os campos; `@complemento{chave, ...}` não troca o tipo
/// - titulo: título da seção
/// - completa: se `true`, sai o .bib inteiro, e não só o que foi citado [F03]
/// - itens: referências escritas à mão, `([SILVA, A. *Título*...],)`. Entram na ordem
///   alfabética sozinhas [F43]; chaves (`<silva2020>`) entram mesmo sem citação
/// - pendencias: quadro com os dados que faltam no .bib, só se faltar algum. `auto` segue
///   `puc(pendencias:)`, que desliga o quadro na versão final
/// - complementos: total de páginas, dimensões, ISBN e ISSN em todas as referências [F25]
#let referencias(
  ..arquivos, titulo: "REFERÊNCIAS", completa: false, itens: none, pendencias: auto, complementos: false,
) = {
  assert(
    arquivos.named().len() == 0,
    message: "referencias(): não existe a opção " + arquivos.named().keys().join(", ") + "; use titulo, completa, itens, pendencias ou complementos",
  )
  let arquivos = arquivos.pos().flatten().filter(a => a != none).map(a => if type(a) == bytes { str(a) } else { a })
  assert(arquivos.len() > 0, message: "referencias(): informe o arquivo, como em referencias(read(\"referencias.bib\"))")
  for a in arquivos {
    assert(
      type(a) == str and (a.contains("\n") or a.contains("{") or a.trim() == ""),
      message: "referencias(): use read(\"" + repr(a).trim("\"") + "\") em vez do caminho em texto",
    )
  }
  let ind = indice(arquivos)
  let itens = if itens == none { () } else if type(itens) == array { itens } else { (itens,) }
  let a-mais = itens.filter(i => type(i) == label).map(str)
  let consulta = (chaves, numerica) => _obras(
    ind, chaves + a-mais.filter(k => k not in chaves), numerica: numerica, completa: completa, complementos: complementos,
  )
  // Com mais de uma lista, as obras se somam: a segunda não pode apagar as da primeira
  _consulta.update(antes => if antes == none { consulta } else { (chaves, numerica) => antes(chaves, numerica) + consulta(chaves, numerica) })

  heading(level: 1, numbering: none, titulo)
  {
    show: ajustes-abnt // quebra de endereço comprido
    // Espaço simples, à esquerda, uma linha em branco entre as referências [F01]
    set text(lang: "pt", region: "BR", top-edge: abnt-top-edge, bottom-edge: abnt-bottom-edge)
    set par(first-line-indent: 0pt, leading: abnt-leading(1), spacing: abnt-leading(2), justify: false)
    let linha(corpo) = block(above: abnt-leading(2), below: abnt-leading(2), corpo)
    context {
      let numerica = _chamada.final() != "autor-data"
      let obras = consulta(_citadas(numerica), numerica)
      let escritas = itens.filter(i => type(i) != label)
      let lista = obras.pairs().map(((chave, o)) => {
        let referencia = _montada(o.registro)
        (
          if escritas.len() > 0 { para-ordenar(referencia) },
          [#linha({
            if numerica { str(o.numero); h(0.25em) }
            conteudo(referencia)
          })#label("ref:" + chave)],
        )
      })
      // As escritas à mão entram no lugar delas no alfabeto; na numérica, no fim
      for item in escritas {
        let texto = texto-de(item)
        let ordem = if texto == none { "" } else { para-ordenar(texto) }
        let i = lista.len()
        while not numerica and i > 0 and lista.at(i - 1).first() > ordem { i -= 1 }
        lista.insert(i, (ordem, linha(item)))
      }
      lista.map(x => x.last()).join()

      if if pendencias == auto { _pendencias.final() } else { pendencias } {
        let linhas = obras.pairs().map(((chave, o)) => (chave, _faltas(o.registro).join("; ", default: ""))).filter(x => x.last() != "")
        linhas += ind.repetidas.dedup().map(k => (k, "chave repetida no mesmo .bib: vale a primeira entrada"))
        for chave in ind.ordem {
          let partes = ind.entradas.at(chave).filter(e => e.tipo != "complemento")
          if partes.len() == 0 { linhas.push((chave, "@complemento sem a fonte original: confira a chave")) }
          if partes.len() > 1 {
            let titulos = partes.map(e => para-ordenar(limpa(_campos(e.corpo, macros: ind.macros).campos.at("title", default: "")))).filter(t => t != "")
            if titulos.dedup().len() > 1 { linhas.push((chave, "a mesma chave em dois arquivos, com títulos diferentes: se são duas obras, troque uma das chaves; se é correção, use @complemento")) }
          }
        }
        // O sistema numérico não convive com notas (NBR 10520, 6.2.2)
        if numerica and query(footnote).any(n => n.numbering not in ("*",)) {
          linhas.push(("notas de rodapé", "o sistema numérico não pode ser usado junto com notas (NBR 10520, 6.2.2)"))
        }
        if linhas.len() > 0 { _quadro-de-pendencias(linhas) }
      }
    }
  }
  _chaves-do-typst(ind)
}

/// O mesmo, com o nome que o abntyp usa.
#let abnt-bibliography(arquivo, ..args) = referencias(arquivo, ..args)

/// Referência de cada entrada em texto simples, com **negrito** e _itálico_: serve aos testes.
#let _para-teste(..arquivos, complementos: false) = {
  let ind = indice(arquivos.pos())
  let troca = ("\u{E010}": "_", "\u{E011}": "_", "\u{E012}": "**", "\u{E013}": "**", "\u{E014}": "", "\u{E015}": "")
  ind.ordem.map(k => {
    let r = _registro(entrada(ind, k), complementos: complementos)
    let s = _montada(r)
    for (marca, sinal) in troca { s = s.replace(marca, sinal) }
    (k, s, _faltas(r))
  })
}
