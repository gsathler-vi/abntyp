# ABNTyp com o perfil PUC Minas

Este repositório é um fork do **[ABNTyp](https://github.com/3sdras/abntyp)**, o pacote de [Typst](https://typst.app) criado por Esdras ([@3sdras](https://github.com/3sdras)) para formatar documentos acadêmicos conforme as normas da ABNT. O fork acrescenta um **perfil com as regras dos guias de normalização da PUC Minas**. Todo o resto é trabalho do projeto original, com [créditos](#créditos) no fim desta página.

> Projeto independente, sem vínculo com a PUC Minas nem com a ABNT. Confirme as exigências com a sua biblioteca antes de entregar o trabalho.

A documentação do pacote está no [README original](../README.md) e continua valendo. Aqui está só o que o perfil acrescenta ou muda.

## O que o perfil faz

- **Quatro documentos no formato da PUC:** trabalho acadêmico (TCC, dissertação, tese), projeto de pesquisa, relatório técnico e artigo científico. Livro, periódico, pôster e slides seguem como no original.
- **Referências montadas pelo `.bib`:** cada `@tipo` (`@book`, `@legislation`, `@video`...) gera a referência na forma do guia, e um quadro avisa quais dados faltam.
- **Citações:** autor-data ou numéricas, curtas, longas e de segunda mão, com `@chave` no texto.
- **Tarefas automáticas:** siglas explicadas na primeira vez, uma lista para cada tipo de ilustração, tabela que se divide entre páginas com "(continua)" e "(conclusão)", índice de assuntos.
- **Zotero:** roteiro para a extensão Better BibTeX, que mantém o `.bib` atualizado.

## Começar

Baixe o fork na pasta do seu trabalho:

```bash
git clone --branch personalizado https://github.com/gsathler-vi/abntyp.git
```

Crie o seu arquivo ao lado da pasta `abntyp/`:

```typst
#import "abntyp/src/perfis/puc.typ": *

#show: dados.with(
  titulo: "Título do trabalho",
  autor: "Nome do Autor",
  instituicao: "Pontifícia Universidade Católica de Minas Gerais",
  natureza: "Trabalho de conclusão de curso apresentado ao Curso de Exemplo",
  local: "Belo Horizonte",
  ano: 2026,
)
#show: normas-abnt
#show: puc.with(siglas: ("ABNT": "Associação Brasileira de Normas Técnicas"))

#capa()
#folha-rosto()
#sumario()

= Introdução

Este trabalho segue as normas da #sigla("ABNT") @silva2020[p. 45].

#referencias(read("referencias.bib"))
```

O caminho mais rápido é copiar um exemplo completo, que já traz as partes na ordem certa e lembretes nas linhas `ORIENTAÇÃO`. Copie junto o `abntyp/examples/puc-modelos.bib`, que traz as obras citadas nele, e na cópia ajuste só o `#import`, para `abntyp/src/perfis/puc.typ`. Depois troque as citações e o `.bib` pelos seus.

| Documento | Vem antes de `puc` | `puc.with(documento: ...)` | Exemplo |
|---|---|---|---|
| Trabalho acadêmico | `normas-abnt` | `"trabalho"` (padrão) | [puc-tcc-exemplo.typ](../examples/puc-tcc-exemplo.typ) |
| Projeto de pesquisa | `projeto-pesquisa` | `"projeto"` | [puc-projeto-exemplo.typ](../examples/puc-projeto-exemplo.typ) |
| Relatório técnico | `relatorio.with(...)` | `"relatorio"` | [puc-relatorio-exemplo.typ](../examples/puc-relatorio-exemplo.typ) |
| Artigo científico | `artigo.with(...)` | `"artigo"` | [puc-artigo-exemplo.typ](../examples/puc-artigo-exemplo.typ) |

`puc` vem sempre depois do modelo do documento. Testado com o Typst 0.15.1.

## Opções de `puc`

| Opção | Valores | O que faz |
|---|---|---|
| `documento` | `"trabalho"`, `"projeto"`, `"relatorio"`, `"artigo"` | Aplica as regras de cada documento |
| `siglas` | `("ABNT": "Associação...")` | Nomes completos usados por `#sigla()` e `#lista-siglas()` |
| `chamada` | `"autor-data"` (padrão), `"numerica"`, `"expoente"` | Sistema de citação |
| `pendencias` | `true` (padrão), `false` | Quadro com os dados que faltam nas referências. Use `false` na versão final |
| `numerar-equacoes` | `"rotuladas"` (padrão), `"todas"`, `"nenhuma"` | Quais equações recebem número |
| `enumeracao` | `"abnt"` (padrão), `"latex"` | Estilo das alíneas, como no original |

## Funções novas ou alteradas

A explicação completa de cada uma está nos comentários do código, em [`src/perfis/`](../src/perfis).

**Citar**

| Escreva | Sai |
|---|---|
| `@silva2020[p. 45]` | (Silva, 2020, p. 45) |
| `#pag(<silva2020>, 45)` | Silva (2020, p. 45) |
| `@silva2020 @lima2019` | (Lima, 2019; Silva, 2020) |
| `#apud("Freire", 1994, <silva2020>, 25)` | (Freire, 1994 *apud* Silva, 2020, p. 25) |
| `#citacao-curta(<silva2020>, pagina: 45)[texto]` | Citação entre aspas, com a chamada |
| `#citacao-longa(<silva2020>, pagina: 45)[texto]` | Citação recuada, com a chamada |
| `#epigrafe-secao(<silva2020>, pagina: 9)[texto]` | Epígrafe na abertura de uma seção |
| `#grifo-nosso[trecho]` e `grifo: "nosso"` | Destaque seu dentro de uma citação |

**Texto e ilustrações**

| Função | Para quê |
|---|---|
| `#sigla("ABNT")` | Nome completo na primeira vez, só a sigla depois. Plural com `plural: true` |
| `#lista-siglas()` | Lista montada com as siglas usadas no texto |
| `#lista-ilustracoes()` | Uma lista para cada tipo: figuras, gráficos, quadros, mapas... |
| `#container(tipo: "gráfico", titulo: ..., fonte: ...)[...]` | Ilustração com título e fonte. O nome vem do tipo |
| `#tabela(...)` | Tabela no padrão do IBGE. Se não couber na página, divide-se sozinha |
| `#indice-assuntos()` | Índice com os termos marcados por `#idx("termo")` |
| `#moeda(2500.5)` | 2.500,50. Com `simbolo: true`, R$ 2.500,50 |

**Partes do documento:** `capa`, `folha-rosto`, `folha-aprovacao`, `errata`, `glossario`, `sumario`, `recursos`, `cronograma-simples`, `report-cover`, `report-title-page`, `report-title-page-verso` e `formulario-identificacao` têm os nomes do original e a aparência da PUC.

## Referências

```typst
#referencias(read("zotero.bib"), read("complementos.bib"))   // o segundo é opcional
```

- **Só entra na lista o que foi citado.** Com `completa: true`, sai o `.bib` inteiro.
- **O segundo arquivo completa ou corrige o primeiro** pela mesma chave: `@complemento{silva2020, location = {Belo Horizonte}}`.
- **No projeto, no relatório e no artigo**, a opção `arquivo-bibliografia:` aceita um arquivo ou uma lista.
- **Modelos para copiar:** [puc-modelos.bib](../examples/puc-modelos.bib) tem 65 entradas comentadas, de livro a jurisprudência, podcast e inteligência artificial. Para ver o que cada uma gera, compile o catálogo:

  ```bash
  typst compile --root . examples/puc-catalogo-referencias.typ catalogo.pdf
  ```

- **Fonte que não se encaixa em nenhum tipo:** use `@misc` com `referencia = {texto pronto}`, mais `author` (ou `title`) e `date`, que servem à chamada no texto. Ela entra na ordem alfabética sozinha.
- **Zotero:** siga o [passo a passo](../src/perfis/zotero/LEIA-ME.md).

## O que o modelo não confere

O perfil cuida da forma, não do texto. Fica com você:

- resumo em um parágrafo, de 150 a 500 palavras (de 100 a 250 no artigo), e de 3 a 5 palavras-chave;
- toda seção com texto, sem um título logo abaixo do outro;
- endereço da internet só na lista de referências, nunca na fonte da ilustração;
- ficha catalográfica, que é feita pela biblioteca.

## Como o fork acompanha o original

| Branch | Conteúdo |
|---|---|
| `main` | Cópia fiel do ABNTyp. Nunca recebe mudança deste fork |
| `personalizado` | O ABNTyp mais o perfil da PUC |

O perfil fica em arquivos que não existem no original: `src/perfis/`, `examples/puc-*`, `tests/perfis/` e este README, em `.github/`. Assim, as novidades do ABNTyp entram sem conflito. A exceção é um ajuste em `src/elements/index.typ`, que faz o índice repetir o termo quando ele passa para a página seguinte.

Para trazer as novidades:

```bash
git remote add upstream https://github.com/3sdras/abntyp.git   # só na primeira vez
git switch personalizado
git fetch upstream
git fetch . upstream/main:main                                 # main só avança
git merge main
```

Depois rode os testes do ABNTyp e os do perfil, com o [uv](https://docs.astral.sh/uv/) instalado:

```bash
uv run --no-project --with pdfplumber python tests/run_tests.py
```

```bash
uv run --no-project --with pdfplumber python tests/perfis/testar.py
```

> **Cuidado com o botão "Sync fork" do GitHub.** Na branch `personalizado`, a opção "Discard commits" apaga o perfil.

## Créditos

**Projeto original**

- **[ABNTyp](https://github.com/3sdras/abntyp)**, de Esdras ([@3sdras](https://github.com/3sdras)): todo o pacote em que este perfil se apoia.
- **[abnTeX2](https://github.com/abntex/abntex2)**, de Lauro César Araujo e equipe, e o **abnTeX** original: base da estrutura e dos modelos do ABNTyp.
- **[csl-abnt](https://github.com/virgilinojuca/csl-abnt)**, de @virgilinojuca e @AAguiarCAM: estilo de referências usado pelo ABNTyp.
- **[Touying](https://github.com/touying-typ/touying)**, usado nos slides, e **[Typst](https://typst.app)**.

A lista completa, com todos os agradecimentos do autor, está em [CREDITS.md](../CREDITS.md).

**Perfil PUC Minas**

- **[biblatex-abnt](https://github.com/abntex/biblatex-abnt)**, de Daniel B. Marques e Lucas Sales: referência para os tipos e campos do `.bib` e para a conferência dos exemplos da norma.
- **[Better BibTeX](https://github.com/retorquere/zotero-better-bibtex)**, de Emiliano Heyns: extensão do Zotero para a qual o roteiro foi escrito.
- As regras vêm das normas da **ABNT** e dos guias de normalização da **PUC Minas**, que pertencem a essas instituições. Os documentos não estão neste repositório; consulte os originais.
- O código do perfil foi escrito com o [Claude Code](https://claude.com/claude-code), a partir das decisões de [@gsathler-vi](https://github.com/gsathler-vi) sobre cada regra.

## Licença

MIT, a mesma do ABNTyp. Veja [LICENSE](../LICENSE).

Problemas com o perfil da PUC são deste fork. Para questões do pacote original, use as [issues do ABNTyp](https://github.com/3sdras/abntyp/issues).
