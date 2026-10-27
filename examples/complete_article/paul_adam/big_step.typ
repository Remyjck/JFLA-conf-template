#import "@preview/curryst:0.6.0": prooftree, rule, rule-set

#let big-step-core = rule-set(
  column-gutter: 1em,
  row-gutter: 1.5em,
  prooftree(rule(
    name: [Seq],
    $mu, e arrow.double.b mu', v$,
    $mu', e' arrow.double.b mu'', v'$,
    $mu, e ; e' arrow.double.b mu'', v'$,
  )),
  prooftree(rule(
    name: [Const],
    $mu, c arrow.double.b mu, c$,
  )),
  prooftree(rule(
    name: [Pair],
    $mu(x) = v$,
    $mu(x') = v'$,
    $mu, (x, x') arrow.double.b mu, (v, v')$,
  )),
  prooftree(rule(
    name: [Var],
    $mu(x) = v$,
    $mu, x arrow.double.b mu, v$,
  )),
  prooftree(rule(
    name: [Fst],
    $mu, X arrow.double.b mu, (l, r)$,
    $mu, X."fst" arrow.double.b mu, l$,
  )),
  prooftree(rule(
    name: [Snd],
    $mu, X arrow.double.b mu, (l, r)$,
    $mu, X."snd" arrow.double.b mu, r$,
  )),
  prooftree(rule(
    name: [Replace],
    $mu."replace"(X, y) = mu', v$,
    $mu, X."replace"(y) arrow.double.b mu', v$,
  )),
  prooftree(rule(
    name: [Let],
    $mu, e arrow.double.b mu', v$,
    $mu' + x : v, e' arrow.double.b mu'', v'$,
    $mu, "let" x = e "in" e' arrow.double.b mu'' \\ x, v'$,
  )),
  box(width: 12em, prooftree(rule(
    name: [Call],
    $Sigma tack "fn" f(y : tau) -> tau' { e }$,
    $mu, "let" y = x "in" e arrow.double.b mu', v$,
    $mu, f (x) arrow.double.b mu', v$,
  ))),
  prooftree(rule(
    name: [IfTrue],
    $mu(x) = "true"$,
    $mu, e arrow.double.b mu', v'$,
    $mu, "if" (x) { e } "else" { e' } arrow.double.b mu', v'$,
  )),
  prooftree(rule(
    name: [IfFalse],
    $mu(x) = "false"$,
    $mu, e' arrow.double.b mu', v'$,
    $mu, "if" (x) { e } "else" { e' } arrow.double.b mu', v'$,
  )),
  prooftree(rule(
    name: [While],
    $mu, "if" (e) { e' ; "while"(e) {e'} } arrow.double.b mu', ()$,
    $mu, "while" (e) {e'} arrow.double.b mu', ()$,
  )),
)

#let big-step-array = rule-set(
  prooftree(rule(
    name: [Vec],
    $mu, [] arrow.double.b mu, []$,
  )),
  prooftree(rule(
    name: [Push],
    $mu."push"(X, y) = mu'$,
    $mu, X."push"(y) arrow.double.b mu', ()$,
  )),
  prooftree(rule(
    name: [Pop],
    $mu."pop"(X) = mu', v$,
    $mu, X."pop"() arrow.double.b mu', v$,
  )),
  prooftree(rule(
    name: [Index],
    $E(y) = i$,
    $E(x) = a$,
    $sigma(a) = [v_1, ... v_n]$,
    $i < n$,
    $sigma."copy"(v_i) = sigma', v'$,
    $E, sigma, x[y] arrow.double.b E, sigma', v'$,
  )),
)
