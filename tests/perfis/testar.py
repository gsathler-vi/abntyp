#!/usr/bin/env python3
"""Testes do perfil PUC Minas. Cada teste cita os IDs da matriz de decisões.

Uso, na raiz do abntyp:
    uv run --no-project --with pdfplumber python tests/perfis/testar.py
"""
import os
import re
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor

import pdfplumber

sys.dont_write_bytecode = True  # sem a pasta __pycache__, que o atualizar-abntyp.sh tomaria por mudança sua
import referencias

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.dirname(os.path.dirname(AQUI))
MARGEM = 3.0  # cm
IMPORTA = '#import "/src/perfis/puc.typ": *\n'


def cm(pt):
    return pt * 2.54 / 72


def perto(a, b, tol=0.05):
    return abs(a - b) <= tol


def compila(origem, destino):
    r = subprocess.run(["typst", "compile", "--root", RAIZ, origem, destino], capture_output=True, text=True)
    assert r.returncode == 0, f"não compilou {origem}:\n{r.stderr}"
    assert "did not converge" not in r.stderr, f"não estabilizou {origem}:\n{r.stderr}"


def linhas(pagina):
    """Linhas da página: texto, posição em cm, tamanho e fonte da primeira e da última palavra."""
    por_base = {}
    for p in pagina.extract_words(extra_attrs=["fontname", "size"]):
        por_base.setdefault(round(p["bottom"]), []).append(p)
    saida = []
    for _, ps in sorted(por_base.items()):
        ps.sort(key=lambda p: p["x0"])
        saida.append({
            "t": " ".join(p["text"] for p in ps),
            "x0": cm(ps[0]["x0"]), "x1": cm(ps[-1]["x1"]), "base": ps[0]["bottom"],
            "tam": ps[0]["size"], "fonte": ps[0]["fontname"], "fonte_fim": ps[-1]["fontname"], "ps": ps,
        })
    return saida


def acha(pdf, inicio, pagina=None):
    paginas = [pdf.pages[pagina]] if pagina is not None else pdf.pages
    for pg in paginas:
        for l in linhas(pg):
            if l["t"].startswith(inicio):
                return l
    raise AssertionError(f"linha não encontrada: {inicio!r}")


def estilo(fonte):
    f = fonte.lower()
    return ("bold" in f, "italic" in f)


def pagina_com(pdf, trecho):
    for i, pg in enumerate(pdf.pages):
        if trecho in (pg.extract_text() or ""):
            return i
    raise AssertionError(f"página não encontrada: {trecho!r}")


NIVEIS = [("PRIMÁRIA", (True, False)), ("Secundária", (True, False)), ("Terciária", (True, True)),
          ("Quaternária", (False, True)), ("Quinária", (False, False))]


def testa_secoes(pdf, artigo):
    """G09-G12: destaque dos títulos; G13: segunda linha sob o título."""
    i = pagina_com(pdf, "Texto da quinária")
    num = "1"
    for nome, esperado in NIVEIS:
        l = acha(pdf, f"{num} {nome}", i)
        assert estilo(l["fonte"]) == estilo(l["fonte_fim"]) == esperado, f"{nome}: {l['fonte']}"
        num += ".1"
    a, b = acha(pdf, "1.2 Secundária com", i), acha(pdf, "linha da página", i)
    assert perto(b["x0"], cm(a["ps"][1]["x0"])), "segunda linha do título fora do alinhamento"


def testa_sumario(pdf, artigo):
    """G28: destaque igual ao das seções; G29: espaço simples e linha em branco; G30: página regular."""
    if artigo:
        return
    i = pagina_com(pdf, "SUMÁRIO")
    num, entradas = "1", []
    for nome, esperado in NIVEIS:
        l = acha(pdf, f"{num} {nome}", i)
        assert estilo(l["fonte"]) == esperado, f"sumário, {nome}: {l['fonte']}"
        assert estilo(l["fonte_fim"]) == (False, False), f"sumário, página de {nome} com destaque"
        entradas.append(l)
        num += ".1"
    for a, b in zip(entradas, entradas[1:]):
        assert perto(b["base"] - a["base"], 13.8, 0.6), "sumário sem espaço simples"
    antes = acha(pdf, "uma linha da página", i)
    prim = acha(pdf, "2 ILUSTRAÇÕES", i)
    assert perto(prim["base"] - antes["base"], 27.6, 0.6), "falta a linha em branco antes da primária"
    ref = acha(pdf, "REFERÊNCIAS", i)
    assert perto(ref["x0"], cm(prim["ps"][1]["x0"])), "G31: pós-textual fora da coluna de títulos"


def testa_alineas(pdf, artigo):
    """G22-G24: letra a 0,63 e texto a 1,27 cm; travessão a 1,27 e texto a 1,9 cm."""
    i = pagina_com(pdf, "primeira alínea")
    for inicio, marca, texto in [("a) primeira", 0.635, 1.27), ("— subalínea com", 1.27, 1.905),
                                 ("— terceiro", 1.905, 2.54), ("— subalínea numerada", 1.27, 1.905),
                                 ("d) quarta", 0.635, 1.27)]:
        l = acha(pdf, inicio, i)
        assert perto(l["x0"] - MARGEM, marca), f"{inicio}: marcador a {l['x0'] - MARGEM:.2f} cm"
        assert perto(cm(l["ps"][1]["x0"]) - MARGEM, texto), f"{inicio}: texto fora do lugar"
    assert perto(acha(pdf, "alinhamento da segunda", i)["x0"] - MARGEM, 1.27)


def testa_titulos_ilustracao(pdf, artigo):
    """G33: centralizado; G34: à esquerda no artigo; G35: travessão longo."""
    for inicio in ("Figura 1 — Retângulo", "Tabela 1 — Curta", "Tabela 2 — Longa"):
        l = acha(pdf, inicio, pagina_com(pdf, "Figura 1 — Retângulo"))
        if artigo:
            assert perto(l["x0"], MARGEM), f"{inicio}: não está à esquerda"
        else:
            assert perto((l["x0"] + l["x1"]) / 2, 11.0), f"{inicio}: não está centralizado"


def testa_tabela_longa(pdf, artigo):
    """G45: título e cabeçalho em cada página, as três palavras no alto e o fecho só no fim."""
    ini = pagina_com(pdf, "(continua)")
    fim = pagina_com(pdf, "(conclusão)")
    assert fim > ini + 1, "o teste precisa de pelo menos três páginas"
    for i in range(ini, fim + 1):
        palavra = "(continua)" if i == ini else "(conclusão)" if i == fim else "(continuação)"
        texto = pdf.pages[i].extract_text()
        assert texto.count("Tabela 2 — Longa") == 1, f"p. {i + 1}: título repetido ou ausente"
        assert texto.count("Coluna A Coluna B") == 1, f"p. {i + 1}: sem cabeçalho"
        assert len(re.findall(r"\(contin|\(conclus", texto)) == 1 and palavra in texto, f"p. {i + 1}: falta {palavra}"
        t, p, c = acha(pdf, "Tabela 2", i), acha(pdf, palavra, i), acha(pdf, "Coluna A", i)
        assert t["base"] < p["base"] < c["base"], f"p. {i + 1}: ordem errada no alto da tabela"
        ultima = [l for l in linhas(pdf.pages[i]) if re.match(r"a\d+ b\d+$", l["t"])][-1]
        # Traços com a largura da tabela, abaixo da última linha
        tracos = [t for t in pdf.pages[i].lines + pdf.pages[i].rects
                  if t["width"] > 40 and t["top"] > ultima["base"] - 2]
        assert bool(tracos) == (i == fim), f"p. {i + 1}: traço de fecho no lugar errado"
    achados = re.findall(r"a(\d+) b\1\b", "\n".join(pg.extract_text() for pg in pdf.pages))
    assert achados == [str(n) for n in range(90)], "linhas da tabela perdidas ou repetidas"


