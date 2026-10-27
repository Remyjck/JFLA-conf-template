// Here are the rules of the Abstract Machine described in the article

#let rules-machine-core = (
  Const: $<< e, kappa, mu >>_e & --> && << c, kappa, mu >>_v && "with" e = c$,
  Pair: $<< (x, y), kappa, mu>> & --> && <<(v, v'), kappa, mu>>_v && "with" mu(x) = v, mu(y) = v'$,
  Var: $<< X, kappa, mu >>_e & --> && << v, kappa, mu >>_v && "with" mu(X) = v$,
  Op: $<< x + y, kappa, mu>>_e& --> && <<(n+m) in NN, kappa, mu>>_v && "with" mu(x) = n, mu(y) = m$,
  Call: $<< f(x), kappa, mu >>_e & --> &&
  << "let" y = x "in" e, kappa, mu >>_e &&
  "with" Sigma "|-" "fn" f(y) { e }$,
  Replace: $<< X."replace"(y), kappa, mu >>_e & --> &&
  << v, kappa, mu' >>_v && "with" mu."replace"(X, mu(y)) = mu', v space$,
  LetWait: $<< "let" x : tau = e "in" e', kappa, mu >>_e & --> &&
  << e, "let" x : tau = square "in" e' :: kappa, mu >>_e &&$,
  Let: $<< v, "let" x : tau = square "in" e' :: kappa, mu >>_v & --> &&
  << e', "drop"(x : tau) :: kappa, mu + x : v>>_e &&$,
  Drop: $<< v, "drop"(x : tau) :: kappa, mu >>_v & --> &&
  << v, kappa, mu \\ x >>_v &&$,
  SeqWait: $<<e; e', kappa, mu>>_e & --> &&
  <<e, (square; e')::kappa, mu>>_e &&$,
  Seq: $<<v, (square; e')::kappa, mu>>_e & --> &&
  <<e', kappa, mu>>_e &&$,
  While: $<< "while"(e){e'}, kappa, mu >>_e & --> &&
  << "let" z = e "in" "if"(z) \{e';"while"(e) && \{e'\}\}\), kappa, mu >>_e
  space "with" z "fresh"$,
  IfTrue: $<< "if"(x) { e } "else" { e' }, kappa, mu >>_e & --> &&
  << e, kappa, mu >>_e && "with" mu(x) = "true"$,
  IfFalse: $<< "if"(x) { e } "else" { e' }, kappa, mu >>_e & --> &&
  << e', kappa, mu >>_e && "with" mu(x) = "false"$,
)

#let rules-machine-core = $#for (name, rule) in rules-machine-core [
  // #place(smallcaps(name))
  // $ #rule && #place(dy: -1.8em, dx: -5.1em, [#smallcaps[#name]]) \ \ $
  $ #rule && (#name) \ $
]$

#let rules-machine-array = (
  Vec: $<<[], kappa, mu>>_e & --> && <<[], kappa, mu>>_v &&$,
  Push: $<< X."push"(y), kappa, mu>> & --> && <<(), kappa, mu'>>_v && "with" mu."push"(X, y) = mu'$,
  Pop: $<< X."pop"(), kappa, mu>> & --> && <<v, kappa, mu'>>_v && "with" mu."pop"(X) = mu', v$,
)

#let rules-machine-array = $#for (name, rule) in rules-machine-array [
  $ #rule && (#name) \ $
]$

#let rules-machine-tail-call = (
  CopyTC: $<<f_t (x), kappa, mu>> & --> && <<f_t (v), kappa, mu>>&&"with" mu(x) = v$,
  DropTC: $<<f_t (v), "drop"(x) :: kappa, mu>> & --> && <<f_t (v), kappa, mu \\ x>> &&$,
  CallTC: $<<f_t (v), kappa, mu>> & --> && << "let" y = v "in" e, kappa, mu>> && "with" Sigma "|-" "fn" f (y) {e}$,
)

#let rules-machine-tail-call = $#for (name, rule) in rules-machine-tail-call [
  // $ & (#name) space & #rule \ $
  $ #rule && (#name) \ $
]$

