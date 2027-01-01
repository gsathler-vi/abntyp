// Perfil PUC Minas: leitura do arquivo .bib (lote 6 da matriz).
//
// O formatador do Typst descarta parte dos campos do .bib e não deixa mudar a forma das
// referências. Por isso o perfil lê o arquivo aqui e monta cada uma em `referencias.typ`.
//
// Os nomes dos tipos e dos campos são os do BibLaTeX, os mesmos que o Zotero grava e que o
// biblatex-abnt usa no LaTeX. Também servem o BibTeX dos sites (`journal`, `address`,
// `school`, acentos em código) e o que você escrever à mão.
//
// O texto limpo é uma string com marcas invisíveis de negrito, itálico e endereço, que só
// viram conteúdo na hora de imprimir (`conteudo`). Assim fica simples pontuar, ordenar e testar.

#import "../core/sorting.typ": remove-accents

// Expressão de busca. O Typst guarda o resultado de uma função chamada com o mesmo argumento;
// `regex` direto seria montada de novo a cada uso, e são milhares por documento.
#let rx(padrao) = regex(padrao)

// ---------------------------------------------------------------------------
// Marcas de destaque dentro do texto
// ---------------------------------------------------------------------------

#let _marcas = (
  italico: ("\u{E010}", "\u{E011}"),
  negrito: ("\u{E012}", "\u{E013}"),
  endereco: ("\u{E014}", "\u{E015}"),
)
#let _re-marcas = rx("[\u{E010}-\u{E015}]")

#let _marca(tipo, s) = if s in (none, "") { s } else { _marcas.at(tipo).first() + s + _marcas.at(tipo).last() }
#let italico(s) = _marca("italico", s)
#let negrito(s) = _marca("negrito", s)
#let endereco(s) = _marca("endereco", s)
#let sem-marcas(s) = s.replace(_re-marcas, "")

/// Texto com marcas -> conteúdo do Typst.
#let conteudo(s) = {
  let ligado = (italico: false, negrito: false, endereco: false)
  for p in s.matches(rx("[\u{E010}-\u{E015}]|[^\u{E010}-\u{E015}]+")) {
    let marca = _marcas.pairs().find(((_, par)) => p.text in par)
    if marca != none {
      ligado.insert(marca.first(), p.text == marca.last().first())
      continue
    }
    let c = if ligado.endereco { link(p.text) } else { text(p.text) }
    if ligado.italico { c = emph(c) }
    if ligado.negrito { c = strong(c) }
    c
  }
}

// Para comparar em ordem alfabética: sem acento nem pontuação, com os números alinhados para
// 9.979 vir antes de 12.384, e "Silva, Zeca" antes de "Silva Neto, Ana".
#let para-ordenar(s) = {
  let s = lower(remove-accents(sem-marcas(s)))
    .replace(rx("\d{1,3}(?:\.\d{3})+|\d+"), m => {
      let n = m.text.replace(".", "")
      "0" * calc.max(0, 9 - n.len()) + n
    })
    .replace(rx("[,;.] +"), "\u{1}")
  s.replace(rx("[^\p{L}\p{N} \u{1}]"), "").replace(rx(" +"), " ").trim()
}

/// Conteúdo do Typst -> texto com marcas; `none` se houver algo que não é texto (fórmula, figura).
#let texto-de(c) = {
  if c == none { return "" }
  if type(c) in (int, float, version, decimal) { return str(c) }
  if type(c) == str { return c }
  if type(c) == symbol { return str(c) }
  if type(c) != content { return none }
  let f = repr(c.func())
  if f == "space" or f == "linebreak" or f == "parbreak" { return " " }
  if f == "smartquote" { return if c.at("double", default: true) { "\"" } else { "'" } }
  if c.has("text") and type(c.text) == str { return c.text }
  if c.has("children") {
    let partes = c.children.map(texto-de)
    return if none in partes { none } else { partes.join("", default: "") }
  }
  let corpo = if c.has("body") { texto-de(c.body) } else if c.has("child") { texto-de(c.child) }
  if corpo == none { none } else if f == "emph" { italico(corpo) } else if f == "strong" { negrito(corpo) } else { corpo }
}

// ---------------------------------------------------------------------------
// Texto do LaTeX -> texto comum
// ---------------------------------------------------------------------------