def testa_tabela_curta(pdf, artigo):
    """G43: aceita traço vertical; tabela de uma página não recebe palavra."""
    pg = pdf.pages[pagina_com(pdf, "Tabela 1 — Curta") if artigo else pagina_com(pdf, "Alfa Beta")]
    verticais = [t for t in pg.lines + pg.rects + pg.curves if t["height"] > 10 and t["width"] < 2]
    assert verticais, "traço vertical da tabela não apareceu"


def testa_fonte_da_tabela(pdf, artigo):
    """G38: a fonte começa na margem esquerda da tabela."""
    pg = pdf.pages[pagina_com(pdf, "(conclusão)")]
    borda = min(t["x0"] for t in pg.lines + pg.rects if t["width"] > 40)
    fonte = [l for l in linhas(pg) if l["t"] == "Fonte: o autor"][0]
    assert perto(fonte["x0"], cm(borda)), f"fonte a {fonte['x0']:.2f} cm, tabela a {cm(borda):.2f} cm"
    assert perto(fonte["tam"], 10, 0.1)


def testa_equacoes(pdf, artigo):
    """G46: só a rotulada leva número, à direita; G47: na margem esquerda."""
    i = pagina_com(pdf, "Equações:")
    pgs = pdf.pages[i:pagina_com(pdf, "A Equação 1 e a Equação 2") + 1]
    nums = [w for pg in pgs for w in pg.extract_words() if re.fullmatch(r"\(\d\)", w["text"])]
    assert [w["text"] for w in nums] == ["(1)", "(2)"], [w["text"] for w in nums]
    assert all(perto(cm(w["x1"]), 19.0) for w in nums), "número da equação fora da margem direita"
    corpo = [c for pg in pgs for c in pg.chars if "Math" in c["fontname"]]
    assert perto(cm(min(c["x0"] for c in corpo)), MARGEM, 0.08), "equação fora da margem esquerda"
    acha(pdf, "A Equação 1 e a Equação 2")


def confere_espacos(pdf, passo):
    """G50: linha em branco antes e depois de cada elemento visual."""
    ls = [l for pg in pdf.pages for l in linhas(pg)]
    pos = {l["t"]: l["base"] for l in reversed(ls)}  # vale a primeira vez que a linha aparece
    altura = {l["t"]: l["tam"] for l in ls}

    def base(t):  # linha de base (o "bottom" do pdfplumber inclui a descendente da fonte)
        return pos[t] - 0.216 * altura[t]

    for a, b in [("antes da figura", "Figura 1 — F"), ("Fonte: f1", "entre figura e tabela"),
                 ("entre figura e tabela", "Tabela 1 — T"), ("Fonte: t1", "entre tabela e quadro"),
                 ("entre tabela e quadro", "Quadro 1 — Q"), ("Fonte: q1", "Gráfico 1 — G"),
                 ("Fonte: g1", "depois do gráfico"), ("antes da longa", "Tabela 2 — L")]:
        d = base(b) - base(a) + 0.7 * (12 - altura[b])  # o vão vai até o alto da linha de baixo
        assert perto(d, passo, 0.7), f"{a} -> {b}: {d:.1f} pt em vez de {passo}"
    eq = [c for pg in pdf.pages for c in pg.chars if "Math" in c["fontname"]]
    y = base("depois da equação") - (max(c["bottom"] for c in eq))
    assert y > passo * 0.5, f"equação colada no texto de baixo: {y:.1f} pt"
    assert base("antes da equação") + passo * 0.5 < min(c["bottom"] for c in eq), "equação colada no texto de cima"
    pagina_com(pdf, "(conclusão)")
    assert perto(base("depois da longa") - base("Fonte: l1"), passo, 0.7)
    return True


def testa_siglas(pdf, artigo):
    """G48: nome completo só na primeira vez; títulos com a sigla; lista automática."""
    corpo = re.sub(r"\s+", " ", " ".join(pg.extract_text() for pg in pdf.pages))
    assert "Texto da Associação Brasileira de Normas Técnicas (ABNT) e outra vez ABNT." in corpo
    assert "As organizações não governamentais (ONGs) e a ONG." in corpo
    assert "1 PRIMÁRIA COM ABNT" in corpo
    assert corpo.count("(ABNT)") == 1
    if not artigo:
        assert "Resumo com Sistema Único de Saúde (SUS) e de novo SUS." in corpo
        assert "O Sistema Único de Saúde (SUS)." in corpo, "a contagem deve recomeçar na Introdução"
        lista = pdf.pages[pagina_com(pdf, "LISTA DE ABREVIATURAS")].extract_text()
        assert re.search(r"ABNT Associação.*ONG organização.*SUS Sistema", lista, re.S), lista


# --- Casos avulsos -----------------------------------------------------------

ESPACOS = """= Um
#set par(first-line-indent: 0pt)
antes da figura
#container(titulo: "F", fonte: "f1")[#rect(width: 4cm, height: 1cm)]
entre figura e tabela
#container(titulo: "T", tipo: "tabela", fonte: "t1")[#tabela(columns: 1, [A], [B])]
entre tabela e quadro
#container(titulo: "Q", tipo: "quadro", fonte: "q1")[#quadro(columns: 5cm, [C])]
#container(titulo: "G", tipo: "grafico", suplemento: "Gráfico", fonte: "g1")[#rect(width: 4cm, height: 1cm)]
depois do gráfico

antes da equação
$ x $
depois da equação
#pagebreak()
antes da longa
#container(titulo: "L", tipo: "tabela", fonte: "l1")[#tabela(columns: 1, [Cab], ..range(60).map(i => [l#i]))]
depois da longa
"""

DADOS = """#show: dados.with(titulo: "Título", subtitulo: "sub do título", autor: %s, instituicao: "Universidade X",
  programa: "Programa Y", local: "Belo Horizonte", ano: 2026, natureza: "Tese da Universidade X", orientador: "Prof. Z"%s)
#show: normas-abnt
#show: puc
"""


def confere_capa(pdf, autores, centro=True):
    """T01-T06: destaques, ordem e título no meio da altura, com qualquer número de autores."""
    ls = linhas(pdf.pages[0])
    t = [l["t"] for l in ls]
    assert t[:2] == ["UNIVERSIDADE X", "Programa Y"] and t[-2:] == ["Belo Horizonte", "2026"], t
    assert t[2:2 + len(autores)] == autores, t
    tit = [l for l in ls if l["t"] == "TÍTULO: sub do título"][0]
    assert estilo(tit["fonte"]) == estilo(tit["fonte_fim"]) == (True, False)
    assert all(estilo(l["fonte"]) == (False, False) for l in ls if l is not tit), "só o título leva negrito"
    assert all(perto((l["x0"] + l["x1"]) / 2, 11.0) for l in ls), "capa fora do centro"
    meio = cm(tit["base"] - 6.5)  # meio da linha do título
    alvo = 3 + 24.7 / 2
    assert perto(meio, alvo, 0.15) if centro else meio > alvo, f"título a {meio:.2f} cm (centro: {alvo:.2f})"
    assert perto(cm(ls[-1]["base"]), 27.7, 0.2), "ano fora do pé da página"
    if len(autores) == 1:  # autor no meio do espaço entre a instituição e o título
        cima, baixo = ls[2]["base"] - ls[1]["base"], tit["base"] - ls[2]["base"]
        assert abs(cima - baixo) < 6, f"autor fora do meio: {cima:.0f} e {baixo:.0f} pt"
    return True


