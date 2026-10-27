#import "../../../jfla-template.typ": *

#show: jfla-template.with(
  title: [Gestion de la mémoire sans asynchronie d'un langage de script],
  authors: (
    (
      name: "Paul Adam",
      running-name: "Paul A.",
      affiliation: "ENS Rennes, Rennes, 35000, France",
    ),
    (
      name: "Alan Schmitt",
      running-name: "Alan S.",
      affiliation: "INRIA, Rennes, 35000, France",
    ),
    (
      name: "Martin Quinson",
      running-name: "Martin Q.",
      affiliation: "IRISA, Rennes, 35000, France",
    ),
  ),
  abstract: [
    Nous présentons ici la formalisation d'un langage impératif statiquement
    typé nommé SmolScript. Son objectif est de pouvoir être utilisé sur du
    matériel embarqué tout en ne gérant pas manuellement la mémoire, que ce soit
    explicitement ou avec des annotations de code. À la place, nous proposons
    d'inférer statiquement les allocations et libérations mémoires. Pour plus de
    prédictibilité, nous évitons tout partage mémoire à l'aide d'une approche
    copy-on-read qui copie chaque variable à sa lecture. Nous définissions dans
    ce papier la syntaxe, la sémantique et le système de type du langage
    SmolScript. Le copy-on-read nous permet d'éviter l'usage d'un ramasse-miette
    asynchrone. Un problème potentiel de notre approche est la forte
    consommation mémoire liée aux copies mémoires. Nous présentons une première
    optimisation pour les appels terminaux dans ce système et une inférence de
    la consommation mémoire d'un programme.

    Nous définissons formellement SmolScript un langage impératif de script avec
    la preuve de correction de son système type vis-à-vis de sa sémantique pour
    ensuite présenter une extension permettant d'allouer dynamiquement de la
    mémoire puis une optimisation des appels terminaux et enfin une inférence
    statique de la consommation mémoire d'un programme.
  ],
  jfla-numbering: 38,
  review-mode: false,
  lang: "fr",
)

// Datetime to know when the document has been generated
// It does not affect layout
#place(dx: 13em, dy: -45em, text(gray, 30pt)[#datetime.today().display()])

// Packages Import
#import "@preview/zebraw:0.6.3": zebraw
#import "@preview/curryst:0.6.0": prooftree, rule, rule-set
#import "styles.typ": style-template
#show: style-template

// Useful Functions

#let am(content) = link(<figure:abstract-machine>, content)
#let tp(content) = link(<figure:typing-rules-smolcore>, content)

= Introduction <section:introduction>

// bien montrer la tension du problème

Cet article s'inscrit dans le projet de recherche SmolPhone @paturel-smolphone
qui étudie le développement d'un smartphone _low-tech_. Low-tech signifie ici un
système conçu dans un objectif de simplicité et essayant de renforcer
l'autonomie des utilisateurs tout en minimisant l'empreinte environnementale
@def-low-tech. Nous explorons la faisabilité d'un téléphone portable avec une
semaine d'autonomie, qui peut être réparé pendant 10 ans et avec une couche
logicielle qui dure encore plus longtemps. Le principal choix de design dans ce
sens est de travailler sur un microcontrôleur qui consomme 1000 fois moins qu'un
processeur standard. L'usage d'un microcontrôleur impose de fortes contraintes
par l'absence de MMU (memory management unit), qui nous empêche d'utiliser un
système d'exploitation comme Linux. La plus grande contrainte vient de la
quantité de mémoire extrêmement faible plus que la quantité de calcul similaire
à un Pentium II @rautureau-smolphone-tiny-small-design qui permettait d'exécuter
Windows 98. L'objectif de ce travail est de définir un langage d'inspiration
_low-tech_ pouvant s'exécuter sur ce matériel.

// Manual memory management (Rust & C)

Rust et C sont des choix communs pour l'embarqué, mais ils ne répondent
cependant pas à objectif low-tech d'être utilisable par des non-experts. Ces
langages nécessitent la compréhension de nombreux concepts pour être utilisés
correctement. La gestion manuelle de la mémoire en C est difficile à faire de
façon correcte. Les annotations sur le code en Rust rendent plus délicat le
travail de spécification du programmeur tout en complexifiant grandement le
compilateur.
// Des projets comme
// RustBelt @RustBelt vise à solidifier la base très large du compilateur Rust et
// est un sujet de recherche encore ouvert.

// Automatic memory management (Ocaml & Python)

D'autres langages comme OCaml ou Python sont plus accessibles pour des
débutants, car ils gèrent la mémoire automatiquement en utilisant un
ramasse-miette. L'usage d'un ramasse-miette asynchrone ne répond pas à nos
demandes de prédictibilité mémoire qui sont importantes dans le contexte
embarqué.

// Contributions

Notre contribution consiste en la définition d'un langage impératif de script
nommé SmolScript qui a pour objectif d'être utilisé dans l'écriture
d'application sur le SmolPhone. Sa principale caractéristique est la
prédictibilité de l'usage mémoire par sa gestion de la mémoire entièrement à
base de la portée lexicale des variables. On veut être capable d'inférer
l'emplacement des allocations et libérations mémoires sans aide d'annotations
dans le code source.

Un exemple de script utilisé sur le SmolPhone est celui de la
@figure:motivating-example. On définit un dictionnaire comme un tableau trié de
paires mot et définition. On ajoute des éléments dans ce dictionnaire aux lignes
2 à 4. On définit aux lignes 15 à 17 une fonction de recherche dichotomique dans
ce dictionnaire avec une fonction auxiliaire définie ligne 6 à 14. Ligne 19 à 30
est défini une fonction d'insertion triée dans le dictionnaire. Ligne 32, on
lance ensuite la recherche du mot "chèvre" puis ligne 33 on insère un nouveau
mot dans le dictionnaire tout en conservant la structure trié. Cet exemple sera
exploité tout au long de l'article.

#figure(
  zebraw(lang: false)[```rust
  let dico : [(String, String)] = [];
  dico.push(("bateau", "une embarcation pour se déplacer sur l'eau"));
  ... // sorted insert in the dictionary
  dico.push(("table", "meuble sur pieds construit pour servir les repas"));

  fn _search(t : [(String, String)], x : String, start : int, end : int) -> int {
      if (start == end) { -1 }
      else {
          let mid = (start + end) / 2;
          if (t[mid] == x) { mid }
          else if (t[mid] < x) { _search(t, x, mid + 1, end) }
          else { _search(t, x, start, mid) }
  	  }
  }
  fn search(dico: [(String, String)], word: String) -> String {
  	_search(dico, word, 0, dico.len())
  }

  fn insert(t: [(String, String)], word: String, def: String) -> [(String, String)] {
    let insert_index = search(t, word) in
    let n = t.len() in
    t.push(t[n - 1]);
    let i = n - 2 in
    while i >= insert_index {
      t[i + 1] = t[i];
      i = i - 1;
    }
    t[index] = (word, def);
    t
  }

  let index_of_word_if_inside_dico = search(dico, "chèvre") in
  dico := insert(dico, "simple", "not complicated or involved");
  ```],
  caption: [Exemple d'un dictionnaire en SmolScript.],
) <figure:motivating-example>

La @section:introduction présente le contexte et les idées que le langage
propose. La @section:related-work détaille les travaux annexes et les
inspirations pour la conception de ce langage. La @section:smolscript définit
ensuite la syntaxe et sémantique du langage SmolScript. Le système de type et la
preuve de la correction de celui-ci vis-à-vis de la machine abstraite sont
décrites en @section:type-system. Le langage est finalement étendu en
@section:extensions avec des tableaux dynamiques, une inférence statique de la
consommation mémoire et une optimisation des appels terminaux. La
@section:conclusion-future-work conclut et présente les travaux futurs.

= Travaux annexes <section:related-work>

Avant de détailler notre approche, nous détaillons les travaux annexes et les
projets existants qui ont été une inspiration à ce travail.

== Langages et environnements pour systèmes contraints

// Synchrone languages

La programmation à mémoire constante permet un usage prévisible des allocations
mémoires. L'approche standard est d'inférer statiquement les besoins mémoire
d'un programme ; il suffit ensuite d'allouer exactement cette quantité au début
du programme et de tout libérer en fin de programme. Il est aussi en général
possible de tout positionner sur la pile. Cela permet de compiler vers un
sous-ensemble sans allocation du langage C, qui est une cible de compilation
très portable. C'est notamment le cas du langage synchrone Lustre
@LustreCompilo1991. La compilation de Lustre peut donc être vu comme la
compilation d'un automate vers le C. Lustre est utilisé dans l'embarqué et
notamment des systèmes critiques, il apporte des garanties de temps maximal pour
chaque pas de temps. De façon similaire, le langage Barocq @Barocq utilise aussi
une quantité mémoire constante. Un microkernel a été écrit en Barocq, et toutes
les ressources nécessaires à ce microkernel sont connues à la compilation. Ces
limitations mémoires sont très utiles, car elles permettent d'assurer qu'un
programme satisfait les contraintes mémoires d'un matériel donné et facilite le
travail de preuve des chaînes de compilation. Les compilateurs Barocq et Lustre
ont d'ailleurs été prouvés corrects, la preuve est partielle dans le cas de
Barocq. Cependant, dans le cadre du SmolPhone, nous considérons que ne pas
permettre au programmeur d'allouer de la mémoire dynamiquement est une trop
grande contrainte. Des extensions de Lustre ont d'ailleurs été développés
@LucydExtensionFPLustre pour permettre plus de flexibilité mémoire notamment de
l'allocation dynamique.

