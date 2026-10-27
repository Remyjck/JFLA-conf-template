#let styles-colors(c, all-black: false) = [
  #let new_col(d) = color.hsl(d, 100%, 40%)
  #let change(col, class: none) = {
    if all-black { col = black }
    c => if class == none {
      text(col, c)
    } else {
      math.class(class, text(col, c))
    }
  }
  // Specific Colors for the document
  #let colors = (
    func: rgb("#e6005c"),
    expr: rgb("#b300b3"),
    var: rgb("#005ce6"),
    type: rgb("#009933"),
    keyword: rgb("#cc5200"),
    exec: rgb("#5D1C6A"),
    error: new_col(0deg),
    red: new_col(0deg), // dyn
    orange: new_col(30deg), // static
    yellow: new_col(60deg), // static
    ok: new_col(120deg),
    green: new_col(120deg), // static
    teal: new_col(170deg), // static
    blue: new_col(210deg), // dyn
    purple: new_col(270deg), // dyn
    rose: new_col(290deg), // dyn
  )

  #show math.equation: it => {
    // Colors
    show regex("\be\b"): change(colors.exec)
    show regex("\bp\b"): change(colors.red)

    // show math.arrow.double.b: change(colors.red)
    show sym.at: change(colors.teal, class: "binary")

    show sym.dots: change(black, class: "binary")
    show regex("\bs\b"): change(colors.exec)
    show regex("\bc\b"): change(colors.exec)
    show regex("\bf\b"): change(colors.exec)
    show regex("\bx\b"): change(colors.var)
    show regex("\by\b"): change(colors.var)
    show regex("\bz\b"): change(colors.var)
    show regex("\bX\b"): change(colors.var)
    show regex("\bY\b"): change(colors.var)
    show regex("\bZ\b"): change(colors.var)
    show regex("\bmut\b"): change(colors.keyword)
    show regex("\bfn\b"): change(colors.keyword, class: "unary")
    show regex("\bcopy\b"): change(colors.keyword, class: "unary")
    show regex("\bdrop\b"): change(colors.keyword, class: "unary")

    show regex("\bfst\b"): change(colors.keyword, class: "unary")
    show regex("\bsnd\b"): change(colors.keyword, class: "unary")
    show regex("\breplace\b"): change(colors.keyword, class: "unary")
    show regex("\bpop\b"): change(colors.keyword, class: "unary")
    show regex("\bpush\b"): change(colors.keyword, class: "unary")

    show regex("\blet\b"): change(colors.keyword, class: "binary")
    show regex("\bif\b"): change(colors.keyword, class: "unary")
    show regex("\bin\b"): change(colors.keyword, class: "binary")
    show regex("\belse\b"): change(colors.keyword, class: "binary")
    show regex("\bwhile\b"): change(colors.keyword, class: "unary")
    show regex("\btrue\b"): change(colors.keyword)
    show regex("\bfalse\b"): change(colors.keyword)
    show regex("\bunit\b"): change(colors.type)
    show regex("\bbool\b"): change(colors.type)
    show regex("\bint\b"): change(colors.type)
    // show regex("\bE\b"): change(colors.expr)
    // show regex("\bM\b"): change(colors.blue)
    show math.kappa: change(colors.orange) // maybe change this
    show math.Gamma: change(colors.type)
    show math.gamma: change(colors.type)
    show math.beta: change(colors.type)
    show math.tau: change(colors.type)
    show math.iota: change(colors.type)
    show math.amp: change(colors.type)
    show math.sigma: change(colors.expr)
    show math.mu: change(colors.expr)
    // show regex("\ba\b"): change(colors.teal)
    show regex("\bv\b"): change(colors.purple)
    it
  }
  #c
]

#let style-template(c) = [
  // Link Setup

  #show link: underline
  // #show link: set text(blue)
  #set underline(offset: 0.1em)

  #set math.equation(numbering: none)

  #show: styles-colors // .with(all-black: true)

  #set math.equation(numbering: none)
  #show math.equation: it => {
    let brace-double-left = ${ #h(-.2em) {$
    let brace-double-right = $} #h(-.2em) }$

    show math.attach: it => {
      if it.base == math.arrow.long and it.tr == none {
        math.attach(it.base, tr: it.t)
      } else {
        it
      }
    }
    // Notations
    show math.lt.double: math.chevron
    show math.gt.double: math.chevron.r
    show regex("\|\|\-"): math.forces
    show regex("\|\-"): math.tack
    show regex("\{\{"): brace-double-left
    show regex("\}\}"): brace-double-right
    show ";": math.class("binary", ";")

    it
  }

  #set text(font: "New Computer Modern", size: 10pt, weight: "regular")
  #show raw: set text(font: "Latin Modern Mono 12")
  #set terms(hanging-indent: 0em, separator: [*.*#h(1em)])

  #c
]
