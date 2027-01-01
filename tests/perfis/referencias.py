"""Testes das citações e referências do perfil PUC Minas (lote 6 da matriz).

Rodam junto com os outros, em testar.py. Os nomes e as obras são inventados. A referência de
cada modelo de examples/puc-modelos.bib fica em modelos.esperado, no formato

    chave | referência, com **negrito** e _itálico_

Se um modelo mudar de propósito, confira a saída nova com o guia da PUC antes de trocar a linha.
"""
import json
import os
import re
import subprocess

import pdfplumber

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.dirname(os.path.dirname(AQUI))


def avalia(expr, **dados):
    """Valor de uma expressão do Typst, com as funções do perfil já importadas."""
    entradas = [x for k, v in dados.items() for x in ("--input", f"{k}={v}")]
    codigo = '{ import "/src/perfis/bib.typ": *; import "/src/perfis/referencias.typ": _para-teste, _faltas; ' + expr + " }"
    r = subprocess.run(["typst", "eval", "--root", RAIZ, *entradas, codigo], capture_output=True, text=True, timeout=120)
    assert r.returncode == 0, r.stderr[:1500]
    return json.loads(r.stdout)


def compila(fonte, tmp, nome, falha=False):
    destino = os.path.join(tmp, nome + ".pdf")
    fonte = '#import "/src/perfis/puc.typ": *\n' + fonte
    r = subprocess.run(["typst", "compile", "--root", RAIZ, "-", destino], input=fonte, capture_output=True, text=True, timeout=120)
    if falha:
        assert r.returncode != 0, "devia parar com erro"
        return r.stderr
    assert r.returncode == 0, r.stderr[:1500]
    assert "did not converge" not in r.stderr, r.stderr
    return destino


def texto(caminho):
    with pdfplumber.open(caminho) as pdf:
        return re.sub(r"\s+", " ", " ".join(p.extract_text() for p in pdf.pages))


def aspas(s):
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"') + '"'


def referencias(bib, *outros, complementos=False):
    args = ", ".join(aspas(b) for b in (bib, *outros))
    return {k: (r, falta) for k, r, falta in avalia(f"_para-teste({args}, complementos: {str(complementos).lower()})")}


def iguais(saiu, certo):
    ruins = [f"\n     {k}\n       saiu:     {saiu.get(k)}\n       esperado: {v}" for k, v in certo.items() if saiu.get(k) != v]
    assert not ruins, "".join(ruins)


# ---------------------------------------------------------------------------

def confere_arquivo(bib, esperado):
    saida = avalia(f'_para-teste(read("{bib}"))')
    saiu = {k: r for k, r, _ in saida}
    linhas = open(os.path.join(AQUI, esperado), encoding="utf-8").read().splitlines()
    certo = dict(re.split(r"\s+\|\s+", l, maxsplit=1) for l in linhas if l.strip())
    faz = [f"\n     confira com o guia e acrescente esta linha:\n       {k} | {r}" for k, r in saiu.items() if k not in certo]
    faz += [f"\n     apague a linha de {k}, que não está mais no .bib" for k in certo if k not in saiu]
    assert not faz, f"atualize tests/perfis/{esperado}:" + "".join(faz)
    iguais(saiu, certo)
    faltas = {k: f for k, _, f in saida if f}
    assert not faltas, faltas


def modelos(tmp):
    """F02 a F43: a referência de cada modelo do .bib, e nenhum com dado faltando."""
    confere_arquivo("/examples/puc-modelos.bib", "modelos.esperado")


def fontes_do_zotero(tmp):
    """Cada tipo de fonte do Zotero, exportado pela Better BibTeX com o roteiro da PUC."""
    confere_arquivo("/tests/perfis/zotero/exportado.bib", "zotero/fontes.esperado")