// Perceus : reference counting to avoid GC

Une solution pour gérer la mémoire est aussi celle du comptage de références. En
stockant un entier à côté de chaque zone alloué, on peut compter le nombre
d'objets du programme qui ont un pointeur vers cette zone. Quand cet entier vaut
zéro alors, on sait qu'on peut libérer la mémoire. C'est une approche
particulièrement flexible et qui permet de créer des structures de données
complexes. Des langages avec gestion manuelle de la mémoire comme Rust ou C++
donnent accès à du comptage par référence via des "pointeurs intelligents" pour
rendre plus flexible les garanties d'aliasing de ces langages. Des langages
complets sont d'ailleurs entièrement basés sur ce concept comme Perceus
@PerceusRC qui n'utilise pas de ramasse-miette. Cependant, cette approche
implique un coût mémoire et de calcul à l'exécution, mais surtout une complexité
importante pour les structures cycliques qui doivent être gérées par un autre
système. La valeur des compteurs n'étant pas prévisible, cette approche ne
répond pas à nos objectifs de prédictibilité mémoire. Nous pensons qu'un modèle
mémoire plus simple permettrait de se passer de ce type de mécanisme à
l'exécution en inférant statiquement toutes les libérations mémoires.

// Better memory management of Ocaml

Des langages haut niveau tel qu'OCaml ont été adaptés pour être exécutés dans
des systèmes embarqués. Le projet Omicrob @VaroumasOmicrob implémente par
exemple la machine virtuelle OCaml dans ce contexte matériel. Un des choix du
modèle mémoire d'OCaml est de mettre tout objet non immédiat sur le tas. Ceci
est fait notamment dans l'objectif d'uniformiser les accès mémoire pour plus
facilement créer des fonctions polymorphes. Cependant, le ramasse-miette
asynchrone d'OCaml n'est pas prévisible et implique des potentiels arrêts de
l'application. Différentes approches visent à maximiser l'usage de la pile pour
minimiser l'usage du ramasse-miette. JaneStreet avec le projet "Oxidizing OCaml"
@OxidizingOcamlModality introduit des modalités pour avoir un contrôle plus fin
de la mémoire. L'avantage est que les annotations peuvent être mise ou non, au
choix de l'utilisateur en ayant toujours par défaut le comportement standard
d'OCaml. Cependant, ces annotations complexifient l'inférence de type et
demandent au programmeur une compréhension très précise de leur utilité. D'une
manière différente, le langage Mezzo @LessonAboutMezzo a une syntaxe similaire à
celle d'OCaml et compile vers un sous-ensemble d'OCaml avec des casts de type
unsafe. Mezzo introduit des notions de possession de la mémoire basée sur une
syntaxe spécifique. Cela permet un modèle mémoire assez souple, mais vient avec
une grande complexité pour l'inférence de type, qui ne termine pas toujours.
Mezzo et Oxidizing OCaml se basent toujours sur un ramasse-miette et ne sont pas
capables d'inférer l'emplacement des libérations mémoires dans le code. Nous
pensons qu'un modèle mémoire plus strict peut permettre de se passer du
ramasse-miette et de limiter la complexité du langage aussi bien au niveau
implémentation que pour l'utilisateur.

// Safe Language

Des approches plus restrictives essayent d'avoir moins d'annotations comme le
langage "Safe" @SafeLangTypeSystemMemory. "Safe" est un langage fonctionnel avec
une mémoire gérée par région sans ramasse-miette. Sa syntaxe inclut de la
gestion explicite de régions, de copie et libération mémoire. Ce langage est
adapté pour optimiser des algorithmes sur des structures de données
fonctionnelles. Il est en effet possible pendant un pattern matching de
déstructurer une valeur et de la réutiliser pour le résultat final plutôt que de
créer un nouvel élément. Les contraintes mémoires de ce langage ont permis
d'inférer une borne maximale de consommation mémoire sur certains programmes
"Safe", notamment ceux sans appels récursifs. Ce projet a de nombreuses
contraintes similaires aux nôtres, mais nous souhaitons limiter les annotations
du langage source, tout en permettant à l'utilisateur d'utiliser des structures
mutables et des fonctions récursives.

// Lambda Calculus

/*
#todo remove paragraph on lambda-calcul
#alan[Je ne pense pas que ce paragraphe sur le λ-calcul soit utile, je propose
  de le supprimer. Si c'est fait, il faut un peu modifier le début du paragraphe
  suivant.]

Le $lambda$-calcul avec appel par valeur est sûrement l'un des langages de
programmations fonctionnels les plus étudiés. Dans notre cas, c'est une
inspiration importante dans l'idée qu'un appel par valeur classique copie de
façon profonde chaque argument. En effet, la réduction classique :
$(lambda x.t) space v attach(-->, br: beta) t[x := v]$, peut-être implémenté de
multiples manières. Une première approche naïve est celle que l'on utilise sur
papier qui consiste à faire cette copie de $v$ pour chaque emplacement de $x$.
Comme ce langage est fonctionnel pur la valeur $v$ n'est jamais modifié. La
première optimisation qu'OCaml utilise et de remplacer cet appel par valeur par
un appel par référence. En apparence cela peut être qu'un simple détails
d'implémentations jusqu'au moment où l'on utilise des références mutables. Lors
de l'appel d'une fonction OCaml avec des références mutables, il est nécessaire
de comprendre qu'un appel par référence est fait et que les fonctions peuvent
avoir un effet de bord en fonction des types donnés en paramètre.

La mémoire semble être abstraite au programmeur, mais certains détails sont
nécessaires pour comprendre la sémantique. L'autre option est d'éviter en amont
l'évaluation de la valeur comme Haskell le fait avec son implémentation
paresseuse. Cependant, ces deux approches mènent à une perte de prédictibilité
mémoire qu'offrait en partie le $lambda$-calcul et qui oblige à faire grandir
l'environnement d'exécution avec un ramasse-miette. Certaines implémentations du
$lambda$-calcul avec appel par valeur se base d'ailleurs sur des piles de
régions @ImplemCBVLambdaCalculusRegions. Cette approche qui consiste à découper
la pile en régions est
une inspiration importante pour le langage SmolScript que nous allons présenter.
L'intuition derrière SmolScript est que le tas est géré comme la pile,
: chaque allocation va être libérée à la fin de la portée de la variable qui
possède cette valeur. La seule façon de faire vivre une valeur plus longtemps
est de faire une copie profonde.

*/

// Lil inspiration
// no high order and anonymous function to simplify ownership

== Langages d'inspiration _low-tech_

La plateforme HyperCard @Hypercard, introduit par Apple en 1987, visait à rendre
la programmation plus accessible. Pour écrire une application dans HyperCard, on
peut utiliser des widgets comme une table ou un bouton. Chaque widget a un
script écrit dans le langage HyperTalk qui peut être exécuté en fonction des
interactions avec le widget. HyperTalk essayait le plus possible de se
rapprocher de l'anglais dans sa syntaxe, ce qui est maintenant considéré comme
une erreur, car cela créait beaucoup d'ambiguïtés. Il demeure émancipant sur
d'autres aspects en permettant à un nombre plus grand de personnes de créer des
applications spécifiquement pour leur usage. Une plateforme plus récente nommée
Decker souhaite continuer cet héritage, mais avec un nouveau langage de
programmation nommé Lil visant avant tout la simplicité. Ce langage de script
fait une copie en profondeur de tous les arguments d'un appel de fonction. Ce
langage a une approche similaire à la nôtre, mais il utilise du typage dynamique
et toujours un ramasse-miette. En effet l'environnement des fonctions anonymes
étant mutables cela permet de créer des références mutables et complexifie alors
le modèle mémoire du langage. De ce fait le langage se retrouve obligé
d'utiliser un ramasse-miette. Une des manières de voir la sémantique que nous
allons présenter est qu'elle est semblable à celle de Lil mais sans fonction
d'ordre supérieur ou fonction anonyme. Nous allons ensuite faire la
démonstration de pourquoi ces contraintes nous suffisent pour ne pas utiliser de
ramasse-miette.

// Ces travaux annexes permettent de mieux expliquer notre approche.

Nous souhaitons permettre l'allocation dynamique de mémoire, donc nous excluons
la programmation à mémoire constante. Nous ne voulons pas de mécanismes à
l'exécution pour gérer la mémoire, donc nous excluons le comptage de référence.
Rajouter des annotations à un langage déjà existant ne nous semble pas respecter
nos objectifs de simplicités. Les langages purement fonctionnels et leur
sémantique sont une inspiration importante.