#let _acentos = (
  "'": "\u{301}", "`": "\u{300}", "^": "\u{302}", "~": "\u{303}", "\"": "\u{308}",
  "=": "\u{304}", ".": "\u{307}", "c": "\u{327}", "v": "\u{30C}", "r": "\u{30A}",
  "u": "\u{306}", "k": "\u{328}", "H": "\u{30B}",
)
#let _comandos = (
  "textordmasculine": "º", "textordfeminine": "ª", "textdegree": "°", "degree": "°",
  "textquoteright": "’", "textquoteleft": "‘", "textquotedblleft": "“", "textquotedblright": "”",
  "textendash": "–", "textemdash": "—", "textasciitilde": "~", "textbackslash": "\u{E024}",
  "textonehalf": "½", "ldots": "...", "dots": "...", "textellipsis": "...", "times": "×",
  "ss": "ß", "o": "ø", "O": "Ø", "ae": "æ", "AE": "Æ", "oe": "œ", "OE": "Œ", "l": "ł", "L": "Ł",
  "aa": "å", "AA": "Å", "i": "i", "j": "j", "S": "§", "copyright": "©", "textregistered": "®",
  // Letras gregas e sinais, comuns em títulos de saúde e exatas
  "alpha": "α", "beta": "β", "gamma": "γ", "delta": "δ", "epsilon": "ε", "varepsilon": "ε", "zeta": "ζ", "eta": "η",
  "theta": "θ", "iota": "ι", "kappa": "κ", "lambda": "λ", "mu": "μ", "nu": "ν", "xi": "ξ", "pi": "π", "rho": "ρ",
  "sigma": "σ", "tau": "τ", "upsilon": "υ", "phi": "φ", "varphi": "φ", "chi": "χ", "psi": "ψ", "omega": "ω",
  "Gamma": "Γ", "Delta": "Δ", "Theta": "Θ", "Lambda": "Λ", "Xi": "Ξ", "Pi": "Π", "Sigma": "Σ", "Phi": "Φ", "Psi": "Ψ",
  "Omega": "Ω", "textalpha": "α", "textbeta": "β", "textgamma": "γ", "textdelta": "δ", "textmu": "µ",
  "geq": "≥", "ge": "≥", "leq": "≤", "le": "≤", "neq": "≠", "pm": "±", "textpm": "±", "approx": "≈", "sim": "~",
  "infty": "∞", "cdot": "·", "circ": "°", "to": "→", "rightarrow": "→", "textgreater": ">", "textless": "<",
  "texttrademark": "™", "euro": "€", "pounds": "£", "quad": " ", "newline": " ", "par": " ",
)

/// Tira os códigos do LaTeX: acentos, chaves, `\&`, `--`. `\emph{}` no título vira itálico [F41].
/// `tracos: false` mantém "--" como está (datas do tipo [19--]).
#let limpa(s, tracos: true) = {
  let s = s.replace(rx("\s+"), " ").trim()
  if s.match(rx("[\\\\{}~$`<&]|--|''")) == none { return s }
  let comandos(s) = s.replace(rx("\\\\([A-Za-z]+)(?:\{\}| )?"), m => _comandos.at(m.captures.first(), default: ""))
  s = s.replace("\\\\", " ")
  let guardados = ("$": "\u{E021}", "{": "\u{E022}", "}": "\u{E023}")
  s = s.replace(rx("\\\\([&%$#_{}])"), m => guardados.at(m.captures.first(), default: m.captures.first()))
  // Fórmula curta ($\times$, CO$_2$): fica só o conteúdo. "R$ 10 e R$ 20" não é fórmula.
  s = s.replace(rx("\$([^$]*[\\\\^_][^$]*)\$"), m => comandos(m.captures.first()).replace(rx("[_^]"), ""))
  s = s.replace(rx("\\\\[/\\-]"), "")
  // \'{a}, {\'a}, \'{\i}, \c{c}, \c c
  s = s.replace(rx("\\\\([`'^\"~=.])\s*(?:\{\\\\?([A-Za-z])\s*\}|\\\\([ij]) ?|([A-Za-z]))"), m => {
    let (acento, ..letras) = m.captures
    (letras.find(l => l != none) + _acentos.at(acento)).normalize()
  })
  s = s.replace(rx("\\\\([cvrukH])(?:\{\\\\?([A-Za-z])\}| +([A-Za-z]))"), m => {
    let (acento, ..letras) = m.captures
    (letras.find(l => l != none) + _acentos.at(acento)).normalize()
  })
  s = s.replace(rx("\\\\textsuperscript\s*\{([aoªº])\}"), m => if m.captures.first() in ("a", "ª") { "ª" } else { "º" })
  for _ in range(2) {
    s = s.replace(rx("\\\\(?:emph|textit|mkbibemph)\s*\{([^{}]*)\}"), m => italico(m.captures.first()))
    s = s.replace(rx("\\\\(?:textbf|mkbibbold)\s*\{([^{}]*)\}"), m => negrito(m.captures.first()))
    s = s.replace(rx("\{\\\\(?:it|em|itshape) ([^{}]*)\}"), m => italico(m.captures.first()))
  }
  s = s.replace(rx("<(?:i|em)>(.*?)</(?:i|em)>"), m => italico(m.captures.first())).replace(rx("</?[a-z]+(?: [^>]*)?>"), "")
  s = comandos(s).replace(rx("\\\\[,;: ]"), " ")
  s = s.replace(rx("[{}]"), "").replace("~", "\u{A0}")
  if tracos { s = s.replace("---", "—").replace("--", "–") }
  s = s.replace("``", "“").replace("''", "”")
  for (limpo, guardado) in guardados { s = s.replace(guardado, limpo) }
  // Códigos das páginas da internet, que alguns sites deixam no .bib: "Food &amp; Nutrition"
  for (codigo, sinal) in ("&nbsp;": " ", "&quot;": "\"", "&#39;": "’", "&apos;": "’", "&lt;": "<", "&gt;": ">", "&amp;": "&") {
    s = s.replace(codigo, sinal)
  }
  s.replace("\u{E024}", "\\").replace(rx(" +"), " ").trim()
}