def leitura(tmp):
    """Acentos do LaTeX, nomes, @string, comentário, entrada sem fechar, repetida e site em BibTeX."""
    casos = {
        r"Jo{\~a}o \'Avila {\c{c}}{\~a}o": "João Ávila ção", r"Mart{\'\i}nez": "Martínez",
        r"R\$ 10 e 50\% \& mais": "R$ 10 e 50% & mais", r"25 $\times$ 20 e CO$_2$": "25 × 20 e CO2",
        r"O {IBGE} e ``isto''": "O IBGE e “isto”", "R$ 1 e R$ 2": "R$ 1 e R$ 2",
    }
    saiu = avalia("json(bytes(sys.inputs.x)).map(s => limpa(s))", x=json.dumps(list(casos)))
    iguais(dict(zip(casos, saiu)), casos)

    nomes = {
        "da Silva, Roberto": "Silva|Roberto da", "Del Porto, Ana": "Del Porto|Ana", "João Assaf Neto": "Assaf Neto|João",
        "SILVA, Ana": "Silva|Ana", "Ministério da Saúde": "Ministério da Saúde", "{Silva e Filhos}": "Silva e Filhos",
        "family=Silva, given=Roberto, prefix=da, useprefix=false": "Silva|Roberto da",
        "family=Porto, given=Ana, prefix=Del, useprefix=true": "Del Porto|Ana",
        "Um, A and Dois, B": "Um|A;Dois|B", "Um, A; Dois, B": "Um|A;Dois|B", "Um, A and others": "Um|A;outros",
    }
    saiu = avalia("json(bytes(sys.inputs.x)).map(s => nomes(s).map(n => if n.tipo == \"pessoa\" { n.sobrenome + \"|\" + n.nome } "
                  "else { n.at(\"nome\", default: \"outros\") }).join(\";\"))", x=json.dumps(list(nomes)))
    iguais(dict(zip(nomes, saiu)), nomes)

    r = referencias(r'''@string{ed = "Editora Azul"}
% comentário com "aspas" e {chaves
@comment{jabref-meta: databaseType:biblatex;}
@Book{um, title = "O {Título}", author={Silva, Ana}, publisher = ed # ", BH", address={BH}, year=2020, month = mar}
@misc{site, author={{Órgão}}, title={Página}, year={2020}, howpublished={\url{https://a.b/c\_d}}, note={Accessed: 2021-02-03}}
@book{um, title={Repetida}}
@book{torta, title={Sem fechar}, year={2019
@book{ok, title={Depois da torta}, address={BH}, publisher={X}, year={2018}}''')
    iguais({k: v[0] for k, v in r.items()}, {
        "um": "SILVA, Ana. **O Título**. BH: Editora Azul, BH, mar. 2020.",
        "site": "ÓRGÃO. **Página**. 2020. Disponível em: https://a.b/c_d. Acesso em: 3 fev. 2021.",
        "ok": "DEPOIS da torta. BH: X, 2018.",
    })
    assert "chave { sem fechar nesta entrada" in r["torta"][1], r["torta"]


def edicao_evento_e_grau(tmp):
    """F13, F30, F32: edição escrita de vários jeitos, ano no nome do evento, curso da tese e símbolos."""
    def parte(campo, casos, resto, tipo="book"):
        bib = "\n".join(f"@{tipo}{{k{i}, author={{Silva, Ana}}, title={{T}}, {campo}={{{v}}}, {resto}}}" for i, v in enumerate(casos))
        r = referencias(bib)
        iguais({v: r[f"k{i}"][0] for i, v in enumerate(casos)}, casos)

    livro = lambda e: f"SILVA, Ana. **T**. {e}BH: X, 2020."
    parte("edition", {
        "3ª": livro("3. ed. "), "2a ed.": livro("2. ed. "), "1ª edição": livro(""), "3ª edição revista": livro("3. ed. revista. "),
        "Edição do Kindle": livro("Edição do Kindle. "), "2nd edition": livro("2nd ed. "), "3. ed. rev. e aum.": livro("3. ed. rev. e aum. "),
    }, "location={BH}, publisher={X}, date={2020}")
    evento = lambda e: f"SILVA, Ana. T. _In_: {e}. **Anais** [...]. BH: X, 2020."
    parte("eventtitle", {
        "2019 IEEE Conference on X": evento("IEEE CONFERENCE ON X, 2019"), "ICML Workshop": evento("ICML WORKSHOP, 2020"),
        "XXXIV Congresso de X": evento("CONGRESSO DE X, 34., 2020"), "27th Conference on X": evento("CONFERENCE ON X, 27., 2020"),
    }, "booktitle={Anais}, location={BH}, publisher={X}, date={2020}", "inproceedings")
    tese = lambda g: f"SILVA, Ana. **T**. 2020. {g} – PUC, BH, 2020."
    parte("type", {
        "Dissertação em Letras": tese("Dissertação (Mestrado em Letras)"), "Tese em Letras": tese("Tese (Doutorado em Letras)"),
        "TCC em Direito": tese("Trabalho de Conclusão de Curso (Graduação em Direito)"), "Tese de doutorado em Letras": tese("Tese (Doutorado em Letras)"),
    }, "institution={PUC}, location={BH}, date={2020}", "thesis")
    titulos = {r"TGF-$\beta$ at $\geq$ 5": "TGF-β at ≥ 5", r"\textalpha{}-x": "α-x"}
    iguais(dict(zip(titulos, avalia("json(bytes(sys.inputs.x)).map(s => limpa(s))", x=json.dumps(list(titulos))))), titulos)


