"
I am a spanning forest of an `LmLevel`: for each node, its parent in the forest (through `childrenOf:`), its depth and its place in a depth-first walk. Tree layouts draw me and leave the other edges to the router.

```
   level edges: a->b a->c b->c d->e     forest: a          d
                                                 / \         |
                                                b   c        e
   b->c is not in the forest (c already has a parent): the router draws it
```

## Examples

```
LmSpanningForest exampleCollectionHierarchy.
LmSpanningForest exampleDeepestParentsSorted
```

## Design Rationale

- **Every graph has one.** With the `#first` parent choice (the one of `of:`), roots are the nodes without predecessor, then the first node of each part not reached yet (a cycle without entry), and a node is the child of the first node reaching it in a depth-first walk. With `#deepest`, cycles are first broken as `LmDepthFirstCycleRemover` does, and a node is the child of its predecessor on the deepest layer of `LmLongestPathLayerer`, the first one in edge order on ties; roots are the nodes left without parent. Either way, a second parent, an edge closing a cycle, a loop or a parallel edge is simply not part of me.
- **The order is given.** The block given to `of:parents:order:` receives the roots without predecessor, or the children of a node, and answers them in the order they take; `of:` passes `[ :nodes | nodes ]`, which keeps the order of the level and of the edges.
- **One definition for all tree layouts.** `LmTreeLayoutRun` (and its subclasses) and `LmRadialTreeLayout` share me, so they agree on roots, parents and depths.

## Usage

`LmForestLayout>>forestOf:` creates me for one level with `of:parents:order:` (`of:` takes the first parents in level order); tree layouts read `roots`, `order`, `childrenOf:`, `depthOf:`, `isLeaf:`, `height` and `leafCountOf:`. I am computed once, at creation, and not changed afterwards.

## Implementation Notes

- The walks are recursive (`grow:depth:visited:order:` for `#first`, `visit:depth:` for `#deepest`): very deep trees use a deep stack.
- `#deepest` runs a cycle removal and a longest-path layering on the whole level before choosing parents.
- `leafCountOf:` walks the subtree each time it is asked.

## Invariants and Assumptions

- Every node of the level is in exactly one tree; roots have depth 0 and a child is one deeper than its parent.
- `order` lists each node before its children, and children in the order the order block answers (for `of:`, the order of the edges).
"
Class {
	#name : 'LmSpanningForest',
	#superclass : 'Object',
	#instVars : [
		'level',
		'roots',
		'order',
		'childrenOf',
		'depthOf'
	],
	#category : 'Laymina-Layouts-Tree',
	#package : 'Laymina',
	#tag : 'Layouts-Tree'
}

