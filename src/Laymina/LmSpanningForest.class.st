"
I am a spanning forest of an `LmLevel`: for each node, its parent in the forest (through `childrenOf:`), its depth and its place in a depth-first walk. Tree layouts draw me and leave the other edges to the router.

## Examples

```
LmSpanningForest exampleCollectionHierarchy
```

## Design Rationale

- **Every graph has one.** Roots are the nodes without predecessor, in level order, then the first node of each part not reached yet (a cycle without entry). A node is the child of the first node reaching it in a depth-first walk following the edges in their order, so a second parent, an edge closing a cycle, a loop or a parallel edge is simply not part of me.
- **One definition for all tree layouts.** `LmTreeLayoutRun`, `LmClusterTreeLayoutRun` and `LmRadialTreeLayout` share me, so they agree on roots, parents and depths.

## Usage

Tree layouts create me with `of:` for one level and read `roots`, `order`, `childrenOf:`, `depthOf:`, `isLeaf:`, `height` and `leafCountOf:`. I am computed once, at creation, and not changed afterwards.

## Implementation Notes

- The walk is recursive (`grow:depth:visited:`): very deep trees use a deep stack.
- `leafCountOf:` walks the subtree each time it is asked.

## Invariants and Assumptions

- Every node of the level is in exactly one tree; roots have depth 0 and a child is one deeper than its parent.
- `order` lists each node before its children, and children in the order of the edges.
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

{ #category : 'instances' }
LmSpanningForest class >> instanceCollectionHierarchy [
	"The spanning forest of a small class hierarchy: a single tree rooted at Collection."

	<sampleInstance>
	^ self of: LmLevel instanceCollectionHierarchy
]

{ #category : 'instance creation' }
LmSpanningForest class >> of: aLevel [

	^ self new setLevel: aLevel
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
LmSpanningForest >> grow: aNode depth: anInteger visited: aSet [

	| children |
	children := OrderedCollection new.
	childrenOf at: aNode put: children.
	depthOf at: aNode put: anInteger.
	order add: aNode.
	(level successorsOf: aNode) do: [ :each |
		(aSet includes: each) ifFalse: [
			aSet add: each.
			children add: each.
			self grow: each depth: anInteger + 1 visited: aSet ] ]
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
LmSpanningForest >> setLevel: aLevel [
	"Take a spanning forest of aLevel: roots are the nodes without predecessor, in level order, then the first unreached node of each remaining cycle. Each node is the child of the first node that reaches it in a depth-first walk following the edges in their order."

	| visited |
	level := aLevel.
	roots := OrderedCollection new.
	order := OrderedCollection new.
	childrenOf := IdentityDictionary new.
	depthOf := IdentityDictionary new.
	visited := IdentitySet new.
	(aLevel nodes select: [ :each | (aLevel predecessorsOf: each) isEmpty ]) , aLevel nodes do: [ :each |
		(visited includes: each) ifFalse: [
			visited add: each.
			roots add: each.
			self grow: each depth: 0 visited: visited ] ]
]
