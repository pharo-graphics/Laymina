"
I am the root of the layouts drawing a spanning forest of a level: `LmTreeLayout`, `LmClusterTreeLayout`, `LmNonLayeredTreeLayout` and `LmRadialTreeLayout`. I hold what decides the shape of the forest, in which direction the edges are followed (`edgeDirection`), which predecessor a node hangs under (`parents`) and in which order roots and siblings come (`childrenSortBlock:`), and I build the forest with `forestOf:` (see `LmSpanningForest`). My subclasses decide where its nodes go. See `LmLayout` for what all layouts share.

```
   level (not a tree)          spanning forest           drawn by a subclass
   a -> b, a -> c, b -> c      a -> b, a -> c (b -> c    tree, cluster tree,
   d -> e                      dropped: c has a parent)  radial or non-layered
                               d -> e                    tree, one per root
```

## Examples

```
LmForestLayout exampleDeepestParents.
LmForestLayout exampleSortedChildren.
LmForestLayout exampleBackwardEdges
```

`LmBlocGraphBuilder exampleTreeDeepestParentsLarge` and `LmBlocGraphBuilder exampleTreeSortedChildren` (package `Laymina-Bloc`) show the drawings.

## Design Rationale

- **Two parent choices.** `#first` (the default) keeps the first predecessor reaching a node in a depth-first walk, following the order of the edges. `#deepest` keeps the predecessor on the deepest layer of a longest-path layering: in a dependency graph, a node then hangs under the last node depending on it, and shortcuts (edges skipping layers) no longer flatten the tree. This is what Roassal calls a dominance tree; it is not the dominator tree of graph theory.
- **Backward edges for trees drawn from their targets.** With `edgeDirection: #backward` (Telescope's default, `useIncomingLinks`), the forest is built on `LmLevel>>reversed`: roots are the nodes without outgoing edge and a node hangs under one of its targets. For a pure tree, `orientation: #bottomUp` draws the same picture; once a node has several parents, it does not: followed backward, every parent of a node hangs under it, while followed forward only one of them keeps the node. Reversing the level, not the forest, lets `#first` and `#deepest` work unchanged in both directions.
- **A parameter for parents, a block for the order.** `parents` is an `LmParameter`, so a layout studio can offer it. The children order compares models with a block, which is not pure data, so it stays out of `parameters`.
- **Keep the graph order by default.** Without `childrenSortBlock:`, roots and siblings keep the order of the graph: my default order is a block answering the nodes it receives.
- **Stable sort.** Siblings comparing equal keep their graph order, since `sort:` is a merge sort.

## Usage

1. Users set `edgeDirection:`, `parents:` and `childrenSortBlock:` on an instance of a subclass, with its other parameters.
2. A subclass asks `forestOf:` once per level: `LmRadialTreeLayout>>place:` and `LmTreeLayoutRun>>buildForest` (also used by `LmClusterTreeLayoutRun` and `LmNonLayeredTreeLayoutRun`).
3. I keep no state between two calls of `forestOf:`, so one instance can serve many containers.

## Invariants and Assumptions

- The block given to `childrenSortBlock:` answers whether its first model goes before its second one; it orders the roots without predecessor and the children of every node.
- With `#first`, the roots added for cycles without entry come after the sorted roots, in level order.
"
Class {
	#name : 'LmForestLayout',
	#superclass : 'LmLayout',
	#instVars : [
		'parents',
		'childrenOrder',
		'edgeDirection'
	],
	#category : 'Laymina-Layouts',
	#package : 'Laymina',
	#tag : 'Layouts'
}

