"
I am the layering phase of `LmSugiyamaLayout`: nodes without predecessor are in layer 1 and every other node is as high as its predecessors allow, at least the minimum length of each edge below them (one layer by default).

```
   a -> b -> d,  a -> c,  c -> d
   layer 1   a            every node as high as its
   layer 2   b   c        predecessors allow, at least
   layer 3   d            the minimum length of each edge
```

## Examples

```
LmLongestPathLayerer exampleCollectionHierarchy
```

## Design Rationale

- Longest path gives the fewest layers and is linear, but sources are all put on the first layer, far from their successors, which stretches edges. `LmNetworkSimplexLayerer`, the default, and `LmShortEdgesLayerer` start from my layers and shorten them.

## Usage

`LmSugiyamaLayout` holds me and sends `layersOf:connections:` with acyclic connections. I am stateless.
"
Class {
	#name : 'LmLongestPathLayerer',
	#superclass : 'Object',
	#category : 'Laymina-Layouts-Sugiyama',
	#package : 'Laymina',
	#tag : 'Layouts-Sugiyama'
}

{ #category : 'examples' }
LmLongestPathLayerer class >> exampleCollectionHierarchy [
	"Inspect the layer of each class of a class hierarchy: its depth below Collection, plus one."

	<example>
	| level |
	level := LmLevel instanceCollectionHierarchy.
	^ (self instanceDefault layersOf: level connections: level connections) inspect
]

{ #category : 'instances' }
LmLongestPathLayerer class >> instanceDefault [

	<sampleInstance>
	^ self new
]

{ #category : 'private' }
LmLongestPathLayerer >> adjacencyOf: aLevel from: aCollection using: aBlock [
	"Answer for each node of aLevel the nodes it leads to through the connections of aCollection, each turned into (from -> to) by aBlock."

	| adjacency |
	adjacency := IdentityDictionary new.
	aLevel nodes do: [ :each | adjacency at: each put: OrderedCollection new ].
	aCollection do: [ :each |
		| link |
		link := aBlock value: each.
		(adjacency at: link key) add: link value ].
	^ adjacency
]

{ #category : 'layering' }
LmLongestPathLayerer >> layersOf: aLevel connections: aCollection [
	"Answer an IdentityDictionary mapping each node of aLevel to its layer (1 for nodes without predecessor): as high as the acyclic connections of aCollection allow, each crossing at least its minimum length (LmLevel>>minimumLengthBetween:and:)."

	| layers predecessors |
	predecessors := self adjacencyOf: aLevel from: aCollection using: [ :each | each value -> each key ].
	layers := IdentityDictionary new.
	(self
		 topologicalOrderOf: aLevel
		 predecessors: predecessors
		 successors: (self adjacencyOf: aLevel from: aCollection using: [ :each | each ])) do: [ :node |
			layers at: node put: ((predecessors at: node)
				 inject: 1
				 into: [ :max :each | max max: (layers at: each) + (aLevel minimumLengthBetween: each and: node) ]) ].
	^ layers
]

{ #category : 'private' }
LmLongestPathLayerer >> topologicalOrderOf: aLevel predecessors: aPredecessorDictionary successors: aSuccessorDictionary [
	"Answer the nodes of aLevel so that each comes after its predecessors (Kahn), starting in level order."

	| pending queue order |
	pending := IdentityDictionary new.
	aLevel nodes do: [ :each | pending at: each put: (aPredecessorDictionary at: each) size ].
	queue := OrderedCollection withAll: (aLevel nodes select: [ :each | (pending at: each) isZero ]).
	order := OrderedCollection new.
	[ queue isEmpty ] whileFalse: [
		| node |
		node := queue removeFirst.
		order add: node.
		(aSuccessorDictionary at: node) do: [ :each |
			pending at: each put: (pending at: each) - 1.
			(pending at: each) isZero ifTrue: [ queue add: each ] ] ].
	^ order
]