def bib_de_sites(tmp):
    """O que vem de sites e de quem digita à mão: marca BOM, intervalos, abreviaturas, notas e nomes."""
    r = referencias("\ufeff" + r'''@article{intervalo, title={T}, journaltitle={R}, volume={12--13}, number={3--4}, pages={p.45}, date={2020-3-5}}
@article{especial, title={T}, journaltitle={R}, number={Edição especial}, pages={pp. 1--9}, date={15-03-2020}}
@book{volumes, title={T}, volumes={4 v.}, location={B}, publisher={X}, date={2020}} @book{mesmalinha, title={Food \&amp; X}, location={B}, publisher={X}, date={2020}}
@inproceedings{google, title={P}, booktitle={Anais do Congresso de X}, organization={IEEE}, location={B}, date={2020}}
@inproceedings{acm, title={P}, booktitle={Anais do Congresso de X}, address={New York}, location={Honolulu}, publisher={ACM}, date={2020}}
@misc{quebrada, title={C}, date={2020}, note={Apresentado no Congresso,
   2020, Belém. Tema: livre}}
@misc{pontos, title={C}, date={2020}, note={Mimeografado.
Prompt: O que é}}
@book{doutor, author={{Escola Estadual Dr. Lucas Machado}}, title={T}, location={B}, publisher={X}, date={2020}}
@book{coord, editor={Silva, A}, editortype={coordenadora}, title={T}, location={B}, publisher={X}, date={2020}}
@book{nomes, author={Bento XVI, Papa and DA SILVA, Ana and SOUZA-LIMA, B}, title={T}, location={B}, publisher={X}, date={2020}}
@report{relatorio, author={{IPEA}}, title={T}, type={Texto para Discussão}, number={2345}, location={B}, publisher={X}, date={2020}}
@misc{pronta, referencia={ARQUIVO. Fundo X.}}
''')
    iguais({k: v[0] for k, v in r.items()}, {
        "intervalo": "T. **R**, v. 12-13, n. 3-4, p. 45, 5 mar. 2020.", "especial": "T. **R**, Edição especial, p. 1-9, 15 mar. 2020.",
        "volumes": "T. B: X, 2020. 4 v.", "mesmalinha": "FOOD & X. B: X, 2020.",
        "google": "P. _In_: CONGRESSO DE X, 2020. **Anais** [...]. B: IEEE, 2020.",
        "acm": "P. _In_: CONGRESSO DE X, 2020, Honolulu. **Anais** [...]. New York: ACM, 2020.",
        "quebrada": "C. 2020. Apresentado no Congresso, 2020, Belém. Tema: livre.", "pontos": "C. 2020. Mimeografado. Prompt: O que é.",
        "doutor": "ESCOLA ESTADUAL DR. LUCAS MACHADO. **T**. B: X, 2020.", "coord": "SILVA, A (coord.). **T**. B: X, 2020.",
        "nomes": "BENTO XVI, Papa; SILVA, Ana da; SOUZA-LIMA, B. **T**. B: X, 2020.",
        "relatorio": "IPEA. **T**. B: X, 2020. (Texto para Discussão, 2345).",
    })
    assert len(r["pronta"][1]) == 2, "texto pronto sem autor nem data precisa de aviso"
    bib = aspas("@book{papa, author={Bento XVI, Papa}, title={T}, date={2006}}\n@jurisdiction{dec, author={{Brasil}}, title={Apelação 1}, eventdate={2020-05-04}}")
    t = texto(compila(f"#show: normas-abnt\n#show: puc\n= Um\n@papa e @dec e #pag(<papa>, \"p. 45\")\n#referencias({bib})", tmp, "sites"))
    assert "(Bento XVI, 2006) e (Brasil, 2020) e Bento XVI (2006, p. 45)" in t, t
    assert "não entendi a chave" in compila(f"#show: normas-abnt\n#show: puc\n#referencias({aspas('@book{silva 2020, title={T}}')})", tmp, "espaco", falha=True)


def datas(tmp):
    """F18, F20, F21, C12: datas incertas, períodos e idioma dos meses."""
    casos = {
        "2010-04-20": "20 abr.|2010", "2009-07/2009-08": "jul./ago.|2009", "1926/1940": "|1926-1940", "1939/": "|1939- ",
        "2001?": "|[2001?]", "197X": "|[197-]", "19XX": "|[19--]", "[20--?]": "|[20--?]", "c1993": "|c1993",
        "15/03/2020": "15 mar.|2020", "1994-24": "inverno|1994", "jul./ago. 2009": "jul./ago.|2009",
    }
    saiu = avalia('json(bytes(sys.inputs.x)).map(s => { let d = data-de((date: s), "pt"); d.antes + "|" + d.ano })', x=json.dumps(list(casos)))
    iguais(dict(zip(casos, saiu)), casos)
    outros = avalia('(data-de((date: "2009-11"), "en"), data-de((year: "2009", month: "nov"), "es"), data-de((origdate: "2025"), "pt"), '
                    'data-de((date: "1985", issue: "Spring/Summer"), "en")).map(d => d.antes + "|" + d.ano)')
    assert outros == ["Nov.|2009", "nov.|2009", "|[2025]", "Spring/Summer|1985"], outros


