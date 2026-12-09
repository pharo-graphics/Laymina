"
I am what holds nodes in a Laymina graph: either the graph itself (`LmGraph`) or a node with children (`LmNode`). I keep my children in insertion order, the layout that places them and the padding left around them.

```
   container (the graph or a node)
     children (insertion order):  a, B, e
     layout:   places a, B and e
     padding:  room left around them, inside me
```

## Examples

```
LmNodeContainer instanceTop
```

## Design Rationale

- The graph and the compound nodes share one protocol (`children`, `layout`, `effectiveLayout`, `padding`, `isGraph`) so that `LmLayoutEngine` lays out every level the same way, bottom-up, without special-casing the top level.
- The graph is the root container, so every node has a parent: nothing is represented by nil.
- `effectiveLayout` resolves inheritance: a node whose layout is an `LmInheritedLayout` uses the layout of its parent.

## Usage

1. `LmGraph new` creates the root container; `LmGraph>>addNode:extent:in:` creates the nodes and adds them to a container through `addChild:`.
2. Users set `layout:` and `padding:` on the graph or on nodes.
3. `LmLayoutEngine>>layOut:` asks each container for its children, `effectiveLayout` and `padding`; `LmLayoutResult>>originOf:` uses `isGraph` to find absolute coordinates.

Containers are mutable while the graph is being built, and only read by layout computations.

## Invariants and Assumptions

- My children are only added by `LmGraph`, which checks that they belong to the same graph.
"
Class {
	#name : 'LmNodeContainer',
	#superclass : 'Object',
	#instVars : [
		'children',
		'layout',
		'padding'
	],
	#category : 'Laymina-Graph',
	#package : 'Laymina',
	#tag : 'Graph'
}

{ #category : 'instances' }
LmNodeContainer class >> instanceTop [
	"The graph of a class hierarchy: a container whose children are the top-level nodes."

	<sampleInstance>
	^ LmGraph instanceCollectionHierarchy
]

{ #category : 'testing' }
LmNodeContainer class >> isAbstract [

	^ self == LmNodeContainer
]

{ #category : 'private' }
LmNodeContainer >> addChild: aNode [

	children add: aNode
]

{ #category : 'enumerating' }
LmNodeContainer >> allChildrenDo: aBlock [
	"Evaluate aBlock with each node below me, depth first."

	children do: [ :each |
		aBlock value: each.
		each allChildrenDo: aBlock ]
]

{ #category : 'accessing' }
LmNodeContainer >> ancestorsDo: aBlock [
	"Evaluate aBlock with me and then each of my ancestors up to the graph."

	aBlock value: self.
	self isGraph ifFalse: [ self parent ancestorsDo: aBlock ]
]

{ #category : 'accessing' }
LmNodeContainer >> children [

	^ children
]

{ #category : 'accessing' }
LmNodeContainer >> depth [
	"Answer how many containers separate me from the graph (the graph is at depth 0)."

	^ self isGraph
		  ifTrue: [ 0 ]
		  ifFalse: [ self parent depth + 1 ]
]

{ #category : 'accessing' }
LmNodeContainer >> effectiveLayout [
	"Answer the layout that places my children, resolving inheritance."

	^ layout effectiveLayoutFor: self
]

{ #category : 'accessing' }
LmNodeContainer >> graph [
	"Answer the graph I belong to."

	^ self subclassResponsibility
]

{ #category : 'accessing' }
LmNodeContainer >> includesAncestor: aContainer [
	"Answer whether aContainer is me or one of my ancestors."

	^ self == aContainer or: [ self isGraph not and: [ self parent includesAncestor: aContainer ] ]
]

{ #category : 'initialization' }
LmNodeContainer >> initialize [

	super initialize.
	children := OrderedCollection new
]

{ #category : 'accessing' }
LmNodeContainer >> isGraph [

	^ false
]

{ #category : 'accessing' }
LmNodeContainer >> isLeaf [

	^ children isEmpty
]

{ #category : 'accessing' }
LmNodeContainer >> layout [

	^ layout
]

{ #category : 'accessing' }
LmNodeContainer >> layout: aLayout [

	layout := aLayout
]

{ #category : 'accessing' }
LmNodeContainer >> padding [

	^ padding
]

{ #category : 'accessing' }
LmNodeContainer >> padding: aNumber [

	padding := aNumber
]

{ #category : 'accessing' }
LmNodeContainer >> parent [

	^ self subclassResponsibility
]