Les projets comme HyperCard et Decker nous intéressent dans leur objectif de
simplifier la création d'applications par un utilisateur. Nous pensons qu'en
restreignant plus le modèle mémoire, nous pouvons enlever le ramasse-miette des
approches précédentes et rendre la gestion mémoire plus prédictible. Notre
approche est de concevoir un langage de script statiquement typé sans ordre
supérieur, sans gestion explicite de la mémoire, avec la possibilité d'allouer
dynamiquement de la mémoire et avec une gestion mémoire basée sur les portées
lexicale des variables.

= SmolScript <section:smolscript>

== Syntaxe

La @figure:syntax-smolscript décrit la syntaxe du langage SmolScript. Un
programme $p$ est décrit par une liste de fonctions notée $f_1, ..., f_n$. Une
fonction est composée d'un nom, $f$, d'une variable typée et d'un corps sous
forme d'une expression $e$ typée. En fonction du contexte, on notera $f$ la
définition ou le nom de la fonction. On remarque que l'on définit ici uniquement
des fonctions à un seul argument. Cette limitation peut être levée en passant un
n-uplet à la place de plusieurs arguments. La fonction `search` ligne 6 en
@figure:motivating-example aurait comme type d'entrée un seul argument de type
```Rust ([(String, String)], String, String)```. Les fonctions sont accessibles
via $Sigma$ comme décrit en @figure:top-level-env-functions. Nous décrivons ici
un langage d'expression composé d'immédiat qui sont les constantes du langage
comme un entier, un booléen ou unit. Une expression peut aussi être une paire
d'expressions ou un indexage dans une paire notée $X$, permettant d'accéder au
premier ou deuxième élément. On fait systématiquement la différence dans ce
document entre le nom des variables en minuscule $x$ et $y$ et un indexage en
majuscule $X$ ou $Y$. Une expression peut aussi être un $"let"$ qui permet de
définir une nouvelle variable. Nous n'écrivons pas ici toutes les opérations sur
les immédiats qui sont disponibles, mais nous prenons comme témoin l'addition
qui est utilisée comme exemple d'illustration aussi bien pour la syntaxe, le
typage et la sémantique. En effet, en @figure:motivating-example ligne 11 et 21
on voit d'autres opérations comme la méthode `len` ou les opérations
arithmétiques de soustraction et division. Pour manipuler le flot d'exécution
dans ce langage impératif, on utilise les constructions $"if"$ et $"while"$.
L'opération $"replace"$ est également disponible pour faire un effet de bord sur
la mémoire. Notre opération mutable élémentaire n'est pas l'assignation, car
nous souhaitons indiquer clairement que cette opération renvoie la valeur
précédente de la variable modifiée. Enfin, on peut appeler les fonctions
définies au top-level ou une séquence d'expressions.

#figure(
  [
    #import "syntax.typ": syntax-smolscript
    #syntax-smolscript
  ],
  caption: [Syntaxe de SmolScript.],
) <figure:syntax-smolscript>

#figure(
  [
    #import "syntax.typ": top-level-env-functions
    #top-level-env-functions
  ],
  caption: [Déclarations de fonction à top level.],
) <figure:top-level-env-functions>

Les types décrits en @figure:syntax-smolscript sont les types de base entiers,
booléens et unit, étendus avec les paires. Dans la @section:extensions, nous
étendons ces types avec un type de tableau dynamique homogène permettant de
faire de l'allocation dynamique de mémoire. SmolScript est un langage en forme
normale administrative @AdminNormalForm. Le choix de la forme normale
administrative a été fait pour simplifier l'exécution et le travail de preuve
présenté en @section:type-system. Le langage surface qui sera utilisé en
pratique sur le SmolPhone sera plus flexible avec des règles de sucre syntaxique
au-dessus de SmolScript présenté ici. Un exemple de sucre syntaxique est
l'écriture d'une conditionnelle comme celle-ci :
$"if"(x) { y."replace"(4)#h(-0em)\; }$
qui ne contient pas de $"else"$ et qui est réécrite avec une branche $"else"$ ne
contenant que la valeur de type $"unit"$ :
$"if"(x) { y."replace"(4); () } "else" { () }$.

== Sémantique

Nous présentons maintenant la sémantique du langage SmolScript. La
@figure:syntax-memory décrit les notations utilisées pour les deux sémantiques :
grand pas et machine abstraite. La mémoire $mu$ est une liste de variables avec
leurs valeurs. Contrairement à un environnement d'exécution classique, les
variables ont vocation à être modifiées. Un jugement à grand pas décrit
l'évaluation d'une expression ou programme vers une valeur avec modification
potentielle de la mémoire $mu$. La machine abstraite se base sur une
configuration $<<s, kappa, mu>>$ qui utilise deux modes : le mode évaluation $e$
et le mode continuation $v$. L'état de l'exécution $s$ peut être une expression
ou une valeur en fonction de ce mode. La liste de continuation $kappa$ décrit la
liste des choses à faire et peut être composé d'une attente de la première
valeur d'une séquence, d'un $"let"$ ou bien un $"drop"$ de fin de vie d'une
variable. Les différentes opérations mémoires sont décrites en
@figure:rules-drop, @figure:rules-replace et @figure:rules-indexing.


#figure(
  [
    #import "memory.typ": syntax-memory
    #syntax-memory
  ],
  caption: [Notations de description de la mémoire et sémantique.],
) <figure:syntax-memory>

#figure(
  [
    #import "memory.typ": drop-rules
    #drop-rules
  ],
  caption: [Opération de libération de la mémoire d'une variable.],
) <figure:rules-drop>

#figure(
  [
    #import "memory.typ": replace-rules
    #replace-rules
  ],
  caption: [Opération de remplacement en mémoire.],
) <figure:rules-replace>

#figure(
  [
    #import "memory.typ": indexing-rules
    #indexing-rules
  ],
  caption: [Opération d'index en mémoire.],
) <figure:rules-indexing>

#figure(
  [
    #import "big_step.typ": big-step-core
    #big-step-core
  ],
  caption: [Sémantique à grand pas de SmolScript.],
) <figure:big-step>

#figure(
  [
    #import "rules_abstract_machine.typ": rules-machine-core
    #rules-machine-core
  ],
  caption: [Règles de la machine abstraite de SmolScript.],
) <figure:abstract-machine>

Dans un premier temps et pour clarifier la sémantique de SmolScript, nous
présentons une sémantique à grand pas en @figure:big-step. L'aspect impératif du
langage nécessite que le jugement grand pas soit de la forme suivante :
$mu, e arrow.double.b mu', v$. Un jugement de ce type signifie qu'avec une
mémoire initiale $mu$ et après évaluation de l'expression $e$ vers la valeur $v$
on a modifié la mémoire pour obtenir $mu'$.

Dans un second temps sont décrites en @figure:abstract-machine les règles de la
machine abstraite. On présente ici une machine abstraite pour préciser la
gestion mémoire à chaque instant et différencier les programmes produisant une
erreur à l'exécution et ceux ne terminant pas. #am[Const] est une simple règle
syntaxique qui change le mode de la machine abstraite dans le cas où une
expression est un immédiat. #am[Pair] évalue une paire de variable tandis que
#am[Var] évalue l'index d'une variable. #am[Op] est toujours le témoin des
opérations atomiques sur les valeurs ici la somme. #am[Replace] est une règle
qui modifie la mémoire $mu$ et en renvoyant la valeur précédente de $X$ dans
$mu$. #am[Call] remplace la fonction $f$ par son corps et déclare l'argument de
la fonction en utilisant un $"let"$. On remarque de ce fait qu'à la fin de
l'appel de la fonction la valeur de l'argument $y$ est libérée. #am[LetWait]
réarrange la configuration pour attendre la valeur du corps du $"let"$ tandis
que la règle #am[Let] donne cette valeur à $x$ et ajoute un $"drop"$ pour que
$x$ soit libéré à la fin de sa portée lexicale. #am[Drop] fait cette libération
en enlevant la valeur de $x$ dans $mu$. #am[SeqWait] est simplement la règle de
réarrangement de la séquence. #am[Seq] est la règle qui montre que quelle que
soit la valeur du premier élément d'une séquence sa valeur est libérée.
#am[While] est uniquement une règle de réécriture, car une étape d'une boucle
$"while"$ peut être émulée avec une séquence et une conditionnelle $"if"$. Les
règles #am[IfTrue] et #am[IfFalse] décrivent le choix entre les deux expressions
en fonction de la valeur de la variable booléenne servant de condition.

= Typage <section:type-system>

== Typage d'une configuration

Nous présentons maintenant le typage du langage SmolScript. On décrit dans un
premier temps le système de types notamment en @figure:typing-rules-smolcore.
Pour nous aider avec la preuve de correction du système de type, on définit
ensuite le typage d'une configuration de l'exécution.

#definition[] <def:typing-env>
Un environnement de typage $Gamma$ est une liste d'association entre les
variables et leurs types définit comme ceci :
$Gamma ::= emptyset | Gamma + x : tau$. Le jugement de typage #box(
  $Gamma "|-" e : tau$,
) présenté en @figure:typing-rules-smolcore signifie que d'après l'environnement
$Gamma$ l'expression $e$ a le type $tau$.

