"
I run one transpose step of `LmMedianCrossingReducer` on an `LmLayering`: I swap two neighbors of a layer when their edges cross less the other way round, until no swap helps, visiting again only the layers next to a swap and, in them, only the pairs with a dirty vertex (one that moved, or whose neighbor moved).

## Examples

```
LmTransposeRun exampleCrossingsBeforeAndAfter
```

## Design Rationale

- I number the vertices from 1, layer by layer, once per transpose, and keep their places, the numbers of their neighbors, and their dirty marks in arrays: the dictionaries and sets keyed by vertex the transpose used before took most of its time (2000 nodes and 5000 edges: crossing reduction 3.9 s to 1.3 s).
- I keep my own layers as numbers and put the changed ones back in the layering once, at the end: a swap never splits a cluster nor reorders vertices kept in order (`LmLayering>>keepsOrderOf:and:`), so `LmLayering>>layerAt:put:` would leave them as they are.
- A pair with no dirty vertex was already tested with the same places around it: skipping it gives the same orders as testing every pair.

## Usage

`LmMedianCrossingReducer>>transpose:` creates me on its layering (`on:`) and sends me `run`; I am then dropped. I change the layering in place.
"
Class {
	#name : 'LmTransposeRun',
	#superclass : 'Object',
	#instVars : [
		'layering',
		'vertices',
		'numbers',
		'positions',
		'predecessors',
		'successors',
		'pending',
		'testing',
		'layers',
		'changed'
	],
	#category : 'Laymina-Layouts-Sugiyama',
	#package : 'Laymina',
	#tag : 'Layouts-Sugiyama'
}