{ #category : 'examples' }
LmForestLayout class >> exampleBackwardEdges [
	"Inspect the dependencies of the Bloc packages laid out from the packages they use: the base packages are the roots, and each package hangs under one package it uses."

	<example>
	| graph |
	graph := self packagesSample graph.
	graph layout: self instanceBackwardEdges.
	^ graph computeLayout inspect
]

{ #category : 'examples' }
LmForestLayout class >> exampleDeepestParents [
	"Inspect a chain with shortcuts laid out as a dominance tree: the shortcuts no longer flatten the chain."

	<example>
	| graph |
	graph := self shortcutsGraph.
	graph layout: self instanceDeepestParents.
	^ graph computeLayout inspect
]

{ #category : 'examples' }
LmForestLayout class >> exampleSortedChildren [
	"Inspect a graph whose roots and siblings are sorted by their model, in reverse alphabetical order."

	<example>
	| graph |
	graph := self notATreeSample graph.
	graph layout: self instanceSortedChildren.
	^ graph computeLayout inspect
]

{ #category : 'instances' }
LmForestLayout class >> instanceBackwardEdges [
	"A layout building its tree from the targets of the edges: in a dependency graph, the base packages, which use no other package, become the roots, and each package hangs under a package it uses."

	<sampleInstance>
	^ self instanceDefault
		  edgeDirection: #backward;
		  yourself
]

{ #category : 'instances' }
LmForestLayout class >> instanceDeepestParents [
	"A layout putting each node under its predecessor on the deepest layer."

	<sampleInstance>
	^ self instanceDefault
		  parents: #deepest;
		  yourself
]

{ #category : 'instances' }
LmForestLayout class >> instanceSortedChildren [
	"A layout sorting roots and siblings by their model, in reverse alphabetical order."

	<sampleInstance>
	^ self instanceDefault
		  childrenSortBlock: [ :x :y | x >= y ];
		  yourself
]

{ #category : 'testing' }
LmForestLayout class >> isAbstract [

	^ self == LmForestLayout
]

{ #category : 'describing' }
LmForestLayout class >> parametersOn: aBuilder [

	super parametersOn: aBuilder.
	(aBuilder choice: #parents)
		label: 'Parent';
		choices: #( #first #deepest );
		default: #first;
		help:
			'Which predecessor a node hangs under: the first one reaching it in a depth-first walk, or the one on the deepest layer (a dominance tree of a dependency graph).'.
	(aBuilder choice: #edgeDirection)
		label: 'Edge direction';
		choices: #( #forward #backward );
		default: #forward;
		help:
			'Forward builds the tree from source to target: roots are the nodes without incoming edge. Backward builds it from target to source: roots are the nodes without outgoing edge, and a node hangs under one of its targets.'
]

{ #category : 'samples' }
LmForestLayout class >> sampleCurvedLinks [

	<layoutSample>
	^ self smallTreeSample
		  name: 'Small tree, curved links';
		  description:
			  'The small tree with S-shaped links from each parent to its children, which leave and reach the nodes along the direction of the tree.';
		  graphParameters: { (#router -> LmLinkRouter new) };
		  yourself
]

{ #category : 'samples' }
LmForestLayout class >> sampleLargeTree [

	<layoutSample>
	^ self largeTreeSample
]

{ #category : 'samples' }
LmForestLayout class >> sampleNestedBoxes [
	<layoutSample>
	^ self nestedSample
]

{ #category : 'samples' }
LmForestLayout class >> sampleNotATree [

	<layoutSample>
	^ self notATreeSample
]

{ #category : 'samples' }
LmForestLayout class >> sampleOrthogonalLinks [

	<layoutSample>
	^ self smallTreeSample
		  name: 'Small tree, orthogonal links';
		  description:
			  'The small tree with orthogonal links, as in an org chart: each leaves its parent along the direction of the tree, turns halfway to the next level and reaches its child.';
		  graphParameters: { (#router -> LmTaxiRouter new) };
		  yourself
]

{ #category : 'samples' }
LmForestLayout class >> sampleSmallTree [

	<layoutSample>
	^ self smallTreeSample
]

{ #category : 'private - demo' }
LmForestLayout class >> shortcutsGraph [
	"Answer a chain #a #b #c #d with shortcuts from #a to every node, the shortcuts coming first: the first parent of #c and #d is #a, their deepest parent is the node before them in the chain."

	| graph |
	graph := LmGraph new.
	graph nodes: #( #a #b #c #d ) extent: [ :each | 30 @ 20 ].
	#( #( #a #d ) #( #a #c ) #( #a #b ) #( #b #c ) #( #c #d ) ) do: [ :each | graph addEdgeFromModel: each first toModel: each last ].
	^ graph
]

{ #category : 'accessing' }
LmForestLayout >> childrenSortBlock: aBlock [
	"Sort the roots and the children of each node with aBlock, which answers whether its first model goes before its second one. Without it, they keep the order of the graph."

	childrenOrder := [ :nodes | nodes asArray sort: [ :p :q | aBlock value: p model value: q model ] ]
]

{ #category : 'accessing' }
LmForestLayout >> edgeDirection [
	"Answer #forward when the forest follows the edges from source to target (roots are the nodes without incoming edge), #backward when it follows them from target to source (roots are the nodes without outgoing edge)."

	^ edgeDirection
]

{ #category : 'accessing' }
LmForestLayout >> edgeDirection: aSymbol [

	edgeDirection := aSymbol
]

{ #category : 'placing' }
LmForestLayout >> forestOf: aLevel [
	"Answer the spanning forest of aLevel that I lay out, built with my parent choice and children order, following the edges in my edge direction."

	^ LmSpanningForest
		  of: (edgeDirection = #backward
			   ifTrue: [ aLevel reversed ]
			   ifFalse: [ aLevel ])
		  parents: parents
		  order: childrenOrder
]

{ #category : 'initialization' }
LmForestLayout >> initialize [

	super initialize.
	parents := #first.
	edgeDirection := #forward.
	childrenOrder := [ :nodes | nodes ]
]

{ #category : 'accessing' }
LmForestLayout >> parents [

	^ parents
]

{ #category : 'accessing' }
LmForestLayout >> parents: aSymbol [

	parents := aSymbol
]