#figure(
  [
    #import "rules_type_system.typ": typing-env-index
    #typing-env-index
  ],
  caption: [Type d'une variable dans l'environnement de typage :
    $Gamma(x) = tau$.],
) <figure:typing-env-index>

#figure(
  [
    #import "rules_type_system.typ": rules-type-core
    #rules-type-core
  ],
  caption: [Règles de typage du langage SmolScript.],
) <figure:typing-rules-smolcore>


Le typage d'un programme complet est aussi décrit dans la règle #tp[TProg]. Une
fois le typage des fonctions à top level fait on y accès avec $Sigma$ comme
décrit dans @figure:top-level-env-functions comme l'utilise la règle #tp[TCall].
Chaque fonction est typée par la règle #tp[TDecl] en typant le corps de la
fonction avec son argument dans l'environnement. Les règles #tp[TUnit],
#tp[TInt], #tp[TBool] et #tp[TPair] permettent de typer les données de base du
langage. Une variable peut ensuite être typée si elle apparaît dans $Gamma$ avec
la règle #tp[TVar] en utilisant l'accès dans un environnement $Gamma$ au type
d'une variable décrit en @figure:typing-env-index. L'opération $"replace"$ est
relativement atypique à notre langage et cette règle de typage explique un peu
sa différence. En effet d'un point de vue opérationnel $"replace"$ fait
exactement l'opération qu'on attend d'une assignation, mais c'est une expression
qui renvoie aussi une valeur. La règle de typage #tp[TReplace] montre bien que
le type d'un $"replace"$ n'est pas $"unit"$, mais $tau$. On renvoie en effet
comme définit dans la @figure:rules-replace la valeur précédente de $X$ dans la
mémoire. #tp[Let] enrichit l'environnement pour typer $e'$ avec le type de $x$
qui est le même que celui de $e$. #tp[TOp] vérifie que l'opération sur les
immédiats de la somme est bien de bon type. On rappelle ici que la somme n'est
ici qu'un simple exemple, mais sert de témoin pour toutes les autres opérations
atomiques que nous ne décrivons pas ici. L'appel d'une fonction vérifie dans
#tp[TCall] simplement que le type de son argument est celui attendu à la
définition de la fonction. En effet, on suppose dans notre langage que chaque
fonction déclare explicitement le type de tout son argument et son type de
retour. On peut enchainer deux opérations avec une séquence comme décrit dans la
règle #tp[Seq]. Le premier élément d'une séquence peut être de type quelconque,
car quelle que soit la valeur, elle sera libérée avant d'exécuter le reste de la
séquence. Enfin les règles #tp[TIf] et #tp[TWhile] vérifie que l'expression
conditionnelle est de type $"bool"$. #tp[TIf] vérifie aussi que les deux
expressions potentiellement choisies sont de mêmes types. Dans #tp[TWhile] le
corps de la boucle n'a pas besoin d'être de type $"unit"$ car, s'il est d'un
autre type la valeur sera nettoyée à la fin du corps de la boucle sans problème.

#figure(
  rule-set(
    prooftree(rule(
      $emptyset "||-" emptyset$,
    )),
    prooftree(rule(
      $"|-" v : tau$,
      $Gamma "||-" mu$,
      $Gamma + x : tau "||-" mu + x : v$,
    )),
  ),
  caption: [Typage de la mémoire : $Gamma "||-" mu$.],
) <figure:types-validates-memory>

La liste de continuation $kappa$ nous donne toutes les informations nécessaires
pour récupérer l'environnement de typage courant $Gamma$. En effet, chaque
définition de variable crée une continuation $"drop"$. La
@figure:typing-env-from-continuation-stack montre les étapes pour récupérer
l'environnement de typage $Gamma$ à partir de $kappa$ pour récupérer un type
fonction $tau -> tau'$ qui décrit l'action de la liste de continuation. Le type
$tau -> tau'$ décrit que programme courant attend une valeur de type $tau$ et va
finir par s'exécuter jusqu'à une valeur de type $tau'$ s'il termine.

#figure(
  rule-set(
    prooftree(rule(
      $"|-" emptyset : tau -> tau ~> emptyset$,
    )),
    prooftree(rule(
      name: [Let],
      $"|-" kappa : tau'' -> tau' ~> Gamma$,
      $Gamma + x : tau "|-" e : tau''$,
      $"|-" "let" x : tau = square "in" e :: kappa : tau -> tau' ~> Gamma$,
    )),
    prooftree(rule(
      name: [Drop],
      $"|-" kappa : tau' -> tau ~> Gamma$,
      $"|-" "drop"(x : tau'') :: kappa : tau' -> tau ~> Gamma + x : tau''$,
    )),
    prooftree(rule(
      name: [Seq],
      $"|-" kappa : tau' -> tau'' ~> Gamma$,
      $Gamma "|-" e : tau'$,
      $"|-" (square : tau) ; e :: kappa : tau -> tau'' ~> Gamma$,
    )),
  ),
  caption: [Environnement de typage à partir de la liste de continuation.],
) <figure:typing-env-from-continuation-stack>

#remark[]
On écrit $Gamma "|-" s : tau'$ en @figure:typing-execution-state, car on sait
que $s$ est soit une expression $e$ ou une valeur $v$. Le typage d'une
expression est déjà définie en @figure:typing-rules-smolcore. On remarque de
plus que syntaxiquement une valeur $v$ peut toujours être considéré comme une
expression.

#figure(
  rule-set(
    prooftree(rule(
      $kappa : tau' -> tau ~> Gamma$,
      $Gamma "||-" mu$,
      $Gamma "|-" s : tau'$,
      $"|-" <<s, kappa, mu>> : <<tau, Gamma>>$,
    )),
  ),
  caption: [Typage d'une configuration.],
) <figure:typing-execution-state>


Nous présentons maintenant les preuves sur le système de type vis-à-vis de la
sémantique à machine abstraite présentée précédemment. Tout d'abord, nous
définissons quelques lemmes pour ensuite détailler la preuve de préservation
puis de progression.

#lemma[Indexage] <lemma:safe-indexing>
Dans une configuration bien typée, lorsqu'un index type il est accessible en
mémoire avec le bon type.
$
  cases(
    "|-" <<s\, kappa\, mu>> : <<tau\, Gamma>>,
    Gamma "|-" X : tau'
  ) ==>
  cases(
    mu(X) = v,
    "|-" v : tau'
  )
$

#proof[]
Nous procédons par induction sur $X$.

Si $X$ est une variable $x$, nous avons $Gamma "|-" x : tau'$. Nous déduisons de
$"|-" <<s\, kappa\, mu>> : <<tau\, Gamma>>$ que nous avons $Gamma "||-" mu$ par
la @figure:typing-execution-state. Nous prouvons par induction sur $Gamma$ que
si $Gamma(x) = tau'$ et $Gamma "||-" mu$ alors $mu(x) = v$ et $"|-" v : tau'$.
Le cas où $Gamma$ est vide est impossible. Si $Gamma = Gamma' + x : tau'$, nous
avons $mu = mu' + x : v$ et $"|-" v : tau'$ par $Gamma "||-" mu$. Nous avons
donc $mu(x) = v : tau'$, comme attendu. Si $Gamma = Gamma' + y : tau''$ avec
$y != x$, nous avons $Gamma'(x) = tau'$, $mu = mu' + y : v'$ avec
$Gamma' "||-" mu'$. Par induction, nous en déduisons que $mu'(x) = v$ et
$"|-" v : tau$. Par conséquent, $mu(x) = v : tau$ comme attendu.

Si $X$ est $Y."fst"$, nous déduisons de $Gamma "|-" Y."fst" : tau'$ que
$Gamma "|-" Y : (tau', tau_2)$. Par induction, $mu(Y) = v'$ avec
$"|-" v' : (tau', tau_2)$. Par typage des paires, $v'$ a la forme $(v, v_2)$
avec $"|-" v : tau'$. Comme $mu(Y) = (v,v_2)$, nous avons bien
$mu(Y."fst") = v : tau'$. Le cas $Y."snd"$ est similaire. $square.big$

#lemma[Safe Replace] <lemma:safe-replace>
Sur une configuration bien typée avec des variables de même type, on peut
toujours faire l'opération $"replace"$ et celle-ci nous donne une nouvelle
mémoire $mu'$ qui est valide du point de vue de $Gamma$ :
$
  cases(
    "|-" <<s\, kappa\, mu>>: <<tau\, Gamma>>,
    Gamma "|-" X : tau',
    Gamma "|-" y : tau',
  ) ==> cases(
    mu."replace"(X\, mu(y)) = mu'\, v,
    Gamma "||-" mu',
    "|-" v : tau'
  )
$


#proof[]
Nous procédons par induction sur $X$. Nous allons montrer que pour tout $v''$
tel que $"|-" v″ : tau′$ alors $𝜇."replace"(X, v′) = mu′, v$ avec
$Gamma "||-" mu'$ et $"|-" v′ : tau′$.

Comme $Gamma ⊢ y : tau′$ par @lemma:safe-indexing, on a $mu(y) = v_y$ et
$⊢ v_y : tau′$.