{ #category : 'examples' }
LmSpanningForest class >> exampleCollectionHierarchy [
	"Inspect, for each class of a small hierarchy, its depth and the number of leaves below it."

	<example>
	| forest |
	forest := self instanceCollectionHierarchy.
	^ (forest order collect: [ :each | each model -> ((forest depthOf: each) @ (forest leafCountOf: each)) ]) inspect
]

{ #category : 'examples' }
LmSpanningForest class >> exampleDeepestParentsSorted [
	"Inspect, for each node of a chain with shortcuts, its children in a forest taking the deepest parents: the shortcuts are left out."

	<example>
	| forest |
	forest := self instanceDeepestParentsSorted.
	^ (forest order collect: [ :each | each model -> ((forest childrenOf: each) collect: [ :child | child model ] as: Array) ])
		  inspect
]

{ #category : 'instances' }
LmSpanningForest class >> instanceCollectionHierarchy [
	"The spanning forest of a small class hierarchy: a single tree rooted at Collection."

	<sampleInstance>
	^ self of: LmLevel instanceCollectionHierarchy
]

{ #category : 'instances' }
LmSpanningForest class >> instanceDeepestParentsSorted [
	"The spanning forest of a chain #a #b #c #d with shortcuts from #a (LmForestLayout class>>shortcutsGraph), each node under its deepest parent, siblings in reverse alphabetical order: the chain itself."

	<sampleInstance>
	^ self
		  of: (LmLevel childrenOf: LmForestLayout shortcutsGraph)
		  parents: #deepest
		  order: [ :nodes | nodes asArray sort: [ :p :q | p model >= q model ] ]
]

{ #category : 'instance creation' }
LmSpanningForest class >> of: aLevel [
	"Answer the forest of aLevel where each node keeps the first parent reaching it, in the order of the nodes and edges."

	^ self of: aLevel parents: #first order: [ :nodes | nodes ]
]

{ #category : 'instance creation' }
LmSpanningForest class >> of: aLevel parents: aSymbol order: aBlock [
	"Answer the forest of aLevel. aSymbol chooses the parent of a node with several: #first, the first one reaching it in a depth-first walk, or #deepest, the one with the longest path from a root. aBlock answers a collection of nodes (roots, or the children of a node) in the order to use."

	^ self new setLevel: aLevel parents: aSymbol order: aBlock
]

{ #category : 'accessing' }
LmSpanningForest >> childrenOf: aNode [

	^ childrenOf at: aNode
]

{ #category : 'accessing' }
LmSpanningForest >> depthOf: aNode [
	"Answer the depth of aNode, 0 for a root."

	^ depthOf at: aNode
]

{ #category : 'private' }
LmSpanningForest >> grow: aNode depth: anInteger visited: aSet order: aBlock [

	| children |
	children := OrderedCollection new.
	childrenOf at: aNode put: children.
	depthOf at: aNode put: anInteger.
	order add: aNode.
	(aBlock value: (level successorsOf: aNode)) do: [ :each |
		(aSet includes: each) ifFalse: [
			aSet add: each.
			children add: each.
			self
				grow: each
				depth: anInteger + 1
				visited: aSet
				order: aBlock ] ]
]

{ #category : 'accessing' }
LmSpanningForest >> height [
	"Answer the number of depths of the forest."

	^ (depthOf inject: -1 into: [ :max :each | max max: each ]) + 1
]

{ #category : 'accessing' }
LmSpanningForest >> isLeaf: aNode [

	^ (childrenOf at: aNode) isEmpty
]

{ #category : 'accessing' }
LmSpanningForest >> leafCountOf: aNode [
	"Answer the number of leaves of the subtree of aNode."

	^ (self isLeaf: aNode)
		  ifTrue: [ 1 ]
		  ifFalse: [ (childrenOf at: aNode) inject: 0 into: [ :sum :each | sum + (self leafCountOf: each) ] ]
]

{ #category : 'accessing' }
LmSpanningForest >> level [

	^ level
]

{ #category : 'accessing' }
LmSpanningForest >> order [
	"Answer the nodes in depth-first order: each node comes before its children."

	^ order
]

{ #category : 'accessing' }
LmSpanningForest >> roots [

	^ roots
]

{ #category : 'initialization' }
LmSpanningForest >> setLevel: aLevel parents: aSymbol order: aBlock [

	level := aLevel.
	roots := OrderedCollection new.
	order := OrderedCollection new.
	childrenOf := IdentityDictionary new.
	depthOf := IdentityDictionary new.
	aSymbol = #deepest
		ifTrue: [ self takeDeepestParentsOrderedBy: aBlock ]
		ifFalse: [ self takeFirstParentsOrderedBy: aBlock ]
]

{ #category : 'private' }
LmSpanningForest >> takeDeepestParentsOrderedBy: aBlock [
	"Break cycles as LmDepthFirstCycleRemover does, take the longest path layer of each node (LmLongestPathLayerer), and give each node its predecessor in the deepest layer, the first one in edge order on ties. Roots are the nodes without predecessor."

	| acyclic layers parentOf |
	acyclic := (LmDepthFirstCycleRemover new acyclicConnectionsOf: level) values asOrderedCollection removeDuplicates.
	layers := LmLongestPathLayerer new layersOf: level connections: acyclic.
	parentOf := IdentityDictionary new.
	acyclic do: [ :each |
		parentOf
			at: each value
			ifPresent: [ :current | (layers at: each key) > (layers at: current) ifTrue: [ parentOf at: each value put: each key ] ]
			ifAbsent: [ parentOf at: each value put: each key ] ].
	level nodes do: [ :each | childrenOf at: each put: OrderedCollection new ].
	level nodes do: [ :each | parentOf at: each ifPresent: [ :parent | (childrenOf at: parent) add: each ] ].
	level nodes do: [ :each | childrenOf at: each put: (aBlock value: (childrenOf at: each)) asOrderedCollection ].
	roots addAll: (aBlock value: (level nodes reject: [ :each | parentOf includesKey: each ])).
	roots do: [ :each | self visit: each depth: 0 ]
]

{ #category : 'private' }
LmSpanningForest >> takeFirstParentsOrderedBy: aBlock [
	"Roots are the nodes without predecessor, in the given order, then the first unreached node of each remaining cycle. Each node is the child of the first node that reaches it in a depth-first walk following the successors in the given order."

	| visited |
	visited := IdentitySet new.
	(aBlock value: (level nodes select: [ :each | (level predecessorsOf: each) isEmpty ])) asArray , level nodes asArray do: [ :each |
		(visited includes: each) ifFalse: [
			visited add: each.
			roots add: each.
			self
				grow: each
				depth: 0
				visited: visited
				order: aBlock ] ]
]

{ #category : 'private' }
LmSpanningForest >> visit: aNode depth: anInteger [
	"Record aNode and its subtree, whose children are already known, in walk order."

	depthOf at: aNode put: anInteger.
	order add: aNode.
	(childrenOf at: aNode) do: [ :each | self visit: each depth: anInteger + 1 ]
]
