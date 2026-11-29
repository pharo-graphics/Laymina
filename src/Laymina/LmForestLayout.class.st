"
I am the root of the layouts drawing a spanning forest of a level: `LmTreeLayout`, `LmClusterTreeLayout`, `LmNonLayeredTreeLayout` and `LmRadialTreeLayout`. I hold what decides the shape of the forest, which predecessor a node hangs under (`parents`) and in which order roots and siblings come (`childrenSortBlock:`), and I build the forest with `forestOf:` (see `LmSpanningForest`). My subclasses decide where its nodes go. See `LmLayout` for what all layouts share.

## Examples

```
LmForestLayout exampleDeepestParents.
LmForestLayout exampleSortedChildren
```

`LmBlocGraphBuilder exampleTreeDeepestParentsLarge` and `LmBlocGraphBuilder exampleTreeSortedChildren` (package `Laymina-Bloc`) show the drawings.

## Design Rationale

- **Two parent choices.** `#first` (the default) keeps the first predecessor reaching a node in a depth-first walk, following the order of the edges. `#deepest` keeps the predecessor on the deepest layer of a longest-path layering: in a dependency graph, a node then hangs under the last node depending on it, and shortcuts (edges skipping layers) no longer flatten the tree. This is what Roassal calls a dominance tree; it is not the dominator tree of graph theory.
- **A parameter for parents, a block for the order.** `parents` is an `LmParameter`, so a layout studio can offer it. The children order compares models with a block, which is not pure data, so it stays out of `parameters`.
- **Keep the graph order by default.** Without `childrenSortBlock:`, roots and siblings keep the order of the graph: my default order is a block answering the nodes it receives.
- **Stable sort.** Siblings comparing equal keep their graph order, since `sort:` is a merge sort.

## Usage

1. Users set `parents:` and `childrenSortBlock:` on an instance of a subclass, with its other parameters.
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
		'childrenOrder'
	],
	#category : 'Laymina-Layouts',
	#package : 'Laymina',
	#tag : 'Layouts'
}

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
	graph := self notATreeGraph.
	graph layout: self instanceSortedChildren.
	^ graph computeLayout inspect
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
			'Which predecessor a node hangs under: the first one reaching it in a depth-first walk, or the one on the deepest layer (a dominance tree of a dependency graph).'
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

{ #category : 'placing' }
LmForestLayout >> forestOf: aLevel [
	"Answer the spanning forest of aLevel that I lay out, built with my parent choice and children order."

	^ LmSpanningForest of: aLevel parents: parents order: childrenOrder
]

{ #category : 'initialization' }
LmForestLayout >> initialize [

	super initialize.
	parents := #first.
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
