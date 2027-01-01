// Roteiro da PUC Minas para a Better BibTeX, extensão do Zotero (lote 6 da matriz)
//
// Onde usar: Zotero > Editar > Configurações > Better BibTeX > Export > postscript.
// Cole este arquivo inteiro. O passo a passo está em LEIA-ME.md.
//
// A Better BibTeX já grava quase tudo. Este roteiro acrescenta ao .bib os dados que a PUC pede e
// que ela deixa de fora: duração, direção, destinatário, data do julgamento, escala, e as linhas
// do campo "Extra". Também desfaz as Maiúsculas à Inglesa que ela põe nos títulos das fontes sem
// idioma preenchido. Não muda nada no Zotero, só no arquivo exportado.

if (Translator.BetterBibLaTeX) {
  const tipo = zotero.itemType
  const poe = (campo, valor) => {
    if (valor) tex.add({ name: campo, value: valor, titleCase: false, caseProtection: false })
  }

  // Títulos como foram digitados
  const digitados = {
    title: zotero.title,
    booktitle: zotero.publicationTitle,
    eventtitle: zotero.conferenceName || zotero.meetingName,
    series: zotero.series,
  }
  for (const [campo, valor] of Object.entries(digitados)) if (tex.has[campo]) poe(campo, valor)

  // Nomes de quem teve uma função: "Ana Silva, Bia Costa e Caio Dias"
  const quem = funcao => {
    const nomes = (zotero.creators || [])
      .filter(p => p.creatorType === funcao)
      .map(p => p.name || [p.firstName, p.lastName].filter(Boolean).join(' '))
    return nomes.length > 1 ? `${nomes.slice(0, -1).join(', ')} e ${nomes[nomes.length - 1]}` : nomes[0]
  }
  // O que sai depois do título: "Direção: Ana Silva. Produção: Bia Costa"
  const depoisDoTitulo = funcoes => {
    const partes = Object.entries(funcoes).map(([funcao, rotulo]) => quem(funcao) && rotulo + quem(funcao)).filter(Boolean)
    if (tex.has.titleaddon && partes.length) partes.push(zotero.extraFields?.tex?.titleaddon?.value)
    poe('titleaddon', partes.filter(Boolean).join('. '))
  }
  const autores = funcao => {
    tex.remove('author')
    tex.add({ name: 'author', value: (zotero.creators || []).filter(p => p.creatorType === funcao), enc: 'creators' })
  }
  // Funções que a extensão gravaria como organizador ou colaborador
  const semOutrasPessoas = () => {
    for (const campo of ['editor', 'editora', 'editorb', 'editorc', 'namea', 'nameb', 'namec']) {
      tex.remove(campo)
      tex.remove(`${campo}type`)
    }
  }
  const redeSocial = /^(instagram|facebook|twitter|tiktok|linkedin|threads|bluesky|mastodon|reddit|telegram)\b|^x($| \()/i
  // "DVD" -> "1 DVD"; "1 CD" e "Podcast" ficam
  const umaUnidade = meio => (/^(dvd|cd|blu-ray|vhs|lp|vinil|fita|disco)/i.test(meio || '') ? `1 ${meio}` : meio)
  // Lei ou processo: o número entra no nome, se já não estiver lá
  const comNumero = ligacao => {
    const numero = zotero.number
    const semPonto = s => String(s || '').replace(/\./g, '') // 8080 e 8.080 são o mesmo número
    if (numero && !semPonto(zotero.title).includes(semPonto(numero))) poe('title', [zotero.title, numero].filter(Boolean).join(ligacao))
    tex.remove('number')
  }

  switch (tipo) {
    case 'film':
    case 'videoRecording':
    case 'tvBroadcast':
      // Vídeo e filme entram pelo título (4.16). Fica como autor só o canal, que o perfil põe
      // depois do título
      semOutrasPessoas()
      autores('creator')
      depoisDoTitulo({
        director: 'Direção: ', producer: 'Produção: ', scriptwriter: 'Roteiro: ', castMember: 'Intérpretes: ',
        host: 'Apresentação: ', guest: 'Participação: ', narrator: 'Narração: ',
      })
      poe('howpublished', umaUnidade(zotero.medium))
      poe('duracao', zotero.runningTime)
      break

    case 'audioRecording':
    case 'podcast':
    case 'radioBroadcast':
      semOutrasPessoas()
      if (tipo === 'radioBroadcast') autores('creator')
      tex.remove('journaltitle')
      poe('booktitle', tipo === 'podcast' ? zotero.seriesTitle : zotero.publicationTitle)
      depoisDoTitulo({
        performer: 'Intérprete: ', composer: 'Compositor: ', wordsBy: 'Letra: ', director: 'Direção: ',
        producer: 'Produção: ', host: 'Apresentação: ', guest: 'Participação: ',
      })
      poe('howpublished', tipo === 'podcast' ? 'Podcast' : umaUnidade(zotero.medium))
      poe('duracao', zotero.runningTime)
      break

    case 'interview':
      // A extensão junta entrevistado e entrevistador como autores
      autores('interviewee')
      depoisDoTitulo({ interviewer: '[Entrevista cedida a] ' })
      break

    case 'letter':
    case 'email':
    case 'instantMessage':
      semOutrasPessoas()
      depoisDoTitulo({ recipient: 'Destinatário: ' })
      tex.remove('venue')
      poe('location', zotero.eventPlace)
      poe('howpublished', tipo === 'letter' ? (zotero.type || '1 carta') : '1 mensagem eletrônica')
      break

    case 'statute':
    case 'bill':
      // Projeto de lei entra pelo autor do projeto, e a editora é a Câmara ou o Senado (4.7)
      if (tipo === 'bill') {
        autores('sponsor')
        poe('publisher', zotero.authority)
      }
      comNumero(' nº ')
      poe('secao', zotero.section)
      poe('volume', zotero.codeNumber || zotero.codeVolume)
      break // a ementa vem do campo "Resumo"

    case 'case':
      comNumero(' ')
      poe('nameaddon', zotero.authority)
      tex.remove('institution')
      // O campo "Reporter" é a revista em que a decisão saiu, mas o Zotero em português o chama
      // de "Relator". Sem volume nem página, ou com "Min.", "Des." ou "Juiz", é a pessoa.
      if (zotero.reporter && (/^(min(istr[oa])?|des(embargadora?)?|ju[ií]za?|relatora?)(\W|$)/i.test(zotero.reporter) || !(zotero.volume || zotero.pages))) {
        tex.remove('journaltitle')
        poe(/^(ministra|desembargadora|ju[ií]za|relatora)/i.test(zotero.reporter) ? 'relatora' : 'relator', zotero.reporter.replace(/^relatora?:\s*/i, ''))
      }
      // No Zotero só há a data da decisão. A da publicação, se for outra, vai no Extra: "data: 2021"
      if (zotero.date) {
        tex.add({ name: 'eventdate', value: zotero.date, enc: 'date' })
        const ano = String(zotero.date).match(/\d{4}/)
        if (ano) tex.add({ name: 'date', value: ano[0], enc: 'date' })
      }
      break

    case 'artwork':
      poe('howpublished', [zotero.medium, zotero.artworkSize].filter(Boolean).join(', '))
      break

    case 'map':
      autores('cartographer')
      semOutrasPessoas()
      poe('howpublished', zotero.type || '1 mapa')
      poe('escala', zotero.scale)
      break

    case 'patent':
      if (quem('attorneyAgent')) poe('nameaddon', `Procurador: ${quem('attorneyAgent')}`)
      if (zotero.filingDate) tex.add({ name: 'eventdate', value: zotero.filingDate, enc: 'date' })
      break

    case 'standard':
      poe('publisher', zotero.publisher || zotero.authority)
      break

    case 'preprint':
      poe('organization', zotero.publisher) // arXiv, SciELO Preprints
      break

    case 'webpage':
    case 'forumPost':
    case 'blogPost':
      if (redeSocial.test(zotero.publicationTitle || '')) {
        // O nome da rede vai depois da data: "23 dez. 2020. Instagram" (4.14)
        for (const campo of ['organization', 'journaltitle', 'booktitle', 'titleaddon']) tex.remove(campo)
        // No Twitter, o Zotero junta nome e perfil: "PUC Minas [@pucminas]"
        const [autor] = zotero.creators || []
        const [, nome, perfil] = (autor?.name || '').match(/^(.+?) \[(@[^\]]+)\]$/) || []
        if (nome) tex.add({ name: 'author', value: [{ ...autor, name: nome }], enc: 'creators' })
        poe('howpublished', zotero.publicationTitle + (perfil ? `: ${perfil}` : ''))
      }
      else if (tipo === 'blogPost' && zotero.publicationTitle) { // "In:" e o nome do blog (4.14)
        tex.remove('organization')
        poe('booktitle', zotero.publicationTitle)
      }
      break
  }

  // Linhas do campo "Extra" que a extensão não reconhece: "ano: 131", "ementa: ...". O perfil
  // sabe ler cada uma. As suas anotações sobre a fonte, se exportadas, não podem ir para a referência.
  const nota = [zotero.extraFields?.tex?.note?.value, zotero.extra].filter(Boolean).join('\n')
  tex.remove('note')
  if (nota) tex.add({ name: 'note', value: nota, enc: 'extra' })

  // Caminhos dos anexos no seu computador e palavras-chave não servem à referência
  tex.remove('file')
  tex.remove('keywords')
}