/// Endereço eletrônico: tira só o que o LaTeX acrescenta.
#let limpa-endereco(s) = {
  let m = s.match(rx("\\\\url\{([^}]*)\}"))
  let s = if m != none { m.captures.first() } else { s }
  s = s.replace(rx("\\\\textasciitilde(?:\{\}| )?|\\\\~(?:\{\})?"), "~")
  s.replace(rx("\\\\([&%$#_~])"), m => m.captures.first()).replace(rx("[{}\s]"), "").replace("&amp;", "&")
}

// ---------------------------------------------------------------------------
// Arquivo .bib -> entradas
// ---------------------------------------------------------------------------

// Só no começo da linha: um "@" dentro de um campo (rede social, e-mail) não abre entrada.
#let _re-entrada = rx("(?m)^[ \t]*@([A-Za-z]+)[ \t]*\{")

// Campos de uma entrada, a partir do texto que vem depois de "@tipo{".
#let _campos(corpo, macros: (:)) = {
  let prof = 1 // chaves abertas
  let aspas = false
  let ini = 0
  let partes = () // (é valor?, texto)
  for t in corpo.matches(rx("\\\\.|[{}\"]")) {
    if t.text == "{" {
      if prof == 1 and not aspas { partes.push((false, corpo.slice(ini, t.start))); ini = t.end }
      prof += 1
    } else if t.text == "}" {
      prof -= 1
      if prof == 1 and not aspas { partes.push((true, corpo.slice(ini, t.start))); ini = t.end }
      if prof == 0 { partes.push((false, corpo.slice(ini, t.start))); break }
    } else if t.text == "\"" and prof == 1 {
      partes.push((aspas, corpo.slice(ini, t.start)))
      aspas = not aspas
      ini = t.end
    }
  }
  // Chave que ninguém fechou: o que sobrou vale como texto, e a lista avisa
  if prof > 1 { partes.push((true, corpo.slice(ini))) }
  partes.push((false, ","))

  let chave = none
  let campos = (:)
  let nome = none // campo aberto por "="
  let palavra = none
  let valor = none
  let antes = none // o valor sem a última palavra solta, para quando falta a vírgula
  for (e-valor, s) in partes {
    if e-valor { valor = (if valor == none { "" } else { valor }) + s; antes = none; continue }
    // `%` no começo da linha é comentário
    for w in s.replace(rx("(?m)^[ \t]*%.*$"), "").matches(rx("[^\s,=#]+|[,=]")) {
      if w.text == "," {
        if nome != none { campos.insert(nome, if valor == none { "" } else { valor }) }
        else if chave == none { chave = palavra }
        nome = none
        palavra = none
        valor = none
        antes = none
      } else if w.text == "=" {
        // "title = {A} author = {B}": faltou a vírgula. O campo aberto acaba antes de `author`
        if nome != none and antes != none { campos.insert(nome, antes) }
        nome = if palavra == none { none } else { lower(palavra) }
        valor = none
        antes = none
      } else if nome == none {
        palavra = w.text
      } else {
        // Número, mês (jan) ou nome definido por @string; "#" só emenda os pedaços
        antes = valor
        palavra = w.text
        valor = (if valor == none { "" } else { valor }) + macros.at(lower(w.text), default: w.text)
      }
    }
  }
  (chave: chave, campos: campos, aberta: prof > 0)
}

/// Lê um ou mais .bib sem abrir cada entrada ainda: guarda o texto de cada chave, na ordem.
/// Com mais de um arquivo, o seguinte completa ou corrige o anterior pela mesma chave.
#let indice(arquivos) = {
  let ordem = ()
  let entradas = (:)
  let macros = (:)
  let repetidas = ()
  for arquivo in arquivos {
    // Marca invisível que alguns editores põem no começo, e entrada na mesma linha da anterior
    let arquivo = arquivo.trim(rx("[\u{FEFF}\u{A0}\s]+"), at: start).replace(rx("\}[ \t]*(@[A-Za-z]+[ \t]*\{)"), m => "}\n" + m.captures.first())
    let neste = ()
    let inicios = arquivo.matches(_re-entrada)
    for (i, m) in inicios.enumerate() {
      let tipo = lower(m.captures.first())
      if tipo in ("comment", "preamble") { continue }
      let corpo = arquivo.slice(m.end, if i + 1 < inicios.len() { inicios.at(i + 1).start } else { arquivo.len() })
      if tipo == "string" { macros += _campos(corpo).campos; continue }
      // A chave acaba na vírgula ou, se ela faltar, antes do primeiro campo: "@book{silva2020 title = ..."
      let chave = corpo.match(rx("^\s*([^,\s{}]+)\s*(?:[,}]|\s[A-Za-z-]+\s*=)"))
      if corpo.trim().starts-with("}") { continue } // vazia
      assert(
        chave != none,
        message: "não entendi a chave de @" + tipo + "{" + corpo.trim().split("\n").first() + " no .bib: ela não leva espaço e acaba em vírgula, como em @" + tipo + "{silva2020,",
      )
      let chave = chave.captures.first()
      if chave in neste { repetidas.push(chave); continue }
      neste.push(chave)
      if chave not in entradas { ordem.push(chave); entradas.insert(chave, ()) }
      entradas.at(chave).push((tipo: tipo, corpo: corpo))
    }
  }
  (ordem: ordem, entradas: entradas, macros: macros, repetidas: repetidas)
}

