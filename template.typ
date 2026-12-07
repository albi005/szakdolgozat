// BME VIK AUT BSc/MSc Thesis Typst Template
//
// Faithful Typst implementation of the official BME VIK Department of Automation
// and Applied Informatics (AUT) thesis template (Hungarian front/back matter
// with English body content):
//   - Official AUT Hungarian Word template & guide (DiplomatervSablon.docx,
//     https://www.aut.bme.hu/Pages/Gyik/Diploma)
//   - Official BME VIK LaTeX template (DiplomatervSablon_LaTeX_v1.1.2, Dec 2025)
//   - Official BME VIK Generative AI guidelines & declaration
//     (https://vik.bme.hu/hallgatoknak/altalanos/mi-hasznalat-ajanlasok)

#let body-fonts = (
  "Times New Roman",
  "TeX Gyre Termes",
  "Liberation Serif",
  "Libertinus Serif",
)

#let mono-fonts = (
  "Consolas",
  "Liberation Mono",
  "DejaVu Sans Mono",
)

#let _checkbox(checked: false) = box(
  width: 0.75em,
  height: 0.75em,
  baseline: 12%,
  stroke: 0.7pt + black,
  if checked {
    align(center + horizon, text(size: 0.7em, weight: "bold")[×])
  },
)

#let _ai-usage-types = (
  (key: "literature", label: [Irodalomkutatás]),
  (key: "code", label: [Programkód generálása]),
  (key: "ideas", label: [Új ötletek, megoldási javaslatok generálása]),
  (key: "outline", label: [Vázlat létrehozása (szövegstruktúra, vázlatpontok)]),
  (key: "text", label: [Szövegblokkok létrehozása]),
  (key: "images", label: [Képek generálása illusztrációs célból]),
  (key: "charts", label: [Adatvizualizáció, grafikonok generálása adatpontok alapján]),
  (key: "presentation", label: [Prezentáció készítése]),
  (key: "other", label: [Egyéb (nevezze meg)]),
)