def extra_e_dois_arquivos(tmp):
    """Linhas do campo Extra do Zotero e o segundo .bib, que completa sem trocar o tipo."""
    r = referencias('''@legislation{lei, author={{Brasil}}, title={Lei nº 1, de 2 de maio de 2000}, date={2000-05-03}, note={ementa: Dispõe sobre X
diário oficial: Diário Oficial da União
seção: 1
ano: 12
Tema: livre}}
@video{video, title={O vídeo}, publisher={Canal}, date={2020}, note={direção: Ana Silva
duração: 3:05}}
@book{livro, author={Silva, Ana}, title={Livro}, date={2010}}''',
                    '@complemento{livro, location={BH}, publisher={Azul}, year={[2011]}}\n@book{novo, title={Novo}, location={BH}, publisher={Azul}, date={2012}}')
    iguais({k: v[0] for k, v in r.items()}, {
        "lei": "BRASIL. Lei nº 1, de 2 de maio de 2000. Dispõe sobre X. **Diário Oficial da União**: seção 1, ano 12, 3 maio 2000. Tema: livre.",
        "video": "O VÍDEO. Direção: Ana Silva. [_S. l._]: Canal, 2020. 1 vídeo (3 min).",
        "livro": "SILVA, Ana. **Livro**. BH: Azul, [2011].",
        "novo": "NOVO. BH: Azul, 2012.",
    })


def zotero(tmp):
    """O .bib como o Zotero e a Better BibTeX gravam."""
    r = referencias(r'''
@legislation{lei, title = {Lei n{\textordmasculine} 1, de 2 de maio de 2000}, url = {https://x.br/lei}, abstract = {Dispõe sobre X.}, author = {{Brasil}}, urldate = {2024-01-02}, date = {2000-05-02}, langid = {brazilian}, keywords = {a}, file = {a:b}}
@movie{filme, title = {O filme}, publisher = {Produtora}, location = {Rio}, author = {Silva, Ana}, date = {2003}}
@video{filmebbt, title = {Outro filme}, publisher = {Produtora}, location = {Rio}, editor = {Silva, Ana}, editortype = {director}, date = {2003}, entrysubtype = {film}}
@online{noticia, title = {A notícia}, author = {Silva, Ana}, titleaddon = {Portal}, url = {https://x.br/n}, urldate = {2024-01-02}, date = {2023-04-06}, langid = {brazilian}}
@online{noticiabbt, title = {A notícia}, author = {Silva, Ana}, organization = {Portal}, url = {https://x.br/n}, urldate = {2024-01-02}, date = {2023-04-06}}
@thesis{tese, title = {A tese}, location = {BH}, author = {Silva, Ana}, institution = {PUC}, type = {phdthesis}, date = {2010}}
@thesis{dissertacao, title = {A dissertação}, location = {BH}, author = {Silva, Ana}, institution = {PUC}, type = {Mestrado em Letras}, date = {2011}}
@inproceedings{evento, title = {O trabalho}, author = {Silva, Ana}, booktitle = {Anais do {III} Congresso de Letras}, eventtitle = {{III} Congresso de Letras}, venue = {Belém}, location = {BH}, publisher = {Azul}, date = {2012}, pages = {1--9}}
@jurisdiction{decisao, title = {Apelação 1}, author = {{Brasil}}, institution = {Tribunal X}, eventdate = {2010-03-04}, location = {Brasília}, publisher = {TX}, date = {2010}}
@article{jornal, title = {A matéria}, author = {Silva, Ana}, journaltitle = {Jornal}, journalsubtitle = {Economia}, entrysubtype = {newspaper}, location = {BH}, pages = {B1}, date = {2020-08-01}}
@article{arxiv, title = {The paper}, author = {family=Silva, given=Roberto, prefix=da, useprefix=false}, journaltitle = {J}, volume = {1}, pages = {2}, date = {2020-04}, eprint = {2001.1}, eprinttype = {arxiv}, langid = {english}}
@software{programa, title = {Programa}, author = {{Empresa}}, version = {2}, publisher = {Empresa}, location = {BH}, date = {2020}}
@video{canal, title = {O vídeo}, author = {{Canal X}}, url = {https://x.br/v}, urldate = {2024-01-02}, date = {2021}, duracao = {PT00H02M57S}}
@unpublished{apostila, title = {Notas}, author = {Silva, Ana}, location = {BH}, date = {2015}, howpublished = {Apostila}}
@incollection{verbete, title = {Verbete}, booktitle = {Enciclopédia}, location = {BH}, publisher = {X}, date = {2020}, note = {Page Version ID: 666}}
@book{codigos, title = {Livro}, author = {Neto, José da Silva}, location = {BH}, publisher = {X}, date = {2020}, note = {OCLC: 839\\
Google-Books-ID: U4Nm\\
Prompt: Isto fica}}
@legislation{estado, title = {Lei 1}, ementa = {Dispõe}, author = {Minas Gerais}, location = {BH}, publisher = {ALMG}, date = {2020}}
@misc{sigla, title = {Guia}, author = {PUC Minas}, date = {2020}}
@book{inicial, title = {Livro}, author = {Filho, J. C.}, location = {BH}, publisher = {X}, date = {2020}}
''')
    iguais({k: v[0] for k, v in r.items()}, {
        "lei": "BRASIL. **Lei nº 1, de 2 de maio de 2000**. Dispõe sobre X. 2 maio 2000. Disponível em: https://x.br/lei. Acesso em: 2 jan. 2024.",
        "filme": "O FILME. Direção: Ana Silva. Rio: Produtora, 2003.",
        "filmebbt": "OUTRO filme. Direção: Ana Silva. Rio: Produtora, 2003.",
        "noticia": "SILVA, Ana. A notícia. **Portal**, 6 abr. 2023. Disponível em: https://x.br/n. Acesso em: 2 jan. 2024.",
        "noticiabbt": "SILVA, Ana. A notícia. **Portal**, 6 abr. 2023. Disponível em: https://x.br/n. Acesso em: 2 jan. 2024.",
        "tese": "SILVA, Ana. **A tese**. 2010. Tese (Doutorado) – PUC, BH, 2010.",
        "dissertacao": "SILVA, Ana. **A dissertação**. 2011. Dissertação (Mestrado em Letras) – PUC, BH, 2011.",
        "evento": "SILVA, Ana. O trabalho. _In_: CONGRESSO DE LETRAS, 3., 2012, Belém. **Anais** [...]. BH: Azul, 2012. p. 1-9.",
        "decisao": "BRASIL. Tribunal X. **Apelação 1**, julgado em 4 mar. 2010. Brasília: TX, 2010.",
        "jornal": "SILVA, Ana. A matéria. **Jornal**, BH, 1 ago. 2020. Economia, p. B1.",
        "arxiv": "SILVA, Roberto da. The paper. **J**, v. 1, p. 2, Apr. 2020. Disponível em: https://arxiv.org/abs/2001.1.",
        "programa": "EMPRESA. **Programa**. Versão 2. BH, 2020.",
        "canal": "O VÍDEO. Canal X. [_S. l.: s. n._], 2021. 1 vídeo (3 min). Disponível em: https://x.br/v. Acesso em: 2 jan. 2024.",
        "apostila": "SILVA, Ana. **Notas**. BH, 2015. Apostila.",
        "verbete": "VERBETE. _In_: ENCICLOPÉDIA. BH: X, 2020.",
        "codigos": "SILVA NETO, José da. **Livro**. BH: X, 2020. Prompt: Isto fica.",
        "estado": "MINAS GERAIS. **Lei 1**. Dispõe. BH: ALMG, 2020.",
        "sigla": "PUC MINAS. **Guia**. 2020.",
        "inicial": "FILHO, J. C. **Livro**. BH: X, 2020.",
    })
    assert "grau e curso" in " ".join(r["tese"][1]) and not r["dissertacao"][1], (r["tese"], r["dissertacao"])


