#import "@preview/curryst:0.6.0": prooftree, rule, rule-set

#let syntax-memory = $
  & v = c | (v, v) && "(Valeur)" \
  & mu = emptyset | mu + x : v && "(Mémoire)" \
  & mu, e arrow.double.b mu, v && "(Jugement grand pas)" \
  & kappa = emptyset | "let" x = square "in" e :: kappa && "(Pile de continuations)" \
  & #h(1.9em) | square; e :: kappa | "drop"(x : tau) :: kappa \
  & s = e | v && "(État d'exécution)"\
  & <<s, kappa, mu>> = <<e, kappa,mu>>_e | <<v, kappa, mu>>_v && "(Configuration d'exécution)" \
  & << s, kappa, mu>> space --> space << s, kappa, mu>> && "(Étape petit pas)" \
$

#let drop-rules = rule-set(
  prooftree(rule(
    $x != y$,
    $mu \\ x = mu'$,
    $(mu + y : v)\\ x = mu' + y : v$,
  )),
  prooftree(rule(
    $(mu + x : v)\\ x = mu$,
  )),
)
#let indexing-rules = rule-set(
  column-gutter: 1em,
  prooftree(rule(
    name: [Eq],
    $(mu + x : v)(x) = v$,
  )),
  prooftree(rule(
    name: [Neq],
    $x != y$,
    $mu(x) = v'$,
    $(mu + y : v)(x) = v'$,
  )),
  prooftree(rule(
    name: [Fst],
    $mu(X) = (l, r)$,
    $mu(X."fst") = l$,
  )),
  prooftree(rule(
    name: [Snd],
    $mu(X) = (l, r)$,
    $mu(X."snd") = r$,
  )),
)

#let replace-rules = rule-set(
  row-gutter: 1em,
  box(width: 120pt, prooftree(rule(
    $mu(X) = (l, r)$,
    $mu."replace"(X, (v, r)) = mu', (v',r)$,
    $mu."replace"(X."fst", v) = mu', v'$,
  ))),
  box(width: 120pt, prooftree(rule(
    $mu(X) = (l, r)$,
    $mu."replace"(X, (l, v)) = mu', (l,v')$,
    $mu."replace"(X."snd", v) = mu', v'$,
  ))),
  prooftree(rule(
    $x != y$,
    $mu'."replace"(x, v) = mu'', v'$,
    $(mu' + y : v)."replace"(x, v) = mu'' + y : v, v'$,
  )),
  prooftree(rule(
    $mu = mu' + x : v'$,
    $mu."replace"(x, v) = mu' + x : v, v'$,
  )),
)

#let push-rules = rule-set(
  prooftree(rule(
    $mu(X) = [v_1, ..., v_n]$,
    $mu."replace"(X, [v_1, ..., v_n, v]) = mu', \_$,
    $mu."push"(X, v) = mu'$,
  )),
)
#let pop-rules = rule-set(
  prooftree(rule(
    $mu(X) = [v_1, ..., v_n]$,
    $mu."replace"(X, [v_1, ..., v_(n-1)]) = mu', \_$,
    $mu."pop"(X, v) = mu', v_n$,
  )),
)
