// Catálogo dos modelos de referência do perfil PUC Minas
//
// Na raiz do abntyp:  typst compile --root . examples/puc-catalogo-referencias.typ
//
// Mostra cada modelo de `puc-modelos.bib` e, abaixo, a chamada no texto e a referência que ele
// gera. Serve para escolher o modelo e para conferir as referências com o guia da PUC.

#import "../src/perfis/puc.typ": *
#import "../src/perfis/bib.typ": indice, conteudo
#import "../src/perfis/referencias.typ": _montada, _obras

#let arquivo = read("puc-modelos.bib")
#let ind = indice((arquivo,))

// Separa o arquivo em seções ("% == Título"), explicações ("% ...") e entradas
#let partes = {
  let partes = ()
  let explicacao = ()
  let codigo = none
  let comecou = false
  for linha in arquivo.split("\n") {
    if codigo != none {
      codigo.push(linha)
      if linha == "}" {
        partes.push((tipo: "entrada", codigo: codigo.join("\n"), explicacao: explicacao.join(" ", default: "")))
        codigo = none
        explicacao = ()
      }
    } else if linha.starts-with("% == ") {
      comecou = true
      partes.push((tipo: "secao", texto: linha.slice(5)))
    } else if linha.starts-with("@") { codigo = (linha,) }
    else if comecou and linha.starts-with("% ") { explicacao.push(linha.slice(2)) }
    else if linha == "" and explicacao.len() > 0 {
      partes.push((tipo: "texto", texto: explicacao.join(" ")))
      explicacao = ()
    }
  }
  partes
}

#show: normas-abnt.with(quebra-capitulo: false)
#show: puc
#set page(margin: 2cm)
#set par(first-line-indent: 0pt, justify: false, leading: 0.5em, spacing: 0.9em)
#show raw: set text(size: 8.5pt)
#show heading: set block(above: 1.6em, below: 0.9em)

#align(center, text(size: 14pt, weight: "bold")[Modelos de referência: perfil PUC Minas])

Copie o modelo de `puc-modelos.bib` para o seu `.bib`, troque a chave e os dados e apague os campos que não tiver. O `@tipo` escolhe a forma da referência; negrito, itálico, maiúsculas e pontuação são automáticos. No texto, escreva `@chave` ou `@chave[p. 45]`.

#for p in partes {
  if p.tipo == "secao" { heading(level: 2, numbering: none, outlined: false, p.texto) }
  else if p.tipo == "texto" { p.texto }
  else {
    let chave = p.codigo.match(regex("^@\w+\{([^,]+),")).captures.first()
    let o = _obras(ind, (chave,)).at(chave)
    block(breakable: false, width: 100%, above: 1.1em, below: 1.1em, stroke: (left: 2pt + luma(200)), inset: (left: 8pt, y: 2pt), {
      if p.explicacao != "" { emph(p.explicacao); parbreak() }
      raw(p.codigo, lang: "bib", block: true)
      block(above: 0.7em, below: 0.4em, text(size: 9pt)[No texto: (#conteudo(o.nome + ", " + o.ano))])
      conteudo(_montada(o.registro))
    })
  }
}
