"
I am a directed edge of an `LmGraph`, from a source node to a target node, representing a model (by default the association of the models of my ends). My ends may be at different depths of the graph, or be the same node (a loop).

## Examples

```
LmEdge instanceSuperclass
```

## Design Rationale

- I only connect nodes; how I am drawn is decided by the layout result: an `LmEdgeRoute` per edge, computed by an `LmRouter`.
- Edges between siblings take part in the layout of their parent; other edges (across levels) only reach the router.

## Usage

1. `LmGraph>>addEdgeFrom:to:model:` creates me, after checking that both ends belong to the graph.
2. `LmLevel` groups the edges between siblings for layouts; routers and `LmLayoutResult>>routeOf:` use me as a key.

I am immutable once created.
"
Class {
	#name : 'LmEdge',
	#superclass : 'Object',
	#instVars : [
		'source',
		'target',
		'model'
	],
	#category : 'Laymina-Graph',
	#package : 'Laymina',
	#tag : 'Graph'
}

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

{ #category : 'accessing' }
LmEdge >> connects: aNode to: anotherNode [
	"Answer whether I join the two nodes, in either direction."

	^ (source == aNode and: [ target == anotherNode ]) or: [ source == anotherNode and: [ target == aNode ] ]
]

{ #category : 'accessing' }
LmEdge >> isLoop [

	^ source == target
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
LmEdge >> target [

	^ target
]