// ---------------------------------------------------------------------------
// Campo "Extra" do Zotero
// ---------------------------------------------------------------------------

// Uma linha por dado ("duração: 3 min"). O Zotero as grava em `note`. As que não estão nesta
// lista continuam sendo nota. `tex.campo: valor` vale para qualquer campo do BibLaTeX.
#let _linhas-extra = (
  "ementa": "ementa", "orgao": "nameaddon", "relator": "relator", "relatora": "relatora",
  "julgamento": "eventdate", "julgado em": "eventdate", "diario oficial": "journaltitle",
  "secao": "secao", "caderno": "caderno", "ano da revista": "ano", "ano": "ano", "volume": "volume",
  "tomo": "tomo", "numero": "number", "pagina": "pages", "paginas": "pages", "local": "location",
  "editora": "publisher", "edicao": "edition", "versao": "version", "serie": "series",
  "colecao": "series", "subtitulo": "subtitle", "instituicao": "institution", "tipo": "type",
  "curso": "type", "data": "date", "acesso": "urldate", "acesso em": "urldate", "idioma": "langid",
  "evento": "eventtitle", "cidade do evento": "venue", "local do evento": "venue",
  "data do evento": "eventdate", "ano do evento": "eventdate", "duracao": "duracao",
  "suporte": "howpublished", "formato": "howpublished", "escala": "escala",
  "referencia": "referencia", "autor": "author", "publisher": "publisher", "place": "location",
  "issue": "number", "autor do blog": "bookauthor", "autor da obra": "bookauthor",
)
// Funções que saem depois do título, com este rótulo.
#let _funcoes-extra = (
  "direcao": "Direção: ", "producao": "Produção: ", "roteiro": "Roteiro: ",
  "interprete": "Intérprete: ", "interpretes": "Intérpretes: ", "compositor": "Compositor: ",
  "narracao": "Narração: ", "locucao": "[Locução de]: ", "destinatario": "Destinatário: ",
  "entrevistador": "[Entrevista cedida a] ", "entrevistadores": "Entrevistadores: ",
  "tradutor": "Tradução de ", "traducao": "Tradução de ", "ilustracoes": "Ilustrações de ",
  "ilustrador": "Ilustrações de ", "prefacio": "Prefácio de ", "orientador": "Orientador: ",
  "orientadora": "Orientadora: ", "psicografado por": "Psicografado por ",
  "adaptado de": "[Adaptado da obra de] ", "procurador": "Procurador: ",
)

// Códigos de catálogo que o botão do Zotero grava sozinho no Extra: não saem na referência
#let _catalogo = (
  "(?i)^\s*(?:[\w./ -]*[ -](?:id|number|identifier|bibcode)|doi|pmid|pmcid|oclc|lccn|qid|did|mr|zbl|issn|isbn|arxiv|jstor|"
    + "openalex|rslid|bbk|ipc|msc\d+|genre|type|category|jurisdiction|credit|rating|submitted|accepted|issued|cited by|likes|"
    + "original[ -]\w+|reviewed-\w+|event-place|citation key|archive collection|collection title|alternate title|"
    + "publication info|physical description|dimensions)\s*:"
)

// "duração: 3 min" -> ("duracao", "3 min")
#let _nome-e-valor(linha) = {
  let m = linha.match(rx("^\s*([\p{L}][\p{L} .]*?)\s*[:=]\s*(.+?)\s*$"))
  if m == none { ("", "") } else { (remove-accents(lower(m.captures.first())), m.captures.last()) }
}

// Linhas da nota. Texto quebrado no meio da frase volta a ser uma linha só: a anterior acaba em
// vírgula, ou a seguinte começa por minúscula ou número e não é um dado ("duração: 3 min").
#let _linhas-da-nota(nota) = {
  let linhas = ()
  for trecho in nota.split(rx("\\\\\\\\|\\\\par\\b")) {
    let primeira = true
    for l in trecho.split("\n").map(l => l.trim()).filter(l => l != "") {
      let nome = _nome-e-valor(l).first()
      let e-dado = nome in _linhas-extra or nome in _funcoes-extra or nome.match(rx("^(tex|bibtex|biblatex)\.")) != none or l.match(rx(_catalogo)) != none
      let emenda = not primeira and not e-dado and linhas.last().match(rx(_catalogo)) == none and (linhas.last().ends-with(",") or l.match(rx("^[\p{Ll}\d(]")) != none)
      if emenda { linhas.at(-1) += " " + l } else { linhas.push(l) }
      primeira = false
    }
  }
  linhas
}

