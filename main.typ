// Main entry point for compiling the styled BME VIK AUT BSc thesis PDF.
//
// `thesis.typ` remains the pure content source of truth (for OneDrive DOCX sync
// and `scripts/compare.py`). This file wraps `thesis.typ` with the official
// BME VIK AUT layout, title page, declarations, abstracts, ToC, references,
// and Appendix (including the mandatory Generative AI Declaration table).

#import "template.typ": aut-thesis

#show: aut-thesis.with(
  title: "Development of an Automatic News and Event Aggregator Web Application",
  author: "Albert Ragány-Németh",
  supervisor: "István Albert",
  thesis-type: "Bachelor's Thesis",
  university: "Budapest University of Technology and Economics",
  faculty: "Faculty of Electrical Engineering and Informatics",
  department: "Department of Automation and Applied Informatics",
  city: "Budapest",
  year: "2026",
  declaration-date: "December 2026",
  logo: "assets/bme_logo.pdf",

  // Replace with "assets/feladatkiiras.pdf" (or PNG) downloaded from
  // https://diplomaterv.vik.bme.hu/ before final submission:
  task-description-file: none,

  abstract-hu: include "frontmatter/abstract-hu.typ",
  abstract-en: include "frontmatter/abstract-en.typ",

  // Front-matter page numbering:
  //   false -> continuous Arabic page numbers starting at Összefoglaló (AUT Word convention)
  //   true  -> Roman (i, ii) for Összefoglaló/Abstract, Arabic starting at 1 for Introduction
  roman-frontmatter: false,

  // Optional back-matter lists (AUT template recommends omitting unless needed):
  show-list-of-figures: false,
  show-list-of-tables: false,

  bibliography-file: "references.bib",

  // Mandatory BME VIK Generative AI Declaration (Appendix I).
  // Set `used: true` or `used: false` and fill in the relevant rows before submission.
  show-ai-declaration: true,
  ai-declaration: (
    used: none, // Set to `true` or `false` before submission
    entries: (
      // Example (transfer/expand your notes from `= AI usage` before submission):
      // ideas: (
      //   tools: [Gemini 3 Pro (Google AI Studio)],
      //   sections: [Section 4.5],
      //   proportion: [~X%],
      //   prompt: [Summary of prompt used for calendar cache encryption design.],
      // ),
      // code: (
      //   tools: [DeepSeek V4 (OpenCode)],
      //   sections: [Section 4.5],
      //   proportion: [~X%],
      //   prompt: [Summary of prompt used for implementing CachedIcsCrypto.],
      // ),
      :
    ),
    aggregated: [],
    justification: [],
  ),
)

#include "thesis.typ"
