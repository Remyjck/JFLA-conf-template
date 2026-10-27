#import "@preview/fletcher:0.5.8": diagram, edge, node

#diagram(
  cell-size: (2em, -2em),
  edge-stroke: 0.07em,
  spacing: 15pt,
  node(
    (1, -1),
    stroke: 1pt,
    [SmolScript],
    name: <smolscript>,
  ),
  node(
    (1, 0),
    stroke: 1pt,
    [SmolCore],
    name: <smolcore>,
  ),
  node(
    (2, 0),
    stroke: 1pt,
    [$"|-" p : tau$],
    name: <typing-ok>,
  ),
  node(
    (1, 0.8),
    stroke: 1pt,
    [$tack.not p$],
    name: <typing-fail>,
  ),
  // node(
  //   (3, -1),
  //   stroke: 1pt,
  //   $<<p, emptyset, emptyset>> attach(tr: *, -->) <<s, kappa, mu>> arrow.zigzag$,
  //   name: <exec-fail>,
  // ),
  node(
    (3, 0),
    inset: 10pt,
    stroke: 1pt,
    $& <<p, emptyset, emptyset>> \
    attach(tr: *, -->) & <<s, kappa, mu>> --> ... \
    --> & <<v, emptyset, mu'>>$,
    name: <exec-ok>,
  ),
  edge(<smolscript>, <smolcore>, "->", $|bullet|$),
  edge(<smolcore>, <typing-ok>, "->"),
  edge(<smolcore>, <typing-fail>, "->"),
  // edge(<typing-ok>, "t,r", "->"),
  edge(<typing-ok>, <exec-ok>, "->"),
)


