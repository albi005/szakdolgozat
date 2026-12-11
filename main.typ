// Main entry point for compiling the styled BME VIK AUT BSc thesis PDF.
//
// `thesis.typ` remains the pure content source of truth (for OneDrive DOCX sync
// and `scripts/compare.py`). This file wraps `thesis.typ` with the official
// BME VIK AUT layout, title page, declarations, abstracts, ToC, references,
// and Appendix (including the mandatory Generative AI Declaration table).

#import "template.typ": aut-thesis

#show: aut-thesis.with(
  title: "Automatikus hír- és eseményaggregátor webalkalmazás fejlesztése",
  author: "Ragány-Németh Albert",
  supervisor: "Albert István",
  thesis-type-acc: "szakdolgozatot",
  university: "Budapesti Műszaki és Gazdaságtudományi Egyetem",
  faculty: "Villamosmérnöki és Informatikai Kar",
  department: "Automatizálási és Alkalmazott Informatikai Tanszék",
  city: "Budapest",
  year: "2026",
  declaration-date: "2026. december 11.",
  logo: "assets/bme_logo.pdf",

  // Approved Task Description downloaded from https://diplomaterv.vik.bme.hu/
  task-description-file: "assets/feladatkiiras.pdf",

  // Abstracts live at the top of `thesis.typ` (unnumbered `= Összefoglaló` and `= Abstract`).
  abstract-hu: none,
  abstract-en: none,

  // Front-matter page numbering:
  //   false -> continuous Arabic page numbers starting at Összefoglaló (AUT Word convention)
  //   true  -> Roman (i, ii) for Összefoglaló/Abstract, Arabic starting at 1 for Introduction
  roman-frontmatter: false,

  // Optional back-matter lists (AUT template recommends omitting unless needed):
  show-list-of-figures: false,
  show-list-of-tables: false,

  // Bibliography lives at the end of `thesis.typ` so the Typst LSP resolves
  // citations, hover, and go-to-definition (`gd`) directly when editing it.
  bibliography-file: none,
  bibliography-title: "Irodalomjegyzék",

  // Mandatory BME VIK Generative AI Declaration (Függelék).
  // Set `used: true` or `used: false` and fill in the relevant rows before submission.
  show-ai-declaration: true,
  ai-declaration: (
    used: none, // Set to `true` or `false` before submission
    entries: (
      // Példa (a `= AI usage` jegyzeteid átemelése beadás előtt):
      // ideas: (
      //   tools: [Gemini 3 Pro (Google AI Studio)],
      //   sections: [4.5. fejezet],
      //   proportion: [~X%],
      //   prompt: [A naptár-gyorsítótár titkosítási tervezéséhez használt prompt összefoglalása.],
      // ),
      // code: (
      //   tools: [DeepSeek V4 (OpenCode)],
      //   sections: [4.5. fejezet],
      //   proportion: [~X%],
      //   prompt: [A CachedIcsCrypto implementálásához használt prompt összefoglalása.],
      // ),
      :
      ),
    aggregated: [],
    justification: [],
  ),
)

#include "thesis.typ"