def confere_rosto(pdf):
    """T03-T05, T09 na folha de rosto; T04, T16-T18 na de aprovação."""
    r, a = linhas(pdf.pages[1]), linhas(pdf.pages[2])
    assert [l["t"] for l in r] == ["Nome Um", "Nome Dois", "TÍTULO: sub do título", "Tese da Universidade X",
                                   "Orientador: Prof. Z", "Belo Horizonte", "2026"], [l["t"] for l in r]
    assert perto(cm(r[0]["base"]), 3.35, 0.15), f"autor fora do alto da folha: {cm(r[0]['base']):.2f}"
    assert perto(r[3]["x0"], 11.0), "natureza sem o recuo de 8 cm"
    t = [l["t"] for l in a]
    assert "Prof. Dr. Fulano - PUC Minas (Orientador)" in t and "Texto pronto" in t, t
    assert not any("BANCA" in x or "Aprovada" in x for x in t), t
    assert t[-1] == "Belo Horizonte, 10 de março de 2026" and cm(a[-1]["base"]) > 27.3, t
    assert re.match(r"Belo Horizonte, _+ de _+ de _+$", linhas(pdf.pages[3])[-1]["t"]), linhas(pdf.pages[3])[-1]["t"]
    return True


def confere_errata(pdf):
    """T15: cabeçalho em negrito e células centralizadas em colunas iguais."""
    ls = {l["ps"][0]["text"]: l for l in linhas(pdf.pages[0])}
    for l, negrito in ((ls["Folha"], True), (ls["16"], False)):
        assert estilo(l["fonte"])[0] == negrito
    assert perto((ls["16"]["ps"][0]["x0"] + ls["16"]["ps"][0]["x1"]) / 2 * 2.54 / 72, 3 + 2, 0.06), "célula não centralizada"
    return True


def confere_listas(pdf):
    """T27: uma lista por tipo, sem repetir a de quadros."""
    t = [linhas(p)[0]["t"] for p in pdf.pages[:5]]
    assert t == ["LISTA DE FIGURAS", "LISTA DE GRÁFICOS", "LISTA DE QUADROS", "LISTA DE IMAGENS", "LISTA DE TABELAS"], t
    assert "Gráfico 1 —" in pdf.pages[1].extract_text()
    return True


def confere_glossario(pdf):
    """T34: espaço simples nos termos e uma linha em branco entre eles."""
    ls = linhas(pdf.pages[-1])
    i = [k for k, l in enumerate(ls) if l["t"].startswith("Abc:")][0]
    assert estilo(ls[i]["fonte"])[0] and perto(ls[i + 1]["base"] - ls[i]["base"], 13.8, 0.6)
    z = [l for l in ls if l["t"].startswith("Zeta:")][0]
    antes = ls[ls.index(z) - 1]
    assert perto(z["base"] - antes["base"], 27.6, 0.6), z["base"] - antes["base"]
    return True


def confere_indice(pdf, colunas):
    """T37-T42: título, página própria, sumário, hífen e cabeçalho repetido em toda quebra."""
    assert "ÍNDICE DE ASSUNTOS" in pdf.pages[0].extract_text(), "índice fora do sumário"
    pg = [i for i, p in enumerate(pdf.pages) if i and "ÍNDICE DE ASSUNTOS" in p.extract_text()][0]
    assert "Mulher" not in pdf.pages[pg - 1].extract_text(), "índice sem página própria"
    vistos = []
    for p in pdf.pages[pg:]:
        larg = (p.width - (3 + 2) * 72 / 2.54) / colunas
        for c in range(colunas):
            x = 3 * 72 / 2.54 + c * larg
            ls = [l["t"] for l in linhas(p.crop((x - 2, 75, min(x + larg, p.width), p.height)))]
            ls = [l for l in ls if "ÍNDICE" not in l and "ASSUNTOS" not in l]
            if ls and ls[0].startswith("sub"):
                raise AssertionError(f"coluna sem o cabeçalho repetido: {ls[:2]}")
            vistos += re.findall(r"^sub(\d+)", "\n".join(ls), re.M)
    assert vistos == [str(n) for n in range(100, 230)], "subcabeçalhos perdidos ou fora de ordem"
    assert any("Mulher, 2-4, 6" in p.extract_text() for p in pdf.pages[pg:])
    assert not any(l["t"] in ("G", "M") for p in pdf.pages[pg:] for l in linhas(p)), "letra separadora"
    return True


PROJETO = """#show: projeto-pesquisa.with(titulo: "Título", subtitulo: "sub do título", autor: ("Nome Um", "Nome Dois"),
  instituicao: "Universidade X", programa: "Programa Y", local: "Belo Horizonte", ano: 2026,
  tipo-projeto: "Projeto da Universidade X", orientador: "Prof. Z", coordenador: "Prof. W")
#show: puc.with(documento: "projeto")
"""


def confere_projeto(pdf):
    """P01, P02: capa e folha de rosto do trabalho acadêmico, sem repetir a instituição; P03: coordenador."""
    confere_capa(pdf, ["Nome Um", "Nome Dois"])
    t = [l["t"] for l in linhas(pdf.pages[1])]
    assert t == ["Nome Um", "Nome Dois", "TÍTULO: sub do título", "Projeto da Universidade X", "Orientador: Prof. Z",
                 "Coordenador: Prof. W", "Belo Horizonte", "2026"], t
    assert linhas(pdf.pages[2])[0]["t"] == "2", "a contagem começa na folha de rosto"
    return True


def confere_recursos(pdf):
    """P09-P11: formato do abntyp, sem título nem fonte, com valores em reais."""
    t = [l["t"] for l in linhas(pdf.pages[0])]
    assert t == ["1", "1 RECURSOS", "Descrição Valor (R$)", "Papel 200,00", "Programas 2.500,50", "Viagem 12.000,00",
                 "Total 14.700,50"], t
    return True


def confere_cronograma(pdf):
    """P12-P14: X em cada período, ano centralizado sobre os meses e letra 10."""
    ls = {l["ps"][0]["text"] if l["t"][0].isalpha() else l["t"]: l for l in linhas(pdf.pages[0])}
    anos = [l for l in ls.values() if "2026" in l["t"]][0]
    meses = [l for l in ls.values() if "Nov." in l["t"]][0]
    c = lambda w: (w["x0"] + w["x1"]) / 2
    m = {w["text"]: c(w) for w in meses["ps"]}
    a = {w["text"]: c(w) for w in anos["ps"]}
    assert abs(a["2026"] - (m["Nov."] + m["Dez."]) / 2) < 1.5 and abs(a["2027"] - m["Fev."]) < 1.5, "ano fora dos seus meses"
    x = [c(w) for w in ls["Escrita"]["ps"] if w["text"] == "X"]
    assert len(x) == 3 and all(abs(p - m[k]) < 1.5 for p, k in zip(x, ("Dez.", "Jan.", "Mar."))), "X no mês errado"
    assert perto(ls["Escrita"]["tam"], 10, 0.1) and perto(meses["tam"], 10, 0.1)
    return True


def confere_letra_10(pdf):
    """G41, P14: conteúdo de quadros e tabelas em 10; títulos em 12; tabela dividida também."""
    ls = [l for p in pdf.pages for l in linhas(p)]
    for t in ("CelQ", "CelT", "Cab", "l59"):
        assert perto([l for l in ls if l["t"] == t][0]["tam"], 10, 0.1), f"{t} fora do tamanho 10"
    titulos = [l for l in ls if re.match(r"(Quadro|Tabela) \d —", l["t"])]
    assert len(titulos) >= 4 and all(perto(l["tam"], 12, 0.1) for l in titulos), "título fora do tamanho 12"
    return True


