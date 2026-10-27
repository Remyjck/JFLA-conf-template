#import "../../../jfla-template.typ": jfla-template

#let OCamlPro = [OCamlPro]
#let Grenouille = [Grenouille]
#let flambda2 = [flambda2]

#let nopar(doc) = par(first-line-indent: 0em, doc)

#show raw.where(block: true): pad.with(left: 2em)

#show: jfla-template.with(
  title: [Grenouille: a Datalog engine \ embedded in OCaml],
  running-title: [Grenouille: Datalog in OCaml],
  authors: {
  let affil_INRIA = "Picube, INRIA Paris, France"
  let affil_IRIF = "IRIF, Université Paris Cité, France"
  let affil_OCamlPro = "OCamlPro, France"
  (
    (
      name: "Basile Clément",
      running-name: "Clément",
      email: "basile.clement@ocamlpro.com",
      orcid: "0000-0002-9126-0937",
      affiliation: (affil_OCamlPro,),
    ),
    (
      name: "Nathanaëlle Courant",
      running-name: "Courant",
      email: "nathanaelle.courant@ocamlpro.com",
      orcid: "0000-0002-8736-3060",
      affiliation: (affil_OCamlPro,),
    ),
    (
      name: "Scribe Scherer",
      running-name: "Scherer",
      email: "gabriel.scherer@inria.fr",
      orcid: "1234-5678-9012",
      affiliation: (affil_INRIA, affil_IRIF,),
    ),
  )
  },
  abstract: [
    We describe #Grenouille, a simple Datalog engine designed to be
    embedded within OCaml programs. #Grenouille was written as part of
    the #flambda2 optimizer for the OCaml compiler, so that
    a home-made points-to analysis implemented in OCaml could be
    replaced by a simpler and more efficient Datalog
    implementation. We describe a combination of implementation
    choices that leads to a simple yet efficient Datalog
    implementation, with a direct, convenient, type-safe embedding
    inside OCaml programs.
  ],
  jfla-numbering: 36,
  review-mode: true,
  lang: "en",
)

// override JFLA's preference to use the glorious author-year format
#set cite(style: auto)

= Introduction

The #flambda2 project is an optimizing middle-end for the O(x)Caml
compiler, developed by #OCamlPro and Jane Street. In particular it
contains an optimization pass called the _reaper_, responsible for
detecting and removing unused code and data fields via a points-to
analysis of the whole compilation unit.

The first iteration of this points-to analysis was implemented
directly in OCaml within the compiler, but it proved difficult to
write, read and evolve over time. The second iteration was done by
introducing a Datalog engine within the #flambda2 project, to
implement the analysis in Datalog, following a long tradition of
Datalog for global compiler analysis and optimizations (@soufflé). The
resulting implementation is more precise than the first iteration,
easier to write, read and evolve, and also faster.

In the present article we describe the design and implementation of
#Grenouille, this Datalog engine designed to be embedded within OCaml
programs. #Grenouille has been extracted as a stand-alone library and
would be usable by other OCaml projects. (Caveat: the authors are
mostly working on #flambda2 and will dedicate only a moderate amount
of effort to third-party users.)

We claim the following contributions:

1. A reusable Datalog engine, Grenouille, embedded in OCaml. The exposed API is well-typed.

2. A brief report on Grenouille's integration within the `flambda2` compiler optimizer, improving both expressivity and performance compared to the manually-defined analyses it replaced.

3. A combination of existing implementation techniques for a simple yet reasonably-efficient in-memory implementation of Datalog.

==== Implementation
The implementation of Grenouille is available at #link("https://codeberg.org/bclement-ocp/grenouille")[https://codeberg.org/bclement-ocp/grenouille].

==== AI statement
No AI tools were involved in the writing of the present article. The implementation of Grenouille is extracted from the OxCaml repository, on which AI tools are routinely used for code refactoring across the codebase, including cosmetic changes touching Grenouille (LLM-assisted reformatting of code comments). All other implementation tasks were conducted by human authors (the two first authors of the paper), without AI assistance.

// // (Gabriel) not yet!
//
// 4. An empirical evaluation of the performance of Grenouille on relatively simple Datalog programs.

= Datalog recap

Datalog is a logic-programming language. If you have seen some Prolog, then you already know Datalog, because it is a strict subset with simpler semantics. For example, the following program defines a predicate `edge(X, Y)` and populates it with the description of a very simple graph, and a predicate `path(X, Y)` which is the transitive closure, computing reachability in the graph.

#set raw(lang: "c")

// Note (Gabriel): I use `c` as the highlighting language for Datalog examples, as it gives non-bad results.
```c
edge(foo, bar). edge(foo, foo). edge(bar, baz).

path(X, Y) :- edge(X, Y).
path(X, Z) :- path(X, Y), edge(Y, Z).
```

The three facts on the first line provide concrete data about the `edge` relation; typically this part is replaced by a directive to read the data from the filesystem, or in an embedded Datalog program it is constructed programmatically. Then we define the `path` relation: two values are related by `path` when they are already related by `edge`, or transitively `path(X, Z)` holds when `path(X, Y)` holds and `edge(Y, Z)` holds.