Si $X$ est une variable $x$, nous avons $Gamma "|-" x : tau'$. On fait une
induction sur $mu$. Par le @lemma:safe-indexing, on sait que $mu(x) = v_𝑥$ donc
$mu$ vide est impossible. Si $mu = mu′ + x : v_x$ alors on a
$mu."replace"(𝑥, v_y) = mu' + x : v_y , v_𝑥$ et donc $Gamma "||-" mu'$, car
$"|-" v_y : tau'$ ′. Si $mu = mu' + z : v_z$ et $z != x$ alors par induction, on
a $mu′."replace"(x, v_y) = mu'', v$. De ce fait, on a
$mu."replace"(x, v) = mu'' + z : v_z, v$ et donc $mu' = mu'' + z : v_z$. Par
hypothèse d’induction, on a $Gamma "||-" mu''$ et $"|-" v : tau'$ or comme
$Gamma "|-" z : v_z$ on a bien $Gamma "||-" mu'$.

Si $X$ est $Y."fst"$ alors comme $Gamma "|-" Y."fst" : tau'$ alors
$Gamma "|-" Y : (tau' , tau_r)$. On a donc $mu(Y) = (l, r)$ avec $"|-" l : tau'$
et $"|-" r : tau_r$. Comme $"|-" v_y : tau'$ on a bien que
$"|-" (v_r , r) : (tau' , tau_r )$ donc on peut appliquer l’hypothèse
d’induction. On obtient donc $mu."replace"(Y, (v_y , r)) = mu', v$ avec
$Gamma "||-" mu'$ et $"|-" v : tau'$ ce qui est exactement ce qu’on cherchait.
De même pour le cas où $X$ est $Y."snd"$. $square.big$

Nous prouvons à présent la préservation du type lors de l'exécution de la
machine abstraite. Nous avons décrit dans @section:type-system comment typer une
configuration donnée, le type de cette configuration est un invariant de
l'exécution de la machine abstraite.

== Préservation

#theorem[Préservation]
Faire une étape d'exécution sur une configuration bien typée nous donne une
configuration bien typée du même type.

$
  & "|-" <<s, kappa, mu>> && : <<tau, Gamma>> and <<s, kappa, mu>> --> <<s', kappa', mu'>>
  quad
  ==> quad & "|-" <<s', kappa', mu'>> && : <<tau, Gamma'>>
$

#proof[]
#let cs(c) = link(<figure:typing-env-from-continuation-stack>, c)
La preuve est faite par cas sur la règle utilisée pour faire un pas. Nous
prouvons ensuite pour chacune de ses règles que la nouvelle configuration a le
même type.

On suppose que :
$#h(7em) "(a)" "|-" <<s, kappa, mu>> : <<tau, Gamma>> #h(2em)
"(b)" <<s, kappa, mu>> --> <<s', kappa', mu'>>$

(a) nous donne avec @figure:typing-execution-state :
$#h(0.7em) "(c)" kappa : tau' -> tau ~> Gamma
#h(2em) "(d)" Gamma "||-" mu
#h(2em) "(e)" Gamma "|-" s : tau'$

Nous devons donc prouver trois propriétés pour chaque règle :
$
  "(1)" kappa' : tau'' -> tau ~> Gamma']
  #h(5em)
  "(2)" Gamma' "||-" mu'
  #h(5em)
  "(3)" Gamma' "|-" s' : tau''
$

/ Cas Particulier $kappa = kappa'$: Quand $kappa = kappa'$ alors (1) est prouvé
  par (c) et alors $Gamma = Gamma'$.

/ Cas Particulier $kappa = kappa' and mu = mu'$: Par le cas particulier
  $kappa = kappa'$ on a $Gamma = Gamma'$. Si on a aussi $mu = mu'$ alors, on a
  (2) qui est prouvé, car c'est le même énoncé que (d) qui est une hypothèse.

/ Cas Particulier $kappa = k :: kappa'$: En
  @figure:typing-env-from-continuation-stack, on voit que si on a une dérivation
  pour une liste de continuation $kappa$ non vide alors, on a aussi une
  dérivation pour la queue de la liste $kappa'$. On voit en effet cela pour les
  règles #cs[Let], #cs[Drop] et #cs[Seq] en
  @figure:typing-env-from-continuation-stack pour lequel on voit de plus que le
  type de retour de $kappa$ est le même que celui de $kappa'$. Or l'hypothèse
  (c) nous donne $kappa : tau' -> tau ~> Gamma$ on a donc bien
  $kappa' : tau'' -> tau$ qui est (1).

- #am[Const]
  $<< e, kappa, mu >>_e & --> && << c, kappa, mu >>_v && "with" e = c$
  + Cas particulier $kappa = kappa'$.
  + Cas particulier $kappa = kappa' and mu = mu'$.
  + Par (e) on a $Gamma "|-" e : tau'$ ce qui nous donne bien $"|-" c : tau'$,
    car $e = c$.
- #am[Pair]
  $<< (x, y), kappa, mu>> & --> && <<(v, v'), kappa, mu>>_v && "with" mu(x) = v, mu(y) = v'$
  + Cas particulier $kappa = kappa'$.
  + Cas particulier $kappa = kappa' and mu = mu'$.
  + Par (e) on a $Gamma "|-" (x, y) : tau'$ donc $tau' = (tau'', tau''')$ et
    $Gamma "|-" x : tau''$ et $Gamma "|-" y : tau'''$. Par @lemma:safe-indexing,
    on a donc $"|-" v : tau''$ et $"|-" v' : tau'''$ d'où $"|-" (v, v') : tau'$.
- #am[Var]
  $<< X, kappa, mu >>_e & --> && << v, kappa, mu >>_v && "with" mu(X) = v$
  + Cas particulier $kappa = kappa'$.
  + Cas particulier $kappa = kappa' and mu = mu'$.
  + Par (e) on a $Gamma "|-" X : tau'$ donc d'après @lemma:safe-indexing alors
    $"|-" v : tau'$.
- #am[Op]
  $<< x + y, kappa, mu>>_e& --> && <<(n+m) in NN, kappa, mu>>_v && "with" mu(x) = n, mu(y) = m$
  + Cas particulier $kappa = kappa'$.
  + Cas particulier $kappa = kappa' and mu = mu'$.
  + Par (e) on a $Gamma "|-" x + y : "int"$ donc $Gamma "|-" x : "int"$ et
    $Gamma "|-" y : "int"$. Par @lemma:safe-indexing, on a $"|-" n : "int"$ et
    $"|-" m : "int"$ donc on a bien $"|-" (n + m) : "int"$ ce qui prouve (3).
- #am[Call] $<< f(x), kappa, mu >>_e & --> &&
  << "let" y = x "in" e, kappa, mu >>_e &&
  "with" Sigma "|-" "fn" f(y) { e }$
  + Cas particuliers $kappa = kappa'$
  + Cas particulier $kappa = kappa' and mu = mu'$.
  + Par (e) on a $Gamma "|-" f(x) : tau'$. On suppose de plus que la fonction
    existe bien et a été bien typée, c'est-à-dire que
    $"|-" "fn" f(y: tau'') -> tau'{e}$. Ceci nous donne exactement que
    $y : tau'' "|-" e : tau'$. Par (e) on a aussi que $Gamma "|-" x : tau''$. On
    en conclut donc bien que $Gamma "|-" "let" y = x "in" e : tau'$.
- #am[Replace] $<< X."replace"(y), kappa, mu >>_e & --> &&
  << v, kappa, mu' >>_v && "with" mu."replace"(X, mu(y)) = v, mu'$
  + Cas particuliers $kappa = kappa'$.
  + Comme $Gamma "|-" X."replace"(y)$ d'après (e) alors, on a
    $Gamma "|-" X : tau'$ et $Gamma "|-" y: tau'$ On conclut donc ensuite avec
    @lemma:safe-replace.
  + Le @lemma:safe-replace nous donne le fait que $Gamma "|-" v: tau'$ ce qui
    est exactement (3).
- #am[LetWait] $<< "let" x : tau_0 = e "in" e', kappa, mu >>_e & --> &&
  << e, "let" x : tau_0 = square "in" e' :: kappa, mu >>_e &&$
  + En @figure:typing-env-from-continuation-stack la règle #cs[Let] nécessite
    tout d'abord exactement l'hypothèse (c). Ensuite, elle nécessite que
    $Gamma + x : tau_0 "|-" e' : tau'$ qui est donné par l'hypothèse (e) qui
    s'écrit : $Gamma "|-" "let" x : tau_0 = e "in" e' : tau'$.
  + En @figure:typing-env-from-continuation-stack la continuation $"let"$ ne
    change pas $Gamma$ donc $Gamma = Gamma'$, or on a de plus $mu = mu'$ donc
    (2) est exactement l'énoncé de (d).
  + comme $Gamma "|-" "let" x : tau_0 = e "in" e'$ alors, on a
    $Gamma "|-" e : tau_0$ ce qui est (3).
- #am[Let]
  $<< v, "let" x : tau_0 = square "in" e' :: kappa'', mu >>_v & --> &&
  << e', "drop"(x : tau_0) :: kappa'', mu + x : v >>_e &&$
  + Par le cas particulier $kappa = k :: kappa'$ on a :
    $kappa'' : tau'' -> tau ~> Gamma'$. Les continuations $"drop"$ font une
    opération sur la mémoire et ajoutent un élément dans $Gamma$, mais ne change
    absolument pas le type de la continuation. On a donc
    $kappa' : tau'' -> tau ~> Gamma + x : tau$.
  + On a déjà $Gamma "||-" mu$ par (d) et on prouve donc
    $Gamma + x : tau' "||-" mu + x : v$, car $"|-" v : tau'$.
  + La règle #cs[Let] dans la @figure:typing-env-from-continuation-stack qui est
    utilisé pour prouver (c) :
    $"let" x : tau' = square "in" e' :: kappa'' : tau' -> tau ~> Gamma$. Cette
    règle nous donne précisément que $Gamma' "|-" e' : tau''$ ce qui (3).
- #am[Drop] $<< v, "drop"(x : tau) :: kappa, mu >>_v & --> &&
  << v, kappa, mu \\ x >>_v$
  + Cas particuliers $kappa = k :: kappa'$.
  + La règle #cs[Drop] de la @figure:typing-env-from-continuation-stack
    l'élément $x$ dans l'environnement de typage : $Gamma = Gamma' + x: tau$.
    Or, on enlève en même temps dans $mu$ la valeur de $x$ donc on a bien :
    $Gamma' "||-" mu'$.
  + La valeur $v$ ne change pas et la pile de continuation ne change pas de
    type, car $"drop"$ n'influence par sur celui-ci donc on a bien
    $"|-" v : tau'$.
- #am[SeqWait] $<<e; e', kappa, mu>>_e --> <<e, (square; e')::kappa, mu>>_e$
  + La règle #cs[Seq] de la @figure:typing-env-from-continuation-stack nécessite
    $Gamma "|-" e' : tau'$ sachant que (c) nous donne déjà l'autre dérivation
    nécessaire de cette règle. Avec (e) on a $Gamma "|-" e;e' : tau'$ donc on a
    bien $Gamma "|-" e' : tau'$. On conclut que
    $(square; e')::kappa : tau'' -> tau ~> Gamma$.
  + On remarque que $mu = mu'$. Or, on remarque que $Gamma = Gamma'$, car la
    continuation $(square, e')$ ne rajoute pas d'élément dans $Gamma$ dans la
    règle #cs[Seq] de la @figure:typing-env-from-continuation-stack. On a donc
    (2) qui est exactement (d).
  + Comme on a par (e) : $Gamma "|-" e; e': tau'$, on a aussi
    $Gamma "|-" e : tau''$ et $Gamma "|-" e' : tau'$.
- #am[Seq] $<<v, (square; e')::kappa', mu>>_e --> <<e', kappa', mu>>_e$
  + Cas particuliers $kappa = k :: kappa'$.
  + On voit dans la règle #cs[Seq] de la
    @figure:typing-env-from-continuation-stack nous montre que $Gamma = Gamma'$,
    car seule la règle #cs[Drop] change l'environnement de typage. De plus on a
    $mu = mu'$ donc (2) est précisément (e).
  + La règle #cs[Seq] de la @figure:typing-env-from-continuation-stack nous
    donne $kappa' : tau'' -> tau ~> Gamma$ et $Gamma "|-" e' : tau''$ qui est
    justement (3).
- #am[While] $<< "while"(e){e'}, kappa, mu >>_e & --> &&
  << "let" z = e "in" "if"(z) {e';"while"(e) {e'}}), kappa, mu >>_e$
  + Cas particulier $kappa = kappa'$.
  + Cas particulier $kappa = kappa' and mu = mu'$.
  + Par (e) on a $Gamma "|-" "while"(e){e'} : "unit"$ donc
    $Gamma "|-" e' : tau''$ et $Gamma "|-" e : "bool"$. Comme expliqué
    précédemment cette réécriture suppose une branche $"else"$ avec uniquement
    la valeur $()$ de type $"unit"$ dedans. La branche du $"if"$ est bien aussi
    de type $"unit"$ par (e). Comme $e$ est de type $"bool"$ alors $z$ aussi et
    la conditionnelle $"if"$ type bien.
- #am[IfTrue] $<< "if"(x) { e } "else" { e' }, kappa, mu >>_e & --> &&
  << e, kappa, mu >>_e && "with" mu(x) = "true"$
  + Cas particulier $kappa = kappa'$.
  + Cas particulier $kappa = kappa' and mu = mu'$.
  + Par (e) on a $Gamma "|-" "if"(x) { e } "else" { e' } : tau'$ ce qui nous
    donne $Gamma "|-" e : tau'$.
- #am[IfFalse] $<< "if"(x) { e } "else" { e' }, kappa, mu >>_e & --> &&
  << e', kappa, mu >>_e && "with" mu(x) = "false"$
  + Cas particulier $kappa = kappa'$.
  + Cas particulier $kappa = kappa' and mu = mu'$.
  + Par (e) on a $Gamma "|-" "if"(x) { e } "else" { e' } : tau'$ ce qui nous
    donne $Gamma "|-" e' : tau'$. $#h(4em) square.big$
\


Nous prouvons maintenant la progression de notre sémantique définie en
@figure:abstract-machine par rapport à notre système de type défini en
@figure:typing-rules-smolcore. Certaines règles ne sont que des règles de
réorganisation, certaines nécessitent des conditions pour s'exécuter et il faut
les vérifier. Notamment les opérations qui font des modifications mémoires sont
les plus complexes.

== Progrès

#theorem[Progrès]
Une configuration bien typée peut toujours faire un pas d'exécution ou bien la
pile de continuation est déjà vide et l'exécution est terminée avec une valeur
finale.
$
  #"|-" <<s, kappa, mu>> : <<tau, Gamma>> ==> cases(
    exists s'\, kappa'\, mu' | <<s\, kappa\, mu>> --> <<s'\, kappa'\, mu'>>,
    "ou" kappa = emptyset and s = v,
  )
$

#proof[]
On fait une preuve par cas sur $s$ qui peut être soit une expression ou une
valeur en supposant avoir une configuration bien typée :
$"|-" <<s, kappa, mu>> : <<tau, Gamma>>$.

/ Cas $s = e$: Si $<<s, kappa, mu>> = <<e, kappa, mu>>_e$, alors on a :
  $Gamma "|-" e : tau'$
- $e = c$ fait toujours un pas sans condition avec #am[Const].
- $e = (x, y)$ comme on a $Gamma "|-" (x, y): (tau', tau'')$ alors, on a aussi
  $Gamma "|-" x : tau'$ et $Gamma "|-" y : tau''$ donc d'après
  @lemma:safe-indexing, on a $mu(x) = v$ et $mu(y) = v'$. On fait donc un pas
  avec #am[Pair].
- $e = X$ on a $Gamma "|-" X : tau$ et grâce à @lemma:safe-indexing, on a
  $mu(X) = v$. On fait un pas avec #am[Var].
- $e = x + y$, on a $Gamma "|-" x : "int"$ et $Gamma "|-" y : "int"$. Par le
  @lemma:safe-indexing, on a $mu(x) = n : "int"$ et $mu(y) = m : "int"$. On peut
  donc appliquer la règle #am[Op].
- $e = f(x)$, alors la seule condition à vérifier est que la fonction a bien été
  définie pour faire un pas avec #am[Call], ce qui est vérifié par le typage de
  l'expression $f(x)$ par hypothèse.
- $e = X."replace"(z)$ on doit prouver que $mu."replace"(X, z) = v, mu'$ a une
  dérivation. Ceci est prouvé par le @lemma:safe-replace, car on est dans une
  configuration bien typée et $Gamma "|-" X : tau''$ et $Gamma "|-" z : tau''$.
  On peut donc faire un pas avec #am[Replace].
- $e = e'; e''$ fait toujours un pas sans condition avec #am[SeqWait].
- $e = "let" x = e' "in" e''$ avec #am[LetWait] on fait toujours un pas sans
  condition.
- $e = "while"(x){e'}$ fait toujours un pas sans condition avec #am[While].
- $e = "if"(x){e'}"else"{e''}$ on a $Gamma "|-" x : "bool"$ donc grâce au
  @lemma:safe-indexing, on a $mu(x) in BB$. Avec #am[IFTrue] ou #am[IfFalse] on
  fait un pas en fonction de la valeur de $mu(x)$.

/ Cas $s = v$: Si $<<s, kappa, mu>> = <<v, kappa, mu>>_v$,
- $kappa = emptyset$, l'exécution est terminée.
- $kappa = k :: kappa'$
  - $k = "drop"(x : tau)$, il faut montrer que $x$ est présent dans $mu$. Or, on
    a $Gamma "|-" x : tau$ et $Gamma "||-" mu$ donc on peut faire $mu \\ x$ et
    on fait un pas avec #am[Drop].
  - $k = "let" x = square "in" e$, il n'y a pas de condition pour faire un pas
    avec la règle #am[Let].
  - $k = { square; overline(e) }$ il n'y a pas de condition pour faire un pas
    avec #am[Seq]. #place(right, $square.big$)

= Extensions <section:extensions>

== Allocations dynamiques

Le langage SmolScript comme il est défini actuellement ne possède que des
valeurs de taille connue à la compilation. Cela permet déjà une grande
expressivité, mais limite la flexibilité d'utilisation. Cependant, nous avons
préféré placer l'allocation dynamique comme une extension dans l'objectif de
clarifier l'étude théorique de la @section:type-system notamment. Dans cette
section, nous nous proposons de présenter une extension au langage SmolScript et
d'ajouter les tableaux dynamiques homogènes. Ce type de données très classique
est évidemment à comparer au type `Vec<T>` de Rust, `vector<T>` en C++,
`Vector<T>` en Jave ou `list` en Python. L'interface que nous donnons à ce
tableau consiste en une création de tableau vide en écrivant $[]$, l'ajout d'un
élément par la méthode $"push"$ et la récupération et suppression du dernier
élément par la méthode $"pop"$.

La @figure:syntax-array montre dans un premier temps les changements de syntaxe
du langage. Les opérations $"replace"$ et $"pop"$ sont décrites en
@figure:replace-rules et @figure:pop-rules. Ces changements impliquent des
ajouts dans la sémantique décrit en @figure:abstract-machine-array, puis de
nouvelle règle de typage en @figure:type-system-rules-array.

#figure(
  placement: top,
  [
    #import "syntax.typ": syntax-change-array
    #syntax-change-array
  ],
  caption: [Extension de SmolScript pour intégrer les tableaux dynamiques.],
) <figure:syntax-array>

#figure(
  placement: top,
  [
    #import "memory.typ": push-rules
    #push-rules
  ],
  caption: [Opération d'ajout d'un élément dans un tableau :
    $mu."push"(X, v) = mu'$.],
) <figure:replace-rules>

#figure(
  placement: top,
  [
    #import "memory.typ": pop-rules
    #v(0.5em)
    #pop-rules
  ],
  caption: [Opération d'ajout d'un élément dans un tableau :
    $mu."pop"(X) = mu', v$.],
) <figure:pop-rules>


#figure(
  placement: top,
  [
    #import "rules_abstract_machine.typ": rules-machine-array
    #v(0.5em)
    #rules-machine-array
  ],
  caption: [Extension de la machine abstraite pour les tableaux.],
) <figure:abstract-machine-array>

#figure(
  placement: top,
  [
    #import "rules_type_system.typ": rules-type-array
    #rules-type-array
  ],
  caption: [Extension des règles de typage pour les tableaux.],
) <figure:type-system-rules-array>

#figure(
  placement: top,
  zebraw[
    ```C
    typedef struct str              { int cap; int len; char* buf         } str;
    typedef struct pair_str_str     { str fst; str snd;                   } pair_str_str;
    typedef struct tab_pair_str_str { int cap; int len; pair_str_str* buf } tab_pair_str_str;

    int _search(tab_pair_str_str t, str x, int start, int end) {
      int res;
      if (start == end) { res = start; }
      else {
        int mid = (start + end) / 2;
        if (t[mid] == x) { res = mid; }
        else if (t[mid] < x) {
          res = _search(copy_tab_pair_str_str(t), copy_string(x), mid + 1, end);
        } else {
          res = _search(copy_tab_pair_str_str(t), copy_string(x), start, mid);
        }
      }
      free_tab_pair_str_str(t); // libération des paramètres de la fonction
      free_str(x);
      return res;
    }

    string search(tab_pair_str_str dico, str word) {
      string res = _search(copy_tab_pair_str_str(dico), copy_str(word));
      free_tab_pair_str_str(dico); // libération des paramètres de la fonction
      free_str(word);
      return res;
    }
    ```],
  caption: [Compilation des fonctions `search` et `_search` de la
    @figure:motivating-example en C.],
) <figure:compil-smolcore-c>

Toutes les valeurs sont traitées de la même manière dans notre langage, que ça
soit à la lecture pour la libération de la mémoire ou pour les appels de
fonctions. Il est donc important de noter que cette extension ne pose pas de
problème théorique particulier. Il est à noter que n'étendons pas les preuves de
la @section:type-system, celles-ci nécessiteraient de prendre en compte les
erreurs d'accès. Ce n'est pas intrinsèquement complexe, mais cela rend les
preuves bien plus longues. De plus on remarque que notre discipline mémoire sans
aliasing entre les variables nous permettrait d'ajouter de cette façon des types
de données quelconques sans problème. On pourrait imaginer des types utiles pour
de l'affichage graphique comme un type bouton ou tableau en s'inspirant de
HyperCard et Lil.

Le langage SmolScript ne fait pas d'allocations dynamiques sans cette extension
des tableaux. Une façon de le montrer et de le compiler vers du C sans
allocations. Un des avantages d'avoir une cible de compilation nouvelle et de
permettre de tester notre interpréteur du langage. La @figure:compil-smolcore-c
montre la compilation des fonctions `search` et `_search` de la
@figure:motivating-example en C. On voit ici que l'on copie chaque argument à
chaque appel de fonction. De plus même si les appels à `_search` sont terminaux,
on ne les optimise pas. Les arguments non immédiats sont copiés explicitement
avec des fonctions de `copy` qui sont générés pour tous les types du programme.
Les arguments de type `int` eux sont déjà copiés par défaut en C et le pointeur
de pile est remonté à la fin des portés lexicale des variables ce qui libère
toutes les variables locales à valeur sur le tas. Comme on peut le voir ligne
13, 14, 20 et 21 nous libérons explicitement en fin de portée toutes les valeurs
qui ne sont pas sur le tas.


== Optimisation des appels terminaux <section:tail-call>

Notre discipline mémoire sans aliasing implique des copies mémoires
systématiques notamment pour les appels de fonctions. Nous présentons ici une
première optimisation mémoire assez classique qui est celle des appels
terminaux. Nous réfléchissons actuellement sur d'autres optimisations comme
celle de l'évitement des copies aux appels de fonctions lorsqu'elle n'est pas
nécessaire, mais nous ne la présentons pas ici. Nous supposons que tous les
appels terminaux de fonction sont annotés avec un $t$ en indice du nom de la
fonction. Par exemple les ligne 11 et 12 de la @figure:motivating-example seront
réécrites, car la fonction `_search` est une fonction terminale récursive qui
fait une recherche dichotomique sur un tableau.

La @figure:abstract-machine-tail-call décrit donc ces règles qui permettent aux
appels de fonctions terminaux de ne pas accumuler sur la pile ou le tas de la
mémoire inutile. Tout d'abord la règle #link(
  <figure:abstract-machine-tail-call>,
)[CopyTC] décrit que l'argument de la fonction doit être copié. Dans un second
temps, on libère la mémoire de toutes les variables locales du programme qui ne
seront pas utiles pendant l'appel de fonction avec la règle #link(
  <figure:abstract-machine-tail-call>,
)[DropTC]. Enfin, on fait l'appel de fonction de façon classique avec la règle
#link(
  <figure:abstract-machine-tail-call>,
)[CallTC] de la même façon que la règle #am[Call] décrite dans la sémantique en
@figure:abstract-machine.