#let _ai-declaration-section(ai-declaration) = {
  let used = ai-declaration.at("used", default: none)
  let raw-entries = ai-declaration.at("entries", default: (:))
  let entries = if type(raw-entries) == dictionary { raw-entries } else { (:) }
  let aggregated = ai-declaration.at("aggregated", default: [])
  let justification = ai-declaration.at("justification", default: [])

  set text(lang: "hu")
  set par(first-line-indent: 0pt, leading: 0.75em, spacing: 0.9em)

  block(above: 0pt, below: 12pt, sticky: true)[
    #text(size: 14pt, weight: "bold")[
      Nyilatkozat generatív mesterséges intelligencia alkalmazásáról#footnote[https://vik.bme.hu/hallgatoknak/altalanos/mi-hasznalat-ajanlasok]
    ]
  ]

  block(above: 0pt, below: 8pt)[
    #_checkbox(checked: used == false) #h(0.4em) *Nem használtam* semmilyen generatív MI segédeszközt.
  ]

  block(above: 0pt, below: 12pt)[
    #_checkbox(checked: used == true) #h(0.4em) *Használtam* generatív MI segédeszközt. Az MI-vel generált tartalmakat ellenőriztem, a generált kimenetek valóságtartalmáról meggyőződtem, az alábbi táblázatban megfelelően jelöltem minden használatot.
  ]

  let rows = ()
  for item in _ai-usage-types {
    let data = entries.at(item.key, default: (:))
    let tools = data.at("tools", default: [])
    let sections = data.at("sections", default: [])
    let proportion = data.at("proportion", default: [])
    let prompt = data.at("prompt", default: [])

    rows.push(table.cell(align: left + horizon)[#item.label])
    rows.push(table.cell(align: left + horizon)[#tools])
    rows.push(table.cell(align: left + horizon)[#sections])
    rows.push(table.cell(align: center + horizon)[#proportion])

    rows.push(table.cell(align: left + horizon)[*Prompt lényegi része*])
    rows.push(table.cell(colspan: 3, align: left + horizon)[#if prompt == [] { v(1.6em) } else { prompt }])
    rows.push(table.hline(stroke: 1.1pt + black))
  }

  block(width: 100%)[
    #set text(size: 9.5pt)
    #set par(leading: 0.55em, justify: false, first-line-indent: 0pt)
    #table(
      columns: (28%, 24%, 25%, 23%),
      inset: (x: 5pt, y: 5pt),
      stroke: 0.5pt + black,
      table.header(
        table.cell(align: center + horizon)[*Felhasználási módok*],
        table.cell(align: center + horizon)[*Generatív MI eszköz(ök) neve*],
        table.cell(align: center + horizon)[*Érintett részek* \ (fejezet, oldalszám, hivatkozás)],
        table.cell(align: center + horizon)[*Használat becsült aránya* \ (felhasználási módonként)],
        table.hline(stroke: 1.2pt + black),
      ),
      ..rows,
      table.cell(colspan: 3, align: left + horizon)[
        *Összesített százalékos érték (a feladat érdemi részére nézve):*
      ],
      table.cell(fill: luma(225), align: center + horizon)[#aggregated],
      table.cell(colspan: 4, align: left + top)[
        *Összesített érték rövid, szöveges indoklása:* \
        #if justification == [] { v(4.5em) } else { justification }
      ],
    )
  ]
}

#let aut-thesis(
  title: "",
  author: "",
  supervisor: "",
  // Accusative form used in Hallgatói nyilatkozat ("ezt a szakdolgozatot" / "diplomatervet")
  thesis-type-acc: "szakdolgozatot",
  university: "Budapesti Műszaki és Gazdaságtudományi Egyetem",
  faculty: "Villamosmérnöki és Informatikai Kar",
  department: "Automatizálási és Alkalmazott Informatikai Tanszék",
  city: "Budapest",
  year: "2026",
  declaration-date: "2026. december ...",
  logo: "assets/bme_logo.pdf",
  // Set to a file path (e.g. "assets/feladatkiiras.pdf" or ".png") once you
  // download the approved Task Description from https://diplomaterv.vik.bme.hu/
  task-description-file: none,
  // Optional fallback text shown inside the Task Description placeholder box
  task-description-note: none,
  // Front-matter summaries (both Hungarian Összefoglaló and English Abstract
  // are required for Hungarian students writing in English at BME VIK AUT).
  abstract-hu: none,
  abstract-en: none,
  // Page numbering for Összefoglaló & Abstract:
  //   false -> continuous Arabic page numbers starting to display at Összefoglaló
  //            (official AUT Word template convention)
  //   true  -> lowercase Roman (i, ii) then Arabic starting at 1 on Chapter 1
  //            (BME VIK LaTeX template convention)
  roman-frontmatter: false,
  // Optional lists (AUT Section 2.1.14 notes these are usually unnecessary)
  show-list-of-figures: false,
  show-list-of-tables: false,
  // Bibliography settings (IEEE style per AUT Section 3.8)
  bibliography-file: none,
  bibliography-title: "Irodalomjegyzék",
  // Appendix & mandatory Generative AI Declaration table
  show-ai-declaration: true,
  ai-declaration: (:),
  extra-appendix: none,
  body,
) = {
  // ---------------------------------------------------------------------------
  // Document metadata
  // ---------------------------------------------------------------------------
  set document(
    title: title,
    author: author,
  )

  // ---------------------------------------------------------------------------
  // Page geometry: A4, single-sided, 2.5 cm margins + 1.0 cm left binding gutter
  // First 4 structural elements are unnumbered (no footer page number).
  // ---------------------------------------------------------------------------
  set page(
    paper: "a4",
    margin: (left: 35mm, right: 25mm, top: 25mm, bottom: 25mm),
    header: none,
    footer: none,
    footer-descent: 45%,
  )

  // ---------------------------------------------------------------------------
  // Typography: 12 pt Times New Roman (with TeX Gyre Termes / Liberation Serif
  // fallback), ~1.5x line spacing, justified, 1.27 cm first-line indent
  // ---------------------------------------------------------------------------
  set text(
    font: body-fonts,
    size: 12pt,
    lang: "en",
    hyphenate: auto,
    fill: black,
  )

  set par(
    leading: 0.95em,
    spacing: 1.45em,
    justify: true,
    first-line-indent: (amount: 1.27cm, all: true),
  )

  // ---------------------------------------------------------------------------
  // Headings: AUT Word sizes (18/16/14/12 pt bold), decimal numbering without
  // trailing dot (1, 1.1, 1.1.1, 1.1.1.1), chapters start on a new page.
  // ---------------------------------------------------------------------------
  set heading(numbering: "1.1")

  show heading: it => {
    let is-numbered = it.numbering != none
    if it.level == 1 {
      pagebreak(weak: true)
      if is-numbered {
        counter(math.equation).update(0)
      }
    }

    let size = if it.level == 1 {
      18pt
    } else if it.level == 2 {
      16pt
    } else if it.level == 3 {
      14pt
    } else {
      12pt
    }

    let above = if it.level == 1 {
      18pt
    } else {
      12pt
    }

    let below = if it.level == 1 {
      24pt
    } else {
      8pt
    }

    set par(leading: 0.65em, first-line-indent: 0pt, justify: false)
    set text(size: size, weight: "bold", hyphenate: false)

    block(above: above, below: below, sticky: true, breakable: false)[
      #if is-numbered {
        counter(heading).display("1.1")
        h(0.42em)
      }
      #it.body
    ]
  }

  // ---------------------------------------------------------------------------
  // Cross-references: "Chapter N" for level 1, "Section N.M" for level 2+
  // (strips any trailing dot from thesis.typ's `#set heading(numbering: "1.")`)
  // ---------------------------------------------------------------------------
  show ref: it => {
    let el = it.element
    if el != none and el.func() == heading and el.numbering != none {
      let num = numbering("1.1", ..counter(heading).at(el.location()))
      let label-word = if el.level == 1 { "Chapter" } else { "Section" }
      link(el.location(), [#label-word #num])
    } else {
      it
    }
  }

  // Keep links black for clean print output while preserving PDF interactivity
  show link: set text(fill: black)

  // ---------------------------------------------------------------------------
  // Lists, tables, math, footnotes
  // ---------------------------------------------------------------------------
  set list(indent: 1.0cm, body-indent: 0.4cm, spacing: 0.6em)
  set enum(indent: 1.0cm, body-indent: 0.4cm, spacing: 0.6em)

  set footnote.entry(
    separator: line(length: 30%, stroke: 0.5pt + black),
  )

  set math.equation(numbering: n => {
    let ch = counter(heading).get().first()
    if ch > 0 { [(#ch.#n)] } else { [(#n)] }
  })

  // ---------------------------------------------------------------------------
  // Figures & Captions: flat global numbering, 10 pt bold centered
  // caption below figure/table (AUT Képaláírás style)
  // ---------------------------------------------------------------------------
  set figure(numbering: "1")

  show figure: it => {
    set par(first-line-indent: 0pt, leading: 0.6em, justify: false)
    block(above: 14pt, below: 14pt, width: 100%, breakable: false)[
      #align(center, it)
    ]
  }

  show figure.caption: it => {
    set text(size: 10pt, weight: "bold")
    set par(first-line-indent: 0pt, leading: 0.55em, justify: false)
    block(above: 8pt, below: 4pt, width: 85%)[
      #align(center)[
        #it.supplement #context it.counter.display(it.numbering): #it.body
      ]
    ]
  }

  // ---------------------------------------------------------------------------
  // Code blocks & Inline code: AUT Word `Kód` style (10 pt Consolas, 0.5 cm
  // left indent, no background or border; preserves Typst syntax highlighting)
  // ---------------------------------------------------------------------------
  show raw.where(block: false): it => {
    set text(font: mono-fonts, size: 10pt)
    it
  }

  show raw.where(block: true): it => {
    set text(font: mono-fonts, size: 10pt)
    set par(leading: 0.52em, spacing: 0.52em, first-line-indent: 0pt, justify: false)
    pad(left: 0.5cm, block(above: 6pt, below: 12pt, breakable: true, it))
  }

  // ===========================================================================
  // 1. FELADATKIÍRÁS / TASK DESCRIPTION (Page 1 — unnumbered)
  // ===========================================================================
  if task-description-file != none {
    page(margin: 0mm, header: none, footer: none)[
      #align(center + horizon)[
        #image(task-description-file, width: 100%, height: 100%, fit: "contain")
      ]
    ]
  } else {
    {
      set text(lang: "hu")
      set par(first-line-indent: 0pt)
      align(center)[
        #block(above: 0pt, below: 28pt)[
          #text(size: 18pt, weight: "bold")[FELADATKIÍRÁS]
        ]
      ]

      block(
        width: 100%,
        inset: 14pt,
        stroke: (dash: "dashed", paint: luma(150), thickness: 0.75pt),
        fill: luma(250),
        radius: 3pt,
      )[
        #set par(leading: 0.8em, spacing: 0.9em, justify: false, first-line-indent: 0pt)
        #text(weight: "bold")[Helyőrző — Beadás előtt cserélendő]

        Az elektronikusan beadott változatban ennek az oldalnak a helyére kell beilleszteni a Diplomaterv Portálról (#link("https://diplomaterv.vik.bme.hu/")[`https://diplomaterv.vik.bme.hu/`]) letöltött, jóváhagyott feladatkiírást. A nyomtatott változatban a letöltött oldalt kell első lapként befűzni (a feladatkiírás tanszéki pecsét és aláírás nélkül is érvényes).

        Automatikus beágyazáshoz mentsd el a letöltött PDF-et `assets/feladatkiiras.pdf` néven, és állítsd be a `task-description-file: "assets/feladatkiiras.pdf"` értéket a `main.typ` fájlban.

        #if task-description-note != none {
          v(6pt)
          line(length: 100%, stroke: 0.4pt + luma(190))
          v(4pt)
          text(size: 10.5pt, fill: luma(60))[#task-description-note]
        }
      ]
    }
    pagebreak()
  }

  // ===========================================================================
  // 2. CÍMOLDAL / TITLE PAGE (Page 2 — unnumbered, exact AUT DiplomatervSablon)
  // ===========================================================================
  {
    set text(lang: "hu")
    set par(first-line-indent: 0pt, leading: 0.65em, spacing: 0pt, justify: false)
    align(center)[
      #if logo != none {
        image(logo, width: 58mm)
        v(10pt)
      }
      #text(size: 12pt, weight: "bold")[#university] \
      #v(4.5pt)
      #text(size: 12pt)[#faculty] \
      #v(4.5pt)
      #text(size: 12pt)[#department]

      #v(1fr)

      #text(size: 20pt)[#author]
      #v(12pt)
      #block(width: 96%)[
        #set par(leading: 0.55em)
        #text(size: 26pt, weight: "bold")[#upper(title)]
      ]

      #v(1.4fr)

      #text(size: 12pt)[Konzulens] \
      #v(6pt)
      #text(size: 20pt)[#supervisor]

      #v(0.7fr)

      #text(size: 12pt)[#upper[#city, #year]]
    ]
  }
  pagebreak()

  // ===========================================================================
  // 3. TARTALOMJEGYZÉK / TABLE OF CONTENTS (Page 3+ — unnumbered, depth 3)
  // ===========================================================================
  {
    set text(lang: "hu")
    heading(level: 1, numbering: none, outlined: false)[Tartalomjegyzék]

    set par(first-line-indent: 0pt, leading: 0.9em, spacing: 0pt, justify: false)

    show outline.entry: it => {
      let el = it.element
      let has-num = el.func() == heading and el.numbering != none
      let num-str = if has-num {
        numbering("1.1", ..counter(heading).at(el.location()))
      } else {
        none
      }
      let styled-prefix = if num-str != none {
        if it.level == 1 { strong(num-str) } else { num-str }
      } else {
        none
      }
      let styled-body = if it.level == 1 { strong(it.body()) } else { it.body() }
      let styled-page = if it.level == 1 { strong(it.page()) } else { it.page() }

      block(
        above: if it.level == 1 { 1.05em } else { 0.85em },
        below: 0pt,
        link(
          el.location(),
          it.indented(
            styled-prefix,
            {
              styled-body
              h(0.25em)
              box(width: 1fr, repeat([.], gap: 0.16em))
              h(0.3em)
              styled-page
            },
          ),
        ),
      )
    }

    outline(
      title: none,
      depth: 3,
      indent: 0.6cm,
    )
  }
  pagebreak()

  // ===========================================================================
  // 4. HALLGATÓI NYILATKOZAT (Unnumbered — official AUT + Dec 2025 VIK AI text)
  // ===========================================================================
  {
    set text(lang: "hu")
    set par(first-line-indent: 0pt, leading: 0.95em, spacing: 1.45em, justify: true)

    align(center)[
      #block(above: 0pt, below: 28pt)[
        #text(size: 18pt, weight: "bold")[HALLGATÓI NYILATKOZAT]
      ]
    ]

    [
      Alulírott *#author*, szigorló hallgató kijelentem, hogy ezt a #thesis-type-acc meg nem engedett segítség nélkül, saját magam készítettem, csak a megadott forrásokat (szakirodalom, eszközök stb.) használtam fel. Minden olyan részt, melyet szó szerint, vagy azonos értelemben, de átfogalmazva más forrásból átvettem, egyértelműen, a forrás megadásával megjelöltem. A Függelékben egyértelműen megjelöltem, hogy a mesterséges intelligencia eszközeit alkalmaztam-e a dolgozat elkészítéséhez; amennyiben igen, annak módját és mértékét a táblázatban közöltem. Tudomásul veszem, hogy a mesterséges intelligenciával generált tartalomért – annak mértékétől függetlenül – teljes felelősséggel tartozom.

      Hozzájárulok, hogy a jelen munkám alapadatait (szerző, cím, angol és magyar nyelvű tartalmi kivonat, készítés éve, konzulens(ek) neve) a BME VIK nyilvánosan hozzáférhető elektronikus formában, a munka teljes szövegét pedig az egyetem belső hálózatán keresztül (vagy hitelesített felhasználók számára) közzétegye. Kijelentem, hogy a benyújtott munka és annak elektronikus verziója megegyezik. Dékáni engedéllyel titkosított diplomatervek esetén a dolgozat szövege csak 3 év eltelte után válik hozzáférhetővé.
    ]

    v(22pt)
    [Kelt: #city, #declaration-date]

    v(42pt)
    align(right)[
      #box(width: 6.5cm)[
        #set par(leading: 0.55em, spacing: 4pt, justify: false)
        #align(center)[
          #line(length: 100%, stroke: (paint: black, thickness: 0.75pt, dash: (1.2pt, 2.2pt)))
          #v(4pt)
          #author
        ]
      ]
    ]
  }
  pagebreak()

  // ===========================================================================
  // 5. CONTENT SUMMARIES: Hungarian Összefoglaló + English Abstract
  // Page numbering starts here (every page except the first 4 structural elements).
  // ===========================================================================
  set page(
    numbering: if roman-frontmatter { "i" } else { "1" },
    footer: context align(center)[
      #text(size: 12pt)[#counter(page).display()]
    ],
  )
  if roman-frontmatter {
    counter(page).update(1)
  }

  if abstract-hu != none {
    set text(lang: "hu")
    heading(level: 1, numbering: none, outlined: true)[Összefoglaló]
    abstract-hu
    pagebreak()
  }

  if abstract-en != none {
    set text(lang: "en")
    heading(level: 1, numbering: none, outlined: true)[Abstract]
    abstract-en
    pagebreak()
  }

  // ===========================================================================
  // 6. MAIN BODY (Arabic page numbering starting at 1 when roman-frontmatter=true)
  // ===========================================================================
  set page(numbering: "1")
  if roman-frontmatter {
    counter(page).update(1)
  }

  // Center standalone diagrams/images (e.g., #mermaid(...) calls in thesis.typ)
  // and prevent images from overflowing page margins.
  {
    show image: it => {
      align(center, block(above: 10pt, below: 10pt, breakable: false, it))
    }

    show table: it => {
      set text(size: 10.5pt)
      set par(leading: 0.6em, first-line-indent: 0pt, justify: false)
      align(center, block(above: 10pt, below: 12pt, it))
    }

    body
  }

  // ===========================================================================
  // 7. OPTIONAL LISTS OF FIGURES / TABLES
  // ===========================================================================
  if show-list-of-figures {
    set text(lang: "hu")
    heading(level: 1, numbering: none, outlined: true)[Ábrajegyzék]
    outline(title: none, target: figure.where(kind: image))
  }

  if show-list-of-tables {
    set text(lang: "hu")
    heading(level: 1, numbering: none, outlined: true)[Táblázatjegyzék]
    outline(title: none, target: figure.where(kind: table))
  }

  // ===========================================================================
  // 8. IRODALOMJEGYZÉK / REFERENCES (IEEE style per AUT Section 3.8)
  // Rendered automatically once at least one citation exists in the document.
  // ===========================================================================
  if bibliography-file != none {
    context {
      if query(cite).len() > 0 {
        set par(first-line-indent: 0pt, leading: 0.7em, spacing: 0.9em, justify: false)
        set text(size: 11pt)
        bibliography(
          bibliography-file,
          title: bibliography-title,
          style: "ieee",
        )
      }
    }
  }

  // ===========================================================================
  // 9. FÜGGELÉK & MANDATORY GENERATIVE AI DECLARATION
  // ===========================================================================
  if show-ai-declaration or extra-appendix != none {
    set text(lang: "hu")
    heading(level: 1, numbering: none, outlined: true)[Függelék]
    if show-ai-declaration {
      _ai-declaration-section(ai-declaration)
    }
    if extra-appendix != none {
      pagebreak(weak: true)
      extra-appendix
    }
  }
}
