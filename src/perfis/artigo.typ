// Perfil PUC Minas: artigo científico (lote 4 da matriz).
//
// Mesmos nomes e parâmetros do abntyp. O cabeçalho é próprio; o resto do artigo segue as
// regras comuns do perfil, com título e ilustração à esquerda [G34].

#import "../core/setup.typ": with-abnt-setup, _vao
#import "../core/spacing.typ": abnt-leading
#import "referencias.typ": referencias
#import "../templates/article.typ" as _artigo
#import "comum.typ": aplica-perfil, _colunas, _documento, _enumeracao, _regras-citacoes, _regras-siglas
#import "elementos.typ": _titulo

// Título do resumo e nome das palavras-chave em cada idioma [A06]
#let _resumo-em = (
  "en": ("Abstract", "Keywords"),
  "es": ("Resumen", "Palabras clave"),
  "fr": ("Résumé", "Mots-clés"),
  "it": ("Riassunto", "Parole chiave"),
)

// Autor: texto, ou dicionário com o nome e o currículo da nota de rodapé
#let _nome(a) = if type(a) == dictionary { a.at("nome", default: a.at("name", default: none)) } else { a }
#let _curriculo(a) = if type(a) == dictionary {
  a.at("curriculo", default: a.at("afiliacao", default: a.at("affiliation", default: none)))
}

/// Artigo científico.
/// - titulo, subtitulo: saem na mesma linha, em negrito; o título em MAIÚSCULAS [A01]
/// - titulo-en, subtitulo-en: título em outro idioma, com o mesmo destaque [A02]; o subtítulo
///   também pode vir junto: `titulo-en: "Title: subtitle"`
/// - autores: `((nome: "Ana Souza", curriculo: [Doutora em ... E-mail: ...]), "Bruno Lima")`;
///   saem centralizados, um por linha, com o currículo em nota de rodapé [A03, A04]
/// - resumo, palavras-chave: de 100 a 250 palavras [A05] e de 3 a 5 palavras-chave
/// - resumo-en, palavras-chave-en: resumo em outro idioma, na mesma página
/// - outro-idioma: idioma do título e do resumo acima: "en" (padrão), "es", "fr" ou "it" [A06]
/// - submissao, aprovacao, doi: informados pela revista; deixe sem preencher ao escrever
///   [A07, A08]
/// - apendices, anexos, agradecimentos: também podem ser escritos no fim do texto; passe por
///   aqui se usar `arquivo-bibliografia`, para saírem depois das referências
/// - espacamento, fonte, colunas, arquivo-bibliografia, titulo-bibliografia, enumeracao e
///   reiniciar-notas: como no abntyp
///
/// O artigo não tem glossário, índice nem lista de siglas [A09, A10]: usá-los interrompe a
/// compilação com um aviso.
#let artigo(
  titulo: "", subtitulo: none, titulo-en: none, subtitulo-en: none, autores: (),
  resumo: none, palavras-chave: (), resumo-en: none, palavras-chave-en: (),
  outro-idioma: "en", submissao: none, aprovacao: none, doi: none,
  apendices: none, anexos: none, agradecimentos: none, glossario: none,
  espacamento: "simples", fonte: "Times New Roman", colunas: 1,
  arquivo-bibliografia: none, titulo-bibliografia: "REFERÊNCIAS", enumeracao: "abnt",
  reiniciar-notas: false,
  body,
) = {
  assert(espacamento in ("simples", "1,5"), message: "artigo(espacamento:) aceita \"simples\" ou \"1,5\"")
  assert(glossario == none, message: "artigo(): o artigo não tem glossário (matriz, A10)")
  assert(
    outro-idioma in _resumo-em,
    message: "artigo(outro-idioma:) aceita " + _resumo-em.keys().map(i => "\"" + i + "\"").join(", ", last: " ou "),
  )
  let autores = if type(autores) == array { autores } else { (autores,) }
  assert(autores.all(a => _nome(a) != none), message: "artigo(autores:): falta o `nome` de um autor")
  let k = if espacamento == "simples" { 1 } else { 1.5 }

  set document(title: titulo, author: autores.map(_nome).filter(n => type(n) == str))
  show: with-abnt-setup.with(
    fonte: fonte, level-1-pagebreak: false, enumeracao: enumeracao, fator-titulo: k,
    reiniciar-notas: reiniciar-notas,
  )
  set par(leading: abnt-leading(k), spacing: abnt-leading(k))
  // Número de página desde a primeira, no alto à direita, em 10, como no abntyp
  set page(
    header: context align(right, text(size: 10pt, str(counter(page).get().first()))),
    numbering: none,
  )
  _documento.update("artigo")
  _enumeracao.update(enumeracao)
  // As notas de rodapé só recebem as regras que valem desde o começo do documento. Sem estas duas
  // aqui, a citação na nota sairia sem forma, e a sigla, sem o nome completo
  show: _regras-citacoes
  show: _regras-siglas

  let perfil = aplica-perfil.with(documento: "artigo", enumeracao: enumeracao)

  {
    show: perfil
    let vao = _vao(k)
    let linha(corpo) = block(width: 100%, above: vao, below: vao, align(center, corpo))
    linha(_titulo(titulo, subtitulo))
    if titulo-en != none {
      let (t, s) = if subtitulo-en == none and type(titulo-en) == str and titulo-en.contains(": ") {
        let partes = titulo-en.split(": ")
        (partes.first(), partes.slice(1).join(": "))
      } else { (titulo-en, subtitulo-en) }
      linha(text(lang: outro-idioma, _titulo(t, s)))
    }
    if autores.len() > 0 {
      linha(autores.map(a => {
        _nome(a)
        if _curriculo(a) != none { footnote(numbering: "*", _curriculo(a)) }
      }).join(linebreak()))
      // As notas do texto começam em 1: as dos autores têm chamada própria
      counter(footnote).update(0)
    }
    if resumo != none { _artigo._bloco-resumo("RESUMO", resumo, "Palavras-chave", palavras-chave) }
    if resumo-en != none {
      let (rotulo, palavras) = _resumo-em.at(outro-idioma)
      _artigo._bloco-resumo(rotulo, resumo-en, palavras, palavras-chave-en, idioma: outro-idioma)
    }
    let revista = (
      if submissao != none [*Data de submissão:* #_artigo._data-artigo(submissao)],
      if aprovacao != none [*Data de aprovação:* #_artigo._data-artigo(aprovacao)],
      if doi != none [*DOI:* #doi],
    ).filter(l => l != none)
    if revista.len() > 0 {
      block(above: vao, below: vao, { set par(first-line-indent: 0pt); revista.join(linebreak()) })
    }
  }

  if colunas > 1 {
    _colunas.update(colunas)
    columns(colunas, body)
    _colunas.update(1)
  } else { body }

  // Pós-textuais, na ordem da NBR 6022: referências, apêndices, anexos e agradecimentos [A10, A12]
  show: perfil
  if arquivo-bibliografia != none { referencias(arquivo-bibliografia, titulo: titulo-bibliografia) }
  apendices
  anexos
  if agradecimentos != none { _artigo.agradecimentos-artigo(agradecimentos) }
}
