#import "@preview/bullseye:0.1.0" as bullseye

#let jfla-template(
  /// Title of the article displayed at the fist page
  title: none,
  /// Running title present in the header after the first page
  running-title: none,
  /// List of all the authors with for each of them a dictionnary with fields :
  /// - name         : complete name of the authors
  /// - running-name : abbreviated name for the header
  /// - affiliation  : complete affiliation of the authors for the title
  //                   (string or array of strings)
  authors: none,
  /// Abstract of the article displayed on the first page
  abstract: none,
  /// The number of the instance of the conference. For example JFLA in 2027
  /// was the 38th iteration of the conference so jfla-numbering should be
  /// equal to 38.
  jfla-numbering: 1,
  /// Tells the template if we are in final or review mode.
  /// It only adds
  review-mode: false,
  /// Lang to use for the article.
  /// This can be "fr" for french or "en" for english
  lang: "fr",
  content,
) = [

  // Computation of stuff for the template
  #let jfla-footer = if lang == "fr" [
    #set text(9pt)
    JFLA #(1989 + jfla-numbering) – #jfla-numbering#super[es] _Journées
    Francophones des Langages Applicatifs_
  ] else if lang == "en" [
    #set text(9pt)
    JFLA #(1989 + jfla-numbering) – #jfla-numbering#super[th] Journées
    Francophones des Langages Applicatifs
  ]
  #let section-supplement = if lang == "fr" { "section" } else if lang == "en" {
    "Section"
  }

  #if running-title == none {
    running-title = title
  }

  // Show & Set Rules
  #show link: underline
  #set figure(kind: image)
  #show figure.where(kind: image): set figure(supplement: "Figure")
  #show figure.where(kind: image): set block(spacing: 5mm)
  #show figure.where(kind: image): set place(clearance: 5mm)

  #set ref(supplement: it => {
    if it.func() == figure {
      "figure"
    } else {
      it.supplement
    }
  })
  // #show: it => {
  //   if lang == "fr" {
  //     show ref: lower
  //     it
  //   } else if lang == "en" {
  //     it
  //   }
  // }

  #show figure.where(kind: image): set par.line(numbering: none)
  #show figure.caption: it => [
    *#it.supplement #context { it.counter.display(it.numbering) }.*
    #it.body
  ]

  //// Test other type of stuff
  // #set heading(numbering: "1.1.1 ")
  #set heading(numbering: (..nums) => (
    if nums.len() < 10 {
      std.numbering("1.1.1", ..nums)
    } else {
      std.numbering("1.1.1", nums.at(0), nums.at(1), nums.at(9))
    }
  ))
  #show heading.where(level: 10): it => context {
    let counter_heading = counter(heading).get()
    let heading_1 = counter_heading.at(0)
    let heading_2 = counter_heading.at(1)
    let theorem_counter = counter_heading.at(9)
    let body = if it.body == none or it.body == [] {} else [(#it.body).]
    [
      #v(1.0em, weak: true)
      #h(-1em)
      #it.supplement #heading_1.#heading_2.#theorem_counter.
      #body
    ]
  }

  #set table(stroke: none, inset: 2.2pt, column-gutter: 1em)

  #show raw: set text(font: "Latin Modern Mono 12")
  #set footnote.entry(gap: 1.2mm)
  #set document(
    title: title,
  )
  #set math.equation(numbering: none)
  #set underline(offset: 0.1em)
  #set text(10pt, lang: lang, font: "New Computer Modern", weight: "regular")
  #set par(
    leading: 0.51em,
    spacing: 0.55em,
  )
  #set par.line(
    numbering: if review-mode { n => text(8pt, red)[#n] } else { none },
  )
  #set cite(style: "alphanumeric")

  #show quote: set block(above: 1.5em, below: 1.5em)
  #show quote: set pad(x: 2em)

  #let list-marker = if lang == "fr" { [---] } else {
    (scale(66%)[●], [‣], [–])
  }
  #set list(marker: list-marker)
  #show list.where(tight: true): set list(indent: 1em)
  #show list.where(tight: false): set block(above: 1.5em, below: 1.5em)
  #show list.where(tight: false): set list(indent: 1.2em, spacing: 1.2em)

  #set enum(
    indent: 1em,
    numbering: "1.",
  )
  #show enum.where(tight: false): set enum(spacing: 1.2em)

  #show terms: set block(above: 1.5em, below: 1.5em)
  #set terms(
    indent: 0em,
    spacing: 1.2em,
    hanging-indent: 2em,
    separator: [#h(0.5em)],
  )

  // geometry reference: found in the .log output of a jflart.sty document:
  // > *geometry* detected driver: pdftex
  // > *geometry* verbose mode - [ preamble ] result:
  // > * driver: pdftex
  // > * paper: <default>
  // > * layout: <same size as paper>
  // > * layoutoffset:(h,v)=(0.0pt,0.0pt)
  // > * modes:
  // > * h-part:(L,W,R)=(101.17755pt, 395.15283pt, 101.17755pt)
  // > * v-part:(T,H,B)=(101.17755pt, 642.69183pt, 101.17755pt)
  // > * \paperwidth=597.50793pt
  // > * \paperheight=845.04694pt
  // > * \textwidth=395.15283pt
  // > * \textheight=642.69183pt
  // > * \oddsidemargin=28.90756pt
  // > * \evensidemargin=28.90756pt
  // > * \topmargin=-4.09244pt
  // > * \headheight=15.0pt
  // > * \headsep=18.0pt
  // > * \topskip=10.0pt
  // > * \footskip=42.0pt
  // > * \marginparwidth=74.68849pt
  // > * \marginparsep=12.8401pt
  // > * \columnsep=10.0pt
  // > * \skip\footins=9.0pt plus 4.0pt minus 2.0pt
  // > * \hoffset=0.0pt
  // > * \voffset=0.0pt
  // > * \mag=1000
  // > * \@twocolumnfalse
  // > * \@twosidefalse
  // > * \@mparswitchfalse
  // > * \@reversemarginfalse
  // > * (1in=72.27pt=25.4mm, 1cm=28.453pt)

  // this value comes from the output above
  #let margin = 101.17755pt
  // these two values have been determined by manual search
  #let topmargin = 12pt
  #let bottommargin = -4pt
  #set page(
    margin: (x: margin, top: margin + topmargin, bottom: margin + bottommargin),
    header: context [
      #set text(style: (if lang == "fr" { "italic" } else { "normal" }), 9pt)
      #if here().page() != 1 {
        stack(
          dir: ltr,
          spacing: 1fr,
          running-title,
          authors
            .map(info => if info.running-name == none { info.name } else {
              info.running-name
            })
            .join(", ", last: " et "),
        )
      }
    ],
    footer: stack(
      dir: ltr,
      spacing: 1fr,
      jfla-footer,
      if review-mode
        { context counter(page).display("1") } else { none },
    ),
  )

  #show heading.where(level: 1): set heading(supplement: section-supplement)

  #let block-heading(above: none, below: none, it) = {
    if above.weak != none { v(weak: true, above.weak) }
    block(above: above.strong, below: below.strong, sticky: true, {
      if it.numbering != none {
        counter(heading).display(it.numbering)
        h(1pt)
        " "
      }
      it.body
    })
    if below.weak != none { v(weak: true, below.weak) }
  }

  #show heading.where(level: 1): bullseye.show-target(paged: it => {
    set text(14pt, weight: "semibold")
    block-heading(
      above: (weak: none, strong: 1.6em),
      below: (weak: 1em, strong: 0.5em),
      it,
    )
  })

  #show heading.where(level: 2): bullseye.show-target(paged: it => {
    set text(12pt, weight: "semibold")
    block-heading(
      above: (weak: none, strong: 1.4em),
      below: (weak: 1em, strong: 0.5em),
      it,
    )
  })

  #show heading.where(level: 3): set block(above: 1.6em, below: 1em)

  #show heading.where(level: 4): it => {
    v(1em)
    set text(weight: "semibold")
    h(-1em) + it.body + h(2pt)
  }

  #show heading.where(level: 5): it => {
    v(1em)
    set text(weight: "semibold")
    it.body + h(2pt)
  }

  #show std.title: set align(center)
  #show std.title: set text(20pt, weight: "medium")

  // Spacing before the Title
  #v(14mm - topmargin)

  // Title
  #std.title()

  // Spacing between Title and Authors
  #v(2.5mm)

  // from (A, B, A, C) to (A: 0, B: 1, C: 2)
  #let reindex(array) = {
    array.fold((:), (index, v) => {
      if v not in index { index.insert(v, index.len()) }
      index
    })
  }

  // normalize affiliations to always be arrays
  #let ensure-array(x) = if type(x) == array { x } else { (x,) }
  #let authors = authors.map(auth => {
    auth.affiliations = ensure-array(auth.affiliation)
    auth
  })

  #let affiliation-index = {
    let affiliations = authors.map(auth => auth.affiliations).flatten()
    reindex(affiliations)
  }

  // Authors
  #[
    #set align(center)
    #set text(14pt)
    #(
      authors
        .map(auth => {
          let affil-indices = auth.affiliations.map(aff => (
            affiliation-index.at(aff) + 1
          ))
          auth.name + super(affil-indices.map(i => [#i]).join(","))
        })
        .join(", ", last: " et ")
    )
  ]

  // Spacing between Authors and Affiliation
  #v(2.5mm)

  // Affliation
  #[
    #set align(center)
    #set text(9pt)
    #for (affil, i) in affiliation-index {
      [#super[#(i + 1)]#affil \ ]
    }
  ]

  // Spacing between Affiliation and abstract
  #v(15.5mm)

  #set par(
    first-line-indent: (amount: 1em, all: true),
    justify: true,
  )

  // Abstract
  #box(inset: (x: 8.76mm), abstract)

  #content
]

#let general-def(supplement) = c => {
  heading(level: 10, supplement: supplement, c)
}

#let theorem = general-def(context if text.lang == "fr" {
  "Théorème"
} else {
  "Theorem"
})
#let definition = general-def(context if text.lang == "fr" {
  "Definition"
} else {
  "Définition"
})
#let conjecture = general-def("Conjecture")
#let remark = general-def(context if text.lang == "fr" {
  "Remarque"
} else {
  "Remark"
})
#let proof = general-def(context if text.lang == "fr" {
  "Démonstration"
} else {
  "Proof"
})
#let lemma = general-def(context if text.lang == "fr" {
  "Lemme"
} else {
  "Lemma"
})
