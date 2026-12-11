// Main entry point for compiling the styled BME VIK AUT BSc thesis PDF.
//
// `thesis.typ` remains the pure content source of truth (for OneDrive DOCX sync
// and `scripts/compare.py`). This file wraps `thesis.typ` with the official
// BME VIK AUT layout, title page, declarations, abstracts, ToC, references,
// and Appendix (including the mandatory Generative AI Declaration table).

#import "template.typ": aut-thesis

#show: aut-thesis.with(
  title: "Development of a Web Application for an Automatic News and Event Aggregator",
  author: "Albert Ragány-Németh",
  supervisor: "István Albert",
  thesis-type: "BSc thesis",
  university: "Budapest University of Technology and Economics",
  faculty: "Faculty of Electrical Engineering and Informatics",
  department: "Department of Automation and Applied Informatics",
  city: "Budapest",
  year: "2026",
  declaration-date: "11 December 2026",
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
  bibliography-title: "Bibliography",

  // Mandatory BME VIK Generative AI Declaration (Appendix).
  // Set `used: true` or `used: false` and fill in the relevant rows before submission.
  show-ai-declaration: true,
  ai-declaration: (
    used: none, // Set to `true` or `false` before submission
    entries: (
      // Example:
      // ideas: (
      //   tools: [Gemini 3 Pro (Google AI Studio)],
      //   sections: [Section 7.5.1],
      //   proportion: [\~X%],
      //   prompt: [Brief summary of the prompt.],
      // ),
      // code: (
      //   tools: [DeepSeek V4 (OpenCode)],
      //   sections: [Section 7.5.1],
      //   proportion: [\~X%],
      //   prompt: [Brief summary of the prompt.],
      // ),
      :
    ),
    aggregated: [],
    justification: [],
  ),
)

#include "thesis.typ"