#let _le-extra(campos) = {
  let nota = campos.at("note", default: none)
  if nota == none or ":" not in nota { return campos }
  let campos = campos
  let resto = ()
  for linha in _linhas-da-nota(nota) {
    let (nome, valor) = _nome-e-valor(linha)
    if nome.match(rx("^(tex|bibtex|biblatex)\.")) != none {
      campos.insert(nome.split(".").slice(1).join("."), valor)
    } else if nome in _linhas-extra {
      campos.insert(_linhas-extra.at(nome), valor)
    } else if nome in _funcoes-extra {
      let antes = campos.at("titleaddon", default: none)
      campos.insert("titleaddon", (if antes in (none, "") { "" } else { antes + ". " }) + _funcoes-extra.at(nome) + valor)
    } else if linha.trim() != "" and linha.match(rx(_catalogo)) == none { resto.push(linha.trim()) }
  }
  if resto.len() == 0 { let _ = campos.remove("note") } else { campos.note = resto.map(l => l.trim(".", at: end)).join(". ") }
  campos
}

// ---------------------------------------------------------------------------
// Uma entrada pronta para usar
// ---------------------------------------------------------------------------

// Nomes que os mesmos dados têm em outros programas
#let _apelidos = (
  journal: "journaltitle", address: "location", school: "institution", hyphenation: "langid",
  tome: "tomo", section: "secao", data: "date", tipo: "type",
)

/// Entrada de uma chave: `tipo` e `campos`, já com os arquivos somados, os apelidos trocados
/// e as linhas do "Extra" lidas. Os valores ainda são os do arquivo.
#let entrada(ind, chave) = {
  let tipo = none
  let campos = (:)
  let aberta = false
  for e in ind.entradas.at(chave) {
    // @complemento só acrescenta campos à entrada que já existe, sem trocar o tipo
    if tipo == none or e.tipo != "complemento" { tipo = e.tipo }
    let lida = _campos(e.corpo, macros: ind.macros)
    aberta = aberta or lida.aberta
    // ACM e SBC: `address` é a cidade da editora, e `location`, a do evento
    if e.tipo in ("inproceedings", "conference", "proceedings") and "address" in lida.campos and "location" in lida.campos {
      if "venue" not in lida.campos { lida.campos.venue = lida.campos.location }
      lida.campos.location = lida.campos.remove("address")
    }
    for (nome, valor) in _le-extra(lida.campos) {
      if valor.trim() == "" { continue }
      let certo = _apelidos.at(nome, default: nome)
      if certo == nome or certo not in lida.campos { campos.insert(certo, valor) }
    }
  }
  // Data nova no segundo arquivo substitui a do primeiro, esteja em `date` ou em `year`
  if ind.entradas.at(chave).len() > 1 and "date" in campos and "year" in campos {
    let ultimo = _campos(ind.entradas.at(chave).last().corpo, macros: ind.macros).campos
    if "year" in ultimo and "date" not in ultimo { let _ = campos.remove("date") }
  }

  // Site copiado como BibTeX: howpublished = {\url{...}} e note = {Accessed: 2020-01-02}
  if "url" not in campos and "howpublished" in campos {
    let m = campos.howpublished.match(rx("\\\\url\{[^}]*\}|^\{?https?://\S+$"))
    if m != none { campos.url = m.text; let _ = campos.remove("howpublished") }
  }
  if "urldate" not in campos and "note" in campos {
    let m = campos.note.match(rx("(?i)(?:last )?(?:accessed|visited|acesso em|acessado em)(?: on)?:?\s*([^;]+?)\.?\s*$"))
    if m != none {
      campos.urldate = m.captures.first()
      campos.note = campos.note.slice(0, m.start).trim(rx("[\s.;,]+"))
      if campos.note == "" { let _ = campos.remove("note") }
    }
  }
  (chave: chave, tipo: if tipo == "complemento" { "misc" } else { tipo }, campos: campos, aberta: aberta)
}

// ---------------------------------------------------------------------------
// Nomes de pessoas e instituições
// ---------------------------------------------------------------------------

// Nome sem vírgula e sem chaves que começa assim é instituição, e não pessoa.
#let _instituicoes = (
  "agência", "agencia", "academia", "arquivo", "assembleia", "associação", "associacao", "banco",
  "biblioteca", "brasil", "câmara", "camara", "centro", "comissão", "comissao", "comitê", "companhia",
  "confederação", "congregação", "conselho", "defensoria", "departamento", "diretoria", "editora",
  "empresa", "escola", "faculdade", "federação", "fundação", "fundacao", "governo", "grupo", "hospital",
  "instituto", "ministério", "ministerio", "museu", "organização", "organizacao", "organization",
  "pontifícia", "pontificia", "prefeitura", "presidência", "programa", "receita", "secretaria",
  "senado", "serviço", "sindicato", "sociedade", "supremo", "superior", "tribunal", "união", "unesco",
  "universidade", "university", "institute", "world", "national",
)