#figure(
  [
    #import "rules_abstract_machine.typ": rules-machine-tail-call
    #rules-machine-tail-call
  ],
  caption: [Extension de la machine abstraite pour les appels terminaux.],
) <figure:abstract-machine-tail-call>

Il est important de remarquer que cette optimisation est différente de celle que
l'on peut voir dans le langage OCaml par exemple. En effet, on libère toutes les
variables locales avant l'appel de la fonction, même les valeurs qui peuvent
potentiellement être stockées sur le tas. Dans le cas d'un tableau dynamique,
ceci inclut la libération de l'espace mémoire utilisé avant l'appel de fonction.
Nous pouvons faire cela du fait que nous avons la garantie plus forte qu'en
OCaml. En effet, les variables locales sur la pile en OCaml sont garanties de ne
pas être utilisées autre part dans le programme, mais par forcément celle sur le
tas qui sont la responsabilité du ramasse-miette. L'optimisation standard
assure, pour des appels récursifs non bornés, une taille de pile bornée comme
dans une boucle standard. Notre optimisation permet elle de limiter aussi les
allocations sur le tas dans des cas d'appels récursifs tout en assurant la
taille bornée de la pile.

== Compter statiquement la mémoire <section:static-count>

Le modèle mémoire présenté limite l'aliasing et libère la mémoire d'une variable
à la fin de sa durée de vie. Cette approche simplifie grandement la gestion
mémoire et la rend plus prévisible que des systèmes asynchrones utilisant des
ramasse-miettes ou de la gestion manuelle comme en C. Dans cette optique de
prédictibilité mémoire, nous présentons ici une approche statique permettant
d'obtenir une borne sur la mémoire maximale utilisée durant l'exécution d'un
programme. Cette borne voulant être correcte, elle n'accepte qu'un sous ensemble
des programmes qui ont une dérivation de typage. La preuve de correction de
cette analyse n'a pas été fait et fait partie des travaux futurs liés à cet
article.