OBRAS = '''
@book{dois, author={Dias, Ana and Silva, Beto}, title={Livro}, location={BH}, publisher={X}, date={2010}}
@book{tres, author={Alves, A. and Brito, B. and Castro, C. de}, title={Método}, location={BH}, publisher={X}, date={2007}}
@book{quatro, author={Teles, R. and Lima, D. and Melo, D. and Outro, F.}, title={Quatro}, location={BH}, publisher={X}, date={2008}}
@book{outros, author={Moura, L. and others}, title={Fatores}, location={BH}, publisher={X}, date={2018}}
@book{guia, author={{Brasil. Ministério da Saúde}}, title={Guia}, location={DF}, publisher={MS}, date={2011}}
@legislation{portaria, author={{Brasil. Ministério da Saúde}}, title={Portaria nº 1.459, de 2011. Institui X}, location={DF}, publisher={MS}, date={2011}}
@legislation{portaria2, author={{Brasil. Ministério da Saúde}}, title={Portaria nº 650, de 2011. Institui Y}, location={DF}, publisher={MS}, date={2011}}
@book{estado, author={{São Paulo (Estado). Secretaria do Meio Ambiente}}, title={Diretrizes}, location={SP}, publisher={SMA}, date={1993}}
@proceedings{congresso, eventtitle={Congresso Brasileiro de Letras, 13.}, venue={Salvador}, title={Anais}, location={RJ}, publisher={X}, date={2022}}
@article{duvidas, title={As dúvidas sobre o tema}, journaltitle={Jornal}, date={2022-02-03}, pages={1}}
@book{palavra, title={Efeitos}, location={BH}, publisher={X}, date={2020}}
@book{moreiraA, author={Moreira, Alice Maria}, title={Um}, location={BH}, publisher={X}, date={2005}}
@book{moreiraM, author={Moreira, Marta}, title={Dois}, location={BH}, publisher={X}, date={2005}}
@book{costaC, author={Costa, Caio}, title={Um}, location={BH}, publisher={X}, date={1965}}
@book{costaE, author={Costa, Celso}, title={Dois}, location={BH}, publisher={X}, date={1965}}
@book{d95, author={Duarte, C.}, title={C}, location={BH}, publisher={X}, date={1995}}
@book{d89, author={Duarte, C.}, title={A}, location={BH}, publisher={X}, date={1989}}
@book{d91, author={Duarte, C.}, title={B}, location={BH}, publisher={X}, date={1991}}
@book{incerta, author={{Indústria Exemplo Ltda}}, title={Quem somos}, location={BH}, publisher={X}, year={[20--?]}}
@book{prefixo, author={Del Porto, Massimo and others}, title={Revisão}, location={BH}, publisher={X}, date={2004}}
@book{ausente, author={Nunca, Citado}, title={Fora}, location={BH}, publisher={X}, date={2014}}
'''