// Algarismo romano bem formado, até 399: XVI sim, CIVIL e ICML não
#let re-romano = rx("^C{0,3}(?:XC|XL|L?X{0,3})(?:IX|IV|V?I{0,3})$")

#let _pessoa(sobrenome, nome) = {
  // "Neto, José da Silva", como o Zotero costuma separar -> SILVA NETO, José da (NBR 6023, 8.1.1.3)
  let antes = nome.split(" ").filter(p => p != "")
  if (
    remove-accents(lower(sobrenome)).trim(".") in ("neto", "filho", "junior", "jr", "sobrinho")
      and antes.len() > 1 and antes.last().clusters().len() > 2 and not antes.last().ends-with(".")
  ) { return _pessoa(antes.last() + " " + sobrenome, antes.slice(0, -1).join(" ")) }
  // Prefixo em minúsculas vai para o fim (SILVA, Roberto da); com maiúscula, fica no
  // sobrenome (DEL FABBRO, LA TORRE) [C31, F06]
  // "DA SILVA", todo em maiúsculas, tem o mesmo prefixo que "da Silva"
  let gritado = sobrenome.clusters().len() > 3 and sobrenome == upper(sobrenome) and sobrenome != lower(sobrenome)
  let palavras = sobrenome.split(" ").filter(p => p != "")
    .map(p => if gritado and lower(p) in ("da", "de", "do", "das", "dos", "e") { lower(p) } else { p })
  let prefixo = ()
  while palavras.len() > 1 and palavras.first() == lower(palavras.first()) {
    prefixo.push(palavras.remove(0))
  }
  // Sobrenome escrito todo em maiúsculas (SILVA, SOUZA-LIMA): na chamada, só as iniciais. O
  // número de papa e rei fica: Bento XVI
  let sobrenome = palavras.map(p => {
    let numero = palavras.len() > 1 and p.match(re-romano) != none
    if p.clusters().len() > 2 and p == upper(p) and p != lower(p) and not numero {
      p.replace(rx("\p{L}+"), m => m.text.first() + lower(m.text.slice(m.text.first().len())))
    } else { p }
  }).join(" ", default: "")
  (tipo: "pessoa", sobrenome: sobrenome, nome: (nome, ..prefixo).filter(p => p not in (none, "")).join(" ", default: ""))
}

#let _nome(s) = {
  let s = s.trim()
  if lower(s) in ("others", "outros", "et al.", "et al") { return (tipo: "outros") }
  // Formato por partes, da Better BibTeX: family=Silva, given=Roberto, prefix=da
  if s.match(rx("^(?:family|given|prefix|suffix)\s*=")) != none {
    let p = (:)
    for m in s.matches(rx("([a-z-]+)\s*=\s*((?:\{(?:[^{}]|\{[^{}]*\})*\}|[^,{}])+)")) {
      p.insert(m.captures.first(), limpa(m.captures.last()))
    }
    let g(k) = p.at(k, default: "")
    let prefixo = if g("useprefix") == "true" or g("prefix") != lower(g("prefix")) { g("prefix") } else { lower(g("prefix")) }
    return _pessoa((prefixo, g("family"), g("suffix")).filter(x => x != "").join(" "), g("given"))
  }
  let entidade = s.starts-with("{") and s.ends-with("}")
  let s = limpa(s)
  if entidade { return (tipo: "entidade", nome: s) }
  if "," in s {
    let partes = s.split(",").map(p => p.trim())
    // "Silva, Júnior, João" -> SILVA JÚNIOR, João
    return if partes.len() > 2 { _pessoa(partes.first() + " " + partes.at(1), partes.slice(2).join(" ")) }
      else { _pessoa(partes.first(), partes.last()) }
  }
  let palavras = s.split(" ")
  if palavras.len() == 1 or lower(palavras.first()) in _instituicoes { return (tipo: "entidade", nome: s) }
  // "Brasil. Ministério da Saúde" e "Rio de Janeiro (Estado)" [F07]; "José A. Silva" e "Prof. Ana Silva" são pessoas
  let ponto = s.match(rx("(\p{L}{4,})\. \p{Lu}"))
  if "(" in s or ponto != none and lower(ponto.captures.first()) not in ("prof", "profa") { return (tipo: "entidade", nome: s) }
  // "PUC Minas" e "IBGE Educa" começam por sigla
  let (primeira, ..resto) = palavras
  if primeira.match(rx("^\p{Lu}{3,}$")) != none and resto.any(p => p != upper(p)) { return (tipo: "entidade", nome: s) }
  // "Minas Gerais" também chega aqui: não há como saber, e o quadro de pendências pede para conferir
  _pessoa(palavras.last(), palavras.slice(0, -1).join(" ")) + (duvida: true)
}