{ #category : 'examples' }
LmTransposeRun class >> exampleCrossingsBeforeAndAfter [
	"Inspect the crossings of a random layering before and after one transpose."

	<example>
	| run before |
	run := self instanceOnRandomGraph.
	before := run layering crossingCount.
	run run.
	^ (before -> run layering crossingCount) inspect
]

{ #category : 'instances' }
LmTransposeRun class >> instanceOnRandomGraph [
	"A run on the layering of a random acyclic graph of 200 nodes and 500 edges, in the layers of the network simplex, its vertices in their first order."

	<sampleInstance>
	| level |
	level := LmLevel childrenOf: LmSugiyamaBenchmark instanceSmall graph.
	^ self on: (LmLayering
		   level: level
		   layers: (LmSugiyamaLayout new effectiveLayerer layersOf: level connections: level connections)
		   connections: level connections)
]

{ #category : 'instance creation' }
LmTransposeRun class >> on: aLayering [
	"Answer a run transposing the neighbors of the layers of aLayering."

	^ self new setLayering: aLayering
]

{ #category : 'private' }
LmTransposeRun >> balanceOf: someNeighbors and: otherNeighbors [
	"Answer how many more pairs of edges cross with the edges to someNeighbors starting left of those to otherNeighbors than the other way round (LmMedianCrossingReducer>>crossingBalanceOf:and:positions:, on numbers)."

	| sum |
	sum := 0.
	someNeighbors do: [ :each |
		| position |
		position := positions at: each.
		otherNeighbors do: [ :other |
			| otherPosition |
			otherPosition := positions at: other.
			position > otherPosition
				ifTrue: [ sum := sum + 1 ]
				ifFalse: [ position < otherPosition ifTrue: [ sum := sum - 1 ] ] ] ].
	^ sum
]

{ #category : 'accessing' }
LmTransposeRun >> layering [

	^ layering
]

{ #category : 'private' }
LmTransposeRun >> markMoved: aNumber [
	"The vertex numbered aNumber changed place: it is dirty for the next visit of its layer, and so are its neighbors in the layers above and below."

	pending at: aNumber put: true.
	(predecessors at: aNumber) do: [ :each | pending at: each put: true ].
	(successors at: aNumber) do: [ :each | pending at: each put: true ]
]

{ #category : 'private' }
LmTransposeRun >> numbersOf: someVertices [

	^ someVertices asArray collect: [ :each | numbers at: each ]
]

{ #category : 'running' }
LmTransposeRun >> run [
	"Swap neighbors of a layer as long as a swap lowers the crossings of their edges with the layers above and below. A swap only changes the crossings around its layer, so only the layers next to a change are visited again (as dot does), and in them only the pairs with a dirty vertex: one whose place or whose neighbors' places changed. Each swap lowers the crossing count, so this ends. The layers changed are put back in the layering at the end: a swap never splits a cluster nor reorders vertices kept in order, so LmLayering>>layerAt:put: leaves them as they are."

	| candidates |
	candidates := (1 to: layers size) asOrderedCollection.
	[ candidates isEmpty ] whileFalse: [
		| index |
		index := candidates removeFirst.
		(self transposeLayer: index) ifTrue: [
			changed add: index.
			index - 1 to: index + 1 do: [ :each |
			((each between: 1 and: layers size) and: [ (candidates includes: each) not ]) ifTrue: [ candidates add: each ] ] ] ].
	changed do: [ :each | layering layerAt: each put: ((layers at: each) collect: [ :number | vertices at: number ]) ]
]

{ #category : 'initialization' }
LmTransposeRun >> setLayering: aLayering [
	"Number the vertices of aLayering from 1, layer by layer, and keep each layer as numbers and, for each number, its place in its layer and the numbers of its neighbors above and below. Every vertex starts dirty."

	| all |
	layering := aLayering.
	all := OrderedCollection new.
	numbers := IdentityDictionary new.
	positions := OrderedCollection new.
	layers := aLayering layers
		          collect: [ :layer |
			          layer asArray doWithIndex: [ :each :index |
				          all add: each.
				          positions add: index.
				          numbers at: each put: all size ].
			          (all size - layer size + 1 to: all size) asArray ]
		          as: Array.
	vertices := all asArray.
	positions := positions asArray.
	predecessors := vertices collect: [ :each | self numbersOf: (aLayering predecessorsOf: each) ].
	successors := vertices collect: [ :each | self numbersOf: (aLayering successorsOf: each) ].
	pending := Array new: vertices size withAll: true.
	testing := Array new: vertices size withAll: false.
	changed := Set new
]

{ #category : 'private' }
LmTransposeRun >> shouldSwap: aNumber and: itsRightNeighbor [
	"Answer whether the vertices numbered aNumber and itsRightNeighbor may change places and their edges cross less when they do."

	^ (layering keepsOrderOf: (vertices at: aNumber) and: (vertices at: itsRightNeighbor)) not and: [
		  (self balanceOf: (predecessors at: aNumber) and: (predecessors at: itsRightNeighbor))
		  + (self balanceOf: (successors at: aNumber) and: (successors at: itsRightNeighbor)) > 0 ]
]

{ #category : 'private' }
LmTransposeRun >> startTesting: aLayer [
	"The dirty vertices of aLayer become the ones to test in this visit, and none stays dirty for the next one; answer whether there is any to test."

	| any |
	any := false.
	aLayer do: [ :each |
		(pending at: each) ifTrue: [ any := true ].
		testing at: each put: (pending at: each).
		pending at: each put: false ].
	^ any
]

{ #category : 'private' }
LmTransposeRun >> swap: anIndex in: aLayer [
	"Swap the vertices at anIndex and anIndex + 1 of aLayer: both are tested again in this visit, dirty for the next one, and so are their neighbors."

	| left right |
	left := aLayer at: anIndex.
	right := aLayer at: anIndex + 1.
	aLayer swap: anIndex with: anIndex + 1.
	positions
		at: right put: anIndex;
		at: left put: anIndex + 1.
	testing
		at: left put: true;
		at: right put: true.
	self markMoved: left.
	self markMoved: right
]

{ #category : 'private' }
LmTransposeRun >> transposeLayer: anIndex [
	"Swap each two neighbors of layer anIndex, one of them dirty, that shouldSwap:and:, and answer whether anything was swapped. A pair with no dirty vertex was already tested with the same places around it, so it is skipped. Afterwards, the swapped vertices are dirty in the layer, and their neighbors in theirs."

	| layer swapped |
	layer := layers at: anIndex.
	(self startTesting: layer) ifFalse: [ ^ false ].
	swapped := false.
	1 to: layer size - 1 do: [ :index |
		| left right |
		left := layer at: index.
		right := layer at: index + 1.
		(((testing at: left) or: [ testing at: right ]) and: [ self shouldSwap: left and: right ]) ifTrue: [
			self swap: index in: layer.
			swapped := true ] ].
	^ swapped
]