AUTOR_DATA = [
    ("@dois", "(Dias; Silva, 2010)"), ("@dois[p. 5]", "(Dias; Silva, 2010, p. 5)"), ("#pag(<dois>)", "Dias e Silva (2010)"),  # C02
    ("#pag(<tres>, 50)", "Alves, Brito e Castro (2007, p. 50)"), ("@quatro", "(Teles et al., 2008)"), ("#pag(<outros>)", "Moura et al. (2018)"),  # C03
    ("@guia", "(Brasil, 2011a)"), ("@estado", "(São Paulo, 1993)"), ("@congresso", "(Congresso Brasileiro de Letras, 2022)"),  # C05, C06
    ("@duvidas", "(As dúvidas [...], 2022)"), ("@palavra[5 min 52 s]", "(Efeitos, 2020, 5 min 52 s)"),  # C07, C19
    ("@moreiraA", "(Moreira, A., 2005)"), ("#pag(<moreiraM>)", "M. Moreira (2005)"),  # C08, C09
    ("@costaC", "(Costa, Caio, 1965)"), ("#pag(<costaE>)", "Celso Costa (1965)"),
    ("@d95 @d89 @d91", "(Duarte, 1989, 1991, 1995)"), ("@portaria @portaria2 @guia", "(Brasil, 2011a, 2011b, 2011c)"),  # C10
    ("#citar-anos(<d95>, <d89>, frase: true)", "Duarte (1989, 1995)"), ("@d95[p. 1] @d89", "(Duarte, 1989; Duarte, 1995, p. 1)"),
    ("@d95 @dois @d89", "(Dias; Silva, 2010; Duarte, 1989, 1995)"), ("@dois @dois", "(Dias; Silva, 2010)"),  # C11
    ("#pag(<incerta>)", "Indústria Exemplo Ltda ([20--?])"), ("@prefixo", "(Del Porto et al., 2004)"),  # C12, C31
    ("#citacao-curta(<dois>, pagina: 5)[a “b” e \"c\" d]", "“a ‘b’ e ‘c’ d” (Dias; Silva, 2010, p. 5)"),  # C13
    ("#citar(<dois>, pagina: 5, tomo: 2)", "(Dias; Silva, 2010, t. 2, p. 5)"), ("#pag(<dois>, 5, volume: 3)", "Dias e Silva (2010, v. 3, p. 5)"),  # C18
    ("#citar(<dois>, pagina: 6, grifo: \"nosso\", traducao: \"nossa\")", "(Dias; Silva, 2010, p. 6, tradução nossa, grifo nosso)"),  # C20
    ("#apud(\"Freire\", 1994, <dois>, 25, pagina-original: 13)", "(Freire, 1994, p. 13 apud Dias; Silva, 2010, p. 25)"),  # C21
    ("#apud(\"Freire\", 1994, <dois>, 25, frase: true)", "Freire (1994 apud Dias; Silva, 2010, p. 25)"),
    ("#citar(autor: \"Entrevistado A\")", "(Entrevistado A)"), ("#citar(\"Souto\", 1916, pagina: 46)", "(Souto, 1916, p. 46)"),  # C22
    ("#pag(<dois>, 5, autor: \"Ana Dias\")", "Ana Dias (2010, p. 5)"),
]