/// "Silva, Ana and {Ministério da Saúde} and others" -> lista de nomes, cada um com `tipo`
/// "pessoa" (`sobrenome`, `nome`), "entidade" (`nome`) ou "outros" (et al.). Com
/// `entidades: true`, nome sem vírgula é entidade: `Minas Gerais`, na lei.
#let nomes(s, entidades: false) = {
  let separa(s, re) = {
    let partes = ()
    let pendente = none
    for p in s.split(re) {
      let p = if pendente == none { p } else { pendente + " and " + p }
      // "and" dentro de chaves faz parte do nome
      if p.matches("{").len() > p.matches("}").len() { pendente = p } else { partes.push(p); pendente = none }
    }
    if pendente != none { partes.push(pendente) }
    partes
  }
  let partes = separa(s, rx("\s+and\s+"))
  // Quem escreve à mão costuma separar com ";", como na ABNT
  if partes.len() == 1 and ";" in s { partes = separa(s, rx("\s*;\s*")) }
  partes.map(p => p.trim()).filter(p => p != "").map(p => _nome(if entidades and p.match(rx("[,{=]")) == none { "{" + p + "}" } else { p }))
}

// ---------------------------------------------------------------------------
// Idioma e datas
// ---------------------------------------------------------------------------

#let _meses = (
  // NBR 6023, Anexo A [F20]
  pt: ("jan.", "fev.", "mar.", "abr.", "maio", "jun.", "jul.", "ago.", "set.", "out.", "nov.", "dez."),
  en: ("Jan.", "Feb.", "Mar.", "Apr.", "May", "June", "July", "Aug.", "Sept.", "Oct.", "Nov.", "Dec."),
  es: ("enero", "feb.", "marzo", "abr.", "mayo", "jun.", "jul.", "agosto", "sept.", "oct.", "nov.", "dic."),
  fr: ("janv.", "févr.", "mars", "avril", "mai", "juin", "juil.", "août", "sept.", "oct.", "nov.", "déc."),
  it: ("genn.", "febbr.", "mar.", "apr.", "magg.", "giugno", "luglio", "ag.", "sett.", "ott.", "nov.", "dic."),
  de: ("Jan.", "Feb.", "März", "Apr.", "Mai", "Juni", "Juli", "Aug.", "Sept.", "Okt.", "Nov.", "Dez."),
)
#let _estacoes = (
  pt: ("primavera", "verão", "outono", "inverno"),
  en: ("Spring", "Summer", "Autumn", "Winter"),
  es: ("primavera", "verano", "otoño", "invierno"),
  fr: ("printemps", "été", "automne", "hiver"),
  it: ("primavera", "estate", "autunno", "inverno"),
  de: ("Frühling", "Sommer", "Herbst", "Winter"),
)
// Mês escrito por extenso ou abreviado, em português ou inglês -> número
#let _nomes-de-mes = (
  ("jan",), ("feb", "fev"), ("mar",), ("apr", "abr"), ("may", "mai"), ("jun",), ("jul",),
  ("aug", "ago"), ("sep", "set"), ("oct", "out"), ("nov",), ("dec", "dez"),
)
#let _numero-do-mes(s) = {
  if s.match(rx("^\d{1,2}$")) != none { return int(s) }
  let i = _nomes-de-mes.position(n => n.any(x => lower(s).starts-with(x)))
  if i == none { none } else { i + 1 }
}

/// Idioma da obra ("pt", "en", "es", "fr", "it", "de"), a partir de `langid` ou `language`.
#let idioma(campos) = {
  let l = lower(limpa(campos.at("langid", default: campos.at("language", default: "pt"))))
  let grupos = (
    en: ("en", "american", "british", "canadian", "australian", "ingl", "usenglish", "ukenglish"),
    es: ("es", "spanish", "mexican", "español"),
    fr: ("fr", "french", "acadian"),
    it: ("it",),
    de: ("de", "german", "ngerman", "austrian", "naustrian", "alem"),
  )
  for (sigla, inicios) in grupos { if inicios.any(i => l.starts-with(i)) { return sigla } }
  "pt"
}

// "2010-04-20" -> (antes: "20 abr.", ano: "2010"); meses de 21 a 24 são estações
#let _iso(s, lingua) = {
  let (ano, ..resto) = s.split("-")
  let antes = if resto.len() == 0 { "" } else {
    let mes = int(resto.first())
    let nome = if mes in range(1, 13) { _meses.at(lingua).at(mes - 1) }
      else if mes in range(21, 25) { _estacoes.at(lingua).at(mes - 21) } else { "" }
    if resto.len() > 1 and nome != "" { str(int(resto.at(1))) + " " + nome } else { nome }
  }
  (antes: antes, ano: ano)
}