Prolog typically has a top-down evaluation model where the program rules can be read as function definitions that break a user-provided goal into subgoals: adding rules is immediate, and a user query starts a recursive search. In contrast, Datalog typically has a bottom-up evaluation model where the implementation computes the set of all derivable facts, each rule can be understood as populating the database of facts: adding rules creates and popoulates new tables/relations in the database, and user queries merely traverse the already-built database. Many of the Datalog implementation terminology comes from the database literature, for example we say that the definition of the rule `path(X, Y), edge(Y, Z)` performs an equi-join on `Y`; arbitrary Datalog definitions raise the question of "join order" selection, which corresponds to database query optimization.

For a concrete example, suppose a minimalist programming languages of mutable variables and records with fields:

$
   & x, y, z dots && & #h(3em) & "variables"
   \
   & f, g dots && && "record fields"
   \
   & i ::= && && "instruction" \
   &       &|& x = y && "variable assignment" \
   &       &|& x = y.f && "field load" \
   &       &|& x.f = y && "field store" \
   &       &|& x = #raw("{") f_1 = x_1; thick dots; thick f_n = x_n #raw("}") && "record allocation" \
$

The following program, a sequence of instructions, creates an empty records in `x`, stores it as a field of `z` and then reads it again as `y`: \ #h(1fr) `x = {}; z = {f = x}; y = z.f` #h(1fr)

A simple points-to analysis implemented in Datalog could be defined as follows. First, write a function that takes the AST of the program to analyse, and populate the database with the following facts:

- for $x = y$, generate the fact `code_assign`$(x, y)$.
- for $x = y.f$, generate the fact `code_load`$(x, y, f)$.
- for $x.f = y$, generate the fact `code_store`$(x, f, y)$.
- for $x = { f_1 = y_1; f_2 = y_2; ... }$, pick a fresh constant $#raw("v")$ and generate the facts
  `code_alloc`$(x, #raw("v"))$ and then `code_store`$(x, f_1, y_1)$, `code_store`$(x, f_2, y_2)$, etc.

On top of these basic `code_foo` relations reflecting the program syntax, we can then define our points-to analysis:

```c
// the variables X and Y may refer to the same value (record)
may_alias(X, Y) :-
  may_point_to(X, V),
  may_point_to(Y, V).

// the variable X may point to the value V
may_point_to(X, V) :- code_alloc(X, V).
may_point_to(X, V) :- assign(X, Y), may_point_to(Y, V).

// the variable X may receive the value of the variable Y
assign(X, Y) :- code_assign(X, Y)
assign(X, Y) :-
  code_store(Z1, F, Y),
  may_alias(Z1, Z2),
  code_load(X, Z2, F).
```

A quick remark on the syntax, as it gets a bit confusing. `X` in a datalog program is a variable bound at the level of the rule, which can be instantiated by any concrete value. Lowercase names `x`, `foo` are datalog constants or predicate names; we also use `x` for concrete variables in user programs, and for each concrete program variable we use a datalog constant of the same name.

For example, our program \ #h(1fr) `x = {}; z = {f = x}; y = z.f` #h(1fr) \ would see the following basic facts generated at the beginning of our analysis:
`code_alloc(x, v)`, `code_alloc(z, w)`, `code_store(z, f, x)`, `code_load(y, z, f)`.

When fed these basic facts, a datalog engine that has already received the points-to rules above would then generate new facts, until a fixpoint is reached:

1. From the basic facts, the rules can derive two new facts: `may_point_to(x, v)`, `may_point_to(z, w)`.
2. From these new facts, we can in turn derive: `may_alias(x, x)`, `may_alias(z, z)`.
3. This is enough to derive `assign(x, y)` because we have all three of `code_store(z, f, x)`, `may_alias(z, z)` and `code_load(y, z, f)`.
4. At this point we can derive `may_point_to(y, v)` via the second `may_point_to` rule.
5. Finally we derive `may_alias(x, y)` and `may_alias(y, x)`.
6. No more new facts can be derived.

A compiler or program analyzer could then query the Datalog engine to find all variables that can alias `x`, for example.

At this point you may wonder how function calls would be handled, and whether two different calls would use the same Datalog constants for the variables in the function body, polluting the analysis. The answer is "it depends": analyses can be _context-sensitive_, in which cases an extra parameter is threaded through all rules that describes an abstraction of the current runtime context, which will typically differ between two distinct calls to the same function. Increasing precision in this way can also considerably increase analysis time.

= A Grenouille example

Let us now revisit this example of simple points-to analysis; instead of standard Datalog syntax we will write the program embedded into OCaml code using the #Grenouille library.

First we define a type for instructions and programs in our toy language.

```ocaml
(* ast.ml *)
module Var = Utils.Counter (struct let name = "variable" end) ()
module Field = Utils.Counter (struct let name = "field" end) ()
module Val = Utils.Counter (struct let name = "val" end) ()

type instruction =
  | Assign of Var.t * Var.t
  | Load of Var.t * Var.t * Field.t
  | Store of Var.t * Field.t * Var.t
  | Alloc of Var.t * ((Field.t * Var.t) list)

type prog = instruction list
```

The functor `Utils.Counter(Name)()` returns a new module with a private type `t`, internally represented by integers, and a way to generate fresh elements of this type.

We will use these modules `Var`, `Field` and `Val` to create modules representing well-typed Datalog relations on these types (as a mnemonic we use `X` for variables, `F` for fields and `V` for values). In comments we explain which Datalog predicates will have each relation type.

```ocaml
module XXF = Datalog.Schema.Relation3 (Var) (Var) (Field) (* code_load *)
module XFX = Datalog.Schema.Relation3 (Var) (Field) (Var) (* code_store *)
module XX = Datalog.Schema.Relation2 (Var) (Var) (* code_assign, assign, may_alias *)
module XV = Datalog.Schema.Relation2 (Var) (Val) (* code_alloc, may_point_to *)
```

We create the relations/predicates of our example using those modules, in a submodule `Rel`. In a module `Atom` we also define currified helper functions to create Datalog atoms (terms) such as `code_assign(x, y)` from these relations.#footnote[It would probably be possible to automate the construction of the currified helpers via more generic programming in the `Datalog.Schema.RelationN` functors.]

```ocaml
module Rel = struct
  let code_assign = XX.create ~name:"code_assign"
  let code_load = XXF.create ~name:"code_load"
  let code_store = XFX.create ~name:"code_store"
  let code_alloc = XV.create ~name:"code_alloc"

  let may_alias = XX.create ~name:"may_alias"
  let may_point_to = XV.create ~name:"may_point_to"
  let assign = XX.create ~name:"assign"
end

module Atoms = struct
  let code_assign x y = Datalog.atom Rel.code_assign [x; y]
  let code_load x y f = Datalog.atom Rel.code_load [x; y; f]
  let code_store x f y = Datalog.atom Rel.code_store [x; f; y]
  let code_alloc x v = Datalog.atom Rel.code_alloc [x; v]
  let may_alias x y = Datalog.atom Rel.may_alias [x; y]
  let may_point_to x v = Datalog.atom Rel.may_point_to [x; v]
  let assign x y = Datalog.atom Rel.assign [x; y]
end
```

Remark: the literals such as `[x; y; y]` in the `Atoms` module are not standard-library lists, they are heterogeneous lists where each element may have a different type, and the type the list carries the list of types of each of its elements. This magic is obtained in OCaml by combining GADTs, type-directed constructor disambiguation, and the arcane ability to redefine the constructors `[]` and `(::)`. Such heterogeneous lists are used in several places in #Grenouille -- and also, for example, in the `Printf.lprintf` function in the OCaml 5.5 standard library.

We are now all set, and can define a function that populates the logic database with basic facts from a given program. Our representation of the logic database is persistent, so fact-adding code explicitly passes around a `db` accumulator for the logic database.

```ocaml
let add_basic_facts db (prog : Ast.prog) =
  let add db fact args = Datalog.add_fact fact args db in
  List.fold_left (fun db ->
        function
    | Ast.Assign (x, y) -> add db Rel.code_assign [x; y]
    | Ast.Load (x, y, f) -> add db Rel.code_load [x; y; f]
    | Ast.Store (x, f, y) -> add db Rel.code_store [x; f; y]
    | Ast.Alloc (x, l) ->
      let v = Val.fresh () in
      let db = add db Rel.code_alloc [x; v] in
      List.fold_left (fun db (f, y) -> add db Rel.code_store [x; f; y]) db l
  ) db prog
```

We then defines the rules of the points-to analysis, embedded in the OCaml program:

```ocaml
let rules =
  let open! Datalog in
  let open Atoms in
  Schedule.saturate [
    compile ["x"; "y"; "v"] (fun [x; y; v] ->
      where [may_point_to x v; may_point_to y v]
        (deduce (may_alias x y)));
    compile ["x"; "v"] (fun [x; v] ->
      where [code_alloc x v]
        (deduce (may_point_to x v)));
    compile ["x"; "y"; "v"] (fun [x; y; v] ->
      where [assign x y; may_point_to y v]
        (deduce (may_point_to x v)));
    compile ["x"; "y"] (fun [x; y] ->
      where [code_assign x y]
        (deduce (assign x y)));
    compile ["z1"; "z2"; "x"; "f"; "y"] (fun [z1; z2; x; f; y] ->
      where [code_store z1 f y; may_alias z1 z2; code_load x z2 f]
        (deduce (assign x y)))
  ]
```

The first rule can be read as: for each `x`, `y`, and `z`, whenever it is the case that `may_point_to(x, v)` and `may_point_to(y, v)`, you can deduce `may_alias(x, y)`. This is more verbose than the Datalog syntax \ #h(1fr) `may_alias(X, Y) :- may_point_to(X, V), may_point_to(y, V).` #h(1fr) \ but it remains reasonably readable. Fundamentally it remains a declarative description of the analysis, more modular and thus easier to evolve than direct attempt at implementing it by hand.

// Q (Nathanaëlle): Dans flambda, on introduit quelques points de syntaxe qui rendent ça beaucoup plus facile à écrire : `let (%) = Datalog.atom` peut éventuellement éliminer la néccessité du module `Atom`, `let (let$) = Datalog.compile` et `let (==>) hyps head = where hyps (deduce head)` feraient que les règles seraient de la forme : `let$ [x; y] = ["x"; "y"] in [ code_assign%[x; y] ] ==> [ assign%[x; y] ]`. Est-ce qu'on veut le présenter de cette façon, ou pas trop ?
//
// A (Gabriel): je trouve l'exemple plus clair sans le sucre syntaxique un peu magique, et comme on ne montre plus les "vrais" bouts de code de ta section le fait d'introduire le sucre syntaxique est moins utile. (Je me suis tâté pour le `foo%[x; y]`, mais j'avais peur de donner mal à la tête.

We then define a function ```ocaml run_analysis```, to run the full analysis on a given program, and a function ```ocaml may_alias result x y``` that queries the result of the analysis to tell if two given variables may alias.

```ocaml
let run_analysis (prog : Ast.prog) =
  let db = Datalog.empty in
  let db = add_basic_facts db prog in
  let db = Datalog.Schedule.run rules db in
  db

let may_alias result x y =
  Option.is_some (XX.find_opt [x; y] (Datalog.get_table Rel.may_alias result))
```

Finally we can build our example program, run the analysis on it, and tell whether `x` and `y` may or may not alias:

```ocaml
let x, y, (prog : Ast.prog) =
  let open Ast in
  let x, y, z = Var.fresh (), Var.fresh (), Var.fresh () in
  let f = Field.fresh () in
  x, y, [
    (* x = {} *)      Alloc (x, []);
    (* z = {f = x} *) Alloc (z, [(f, x)]);
    (* y = z.f *)     Load (y, z, f);
  ]

let db = run_analysis prog

let () =
  if may_alias db x y then
    print_endline "In this example, x and y may be aliases."
  else
    print_endline "In this example, x and y cannot be aliases."
```

Running this program prints, as intended:

```
In this example, x and y may be aliases.
```

(The output changes if the ```ocaml Load``` instruction at the end of the example program is commented out.)

= Using Grenouille in the #flambda2 optimizer

The original motivation for the development of Grenouille was to replace an
existing hand-written analysis in the #flambda2 compiler, with the goal of
making it easier to extend without sacrificing performance.

Rigorously comparing performance is not obvious as the compiler
evolved since the analysis was ported to Grenouille, and the analysis
itself become more complex and more powerful. To perform a comparison,
we have extracted the old hand-written analysis and integrated it in
the current version of the #flambda2 compiler in order to compare its
original implementation, the first conversion to Datalog, and the
current version of the analysis that has more features, using the
current implementation of Grenouille.

During the compilation of a fixed revision of the OxCaml compiler, the
original implementation took 5.8s of total analysis time, while its
conversion to Datalog (computing the exact same output) is taking
3.4s. This is about 40% faster.

On the other hand, the current version of the analysis, which is much
more complex (in particular, the initial version of the analysis did
not perform inter-procedural analyses) is taking about 50s. Extending
the analysis to support more precise and complex reasoning was made
possible in large part thanks to the analysis being written using
Datalog. Declarative languages can do simple and fast, or complex and
slower.

= Implementing Grenouille

== High-level interface: a shallow embedding of Rules and Queries

The surface level of Grenouille is a shallow embedding of Datalog
rules and queries. It is inspired by SQR @sqr, a tagless-final
presententation of SQL queries. In SQR, the internal representation of
a query is given by a series of `foreach` quantifiers
(corresponding to `FROM` fragments in SQL), `where` guards, and
finally a `yield` result/effect. For example:

#h(1fr) $"foreach" (e_1 <- q_1), "foreach" (e_2 <- q_2), "where" p_1, "where" p_2, "where" p_3, "yield" e$ #h(1fr)

Our shallow embedding offer a similar interface, building terms that look like

#h(1fr) $"foreach" X, "foreach" Y, "where" a_1, "where" a_2, "where" a_3, ["yield" a | "deduce" d]$ #h(1fr)

with the following differences:

- The SQR `foreach` draws from a table or sub-queries, whereas the
  `foreach` of Grenouille creates an undetermined Datalog inference
  variable.

- A SQR `where` guard is a boolean expression, whereas Grenouille
  guards contain arbitrary Datalog atoms $a$ which have the
  operational effect of binding their inference variable arguments.

- Datalog programs accept two kind of terminating effects:
  $("yield" e)$ builds a Datalog query that iterates over elements of
  interest, and $("deduce" a)$ builds a Datalog rule, which populates
  the database with the additional atom $a$ -- in fact a conjunction
  $("deduce" (a_1 and a_2 and dots))$ is supported, so rules can have
  several simultaneous conclusions.

Remark: database languages does not necessarily need such
a distinction between queries and table-constructing operations,
as a query can also be materialized into a table. The distinction
preserves a simpler operational reading, where it is clear that rules
populate the database and logic fact and queries merely read from
it. Compiler analyses are written by experts that tend to keep
a detailed operational understanding of their Datalog programs, and
prefer a simpler and more predictable performance model.

== Data structures: Lexicographically-sorted representation of tables

The central data representation choice in Grenouille is to use
a lexicographically-sorted representation of tables/relations. For
example the set of derived facts in a relation `assign(X, Y)` will be
represented as a sorted balanced tree of values for `X`, where each
element `x` in the tree is paired with a sorted balanced tree of
values `y` such that `assign(x, y)` holds. A ternary representation
uses a balanced tree with balanced trees of balanced trees at the
leaves, etc.

Currently Grenouille only allows value types that are sub-types of
integers (in OCaml, `private int`), and it uses an efficient
implementation of Patricia tries for integer-indexed sorted balanced
trees. In our earlier example, `Var` and `Field` and `Val` were all
different types -- mixing them up in a query would result in a type
error. Restricting facts to immediate values it is not imposed by
the design, Grenouille could support arbitrary OCaml values equipped
with a comparison function in more general (and less efficient)
balanced search trees.

Remark: This choice follows the Datalog tradition of having a "flat"
space of base values, typically represented as just integers. It is
common in embedded-Datalog programs to store richer values inside
global dynarrays, and store their indices in the Datalog relations;
#flambda2 does this, which explains why Grenouille users have not yet
needed non-immediate columns.

Finally, the implementation of Patricia tries that we use is
persistent. Again, this is not strictly necessary, but it simplifies
implementation and debugging, at acceptable performance cost.

== Leapfrog joins: efficient n-way intersections

To answer a query or apply a rule, we need to compute intersections. Consider our example rule:

#h(1fr) ```c may_point_to(X, V) :- assign(X, Y), may_point_to(Y, V).``` #h(1fr)

Given the facts currently in the `assign(X, Y)` and `may_point_to(Y, V)` relations, we want to deduce new facts `may_point_to(X, V)`. The `assign` relation is stored in a trie of tries, and we want to take (morally) its "second column", intersect it with the "first column" of the $#raw("may_point_to")$ relation: each `y` that belongs to the intersection satisfies both `assign(x, y)` an `may_point_to(y, v)` for some `x` and `v`, and we deduce `may_point_to(x, v)`.

To efficiently compute the intersection of columns -- more precisely, the equi-join of tables along some of their columns -- we use the "leapfrong join" algorithm @leapfrog. For each value `x` in the first column of `assign` (a trie of tries), there is a sub-trie `assign[x]` of second-column values. We traverse this sub-trie in lockstep with the $#raw("may_point_to")$ trie of trie. Leapfrog join does this lockstep traversal. Its state is a pair $(y_1, y_2)$ of $y$ values coming from both tries. If $y_1 = y_2$, we have found an element in the intersection. If $y_1 < y_2$, we advance in `assign[x]`, jumping to the next element equal to $y_2$ or greater -- the frog leaps until $y_2$. Conversely if $y_1 > y_2$ we advance in `may_point_to`. Tries, and more generally balanced search trees, can implement a "skip up to $v$" operation in complexity $O(log n)$, so this gives an efficient algorithm. In our example we have a binary equi-join (a binary intersection), but this approach scales to an efficient $n$-way join: maintain a tuple $(y_1, dots, y_n)$ and advance in the same fashion. If a rule has four relations depending on $Y$ we perform a single four-way join.

== Leapfrog trie join: a cascade of leapfrog joins

The novel contribution of @leapfrog was not the leapfrog-join algorithm for intersection, which was long already known under less evocative names, but the way that we can scale this approach from joining on a single column (possibly across several relations) to joining along several columns in turn. Consider for example our last rule:

#h(1fr) ```c assign(X, Y) :- code_store(Z1, F, Y), may_alias(Z1, Z2), code_load(X, Z2, F).``` #h(1fr)

In this case we need three equi-join on `Z1`, `Z2` and `F`. Let us assume for now that we have decided to do these joins in exactly this order. The join on `Z1` is exactly a leapfrog join between the first columns of `code_store` and `may_alias` as we described before; we do not materialize the intersection as a new table, but merely traverse it in order. For each concrete value `z1` we then want to join the `Z2` values found in `may_alias[x1]` with the second column of `code_load`. To access this second column, we have to first iterate over the first `X` column of `code_load`: for each concrete value `x`, we can join `may_alias[z1]` with `code_load[x]` to bind `Z2`. For any `z2` in this (leapfrog) join, we can join `code_store[z1]` and `code_load[x][z2]` to bind `F`, and finally iterate over `code_load[x][z2][f]` for `Y`.

The leapfrog trie join algorithm computes this traversal order dynamically, from the chosen variable order `[Z1; X; Z2; F; Y]`, under the condition that the variable arguments of each atom in the rule are in strictly increasing order for the global variable ordering. For example, `[Z1; Z2; F; X; Y]` would not be a valid order as `code_load(X, Z2, F)` uses `X` before `Z2`.

The algorithm maintains a list of sub-tries, one for each atom in the rule. A sub-trie can be identified by a path of keys already chosen: for example the sub-trie `code_store[z1][f]` of `code_store` is at path `[z1][f]`. We say that the sub-trie on this example is "open on the column `Y`" -- the keys of this sub-tries are values for the column `Y`. Initially the traversal state starts from the trie of each atom in the rule (`code_store`, `may_alias`, `code_load`), with an empty path -- they are open on their first variable. Then the algorithm proceeds as follows, informally:

- for the next variable X in variable order
  - gather the list of all X-subtries, that is, sub-tries in the traversal state that are open on the column X
  - iterate on the X-subtries using leapfrog join; for each shared value `x` in the iteration, replace each X-subtrie in the traversal state by its sub-subtrie at path `[x]`:
    now the subtrie is open on the next variable.
    - iterate recursively on the following variables in the global order

On the example that we gave previously, running this algorithm with variable order `[Z1; X; Z2; F; Y]` gives a traversal order that can be described by the following pseudo-code:

```code
for z1 in may_alias ⨝ code_store:
  for x in code_load:
    for z2 in code_load[x] ⨝ may_alias[z1]:
      for f in code_load[x][z2] ⨝ code_store[z1]:
        for y in code_store[z1][f][y]:
          deduce assign(x, y)
```

Leapfrog trie join is a Worst-Case Optimal (WCO) join algorithm: its runtime is bounded by the worst-case output size (for any choice of input relations) of the query.

_Related Work:_ The set of all sub-tries on a given variable can be precomputed before the traversal starts, giving an efficient algorithm to iterate on all tuples in the query. François Pottier has an elegant (unpublished) recursive implementation, to which we refer the curious reader: #link("https://github.com/fpottier/ogre/blob/81d0501271bb485fba4f4ead8f2cb020a6c4dc5e/src/LeapfrogTrieJoin.ml")[github/fpottier/ogre:src/LeapfrogTrieJoin.ml]. This implementation uses an imperative interface (advancing into a subtrie is a mutation), and the values of the tries are untyped (they all share a single `key` type, whereas we track different OCaml types for different columns of our relations).

=== Extending Trie Join with "checked" columns

Grenouille implements an extension of this approach, which relaxes the condition that the variable of each atom must be in strictly increasing order. Still with our \
#h(1fr) ```c assign(X, Y) :- code_store(Z1, F, Y), may_alias(Z1, Z2), code_load(X, Z2, F).``` #h(1fr) \
example, consider the variable ordering `[Z1; Z2; X; F; Y]`. The assumption `code_load(X, Z2, F)` is not strictly-increasing as `X` is before `Z2`.

The relaxation can be described as follows:
- For each assumption, each variable is either in "binding" position, which must be strictly increasing for the global variable order, or in "checking" position, which are unrestricted. If we write `?X` for a binding position and `=X` for a checking position, the choice of positions `code_load(?X, =Z2, ?F)` would be compatible with the global order `[Z1; Z2; X; F; Y]`.
- All variables must occur at least once in binding position in the atoms of the rule/query.

In the traversal algorithm for the variable order `[Z1; Z2; X; F; Y]`, things change when we arrive to the variable `X`. The traversal state is `code_store[z1]`, `may_alias[z1][z2]`, `code_load` for some given values `z1`, `z2`. At this point we iterate (as before) over all `x` in the trie `code_load` (a unary equi-join), and the traversal state becomes `code_store[z1]`, `may_alias[z1][z2]`, `code_load[x]`. Before continuing the traversal recursively on the variable `F`, we do an extra step, which is to look for subtries that would be open on a column in "checking" mode: indeed, `code_load[x]` is on the second colum of the atom `code_load(?X, =Z2, ?F)`, which is `Z2` in checking mode. We check whether our current value for the column `Z2`, the aptly-named `z2`, is present in the trie `code_load[x]`. If it is, we immediately advance to the subtrie `code_load[x][z2]`, and continue checking for columns in checking mode. If it is not, we skip this iteration step for the column `X`, and move directly to the next value in `X`. When we are done with these checks, all sub-tries must be open on a variable in binding position, and we continue to `F` as before.

In pseudo-code, this general algorithm gives the following traversal on our example:

```code
for z1 in may_alias ⨝ code_store:
  for z2 in may_alias[z1]:
    for x in code_load:
      if z2 not in code_load[x]: continue
      for f in code_load[x][z2] ⨝ code_store[z1]:
        for y in code_store[z1][f][y]:
          deduce assign(x, y)
```

The new part is ```code if z2 not in code_load[x]: continue```, which skips the current iteration.

(We suspect that this relaxation does not preserve worst-case optimality.)

_Remark:_ One somewhat-common situation where this relaxation is useful is when an atom may use a variable twice (`foo(X, Y, X)`) -- no order can be strictly increasing. This special case is desscribed in @leapfrog.

== Compilation rather than interpretation

In the sections above we presented pseudo-code that corresponds, informally, to the control flow of a given execution of (relaxed) leapfrog trie join on our example. They are, in fact, not just pseudo-code fragments. Instead of _interpreting_ the leapfrog trie join traversal, our implementation _compiles_ it, generating a query plan that gets compiled to a custom bytecode. The pseudo-code fragments we included in our examples is (almost) exactly the plans generated by our planner. The specific bytecode format we use was inspired by the SQLite bytecode.

_Remark:_ naively one could believe that since most of the time is spent in library calls such as leapfrog join, the interpretation overhead will be neglectible. But the trie join is a recursive procedure that traverses each relevant sub-trie of the input tables in turn: towards the last columns we may traverse a very large number of very small subtries, and the constant traversal overhead becomes significant.

== Query planning: the art of not doing it

The last missing piece for a decent Datalog optimization is to choose a good variable order, trying to iterate on the most selective variables first. Just like for SQL queries, choosing the iteration order, or _query optimization_, is the hard part. Our solution is to not do it: Grenouille asks the user to provide an iteration order for each rule, and follows it directly. We assume that expert users can pick good iteration order themselves -- at least they have an easy control to optimize they queries if they notice performance issues.

In our running example \
#h(1fr) ```c assign(X, Y) :- code_store(Z1, F, Y), may_alias(Z1, Z2), code_load(X, Z2, F).``` #h(1fr) \
we remarked that the variable order `[Z1; X; Z2; F; Y]` is not compatible with the standard leapfrog trie join algorithm, due to the atom `code_load(X, Z2, F)` which inverts the order of `X` and `Z2`.

Instead of relaxing the order as we do, another approach would be to define a variant of the `code_load` relation with a different column order:

```c
code_load_ZFX(Z, F, X) :- code_load(X, Z, F).
assign(X, Y) :- code_store(Z1, F, Y), may_alias(Z1, Z2), code_load_ZFX(Z2, F, X).
```

This will result in the creation of an additional table `code_load_ZFX` (in database terms it is a _materialized_ view). In fact we also placed `X` after `F`, so the resulting query can be executed with the variable order `[Z1; Z2; F; X; Y]`. This variable order allows the engine to make the most use of the semi-naive evaluation described in the next section: `code_store` and `code_load_ZFX` are input relations and do not change during evaluation, so we want to start the iteration on variables `Z1` and `Z2` that appear in the `may_alias` relation that does change.

More complete implementations of Datalog could automatically generate the definition of `code_load_ZFX` from the proposed variable order, or at least implicitly replace `code_load` by `code_load_ZFX` in the query. (Some Datalog engines have a tendency to generate tries for all permutations of variable orders, leading to substantially larger space usage.)

For the time being, the approach of Grenouille of having user-provided iteration order is good enough. The relaxation of the variable-ordering conditions helps by allowing more orders for the same relations, without having to materialize reordered versions. The performance of the materialized version may be better, however, and it guarantees worst-case optimality.

== Semi-naive evaluation

We complete this bottom-up tour by mentioning that Grenouille implements semi-naive evaluation, the standard bottom-up implementation technique for Datalog programs. To get the idea of semi-naive evaluation, consider the following rule:

#h(1fr) ```c may_point_to(X, V) :- assign(X, Y), may_point_to(Y, V).``` #h(1fr)

This rule deduces new facts in `may_point_to` from already-known facts about `assign` and `may_point_to`. We can view this rule as a state-transformer $t$ that takes the set of known facts $A, M$ in both relations, and returns a new set of facts $M'$. The "naive" evaluation would be to compute the fixpoint of the following system:

$
  A_(i+1) & = A_i \
  M_(i+1) & = r(A_i, M_i)
$

This naive approach duplicates a lot of work; for example, at iteration step 3, there is no point in combining facts about `assign` and `may_point_to` that where deduced during iteration step 1, as their combination will already have been deduced during iteration step 2. Semi-naive evaluation avoids this duplication, at step 3 it combines (a) new facts about `assign` from step 2 with all known `may_point_to` facts, (b) all known `assign` facts with only new facts about `may_point_to` from step 2, and (c) new `assign` facts with new `may_point_to` facts. This corresponds to the following incrementalized system:

$
  A_(i+1) & = A_i union Delta A_(i+1) \
  M_(i+1) & = M_i union Delta M_(i + 1) \
  Delta M_(i+1) & = r(A_i, Delta M_i) union r(Delta A_i, M_i) union r(Delta A_i, Delta M_i)
$

In fact, thanks to the fact that $r(emptyset, M) = emptyset$, the definition of $Delta M_(i+1)$ can be simplified (in situations where no new `assign` facts are deduced, so $Delta A_i = emptyset$) into a simple loop $Delta M_(i+1) = r(A, Delta M_i)$ where each iteration never looks at the whole $M$. This is typical of rules that describe a sort of transitive closure, whose computation will itself behave like an efficient transitive closure.

The equality $r(emptyset, M) = emptyset$ always holds because Datalog queries and rules $r(X, Y, dots)$ are conjunctions of equi-joins, which are linear in each of their argument: $r(emptyset, M dots) = emptyset$ and $r(A union B, M dots)$ is $r(A, M dots) union r(B, M dots)$. The latter distributivity formula allows a further simplification of the incrementalized version above, grouping the two terms $r(A_i, Delta M_i)$ and $r(Delta A_i, Delta M_i)$ into $r(A_i union Delta A_i, Delta M_i)$, that is $r(A_(i+1), Delta M_i)$:

$
  Delta M_(i+1) & = r(Delta A_i, M_i) union r(A_(i+1), Delta M_i)
$

This transformation is important for relations with arity 3 or more, as it avoids a blowup in the number of sub-terms to compute. For example for $q(M, N, O)$ we have the incrementalization

$
  Delta Q_(i+1) & = q(Delta M_i, N_i, O_i) union q(M_(i+1), Delta N_i, O_i) union q(M_(i+1), N_(i+1), Delta O_i)
$

instead of

$
  Delta Q_(i+1) & = q(Delta M_i, N_i, O_i) \ & union q(M_i, Delta N_i, O_i) \ & union q(Delta M_i, Delta N_i, O_i) \ & union q(M_i, N_i, Delta O_i) \ & union q(Delta M_i, N_i, Delta O_i) \ & union q(M_i, Delta N_i, Delta O_i) \ & union q(Delta M_i, Delta N_i, Delta O_i)
$


/*
== Leftover from preparation notes (remove when section is done)

- lexicographically-sorted representation of tables
  (left-to-right column order; could be specified otherwise)

- rule planning: each rule has user-specified variable iteration order

  intuition: the relations used in a rule determine "preferred"
  partial orders on the rule variables; the user must choose a global
  order (on tables and rules) that avoids order-inversion.

  `rev_accessor` explicitly used for order-inversion in the rules that
  must go "up" the accessor relation.

   ```ocaml
   let$$ [base; base_use; relation; from; to_] =
     ["base"; "base_use"; "relation"; "from"; "to_"]
   in
   [ constructor ~base relation ~from;
     nontop_usages base base_use;
     rev_accessor ~base:base_use relation ~to_ ]
   ==> alias ~to_ ~from);
   ```

   The order in the let$$ variable declaration is almost automatically determined by the ordering of variables in the relations `constructor`, `nontop_usages` and `rev_accessor`. The only part left unforced by these calls is the order between `from` and `to_`. Basile remarks that in fact using `to_; from` would be better (the code could be improved slightly) to follow the order of `alias`.

  Gabriel would prefer to infer the order from the rule definitions, rejecting those that are order-ambiguous (a predicate can be used to disambiguate). Demonstration that `let$ base and$ base_use and$ relation ... = ...` could help reduce the repetition of variables.

- bytecode inspired by SQLite

- leapfrog trie join (efficient n-way intersection)

- persistent database

Notes on the source:
- cursor, something that iterates on a rule and compiles the plan to bytecode
- datalog.mli is a subset of flambda2_datalog.mli; just pretend that the latter is called datalog.mli and look at it

- the API exposes the type of the tables, for example

       module Relation2 (C1 : Column.S) (C2 : Column.S) :
         Relation
           with type keys = C1.t -> Relation1(C2).keys
            and type t = Relation1(C2).t C1.Map.t

   exposes C1.Map.t directly to the user.

- tests are currently on the flambda2 side
  https://github.com/oxcaml/oxcaml/blob/main/middle_end/flambda2/tests/api_tests/datalog.ml
*/

// = Performance

// == Compared to manually-implemented analyses


// == Compared to other Datalog engines

// Reasonably standard Datalog engines:
// - bddbddb
// - Soufflé
// - LogicBlox (proprietary, cannot compare)

// Experimental engines:
// - egglog
// - ddlog

// Other embedded engines:
// - Datafrog (Rust)
// - Datatoad (Frank McSherry, ...)
// - Ascent (Rust)
// - DataScript (Clojure)
// - Flix

// Other OCaml implementations:
// - https://github.com/c-cube/datalog

= Conclusion

This description of Grenouille is work-in-progress, in particular it would benefit from a performance comparison with existing datalog engines, for example: Soufflé @soufflé as the reference, Datafrog @datafrog as another simple embedded implementation, `datalog` @ocaml-datalog as the existing OCaml implementation, and Flan @flan as an implementation optimized for performance using staging.

The implementation of Grenouille could evolve to infer variable orders and/or order-reversing rules. We wish to avoid the complexity of implicit reorderings inserted by smart planners, but we could have a system when the variable order of each rule need not be given when it can be uniquely determined from its atoms, and only disambiguating annotations (which could sometimes provoke the synthesis of order-reversing tables) are required.

#bibliography(("grenouille.bib",), style: "./gasche-author-date.csl")