def chamadas_autor_data(tmp):
    """C02 a C31: a chamada que sai de cada jeito de citar, e só as obras citadas na lista."""
    corpo = "\n\n".join(f"L{i:02d}: {escreve} FIM" for i, (escreve, _) in enumerate(AUTOR_DATA))
    destino = compila(f"#show: normas-abnt\n#show: puc\n#set page(width: 60cm)\n= Um\n{corpo}\n\n@dois[slide 5]\n\n"
                      f"#citacao-longa(<dois>, pagina: 1)[x #grifo-nosso[forte]]\n#referencias({aspas(OBRAS)})", tmp, "chamadas")
    t = texto(destino)
    saiu = {e: (re.search(rf"L{i:02d}: (.*?) FIM", t) or [None, None])[1] for i, (e, _) in enumerate(AUTOR_DATA)}
    iguais(saiu, dict(AUTOR_DATA))
    assert "NUNCA, Citado" not in t and "Pendências" not in t, "entrou o que não devia"
    with pdfplumber.open(destino) as pdf:
        letras = [c for p in pdf.pages for c in p.chars]
        palavras = [w for p in pdf.pages for w in p.extract_words(extra_attrs=["fontname"])]
        assert any(w["text"] == "slide" and "Italic" in w["fontname"] for w in palavras), "slide sem itálico (C28)"
        assert any(w["text"] == "forte" and "Bold" in w["fontname"] for w in palavras), "grifo sem negrito (C27)"
        assert letras and len([a for p in pdf.pages for a in p.annots]) > 40, "chamadas sem link para a lista"


def chamada_numerica(tmp):
    """C25: números na ordem do texto, sem contar o sumário, e lista na mesma ordem."""
    corpo = """#sumario()
= Seção que cita @guia
Texto @dois[p. 34]. Depois @d95 @tres. De novo @dois. #pag(<quatro>, 5) diz. #citacao-curta(<d89>, pagina: 41)[frase]. #apud("Freire", 1994, <dois>, 25).
"""
    for modo, certo in (("numerica", "Texto (2, p. 34). Depois (3, 4). De novo (2). Teles et al. (5, p. 5) diz. “frase” (6, p. 41). (Freire, 1994 apud 2, p. 25)."),
                        ("expoente", "Texto2, p. 34. Depois3, 4. De novo2. Teles et al.5, p. 5 diz. “frase”6, p. 41. (Freire, 1994 apud 2, p. 25).")):
        t = texto(compila(f'#show: normas-abnt\n#show: puc.with(chamada: "{modo}")\n{corpo}#referencias({aspas(OBRAS)})', tmp, modo))
        # O número em expoente fica em outra altura; compara sem os espaços
        sem = lambda s: re.sub(r"\s", "", s)
        assert sem(certo) in sem(t), t[:900]
        assert re.search(r"REFERÊNCIAS 1 ?BRASIL.*2 ?DIAS.*3 ?DUARTE.*4 ?ALVES.*5 ?TELES.*6 ?DUARTE", t), t[-900:]
    nota = compila(f'#show: normas-abnt\n#show: puc.with(chamada: "numerica")\n= Um\n@dois#footnote[a]\n#referencias({aspas(OBRAS)})', tmp, "nota")
    assert "não pode ser usado junto com notas" in texto(nota)
    assert "aceita" in compila('#show: normas-abnt\n#show: puc.with(chamada: "x")\n= Um', tmp, "modo", falha=True)


def pendencias(tmp):
    """Quadro do que falta no .bib: aparece só se faltar, e some com puc(pendencias: false)."""
    bib = aspas("@online{pagina, author={{Órgão}}, title={Página}, url={https://x.br}, date={2020}}\n@coisa{outra, title={Coisa}, date={2020}}")
    base = "#show: normas-abnt\n#show: puc.with(pendencias: %s)\n= Um\n@pagina @outra\n#referencias(" + bib + ")"
    t = texto(compila(base % "true", tmp, "pend1"))
    assert "pagina: data de acesso (urldate)" in t and "tipo @coisa sem modelo próprio" in t, t
    assert "Pendências" not in texto(compila(base % "false", tmp, "pend2"))