// Uma data escrita de qualquer jeito [F18, C12] -> (antes, ano). `antes` é o dia, o mês ou o período.
#let _le-data(s, lingua) = {
  // 2020-3-5 -> 2020-03-05
  let s = if s.match(rx("^\d{4}-[\d/-]+$")) == none { s } else { s.replace(rx("-(\d)\b"), m => "-0" + m.captures.first()) }
  let bate(re) = s.match(rx(re))
  let m = bate("^(\d{4}(?:-\d\d){0,2})(?:T.*)?$")
  if m != none { return _iso(m.captures.first(), lingua) }
  if bate("^\d{4}[?]$") != none { return (antes: "", ano: "[" + s + "]") }
  if bate("^\d{4}~$") != none { return (antes: "", ano: "[" + italico("ca.") + " " + s.slice(0, 4) + "]") }
  let m = bate("^(\d\d)(\d)?([Xu]{1,2})([?]?)$") // 197X, 19XX
  if m != none {
    let (seculo, decada, _, duvida) = m.captures
    return (antes: "", ano: "[" + seculo + (if decada == none { "--" } else { decada + "-" }) + duvida + "]")
  }
  // Publicação em curso: 1939- [F28]
  let m = bate("^(\d{4})\s*(?:/|/\.\.|-)$")
  if m != none { return (antes: "", ano: m.captures.first() + "- ") }
  let m = bate("^(\d{4}(?:-\d\d){0,2})/(\d{4}(?:-\d\d){0,2})$")
  if m != none {
    let (a, b) = m.captures
    let (ia, ib) = (_iso(a, lingua), _iso(b, lingua))
    if ia.antes == "" and ib.antes == "" { return (antes: "", ano: ia.ano + if ia.ano != ib.ano { "-" + ib.ano } else { "" }) }
    if ia.ano != ib.ano { return (antes: ia.antes + " " + ia.ano + "/" + ib.antes, ano: ib.ano) }
    // jan./abr. 2014 [F21]; nos dias do mesmo mês, 10-12 ago.
    let (da, db) = (ia.antes.split(" "), ib.antes.split(" "))
    let antes = if ia.antes == ib.antes { ia.antes } else if da.len() == 2 and da.last() == db.last() { da.first() + "-" + ib.antes } else { ia.antes + "/" + ib.antes }
    return (antes: antes, ano: ia.ano)
  }
  // 15/03/2020, 15-03-2020, 15.03.2020 e 03/2020, à brasileira
  let m = bate("^(\d{1,2})[/.-](?:(\d{1,2})[/.-])?(\d{4})$")
  if m != none {
    let (a, b, ano) = m.captures
    let (dia, mes) = if b == none { (none, int(a)) } else { (int(a), int(b)) }
    if mes in range(1, 13) {
      return (antes: (if dia == none { "" } else { str(dia) + " " }) + _meses.at(lingua).at(mes - 1), ano: ano)
    }
  }
  // O resto sai como foi escrito: [2025], c1993, [19--?], jul./ago. 2009
  let s = s.replace(rx("\bca\.? ?(\d)"), m => italico("ca.") + " " + m.captures.first())
  let m = s.match(rx("^(.*?)\s*(\[[^\]]*\]|c?\d{4}(?:-\d{4})?)$"))
  if m == none { (antes: "", ano: s) } else { (antes: m.captures.first(), ano: m.captures.last()) }
}

// `issue` que é fascículo, e não período: 3, 3/4, t. 64, pt. 1
#let re-fasciculo = rx("^(?:\d+(?:[/–-]\d+)*|(?:v|n|t|pt|ed|fasc)\. ?\d.*)$")

/// Data de publicação em duas partes, `antes` ("16 dez.") e `ano` ("2016"), ou `none`.
#let data-de(campos, lingua) = {
  // Sem chaves nem códigos, o valor já está limpo ("1960~" não pode perder o til)
  let g(k) = {
    let v = campos.at(k, default: "")
    if v.contains(rx("[{}\\\\]")) { limpa(v, tracos: false) } else { v.trim() }
  }
  let d = if g("date") != "" { _le-data(g("date"), lingua) }
    else if g("year") != "" {
      let d = _le-data(g("year"), lingua)
      let mes = g("month")
      if mes != "" and d.antes == "" {
        let n = if mes.match(rx("[/-]")) == none { _numero-do-mes(mes) }
        let mes = if n != none and n in range(1, 13) { _meses.at(lingua).at(n - 1) } else { mes }
        d.antes = (if g("day") != "" { g("day").trim("0", at: start) + " " } else { "" }) + mes
      }
      d
    } else if g("origdate") != "" { (antes: "", ano: "[" + _le-data(g("origdate"), lingua).ano.trim(rx("[\[\]]")) + "]") }
  // `issue` com texto é o período: Spring/Summer, jan./abr. (com número, é o fascículo)
  let periodo = g("issue")
  if d != none and periodo != "" and periodo.match(re-fasciculo) == none {
    d.antes = (periodo, d.antes).filter(x => x != "").join(" ")
  }
  if d != none and lower(d.ano).match(rx("^\[?s\.? ?d\.?\]?$")) != none { none } else { d }
}

/// Data solta (acesso, julgamento) por extenso curto: "1 ago. 2025".
#let data-curta(s, lingua: "pt") = {
  let d = _le-data(limpa(s, tracos: false), lingua)
  (d.antes, d.ano).filter(x => x != "").join(" ")
}
