"
I am a node of an `LmGraph`: I wrap a domain model and have an extent. When I have children I am a compound node: my extent then only acts as a minimum and the layout engine sizes me around my children plus my padding. See `LmNodeContainer` for what I share with the graph.

```
   leaf:      [a]  extent 30 @ 20
   compound:  +-B (padding p)---+   my extent is only a minimum:
              |  [c]   [d]      |   the engine sizes me around my
              +-----------------+   children plus my padding
```

## Examples

```
LmNode instanceLeaf.
LmNode instanceTop
```

## Design Rationale

- My extent is a fixed input: Laymina lays out visualizations, where node sizes come from the toolkit (`LmBlocGraphBuilder` measures elements) and are not negotiated by the layout.
- My layout is an `LmInheritedLayout` by default, so I use the layout of my parent unless told otherwise; my default padding is 10.
- `commonContainerWith:` answers the deepest container holding both me and another node; edge routes are expressed in its coordinates.

## Usage

1. `LmGraph>>addNode:extent:in:` creates me; nobody else does.
2. Users read me back with `LmGraph>>nodeFor:` and set `layout:`, `padding:` or `extent:`.
3. `LmLayoutEngine` reads my extent, children and effective layout; `LmLayoutResult` answers my bounds.

## Invariants and Assumptions

- My parent is the graph or another node of the same graph and never changes.
"
Class {
	#name : 'LmNode',
	#superclass : 'LmNodeContainer',
	#instVars : [
		'model',
		'extent',
		'parent'
	],
	#category : 'Laymina-Graph',
	#package : 'Laymina',
	#tag : 'Graph'
}

{ #category : 'instances' }
LmNode class >> instanceLeaf [
	"The node of a class in a class hierarchy."

	<sampleInstance>
	^ LmGraph instanceCollectionHierarchy nodeFor: Collection
]

{ #category : 'instances' }
LmNode class >> instanceTop [
	"A package node holding class nodes."

	<sampleInstance>
	^ LmGraph instanceNestedPackages nodeFor: 'Collections'
]

{ #category : 'private' }
LmNode class >> model: anObject extent: aPoint parent: aContainer [
	"Answer a node; only LmGraph creates nodes so that it can register and validate them."

	^ self new setModel: anObject extent: aPoint parent: aContainer
]

{ #category : 'queries' }
LmNode >> commonContainerWith: aNode [
	"Answer the deepest container (a node or the graph) holding both aNode and me, excluding us."

	| ancestors |
	ancestors := IdentitySet new.
	parent ancestorsDo: [ :each | ancestors add: each ].
	aNode parent ancestorsDo: [ :each | (ancestors includes: each) ifTrue: [ ^ each ] ].
	^ self graph
]

{ #category : 'accessing' }
LmNode >> extent [
	"Answer my extent when I am a leaf, or my minimum extent when I have children."

	^ extent
]

{ #category : 'accessing' }
LmNode >> extent: aPoint [

	extent := aPoint
]

{ #category : 'accessing' }
LmNode >> graph [

	^ parent graph
]

{ #category : 'initialization' }
LmNode >> initialize [

	super initialize.
	layout := LmInheritedLayout new.
	padding := 10.
	extent := 0 @ 0
]

{ #category : 'testing' }
LmNode >> isDummyVertex [
	"Answer whether I am a dummy vertex of an LmLayering, a bend of a long edge: I am not, I am a node of the graph."

	^ false
]

{ #category : 'testing' }
LmNode >> isInside: aContainer [
	"Answer whether aContainer holds me, directly or through other containers."

	parent ancestorsDo: [ :each | each == aContainer ifTrue: [ ^ true ] ].
	^ false
]

{ #category : 'accessing' }
LmNode >> model [

	^ model
]

{ #category : 'accessing' }
LmNode >> parent [

	^ parent
]

{ #category : 'printing' }
LmNode >> printOn: aStream [

	aStream
		nextPutAll: 'LmNode(';
		print: model;
		nextPut: $)
]

{ #category : 'initialization' }
LmNode >> setModel: anObject extent: aPoint parent: aContainer [

	model := anObject.
	extent := aPoint.
	parent := aContainer
]