TITULO_LARGO = """= Um
#let e(..a) = rect(width: 3cm, height: 1cm, ..a)
#container(titulo: "Um título maior do que a ilustração estreita", tipo: "quadro", fonte: "aqui")[#quadro(columns: 3cm, [Alfa])]
#container(titulo: "Outro título maior do que a ilustração", tipo: "mapa", fonte: "ali", nota: "obs")[#e()]
#grid(columns: (1fr, 1fr), container(titulo: "Lado um", fonte: "f1")[#e()], container(titulo: "Lado dois", fonte: "f2")[#e()])
"""


def confere_titulo_largo(pdf, artigo):
    """G33, G34, G38: título em uma linha, na largura do texto; fonte na margem da ilustração."""
    esq = MARGEM if artigo else 11 - 1.5
    q, m = acha(pdf, "Quadro 1 — Um título maior do que a ilustração estreita"), acha(pdf, "Mapa 1 — Outro título maior do que a ilustração")
    for l in (q, m):
        assert perto(l["x0"], MARGEM) if artigo else perto((l["x0"] + l["x1"]) / 2, 11.0), l["t"]
    for t in ("Fonte: aqui", "Fonte: ali", "Nota: obs"):
        assert perto(acha(pdf, t)["x0"], esq, 0.08), f"{t}: {acha(pdf, t)['x0']:.2f}"
    ps = {w["text"]: cm(w["x0"]) for w in pdf.pages[0].extract_words()}
    assert ps["f1"] < 11 < ps["f2"], "figuras lado a lado misturadas"
    return True


RELATORIO = """#show: relatorio.with(titulo: "Título", subtitulo: "sub do título", instituicao: "Universidade X", titulo-projeto: "Projeto P",
  endereco-instituicao: [Rua A, 1 \\ Cidade], local: "Belo Horizonte", ano: 2026, autores: ((nome: "Ana", qualificacao: "Doutora"), "Bia")%s)
#show: puc.with(documento: "relatorio")
"""
COMPLETO = ', numero-relatorio: 12, issn: "1234-5679", volume: 2, codigo-relatorio: "COD-1", classificacao: "Público"'


def meio_da_pagina(l):
    return perto(cm(l["base"] - 6.5), 3 + 24.7 / 2, 0.15)


def confere_capa_relatorio(pdf, completo):
    """R01-R04: blocos em 12 e separados; só o título em negrito e no meio; classificação simples; ano no pé."""
    ls = linhas(pdf.pages[0])
    meio = ["Relatório n. 12", "ISSN 1234-5679"] if completo else []
    fim = ["Público"] if completo else []
    assert [l["t"] for l in ls] == ["UNIVERSIDADE X", "Rua A, 1", "Cidade"] + meio + ["TÍTULO: sub do título"] + fim + ["2026"], [l["t"] for l in ls]
    for l in ls:
        titulo = l["t"].startswith("TÍTULO")
        assert estilo(l["fonte"]) == estilo(l["fonte_fim"]) == (titulo, False), l["t"]
        assert perto(l["tam"], 12, 0.1), f"{l['t']} em {l['tam']}"
        assert perto((l["x0"] + l["x1"]) / 2, 11.0), l["t"]
        assert not titulo or meio_da_pagina(l), "título fora do meio da página"
    assert ls[1]["base"] - ls[0]["base"] > 27, "endereço colado à instituição"
    assert not pdf.pages[0].rects and not pdf.pages[0].lines, "classificação com moldura"
    return True


def confere_rosto_relatorio(pdf, completo):
    """R05, R06: volume, código e classificação a 8 cm, só se informados; dos autores, só os nomes."""
    ls = linhas(pdf.pages[0])
    dados = ["Volume 2", "COD-1", "Público"] if completo else []
    assert [l["t"] for l in ls] == ["UNIVERSIDADE X", "Projeto P", "TÍTULO: sub do título"] + dados + \
        ["Ana", "Bia", "Belo Horizonte", "2026"], [l["t"] for l in ls]
    for l in ls:
        if l["t"] in dados:
            assert perto(l["x0"], 11.0) and perto(l["tam"], 12, 0.1), f"{l['t']} a {l['x0']:.2f} cm"
    return True


def confere_equipe(pdf):
    """R07: função em MAIÚSCULAS, centralizada, reunindo os nomes; o verso não entra na contagem."""
    ls = linhas(pdf.pages[1])
    assert [l["t"] for l in ls] == ["EQUIPE TÉCNICA", "COORDENADORA", "Ana", "Doutora", "BOLSISTAS", "Bia", "Mestre", "Caio", "Davi", "Ficha"], [l["t"] for l in ls]
    assert estilo(ls[0]["fonte"])[0] and not any(estilo(l["fonte"])[0] for l in ls[1:])
    assert all(perto((l["x0"] + l["x1"]) / 2, 11.0) for l in ls[:-1]), "equipe fora do centro"
    assert perto(cm(ls[0]["base"]), 3.35, 0.15), "título da equipe fora do alto da folha"
    assert linhas(pdf.pages[2])[0]["t"] == "2", "o verso não pode ser contado"
    return True


def confere_continuo(pdf):
    """R11: tudo seguido, menos o índice e o formulário; R12: "Seção"."""
    t = pdf.pages[0].extract_text()
    for x in ("1 UM", "2 DOIS", "Ver Seção 2.", "REFERÊNCIAS", "GLOSSÁRIO", "APÊNDICE A — X", "ANEXO A — Y"):
        assert x in t, f"{x!r} não está na primeira página:\n{t}"
    assert t.index("REFERÊNCIAS") < t.index("GLOSSÁRIO") < t.index("APÊNDICE")
    assert "ÍNDICE DE ASSUNTOS" in pdf.pages[1].extract_text() and "FORMULÁRIO" in pdf.pages[2].extract_text() and len(pdf.pages) == 3
    assert sum((p.extract_text() or "").count("REFERÊNCIAS") for p in pdf.pages) == 1, "referências repetidas"
    return True


def confere_formulario(pdf):
    """R09, R10: disposição do Anexo A, tudo em 10, com título e presença no sumário."""
    assert "FORMULÁRIO DE IDENTIFICAÇÃO" in pdf.pages[0].extract_text(), "fora do sumário"
    ls = linhas(pdf.pages[-1])
    ls = ls[[l["t"] for l in ls].index("FORMULÁRIO DE IDENTIFICAÇÃO") + 1:]
    assert ls[0]["t"] == "Dados do relatório técnico e/ou científico" and perto((ls[0]["x0"] + ls[0]["x1"]) / 2, 11.0)
    assert all(perto(p["size"], 10, 0.1) and not estilo(p["fontname"])[0] for l in ls for p in l["ps"]), "letra diferente de 10 regular"
    alto = [l for l in ls if l["t"].startswith("Título e subtítulo")][0]
    assert "Classificação de" in alto["t"] and perto(cm([p for p in alto["ps"] if p["text"] == "Classificação"][0]["x0"]), 15.2, 0.1)
    campos = " ".join(l["t"] for l in ls)
    for c in ("Tipo de relatório", "Autor(es)", "Instituição executora", "Resumo", "Edição Nº de páginas Nº do volume/parte Nº de classificação",
              "ISSN Tiragem Preço", "Distribuidor", "Observações/notas"):
        assert c in campos, f"falta {c}"
    return True


ARTIGO = """#show: artigo.with(titulo: "Título", subtitulo: "sub do título", titulo-en: "Title: sub title",
  autores: ((nome: "Ana", curriculo: [Doutora.]), (nome: "Bia", curriculo: [Mestre.]), "Caio"), resumo: [Da #sigla("ABNT") e da #sigla("ABNT").],
  palavras-chave: ("a", "b", "c"), resumo-en: [Text.], palavras-chave-en: ("d", "e", "f")%s)
#show: puc.with(documento: "artigo", siglas: ("ABNT": "Associação"))
"""


