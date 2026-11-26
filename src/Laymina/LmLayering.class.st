"
I am the working structure of `LmSugiyamaLayout`: the layers of a level, top to bottom, each an ordered row of vertices. Vertices are the nodes of the level plus an `LmDummyVertex` for each layer a long connection crosses; each acyclic connection becomes a chain of vertices.

## Examples

```
LmLayering exampleLayers
```

## Design Rationale

- With dummy vertices every segment joins consecutive layers, so crossing reduction and coordinate assignment only reason about adjacent rows, and the dummies give the bends of long edges.
- `crossingCount` counts crossings exactly by comparing segments pairwise; it is quadratic per pair of layers, fine for medium graphs.

## Usage

`LmSugiyamaLayout>>placeComponent:` creates me with `level:layers:connections:`; the crossing reducer reorders my layers with `layerAt:put:`; the coordinate assigner reads me; `chainOf:` gives the bends of an edge. I live for one placement.
"
Class {
	#name : 'LmLayering',
	#superclass : 'Object',
	#instVars : [
		'level',
		'layers',
		'layerOf',
		'extents',
		'successors',
		'predecessors',
		'chains'
	],
	#category : 'Laymina-Layouts-Sugiyama',
	#package : 'Laymina',
	#tag : 'Layouts-Sugiyama'
}

{ #category : 'examples' }
LmLayering class >> exampleLayers [
	"Inspect the layers of a small graph with a long edge: the middle layer holds b and a dummy vertex."

	<example>
	^ self instanceWithLongEdge layers inspect
]

{ #category : 'instances' }
LmLayering class >> instanceWithLongEdge [
	"Three layers a, b, c, with an edge from a to c going through a dummy vertex in the middle layer."

	<sampleInstance>
	| graph level |
	graph := LmGraph new.
	graph nodes: #( #a #b #c ) extent: [ :each | 20 @ 10 ].
	#( #( #a #b ) #( #b #c ) #( #a #c ) ) do: [ :each | graph addEdgeFromModel: each first toModel: each last ].
	level := LmLevel childrenOf: graph.
	^ self
		  level: level
		  layers: (LmLongestPathLayerer new layersOf: level connections: level connections)
		  connections: level connections
]

{ #category : 'instance creation' }
LmLayering class >> level: aLevel layers: aDictionary connections: aCollection [
	"Answer the layering of aLevel whose nodes sit in the layers of aDictionary (node -> layer number), joined by the acyclic connections of aCollection. Connections spanning several layers go through one dummy vertex per crossed layer."

	^ self new setLevel: aLevel layers: aDictionary connections: aCollection
]

{ #category : 'initialization' }
LmLayering >> addChainFor: aConnection [

	| chain |
	chain := OrderedCollection with: aConnection key.
	(layerOf at: aConnection key) + 1 to: (layerOf at: aConnection value) - 1 do: [ :each |
		| dummy |
		dummy := LmDummyVertex new.
		self addVertex: dummy extent: 0 @ 0 layer: each.
		chain add: dummy ].
	chain add: aConnection value.
	chain overlappingPairsDo: [ :upper :lower |
		(successors at: upper) add: lower.
		(predecessors at: lower) add: upper ].
	chains at: aConnection put: chain asArray
]

{ #category : 'initialization' }
LmLayering >> addVertex: aVertex extent: aPoint layer: anInteger [

	layerOf at: aVertex put: anInteger.
	extents at: aVertex put: aPoint.
	successors at: aVertex put: OrderedCollection new.
	predecessors at: aVertex put: OrderedCollection new.
	(layers at: anInteger) add: aVertex
]

{ #category : 'accessing' }
LmLayering >> chainOf: aConnection [
	"Answer the vertices aConnection goes through, from its source to its target."

	^ chains at: aConnection
]

{ #category : 'crossings' }
LmLayering >> crossingCount [
	"Answer how many pairs of segments cross between consecutive layers."

	^ (1 to: layers size - 1) inject: 0 into: [ :sum :each | sum + (self crossingCountBelow: each) ]
]

{ #category : 'crossings' }
LmLayering >> crossingCountBelow: anInteger [
	"Two segments between layer anInteger and the next cross when their ends are in opposite orders."

	| lowerIndex segments count |
	lowerIndex := IdentityDictionary new.
	(layers at: anInteger + 1) doWithIndex: [ :each :index | lowerIndex at: each put: index ].
	segments := OrderedCollection new.
	(layers at: anInteger) doWithIndex: [ :each :index |
		segments addAll: ((successors at: each) collect: [ :lower | index @ (lowerIndex at: lower) ]) ].
	count := 0.
	1 to: segments size do: [ :i |
		| first |
		first := segments at: i.
		i + 1 to: segments size do: [ :j |
			| second |
			second := segments at: j.
			first x - second x * (first y - second y) < 0 ifTrue: [ count := count + 1 ] ] ].
	^ count
]

{ #category : 'accessing' }
LmLayering >> extentOf: aVertex [

	^ extents at: aVertex
]

{ #category : 'accessing' }
LmLayering >> layerAt: anInteger put: aSequence [

	layers at: anInteger put: aSequence asOrderedCollection
]

{ #category : 'accessing' }
LmLayering >> layers [
	"Answer the layers from top to bottom; each one is an ordered collection of vertices, nodes or dummies, from left to right."

	^ layers
]

{ #category : 'accessing' }
LmLayering >> level [

	^ level
]

{ #category : 'accessing' }
LmLayering >> predecessorsOf: aVertex [

	^ predecessors at: aVertex
]

{ #category : 'initialization' }
LmLayering >> setLevel: aLevel layers: aDictionary connections: aCollection [

	| layerCount |
	level := aLevel.
	layerOf := IdentityDictionary new.
	extents := IdentityDictionary new.
	successors := IdentityDictionary new.
	predecessors := IdentityDictionary new.
	chains := Dictionary new.
	layerCount := aDictionary inject: 1 into: [ :max :each | max max: each ].
	layers := (1 to: layerCount) collect: [ :each | OrderedCollection new ].
	aLevel nodes do: [ :each | self addVertex: each extent: (aLevel extentOf: each) layer: (aDictionary at: each) ].
	aCollection do: [ :each | self addChainFor: each ]
]

{ #category : 'accessing' }
LmLayering >> successorsOf: aVertex [

	^ successors at: aVertex
]

{ #category : 'accessing' }
LmLayering >> vertexCount [

	^ layers inject: 0 into: [ :sum :each | sum + each size ]
]
