# Zotero com o perfil PUC Minas

Com a extensão Better BibTeX e o roteiro desta pasta, o Zotero mantém um arquivo `.bib` atualizado
sozinho, e o perfil tira dele as referências:

```
Zotero  →  zotero.bib  →  @silva2020 no texto  →  referência pronta no PDF
```

O roteiro acrescenta ao `.bib` dados que a PUC pede e que a extensão deixa de fora, como duração do
vídeo, destinatário da carta, data do julgamento e escala do mapa. Ele não altera as suas fontes.

Testado com o Zotero 10.0.10 e a Better BibTeX 9.0.81: as 40 fontes de teste saíram certas.

## Configurar uma vez

Os nomes estão em português e, entre parênteses, em inglês. A tela da Better BibTeX é quase toda em
inglês nos dois casos.

### 1. Chaves curtas, como `@silva2020`

1. Abra **Editar > Configurações** (*Edit > Settings*) e clique em **Better BibTeX**, à esquerda.
2. Em **Citation keys**, apague o que está em **Citation key formula** e cole:

   ```
   auth(15).len.lower + year | shorttitle(2,2).lower + year
   ```

   Sai `silva2020`, `brasil1990` ou, para fonte sem autor, `alcalinidade2023`.
3. As fontes que você já tinha continuam com a chave antiga. Para trocar, selecione todas, clique com
   o botão direito e escolha **Regenerate BibTeX key**. Não faça isso com um trabalho já em
   andamento: os `@chave` do texto deixariam de valer.

### 2. Roteiro da PUC

1. Na mesma tela, desça até **Export** e procure a caixa **postscript**.
2. Cole nela o conteúdo inteiro de [`roteiro-better-bibtex.js`](roteiro-better-bibtex.js).

### 3. Exportar a coleção do trabalho

1. Clique com o botão direito na coleção e escolha **Exportar...** (*Export…*).
2. Em **Formato** (*Format*), escolha **Better BibLaTeX**.
3. Marque **Manter atualizado** (*Keep updated*).
4. Salve como `zotero.bib` na pasta do trabalho.

Daí em diante, toda mudança na coleção chega ao arquivo em alguns segundos, com o Zotero aberto. Não
edite o `zotero.bib` à mão, porque a próxima atualização apaga o que você mudou. Correções vão no
próprio Zotero ou em um segundo arquivo:

```typst
#referencias(read("zotero.bib"), read("complementos.bib"))
```

## Onde preencher cada dado

O botão do Zotero no navegador preenche quase tudo. Confira estes casos:

| Fonte | Tipo no Zotero | O que conferir |
|---|---|---|
| Lei, decreto, portaria | Estatuto (*Statute*) | Autor em campo único: `Brasil`. Ementa no **Resumo** (*Abstract*). Diário oficial em **Código** (*Code*), com **Seção** (*Section*) e `ano 127` em **Número de código** (*Code Number*). No Extra: `local`, `editora`, `número` |
| Projeto de lei | Legislação (*Bill*) | Quem propôs em **Propositor** (*Sponsor*). Câmara ou Senado em **Corpo legislativo** (*Legislative Body*). No Extra: `local` |
| Decisão judicial | Caso (*Case*) | Tribunal em **Corte** (*Court*). Nome do relator em **Relator** (*Reporter*) ou no Extra. Se saiu em revista, a revista vai em **Relator**, com volume e página, e o relator no Extra. Também no Extra: `local`, `editora` |
| Trabalho em congresso | Conferência (*Conference Paper*) | **Nome da conferência** com o número: `III Congresso de Letras`. Cidade do evento em **Lugar de evento** (*Event Place*) |
| Tese, dissertação, TCC | Tese (*Thesis*) | Grau e curso em **Tipo** (*Type*): `Doutorado em Letras` |
| Vídeo do YouTube | Gravação de vídeo (*Video Recording*) | O canal já vem como autor e sai depois do título, como no guia. **Lugar** e **Estúdio** (*Studio*), se souber |
| Filme | Filme (*Film*) | Suporte em **Formato** (*Format*): `DVD` |
| Blog | Envio de blog (*Blog Post*) | No Extra: `autor do blog: Sobrenome, Nome` |
| Rede social | Página web (*Web Page*) | Nome da rede em **Título do site** (*Website Title*). Para identificar o perfil, no Extra: `suporte: Instagram: @perfil` |
| Norma técnica | Padrão (*Standard*) | **Número** (*Number*): `NBR 6023` |
| Jornal | Artigo de jornal (*Newspaper Article*) | Caderno em **Seção** (*Section*). No Extra: `ano`, `número` |
| Inteligência artificial | Programa (*Software*) | No Extra: `Inteligência Artificial. Prompt: texto do pedido` |

Governo, empresa e instituição ficam em campo único: use **Alternar para campo único** (*Switch to
Single Field*), ao lado do nome.

## O campo Extra

O que não tem campo próprio vai no **Extra**, uma linha para cada dado:

```
local: Brasília, DF
editora: Presidência da República
relatora: Min. Fulana de Tal
```

Nomes aceitos, com ou sem acento:

- **Publicação:** `autor`, `local`, `editora`, `data`, `ano`, `volume`, `tomo`, `número`, `página`,
  `edição`, `versão`, `coleção`, `subtítulo`, `caderno`, `seção`, `acesso`, `idioma`.
- **Lei e decisão:** `ementa`, `órgão`, `relator`, `relatora`, `julgamento`, `diário oficial`.
- **Evento:** `evento`, `cidade do evento`, `data do evento`.
- **Vídeo, som, imagem:** `duração`, `suporte`, `escala`.
- **Pessoas:** `direção`, `produção`, `roteiro`, `intérprete`, `compositor`, `narração`, `locução`,
  `destinatário`, `entrevistador`, `tradução`, `ilustrações`, `prefácio`, `orientador`, `procurador`,
  `autor do blog`, `autor da obra`.
- **`referência`:** o texto pronto, para uma fonte que não se encaixe em nenhum tipo.

Um texto sem nome na frente sai como nota, antes do endereço. Códigos que o Zotero grava sozinho,
como `OCLC` e `Page Version ID`, não saem.

## Conferir se funcionou

`tests/perfis/zotero/fontes.json` tem 40 fontes inventadas, uma para cada situação.

1. No Zotero, **Arquivo > Importar...** (*File > Import…*), opção **Um arquivo** (*A file*), e escolha
   `fontes.json`. As fontes entram em uma coleção nova, chamada `fontes`.
2. Exporte essa coleção como no passo 3, sem marcar **Manter atualizado**. O Zotero sugere a pasta do
   arquivo importado; escolha a do seu trabalho.
3. Compare as referências do arquivo com as de `tests/perfis/zotero/fontes.esperado`.
4. Apague a coleção com o botão direito, em **Delete Collection and Items…**. A opção que só apaga a
   coleção deixa as 40 fontes na biblioteca.

## Se algo sair errado

| O que aparece | O que fazer |
|---|---|
| Títulos Com Maiúsculas Em Cada Palavra | O roteiro não está na caixa **postscript** (passo 2), ou o arquivo foi exportado antes dele |
| Lei, site ou vídeo sai no formato errado | O formato escolhido na exportação foi "Better BibTeX". Tem de ser "Better BibLaTeX" |
| `@chave` não existe | A fonte não está na coleção exportada, ou o Zotero está fechado |
| Instituição invertida: `MINAS, PUC` | No Zotero, passe o nome para campo único |

Sem a extensão, o Zotero também exporta: escolha o formato **BibLaTeX**. O arquivo não se atualiza
sozinho, e os dados que faltarem vão no Extra.