def confere_cabecalho_artigo(pdf):
    """A01-A04, A06: destaques, ordem e uma linha em branco entre os blocos; sigla explicada no resumo (G48)."""
    ls = linhas(pdf.pages[0])
    esperado = [("1", None), ("TÍTULO: sub do título", True), ("TITLE: sub title", True), ("Ana*", False), ("Bia†", False), ("Caio", False),
                ("RESUMO", True), ("Da Associação (ABNT) e da ABNT.", False), ("Palavras-chave: a; b; c.", None), ("ABSTRACT", True),
                ("Text.", False), ("Keywords: d; e; f.", None), ("1 UM", True), ("Texto1 da Associação (ABNT).", False), ("*Doutora.", None),
                ("†Mestre.", None), ("1Nota.", None)]
    t = [l["t"].replace(" *", "*").replace(" †", "†") for l in ls]
    # as chamadas sobrescritas podem sair em linha própria: junta à anterior
    junto = " ".join(t)
    pos = -1
    for x, _ in esperado[1:]:
        chave = x.rstrip("*†").lstrip("*†1") if x[0] in "*†1" or x[-1] in "*†" else x
        chave = {"Texto1 da Associação (ABNT).": "da Associação (ABNT)."}.get(x, chave).strip()
        novo = junto.find(chave, pos + 1)
        assert novo > pos, f"{x!r} ausente ou fora de ordem em {junto!r}"
        pos = novo
    por = {l["t"]: l for l in ls}
    for x in ("TÍTULO: sub do título", "TITLE: sub title", "RESUMO", "ABSTRACT"):
        l = por[x]
        assert estilo(l["fonte"]) == estilo(l["fonte_fim"]) == (True, False) and perto((l["x0"] + l["x1"]) / 2, 11.0), x
        assert perto(l["tam"], 12, 0.1), x
    assert perto((por["Caio"]["x0"] + por["Caio"]["x1"]) / 2, 11.0), "autor fora do centro"
    for a, b in (("TÍTULO: sub do título", "TITLE: sub title"), ("Caio", "RESUMO"), ("RESUMO", "Da Associação (ABNT) e da ABNT."),
                 ("Keywords: d; e; f.", "1 UM")):
        d = por[b]["base"] - por[a]["base"]
        assert perto(d, 27.6, 0.8), f"{a} -> {b}: {d:.1f} pt"
    assert "submissão" not in junto and "DOI" not in junto, "dados da revista não informados"
    return True


def confere_fim_do_artigo(pdf):
    """A10, A12: tudo seguido, na ordem; o que vem por parâmetro recebe as regras do perfil."""
    assert len(pdf.pages) == 1, f"{len(pdf.pages)} páginas"
    t = pdf.pages[0].extract_text()
    ordem = [t.index(x) for x in ("1 UM", "REFERÊNCIAS", "APÊNDICE A — X", "ANEXO A — Y", "AGRADECIMENTOS")]
    assert ordem == sorted(ordem), "pós-textuais fora de ordem"
    l = acha(pdf, "a) item")
    assert perto(l["x0"] - MARGEM, 0.635), "alínea do apêndice sem o recuo do perfil"
    assert estilo(acha(pdf, "Dentro")["fonte"]) == (True, False), "seção do anexo sem o destaque do perfil, ou com número"
    return True


def confere_duas_colunas(pdf):
    """A14: título e tabela ficam dentro da coluna."""
    meio = 11.0
    for x in ("Figura 1 — Fig", "Tabela 1 — Tab"):
        l = [w for w in pdf.pages[0].extract_words() if w["text"] == x.split()[0]][0]
        assert perto(cm(l["x0"]), MARGEM), x
    larg = max(cm(t["x1"]) for t in pdf.pages[0].lines + pdf.pages[0].rects if cm(t["x0"]) < meio)
    assert larg < meio, f"tabela passa da coluna: {larg:.2f} cm"
    return True


def confere_secao_de_apendice(pdf):
    """Seção de apêndice e de anexo sem número, no texto e no sumário."""
    for p in pdf.pages[0], pdf.pages[-2], pdf.pages[-1]:
        t = [l["t"] for l in linhas(p)]
        assert not any(re.match(r"[\d.]+ (Perguntas|Trecho)", x) for x in t), t
    for x in ("2.1 Parte", "Perguntas", "Trecho"):
        acha(pdf, x, 0)
    acha(pdf, "Ver Perguntas")
    return True


def confere_um_item_so(pdf):
    """Listas de um item, que no Typst chegam sem ser lista: cronograma, recursos, errata e banca."""
    t = [l["t"] for p in pdf.pages for l in linhas(p)]
    for x in ("Tema X", "Revisão X X", "Só X", "Papel 200,00", "16 10 a b", "Prof. Fulano"):
        assert x in t, f"falta {x!r} em {t}"
    return True


def contem(*trechos):
    def confere(pdf):
        t = re.sub(r"\s+", " ", " ".join(p.extract_text() for p in pdf.pages))
        for x in trechos:
            assert x in t, f"falta {x!r} em {t[:1500]}"
        return True
    return confere


def confere_lado_a_lado(pdf):
    """Com `stack` e dentro de outra ilustração, as duas cabem na página, na mesma altura."""
    for a, b in (("s1", "s2"), ("n1", "n2")):
        ps = {w["text"]: w for w in pdf.pages[0].extract_words() if w["text"] in (a, b)}
        assert perto(ps[a]["top"], ps[b]["top"], 1) and ps[a]["x1"] < ps[b]["x0"] < pdf.pages[0].width, ps
    return True


def confere_nota_em_titulo(pdf):
    """Nota em título: uma vez só, sem gastar número no sumário, na lista e na repetição do título."""
    t = " ".join(p.extract_text() for p in pdf.pages)
    assert [t.count(x) for x in ("NotaA", "NotaB", "NotaC", "NotaD")] == [1, 1, 1, 1], t[:800]
    assert re.search(r"1\s*NotaA.*2\s*NotaB.*3\s*NotaC.*4\s*NotaD", t, re.S), t[-800:]
    return True


def confere_colunas_longas(pdf):
    """G45 no artigo em colunas: uma sequência só, com o título em cada coluna."""
    t = [p.extract_text() for p in pdf.pages]
    juntos = " ".join(t)
    assert juntos.count("(continua)") == juntos.count("(conclusão)") == 1 and "(continuação)" in t[0], t[0][:300]
    assert t[0].count("Tabela 1 — Tab") == 2, "a segunda coluna ficou sem o título"
    return True


INDICE = """#show: normas-abnt
#show: puc
#sumario()
= Um
a #idx("Mulher") #for i in range(130) { idx("%s", subtermo: "sub" + str(100 + i)) }
#pagebreak()
b #idx("Mulher")
#pagebreak()
c #idx("Mulher")
#pagebreak()
d
#pagebreak()
e #idx("Mulher")
#indice-assuntos(colunas: %d)
"""

