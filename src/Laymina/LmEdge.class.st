"
I am a directed edge of an `LmGraph`, from a source node to a target node, representing a model (by default the association of the models of my ends). My ends may be at different depths of the graph, or be the same node (a loop). When one end is inside a container, I may be drawn as reaching the container instead (`headContainer:`, `tailContainer:`, dot's lhead and ltail): routers stop me at its border (`clippingSource`, `clippingTarget`), unless it holds both my ends.

```
   source --------> target        a loop:    +--+
                                                [a]  |
   headContainer: B                             +----+
   [a] ------> +-B-------+
               |  [c]    |    drawn to the border of B instead of c
               +---------+
```

## Examples

```
LmEdge instanceSuperclass.
LmEdge exampleWeightAndMinimumLength
```

## Design Rationale

- I only connect nodes; how I am drawn is decided by the layout result: an `LmEdgeRoute` per edge, computed by an `LmRouter`.
- Edges between siblings take part in the layout of their parent; other edges (across levels) only reach the router.
- My **weight** (how hard the layered layout tries to keep me short and straight) and **minimum length** (how many layers I cross at least) are 1 by default; they are integers, as in dot, checked when set. They are attributes rather than subclasses: every edge has them, and they combine freely.

## Usage

1. `LmGraph>>addEdgeFrom:to:model:` creates me, after checking that both ends belong to the graph.
2. `LmLevel` groups the edges between siblings for layouts; routers and `LmLayoutResult>>routeOf:` use me as a key.

My ends and model never change; my weight and minimum length can be set until a layout runs (`LmLevel` reads them when it is created).

An edge may carry a label (`labelExtent:`, nil by default): `LmEdgeRoute>>labelBounds` places it at the middle of the route, and a layered layout keeps room for it.
"
Class {
	#name : 'LmEdge',
	#superclass : 'Object',
	#instVars : [
		'source',
		'target',
		'model',
		'weight',
		'minimumLength',
		'headContainer',
		'tailContainer',
		'labelExtent'
	],
	#category : 'Laymina-Graph',
	#package : 'Laymina',
	#tag : 'Graph'
}

