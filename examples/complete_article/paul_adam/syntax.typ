#import "@preview/curryst:0.6.0": prooftree, rule, rule-set

#let syntax-smolscript = stack(
  dir: ltr,
  spacing: 2em,
  $& p && ::= && Sigma space e \
  & Sigma && ::= && emptyset | Sigma :: f \
  & f && ::= && "fn" space f (x : tau) -> tau space { e } \
  & c && ::= && i in NN | "true" | "false" | ()\
  & X && ::= && x | X."fst" | X."snd"$,
  $e & ::= && | c | (x, y) | X | x + x | "let" x : tau = e "in" e \
  & && | f (x) | X."replace"(y) | e ; e \
  & && | "if" (x) { e } "else" { e } | "while" (e) { e } \
  tau & ::= && | "unit" | "bool" | "int" | (tau, tau)$,
)

#let top-level-env-functions = rule-set(
  column-gutter: 2em,
  prooftree(rule(
    $Sigma :: "fn" f(x:tau)->tau'{e} "|-" "fn" f(x:tau) -> tau' {e}$,
  )),
  box(width: 17em, stroke: 0pt, prooftree(rule(
    $f' != f$,
    $Sigma "|-" "fn" f(x:tau) -> tau' {e}$,
    $Sigma :: "fn" f'(x:tau)->tau' {e} "|-" "fn" f(x:tau) -> tau' {e}$,
  ))),
)

#let syntax-change-array = stack(
  dir: ltr,
  spacing: 6em,
  $
    X & ::= ... | X[y] \
    e & ::= ... | [] | X."pop"() | X."push"(y) \
  $,
  $
    tau & ::= ... | [tau] \
      v & ::= ... | [v, ..., v]
  $,
)