AVULSOS = {
    **{f"capa_{n}_autores": (DADOS % ("(" + ", ".join(f'"Nome {i}"' for i in range(n)) + ",)", "") + "#capa()\nx",
                             lambda pdf, n=n: confere_capa(pdf, [f"Nome {i}" for i in range(n)], n < 14)) for n in (1, 2, 4, 8, 14)},
    "capa_autor_em_texto": (DADOS % ('"Nome Só"', "") + "#capa()\nx", lambda pdf: confere_capa(pdf, ["Nome Só"])),
    "capa_com_volume": (DADOS % ('"Nome Só"', ", volume: 2") + "#capa()\nx", lambda pdf: "v. 2" in pdf.pages[0].extract_text()),
    "rosto_e_aprovacao": (DADOS % ('("Nome Um", "Nome Dois")', "") + """#capa()
#folha-rosto()
#folha-aprovacao(data: datetime(year: 2026, month: 3, day: 10), banca: (
  (titulacao: "Prof. Dr.", nome: "Fulano", instituicao: "PUC Minas", funcao: "Orientador"), "Texto pronto"))
#folha-aprovacao(banca: ("A",) * 6)
= Um
""", confere_rosto),
    "projeto_capa_e_rosto": (PROJETO + "#project-cover()\n#project-title-page()\n= Um\nx", confere_projeto),
    "projeto_capa_por_dados": (DADOS.replace("#show: normas-abnt", "#show: projeto-pesquisa") % ('"Nome Só"', "") + "#capa()\nx",
                               lambda pdf: confere_capa(pdf, ["Nome Só"]) and pdf.metadata.get("Title") == "Título"),
    "projeto_pos_textuais": (PROJETO.replace('coordenador: "Prof. W"', 'coordenador: "W", glossario: glossario-projeto(("Abc": "d")), indice: indice-assuntos()')
                             .replace('documento: "projeto"', 'documento: "projeto", siglas: ("X": "Xis")')
                             + '= Um\n#sigla("X")#idx("a")',
                             lambda pdf: "GLOSSÁRIO" in pdf.pages[1].extract_text() and "ÍNDICE DE ASSUNTOS" in pdf.pages[2].extract_text()),
    "recursos": ("""#show: normas-abnt
#show: puc.with(documento: "projeto")
#recursos(itens: (("Papel", 200), ("Programas", 2500.5), ("Viagem", 12000)))
""", confere_recursos),
    "cronograma_por_ano": ("""#show: normas-abnt
#show: puc.with(documento: "projeto")
#cronograma-simples(atividades: ("Leitura", "Escrita"), periodos: ("2026": ("Nov.", "Dez."), "2027": ("Jan.", "Fev.", "Mar.")),
  marcacoes: ((1, 2), (2, 3, 5)))
""", confere_cronograma),
    "moeda": ("""#show: normas-abnt
#show: puc
#moeda(1234567.5) | #moeda(0) | #moeda(999.999) | #moeda(-1200) | #moeda(100000) | #moeda(12.3, simbolo: true)
""", lambda pdf: "1.234.567,50 | 0,00 | 1.000,00 | -1.200,00 | 100.000,00 | R$ 12,30" in pdf.pages[0].extract_text().replace("\xa0", " ")),
    "letra_10": ("""#show: normas-abnt
#show: puc
= Um
#container(titulo: "Q", tipo: "quadro", fonte: "eu")[#quadro(columns: 5cm, [CelQ])]
#container(titulo: "T", tipo: "tabela", fonte: "eu")[#tabela(columns: 5cm, [CelC], [CelT])]
#container(titulo: "L", tipo: "tabela", fonte: "eu")[#tabela(columns: 5cm, [Cab], ..range(60).map(i => [l#i]))]
""", confere_letra_10),
    **{f"relatorio_capa_{'cheia' if c else 'minima'}": (RELATORIO % (COMPLETO if c else "") + "#report-cover()\n= Um\nx",
                                                       lambda pdf, c=c: confere_capa_relatorio(pdf, c)) for c in (True, False)},
    **{f"relatorio_rosto_{'cheio' if c else 'minimo'}": (RELATORIO % (COMPLETO if c else "") + "#report-title-page()\n= Um\nx",
                                                        lambda pdf, c=c: confere_rosto_relatorio(pdf, c)) for c in (True, False)},
    "relatorio_equipe": (RELATORIO % "" + """#report-title-page()
#report-title-page-verso(equipe-tecnica: ((funcao: "Coordenadora", nome: "Ana", titulacao: "Doutora"),
  (funcao: "Bolsistas", membros: ((nome: "Bia", titulacao: "Mestre"), "Caio")), (funcao: "Bolsistas", nome: "Davi")), dados-catalogacao: [Ficha])
= Um
x
""", confere_equipe),
    **{f"relatorio_continuo_{n}": (RELATORIO % ', arquivo-bibliografia: read("/tests/perfis/refs.bib")' + f"""= Um
#idx("a")Ver @dois. @teste
= Dois <dois>
{marca}#glossario(("A": "b"))
#apendice("A", "X")
#anexo("A", "Y")
#indice-assuntos()
#formulario-identificacao(titulo: "T")
""", confere_continuo) for n, marca in (("referencias", "#referencias-relatorio()\n"),)},
    "relatorio_referencias_no_fim": (RELATORIO % ', arquivo-bibliografia: read("/tests/perfis/refs.bib")' + "= Um\n@teste\n= Dois\nx",
                                     lambda pdf: len(pdf.pages) == 1 and pdf.pages[0].extract_text().count("REFERÊNCIAS") == 1),
    "relatorio_formulario": (RELATORIO % "" + "#sumario()\n= Um\nx\n#formulario-identificacao(titulo: \"T\", classificacao: \"Público\")", confere_formulario),
    **{f"titulo_em_12_{d}": (f"""#show: {m}
#show: puc.with(documento: "{d}")
= Um
#container(titulo: "Tit", fonte: "eu")[#rect()]
#container(titulo: "Tat", tipo: "tabela", fonte: "eu")[#tabela(columns: 5cm, [Cab], ..range(70).map(i => [l#i]))]
""", lambda pdf: {round(l["tam"]) for p in pdf.pages for l in linhas(p) if re.match(r"(Figura|Tabela) 1 —", l["t"])} == {12})
       for d, m in (("relatorio", 'relatorio.with(titulo: "R")'), ("artigo", 'artigo.with(titulo: "A", autores: ((name: "B"),))'))},
    "artigo_cabecalho": (ARTIGO % "" + "= Um\nTexto#footnote[Nota.] da #sigla(\"ABNT\").", confere_cabecalho_artigo),
    "artigo_em_espanhol": (ARTIGO % ', outro-idioma: "es"' + "= Um\nx",
                           lambda pdf: "RESUMEN" in pdf.pages[0].extract_text() and "Palabras clave: d; e; f." in pdf.pages[0].extract_text()),
    "artigo_dados_da_revista": (ARTIGO % ', submissao: "1 jan. 2026", aprovacao: datetime(year: 2026, month: 2, day: 2), doi: "10.1/x"' + "= Um\nx",
                                lambda pdf: all(x in pdf.pages[0].extract_text() for x in ("submissão: 1 jan. 2026.", "aprovação: 2 de fevereiro de 2026.", "DOI: 10.1/x"))),
    "artigo_minimo": ('#show: artigo.with(titulo: "Só título")\n#show: puc.with(documento: "artigo")\n= Um\nx',
                      lambda pdf: linhas(pdf.pages[0])[1]["t"] == "SÓ TÍTULO"),
    "artigo_fim": (ARTIGO % ', arquivo-bibliografia: read("/tests/perfis/refs.bib"), apendices: [#apendice("A", "X")\n+ item], anexos: [#anexo("A", "Y")\n== Dentro\nz], agradecimentos: [Grato.]'
                   + "= Um\n@teste", confere_fim_do_artigo),
    "artigo_duas_colunas": (ARTIGO % ", colunas: 2" + """= Um
#container(titulo: "Fig", fonte: "eu")[#rect(width: 100%, height: 1cm)]
#container(titulo: "Tab", tipo: "tabela", fonte: "eu")[#tabela(columns: (1fr, 1fr), [A], [B], [c], [d])]
#lorem(60)
""", confere_duas_colunas),
    "contagem": (DADOS % ('"A"', "") + "#capa()\n#folha-rosto()\n#folha-aprovacao(banca: ())\n= Um\nx",
                 lambda pdf: linhas(pdf.pages[3])[0]["t"] == "3"),
    "errata": ("""#show: normas-abnt
#show: puc
#errata(referencia: [Ref.], itens: ((folha: 16, linha: 10, errado: "a", correto: "b"),))
= Um
""", confere_errata),
    "listas_por_tipo": ("""#show: normas-abnt
#show: puc
#lista-ilustracoes()
#lista-quadros()
#lista-tabelas()
= Um
#let c(..a) = container(titulo: "T", fonte: "eu", ..a)[#rect(width: 5cm)]
#c()
#c(tipo: "grafico")
#c(tipo: "quadro")
#c(tipo: "imagem-puc", suplemento: "Imagem")
#c(tipo: "tabela")
""", confere_listas),
    "glossario": ("""#show: normas-abnt
#show: puc
= Um
x
#glossario(("Zeta": "fim.", "Abc": lorem(30)))
""", confere_glossario),
    "glossario_com_lista_e_formula": ("""#show: normas-abnt
#show: puc
= Um
#glossario(("Entropia": [dada por $ S = k $ em que k é constante.], "Fases": [são três:
- sólida
- líquida
]))
""", lambda pdf: all(x in pdf.pages[-1].extract_text() for x in ("𝑆", "sólida", "líquida", "em que"))),
    "secao_de_apendice": ("""#show: normas-abnt
#show: puc
#sumario()
= Um
Ver @sub.
= Dois
== Parte
x
#apendice("A", "Roteiro")
== Perguntas <sub>
x
#anexo("A", "Norma")
== Trecho
x
""", confere_secao_de_apendice),
    "um_item_so": ("""#show: normas-abnt
#show: puc.with(documento: "projeto")
#cronograma-simples(periodos: ("Ago.", "Set."), atividades: ("Tema", "Revisão"), marcacoes: ((1), (1, 2)))
#cronograma-simples(periodos: ("2026": ("Dez.")), atividades: ("Só"), marcacoes: ((1)))
#recursos(itens: (("Papel", 200)))
#errata(itens: ((folha: 16, linha: 10, errado: "a", correto: "b")))
#folha-aprovacao(titulo: "T", banca: ("Prof. Fulano"))
""", confere_um_item_so),
    "numeracao_propria": ("""#show: normas-abnt
#show: puc
= Um
#set enum(numbering: "1.")
+ primeiro item
""", contem("1. primeiro item")),
    "plurais": ("""#show: normas-abnt
#show: puc
#lista-ilustracoes()
= Um
#container(titulo: "P", tipo: "painel", fonte: "y")[#rect()]
#container(titulo: "I", tipo: "ilustração", fonte: "y")[#rect()]
""", contem("LISTA DE PAINÉIS", "LISTA DE ILUSTRAÇÕES")),
    "capa_no_relatorio": ("""#show: relatorio.with(titulo: "Rel", subtitulo: "", instituicao: "Inst", local: "BH", ano: 2020, autores: ("Ana", (nome: "Bia")))
#show: puc.with(documento: "relatorio")
#capa()
#folha-rosto(orientador: ("Um", "Dois"), coorientador: "Só")
= Um
""", contem("INST Ana Bia REL BH 2020", "Orientadores: Um e Dois", "Coorientador: Só")),
    "lado_a_lado": ("""#show: normas-abnt
#show: puc
= Um
#let c(t) = container(titulo: t, fonte: "x")[#rect(width: 3cm)]
#stack(dir: ltr, spacing: 1cm, c("s1"), c("s2"))
#container(titulo: "fora", fonte: "x")[#grid(columns: 2, c("n1"), c("n2"))]
""", confere_lado_a_lado),
    "sigla_em_nota_e_fonte": ("""#show: normas-abnt
#show: puc.with(siglas: ("SUS": "Sistema Único", "IBGE": "Instituto B"))
= Um
Nota#footnote[O #sigla("SUS").].
#container(titulo: "F", fonte: [#sigla("IBGE")])[#rect()]
#pagebreak()
Texto #sigla("SUS") e #sigla("IBGE").
#container(titulo: "G", fonte: [#sigla("IBGE"), 2])[#rect()]
""", contem("O Sistema Único (SUS).", "Fonte: Instituto B (IBGE)", "Texto Sistema Único (SUS) e Instituto B (IBGE).", "Fonte: IBGE, 2")),
    "nota_em_titulo": ("""#show: normas-abnt.with(quebra-capitulo: false)
#show: puc
#lista-tabelas()
#sumario()
= Um
Texto#footnote[NotaA].
== Com nota#footnote[NotaB]
#container(titulo: [Tab#footnote[NotaC]], tipo: "tabela", fonte: "f")[#tabela(columns: 1, [Cab], ..range(90).map(i => [l#i]))]
Fim#footnote[NotaD].
""", confere_nota_em_titulo),
    "colunas_longas": ("""#show: artigo.with(titulo: "T", colunas: 2)
#show: puc.with(documento: "artigo")
= Um
#container(titulo: "Tab", tipo: "tabela", fonte: "f")[#tabela(columns: 1, [Cab], ..range(150).map(i => [l#i]))]
""", confere_colunas_longas),
    # O termo longo vem antes ("Grande") ou depois ("Zulu") de outro, em uma e em duas colunas
    **{f"indice_{t}_{c}col": (INDICE % (t, c), lambda pdf, c=c: confere_indice(pdf, c)) for t in ("Grande", "Zulu") for c in (1, 2)},
    "titulo_no_pe": ("""#show: normas-abnt
#show: puc
= Um
#v(1fr)
#block(height: 21.9cm)[x]
== Sozinho não
#lorem(40)
""", lambda pdf: "Sozinho não" not in pdf.pages[0].extract_text() and "Lorem" in pdf.pages[1].extract_text()),
    "tabela_no_pe": ("""#show: normas-abnt
#show: puc
= Um
#block(height: 20.8cm)[x]
#container(titulo: "Tit", tipo: "tabela", fonte: "eu")[#tabela(columns: 1, [Cab], [um], [dois])]
""", lambda pdf: "Tit" not in pdf.pages[0].extract_text() and "contin" not in pdf.pages[1].extract_text()),
    **{f"longa_a_{h}cm": (f"""#show: normas-abnt
#show: puc
= Um
#block(height: {h}cm)[x]
#container(titulo: "Tit", tipo: "tabela", fonte: "eu")[#tabela(columns: 1, [Cab], ..range(70).map(i => [l#i]))]
""", lambda pdf: [w for p in pdf.pages for w in re.findall(r"\(\w+\)", p.extract_text())][0] == "(continua)"
        and all((" " + p.extract_text()).count("Tit") == p.extract_text().count("Cab") for p in pdf.pages)
        and "(conclusão)" in [p for p in pdf.pages if "Cab" in p.extract_text()][-1].extract_text()) for h in (5, 18, 19.5, 20, 20.5, 21, 21.5, 22)},
    "largura_e_quadro": ("""#show: normas-abnt
#show: puc
= Um
#container(titulo: "T", tipo: "tabela", fonte: "eu")[#tabela(columns: 2, [Alfa], [Beta])]
#block(height: 19.3cm)[x]
#container(titulo: "Q", tipo: "quadro", fonte: "eu")[#quadro(columns: 1, [um], [dois], [tres])]
""", lambda pdf: max(t["width"] for t in pdf.pages[0].lines + pdf.pages[0].rects) < 120
        and "Quadro" not in pdf.pages[0].extract_text() and "um\ndois\ntres" in pdf.pages[1].extract_text()),
    "tracos_proprios": ("""#show: normas-abnt
#show: puc
= Um
#container(titulo: "T", tipo: "tabela", fonte: "eu")[#tabela(columns: 1, table.hline(),
  table.header([Cab]), table.hline(), ..range(60).map(i => [l#i]), table.hline())]
""", lambda pdf: all("Cab" in p.extract_text() for p in pdf.pages[:2]) and "(conclusão)" in pdf.pages[1].extract_text()),
    "frente_verso": ("""#show: normas-abnt.with(frente-verso: true)
#show: puc
#sumario()
= Um
Texto.
= Dois
#container(titulo: "T", tipo: "tabela", fonte: "eu")[#tabela(columns: 1, [Cab], ..range(60).map(i => [l#i]))]
""", lambda pdf: "2 DOIS" in pdf.pages[4].extract_text()),
    "espacos": ("#show: normas-abnt\n#show: puc\n" + ESPACOS, lambda pdf: confere_espacos(pdf, 41.4)),
    "espacos_simples": ('#show: relatorio.with(titulo: "R", autores: ("A",))\n#show: puc.with(documento: "relatorio")\n' + ESPACOS,
                        lambda pdf: confere_espacos(pdf, 27.6)),
    "titulo_largo": ("#show: normas-abnt\n#show: puc\n" + TITULO_LARGO, lambda pdf: confere_titulo_largo(pdf, False)),
    "titulo_largo_artigo": ('#show: artigo.with(titulo: "A", autores: ((name: "B"),))\n#show: puc.with(documento: "artigo")\n' + TITULO_LARGO,
                            lambda pdf: confere_titulo_largo(pdf, True)),
    "todas_equacoes": ("""#show: normas-abnt
#show: puc.with(numerar-equacoes: "todas")
= Um
$ a $
$ b $
""", lambda pdf: "(2)" in pdf.pages[0].extract_text()),
    "projeto": ("""#show: projeto-pesquisa.with(titulo: "P", autor: "A")
#show: puc.with(documento: "projeto")
= Um
== Dois
Texto.
""", lambda pdf: any("1.1 Dois" in (p.extract_text() or "") for p in pdf.pages)),
    "relatorio": ("""#show: relatorio.with(titulo: "R", autores: ("A",))
#show: puc.with(documento: "relatorio")
= Um
== Dois
Texto.
""", lambda pdf: any("1.1 Dois" in (p.extract_text() or "") for p in pdf.pages)),
    "quadro_no_artigo": ("""#show: artigo.with(titulo: "A", autores: ((name: "B"),))
#show: puc.with(documento: "artigo")
= Um
#container(titulo: "Q", tipo: "quadro", fonte: "eu")[#quadro(columns: 2, [Alfa], [Beta])]
""", lambda pdf: perto(acha(pdf, "Quadro 1")["x0"], MARGEM) and perto(acha(pdf, "Fonte: eu")["x0"], MARGEM)),
}