{ #category : 'examples' }
LmEdge class >> exampleWeightAndMinimumLength [
	"Inspect a heavy edge and a long edge, with their weight and minimum length."

	<example>
	^ ({
		   self instanceHeavy.
		   self instanceLong } collect: [ :each | each -> (each weight @ each minimumLength) ]) inspect
]

{ #category : 'instances' }
LmEdge class >> instanceHeavy [
	"The edge from a to x of LmNetworkSimplexLayerer class>>hangingNodeGraph: of weight 3, the layered layout tries three times harder to keep it short."

	<sampleInstance>
	^ LmNetworkSimplexLayerer hangingNodeGraph edges detect: [ :each | each weight = 3 ]
]

{ #category : 'instances' }
LmEdge class >> instanceLong [
	"The edge from c to d of LmNetworkSimplexLayerer class>>hangingNodeGraph: the layered layout puts d at least two layers below c."

	<sampleInstance>
	^ LmNetworkSimplexLayerer hangingNodeGraph edges detect: [ :each | each minimumLength = 2 ]
]

{ #category : 'instances' }
LmEdge class >> instanceSuperclass [
	"The edge from Collection to SequenceableCollection."

	<sampleInstance>
	^ LmGraph instanceCollectionHierarchy edges first
]

{ #category : 'private' }
LmEdge class >> source: aNode target: anotherNode model: anObject [
	"Answer an edge; only LmGraph creates edges so that it can validate their ends."

	^ self new setSource: aNode target: anotherNode model: anObject
]

{ #category : 'private' }
LmEdge >> clipping: anEnd in: aContainer other: theOtherEnd [

	^ (aContainer isNotNil and: [ (anEnd isInside: aContainer) and: [ (theOtherEnd isInside: aContainer) not ] ])
		  ifTrue: [ aContainer ]
		  ifFalse: [ anEnd ]
]

{ #category : 'accessing' }
LmEdge >> clippingSource [
	"Answer the node whose border my route starts at: my tail container when it holds my source and not my target, my source otherwise."

	^ self clipping: source in: tailContainer other: target
]

{ #category : 'accessing' }
LmEdge >> clippingTarget [
	"Answer the node whose border my route ends at: my head container when it holds my target and not my source, my target otherwise."

	^ self clipping: target in: headContainer other: source
]

{ #category : 'accessing' }
LmEdge >> connects: aNode to: anotherNode [
	"Answer whether I join the two nodes, in either direction."

	^ (source == aNode and: [ target == anotherNode ]) or: [ source == anotherNode and: [ target == aNode ] ]
]

{ #category : 'testing' }
LmEdge >> hasLabel [

	^ labelExtent isNotNil
]

{ #category : 'accessing' }
LmEdge >> headContainer [
	"Answer the container at whose border my route ends instead of at my target (dot's lhead), or nil."

	^ headContainer
]

{ #category : 'accessing' }
LmEdge >> headContainer: aNode [
	"End my route at the border of aNode, a container holding my target and not my source (dot's lhead); a container that does not is ignored when routing."

	headContainer := aNode
]

{ #category : 'initialization' }
LmEdge >> initialize [

	super initialize.
	weight := 1.
	minimumLength := 1
]

{ #category : 'accessing' }
LmEdge >> isLoop [

	^ source == target
]

{ #category : 'accessing' }
LmEdge >> labelExtent [
	"Answer the extent of my label, nil when I have none."

	^ labelExtent
]

{ #category : 'accessing' }
LmEdge >> labelExtent: aPoint [
	"Give me a label of extent aPoint, drawn at the middle of my route; a layered layout keeps room for it."

	labelExtent := aPoint
]

{ #category : 'accessing' }
LmEdge >> minimumLength [
	"Answer how many layers I cross at least in a layered layout (1 by default: my target is at least one layer below my source)."

	^ minimumLength
]

{ #category : 'accessing' }
LmEdge >> minimumLength: anInteger [
	"Set how many layers I cross at least in a layered layout: a positive integer."

	(anInteger isInteger and: [ anInteger >= 1 ]) ifFalse: [
		LmInvalidGraphError signal: 'The minimum length of an edge must be a positive integer' ].
	minimumLength := anInteger
]

{ #category : 'accessing' }
LmEdge >> model [

	^ model
]

{ #category : 'accessing' }
LmEdge >> otherEnd: aNode [

	^ source == aNode
		  ifTrue: [ target ]
		  ifFalse: [ source ]
]

{ #category : 'printing' }
LmEdge >> printOn: aStream [

	aStream
		nextPutAll: 'LmEdge(';
		print: source model;
		nextPutAll: ' -> ';
		print: target model;
		nextPut: $)
]

{ #category : 'initialization' }
LmEdge >> setSource: aNode target: anotherNode model: anObject [

	source := aNode.
	target := anotherNode.
	model := anObject
]

{ #category : 'accessing' }
LmEdge >> source [

	^ source
]

{ #category : 'accessing' }
LmEdge >> tailContainer [
	"Answer the container at whose border my route starts instead of at my source (dot's ltail), or nil."

	^ tailContainer
]

{ #category : 'accessing' }
LmEdge >> tailContainer: aNode [
	"Start my route at the border of aNode, a container holding my source and not my target (dot's ltail); a container that does not is ignored when routing."

	tailContainer := aNode
]

{ #category : 'accessing' }
LmEdge >> target [

	^ target
]

{ #category : 'accessing' }
LmEdge >> weight [
	"Answer how strongly I want to be short and straight (1 by default): the layered layout counts me that many times when it shortens edges and orders layers."

	^ weight
]

{ #category : 'accessing' }
LmEdge >> weight: anInteger [
	"Set how strongly I want to be short and straight: a non-negative integer, 0 meaning that I do not matter."

	(anInteger isInteger and: [ anInteger >= 0 ]) ifFalse: [
		LmInvalidGraphError signal: 'The weight of an edge must be a non-negative integer' ].
	weight := anInteger
]