Tout d'abord, on explique comment on compte la mémoire durant l'exécution de la
machine abstraite en @figure:memory-dyn-compute. Ensuite, on montre une
inférence statique du maximum de mémoire utilisé à tout instant de l'exécution.
Cette inférence devrait être prouvée correcte au regard de la mesure exacte de
consommation d'un programme durant son exécution.

En @figure:memory-dyn-compute, on voit que la taille d'une valeur dépend du
nombre de valeurs immédiates dedans. Toutes les valeurs immédiates sont comptées
à 1 même si cela peut être raffinés. La taille de la mémoire $mu$ est celle de
la somme des tailles des valeurs des variables dans $mu$. La taille de la pile
de continuation $kappa$ est le nombre d'éléments dans la pile. Chaque
continuation a une taille arbitraire égale à 1, en effet les continuations ne
stockent pas de valeurs, mais uniquement des pointeurs vers du code d'où leur
taille constante. La taille d'un état $s$ est égale à 1 si est une expression et
la taille de la valeur si c'est une valeur. De même lorsque c'est une expression
l'état courant est seulement un pointeur vers du code. La taille d'une
configuration complète est la somme des tailles de $s$, $kappa$ et $mu$.


#figure(
  $
    & |c| = 1 #h(2em)
    |(v, v')| = |v| + |v'| #h(5em)
    && |[v_1, ..., v_n]| = sum_(i in [|1, n|]) |v_i| \
    & |mu = emptyset| = 0 #h(9em)
    && |mu + x : v| = |mu| + |v| \
    & abs(kappa = emptyset) = 0 #h(9em)
    && |k :: kappa| = 1 + |kappa| \
    & |s = e| = 1 #h(9.5em) && |s = v| = |v| \
    & |<<s, kappa, mu>>| = |s| + |kappa| + |mu|
  $,
  caption: [Calcul de la mémoire d'une configuration.],
) <figure:memory-dyn-compute>

#remark[]
On ne prend pas en compte la taille du programme même si dans le contexte
embarqué cela a son importance. En effet, la taille du programme dépend trop de
la méthode précise de compilation alors que la mémoire supplémentaire utilisée
par le programme est facilement exprimable dans la sémantique.

\

On présente maintenant des travaux en cours qui sont moins avancés que le reste
de l'article. La suite décrit une inférence statique de la quantité de mémoire
utilisée avec notamment les règles en @figure:static-analysis-memory.

#definition[]
L'environnement de comptage $gamma$ est une liste d'association entre les
variables et un nombre entier naturel dans $NN$. On met volontairement en
parallèle $gamma$ et l'environnement de typage $Gamma$ utilisé en
@section:type-system. Il est défini de cette façon :
$
  gamma ::= | emptyset | gamma + x : n quad quad "with" n in NN
$

#definition[]
Le jugement de comptage s'écrit $gamma, m "|-" e : r => gamma', m'$ et décrit
que dans un environnement de comptage $gamma$ et une borne mémoire actuelle de
$m$ alors l'expression $e$ va s'évaluer à une valeur de taille bornée par $r$,
la borne du "résultat". On obtient alors le nouvel environnement de comptage
$gamma'$ bornée en taille par $m'$, la borne "maximale".

#definition[]
La taille d'un environnement de comptage $gamma$ est la somme des bornes de
chacune des variables dans $gamma$ définit comme ceci : $|emptyset| = 0$ et
$|gamma + x : n| = |gamma| + n$.

#figure(
  rule-set(
    prooftree(rule(
      $(gamma + x : m)(x) = m$,
    )),
    prooftree(rule(
      $y != x$,
      $gamma(x) = m$,
      $(gamma + y : m)(x) = m$,
    )),
  ),
  caption: [Accès à la borne mémoire d'une variable $x$ dans l'environnement
    $gamma$ : $gamma(x) = m$.],
)