def erro_de_sigla(tmp):
    """G48: sigla sem definição interrompe com mensagem clara."""
    f = os.path.join(AQUI, "_tmp_sigla.typ")
    try:
        open(f, "w").write(IMPORTA + '#show: normas-abnt\n#show: puc\n= Um\n#sigla("XYZ")\n')
        r = subprocess.run(["typst", "compile", "--root", RAIZ, f, os.path.join(tmp, "s.pdf")], capture_output=True, text=True)
        assert r.returncode != 0 and "falta o nome completo" in r.stderr, r.stderr
    finally:
        os.path.exists(f) and os.remove(f)


def erros_do_artigo(tmp):
    """A09, A10: lista de siglas, glossário e índice interrompem o artigo, com aviso."""
    for i, (trecho, param) in enumerate((("#lista-siglas()", ""), ("#glossario((\"a\": \"b\"))", ""), ("#idx(\"a\")#indice-assuntos()", ""),
                                         ("x", ", glossario: [x]"))):
        f = os.path.join(AQUI, f"_tmp_artigo{i}.typ")
        try:
            open(f, "w").write(IMPORTA + ARTIGO % param + "= Um\n" + trecho)
            r = subprocess.run(["typst", "compile", "--root", RAIZ, f, os.path.join(tmp, "a.pdf")], capture_output=True, text=True)
            assert r.returncode != 0 and "o artigo não tem" in r.stderr, f"{trecho} {param}: {r.stderr[:300]}"
        finally:
            os.path.exists(f) and os.remove(f)


