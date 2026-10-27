#import "@preview/curryst:0.6.0": prooftree, rule, rule-set

#let static-counting-rules = rule-set(
  row-gutter: 1.5em,
  column-gutter: 1em,
  prooftree(rule(
    name: [Unit],
    $gamma, m "|-" () : 1 => gamma, m$,
  )),
  prooftree(rule(
    name: [Int],
    $gamma, m "|-" i in NN : "int" : 1 => gamma, m$,
  )),
  prooftree(rule(
    name: [Bool],
    $gamma, m "|-" t in BB : "bool" : 1 => gamma, m$,
  )),
  prooftree(rule(
    name: [Vec],
    $gamma, m "|-" [] : 1 => gamma, m$,
  )),
  prooftree(rule(
    name: [Var],
    $gamma(x) = r$,
    $gamma, m "|-" x : r => gamma, m$,
  )),
  prooftree(rule(
    name: [Index],
    $gamma, m "|-" X : m => gamma', m$,
    $gamma, m "|-" X[y] : m => gamma', m$,
  )),
  prooftree(rule(
    name: [Replace],
    $ gamma "|-" X : r_x $,
    $ gamma "|-" y : r_y $,
    $ gamma' = gamma[X := r_x + r_y] $,
    $gamma, m "|-" X."replace"(y) : r_x => gamma', max(m, |gamma'|)$,
  )),
  prooftree(rule(
    name: [Let],
    $gamma, m "|-" e : r => gamma', m'$,
    $gamma + x : r "|-" e' : r' => gamma'', m''$,
    $gamma, m "|-" "let" x : tau = e "in" e' : r' => gamma'', m''$,
  )),
  prooftree(rule(
    name: [Op],
    $gamma "|-" X : 1$,
    $gamma "|-" Y : 1$,
    $gamma, m "|-" X + Y : 1 => gamma, m$,
  )),
  prooftree(rule(
    name: [Push],
    $ gamma "|-" X : r_x $,
    $ gamma "|-" y : r_y $,
    $ gamma' = gamma[X := r_x + r_y] $,
    $gamma, m "|-" X."push"(y) : 1 => gamma[X := r_x + r_y + 1], max(m, |gamma'|)$,
  )),
  prooftree(rule(
    name: [Pop],
    $gamma "|-" X : r$,
    $gamma, m "|-" X."pop"() : r => gamma[X := r - 1], m$,
  )),
  // prooftree(rule(
  //   name: [Call],
  //   $Sigma "|-" "fn" f(overline(x : tau)) -> tau' space { e }$,
  //   $gamma, m "|-" "let" overline(x) = overline(y) "in" e : r=> gamma', m'$,
  //   $gamma, m "|-" f(overline(x)) : r => gamma', m'$,
  // )),
  prooftree(rule(
    name: [If],
    $gamma, m "|-" e : r arrow gamma', m'$,
    $gamma, m "|-" e' : r' arrow gamma', m''$,
    $gamma, m "|-" "if" (x) { e } "else" { e' } : max(r, r') => gamma', max(m, m')$,
  )),
  prooftree(rule(
    name: [While],
    $gamma, m "|-" e : r => gamma', m$,
    $gamma, m "|-" "while" (x) space { e } : 1 => gamma', m$,
  )),
)

