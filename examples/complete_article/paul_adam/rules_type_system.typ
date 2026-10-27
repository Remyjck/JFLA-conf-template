#import "@preview/curryst:0.6.0": prooftree, rule, rule-set

#let rules-type-core = rule-set(
  column-gutter: 1em,
  row-gutter: 1.1em,
  prooftree(rule(
    name: [TProg],
    $"|-" f_1 space ... space "|-" f_n$,
    $"|-" e : tau$,
    $"|-" f_1 ... f_n space space e : tau$,
  )),
  prooftree(rule(
    name: [TDecl],
    $x : tau "|-" e : tau'$,
    $"|-" "fn" space f(x : tau) -> tau' {e}$,
  )),
  prooftree(rule(
    name: [TUnit],
    $Gamma "|-" () : "unit"$,
  )),
  prooftree(rule(
    name: [TInt],
    $Gamma "|-" c in NN : "int"$,
  )),
  prooftree(rule(
    name: [TBool],
    $Gamma "|-" c in BB : "bool"$,
  )),
  prooftree(rule(
    name: [TPair],
    $Gamma "|-" x : tau$,
    $Gamma "|-" x' : tau'$,
    $Gamma "|-" (x, x') : (tau, tau')$,
  )),
  prooftree(rule(
    name: [TVar],
    $Gamma(x) = tau$,
    $Gamma "|-" x: tau$,
  )),
  prooftree(rule(
    name: [TFst],
    $Gamma "|-" X : (tau, tau')$,
    $Gamma "|-" X."fst" : tau$,
  )),
  prooftree(rule(
    name: [TSnd],
    $Gamma "|-" X : (tau, tau')$,
    $Gamma "|-" X."snd" : tau'$,
  )),
  prooftree(rule(
    name: [TReplace],
    $Gamma "|-" X : tau$,
    $Gamma "|-" y : tau$,
    $Gamma "|-" X."replace"(y) : tau$,
  )),
  prooftree(rule(
    name: [TLet],
    $Gamma "|-" e : tau$,
    $Gamma + x: tau "|-" e' : tau'$,
    $Gamma "|-" "let" x : tau = e "in" e' : tau'$,
  )),
  prooftree(rule(
    name: [TOp],
    $Gamma "|-" X : "int"$,
    $Gamma "|-" Y : "int"$,
    $Gamma "|-" X + Y : "int"$,
  )),
  prooftree(rule(
    name: [TCall],
    $Sigma "|-" f: tau -> tau'$,
    $Gamma "|-" x : tau$,
    $Gamma "|-" f(x) : tau'$,
  )),
  prooftree(rule(
    name: [TSeq],
    $Gamma "|-" e : tau$,
    $Gamma "|-" e' : tau'$,
    $Gamma "|-" e; e' : tau'$,
  )),
  prooftree(rule(
    name: [TIf],
    $Gamma "|-" x : "bool"$,
    $Gamma "|-" e : tau$,
    $Gamma "|-" e' : tau$,
    $Gamma "|-" "if" (x) { e } "else" { e' } : tau$,
  )),
  prooftree(rule(
    name: [TWhile],
    $Gamma "|-" e : "bool"$,
    $Gamma "|-" e' : tau$,
    $Gamma "|-" "while" (e) space { e' } : "unit"$,
  )),
)

#let rules-type-array = rule-set(
  prooftree(rule(
    name: [Vec],
    $Gamma "|-" [] : [tau]$,
  )),
  prooftree(rule(
    name: [Push],
    $Gamma "|-" X : [tau]$,
    $Gamma "|-" y : tau$,
    $Gamma "|-" X."push"(y) : "unit"$,
  )),
  prooftree(rule(
    name: [Pop],
    $Gamma "|-" X : [tau]$,
    $Gamma "|-" X."pop"() : tau$,
  )),
  prooftree(rule(
    name: [Index],
    $Gamma "|-" X : [tau]$,
    $Gamma "|-" y : "int"$,
    $Gamma "|-" X[y] : tau$,
  )),
)

#let typing-env-index = rule-set(
  prooftree(rule(
    $(Gamma + x : tau)(x) = tau$,
  )),
  prooftree(rule(
    $x != y$,
    $Gamma(x) = tau'$,
    $(Gamma + y : tau)(x) = tau'$,
  )),
)