#figure(
  rule-set(
    prooftree(rule(
      $(gamma + x : n)[x := m] = gamma + x : m$,
    )),
    prooftree(rule(
      $x != y$,
      $gamma[x := m] = gamma'$,
      $(gamma + y : n)[x := m] = gamma' + y : n$,
    )),
    prooftree(rule(
      $x != y$,
      $gamma[x := m] = gamma'$,
      $(gamma + y : n)[x := m] = gamma' + y : n$,
    )),
  ),
  caption: [Modification de l'environnement de comptage :
    $gamma[x := n] = gamma'$.],
)

#let asm(c) = link(<figure:static-analysis-memory>, c)

La @figure:static-analysis-memory décrit l'ensemble des règles pour inférer
statiquement la mémoire. On suppose ici décrire un programme sans appel de
fonction. Notre inférence a vocation à décrire les appels de fonctions, mais ce
travail est laissé pour nos travaux futurs. Les règles #asm[Unit],
#asm[Int],#asm[Bool] et #asm[Vec] nous donnent le fait que les valeurs
immédiates sont de taille 1. La règle #asm[Var] va simplement chercher la taille
de la variable dans $gamma$. La règle #asm[Index] décrit le fait que la taille
d'un élément du tableau est considérée comme aussi grande que la taille du
tableau elle-même. En effet, on fait une estimation et on ne fait pas
d'inférence sur ce qu'il y a précisément dans le tableau. Toutes les règles font
ce raisonnement en prenant toujours le pire cas pour obtenir une borne max de la
consommation mémoire. Une bonne règle pour voir cela est la règle #asm[If] qui
fait le max des deux branches, car on ne peut pas savoir statiquement laquelle
va être prise. La boucle #asm[While] est obligée d'assurer qu'aucune mémoire
n'est alloué durant le corps de la boucle, parce qu'onn ne sait pas combien de
fois elle va être exécuté.

#figure(
  [
    #import "static_memory_analysis.typ": static-counting-rules
    #static-counting-rules
  ],
  caption: [Analyse statique d'une borne mémoire à l'exécution d'une
    expression.],
) <figure:static-analysis-memory>

Si on ne trouve pas de dérivation de ce jugement pour un programme qui type, on
peut en déduire que notre inférence considère que le programme va utiliser une
quantité mémoire infinie. Sur ces programmes, on ne peut donc pas donner de
garantie mémoire.

Le calcul de cette borne est quelque chose qui est fait après le typage du
programme. Les règles sont assez strictes donc font une approximation assez
basique. Nous utilisons ici grandement le fait que chaque variable est libérée à
la fin de la portée lexicale. Peu de programmes satisfont un jugement de
comptage. Par exemple le programme
$"let" x = [] "in" "while"("false") { x."push"(4) }$ n'en a pas, car nous
forçons que le corps d'une boucle $"while"$ n'augmente pas la borne maximale
d'usage mémoire. En effet, on ne peut pas inférer de façon générale le nombre de
fois qu'une boucle va être exécutée, il faut donc que celle-ci n'alloue aucune
mémoire persistant à l'exécution de la boucle. Évidemment dans cet exemple
simpliste, on aurait pu déterminer statiquement qu'on n'exécute jamais la
boucle.

#conjecture[] <conjecture:correctness-static-counting>
Pour un programme qui type et qui a une dérivation de comptage qui nous donne
une borne maximale d'utilisation mémoire. Alors cette borne est correcte du
point de l'exécution pour ce programme de la machine abstraite.

= Conclusion et travail futur <section:conclusion-future-work>

Notre objectif principal est de fournir une plateforme de programmation pour le
SmolPhone. Nous nous sommes concentrés ici sur l'étude d'un langage cœur et sa
gestion mémoire. Nous voulons une gestion prévisible de la mémoire, nous
excluons donc un ramasse-miette asynchrone. Nous souhaitons un modèle mémoire
simple, nous excluons donc un usage manuel de la mémoire. Nous proposons une
approche entre ces deux approches en utilisant de la copie à la lecture inspirée
du langage Lil et du $lambda$-calcul avec appel par valeur. Cette approche de
copie systématique assure un modèle mémoire strict sans aliasing permettant une
gestion entièrement basée sur les portées lexicales des variables. Nous avons
présenté la syntaxe, sémantique et système de type du langage SmolScript. La
correction du système de type a été prouvée par rapport à la machine abstraite
présentée. Les extensions présentées ne sont pas encore prouvées. Elles
comportent une allocation dynamique de la mémoire, une optimisation des appels
terminaux et une borne statique de la mémoire d'un programme.

Les travaux futurs incluent des extensions additionnelles et leurs preuves de
correction. Du point de vue des preuves, nous souhaitons les étendre aux
extensions déjà présentées et potentiellement les formaliser dans un assistant
de preuve. Du point de vue des optimisations, nous souhaitons étudier plus
précisément les copies inutiles. Du point de vue des extensions, nous souhaitons
ajouter plus de types dans le langage notamment le support des types
algébriques. Du point de vue de l'inférence statique de la quantité de mémoire
utilisé, nous souhaitons affiner l'approche présentée ici et prendre en compte
les optimisations proposées dans cette analyse, en particulier les appels
terminaux. Du point de vue de l'implémentation, nous souhaitons valider notre
approche sur le matériel du SmolPhone. Implémenter un interpréteur du langage
sur le microcontrôleur est une approche, mais on peut aussi imaginer de compiler
vers du RISCV qui est supporté par le RP2350. Nous souhaitons ainsi permettre
d'utiliser un langage de script simple et sûr pour les utilisateurs de cet
appareil.



#pagebreak()
#bibliography("bib.bib")