def lista(tmp):
    """F01, F02, F19, F25, F43: ordem, forma, obra sem data, complementos e referência à mão."""
    bib = '''@legislation{l2, author={{Brasil}}, title={Lei nº 12.384, de 1998. X}, location={DF}, publisher={PR}, date={1998}}
@legislation{l1, author={{Brasil}}, title={Lei nº 9.979, de 2000. X}, location={DF}, publisher={PR}, date={2000}}
@book{m, author={{Brasil. Ministério da Saúde}}, title={Guia}, location={DF}, publisher={MS}, date={1990}}
@book{n, author={Silva Neto, Ana}, title={A}, location={BH}, publisher={X}, date={1990}}
@book{s2, author={Silva, Zeca}, title={Zebra}, location={BH}, publisher={X}, date={1980}, isbn={978}, pagetotal={200}}
@book{s1, author={Silva, Zeca}, title={Abelha}, location={BH}, publisher={X}, date={2010}}
@book{a, author={Ávila, B.}, title={Longo título que serve para medir a entrelinha da lista de referências quando a obra passa de uma linha só}, location={BH}, publisher={X}}'''
    itens = "itens: ([ROCHA, Z. *Escrita à mão*. 2001.], [ABREU, A. *Outra*. 1999.])"
    destino = compila(f"#show: normas-abnt\n#show: puc.with(pendencias: false)\n= Um\nx\n#referencias({aspas(bib)}, completa: true, {itens})", tmp, "lista")
    t = texto(destino)
    ordem = [t.index(x) for x in ("ABREU, A.", "ÁVILA, B.", "Lei nº 9.979", "Lei nº 12.384", "BRASIL. Ministério", "ROCHA, Z.", "Abelha", "Zebra", "SILVA NETO")]
    assert ordem == sorted(ordem), t
    assert "BH: X, [s. d.]." in t and "ISBN" not in t and "200 p." not in t, t
    assert "SILVA, Zeca. **Zebra**. BH: X, 1980. 200 p. ISBN 978." == referencias(bib, complementos=True)["s2"][0]
    with pdfplumber.open(destino) as pdf:
        ls = pdf.pages[-1].extract_text_lines()
        i = next(k for k, l in enumerate(ls) if l["text"].startswith("ÁVILA"))
        passos = [ls[i + 1]["bottom"] - ls[i]["bottom"], ls[i + 2]["bottom"] - ls[i + 1]["bottom"]]
        assert abs(passos[0] - 13.8) < 0.3 and abs(passos[1] - 27.6) < 0.4, passos
        assert all(abs(l["x0"] * 2.54 / 72 - 3) < 0.05 for l in ls[i:i + 4]), "lista fora da margem"


def citacao_longa(tmp):
    """C14, C15, C26: 4 cm, tamanho 10, espaço simples, uma linha em branco antes e depois."""
    destino = compila(f'''#show: normas-abnt
#show: puc
= Um
#epigrafe-secao(<dois>, pagina: 9)[Epígrafe da seção]
Antes.
#citacao-longa(<tres>, pagina: 50)[#lorem(40)]
Depois.
#referencias({aspas(OBRAS)})''', tmp, "longa")
    with pdfplumber.open(destino) as pdf:
        ls = pdf.pages[0].extract_text_lines()
    acha = lambda s: next(k for k, l in enumerate(ls) if l["text"].startswith(s))
    a, d = acha("Antes."), acha("Depois.")
    meio = ls[a + 1:d]
    assert all(abs(l["x0"] * 2.54 / 72 - 7) < 0.05 and abs(l["chars"][0]["size"] - 10) < 0.1 for l in meio), "recuo ou tamanho"
    assert all(abs(y["bottom"] - x["bottom"] - 11.5) < 0.3 for x, y in zip(meio, meio[1:])), "entrelinha"
    assert all(38 < y < 43 for y in (meio[0]["bottom"] - ls[a]["bottom"], ls[d]["bottom"] - meio[-1]["bottom"])), "linha em branco"
    assert meio[-1]["text"].endswith("(Alves; Brito; Castro, 2007, p. 50)."), meio[-1]["text"]
    assert "Epígrafe da seção (Dias; Silva, 2010, p. 9)." in ls[acha("Epígrafe")]["text"]


def nos_documentos(tmp):
    """O .bib dado por parâmetro sai com a forma do perfil no TCC, no projeto e no artigo."""
    bib = aspas("@book{um, author={{Brasil. Ministério da Saúde}}, title={Guia: subtítulo}, date={2010}}")
    dois = f'({bib}, "@complemento{{um, location={{DF}}, publisher={{MS}}}}")'
    certo = "BRASIL. Ministério da Saúde. Guia: subtítulo. DF: MS, 2010."
    for nome, fonte in {
        "tcc": f"#show: normas-abnt.with(arquivo-bibliografia: {dois})\n#show: puc\n= Um\n@um",
        "projeto": f'#show: projeto-pesquisa.with(titulo: "T", arquivo-bibliografia: {dois})\n#show: puc.with(documento: "projeto")\n= Um\n@um',
        "artigo": f'#show: artigo.with(titulo: "T", arquivo-bibliografia: {dois})\n#show: puc.with(documento: "artigo")\n= Um\n@um',
    }.items():
        t = texto(compila(fonte, tmp, "doc_" + nome))
        assert certo in t and "(Brasil, 2010)" in t and "Pendências" not in t, f"{nome}: {t}"


def erros(tmp):
    """Caminho em texto e chave que não existe param a compilação, com aviso claro."""
    assert "use read(" in compila('#show: normas-abnt\n#show: puc\n= Um\n#referencias("a.bib")', tmp, "e1", falha=True)
    assert "does not exist" in compila(f"#show: normas-abnt\n#show: puc\n= Um\n@inexistente\n#referencias({aspas(OBRAS)})", tmp, "e2", falha=True)


TESTES = [
    modelos, fontes_do_zotero, leitura, edicao_evento_e_grau, bib_de_sites, datas, extra_e_dois_arquivos, zotero, chamadas_autor_data, chamada_numerica, pendencias, lista,
    citacao_longa, nos_documentos, erros,
]