def erro_de_total(tmp):
    """P10: valor em texto sem total não é somado em silêncio."""
    f = os.path.join(AQUI, "_tmp_total.typ")
    try:
        open(f, "w").write(IMPORTA + '#show: normas-abnt\n#show: puc\n#recursos(itens: (("A", 1), ("B", "a definir")))\n')
        r = subprocess.run(["typst", "compile", "--root", RAIZ, f, os.path.join(tmp, "t.pdf")], capture_output=True, text=True)
        assert r.returncode != 0 and "informe `total:`" in r.stderr, r.stderr
    finally:
        os.path.exists(f) and os.remove(f)


def erro_de_indice(tmp):
    """T37: só "ÍNDICE" interrompe, como no abntyp."""
    f = os.path.join(AQUI, "_tmp_indice.typ")
    try:
        open(f, "w").write(IMPORTA + '#show: normas-abnt\n#show: puc\n= Um\n#idx("A")\n#indice()\n')
        r = subprocess.run(["typst", "compile", "--root", RAIZ, f, os.path.join(tmp, "i.pdf")], capture_output=True, text=True)
        assert r.returncode != 0 and "função e/ou conteúdo" in r.stderr, r.stderr
    finally:
        os.path.exists(f) and os.remove(f)


def avulso(nome, tmp):
    fonte, confere = AVULSOS[nome]
    f = os.path.join(AQUI, f"_tmp_{nome}.typ")
    try:
        open(f, "w").write(IMPORTA + fonte)
        compila(f, os.path.join(tmp, nome + ".pdf"))
    finally:
        os.path.exists(f) and os.remove(f)
    with pdfplumber.open(os.path.join(tmp, nome + ".pdf")) as pdf:
        assert confere(pdf), "resultado diferente do esperado:\n" + "\n---\n".join(p.extract_text() or "" for p in pdf.pages)


def main():
    falhas = 0

    def roda(nome, f, *a):
        nonlocal falhas
        try:
            f(*a)
            print(f"  [OK] {nome}")
        except Exception as e:
            falhas += 1
            print(f"  [FALHA] {nome}: {type(e).__name__}: {e}")

    with tempfile.TemporaryDirectory() as tmp:
        for doc in ("geral", "artigo"):
            destino = os.path.join(tmp, doc + ".pdf")
            try:
                compila(os.path.join(AQUI, f"puc_{doc}.typ"), destino)
            except AssertionError as e:
                falhas += 1
                print(f"  [FALHA] {doc}: {e}")
                continue
            with pdfplumber.open(destino) as pdf:
                for nome, f in list(globals().items()):
                    if nome.startswith("testa_"):
                        roda(f"{doc}: {nome[6:]}", f, pdf, doc == "artigo")
        with ThreadPoolExecutor(4) as ex:
            list(ex.map(lambda n: roda(n, avulso, n, tmp), AVULSOS))
            list(ex.map(lambda f: roda("citações e referências: " + f.__name__.replace("_", " "), f, tmp), referencias.TESTES))
        roda("sigla sem definição", erro_de_sigla, tmp)
        roda("índice sem assunto", erro_de_indice, tmp)
        roda("recursos sem total", erro_de_total, tmp)
        roda("o que o artigo não tem", erros_do_artigo, tmp)
        for f in sorted(os.listdir(os.path.join(RAIZ, "examples"))):
            if f.startswith("puc-") and f.endswith(".typ"):
                roda("examples/" + f, compila, os.path.join(RAIZ, "examples", f), os.path.join(tmp, f + ".pdf"))
    print("\nTodos os testes do perfil passaram." if not falhas else f"\n{falhas} teste(s) do perfil falharam.")
    sys.exit(1 if falhas else 0)


if __name__ == "__main__":
    main()
